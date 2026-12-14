"""
HubKit library: converts Kenney/KayKit kit models + procedural cake-island terrain into
flat-color low-poly GLBs for Roblox, with a baked black "inverted hull" outline.

Pipeline per asset:
  1. import / generate geometry (Blender units == Roblox studs, Z up)
  2. bake one flat sRGB color per face (sampled from material color or texture), optional recolor
  3. add black inverted-hull outline shell (back-face culled in Roblox => comic outline)
  4. pack all face colors into a tiny palette PNG + UVs pointing at palette cells
  5. export GLB (NO Draco, embedded PNG)
"""

import bpy
import bmesh
import math
import os
import json
import random
import numpy as np
from mathutils import Vector, Matrix

OUTLINE_RGB = (0.07, 0.05, 0.09)
_img_cache = {}


# -----------------------------------------------------------------------------
# Color helpers
# -----------------------------------------------------------------------------

def hx(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0)


def lin2srgb(c):
    c = max(0.0, min(1.0, c))
    return 12.92 * c if c <= 0.0031308 else 1.055 * (c ** (1 / 2.4)) - 0.055


def cdist(a, b):
    return math.sqrt((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2)


def shade(c, f):
    return (max(0, min(1, c[0] * f)), max(0, min(1, c[1] * f)), max(0, min(1, c[2] * f)))


# -----------------------------------------------------------------------------
# Scene helpers
# -----------------------------------------------------------------------------

def reset():
    _img_cache.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)


def select_only(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]


def import_model(path):
    before = set(bpy.data.objects)
    ext = os.path.splitext(path)[1].lower()
    if ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
    elif ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=path)
    elif ext == ".obj":
        bpy.ops.wm.obj_import(filepath=path)
    else:
        raise RuntimeError("Unsupported format " + path)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == "MESH"]
    # Bake transforms & make single-user so we can freely edit
    for o in meshes:
        o.data = o.data.copy()
        o.data.transform(o.matrix_world)
        o.parent = None
        o.matrix_world = Matrix.Identity(4)
    for o in new:
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    return meshes


def _image_array(img):
    key = img.name
    if key not in _img_cache:
        w, h = img.size
        buf = np.empty(w * h * 4, dtype=np.float32)
        img.pixels.foreach_get(buf)
        _img_cache[key] = (buf.reshape(h, w, 4), w, h)
    return _img_cache[key]


def _find_image(socket):
    seen = set()
    stack = [socket]
    while stack:
        s = stack.pop()
        for link in s.links:
            n = link.from_node
            if n in seen:
                continue
            seen.add(n)
            if n.type == "TEX_IMAGE" and n.image:
                return n.image
            for inp in n.inputs:
                if inp.is_linked:
                    stack.append(inp)
    return None


def _material_info(m):
    if m is None:
        return ("color", (1, 1, 1), "")
    if m.use_nodes and m.node_tree:
        bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            sock = bsdf.inputs["Base Color"]
            if sock.is_linked:
                img = _find_image(sock)
                if img:
                    return ("image", img, m.name)
            c = sock.default_value
            return ("color", (lin2srgb(c[0]), lin2srgb(c[1]), lin2srgb(c[2])), m.name)
    c = m.diffuse_color
    return ("color", (lin2srgb(c[0]), lin2srgb(c[1]), lin2srgb(c[2])), m.name)


def bake_face_colors(o, mat_colors=None, color_map=None, default_tint=None):
    """Store a per-face sRGB color in a FACE float-color attribute 'fcol'."""
    me = o.data
    if "fcol" in me.attributes:
        return
    infos = [_material_info(s.material) for s in o.material_slots] or [("color", (1, 1, 1), "")]
    uv = me.uv_layers.active
    attr = me.attributes.new("fcol", "FLOAT_COLOR", "FACE")
    for p in me.polygons:
        info = infos[min(p.material_index, len(infos) - 1)]
        kind, data, mname = info
        if kind == "image" and uv is not None:
            arr, w, h = _image_array(data)
            us = [uv.data[li].uv for li in p.loop_indices]
            u = sum(x[0] for x in us) / len(us)
            v = sum(x[1] for x in us) / len(us)
            px = int((u % 1.0) * w) % w
            py = int((v % 1.0) * h) % h
            c = tuple(float(x) for x in arr[py, px, :3])
        elif kind == "image":
            c = (0.8, 0.8, 0.8)
        else:
            c = data
        base_mname = mname.split(".")[0] if mname else ""
        if mat_colors and (mname in mat_colors or base_mname in mat_colors):
            c = hx(mat_colors.get(mname, mat_colors.get(base_mname)))
        elif color_map:
            best = None
            for src, dst, tol in color_map:
                d = cdist(c, hx(src))
                if d <= tol and (best is None or d < best[0]):
                    best = (d, dst)
            if best:
                c = hx(best[1])
        if default_tint:
            c = (c[0] * default_tint[0], c[1] * default_tint[1], c[2] * default_tint[2])
        attr.data[p.index].color = (c[0], c[1], c[2], 1.0)


def join(objs, name):
    select_only(objs)
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    o.data.name = name
    return o


def bbox(o):
    xs = [v.co.x for v in o.data.vertices]
    ys = [v.co.y for v in o.data.vertices]
    zs = [v.co.z for v in o.data.vertices]
    return Vector((min(xs), min(ys), min(zs))), Vector((max(xs), max(ys), max(zs)))


def normalize(o, target=None, axis="max", ground=True, center=True):
    """Scale so that the chosen dimension == target studs; put origin at bottom-center."""
    mn, mx = bbox(o)
    dims = mx - mn
    if target:
        ref = {"max": max(dims), "x": dims.x, "y": dims.y, "z": dims.z}[axis]
        s = target / ref if ref > 0 else 1
        o.data.transform(Matrix.Scale(s, 4))
    mn, mx = bbox(o)
    off = Vector((0, 0, 0))
    if center:
        off.x = -(mn.x + mx.x) / 2
        off.y = -(mn.y + mx.y) / 2
    if ground:
        off.z = -mn.z
    o.data.transform(Matrix.Translation(off))


def rotate_z(o, deg):
    o.data.transform(Matrix.Rotation(math.radians(deg), 4, "Z"))


# -----------------------------------------------------------------------------
# Outline (inverted hull)
# -----------------------------------------------------------------------------

def add_outline(o, thickness):
    if thickness <= 0:
        return
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    bm.normal_update()
    offsets = []
    for v in bm.verts:
        n = v.normal
        if n.length < 1e-6:
            n = Vector((0, 0, 1))
        offsets.append(n.normalized() * thickness)
    for v, off in zip(bm.verts, offsets):
        v.co += off
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    layer = bm.faces.layers.float_color.get("fcol")
    if layer is None:
        layer = bm.faces.layers.float_color.new("fcol")
    for f in bm.faces:
        f[layer] = (OUTLINE_RGB[0], OUTLINE_RGB[1], OUTLINE_RGB[2], 1.0)
        f.smooth = False
    hull_me = bpy.data.meshes.new(o.name + "_outline")
    bm.to_mesh(hull_me)
    bm.free()
    hull = bpy.data.objects.new(o.name + "_outline", hull_me)
    bpy.context.collection.objects.link(hull)
    # material slots must exist for join; give hull no material (index 0)
    select_only([o, hull])
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()


# -----------------------------------------------------------------------------
# Palette + export
# -----------------------------------------------------------------------------

def apply_palette_and_export(o, out_glb, cell=16, cols=16):
    me = o.data
    attr = me.attributes["fcol"]
    q = 1 / 255.0
    face_cols = []
    for i in range(len(me.polygons)):
        c = attr.data[i].color
        face_cols.append((round(c[0] / q) * q, round(c[1] / q) * q, round(c[2] / q) * q))
    uniq = list(dict.fromkeys(face_cols))
    if len(uniq) > cols * cols:
        # coarse quantization fallback
        step = 1 / 48.0
        face_cols = [tuple(round(x / step) * step for x in c) for c in face_cols]
        uniq = list(dict.fromkeys(face_cols))
    uniq = uniq[: cols * cols]
    index = {c: i for i, c in enumerate(uniq)}
    rows = max(1, math.ceil(len(uniq) / cols))
    size = cols * cell
    img_h = max(cell, 2 ** math.ceil(math.log2(rows * cell)))
    pix = np.ones((img_h, size, 4), dtype=np.float32)
    for i, c in enumerate(uniq):
        r, k = divmod(i, cols)
        pix[r * cell:(r + 1) * cell, k * cell:(k + 1) * cell, 0] = c[0]
        pix[r * cell:(r + 1) * cell, k * cell:(k + 1) * cell, 1] = c[1]
        pix[r * cell:(r + 1) * cell, k * cell:(k + 1) * cell, 2] = c[2]
    img = bpy.data.images.new(o.name + "_pal", size, img_h, alpha=False)
    img.colorspace_settings.name = "sRGB"
    img.pixels.foreach_set(pix.ravel())
    png_path = os.path.splitext(out_glb)[0] + "_pal.png"
    img.filepath_raw = png_path
    img.file_format = "PNG"
    img.save()

    # fresh UV layer pointing every face to its palette cell centre
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        i = index.get(face_cols[p.index], 0)
        r, k = divmod(i, cols)
        u = (k + 0.5) * cell / size
        v = (r + 0.5) * cell / img_h
        for li in p.loop_indices:
            uv.data[li].uv = (u, v)

    # single palette material
    mat = bpy.data.materials.new(o.name + "_mat")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 1.0
    bsdf.inputs["Metallic"].default_value = 0.0
    me.materials.clear()
    me.materials.append(mat)
    for p in me.polygons:
        p.material_index = 0

    me.attributes.remove(me.attributes["fcol"])
    for a in list(me.color_attributes):
        me.color_attributes.remove(a)

    select_only([o])
    os.makedirs(os.path.dirname(out_glb), exist_ok=True)
    kwargs = dict(
        filepath=out_glb,
        export_format="GLB",
        use_selection=True,
        export_draco_mesh_compression_enable=False,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_normals=True,
        export_animations=False,
    )
    try:
        bpy.ops.export_scene.gltf(**kwargs, export_vertex_color="NONE")
    except TypeError:
        bpy.ops.export_scene.gltf(**kwargs)

    mn, mx = bbox(o)
    # Blender (x, y, z) -> glTF/Roblox (x, z, -y)
    return {
        "file": os.path.basename(out_glb),
        "tris": sum(len(p.vertices) - 2 for p in me.polygons),
        "colors": len(uniq),
        "bbox_min": [mn.x, mn.z, -mx.y],
        "bbox_max": [mx.x, mx.z, -mn.y],
    }


def default_outline(o):
    mn, mx = bbox(o)
    d = max(mx - mn)
    return max(0.06, min(0.42, d * 0.014))


# -----------------------------------------------------------------------------
# Procedural mesh builder
# -----------------------------------------------------------------------------

class MB:
    """Tiny mesh builder: add faces with per-face colors and smooth flags."""

    def __init__(self):
        self.verts = []
        self.faces = []
        self.cols = []
        self.smooth = []

    def v(self, co):
        self.verts.append(Vector(co))
        return len(self.verts) - 1

    def f(self, idx, col, smooth=False):
        self.faces.append(list(idx))
        self.cols.append(col)
        self.smooth.append(smooth)

    def box(self, center, size, col, rot_z=0.0, smooth=False):
        cx, cy, cz = center
        sx, sy, sz = (size[0] / 2, size[1] / 2, size[2] / 2)
        R = Matrix.Rotation(rot_z, 3, "Z")
        pts = []
        for dz in (-sz, sz):
            for dy in (-sy, sy):
                for dx in (-sx, sx):
                    p = R @ Vector((dx, dy, dz))
                    pts.append(self.v((cx + p.x, cy + p.y, cz + p.z)))
        b = pts
        # indices: 0(-,-,-) 1(+,-,-) 2(-,+,-) 3(+,+,-) 4..7 same with +z
        for quad in ([0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]):
            self.f([b[i] for i in quad], col, smooth)

    def cylinder(self, base, radius, height, col, sides=8, top_col=None, cap=True, r_top=None):
        bx, by, bz = base
        rt = radius if r_top is None else r_top
        lo, hi = [], []
        for i in range(sides):
            a = 2 * math.pi * i / sides
            lo.append(self.v((bx + math.cos(a) * radius, by + math.sin(a) * radius, bz)))
            hi.append(self.v((bx + math.cos(a) * rt, by + math.sin(a) * rt, bz + height)))
        for i in range(sides):
            j = (i + 1) % sides
            self.f([lo[i], lo[j], hi[j], hi[i]], col, True)
        if cap:
            self.f(list(reversed(lo)), col)
            self.f(hi, top_col or col)

    def ico(self, center, radius, col, scale=(1, 1, 1), subdiv=1, bottom_col=None, smooth=False):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=radius)
        base = len(self.verts)
        for v in bm.verts:
            self.verts.append(Vector((center[0] + v.co.x * scale[0], center[1] + v.co.y * scale[1], center[2] + v.co.z * scale[2])))
        for fc in bm.faces:
            idx = [base + v.index for v in fc.verts]
            c = col
            if bottom_col is not None and fc.normal.z < -0.35:
                c = bottom_col
            self.f(idx, c, smooth)
        bm.free()

    def to_object(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in self.verts], [], self.faces)
        me.update()
        attr = me.attributes.new("fcol", "FLOAT_COLOR", "FACE")
        for i, c in enumerate(self.cols):
            attr.data[i].color = (c[0], c[1], c[2], 1.0)
        for i, p in enumerate(me.polygons):
            p.use_smooth = self.smooth[i]
        o = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(o)
        # fix winding so normals point outward
        select_only([o])
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        return o


def object_from_imported(meshes, name, recolor=None):
    recolor = recolor or {}
    for m in meshes:
        bake_face_colors(m, recolor.get("mat_colors"), recolor.get("color_map"), recolor.get("tint"))
    return join(meshes, name)


def mb_from_object(o):
    """Convert an object (with fcol) into MB data appended to an MB builder (for compositing)."""
    pass
