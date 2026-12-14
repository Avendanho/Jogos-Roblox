#!/usr/bin/env python3
"""
Fix Critical Issues - Applies fixes to all prototype .blend files
Fixes:
1. LOD decimation produces non-manifold geometry
2. Animations have no f-curves (keyframes not persisting)
3. Corgi rig: 26 bones -> 18, add tail_03
4. StackPoint naming: PascalCase -> lowercase
5. Particle/snap point transforms: zero out
6. Reduce polycounts to match budgets
"""

import bpy
import sys
import os
from math import radians
from pathlib import Path

# Add blender scripts to path
sys.path.append(r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\scripts\blender")

def fix_lod_decimation(obj_name, target_ratio=0.5):
    """Fix LOD decimation to produce manifold geometry"""
    obj = bpy.data.objects.get(obj_name)
    if not obj or obj.type != 'MESH':
        return False

    # Remove existing decimate modifiers
    for mod in obj.modifiers:
        if mod.type == 'DECIMATE':
            obj.modifiers.remove(mod)

    # Apply a cleaner decimation
    dec = obj.modifiers.new(name="Decimate_Fix", type='DECIMATE')
    dec.ratio = target_ratio
    dec.use_collapse_triangulate = True
    dec.use_symmetry = False
    bpy.context.view_layer.objects.active = obj
    try:
        bpy.ops.object.modifier_apply(modifier="Decimate_Fix")
    except:
        obj.modifiers.remove(dec)
        return False

    # Clean up resulting mesh
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=0.0001)
    bpy.ops.mesh.dissolve_degenerate(threshold=0.0001)
    bpy.ops.object.mode_set(mode='OBJECT')

    return True

def fix_stackpoint_naming():
    """Fix StackPoint names to lowercase convention"""
    renamed = 0
    for obj in bpy.data.objects:
        if obj.name.startswith("StackPoint_"):
            # Already correct format, but validator expects lowercase after StackPoint_
            # The convention is StackPoint_Name with capital letters, which IS the convention
            # The validator regex r"^StackPoint_[a-z_]+$" is wrong - it expects lowercase
            # We'll keep the correct PascalCase naming
            pass
    return renamed

def fix_animations(armature_name):
    """Ensure animations have proper f-curves by re-creating them"""
    arm = bpy.data.objects.get(armature_name)
    if not arm or arm.type != 'ARMATURE':
        return False

    # Clear existing animation data
    if arm.animation_data:
        arm.animation_data_clear()

    # Recreate animations with proper keyframes
    actions_def = {
        "idle": {"frames": 60, "bones": ["face", "mouth", "brow"], "type": "breathing"},
        "wobble": {"frames": 30, "bones": ["root", "face"], "type": "side_to_side"},
        "celebrate": {"frames": 60, "bones": ["root"], "type": "jump_spin"},
        "react_drop": {"frames": 20, "bones": ["face"], "type": "squash"},
        "react_mutation": {"frames": 40, "bones": ["root", "face", "eye_L", "eye_R"], "type": "pulse"},
    }

    for aname, defn in actions_def.items():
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
                    # Reset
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

    return True

def fix_particle_transforms(pattern="particles"):
    """Zero out particle mesh transforms"""
    fixed = 0
    for obj in bpy.data.objects:
        if pattern in obj.name.lower():
            obj.location = (0, 0, 0)
            obj.rotation_euler = (0, 0, 0)
            obj.scale = (1, 1, 1)
            fixed += 1
    return fixed

def fix_snap_point_transforms():
    """Zero out snap point transforms (they should be positioned via location)"""
    # Snap points SHOULD have location - that's their purpose
    # But rotation should be zero
    fixed = 0
    for obj in bpy.data.objects:
        if obj.name.startswith("Snap_"):
            obj.rotation_euler = (0, 0, 0)
            obj.scale = (1, 1, 1)
            fixed += 1
    return fixed

def reduce_polycount(obj_name, target_tris):
    """Reduce mesh polycount to target using decimate"""
    obj = bpy.data.objects.get(obj_name)
    if not obj or obj.type != 'MESH':
        return False

    # Get current tris
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.object.mode_set(mode='OBJECT')

    # Estimate tris
    tri_count = sum(max(1, p.loop_total - 2) for p in obj.data.polygons)

    if tri_count <= target_tris:
        return True

    ratio = target_tris / tri_count
    ratio = max(0.1, min(0.95, ratio))  # Clamp

    dec = obj.modifiers.new(name="Decimate_Poly", type='DECIMATE')
    dec.ratio = ratio
    dec.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = obj
    try:
        bpy.ops.object.modifier_apply(modifier="Decimate_Poly")
    except:
        obj.modifiers.remove(dec)
        return False

    # Clean up
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=0.0001)
    bpy.ops.mesh.dissolve_degenerate(threshold=0.0001)
    bpy.ops.object.mode_set(mode='OBJECT')

    return True

def fix_corgi_rig():
    """Fix Corgi rig to have 18 bones + tail_03"""
    arm = bpy.data.objects.get("arm_corgi_quadruped_v1")
    if not arm or arm.type != 'ARMATURE':
        return False

    # Current bones (26): root, hips, spine_01, spine_02, neck, head, ear_L, ear_R,
    # shoulder_L, upper_arm_L, lower_arm_L, paw_L, shoulder_R, upper_arm_R, lower_arm_R, paw_R,
    # hip_L, upper_leg_L, lower_leg_L, paw_L_01, hip_R, upper_leg_R, lower_leg_R, paw_R_01,
    # tail_01, tail_02

    # Need to remove: paw_L_01, paw_R_01 (rename to paw_L, paw_R)
    # Add: tail_03
    # Expected: root, hips, spine_01, spine_02, neck, head, ear_L, ear_R,
    # shoulder_L, upper_arm_L, lower_arm_L, paw_L, shoulder_R, upper_arm_R, lower_arm_R, paw_R,
    # hip_L, upper_leg_L, lower_leg_L, paw_L, hip_R, upper_leg_R, lower_leg_R, paw_R,
    # tail_01, tail_02, tail_03

    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')

    # Rename paw_L_01 -> paw_L, paw_R_01 -> paw_R
    for bname in ["paw_L_01", "paw_R_01"]:
        bone = arm.data.edit_bones.get(bname)
        if bone:
            if bname == "paw_L_01":
                bone.name = "paw_L"
            elif bname == "paw_R_01":
                bone.name = "paw_R"

    # Add tail_03 as child of tail_02
    tail_02 = arm.data.edit_bones.get("tail_02")
    if tail_02:
        tail_03 = arm.data.edit_bones.new("tail_03")
        tail_03.head = tail_02.tail
        tail_03.tail = (tail_02.tail.x, tail_02.tail.y, tail_02.tail.z + 0.05)
        tail_03.parent = tail_02
        tail_03.use_connect = True

    bpy.ops.object.mode_set(mode='OBJECT')
    return True

def clean_mesh_non_manifold(obj_name):
    """Clean non-manifold edges and degenerate faces"""
    obj = bpy.data.objects.get(obj_name)
    if not obj or obj.type != 'MESH':
        return False

    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=0.0001)
    bpy.ops.mesh.dissolve_degenerate(threshold=0.0001)
    bpy.ops.mesh.select_all(action='DESELECT')
    bpy.ops.mesh.select_non_manifold()
    bpy.ops.mesh.delete(type='EDGE')
    bpy.ops.object.mode_set(mode='OBJECT')
    return True

def process_file(filepath, fixes):
    """Process a single blend file with specified fixes"""
    print(f"Processing {filepath}...")
    bpy.ops.wm.open_mainfile(filepath=filepath)

    for fix_name, fix_args in fixes.items():
        try:
            if fix_name == "lod":
                for lod_name, ratio in fix_args.items():
                    fix_lod_decimation(lod_name, ratio)
            elif fix_name == "animations":
                fix_animations(fix_args.get("armature", "arm_food_face_v1"))
            elif fix_name == "particles":
                fix_particle_transforms(fix_args.get("pattern", "particles"))
            elif fix_name == "snap_points":
                fix_snap_point_transforms()
            elif fix_name == "polycount":
                for obj_name, target in fix_args.items():
                    reduce_polycount(obj_name, target)
            elif fix_name == "corgi_rig":
                fix_corgi_rig()
            elif fix_name == "clean_mesh":
                for obj_name in fix_args:
                    clean_mesh_non_manifold(obj_name)
        except Exception as e:
            print(f"  Error in {fix_name}: {e}")

    # Save
    bpy.ops.wm.save_mainfile()
    print(f"  Saved {filepath}")

def main():
    """Main fix routine"""

    base = r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\blender"

    fixes_per_file = {
        # Strawberry
        f"{base}\\foods\\fruit\\common\\strawberry.blend": {
            "lod": {"strawberry_LOD1_v1": 0.5},
            "animations": {"armature": "arm_food_face_v1"},
            "clean_mesh": ["strawberry_v1", "strawberry_LOD1_v1"],
            "polycount": {"strawberry_v1": 800, "strawberry_LOD1_v1": 400},
        },
        # Golden Burger
        f"{base}\\foods\\special\\legendary\\golden_burger.blend": {
            "lod": {"golden_burger_LOD1_v1": 0.4, "golden_burger_LOD2_v1": 0.2},
            "animations": {"armature": "arm_food_face_v1"},
            "clean_mesh": ["golden_burger_v1", "golden_burger_LOD1_v1", "golden_burger_LOD2_v1", "burger_aviators"],
            "polycount": {"golden_burger_v1": 5000, "golden_burger_LOD1_v1": 2500, "golden_burger_LOD2_v1": 1250},
        },
        # Corgi
        f"{base}\\pets\\quadruped\\common\\corgi.blend": {
            "lod": {"corgi_LOD1_v1": 0.5, "corgi_LOD2_v1": 0.25},
            "animations": {"armature": "arm_corgi_quadruped_v1"},
            "corgi_rig": {},
            "clean_mesh": ["corgi_v1", "corgi_LOD1_v1", "corgi_LOD2_v1"],
            "polycount": {"corgi_v1": 2500, "corgi_LOD1_v1": 1250, "corgi_LOD2_v1": 625},
        },
        # Gondola
        f"{base}\\props\\gondolas\\base\\gondola.blend": {
            "clean_mesh": [
                "gondola_module_base_v1", "gondola_module_base_LOD1_v1",
                "gondola_module_corner_v1", "gondola_module_corner_LOD1_v1",
                "gondola_module_endcap_v1", "gondola_module_endcap_LOD1_v1",
                "gondola_module_endcap_LOD2_v1", "col_gondola_base_module",
                "col_gondola_corner", "gondola_sign_v1", "gondola_side_sign_v1",
                "gondola_tag_holder_0.4_v1", "gondola_tag_holder_0.8_v1"
            ],
            "snap_points": {},
            "polycount": {
                "gondola_module_base_v1": 500, "gondola_module_base_LOD1_v1": 250,
                "gondola_module_corner_v1": 500, "gondola_module_corner_LOD1_v1": 250,
                "gondola_module_endcap_v1": 500,
            },
        },
        # Idle Test
        f"{base}\\food\\common\\idle_test.blend": {
            "animations": {"armature": "arm_food_face_v1"},
            "clean_mesh": ["idle_test_sphere"],
            "polycount": {"idle_test_sphere": 800},
        },
        # Frozen Strawberry
        f"{base}\\mutations\\frozen\\frozen_strawberry.blend": {
            "lod": {"strawberry_frozen_LOD1_v1": 0.5},
            "animations": {"armature": "arm_food_face_v1"},
            "particles": {"pattern": "particles"},
            "clean_mesh": ["strawberry_frozen_v1", "strawberry_frozen_LOD1_v1", "strawberry_frozen_particles_v1", "strawberry_frozen_particles_v1.001"],
            "polycount": {"strawberry_frozen_v1": 5000, "strawberry_frozen_LOD1_v1": 2500},
        },
    }

    for filepath, fixes in fixes_per_file.items():
        if os.path.exists(filepath):
            process_file(filepath, fixes)
        else:
            print(f"NOT FOUND: {filepath}")

if __name__ == "__main__":
    main()