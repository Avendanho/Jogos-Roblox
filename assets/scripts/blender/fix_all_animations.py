#!/usr/bin/env python3
"""
Fix All Animations - Process each file with correct armature (Blender 5.3 compatible)
"""

import bpy
import os
from math import radians


def fix_file_animations(filepath, armature_name, actions_def):
    """Fix animations in a specific file"""
    print(f"Processing {filepath}...")
    bpy.ops.wm.open_mainfile(filepath=filepath)

    arm = bpy.data.objects.get(armature_name)
    if not arm or arm.type != 'ARMATURE':
        print(f"  Armature '{armature_name}' not found!")
        return False

    # Remove ALL existing actions to prevent .001 duplicates
    to_remove = list(bpy.data.actions)
    for act in to_remove:
        bpy.data.actions.remove(act)

    # Clear existing animation data
    if arm.animation_data:
        arm.animation_data_clear()

    # Create a slot for this armature if needed
    for aname, defn in actions_def.items():
        action = bpy.data.actions.new(name=aname)
        action.use_fake_user = True

        # Add slot for this armature (Blender 5.3: slot identifier = "OB" + object name)
        slot = action.slots.new(name="OB" + armature_name, id_type='OBJECT')

        if arm.animation_data is None:
            arm.animation_data_create()
        arm.animation_data.action = action

        fstart, fend = 1, defn["frames"]

        if defn["type"] == "breathing":
            for bname in defn["bones"]:
                bone = arm.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("location", frame=fstart)
                    bone.location.z += defn.get("amplitude", 0.003)
                    bone.keyframe_insert("location", frame=fstart + fend // 2)
                    bone.location.z -= defn.get("amplitude", 0.003) * 2
                    bone.keyframe_insert("location", frame=fend)
                    bone.location.z = 0

        elif defn["type"] == "side_to_side":
            for bname in defn["bones"]:
                bone = arm.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    angle = defn.get("angle", 4)
                    bone.rotation_euler.z = radians(angle)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 7)
                    bone.rotation_euler.z = radians(-angle)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 15)
                    bone.rotation_euler.z = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)
                    bone.rotation_euler = (0, 0, 0)

        elif defn["type"] == "jump_spin":
            root = arm.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=fstart)
                root.location.z = defn.get("height", 0.15)
                root.keyframe_insert("location", frame=fstart + 15)
                root.location.z = 0
                root.keyframe_insert("location", frame=fstart + 30)
                root.keyframe_insert("rotation_euler", frame=fstart)
                root.rotation_euler.z = radians(360)
                root.keyframe_insert("rotation_euler", frame=fend)
                root.location = (0, 0, 0)
                root.rotation_euler = (0, 0, 0)

        elif defn["type"] == "squash":
            face = arm.pose.bones.get("face")
            if face:
                face.keyframe_insert("scale", frame=fstart)
                face.scale = (1.15, 1.15, 0.65)
                face.keyframe_insert("scale", frame=fstart + 5)
                face.scale = (1.0, 1.0, 1.0)
                face.keyframe_insert("scale", frame=fend)
                face.scale = (1, 1, 1)

        elif defn["type"] == "pulse":
            for bname in defn["bones"]:
                bone = arm.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("scale", frame=fstart)
                    bone.scale = (1.1, 1.1, 1.1)
                    bone.keyframe_insert("scale", frame=fstart + fend // 2)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=fend)
                    bone.scale = (1, 1, 1)

        # Verify - just check action has slots
        try:
            slot_count = len(action.slots)
            print(f"  {aname}: {slot_count} slot(s), {len(action.layers)} layer(s)")
        except Exception as e:
            print(f"  {aname}: created (verification skipped)")

    # Save
    bpy.ops.wm.save_mainfile()
    print(f"  Saved")
    return True


def main():
    base = r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\blender"

    # Food face rig animations (strawberry, idle_test, frozen_strawberry)
    food_actions = {
        "idle": {"frames": 60, "bones": ["face", "mouth", "brow"], "type": "breathing"},
        "wobble": {"frames": 30, "bones": ["root", "face"], "type": "side_to_side", "angle": 4},
        "celebrate": {"frames": 60, "bones": ["root"], "type": "jump_spin", "height": 0.15},
        "react_drop": {"frames": 20, "bones": ["face"], "type": "squash"},
        "react_mutation": {"frames": 40, "bones": ["root", "face", "eye_L", "eye_R"], "type": "pulse"},
        # Idle test extra
        "brow_express": {"frames": 30, "bones": ["brow"], "type": "breathing"},
        "eye_blink": {"frames": 20, "bones": ["eye_L", "eye_R"], "type": "breathing"},
        "mouth_shapes": {"frames": 40, "bones": ["mouth"], "type": "breathing"},
        "full_face": {"frames": 60, "bones": ["face", "mouth", "brow", "eye_L", "eye_R"], "type": "pulse"},
        "root_stability": {"frames": 30, "bones": ["root"], "type": "side_to_side", "angle": 2},
    }

    # Corgi quadruped animations
    corgi_actions = {
        "idle": {"frames": 60, "bones": ["spine_01", "spine_02", "head"], "type": "breathing", "amplitude": 0.005},
        "walk": {"frames": 30, "bones": ["root", "hips", "shoulder_L", "shoulder_R", "hip_L", "hip_R"], "type": "side_to_side", "angle": 10},
        "run": {"frames": 20, "bones": ["root", "hips", "spine_01"], "type": "jump_spin", "height": 0.1},
        "jump": {"frames": 30, "bones": ["root"], "type": "jump_spin", "height": 0.3},
        "celebrate": {"frames": 60, "bones": ["root", "head", "tail_01"], "type": "jump_spin", "height": 0.2},
        "sleep": {"frames": 60, "bones": ["spine_01", "head"], "type": "breathing", "amplitude": 0.002},
        "react_drop": {"frames": 20, "bones": ["spine_01", "head"], "type": "squash"},
        "react_mutation": {"frames": 40, "bones": ["root", "spine_01", "head", "tail_01"], "type": "pulse"},
        "evolve": {"frames": 60, "bones": ["root", "spine_01", "head"], "type": "pulse"},
        "skill_activate": {"frames": 40, "bones": ["root", "head", "spine_01"], "type": "pulse"},
    }

    files = [
        (f"{base}\\foods\\fruit\\common\\strawberry.blend", "arm_strawberry_face_v1", food_actions),
        (f"{base}\\foods\\special\\legendary\\golden_burger.blend", "arm_golden_burger_face_v1", food_actions),
        (f"{base}\\pets\\quadruped\\common\\corgi.blend", "arm_corgi_quadruped_v1", corgi_actions),
        (f"{base}\\food\\common\\idle_test.blend", "arm_idle_test_face_v1", food_actions),
        (f"{base}\\mutations\\frozen\\frozen_strawberry.blend", "arm_strawberry_frozen_face_v1", food_actions),
    ]

    for filepath, arm_name, actions in files:
        if os.path.exists(filepath):
            fix_file_animations(filepath, arm_name, actions)
        else:
            print(f"NOT FOUND: {filepath}")


if __name__ == "__main__":
    main()