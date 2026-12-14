#!/usr/bin/env python3
"""
Phase 1 - Component Library Generator
Creates 37 reusable components: 12 eyes, 10 mouths, 15 accessories
Each component saved as individual .blend for appending.

Usage:
    python create_component_library_batch.py --all
    python create_component_library_batch.py --type eyes
"""

import bpy
import bmesh
from mathutils import Vector
from math import radians, pi, sin, cos
import argparse
from pathlib import Path

BASE_DIR = r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\blender"
COMPONENT_DIR = Path(BASE_DIR) / "components"

# =============================================================================
# COMPONENT DEFINITIONS
# =============================================================================

EYE_COMPONENTS = [
    ("eye_round", "Classic round eye", "sphere", 0.08),
    ("eye_oval", "Oval shaped eye", "oval", 0.08),
    ("eye_almond", "Almond shaped eye", "almond", 0.08),
    ("eye_heart", "Heart shaped eye", "heart", 0.08),
    ("eye_star", "Star shaped eye", "star", 0.08),
    ("eye_square", "Square eye (robot)", "square", 0.08),
    ("eye_teardrop", "Teardrop eye", "teardrop", 0.08),
    ("eye_cat", "Cat slit pupil", "cat", 0.08),
    ("eye_googly", "Googly eye with offset pupil", "googly", 0.08),
    ("eye_closed", "Closed/happy eye", "closed", 0.08),
    ("eye_wink", "Winking eye", "wink", 0.08),
    ("eye_sparkle", "Sparkle/shine eye", "sparkle", 0.08),
]

MOUTH_COMPONENTS = [
    ("mouth_smile", "Simple smile", "smile"),
    ("mouth_frown", "Sad frown", "frown"),
    ("mouth_open", "Open mouth", "open"),
    ("mouth_tongue", "Tongue sticking out", "tongue"),
    ("mouth_teeth", "Teeth showing", "teeth"),
    ("mouth_grimace", "Grimace/grit teeth", "grimace"),
    ("mouth_kiss", "Kissing lips", "kiss"),
    ("mouth_surprised", "O-shaped surprised", "surprised"),
    ("mouth_skeptical", "Skeptical sideways", "skeptical"),
    ("mouth_zipper", "Zipper mouth", "zipper"),
]

ACCESSORY_COMPONENTS = [
    ("hat_chef", "Chef hat", "hat", "chef"),
    ("hat_party", "Party cone hat", "hat", "party"),
    ("hat_crown", "Royal crown", "hat", "crown"),
    ("glasses_round", "Round glasses", "glasses", "round"),
    ("glasses_square", "Square glasses", "glasses", "square"),
    ("bowtie", "Bow tie", "neckwear", "bowtie"),
    ("necktie", "Neck tie", "neckwear", "tie"),
    ("scarf", "Scarf", "neckwear", "scarf"),
    ("cape", "Superhero cape", "back", "cape"),
    ("backpack", "Backpack", "back", "backpack"),
    ("wings_small", "Small fairy wings", "back", "wings"),
    ("halo", "Angel halo", "head", "halo"),
    ("antenna", "Alien antenna", "head", "antenna"),
    ("headphones", "Headphones", "head", "headphones"),
    ("flower", "Flower accessory", "head", "flower"),
]

# =============================================================================
# HELPER FUNCTIONS
# =============================================================================

def create_collection(name):
    coll = bpy.data.collections.get(name)
    if not coll:
        coll = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(coll)
    return coll

def link_to_collection(obj, coll_name):
    coll = create_collection(coll_name)
    for c in obj.users_collection:
        c.objects.unlink(obj)
    coll.objects.link(obj)

def apply_transforms(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.select_set(False)

def create_material(name: str, color: tuple, metallic: float = 0.0, roughness: float = 0.5, emission: tuple = (0,0,0,0)):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    bsdf = nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.location = (0, 0)
    bsdf.inputs['Base Color'].default_value = color + (1.0,) if len(color) == 3 else color
    bsdf.inputs['Metallic'].default_value = metallic
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['IOR'].default_value = 1.45
    if emission[3] > 0:
        # Emission Color expects 4 values (RGBA)
        bsdf.inputs['Emission Color'].default_value = emission[:3] + (1.0,)
        bsdf.inputs['Emission Strength'].default_value = emission[3]

    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (300, 0)
    links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
    return mat

def save_component(obj, comp_dir: Path, name: str):
    """Save component to .blend file"""
    output_path = comp_dir / f"{name}.blend"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(output_path))
    print(f"  Saved: {output_path}")

# =============================================================================
# EYE GENERATORS
# =============================================================================

def create_eye_round(name: str, size: float):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size, segments=16, ring_count=8)
    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.scale = (1.0, 0.6, 1.0)

    # Pupil
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size*0.35, location=(0, 0.05, 0))
    pupil = bpy.context.active_object
    pupil.name = f"{name}_pupil"
    pupil.scale = (1.0, 0.6, 1.0)
    pupil.parent = eye

    # Highlight
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size*0.15, location=(0, 0.08, size*0.5))
    highlight = bpy.context.active_object
    highlight.name = f"{name}_highlight"
    highlight.parent = eye

    apply_transforms(eye)
    return eye

def create_eye_oval(name: str, size: float):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size, segments=16, ring_count=8)
    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.scale = (1.4, 0.6, 1.0)

    bpy.ops.mesh.primitive_uv_sphere_add(radius=size*0.3, location=(0, 0.05, 0))
    pupil = bpy.context.active_object
    pupil.name = f"{name}_pupil"
    pupil.scale = (1.4, 0.6, 1.0)
    pupil.parent = eye

    apply_transforms(eye)
    return eye

def create_eye_almond(name: str, size: float):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size, segments=16, ring_count=8)
    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.scale = (1.6, 0.4, 1.0)

    bpy.ops.mesh.primitive_uv_sphere_add(radius=size*0.25, location=(0, 0.04, 0))
    pupil = bpy.context.active_object
    pupil.name = f"{name}_pupil"
    pupil.scale = (1.6, 0.4, 1.0)
    pupil.parent = eye

    apply_transforms(eye)
    return eye

def create_eye_heart(name: str, size: float):
    # Heart shape using two spheres + cone
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size*0.7, location=(-size*0.3, 0, 0))
    left = bpy.context.active_object
    left.name = f"{name}_left"

    bpy.ops.mesh.primitive_uv_sphere_add(radius=size*0.7, location=(size*0.3, 0, 0))
    right = bpy.context.active_object
    right.name = f"{name}_right"

    bpy.ops.mesh.primitive_cone_add(radius1=size*0.5, radius2=0, depth=size*0.8, location=(0, 0, -size*0.4))
    bottom = bpy.context.active_object
    bottom.name = f"{name}_bottom"
    bottom.rotation_euler = (radians(180), 0, 0)

    bpy.context.view_layer.objects.active = left
    left.select_set(True)
    right.select_set(True)
    bottom.select_set(True)
    bpy.ops.object.join()

    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.scale = (1.0, 0.6, 1.0)
    apply_transforms(eye)
    return eye

def create_eye_star(name: str, size: float):
    # 5-pointed star
    bpy.ops.mesh.primitive_circle_add(radius=size, vertices=10, fill_type='NGON')
    star = bpy.context.active_object
    star.name = f"{name}_geo"

    bpy.context.view_layer.objects.active = star
    bpy.ops.object.mode_set(mode='EDIT')
    bm = bmesh.from_edit_mesh(star.data)

    # Scale every other vertex inward
    for i, v in enumerate(bm.verts):
        if i % 2 == 1:
            v.co *= 0.4

    bmesh.update_edit_mesh(star.data)
    bpy.ops.object.mode_set(mode='OBJECT')

    star.scale = (1.0, 0.1, 1.0)
    apply_transforms(star)
    return star

def create_eye_square(name: str, size: float):
    bpy.ops.mesh.primitive_cube_add(size=size*2)
    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.scale = (1.0, 0.3, 1.0)

    bpy.ops.mesh.primitive_cube_add(size=size*0.8)
    pupil = bpy.context.active_object
    pupil.name = f"{name}_pupil"
    pupil.location = (0, 0.05, 0)
    pupil.scale = (1.0, 0.3, 1.0)
    pupil.parent = eye

    apply_transforms(eye)
    return eye

def create_eye_teardrop(name: str, size: float):
    bpy.ops.mesh.primitive_cone_add(radius1=size*0.7, radius2=0, depth=size*1.5, location=(0, 0, -size*0.3))
    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.rotation_euler = (radians(180), 0, 0)
    eye.scale = (1.0, 0.6, 1.0)

    bpy.ops.mesh.primitive_uv_sphere_add(radius=size*0.3, location=(0, 0.05, size*0.2))
    pupil = bpy.context.active_object
    pupil.name = f"{name}_pupil"
    pupil.parent = eye

    apply_transforms(eye)
    return eye

def create_eye_cat(name: str, size: float):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size, segments=16, ring_count=8)
    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.scale = (1.4, 0.5, 1.0)

    # Vertical slit pupil
    bpy.ops.mesh.primitive_cube_add(size=size*0.6)
    pupil = bpy.context.active_object
    pupil.name = f"{name}_pupil"
    pupil.location = (0, 0.05, 0)
    pupil.scale = (0.1, 0.5, 1.5)
    pupil.parent = eye

    apply_transforms(eye)
    return eye

def create_eye_googly(name: str, size: float):
    # Eye with offset pupil
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size, segments=16, ring_count=8)
    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.scale = (1.0, 0.6, 1.0)

    bpy.ops.mesh.primitive_uv_sphere_add(radius=size*0.4, location=(size*0.2, 0.05, size*0.3))
    pupil = bpy.context.active_object
    pupil.name = f"{name}_pupil"
    pupil.parent = eye

    apply_transforms(eye)
    return eye

def create_eye_closed(name: str, size: float):
    # Curved line for closed eye
    bpy.ops.mesh.primitive_plane_add(size=size*2)
    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.scale = (1.5, 0.2, 0.1)
    eye.rotation_euler = (0, 0, 0)
    apply_transforms(eye)
    return eye

def create_eye_wink(name: str, size: float):
    # One eye closed, one open (simplified as half-closed)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size, segments=16, ring_count=8)
    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.scale = (1.0, 0.2, 1.0)  # Squinted

    apply_transforms(eye)
    return eye

def create_eye_sparkle(name: str, size: float):
    # Multiple small highlights
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size, segments=16, ring_count=8)
    eye = bpy.context.active_object
    eye.name = f"{name}_geo"
    eye.scale = (1.0, 0.6, 1.0)

    # Main pupil
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size*0.3, location=(0, 0.05, 0))
    pupil = bpy.context.active_object
    pupil.name = f"{name}_pupil"
    pupil.scale = (1.0, 0.6, 1.0)
    pupil.parent = eye

    # Sparkles
    for i in range(4):
        angle = i * pi/2
        bpy.ops.mesh.primitive_uv_sphere_add(radius=size*0.1, location=(cos(angle)*size*0.4, 0.06, sin(angle)*size*0.4))
        spark = bpy.context.active_object
        spark.name = f"{name}_sparkle_{i}"
        spark.parent = eye

    apply_transforms(eye)
    return eye

EYE_CREATORS = {
    "eye_round": create_eye_round,
    "eye_oval": create_eye_oval,
    "eye_almond": create_eye_almond,
    "eye_heart": create_eye_heart,
    "eye_star": create_eye_star,
    "eye_square": create_eye_square,
    "eye_teardrop": create_eye_teardrop,
    "eye_cat": create_eye_cat,
    "eye_googly": create_eye_googly,
    "eye_closed": create_eye_closed,
    "eye_wink": create_eye_wink,
    "eye_sparkle": create_eye_sparkle,
}

# =============================================================================
# MOUTH GENERATORS
# =============================================================================

def create_mouth_base(name: str, shape_func):
    """Base mouth creation"""
    bpy.ops.mesh.primitive_plane_add(size=0.3)
    mouth = bpy.context.active_object
    mouth.name = f"{name}_geo"
    mouth.rotation_euler = (radians(90), 0, 0)
    shape_func(mouth)
    apply_transforms(mouth)
    return mouth

def shape_smile(obj):
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    bm = bmesh.from_edit_mesh(obj.data)
    # Curve upward
    for v in bm.verts:
        v.co.z += 0.05 * cos(v.co.x * 10)
    bmesh.update_edit_mesh(obj.data)
    bpy.ops.object.mode_set(mode='OBJECT')

def shape_frown(obj):
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    bm = bmesh.from_edit_mesh(obj.data)
    for v in bm.verts:
        v.co.z -= 0.05 * cos(v.co.x * 10)
    bmesh.update_edit_mesh(obj.data)
    bpy.ops.object.mode_set(mode='OBJECT')

def shape_open(obj):
    bpy.ops.mesh.primitive_cube_add(size=0.3)
    inner = bpy.context.active_object
    inner.name = f"{obj.name}_inner"
    inner.location = (0, 0, -0.1)
    inner.scale = (1.0, 0.5, 0.8)
    inner.parent = obj

def shape_tongue(obj):
    shape_open(obj)
    bpy.ops.mesh.primitive_cone_add(radius1=0.08, radius2=0, depth=0.15, location=(0, 0.1, -0.15))
    tongue = bpy.context.active_object
    tongue.name = f"{obj.name}_tongue"
    tongue.rotation_euler = (radians(180), 0, 0)
    tongue.parent = obj

def shape_teeth(obj):
    shape_open(obj)
    for i in range(6):
        bpy.ops.mesh.primitive_cube_add(size=0.05, location=(-0.12 + i*0.05, 0, -0.12))
        tooth = bpy.context.active_object
        tooth.name = f"{obj.name}_tooth_{i}"
        tooth.parent = obj

def shape_grimace(obj):
    shape_smile(obj)  # Then add teeth
    shape_teeth(obj)

def shape_kiss(obj):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.08, location=(0, 0.05, 0))
    lip = bpy.context.active_object
    lip.name = f"{obj.name}_lip"
    lip.scale = (1.2, 0.5, 0.8)
    lip.parent = obj

def shape_surprised(name: str):
    bpy.ops.mesh.primitive_circle_add(radius=0.12, fill_type='NGON')
    o_mouth = bpy.context.active_object
    o_mouth.name = f"{name}_geo"
    o_mouth.rotation_euler = (radians(90), 0, 0)
    apply_transforms(o_mouth)
    return o_mouth

def shape_skeptical(obj):
    shape_smile(obj)
    # Asymmetric
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    bm = bmesh.from_edit_mesh(obj.data)
    for v in bm.verts:
        if v.co.x > 0:
            v.co.z += 0.02
    bmesh.update_edit_mesh(obj.data)
    bpy.ops.object.mode_set(mode='OBJECT')

def shape_zipper(obj):
    # Zipper line
    for i in range(8):
        bpy.ops.mesh.primitive_cube_add(size=0.03, location=(-0.1 + i*0.03, 0, 0))
        tooth = bpy.context.active_object
        tooth.name = f"{obj.name}_zip_{i}"
        tooth.parent = obj

MOUTH_CREATORS = {
    "mouth_smile": lambda n: create_mouth_base(n, shape_smile),
    "mouth_frown": lambda n: create_mouth_base(n, shape_frown),
    "mouth_open": lambda n: create_mouth_base(n, shape_open),
    "mouth_tongue": lambda n: create_mouth_base(n, shape_tongue),
    "mouth_teeth": lambda n: create_mouth_base(n, shape_teeth),
    "mouth_grimace": lambda n: create_mouth_base(n, shape_grimace),
    "mouth_kiss": lambda n: create_mouth_base(n, shape_kiss),
    "mouth_surprised": shape_surprised,
    "mouth_skeptical": lambda n: create_mouth_base(n, shape_skeptical),
    "mouth_zipper": lambda n: create_mouth_base(n, shape_zipper),
}

# =============================================================================
# ACCESSORY GENERATORS
# =============================================================================

def create_hat_chef(name: str):
    # Tall chef hat
    bpy.ops.mesh.primitive_cylinder_add(radius=0.15, depth=0.05, location=(0, 0, 0))
    base = bpy.context.active_object
    base.name = f"{name}_base"

    bpy.ops.mesh.primitive_cylinder_add(radius=0.12, depth=0.35, location=(0, 0, 0.2))
    top = bpy.context.active_object
    top.name = f"{name}_top"

    bpy.context.view_layer.objects.active = base
    base.select_set(True)
    top.select_set(True)
    bpy.ops.object.join()

    hat = bpy.context.active_object
    hat.name = f"{name}_geo"
    apply_transforms(hat)
    return hat

def create_hat_party(name: str):
    # Cone party hat
    bpy.ops.mesh.primitive_cone_add(radius1=0.15, radius2=0, depth=0.3, location=(0, 0, 0.15))
    hat = bpy.context.active_object
    hat.name = f"{name}_geo"
    apply_transforms(hat)
    return hat

def create_hat_crown(name: str):
    # Crown with points
    bpy.ops.mesh.primitive_cylinder_add(radius=0.14, depth=0.05, location=(0, 0, 0))
    base = bpy.context.active_object
    base.name = f"{name}_base"

    for i in range(5):
        angle = i * 2*pi/5
        bpy.ops.mesh.primitive_cone_add(radius1=0.04, radius2=0, depth=0.15, location=(0.1*cos(angle), 0.1*sin(angle), 0.1))
        point = bpy.context.active_object
        point.name = f"{name}_point_{i}"
        point.parent = base

    bpy.context.view_layer.objects.active = base
    for obj in bpy.data.objects:
        if obj.parent == base:
            obj.select_set(True)
    base.select_set(True)
    bpy.ops.object.join()

    crown = bpy.context.active_object
    crown.name = f"{name}_geo"
    apply_transforms(crown)
    return crown

def create_glasses_round(name: str):
    # Two circles connected
    for side, x in [("L", -0.08), ("R", 0.08)]:
        bpy.ops.mesh.primitive_torus_add(location=(x, 0.05, 0), major_radius=0.06, minor_radius=0.01)
        lens = bpy.context.active_object
        lens.name = f"{name}_{side}"

    # Bridge
    bpy.ops.mesh.primitive_cylinder_add(radius=0.005, depth=0.16, location=(0, 0.05, 0))
    bridge = bpy.context.active_object
    bridge.name = f"{name}_bridge"
    bridge.rotation_euler = (radians(90), 0, 0)

    bpy.context.view_layer.objects.active = lens
    for obj in bpy.data.objects:
        if name in obj.name:
            obj.select_set(True)
    lens.select_set(True)
    bridge.select_set(True)
    bpy.ops.object.join()

    glasses = bpy.context.active_object
    glasses.name = f"{name}_geo"
    apply_transforms(glasses)
    return glasses

def create_glasses_square(name: str):
    # Square frames
    for side, x in [("L", -0.08), ("R", 0.08)]:
        bpy.ops.mesh.primitive_cube_add(size=0.12, location=(x, 0.05, 0))
        frame = bpy.context.active_object
        frame.name = f"{name}_{side}"
        frame.scale = (0.8, 0.05, 0.8)

    bpy.ops.mesh.primitive_cylinder_add(radius=0.005, depth=0.16, location=(0, 0.05, 0))
    bridge = bpy.context.active_object
    bridge.name = f"{name}_bridge"
    bridge.rotation_euler = (radians(90), 0, 0)

    bpy.context.view_layer.objects.active = frame
    for obj in bpy.data.objects:
        if name in obj.name:
            obj.select_set(True)
    frame.select_set(True)
    bridge.select_set(True)
    bpy.ops.object.join()

    glasses = bpy.context.active_object
    glasses.name = f"{name}_geo"
    apply_transforms(glasses)
    return glasses

def create_bowtie(name: str):
    # Two triangles
    for side, x in [("L", -0.05), ("R", 0.05)]:
        bpy.ops.mesh.primitive_cone_add(radius1=0.06, radius2=0, depth=0.08, location=(x, 0.03, 0))
        tri = bpy.context.active_object
        tri.name = f"{name}_{side}"
        tri.rotation_euler = (0, 0, radians(90 if side=="L" else -90))

    bpy.ops.mesh.primitive_cube_add(size=0.04, location=(0, 0.03, 0))
    center = bpy.context.active_object
    center.name = f"{name}_center"

    bpy.context.view_layer.objects.active = tri
    for obj in bpy.data.objects:
        if name in obj.name:
            obj.select_set(True)
    tri.select_set(True)
    center.select_set(True)
    bpy.ops.object.join()

    bowtie = bpy.context.active_object
    bowtie.name = f"{name}_geo"
    apply_transforms(bowtie)
    return bowtie

def create_necktie(name: str):
    bpy.ops.mesh.primitive_cone_add(radius1=0.04, radius2=0, depth=0.25, location=(0, 0.05, -0.1))
    tie = bpy.context.active_object
    tie.name = f"{name}_geo"
    tie.rotation_euler = (radians(180), 0, 0)
    apply_transforms(tie)
    return tie

def create_scarf(name: str):
    bpy.ops.mesh.primitive_plane_add(size=0.3, location=(0, 0.08, 0))
    scarf = bpy.context.active_object
    scarf.name = f"{name}_geo"
    scarf.rotation_euler = (radians(90), 0, 0)

    bpy.context.view_layer.objects.active = scarf
    bpy.ops.object.mode_set(mode='EDIT')
    bm = bmesh.from_edit_mesh(scarf.data)
    for v in bm.verts:
        v.co.z += 0.02 * sin(v.co.x * 20)
    bmesh.update_edit_mesh(scarf.data)
    bpy.ops.object.mode_set(mode='OBJECT')
    apply_transforms(scarf)
    return scarf

def create_cape(name: str):
    bpy.ops.mesh.primitive_plane_add(size=0.5, location=(0, -0.1, 0.2))
    cape = bpy.context.active_object
    cape.name = f"{name}_geo"
    cape.rotation_euler = (radians(90), 0, 0)
    cape.scale = (1.0, 0.8, 0.02)

    bpy.context.view_layer.objects.active = cape
    bpy.ops.object.mode_set(mode='EDIT')
    bm = bmesh.from_edit_mesh(cape.data)
    for v in bm.verts:
        v.co.z += 0.03 * sin(v.co.x * 10) * sin(v.co.y * 10)
    bmesh.update_edit_mesh(cape.data)
    bpy.ops.object.mode_set(mode='OBJECT')
    apply_transforms(cape)
    return cape

def create_backpack(name: str):
    bpy.ops.mesh.primitive_cube_add(size=0.3, location=(0, -0.15, 0.15))
    pack = bpy.context.active_object
    pack.name = f"{name}_geo"
    pack.scale = (1.0, 0.6, 1.2)

    # Straps
    for side, x in [("L", -0.15), ("R", 0.15)]:
        bpy.ops.mesh.primitive_cube_add(size=0.05, location=(x, -0.1, 0.2))
        strap = bpy.context.active_object
        strap.name = f"{name}_strap_{side}"
        strap.scale = (0.2, 0.1, 1.0)
        strap.parent = pack

    apply_transforms(pack)
    return pack

def create_wings_small(name: str):
    for side, x in [("L", -0.05), ("R", 0.05)]:
        bpy.ops.mesh.primitive_plane_add(size=0.25, location=(x, -0.1, 0.15))
        wing = bpy.context.active_object
        wing.name = f"{name}_{side}"
        wing.rotation_euler = (radians(-30), 0, radians(-30 if side=="L" else 30))

    bpy.context.view_layer.objects.active = wing
    for obj in bpy.data.objects:
        if name in obj.name:
            obj.select_set(True)
    wing.select_set(True)
    bpy.ops.object.join()

    wings = bpy.context.active_object
    wings.name = f"{name}_geo"
    apply_transforms(wings)
    return wings

def create_halo(name: str):
    bpy.ops.mesh.primitive_torus_add(location=(0, 0, 0.3), major_radius=0.15, minor_radius=0.015)
    halo = bpy.context.active_object
    halo.name = f"{name}_geo"
    apply_transforms(halo)
    return halo

def create_antenna(name: str):
    bpy.ops.mesh.primitive_cylinder_add(radius=0.005, depth=0.3, location=(0, 0, 0.15))
    ant = bpy.context.active_object
    ant.name = f"{name}_stem"

    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.03, location=(0, 0, 0.3))
    ball = bpy.context.active_object
    ball.name = f"{name}_ball"
    ball.parent = ant

    bpy.context.view_layer.objects.active = ant
    ant.select_set(True)
    ball.select_set(True)
    bpy.ops.object.join()

    antenna = bpy.context.active_object
    antenna.name = f"{name}_geo"
    apply_transforms(antenna)
    return antenna

def create_headphones(name: str):
    for side, x in [("L", -0.12), ("R", 0.12)]:
        bpy.ops.mesh.primitive_torus_add(location=(x, 0.05, 0), major_radius=0.06, minor_radius=0.02)
        cup = bpy.context.active_object
        cup.name = f"{name}_{side}"

    bpy.ops.mesh.primitive_cylinder_add(radius=0.005, depth=0.24, location=(0, 0.05, 0))
    band = bpy.context.active_object
    band.name = f"{name}_band"
    band.rotation_euler = (radians(90), 0, 0)

    bpy.context.view_layer.objects.active = cup
    for obj in bpy.data.objects:
        if name in obj.name:
            obj.select_set(True)
    cup.select_set(True)
    band.select_set(True)
    bpy.ops.object.join()

    phones = bpy.context.active_object
    phones.name = f"{name}_geo"
    apply_transforms(phones)
    return phones

def create_flower(name: str):
    # Flower with petals
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.03, location=(0, 0.03, 0))
    center = bpy.context.active_object
    center.name = f"{name}_center"

    for i in range(5):
        angle = i * 2*pi/5
        bpy.ops.mesh.primitive_cone_add(radius1=0.04, radius2=0, depth=0.08, location=(0.07*cos(angle), 0.07*sin(angle), 0))
        petal = bpy.context.active_object
        petal.name = f"{name}_petal_{i}"
        petal.rotation_euler = (radians(-45), 0, angle)
        petal.parent = center

    bpy.context.view_layer.objects.active = center
    for obj in bpy.data.objects:
        if obj.parent == center:
            obj.select_set(True)
    center.select_set(True)
    bpy.ops.object.join()

    flower = bpy.context.active_object
    flower.name = f"{name}_geo"
    apply_transforms(flower)
    return flower

ACCESSORY_CREATORS = {
    "hat_chef": create_hat_chef,
    "hat_party": create_hat_party,
    "hat_crown": create_hat_crown,
    "glasses_round": create_glasses_round,
    "glasses_square": create_glasses_square,
    "bowtie": create_bowtie,
    "necktie": create_necktie,
    "scarf": create_scarf,
    "cape": create_cape,
    "backpack": create_backpack,
    "wings_small": create_wings_small,
    "halo": create_halo,
    "antenna": create_antenna,
    "headphones": create_headphones,
    "flower": create_flower,
}

# =============================================================================
# MAIN GENERATION
# =============================================================================

def generate_eyes():
    print("\n👁️ Generating 12 Eye Components...")
    comp_dir = COMPONENT_DIR / "eyes"
    comp_dir.mkdir(parents=True, exist_ok=True)

    for name, desc, shape, size in EYE_COMPONENTS:
        print(f"  Creating {name}: {desc}")
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.object.delete()
        for coll in bpy.data.collections:
            if coll.users == 0:
                bpy.data.collections.remove(coll)

        create_collection("Geometry")

        creator = EYE_CREATORS[name]
        eye = creator(name, size)

        # Materials
        white_mat = create_material(f"mat_{name}_white", (0.95, 0.95, 0.98), roughness=0.3)
        pupil_mat = create_material(f"mat_{name}_pupil", (0.05, 0.05, 0.1), roughness=0.1)
        highlight_mat = create_material(f"mat_{name}_highlight", (1.0, 1.0, 1.0), emission=(1,1,1,2.0))

        eye.data.materials.append(white_mat)
        for child in eye.children:
            if "pupil" in child.name:
                child.data.materials.append(pupil_mat)
            elif "highlight" in child.name or "sparkle" in child.name:
                child.data.materials.append(highlight_mat)

        link_to_collection(eye, "Geometry")
        save_component(eye, comp_dir, name)

def generate_mouths():
    print("\n👄 Generating 10 Mouth Components...")
    comp_dir = COMPONENT_DIR / "mouths"
    comp_dir.mkdir(parents=True, exist_ok=True)

    for name, desc, shape_type in MOUTH_COMPONENTS:
        print(f"  Creating {name}: {desc}")
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.object.delete()
        for coll in bpy.data.collections:
            if coll.users == 0:
                bpy.data.collections.remove(coll)

        create_collection("Geometry")

        creator = MOUTH_CREATORS[name]
        mouth = creator(name)

        # Material
        lip_mat = create_material(f"mat_{name}_lips", (0.8, 0.3, 0.3), roughness=0.4)
        inner_mat = create_material(f"mat_{name}_inner", (0.2, 0.1, 0.1), roughness=0.8)
        tooth_mat = create_material(f"mat_{name}_teeth", (0.95, 0.95, 0.9), roughness=0.3)

        mouth.data.materials.append(lip_mat)
        for child in mouth.children:
            if "inner" in child.name or "tongue" in child.name:
                child.data.materials.append(inner_mat)
            elif "tooth" in child.name or "zip" in child.name:
                child.data.materials.append(tooth_mat)

        link_to_collection(mouth, "Geometry")
        save_component(mouth, comp_dir, name)

def generate_accessories():
    print("\n🎩 Generating 15 Accessory Components...")
    comp_dir = COMPONENT_DIR / "accessories"
    comp_dir.mkdir(parents=True, exist_ok=True)

    for name, desc, slot, style in ACCESSORY_COMPONENTS:
        print(f"  Creating {name}: {desc} ({slot}/{style})")
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.object.delete()
        for coll in bpy.data.collections:
            if coll.users == 0:
                bpy.data.collections.remove(coll)

        create_collection("Geometry")

        creator = ACCESSORY_CREATORS[name]
        acc = creator(name)

        # Material based on type
        if "hat" in name:
            mat = create_material(f"mat_{name}", (0.9, 0.9, 0.9), roughness=0.5)
        elif "glasses" in name:
            mat = create_material(f"mat_{name}", (0.1, 0.1, 0.1), metallic=0.8, roughness=0.2)
        elif "bowtie" in name or "necktie" in name:
            mat = create_material(f"mat_{name}", (0.8, 0.1, 0.1), roughness=0.3)
        elif "cape" in name or "wings" in name:
            mat = create_material(f"mat_{name}", (0.2, 0.2, 0.8), roughness=0.4)
        elif "halo" in name:
            mat = create_material(f"mat_{name}", (1.0, 0.9, 0.3), emission=(1,0.9,0.3,2.0))
        elif "antenna" in name:
            mat = create_material(f"mat_{name}", (0.2, 0.8, 0.2), metallic=0.5, roughness=0.3)
        elif "headphones" in name:
            mat = create_material(f"mat_{name}", (0.1, 0.1, 0.1), metallic=0.3, roughness=0.4)
        else:
            mat = create_material(f"mat_{name}", (0.5, 0.5, 0.5), roughness=0.5)

        acc.data.materials.append(mat)
        for child in acc.children:
            child.data.materials.append(mat)

        link_to_collection(acc, "Geometry")
        save_component(acc, comp_dir, name)

# =============================================================================
# MAIN
# =============================================================================

def main():
    # Handle Blender's -- argument separator
    argv = sys.argv
    if "--" in argv:
        idx = argv.index("--")
        args_list = argv[idx + 1:]
    else:
        args_list = argv[1:]

    parser = argparse.ArgumentParser(description="Component Library Batch Generator")
    parser.add_argument("--type", choices=["eyes", "mouths", "accessories", "all"], default="all")
    args = parser.parse_args(args_list)

    if args.type in ["eyes", "all"]:
        generate_eyes()

    if args.type in ["mouths", "all"]:
        generate_mouths()

    if args.type in ["accessories", "all"]:
        generate_accessories()

    print("\n✅ Component library generation complete!")
    print(f"Output: {COMPONENT_DIR}")

if __name__ == "__main__":
    main()