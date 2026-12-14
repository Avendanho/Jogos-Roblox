#!/usr/bin/env python3
"""
create_food_template.py — Generate food_template.blend with parametric structure

Usage:
    python create_food_template.py --output assets/blender/templates/food_template.blend
    blender --background --python create_food_template.py -- --output assets/blender/templates/food_template.blend

Template includes:
    - Base geometry (parametric primitive)
    - Facial rig (food_face_v1: 6 bones)
    - StackPoints (Top, Bottom, Side_L, Side_R, Front, Back)
    - Material template (PBR node group)
    - UV layout (0-1 space, packed)
    - Animation actions (idle, wobble, celebrate, react_drop, react_mutation)
    - Collections organized
    - Custom properties for metadata
"""

import argparse
import sys
import os

# This script runs INSIDE Blender
def create_food_template_in_blender(output_path: str):
    import bpy
    import bmesh
    from mathutils import Vector, Euler, Matrix
    from math import radians

    # Clear scene
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()

    # Set units
    bpy.context.scene.unit_settings.system = 'METRIC'
    bpy.context.scene.unit_settings.scale_length = 0.01  # 1 Blender unit = 1 cm (Roblox stud)

    # ─── Helper: Create object in specific collection ───
    def create_in_collection(obj, collection_name):
        """Link object to custom collection and remove from scene collection"""
        coll = collections[collection_name]
        coll.objects.link(obj)
        # Remove from scene collection if present
        if obj.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(obj)

    # ─── Create Collections ───
    collections = {
        "Geometry": bpy.data.collections.new("Geometry"),
        "Rig": bpy.data.collections.new("Rig"),
        "StackPoints": bpy.data.collections.new("StackPoints"),
        "Cameras": bpy.data.collections.new("Cameras"),
        "Reference": bpy.data.collections.new("Reference"),
    }
    for col in collections.values():
        bpy.context.scene.collection.children.link(col)

    # ─── Base Geometry (Parametric Food Shape) ───
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, segments=16, ring_count=12)
    base_mesh = bpy.context.active_object
    base_mesh.name = "food_base_v1"
    base_mesh.data.name = "food_base_v1"
    create_in_collection(base_mesh, "Geometry")

    # Modify to food-like shape (slightly flattened sphere)
    base_mesh.scale = (1.0, 1.0, 0.85)
    bpy.ops.object.transform_apply(scale=True)

    # Add subtle subdivision for smoother deformation
    mod = base_mesh.modifiers.new(name="Subdiv", type='SUBSURF')
    mod.levels = 1
    mod.render_levels = 2
    mod.subdivision_type = 'CATMULL_CLARK'

    # ─── UV Unwrap ───
    bpy.context.view_layer.objects.active = base_mesh
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(66), island_margin=0.02, area_weight=0.5)
    bpy.ops.object.mode_set(mode='OBJECT')

    # ─── Material Template ───
    mat = bpy.data.materials.new(name="mat_food_template_v1")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links

    # Clear default
    nodes.clear()

    # Create nodes
    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (400, 0)

    principled = nodes.new('ShaderNodeBsdfPrincipled')
    principled.location = (0, 0)
    principled.inputs['Base Color'].default_value = (1.0, 0.4, 0.3, 1.0)  # Strawberry red
    principled.inputs['Metallic'].default_value = 0.0
    principled.inputs['Roughness'].default_value = 0.6
    # Specular handling for Blender 5.x (Specular input removed, use IOR)
    if 'IOR' in principled.inputs:
        principled.inputs['IOR'].default_value = 1.45

    # Texture nodes (placeholder - will be overridden per food)
    tex_coord = nodes.new('ShaderNodeTexCoord')
    tex_coord.location = (-600, 0)

    mapping = nodes.new('ShaderNodeMapping')
    mapping.location = (-400, 0)

    # Base Color texture
    base_tex = nodes.new('ShaderNodeTexImage')
    base_tex.location = (-200, 200)
    base_tex.label = "BaseColor"
    base_tex.image = bpy.data.images.new("tex_food_basecolor_v1", 1024, 1024)

    # Normal texture
    normal_tex = nodes.new('ShaderNodeTexImage')
    normal_tex.location = (-200, 0)
    normal_tex.label = "Normal"
    normal_tex.image = bpy.data.images.new("tex_food_normal_v1", 1024, 1024)
    normal_tex.image.colorspace_settings.name = 'Non-Color'

    normal_map = nodes.new('ShaderNodeNormalMap')
    normal_map.location = (0, -200)

    # ORM texture (Occlusion, Roughness, Metallic)
    orm_tex = nodes.new('ShaderNodeTexImage')
    orm_tex.location = (-200, -200)
    orm_tex.label = "ORM"
    orm_tex.image = bpy.data.images.new("tex_food_orm_v1", 1024, 1024)
    orm_tex.image.colorspace_settings.name = 'Non-Color'

    separate_rgb = nodes.new('ShaderNodeSeparateColor')
    separate_rgb.location = (0, -300)

    # Connections
    links.new(tex_coord.outputs['UV'], mapping.inputs['Vector'])
    links.new(mapping.outputs['Vector'], base_tex.inputs['Vector'])
    links.new(mapping.outputs['Vector'], normal_tex.inputs['Vector'])
    links.new(mapping.outputs['Vector'], orm_tex.inputs['Vector'])

    links.new(base_tex.outputs['Color'], principled.inputs['Base Color'])
    links.new(normal_tex.outputs['Color'], normal_map.inputs['Color'])
    links.new(normal_map.outputs['Normal'], principled.inputs['Normal'])

    links.new(orm_tex.outputs['Color'], separate_rgb.inputs['Color'])
    links.new(separate_rgb.outputs['Red'], principled.inputs['Roughness'])    # R = Roughness
    links.new(separate_rgb.outputs['Green'], principled.inputs['Metallic'])   # G = Metallic
    # B channel (occlusion) - not directly connected in Blender 5.x Principled BSDF
    # Could be used with Ambient Occlusion node in compositor or shader mix

    links.new(principled.outputs['BSDF'], output.inputs['Surface'])

    # Assign material
    if base_mesh.data.materials:
        base_mesh.data.materials[0] = mat
    else:
        base_mesh.data.materials.append(mat)

    # ─── Facial Rig (food_face_v1) ───
    # Bones: root, face, eye_L, eye_R, mouth, brow
    bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
    armature = bpy.context.active_object
    armature.name = "arm_food_face_v1"
    armature.data.name = "arm_food_face_v1"
    create_in_collection(armature, "Rig")

    # Set custom property for rig type
    armature["rig_type"] = "food_face_v1"

    # Edit bones
    bpy.ops.armature.select_all(action='SELECT')
    bpy.ops.armature.delete()

    bones_data = [
        ("root", (0, 0, 0), (0, 0, 0.1), None),
        ("face", (0, 0, 0.1), (0, 0, 0.3), "root"),
        ("eye_L", (-0.12, 0.15, 0.35), (0, 0, 0.05), "face"),
        ("eye_R", (0.12, 0.15, 0.35), (0, 0, 0.05), "face"),
        ("mouth", (0, -0.1, 0.25), (0, 0, 0.08), "face"),
        ("brow", (0, 0.1, 0.4), (0, 0, 0.1), "face"),
    ]

    for bname, head, tail_offset, parent_name in bones_data:
        bone = armature.data.edit_bones.new(bname)
        bone.head = Vector(head)
        bone.tail = Vector((head[0], head[1], head[2])) + Vector(tail_offset)
        if parent_name:
            bone.parent = armature.data.edit_bones[parent_name]
            bone.use_connect = False

    bpy.ops.object.mode_set(mode='OBJECT')

    # ─── Vertex Groups & Weight Paint ───
    # Parent mesh to armature with automatic weights
    bpy.context.view_layer.objects.active = armature
    base_mesh.select_set(True)
    armature.select_set(True)
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')

    # Refine weights for facial bones
    bpy.context.view_layer.objects.active = base_mesh
    bpy.ops.object.mode_set(mode='WEIGHT_PAINT')

    # Ensure vertex groups exist for all bones
    for bname, _, _, _ in bones_data:
        if bname not in [vg.name for vg in base_mesh.vertex_groups]:
            base_mesh.vertex_groups.new(name=bname)

    bpy.ops.object.mode_set(mode='OBJECT')

    # ─── StackPoints ───
    # Top (primary stack position)
    sp_top = bpy.data.objects.new("StackPoint_Top", None)
    sp_top.empty_display_type = 'SPHERE'
    sp_top.empty_display_size = 0.05
    sp_top.location = (0, 0, 0.55)
    create_in_collection(sp_top, "StackPoints")

    # Bottom (base)
    sp_bot = bpy.data.objects.new("StackPoint_Bottom", None)
    sp_bot.empty_display_type = 'SPHERE'
    sp_bot.empty_display_size = 0.05
    sp_bot.location = (0, 0, -0.45)
    create_in_collection(sp_bot, "StackPoints")

    # Side attachment points
    for name, loc in [
        ("StackPoint_Side_L", (-0.45, 0, 0.05)),
        ("StackPoint_Side_R", (0.45, 0, 0.05)),
        ("StackPoint_Front", (0, 0.4, 0.05)),
        ("StackPoint_Back", (0, -0.4, 0.05)),
    ]:
        sp = bpy.data.objects.new(name, None)
        sp.empty_display_type = 'SPHERE'
        sp.empty_display_size = 0.04
        sp.location = loc
        create_in_collection(sp, "StackPoints")

    # ─── Reference Camera ───
    cam = bpy.data.objects.new("Camera_Reference", bpy.data.cameras.new("Camera_Reference"))
    cam.location = (1.5, -1.5, 1.0)
    cam.rotation_euler = (radians(60), 0, radians(45))
    create_in_collection(cam, "Cameras")

    # ─── Animation Actions ───
    action_names = ["idle", "wobble", "celebrate", "react_drop", "react_mutation"]

    for aname in action_names:
        action = bpy.data.actions.new(name=aname)
        action.use_fake_user = True

        # Assign to armature
        if armature.animation_data is None:
            armature.animation_data_create()
        armature.animation_data.action = action

        # Create keyframes for each bone
        frame_start = 1
        if aname == "idle":
            frame_end = 60  # 2 seconds at 30fps
            # Subtle breathing
            for bone_name in ["face", "mouth", "brow"]:
                bone = armature.pose.bones.get(bone_name)
                if bone:
                    bone.keyframe_insert("location", frame=frame_start)
                    bone.location.z += 0.005
                    bone.keyframe_insert("location", frame=frame_start + 30)
                    bone.location.z -= 0.01
                    bone.keyframe_insert("location", frame=frame_end)
        elif aname == "wobble":
            frame_end = 30
            # Side-to-side wobble
            for bone_name in ["root", "face"]:
                bone = armature.pose.bones.get(bone_name)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=frame_start)
                    bone.rotation_euler.z = radians(5)
                    bone.keyframe_insert("rotation_euler", frame=frame_start + 7)
                    bone.rotation_euler.z = radians(-5)
                    bone.keyframe_insert("rotation_euler", frame=frame_start + 15)
                    bone.rotation_euler.z = 0
                    bone.keyframe_insert("rotation_euler", frame=frame_end)
        elif aname == "celebrate":
            frame_end = 60
            # Jump + spin
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=frame_start)
                root.location.z = 0.2
                root.keyframe_insert("location", frame=frame_start + 15)
                root.location.z = 0
                root.keyframe_insert("location", frame=frame_start + 30)
                root.keyframe_insert("rotation_euler", frame=frame_start)
                root.rotation_euler.z = radians(360)
                root.keyframe_insert("rotation_euler", frame=frame_end)
        elif aname == "react_drop":
            frame_end = 20
            # Squash
            face = armature.pose.bones.get("face")
            if face:
                face.keyframe_insert("scale", frame=frame_start)
                face.scale = (1.2, 1.2, 0.6)
                face.keyframe_insert("scale", frame=frame_start + 5)
                face.scale = (1.0, 1.0, 1.0)
                face.keyframe_insert("scale", frame=frame_end)
        elif aname == "react_mutation":
            frame_end = 40
            # Glow pulse (scale + color would be shader)
            for bone_name in ["root", "face", "eye_L", "eye_R"]:
                bone = armature.pose.bones.get(bone_name)
                if bone:
                    bone.keyframe_insert("scale", frame=frame_start)
                    bone.scale = (1.1, 1.1, 1.1)
                    bone.keyframe_insert("scale", frame=frame_start + 10)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=frame_end)

        # Set interpolation to BEZIER
        try:
            for fcu in action.fcurves:
                for kf in fcu.keyframe_points:
                    kf.interpolation = 'BEZIER'
        except AttributeError:
            pass  # Action may not have fcurves in some Blender versions

    # ─── Custom Properties for Metadata ───
    base_mesh["asset_category"] = "foods"
    base_mesh["asset_rarity"] = "common"
    base_mesh["template_version"] = 1
    base_mesh["stack_point_count"] = 6

    armature["asset_category"] = "foods"
    armature["rig_type"] = "food_face_v1"
    armature["bone_count"] = 6

    # ─── Save ───
    output_path = os.path.abspath(output_path)
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=output_path)
    print(f"Saved food template: {output_path}")


# ─── CLI Entry Point ───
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

    create_food_template_in_blender(parsed.output)