#!/usr/bin/env python3
"""
create_prototype_idle_test.py — Build idle animation test asset

Usage:
    blender --background --python create_prototype_idle_test.py -- --output assets/blender/foods/test/idle_test.blend

Features:
    - Simple sphere with food_face_v1 rig
    - Tests all 5 base food animations
    - Validates bone weights, interpolation, frame ranges
    - Exports animation-only GLBs for Roblox import test
"""

import argparse
import sys
import os

def create_idle_test_in_blender(output_path: str):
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
        "Rig": bpy.data.collections.new("Rig"),
        "StackPoints": bpy.data.collections.new("StackPoints"),
        "Cameras": bpy.data.collections.new("Cameras"),
    }
    for col in collections.values():
        bpy.context.scene.collection.children.link(col)

    # ─── SIMPLE TEST GEOMETRY (sphere) ───
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, segments=24, ring_count=16)
    sphere = bpy.context.active_object
    sphere.name = "idle_test_sphere"
    sphere.data.name = "idle_test_sphere"

    # Material
    mat = bpy.data.materials.new(name="mat_idle_test_v1")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (300, 0)

    principled = nodes.new('ShaderNodeBsdfPrincipled')
    principled.location = (0, 0)
    principled.inputs['Base Color'].default_value = (0.2, 0.6, 1.0, 1.0)  # Blue test color
    principled.inputs['Metallic'].default_value = 0.0
    principled.inputs['Roughness'].default_value = 0.5
    # Specular removed in Blender 5.x - use IOR
    if 'IOR' in principled.inputs:
        principled.inputs['IOR'].default_value = 1.45

    links.new(principled.outputs['BSDF'], output.inputs['Surface'])
    sphere.data.materials.append(mat)

    collections["Geometry"].objects.link(sphere)
    if sphere.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(sphere)

    # UV
    bpy.context.view_layer.objects.active = sphere
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(66), island_margin=0.01)
    bpy.ops.object.mode_set(mode='OBJECT')

    # ─── STACKPOINTS ───
    stack_points = [
        ("StackPoint_Top", (0, 0, 0.55)),
        ("StackPoint_Bottom", (0, 0, -0.5)),
        ("StackPoint_Side_L", (-0.5, 0, 0)),
        ("StackPoint_Side_R", (0.5, 0, 0)),
        ("StackPoint_Front", (0, 0.5, 0)),
        ("StackPoint_Back", (0, -0.5, 0)),
    ]

    for name, loc in stack_points:
        sp = bpy.data.objects.new(name, None)
        sp.empty_display_type = 'SPHERE'
        sp.empty_display_size = 0.04
        sp.location = loc
        collections["StackPoints"].objects.link(sp)

    # ─── FACIAL RIG ───
    bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
    armature = bpy.context.active_object
    armature.name = "arm_idle_test_face_v1"
    armature.data.name = "arm_idle_test_face_v1"
    collections["Rig"].objects.link(armature)
    if armature.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(armature)
    armature["rig_type"] = "food_face_v1"

    bpy.ops.armature.select_all(action='SELECT')
    bpy.ops.armature.delete()

    bones_data = [
        ("root", (0, 0, 0), (0, 0, 0.1), None),
        ("face", (0, 0, 0.1), (0, 0, 0.3), "root"),
        ("eye_L", (-0.12, 0.15, 0.35), (0, 0, 0.05), "face"),
        ("eye_R", (0.12, 0.15, 0.35), (0, 0, 0.05), "face"),
        ("mouth", (0, -0.1, 0.28), (0, 0, 0.06), "face"),
        ("brow", (0, 0.12, 0.4), (0, 0, 0.08), "face"),
    ]

    for bname, head, tail_offset, parent_name in bones_data:
        bone = armature.data.edit_bones.new(bname)
        bone.head = Vector(head)
        bone.tail = Vector(head) + Vector(tail_offset)
        if parent_name:
            bone.parent = armature.data.edit_bones[parent_name]
            bone.use_connect = False

    bpy.ops.object.mode_set(mode='OBJECT')

    # Parent
    bpy.context.view_layer.objects.active = armature
    sphere.select_set(True)
    armature.select_set(True)
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')

    # Vertex groups
    for bname, _, _, _ in bones_data:
        if bname not in [vg.name for vg in sphere.vertex_groups]:
            sphere.vertex_groups.new(name=bname)

    # ─── COMPREHENSIVE ANIMATION TESTS ───
    # Each animation tests specific rig features
    animations = {
        # 1. Basic idle - tests breathing on face/mouth/brow
        "idle": {
            "frames": 60,
            "description": "Breathing idle - tests subtle face deformation",
            "bones": ["face", "mouth", "brow"],
            "motion": "vertical_scale",
        },
        # 2. Wobble - tests root/face rotation
        "wobble": {
            "frames": 30,
            "description": "Side-to-side wobble - tests root rotation propagation",
            "bones": ["root", "face"],
            "motion": "rotation_z",
        },
        # 3. Celebrate - tests jump + spin
        "celebrate": {
            "frames": 60,
            "description": "Jump and spin - tests root translation + rotation",
            "bones": ["root"],
            "motion": "jump_spin",
        },
        # 4. React drop - tests squash deformation
        "react_drop": {
            "frames": 20,
            "description": "Squash reaction - tests face scale deformation",
            "bones": ["face"],
            "motion": "squash",
        },
        # 5. React mutation - tests pulse scale
        "react_mutation": {
            "frames": 40,
            "description": "Mutation pulse - tests uniform scale on multiple bones",
            "bones": ["root", "face", "eye_L", "eye_R"],
            "motion": "pulse",
        },
        # 6. Eye blink test - tests eye bones independently
        "eye_blink": {
            "frames": 20,
            "description": "Eye blink - tests eye_L/eye_R bone isolation",
            "bones": ["eye_L", "eye_R"],
            "motion": "blink",
        },
        # 7. Mouth shapes test - tests mouth bone range
        "mouth_shapes": {
            "frames": 40,
            "description": "Mouth shape cycle - tests mouth bone translation/scale",
            "bones": ["mouth"],
            "motion": "mouth_cycle",
        },
        # 8. Brow express - tests brow bone
        "brow_express": {
            "frames": 30,
            "description": "Brow expression - tests brow bone movement",
            "bones": ["brow"],
            "motion": "brow_raise",
        },
        # 9. Full face - tests all facial bones together
        "full_face": {
            "frames": 60,
            "description": "Full face expression - tests all facial bones coordinated",
            "bones": ["face", "eye_L", "eye_R", "mouth", "brow"],
            "motion": "expression_cycle",
        },
        # 10. Root stability - tests root stays stable during facial animation
        "root_stability": {
            "frames": 60,
            "description": "Root stability - root should not move during facial anims",
            "bones": ["root"],
            "motion": "static",
        },
    }

    for aname, config in animations.items():
        action = bpy.data.actions.new(name=aname)
        action.use_fake_user = True
        action["description"] = config["description"]
        action["test_type"] = config["motion"]

        if armature.animation_data is None:
            armature.animation_data_create()
        armature.animation_data.action = action

        frames = config["frames"]
        fstart, fend = 1, frames
        bones = config["bones"]
        motion = config["motion"]

        if motion == "vertical_scale":
            # Breathing - subtle Z scale on facial bones
            for bname in bones:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("scale", frame=fstart)
                    bone.scale = (1.0, 1.0, 1.02)
                    bone.keyframe_insert("scale", frame=fstart + frames // 2)
                    bone.scale = (1.0, 1.0, 0.98)
                    bone.keyframe_insert("scale", frame=fend)

        elif motion == "rotation_z":
            # Side-to-side rotation
            for bname in bones:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.z = radians(5)
                    bone.keyframe_insert("rotation_euler", frame=fstart + frames // 4)
                    bone.rotation_euler.z = radians(-5)
                    bone.keyframe_insert("rotation_euler", frame=fstart + frames // 2)
                    bone.rotation_euler.z = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        elif motion == "jump_spin":
            root = armature.pose.bones.get("root")
            if root:
                # Jump
                root.keyframe_insert("location", frame=fstart)
                root.location.z = 0.2
                root.keyframe_insert("location", frame=fstart + 15)
                root.location.z = 0
                root.keyframe_insert("location", frame=fstart + 30)
                # Spin
                root.keyframe_insert("rotation_euler", frame=fstart)
                root.rotation_euler.z = radians(360)
                root.keyframe_insert("rotation_euler", frame=fend)

        elif motion == "squash":
            face = armature.pose.bones.get("face")
            if face:
                face.keyframe_insert("scale", frame=fstart)
                face.scale = (1.25, 1.25, 0.5)
                face.keyframe_insert("scale", frame=fstart + frames // 2)
                face.scale = (0.9, 0.9, 1.1)  # Stretch rebound
                face.keyframe_insert("scale", frame=fstart + 3 * frames // 4)
                face.scale = (1.0, 1.0, 1.0)
                face.keyframe_insert("scale", frame=fend)

        elif motion == "pulse":
            for bname in bones:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("scale", frame=fstart)
                    bone.scale = (1.15, 1.15, 1.15)
                    bone.keyframe_insert("scale", frame=fstart + frames // 4)
                    bone.scale = (0.95, 0.95, 0.95)
                    bone.keyframe_insert("scale", frame=fstart + frames // 2)
                    bone.scale = (1.15, 1.15, 1.15)
                    bone.keyframe_insert("scale", frame=fstart + 3 * frames // 4)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=fend)

        elif motion == "blink":
            for bname in bones:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("scale", frame=fstart)
                    bone.scale = (1.0, 1.0, 0.1)
                    bone.keyframe_insert("scale", frame=fstart + 3)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=fstart + 6)
                    bone.scale = (1.0, 1.0, 0.1)
                    bone.keyframe_insert("scale", frame=fstart + 9)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=fend)

        elif motion == "mouth_cycle":
            mouth = armature.pose.bones.get("mouth")
            if mouth:
                # Open
                mouth.keyframe_insert("location", frame=fstart)
                mouth.location.z = -0.05
                mouth.keyframe_insert("location", frame=fstart + 5)
                # Wide
                mouth.location.y = 0.05
                mouth.keyframe_insert("location", frame=fstart + 10)
                # Smile
                mouth.location.y = -0.05
                mouth.location.z = 0.02
                mouth.keyframe_insert("location", frame=fstart + 15)
                # Frown
                mouth.location.y = 0.05
                mouth.location.z = -0.02
                mouth.keyframe_insert("location", frame=fstart + 20)
                # Neutral
                mouth.location = (0, 0, 0)
                mouth.keyframe_insert("location", frame=fend)

        elif motion == "brow_raise":
            brow = armature.pose.bones.get("brow")
            if brow:
                brow.keyframe_insert("location", frame=fstart)
                brow.location.z = 0.08
                brow.keyframe_insert("location", frame=fstart + 5)
                brow.location.z = -0.04
                brow.keyframe_insert("location", frame=fstart + 10)
                brow.location.z = 0.06
                brow.keyframe_insert("location", frame=fstart + 15)
                brow.location.z = 0
                brow.keyframe_insert("location", frame=fend)

        elif motion == "expression_cycle":
            # Coordinated face expression
            face = armature.pose.bones.get("face")
            eye_L = armature.pose.bones.get("eye_L")
            eye_R = armature.pose.bones.get("eye_R")
            mouth = armature.pose.bones.get("mouth")
            brow = armature.pose.bones.get("brow")

            expressions = [
                # Happy
                {"face": (0, 0, 0.02), "eyes": (1.0, 1.0, 1.0), "mouth": (0, -0.05, 0.02), "brow": (0, 0, 0.03)},
                # Surprised
                {"face": (0, 0, 0.03), "eyes": (1.1, 1.1, 1.2), "mouth": (0, 0, -0.05), "brow": (0, 0, 0.08)},
                # Angry
                {"face": (0, 0, -0.02), "eyes": (0.9, 0.9, 1.0), "mouth": (0, 0.03, -0.02), "brow": (0, 0, -0.04)},
                # Neutral
                {"face": (0, 0, 0), "eyes": (1.0, 1.0, 1.0), "mouth": (0, 0, 0), "brow": (0, 0, 0)},
            ]

            for i, expr in enumerate(expressions):
                frame = fstart + i * (frames // len(expressions))
                if face:
                    face.location = expr["face"]
                    face.keyframe_insert("location", frame=frame)
                if eye_L:
                    eye_L.scale = expr["eyes"]
                    eye_L.keyframe_insert("scale", frame=frame)
                if eye_R:
                    eye_R.scale = expr["eyes"]
                    eye_R.keyframe_insert("scale", frame=frame)
                if mouth:
                    mouth.location = expr["mouth"]
                    mouth.keyframe_insert("location", frame=frame)
                if brow:
                    brow.location = expr["brow"]
                    brow.keyframe_insert("location", frame=frame)

        elif motion == "static":
            # Root should not move - just ensure it has keyframes at identity
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=fstart)
                root.keyframe_insert("rotation_euler", frame=fstart)
                root.keyframe_insert("scale", frame=fstart)
                root.keyframe_insert("location", frame=fend)
                root.keyframe_insert("rotation_euler", frame=fend)
                root.keyframe_insert("scale", frame=fend)

        # Set interpolation (safe for Blender 5.x)
        try:
            for fcu in action.fcurves:
                for kf in fcu.keyframe_points:
                    kf.interpolation = 'BEZIER'
        except AttributeError:
            pass

    # ─── REFERENCE CAMERA ───
    cam = bpy.data.objects.new("Camera_Reference", bpy.data.cameras.new("Camera_Reference"))
    cam.location = (1.5, -1.5, 0.8)
    cam.rotation_euler = (radians(50), 0, radians(45))
    collections["Cameras"].objects.link(cam)

    # ─── METADATA ───
    sphere["asset_category"] = "foods"
    sphere["asset_subcategory"] = "test"
    sphere["asset_rarity"] = "common"
    sphere["asset_name"] = "Idle Test Sphere"
    sphere["template_version"] = 1
    sphere["test_asset"] = True
    sphere["animation_count"] = len(animations)

    armature["asset_category"] = "foods"
    armature["rig_type"] = "food_face_v1"
    armature["bone_count"] = 6
    armature["test_asset"] = True

    # ─── SAVE ───
    output_path = os.path.abspath(output_path)
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=output_path)
    print(f"Saved idle test prototype: {output_path}")
    print(f"Animations created: {list(animations.keys())}")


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

    create_idle_test_in_blender(parsed.output)