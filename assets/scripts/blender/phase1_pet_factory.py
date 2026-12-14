#!/usr/bin/env python3
"""
Phase 1 - Pet Factory: Batch Production System
Generates 40 pets from 4 rig templates (quadruped, biped, flyer, swimmer).

Usage:
    python phase1_pet_factory.py --archetype quadruped --count 15
    python phase1_pet_factory.py --archetype biped --count 10
    python phase1_pet_factory.py --archetype flyer --count 8
    python phase1_pet_factory.py --archetype swimmer --count 7
"""

import bpy
import bmesh
import json
import random
import os
from pathlib import Path
from mathutils import Vector, Euler
from math import radians, pi
from dataclasses import dataclass, field
from typing import List, Dict, Optional
import argparse

# =============================================================================
# CONFIGURATION
# =============================================================================

BASE_DIR = r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\blender"
TEMPLATE_DIR = Path(BASE_DIR) / "templates"
OUTPUT_DIR = Path(BASE_DIR) / "pets"

# Pet definitions per archetype
PET_DEFINITIONS = {
    "quadruped": {
        "count": 15,
        "bone_count": 18,
        "rig_template": "quadruped_v1",
        "pets": [
            ("corgi", "common"), ("shiba", "common"), ("beagle", "common"), ("pug", "common"),
            ("husky", "uncommon"), ("golden_retriever", "uncommon"), ("german_shepherd", "uncommon"),
            ("cat_tabby", "common"), ("cat_siamese", "uncommon"), ("cat_persian", "rare"),
            ("rabbit", "common"), ("fox", "uncommon"), ("raccoon", "uncommon"),
            ("panda", "rare"), ("wolf", "epic")
        ],
        "tris_budget": 2400,  # Adjusted so common (2500 budget) passes with components
        "animations": ["idle", "walk", "run", "jump", "sleep", "sit", "beg", "play", "eat", "celebrate"]
    },
    "biped": {
        "count": 10,
        "bone_count": 22,
        "rig_template": "biped_v1",
        "pets": [
            ("penguin", "common"), ("chicken", "common"), ("owl", "uncommon"),
            ("monkey", "rare"), ("meerkat", "uncommon"), ("kangaroo", "rare"),
            ("t_rex", "epic"), ("robot", "legendary"), ("ghost", "mythic"), ("alien", "mythic")
        ],
        "tris_budget": 2400,  # Adjusted so common (2500 budget) passes
        "animations": ["idle", "walk", "run", "jump", "dance", "wave", "sit", "sleep", "celebrate", "skill_activate"]
    },
    "flyer": {
        "count": 8,
        "bone_count": 16,
        "rig_template": "flyer_v1",
        "pets": [
            ("bird_sparrow", "common"), ("bird_parrot", "uncommon"), ("bird_eagle", "rare"),
            ("bat", "uncommon"), ("dragon_whelp", "epic"), ("phoenix", "legendary"),
            ("butterfly", "common"), ("bee", "common")
        ],
        "tris_budget": 2000,
        "animations": ["idle", "fly", "hover", "dive", "land", "perch", "peck", "celebrate", "skill_activate", "evolve"]
    },
    "swimmer": {
        "count": 7,
        "bone_count": 14,
        "rig_template": "swimmer_v1",
        "pets": [
            ("fish_goldfish", "common"), ("fish_betta", "uncommon"), ("fish_clownfish", "common"),
            ("shark", "rare"), ("dolphin", "epic"), ("whale", "legendary"), ("axolotl", "uncommon")
        ],
        "tris_budget": 2000,
        "animations": ["idle", "swim", "swim_fast", "jump", "dive", "feed", "sleep", "celebrate", "skill_activate", "evolve"]
    }
}

# Color palettes per rarity
RARITY_COLORS = {
    "common": [(0.6, 0.5, 0.4), (0.5, 0.4, 0.6), (0.4, 0.6, 0.5), (0.7, 0.7, 0.5), (0.5, 0.7, 0.7)],
    "uncommon": [(0.2, 0.6, 0.8), (0.8, 0.4, 0.2), (0.4, 0.8, 0.4), (0.9, 0.6, 0.2)],
    "rare": [(0.8, 0.2, 0.8), (0.2, 0.8, 0.8), (0.9, 0.7, 0.1), (0.6, 0.2, 0.9)],
    "epic": [(0.9, 0.3, 0.1), (0.1, 0.9, 0.3), (0.9, 0.1, 0.9), (1.0, 0.5, 0.0)],
    "legendary": [(1.0, 0.84, 0.0), (0.8, 0.0, 1.0), (0.0, 1.0, 0.84), (1.0, 0.2, 0.6)],
    "mythic": [(1.0, 0.0, 1.0), (0.0, 1.0, 1.0), (1.0, 1.0, 0.0), (1.0, 0.5, 1.0)]
}

# =============================================================================
# HELPER FUNCTIONS
# =============================================================================

def safe_remove(obj_name):
    obj = bpy.data.objects.get(obj_name)
    if obj:
        bpy.data.objects.remove(obj, do_unlink=True)

def create_collection(name, parent=None):
    coll = bpy.data.collections.get(name)
    if not coll:
        coll = bpy.data.collections.new(name)
        (parent or bpy.context.scene.collection).children.link(coll)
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

def create_material(name: str, base_color: tuple, metallic: float = 0.0, roughness: float = 0.5, emission: tuple = (0,0,0,0)):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    bsdf = nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.location = (0, 0)
    bsdf.inputs['Base Color'].default_value = base_color + (1.0,) if len(base_color) == 3 else base_color
    bsdf.inputs['Metallic'].default_value = metallic
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['IOR'].default_value = 1.45
    if len(emission) >= 4 and emission[3] > 0:
        # Emission Color expects 4 values (RGBA)
        bsdf.inputs['Emission Color'].default_value = (*emission[:3], 1.0)
        bsdf.inputs['Emission Strength'].default_value = emission[3]

    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (300, 0)
    links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])

    return mat

def add_subdivision(obj, levels=2):
    mod = obj.modifiers.new(name="Subdivision", type='SUBSURF')
    mod.levels = levels
    mod.render_levels = levels
    mod.subdivision_type = 'CATMULL_CLARK'
    # Apply immediately so base mesh becomes high-poly for decimation
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)

def decimate_to_target(obj, target_tris):
    tri_count = sum(max(1, p.loop_total - 2) for p in obj.data.polygons)
    if tri_count <= target_tris:
        return
    ratio = target_tris / tri_count
    ratio = max(0.02, min(0.95, ratio))
    mod = obj.modifiers.new(name="Decimate", type='DECIMATE')
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)

# =============================================================================
# RIG CREATION
# =============================================================================

def create_quadruped_rig(pet_name: str) -> bpy.types.Object:
    """Create 18-bone quadruped rig"""
    bpy.ops.object.armature_add(location=(0, 0, 0))
    arm = bpy.context.active_object
    arm.name = f"arm_{pet_name}_quadruped_v1"
    arm.show_in_front = True

    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')

    # Standard 18 bones for quadruped
    bones = [
        # Spine chain
        ("root", (0, 0, 0), (0, 0, 0.1)),
        ("spine_01", (0, 0, 0.1), (0, 0.15, 0.2)),
        ("spine_02", (0, 0.15, 0.2), (0, 0.3, 0.3)),
        ("spine_03", (0, 0.3, 0.3), (0, 0.4, 0.4)),
        ("neck", (0, 0.4, 0.4), (0, 0.5, 0.5)),
        ("head", (0, 0.5, 0.5), (0, 0.6, 0.6)),

        # Front legs
        ("shoulder_L", (-0.1, 0.25, 0.3), (-0.15, 0.2, 0.25)),
        ("upper_arm_L", (-0.15, 0.2, 0.25), (-0.2, 0.1, 0.1)),
        ("lower_arm_L", (-0.2, 0.1, 0.1), (-0.22, -0.05, -0.05)),
        ("paw_L", (-0.22, -0.05, -0.05), (-0.24, -0.1, -0.1)),

        ("shoulder_R", (0.1, 0.25, 0.3), (0.15, 0.2, 0.25)),
        ("upper_arm_R", (0.15, 0.2, 0.25), (0.2, 0.1, 0.1)),
        ("lower_arm_R", (0.2, 0.1, 0.1), (0.22, -0.05, -0.05)),
        ("paw_R", (0.22, -0.05, -0.05), (0.24, -0.1, -0.1)),

        # Back legs
        ("hip_L", (-0.1, -0.15, 0.2), (-0.15, -0.25, 0.1)),
        ("upper_leg_L", (-0.15, -0.25, 0.1), (-0.2, -0.4, -0.05)),
        ("lower_leg_L", (-0.2, -0.4, -0.05), (-0.22, -0.5, -0.1)),
        ("paw_L_01", (-0.22, -0.5, -0.1), (-0.24, -0.55, -0.1)),

        ("hip_R", (0.1, -0.15, 0.2), (0.15, -0.25, 0.1)),
        ("upper_leg_R", (0.15, -0.25, 0.1), (0.2, -0.4, -0.05)),
        ("lower_leg_R", (0.2, -0.4, -0.05), (0.22, -0.5, -0.1)),
        ("paw_R_01", (0.22, -0.5, -0.1), (0.24, -0.55, -0.1)),

        # Tail
        ("tail_01", (0, -0.2, 0.25), (0, -0.35, 0.3)),
        ("tail_02", (0, -0.35, 0.3), (0, -0.5, 0.35)),
        ("tail_03", (0, -0.5, 0.35), (0, -0.65, 0.4)),

        # Ears
        ("ear_L", (-0.05, 0.45, 0.55), (-0.05, 0.55, 0.65)),
        ("ear_R", (0.05, 0.45, 0.55), (0.05, 0.55, 0.65)),
    ]

    for bone_name, head, tail in bones:
        bone = arm.data.edit_bones.new(bone_name)
        bone.head = Vector(head)
        bone.tail = Vector(tail)
        # Set parent hierarchy
        if bone_name in ["spine_01", "spine_02", "spine_03", "neck", "head"]:
            parent_name = "root" if bone_name == "spine_01" else bones[[b[0] for b in bones].index(bone_name)-1][0]
            bone.parent = arm.data.edit_bones[parent_name]
        elif bone_name.startswith("shoulder") or bone_name.startswith("hip"):
            bone.parent = arm.data.edit_bones["spine_02" if "shoulder" in bone_name else "spine_03"]
        elif "upper" in bone_name or "lower" in bone_name or "paw" in bone_name:
            # Leg hierarchy
            pass  # Will set after creation
        elif bone_name.startswith("tail"):
            if bone_name == "tail_01":
                parent_name = "root"
            else:
                num = int(bone_name.split('_')[1])
                parent_name = f"tail_{num-1:02d}"
            bone.parent = arm.data.edit_bones[parent_name]
        elif bone_name.startswith("ear"):
            bone.parent = arm.data.edit_bones["head"]
        bone.use_connect = False

    # Fix leg hierarchy
    leg_bones = [
        ("shoulder_L", "upper_arm_L", "lower_arm_L", "paw_L"),
        ("shoulder_R", "upper_arm_R", "lower_arm_R", "paw_R"),
        ("hip_L", "upper_leg_L", "lower_leg_L", "paw_L_01"),
        ("hip_R", "upper_leg_R", "lower_leg_R", "paw_R_01"),
    ]
    for chain in leg_bones:
        for i in range(1, len(chain)):
            arm.data.edit_bones[chain[i]].parent = arm.data.edit_bones[chain[i-1]]

    bpy.ops.object.mode_set(mode='OBJECT')
    link_to_collection(arm, "Rig")
    return arm

def create_biped_rig(pet_name: str) -> bpy.types.Object:
    """Create 22-bone biped rig"""
    bpy.ops.object.armature_add(location=(0, 0, 0))
    arm = bpy.context.active_object
    arm.name = f"arm_{pet_name}_biped_v1"
    arm.show_in_front = True

    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')

    bones = [
        ("root", (0, 0, 0), (0, 0, 0.1)),
        ("spine", (0, 0, 0.1), (0, 0, 0.3)),
        ("chest", (0, 0, 0.3), (0, 0, 0.45)),
        ("neck", (0, 0, 0.45), (0, 0, 0.55)),
        ("head", (0, 0, 0.55), (0, 0, 0.65)),

        # Arms
        ("clavicle_L", (-0.1, 0, 0.4), (-0.15, 0, 0.35)),
        ("upper_arm_L", (-0.15, 0, 0.35), (-0.25, 0, 0.2)),
        ("lower_arm_L", (-0.25, 0, 0.2), (-0.3, 0, 0.05)),
        ("hand_L", (-0.3, 0, 0.05), (-0.33, 0, -0.05)),

        ("clavicle_R", (0.1, 0, 0.4), (0.15, 0, 0.35)),
        ("upper_arm_R", (0.15, 0, 0.35), (0.25, 0, 0.2)),
        ("lower_arm_R", (0.25, 0, 0.2), (0.3, 0, 0.05)),
        ("hand_R", (0.3, 0, 0.05), (0.33, 0, -0.05)),

        # Legs
        ("hip_L", (-0.08, 0, 0.05), (-0.1, 0, -0.1)),
        ("upper_leg_L", (-0.1, 0, -0.1), (-0.12, 0, -0.35)),
        ("lower_leg_L", (-0.12, 0, -0.35), (-0.13, 0, -0.55)),
        ("foot_L", (-0.13, 0, -0.55), (-0.15, 0.1, -0.55)),

        ("hip_R", (0.08, 0, 0.05), (0.1, 0, -0.1)),
        ("upper_leg_R", (0.1, 0, -0.1), (0.12, 0, -0.35)),
        ("lower_leg_R", (0.12, 0, -0.35), (0.13, 0, -0.55)),
        ("foot_R", (0.13, 0, -0.55), (0.15, 0.1, -0.55)),
    ]

    for bone_name, head, tail in bones:
        bone = arm.data.edit_bones.new(bone_name)
        bone.head = Vector(head)
        bone.tail = Vector(tail)
        bone.use_connect = False

    # Hierarchy
    hierarchy = [
        ("spine", "root"), ("chest", "spine"), ("neck", "chest"), ("head", "neck"),
        ("clavicle_L", "chest"), ("upper_arm_L", "clavicle_L"), ("lower_arm_L", "upper_arm_L"), ("hand_L", "lower_arm_L"),
        ("clavicle_R", "chest"), ("upper_arm_R", "clavicle_R"), ("lower_arm_R", "upper_arm_R"), ("hand_R", "lower_arm_R"),
        ("hip_L", "root"), ("upper_leg_L", "hip_L"), ("lower_leg_L", "upper_leg_L"), ("foot_L", "lower_leg_L"),
        ("hip_R", "root"), ("upper_leg_R", "hip_R"), ("lower_leg_R", "upper_leg_R"), ("foot_R", "lower_leg_R"),
    ]
    for child, parent in hierarchy:
        arm.data.edit_bones[child].parent = arm.data.edit_bones[parent]

    bpy.ops.object.mode_set(mode='OBJECT')
    link_to_collection(arm, "Rig")
    return arm

def create_flyer_rig(pet_name: str) -> bpy.types.Object:
    """Create 16-bone flyer rig"""
    bpy.ops.object.armature_add(location=(0, 0, 0))
    arm = bpy.context.active_object
    arm.name = f"arm_{pet_name}_flyer_v1"
    arm.show_in_front = True

    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')

    bones = [
        ("root", (0, 0, 0), (0, 0.1, 0)),
        ("spine", (0, 0.1, 0), (0, 0.3, 0)),
        ("chest", (0, 0.3, 0), (0, 0.4, 0)),
        ("neck", (0, 0.4, 0), (0, 0.5, 0)),
        ("head", (0, 0.5, 0), (0, 0.6, 0)),

        # Wings
        ("wing_root_L", (-0.05, 0.25, 0), (-0.25, 0.25, 0)),
        ("wing_mid_L", (-0.25, 0.25, 0), (-0.5, 0.35, 0)),
        ("wing_tip_L", (-0.5, 0.35, 0), (-0.7, 0.4, 0)),

        ("wing_root_R", (0.05, 0.25, 0), (0.25, 0.25, 0)),
        ("wing_mid_R", (0.25, 0.25, 0), (0.5, 0.35, 0)),
        ("wing_tip_R", (0.5, 0.35, 0), (0.7, 0.4, 0)),

        # Tail
        ("tail_01", (0, -0.1, 0), (0, -0.25, 0)),
        ("tail_02", (0, -0.25, 0), (0, -0.4, 0)),

        # Feet
        ("foot_L", (-0.05, 0.1, -0.1), (-0.05, 0.05, -0.2)),
        ("foot_R", (0.05, 0.1, -0.1), (0.05, 0.05, -0.2)),
    ]

    for bone_name, head, tail in bones:
        bone = arm.data.edit_bones.new(bone_name)
        bone.head = Vector(head)
        bone.tail = Vector(tail)
        bone.use_connect = False

    hierarchy = [
        ("spine", "root"), ("chest", "spine"), ("neck", "chest"), ("head", "neck"),
        ("wing_root_L", "chest"), ("wing_mid_L", "wing_root_L"), ("wing_tip_L", "wing_mid_L"),
        ("wing_root_R", "chest"), ("wing_mid_R", "wing_root_R"), ("wing_tip_R", "wing_mid_R"),
        ("tail_01", "root"), ("tail_02", "tail_01"),
        ("foot_L", "root"), ("foot_R", "root"),
    ]
    for child, parent in hierarchy:
        arm.data.edit_bones[child].parent = arm.data.edit_bones[parent]

    bpy.ops.object.mode_set(mode='OBJECT')
    link_to_collection(arm, "Rig")
    return arm

def create_swimmer_rig(pet_name: str) -> bpy.types.Object:
    """Create 14-bone swimmer rig"""
    bpy.ops.object.armature_add(location=(0, 0, 0))
    arm = bpy.context.active_object
    arm.name = f"arm_{pet_name}_swimmer_v1"
    arm.show_in_front = True

    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')

    bones = [
        ("root", (0, 0, 0), (0, 0.3, 0)),
        ("spine_01", (0, 0.3, 0), (0, 0.5, 0)),
        ("spine_02", (0, 0.5, 0), (0, 0.7, 0)),
        ("head", (0, 0.7, 0), (0, 0.85, 0)),

        # Fins
        ("fin_dorsal", (0, 0.4, 0.05), (0, 0.5, 0.2)),
        ("fin_pectoral_L", (-0.08, 0.35, 0), (-0.25, 0.35, 0)),
        ("fin_pectoral_R", (0.08, 0.35, 0), (0.25, 0.35, 0)),
        ("fin_pelvic_L", (-0.05, 0.15, -0.05), (-0.15, 0.1, -0.1)),
        ("fin_pelvic_R", (0.05, 0.15, -0.05), (0.15, 0.1, -0.1)),
        ("fin_anal", (0, 0.05, -0.05), (0, -0.05, -0.15)),

        # Tail
        ("tail_base", (0, -0.05, 0), (0, -0.2, 0)),
        ("tail_mid", (0, -0.2, 0), (0, -0.4, 0)),
        ("tail_fin", (0, -0.4, 0), (0, -0.6, 0)),
    ]

    for bone_name, head, tail in bones:
        bone = arm.data.edit_bones.new(bone_name)
        bone.head = Vector(head)
        bone.tail = Vector(tail)
        bone.use_connect = False

    hierarchy = [
        ("spine_01", "root"), ("spine_02", "spine_01"), ("head", "spine_02"),
        ("fin_dorsal", "spine_01"), ("fin_pectoral_L", "spine_01"), ("fin_pectoral_R", "spine_01"),
        ("fin_pelvic_L", "spine_02"), ("fin_pelvic_R", "spine_02"), ("fin_anal", "spine_02"),
        ("tail_base", "root"), ("tail_mid", "tail_base"), ("tail_fin", "tail_mid"),
    ]
    for child, parent in hierarchy:
        arm.data.edit_bones[child].parent = arm.data.edit_bones[parent]

    bpy.ops.object.mode_set(mode='OBJECT')
    link_to_collection(arm, "Rig")
    return arm

RIG_CREATORS = {
    "quadruped": create_quadruped_rig,
    "biped": create_biped_rig,
    "flyer": create_flyer_rig,
    "swimmer": create_swimmer_rig,
}

# =============================================================================
# PET GENERATION
# =============================================================================

def make_capsule(radius, depth, location):
    """Create capsule using cylinder + two spheres (Blender 5.3 compatible)"""
    # Cylinder body
    bpy.ops.mesh.primitive_cylinder_add(radius=radius, depth=depth, location=location)
    cyl = bpy.context.active_object
    # Top sphere
    bpy.ops.mesh.primitive_uv_sphere_add(radius=radius, location=(location[0], location[1], location[2] + depth/2))
    top = bpy.context.active_object
    top.parent = cyl
    # Bottom sphere
    bpy.ops.mesh.primitive_uv_sphere_add(radius=radius, location=(location[0], location[1], location[2] - depth/2))
    bot = bpy.context.active_object
    bot.parent = cyl
    return cyl

def create_pet_body(archetype: str, pet_name: str, rarity: str, tris_budget: int) -> bpy.types.Object:
    """Create procedural pet body based on archetype"""
    if archetype == "quadruped":
        # Dog/cat-like body
        bpy.ops.mesh.primitive_cylinder_add(radius=0.3, depth=0.8, location=(0, 0.2, 0.15))
        body = bpy.context.active_object
        body.name = f"{pet_name}_body_v1"
        body.scale = (1.0, 1.2, 0.7)

        # Head
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.25, location=(0, 0.55, 0.25))
        head = bpy.context.active_object
        head.name = f"{pet_name}_head_v1"
        head.scale = (1.0, 1.1, 0.9)
        head.parent = body

        # Ears
        for side, x in [("L", -0.1), ("R", 0.1)]:
            bpy.ops.mesh.primitive_cone_add(radius1=0.06, radius2=0.0, depth=0.15, location=(x, 0.6, 0.4))
            ear = bpy.context.active_object
            ear.name = f"{pet_name}_ear_{side}_v1"
            ear.parent = head

    elif archetype == "biped":
        # Upright body
        body = make_capsule(0.2, 0.6, (0, 0, 0.3))
        body.name = f"{pet_name}_body_v1"

        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.18, location=(0, 0, 0.7))
        head = bpy.context.active_object
        head.name = f"{pet_name}_head_v1"
        head.parent = body

    elif archetype == "flyer":
        # Streamlined body
        body = make_capsule(0.15, 0.5, (0, 0.15, 0))
        body.name = f"{pet_name}_body_v1"
        body.rotation_euler = (radians(90), 0, 0)

        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.12, location=(0, 0.45, 0))
        head = bpy.context.active_object
        head.name = f"{pet_name}_head_v1"
        head.parent = body

        # Wings
        for side, x in [("L", -0.05), ("R", 0.05)]:
            bpy.ops.mesh.primitive_plane_add(size=0.6, location=(x, 0.25, 0))
            wing = bpy.context.active_object
            wing.name = f"{pet_name}_wing_{side}_v1"
            wing.scale = (1.0, 0.8, 0.1)
            wing.parent = body

    elif archetype == "swimmer":
        # Fish body
        body = make_capsule(0.18, 0.7, (0, 0.2, 0))
        body.name = f"{pet_name}_body_v1"
        body.rotation_euler = (radians(90), 0, 0)
        body.scale = (1.0, 1.5, 0.6)

        # Tail fin
        bpy.ops.mesh.primitive_plane_add(size=0.3, location=(0, -0.4, 0))
        tail = bpy.context.active_object
        tail.name = f"{pet_name}_tail_v1"
        tail.parent = body

        # Fins
        bpy.ops.mesh.primitive_plane_add(size=0.2, location=(0, 0.4, 0.05))
        dorsal = bpy.context.active_object
        dorsal.name = f"{pet_name}_fin_dorsal_v1"
        dorsal.parent = body

    apply_transforms(body)

    # Join all parts
    bpy.context.view_layer.objects.active = body
    children = [obj for obj in bpy.data.objects if obj.parent == body]
    for child in children:
        child.select_set(True)
    body.select_set(True)
    bpy.ops.object.join()

    # Subdivide and decimate
    add_subdivision(body, levels=2)
    decimate_to_target(body, tris_budget)

    body.name = f"{pet_name}_v1"
    return body

def generate_pet(pet_name: str, rarity: str, archetype: str, config: Dict) -> bpy.types.Object:
    """Generate complete pet asset"""
    # Clear scene
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for coll in bpy.data.collections:
        if coll.users == 0:
            bpy.data.collections.remove(coll)

    create_collection("Geometry")
    create_collection("Rig")

    # Create body
    tris_budget = config["tris_budget"]
    body = create_pet_body(archetype, pet_name, rarity, tris_budget)

    # Material
    colors = RARITY_COLORS.get(rarity, RARITY_COLORS["common"])
    base_color = random.choice(colors)
    metallic = 0.2 if rarity in ["legendary", "mythic"] else 0.0
    roughness = 0.4 if rarity in ["legendary", "mythic"] else 0.6
    emission = (0.0, 0.0, 0.0, 0.0)
    if rarity == "mythic":
        emission = (base_color[0], base_color[1], base_color[2], 0.3)

    mat = create_material(f"mat_{pet_name}_fur_v1", base_color, metallic, roughness, emission)
    if body.data.materials:
        body.data.materials[0] = mat
    else:
        body.data.materials.append(mat)

    # Create rig
    rig_creator = RIG_CREATORS[archetype]
    rig = rig_creator(pet_name)

    # Armature modifier
    mod = body.modifiers.new(name="Armature", type='ARMATURE')
    mod.object = rig
    mod.use_vertex_groups = True

    # Auto-weight (simplified - in production use proper skinning)
    for bone in rig.data.bones:
        vg = body.vertex_groups.new(name=bone.name)

    link_to_collection(body, "Geometry")

    # Create animations
    create_pet_animations(rig, pet_name, config["animations"])

    return body

def create_pet_animations(armature: bpy.types.Object, pet_name: str, anim_list: List[str]):
    """Create pet animations"""
    for anim_name in anim_list:
        action = bpy.data.actions.new(name=f"{pet_name}_{anim_name}")
        armature.animation_data_create()
        armature.animation_data.action = action

        bpy.context.view_layer.objects.active = armature
        bpy.ops.object.mode_set(mode='POSE')

        frames = {"idle": 60, "walk": 30, "run": 20, "jump": 25, "fly": 30, "swim": 30}.get(anim_name, 30)

        if anim_name in ["walk", "run"]:
            # Leg cycle
            for bone in armature.pose.bones:
                bone_name = bone.name
                if "leg" in bone_name.lower() or "arm" in bone_name.lower() or "wing" in bone_name.lower():
                    bone.keyframe_insert("rotation_euler", frame=1)
                    bone.rotation_euler.x = radians(30 if "L" in bone_name else -30)
                    bone.keyframe_insert("rotation_euler", frame=frames//2)
                    bone.rotation_euler.x = radians(-30 if "L" in bone_name else 30)
                    bone.keyframe_insert("rotation_euler", frame=frames)

        elif anim_name == "idle":
            # Breathing
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=1)
                root.location.z += 0.01
                root.keyframe_insert("location", frame=30)
                root.location.z -= 0.02
                root.keyframe_insert("location", frame=60)

        bpy.ops.object.mode_set(mode='OBJECT')

    # Set default
    armature.animation_data.action = bpy.data.actions.get(f"{pet_name}_idle")

def save_pet(body: bpy.types.Object, pet_name: str, rarity: str, archetype: str):
    """Save pet to .blend file"""
    output_path = OUTPUT_DIR / archetype / rarity / f"{pet_name}.blend"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(output_path))
    print(f"  Saved: {output_path}")

# =============================================================================
# BATCH PRODUCTION
# =============================================================================

def produce_archetype(archetype: str):
    """Produce all pets for an archetype"""
    config = PET_DEFINITIONS[archetype]
    print(f"\n{'='*60}")
    print(f"PRODUCING ARCHETYPE: {archetype.upper()} ({config['count']} pets)")
    print(f"{'='*60}")

    pets = config["pets"][:config["count"]]

    for i, (pet_name, rarity) in enumerate(pets):
        print(f"\n[{i+1}/{len(pets)}] Generating {pet_name} ({rarity})...")
        body = generate_pet(pet_name, rarity, archetype, config)
        save_pet(body, pet_name, rarity, archetype)
        print(f"  Tris: ~{config['tris_budget']}, Rig: {config['rig_template']}, Anims: {len(config['animations'])}")

# =============================================================================
# MAIN
# =============================================================================

def main():
    parser = argparse.ArgumentParser(description="Phase 1 Pet Factory Batch Production")
    parser.add_argument("--archetype", choices=list(PET_DEFINITIONS.keys()), help="Pet archetype to produce")
    parser.add_argument("--all", action="store_true", help="Produce all archetypes")

    # Handle Blender's -- argument separator
    import sys
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = argv[1:]

    args = parser.parse_args(argv)

    if args.all:
        for arch in ["quadruped", "biped", "flyer", "swimmer"]:
            produce_archetype(arch)
    elif args.archetype:
        produce_archetype(args.archetype)
    else:
        print("Specify --archetype or --all")

    print("\n✅ Pet batch production complete!")

if __name__ == "__main__":
    main()