#!/usr/bin/env python3
"""
create_prototype_strawberry.py — Build strawberry (common food) prototype

Usage:
    blender --background --python create_prototype_strawberry.py -- --output assets/blender/foods/fruit/common/strawberry.blend

Features:
    - Parametric strawberry shape from food_template
    - Facial rig (food_face_v1) with expressions
    - 6 StackPoints for stacking
    - 5 animations (idle, wobble, celebrate, react_drop, react_mutation)
    - PBR material with seeds texture
    - Proper UV layout for mutation variants
    - LOD1 mesh
"""

import argparse
import sys
import os

def create_strawberry_in_blender(output_path: str):
    import bpy
    import bmesh
    from mathutils import Vector, Euler, Matrix
    from math import radians, sin, cos, pi

    # Clear scene
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()

    # Set units
    bpy.context.scene.unit_settings.system = 'METRIC'
    bpy.context.scene.unit_settings.scale_length = 0.01

    # ─── Collections ───
    collections = {
        "Geometry": bpy.data.collections.new("Geometry"),
        "Geometry_LOD1": bpy.data.collections.new("Geometry_LOD1"),
        "Rig": bpy.data.collections.new("Rig"),
        "StackPoints": bpy.data.collections.new("StackPoints"),
        "Cameras": bpy.data.collections.new("Cameras"),
    }
    for col in collections.values():
        bpy.context.scene.collection.children.link(col)

    # ─── STRAWBERRY GEOMETRY ───
    # Body: tapered sphere with subtle lobes
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.45, segments=20, ring_count=16)
    body = bpy.context.active_object
    body.name = "strawberry_body"
    body.data.name = "strawberry_body"

    # Taper to heart-like shape
    body.scale = (1.0, 1.0, 1.2)
    bpy.ops.object.transform_apply(scale=True)

    # Add lobes (strawberry characteristic)
    bpy.ops.object.mode_set(mode='EDIT')
    bm = bmesh.from_edit_mesh(body.data)
    bm.verts.ensure_lookup_table()

    # Push vertices to create 5 subtle lobes
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        if z > 0:  # Only top half
            # Avoid zero-length vectors
            if x != 0 or y != 0:
                angle = (v.co.xy).angle_signed(Vector((1, 0)))
            else:
                angle = 0
            lobe_factor = 1.0 + 0.05 * sin(5 * angle)
            v.co.x *= lobe_factor
            v.co.y *= lobe_factor

    bmesh.update_edit_mesh(body.data)
    bpy.ops.object.mode_set(mode='OBJECT')

    # Calyx (green leaves on top)
    calyx_parts = []
    for i in range(5):
        angle = i * 2 * pi / 5
        bpy.ops.mesh.primitive_cone_add(radius1=0.06, depth=0.15, location=(
            0.18 * cos(angle), 0.18 * sin(angle), 0.6
        ))
        leaf = bpy.context.active_object
        leaf.name = f"strawberry_calyx_{i}"
        leaf.rotation_euler = (radians(-30), 0, angle + radians(90))
        calyx_parts.append(leaf)

    # Seeds (achenes) - small bumps on surface
    import random
    random.seed(42)
    seed_objects = []
    for _ in range(120):
        # Random point on sphere surface
        theta = random.uniform(0, 2 * pi)
        phi = random.uniform(0, pi * 0.9)  # Not on bottom
        r = 0.47
        x = r * sin(phi) * cos(theta)
        y = r * sin(phi) * sin(theta)
        z = r * cos(phi)

        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.012, segments=6, ring_count=4, location=(x, y, z))
        seed = bpy.context.active_object
        seed.name = f"strawberry_seed_{len(seed_objects)}"
        seed.scale = (1.0, 1.0, 0.5)
        bpy.ops.object.transform_apply(scale=True)
        seed_objects.append(seed)

    # Join all geometry
    all_geo = [body] + calyx_parts + seed_objects
    bpy.context.view_layer.objects.active = body
    for obj in all_geo:
        obj.select_set(True)
    bpy.ops.object.join()
    body = bpy.context.active_object
    body.name = "strawberry_v1"
    body.data.name = "strawberry_v1"
    collections["Geometry"].objects.link(body)
    if body.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(body)

    # ─── UV UNWRAP ───
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(66), island_margin=0.015, area_weight=0.5)
    bpy.ops.object.mode_set(mode='OBJECT')

    # ─── LOD1 ───
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    bpy.ops.object.duplicate(linked=False)
    lod1 = bpy.context.active_object
    lod1.name = "strawberry_LOD1_v1"
    lod1.data.name = "strawberry_LOD1_v1"
    collections["Geometry_LOD1"].objects.link(lod1)
    if lod1.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(lod1)
    body.select_set(False)

    # Decimate to ~50%
    dec = lod1.modifiers.new(name="Decimate_LOD1", type='DECIMATE')
    dec.ratio = 0.5
    dec.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = lod1
    bpy.ops.object.modifier_apply(modifier="Decimate_LOD1")

    # ─── MATERIAL ───
    mat = bpy.data.materials.new(name="mat_strawberry_v1")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (500, 0)

    principled = nodes.new('ShaderNodeBsdfPrincipled')
    principled.location = (0, 0)
    principled.inputs['Base Color'].default_value = (0.95, 0.2, 0.2, 1.0)
    principled.inputs['Metallic'].default_value = 0.0
    principled.inputs['Roughness'].default_value = 0.55
    # Specular removed in Blender 5.x - use IOR
    if 'IOR' in principled.inputs:
        principled.inputs['IOR'].default_value = 1.45
    if 'Subsurface Weight' in principled.inputs:
        principled.inputs['Subsurface Weight'].default_value = 0.15
    if 'Subsurface Radius' in principled.inputs:
        principled.inputs['Subsurface Radius'].default_value = (1.2, 0.3, 0.2)
    if 'Subsurface Color' in principled.inputs:
        principled.inputs['Subsurface Color'].default_value = (1.0, 0.4, 0.3, 1.0)

    # Texture nodes (procedural for template)
    tex_coord = nodes.new('ShaderNodeTexCoord')
    tex_coord.location = (-700, 0)

    mapping = nodes.new('ShaderNodeMapping')
    mapping.location = (-500, 0)
    mapping.inputs['Scale'].default_value = (1.0, 1.0, 1.0)

    # Base color with seed pattern
    base_tex = nodes.new('ShaderNodeTexImage')
    base_tex.location = (-300, 250)
    base_tex.label = "BaseColor"
    base_tex.image = bpy.data.images.new("tex_strawberry_basecolor_v1", 1024, 1024)

    # Normal map for seeds
    normal_tex = nodes.new('ShaderNodeTexImage')
    normal_tex.location = (-300, 50)
    normal_tex.label = "Normal"
    normal_tex.image = bpy.data.images.new("tex_strawberry_normal_v1", 1024, 1024)
    normal_tex.image.colorspace_settings.name = 'Non-Color'

    normal_map = nodes.new('ShaderNodeNormalMap')
    normal_map.location = (0, -150)

    # ORM
    orm_tex = nodes.new('ShaderNodeTexImage')
    orm_tex.location = (-300, -150)
    orm_tex.label = "ORM"
    orm_tex.image = bpy.data.images.new("tex_strawberry_orm_v1", 1024, 1024)
    orm_tex.image.colorspace_settings.name = 'Non-Color'

    separate_rgb = nodes.new('ShaderNodeSeparateColor')
    separate_rgb.location = (0, -250)

    # Link texture nodes
    links.new(tex_coord.outputs['UV'], mapping.inputs['Vector'])
    links.new(mapping.outputs['Vector'], base_tex.inputs['Vector'])
    links.new(mapping.outputs['Vector'], normal_tex.inputs['Vector'])
    links.new(mapping.outputs['Vector'], orm_tex.inputs['Vector'])
    links.new(base_tex.outputs['Color'], principled.inputs['Base Color'])
    links.new(normal_tex.outputs['Color'], normal_map.inputs['Color'])
    links.new(normal_map.outputs['Normal'], principled.inputs['Normal'])
    links.new(orm_tex.outputs['Color'], separate_rgb.inputs['Color'])
    links.new(separate_rgb.outputs['Red'], principled.inputs['Roughness'])
    links.new(separate_rgb.outputs['Green'], principled.inputs['Metallic'])
    # B channel (occlusion) - not directly connected in Blender 5.x

    # Calyx material (separate)
    calyx_mat = bpy.data.materials.new(name="mat_strawberry_calyx_v1")
    calyx_mat.use_nodes = True
    cnodes = calyx_mat.node_tree.nodes
    clinks = calyx_mat.node_tree.links
    cnodes.clear()

    coutput = cnodes.new('ShaderNodeOutputMaterial')
    coutput.location = (300, 0)
    cprincipled = cnodes.new('ShaderNodeBsdfPrincipled')
    cprincipled.location = (0, 0)
    cprincipled.inputs['Base Color'].default_value = (0.15, 0.45, 0.15, 1.0)
    cprincipled.inputs['Metallic'].default_value = 0.0
    cprincipled.inputs['Roughness'].default_value = 0.7
    if 'IOR' in cprincipled.inputs:
        cprincipled.inputs['IOR'].default_value = 1.45
    clinks.new(cprincipled.outputs['BSDF'], coutput.inputs['Surface'])

    # Assign materials (body gets main, calyx parts get calyx)
    # Since we joined, we need vertex groups or material slots
    body.data.materials.append(mat)
    body.data.materials.append(calyx_mat)

    # ─── FACIAL RIG (food_face_v1) ───
    bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
    armature = bpy.context.active_object
    armature.name = "arm_strawberry_face_v1"
    armature.data.name = "arm_strawberry_face_v1"
    collections["Rig"].objects.link(armature)
    if armature.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(armature)

    armature["rig_type"] = "food_face_v1"

    # Create bones
    bpy.ops.armature.select_all(action='SELECT')
    bpy.ops.armature.delete()

    bones_data = [
        ("root", (0, 0, 0), (0, 0, 0.1), None),
        ("face", (0, 0, 0.1), (0, 0, 0.3), "root"),
        ("eye_L", (-0.1, 0.12, 0.35), (0, 0, 0.05), "face"),
        ("eye_R", (0.1, 0.12, 0.35), (0, 0, 0.05), "face"),
        ("mouth", (0, -0.08, 0.28), (0, 0, 0.06), "face"),
        ("brow", (0, 0.1, 0.4), (0, 0, 0.08), "face"),
    ]

    for bname, head, tail_offset, parent_name in bones_data:
        bone = armature.data.edit_bones.new(bname)
        bone.head = Vector(head)
        bone.tail = Vector(head) + Vector(tail_offset)
        if parent_name:
            bone.parent = armature.data.edit_bones[parent_name]
            bone.use_connect = False

    bpy.ops.object.mode_set(mode='OBJECT')

    # Parent mesh to armature
    bpy.context.view_layer.objects.active = armature
    body.select_set(True)
    armature.select_set(True)
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')

    # Vertex groups
    for bname, _, _, _ in bones_data:
        if bname not in [vg.name for vg in body.vertex_groups]:
            body.vertex_groups.new(name=bname)

    # ─── STACKPOINTS ───
    stack_points = [
        ("StackPoint_Top", (0, 0, 0.58)),
        ("StackPoint_Bottom", (0, 0, -0.48)),
        ("StackPoint_Side_L", (-0.42, 0, 0.05)),
        ("StackPoint_Side_R", (0.42, 0, 0.05)),
        ("StackPoint_Front", (0, 0.4, 0.05)),
        ("StackPoint_Back", (0, -0.4, 0.05)),
    ]

    for name, loc in stack_points:
        sp = bpy.data.objects.new(name, None)
        sp.empty_display_type = 'SPHERE'
        sp.empty_display_size = 0.04
        sp.location = loc
        collections["StackPoints"].objects.link(sp)

    # ─── ANIMATIONS ───
    actions = {
        "idle": 60,
        "wobble": 30,
        "celebrate": 60,
        "react_drop": 20,
        "react_mutation": 40,
    }

    for aname, frames in actions.items():
        action = bpy.data.actions.new(name=aname)
        action.use_fake_user = True

        if armature.animation_data is None:
            armature.animation_data_create()
        armature.animation_data.action = action

        fstart, fend = 1, frames

        if aname == "idle":
            # Gentle breathing
            for bname in ["face", "mouth", "brow"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("location", frame=fstart)
                    bone.location.z += 0.003
                    bone.keyframe_insert("location", frame=fstart + frames // 2)
                    bone.location.z -= 0.006
                    bone.keyframe_insert("location", frame=fend)

        elif aname == "wobble":
            # Side-to-side wobble
            for bname in ["root", "face"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.z = radians(4)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 7)
                    bone.rotation_euler.z = radians(-4)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 15)
                    bone.rotation_euler.z = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "celebrate":
            # Jump + spin
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=fstart)
                root.location.z = 0.15
                root.keyframe_insert("location", frame=fstart + 15)
                root.location.z = 0
                root.keyframe_insert("location", frame=fstart + 30)
                root.keyframe_insert("rotation_euler", frame=fstart)
                root.rotation_euler.z = radians(360)
                root.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "react_drop":
            # Squash
            face = armature.pose.bones.get("face")
            if face:
                face.keyframe_insert("scale", frame=fstart)
                face.scale = (1.15, 1.15, 0.65)
                face.keyframe_insert("scale", frame=fstart + 5)
                face.scale = (1.0, 1.0, 1.0)
                face.keyframe_insert("scale", frame=fend)

        elif aname == "react_mutation":
            # Pulse
            for bname in ["root", "face", "eye_L", "eye_R"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("scale", frame=fstart)
                    bone.scale = (1.1, 1.1, 1.1)
                    bone.keyframe_insert("scale", frame=fstart + 10)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=fend)

        # Interpolation (safe for Blender 5.x)
        try:
            for fcu in action.fcurves:
                for kf in fcu.keyframe_points:
                    kf.interpolation = 'BEZIER'
        except AttributeError:
            pass

    # ─── REFERENCE CAMERA ───
    cam = bpy.data.objects.new("Camera_Reference", bpy.data.cameras.new("Camera_Reference"))
    cam.location = (1.2, -1.2, 0.8)
    cam.rotation_euler = (radians(55), 0, radians(45))
    collections["Cameras"].objects.link(cam)

    # ─── METADATA ───
    body["asset_category"] = "foods"
    body["asset_subcategory"] = "fruit"
    body["asset_rarity"] = "common"
    body["asset_name"] = "Strawberry"
    body["template_version"] = 1
    body["stack_point_count"] = 6
    body["tri_count_estimate"] = len(body.data.polygons) * 2

    armature["asset_category"] = "foods"
    armature["rig_type"] = "food_face_v1"
    armature["bone_count"] = 6

    # ─── SAVE ───
    output_path = os.path.abspath(output_path)
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=output_path)
    print(f"Saved strawberry prototype: {output_path}")


if __name__ == "__main__":
    argv = sys.argv
    if "--" in argv:
        idx = argv.index("--")
        args = argv[idx + 1:]
    else:
        args = argv[1:]

    parser = argparse.ArgumentParser()
    parser.add_argument("--output", required=True)
    parsed = parser.parse_args(args)

    create_strawberry_in_blender(parsed.output)