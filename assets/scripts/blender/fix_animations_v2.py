#!/usr/bin/env python3
"""
Fix Animations v2 - Properly create keyframes for all prototypes
Uses correct armature names and Blender 5.3 compatible API
"""

import bpy
import sys
from math import radians

def fix_animations_for_armature(armature_name, bone_names, action_defs):
    """Fix animations for a specific armature"""
    arm = bpy.data.objects.get(armature_name)
    if not arm or arm.type != 'ARMATURE':
        print(f"Armature '{armature_name}' not found")
        return False

    # Clear existing animation data
    if arm.animation_data:
        arm.animation_data_clear()

    for aname, defn in action_defs.items():
        action = bpy.data.actions.new(name=aname)
        action.use_fake_user = True

        if arm.animation_data is None:
            arm.animation_data_create()
        arm.animation_data.action = action

        fstart, fend = 1, defn["frames"]

        if defn["type"] == "breathing":
            for bname in defn["bones"]:
                bone = arm.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("location", frame=fstart)
                    bone.location.z += 0.003
                    bone.keyframe_insert("location", frame=fstart + fend // 2)
                    bone.location.z -= 0.006
                    bone.keyframe_insert("location", frame=fend)
                    bone.location.z = 0

        elif defn["type"] == "side_to_side":
            for bname in defn["bones"]:
                bone = arm.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.z = radians(4)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 7)
                    bone.rotation_euler.z = radians(-4)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 15)
                    bone.rotation_euler.z = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)
                    bone.rotation_euler = (0, 0, 0)

        elif defn["type"] == "jump_spin":
            root = arm.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=fstart)
                root.location.z = 0.15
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

        # Verify fcurves were created (Blender 5.3 compatible)
        try:
            fc_count = len(action.fcurves)
        except AttributeError:
            fc_count = len([f for f in action.fcurves]) if hasattr(action, 'fcurves') else 0
        print(f"  Action '{aname}': {fc_count} fcurves created")

    return True

def main():
    # Define armatures and their animations
    armatures = {
        "arm_strawberry_face_v1": {  # strawberry, idle_test, frozen_strawberry
            "bones": ["root", "face", "eye_L", "eye_R", "mouth", "brow"],
            "actions": {
                "idle": {"frames": 60, "bones": ["face", "mouth", "brow"], "type": "breathing"},
                "wobble": {"frames": 30, "bones": ["root", "face"], "type": "side_to_side"},
                "celebrate": {"frames": 60, "bones": ["root"], "type": "jump_spin"},
                "react_drop": {"frames": 20, "bones": ["face"], "type": "squash"},
                "react_mutation": {"frames": 40, "bones": ["root", "face", "eye_L", "eye_R"], "type": "pulse"},
                # Idle test extra actions
                "brow_express": {"frames": 30, "bones": ["brow"], "type": "breathing"},
                "eye_blink": {"frames": 20, "bones": ["eye_L", "eye_R"], "type": "breathing"},
                "mouth_shapes": {"frames": 40, "bones": ["mouth"], "type": "breathing"},
                "full_face": {"frames": 60, "bones": ["face", "mouth", "brow", "eye_L", "eye_R"], "type": "pulse"},
                "root_stability": {"frames": 30, "bones": ["root"], "type": "side_to_side"},
            }
        },
        "arm_corgi_quadruped_v1": {  # corgi
            "bones": ["root", "hips", "spine_01", "spine_02", "neck", "head", "ear_L", "ear_R",
                      "shoulder_L", "upper_arm_L", "lower_arm_L", "paw_L",
                      "shoulder_R", "upper_arm_R", "lower_arm_R", "paw_R",
                      "hip_L", "upper_leg_L", "lower_leg_L", "paw_L",
                      "hip_R", "upper_leg_R", "lower_leg_R", "paw_R",
                      "tail_01", "tail_02", "tail_03"],
            "actions": {
                "idle": {"frames": 60, "bones": ["spine_01", "spine_02", "head"], "type": "breathing"},
                "walk": {"frames": 30, "bones": ["root", "hips", "shoulder_L", "shoulder_R", "hip_L", "hip_R"], "type": "side_to_side"},
                "run": {"frames": 20, "bones": ["root", "hips", "spine_01"], "type": "jump_spin"},
                "jump": {"frames": 30, "bones": ["root"], "type": "jump_spin"},
                "celebrate": {"frames": 60, "bones": ["root", "head", "tail_01"], "type": "jump_spin"},
                "sleep": {"frames": 60, "bones": ["spine_01", "head"], "type": "breathing"},
                "react_drop": {"frames": 20, "bones": ["spine_01", "head"], "type": "squash"},
                "react_mutation": {"frames": 40, "bones": ["root", "spine_01", "head", "tail_01"], "type": "pulse"},
                "evolve": {"frames": 60, "bones": ["root", "spine_01", "head"], "type": "pulse"},
                "skill_activate": {"frames": 40, "bones": ["root", "head", "spine_01"], "type": "pulse"},
            }
        },
    }

    for arm_name, data in armatures.items():
        print(f"Fixing animations for {arm_name}...")
        fix_animations_for_armature(arm_name, data["bones"], data["actions"])

    # Save all open files (we need to process each file separately)
    print("Done fixing animations")

if __name__ == "__main__":
    main()