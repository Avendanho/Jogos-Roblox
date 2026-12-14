#!/usr/bin/env python3
"""
Phase 1 - Food Factory: Batch Production System
Generates 80+ foods from component library using parametric templates.

Usage:
    python phase1_food_factory.py --tier common --count 25
    python phase1_food_factory.py --tier uncommon --count 20
    python phase1_food_factory.py --tier rare --count 15
    python phase1_food_factory.py --tier epic --count 10
    python phase1_food_factory.py --tier legendary --count 6
    python phase1_food_factory.py --tier mythic --count 3
"""

import bpy
import bmesh
import json
import random
import os
import sys
from pathlib import Path
from mathutils import Vector, Euler
from math import radians, pi
from dataclasses import dataclass, field
from typing import List, Dict, Optional
from enum import Enum

# =============================================================================
# CONFIGURATION
# =============================================================================

BASE_DIR = r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\blender"
TEMPLATE_DIR = Path(BASE_DIR) / "templates"
OUTPUT_DIR = Path(BASE_DIR) / "foods"
COMPONENT_DIR = Path(BASE_DIR) / "components"

# Food definitions per tier - budgets match ASSET_ARCHITECTURE.md validation budgets
# tris_budget is for BASE MESH ONLY. Components add ~450-2500 tris depending on tier.
# Total LOD0 budget = base + components (validated against ASSET_ARCHITECTURE.md)
FOOD_DEFINITIONS = {
    "common": {
        "count": 25,
        "subcategories": {
            "fruit": ["strawberry", "apple", "banana", "grapes", "orange", "kiwi", "mango", "pineapple", "watermelon", "blueberry"],
            "vegetable": ["carrot", "broccoli", "tomato", "cucumber", "pepper", "eggplant", "zucchini", "corn"],
            "snack": ["donut", "cookie", "cupcake", "icecream", "popcorn", "chocolate", "candy"]
        },
        "complexity": "simple",
        "tris_budget": 800,  # No components, total = 800
        "materials": "1-2",
        "accessories": "0-1"
    },
    "uncommon": {
        "count": 20,
        "subcategories": {
            "fruit": ["peach", "pear", "cherry", "lemon", "lime", "pomegranate", "dragonfruit", "starfruit"],
            "vegetable": ["pumpkin", "potato", "onion", "garlic", "asparagus", "artichoke", "radish", "beet"],
            "snack": ["pretzel", "macaron", "eclair", "tiramisu", "cheesecake", "brownie", "muffin", "croissant"]
        },
        "complexity": "moderate",
        "tris_budget": 750,  # +450 components = 1200 total
        "materials": "2-3",
        "accessories": "1-2"
    },
    "rare": {
        "count": 15,
        "subcategories": {
            "fruit": ["durian", "rambutan", "mangosteen", "jackfruit", "lychee"],
            "vegetable": ["cauliflower", "romanesc", "fennel", "kale", "brussels"],
            "prepared": ["sushi", "taco", "burger_simple", "pizza_slice", "sandwich", "hotdog", "dumpling", "spring_roll"]
        },
        "complexity": "semi_custom",
        "tris_budget": 1300,  # +700 components = 2000 total
        "materials": "3-4",
        "accessories": "2-3"
    },
    "epic": {
        "count": 10,
        "subcategories": {
            "prepared": ["ramen", "paella", "lasagna", "steak", "lobster", "cake_tiered", "croquembouche", "baked_alaska", "tiramisu_fancy", "macaron_tower"]
        },
        "complexity": "custom",
        "tris_budget": 2400,  # +1100 components = 3500 total
        "materials": "4-6",
        "accessories": "3-5",
        "unique_rig": True
    },
    "legendary": {
        "count": 6,
        "subcategories": {
            "special": ["golden_burger", "diamond_cake", "rainbow_sundae", "phoenix_feast", "crystal_sushi", "void_ramen"]
        },
        "complexity": "custom_fx",
        "tris_budget": 3500,  # +1500 components = 5000 total
        "materials": "6-8",
        "accessories": "5-8",
        "unique_rig": True,
        "particles": True,
        "emission": True
    },
    "mythic": {
        "count": 3,
        "subcategories": {
            "mythic": ["world_seed", "cosmic_feast", "eternal_banquet"]
        },
        "complexity": "masterpiece",
        "tris_budget": 5500,  # +2500 components = 8000 total
        "materials": "8-12",
        "accessories": "8-12",
        "unique_rig": True,
        "particles": True,
        "emission": True,
        "custom_animations": True
    }
}

# Component library references
COMPONENT_TYPES = {
    "eyes": ["eye_round", "eye_oval", "eye_almond", "eye_heart", "eye_star", "eye_square",
             "eye_teardrop", "eye_cat", "eye_googly", "eye_closed", "eye_wink", "eye_sparkle"],
    "mouths": ["mouth_smile", "mouth_frown", "mouth_open", "mouth_tongue", "mouth_teeth",
               "mouth_grimace", "mouth_kiss", "mouth_surprised", "mouth_skeptical", "mouth_zipper"],
    "accessories": ["hat_chef", "hat_party", "hat_crown", "glasses_round", "glasses_square",
                    "bowtie", "necktie", "scarf", "cape", "backpack", "wings_small", "halo",
                    "antenna", "headphones", "flower"]
}

# Mutation variants to apply
MUTATIONS = {
    "golden": {"metallic": 1.0, "roughness": 0.2, "emission": (1.0, 0.84, 0.0, 0.5)},
    "diamond": {"metallic": 0.8, "roughness": 0.05, "ior": 2.42, "emission": (0.8, 0.9, 1.0, 0.3)},
    "rainbow": {"anisotropy": 0.5, "emission": (1.0, 0.5, 1.0, 0.3), "emission_animated": True},
    "radioactive": {"emission": (0.2, 1.0, 0.2, 2.0), "pulse": True},
    "frozen": {"transmission": 0.8, "roughness": 0.1, "ior": 1.31, "emission": (0.6, 0.8, 1.0, 0.4)}
}

# =============================================================================
# HELPER CLASSES
# =============================================================================

@dataclass
class FoodSpec:
    name: str
    tier: str
    subcategory: str
    base_shape: str  # "sphere", "capsule", "box", "custom"
    components: Dict[str, str] = field(default_factory=dict)  # type -> component_name
    materials: List[Dict] = field(default_factory=list)
    accessories: List[str] = field(default_factory=list)
    tris_target: int = 800
    mutation: Optional[str] = None
    custom_data: Dict = field(default_factory=dict)

@dataclass
class MaterialSpec:
    name: str
    base_color: tuple = (0.8, 0.8, 0.8, 1.0)
    metallic: float = 0.0
    roughness: float = 0.5
    ior: float = 1.45
    transmission: float = 0.0
    emission: tuple = (0.0, 0.0, 0.0, 1.0)
    emission_strength: float = 0.0
    texture_nodes: Dict = field(default_factory=dict)

# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================

def safe_remove(obj_name):
    obj = bpy.data.objects.get(obj_name)
    if obj:
        bpy.data.objects.remove(obj, do_unlink=True)

def safe_remove_data(data_type, name):
    data = getattr(bpy.data, data_type).get(name)
    if data:
        getattr(bpy.data, data_type).remove(data, do_unlink=True)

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

def create_material(spec: MaterialSpec) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=spec.name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    bsdf = nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.location = (0, 0)
    bsdf.inputs['Base Color'].default_value = spec.base_color
    bsdf.inputs['Metallic'].default_value = spec.metallic
    bsdf.inputs['Roughness'].default_value = spec.roughness
    bsdf.inputs['IOR'].default_value = spec.ior
    bsdf.inputs['Transmission Weight'].default_value = spec.transmission
    # Emission Color expects 4 values (RGBA)
    bsdf.inputs['Emission Color'].default_value = spec.emission[:3] + (1.0,)
    bsdf.inputs['Emission Strength'].default_value = spec.emission_strength

    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (300, 0)
    links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])

    # Add texture nodes if specified
    for tex_name, tex_path in spec.texture_nodes.items():
        tex_node = nodes.new('ShaderNodeTexImage')
        tex_node.location = (-300, 0)
        # In production, load actual texture
        # tex_node.image = bpy.data.images.load(tex_path)
        links.new(tex_node.outputs['Color'], bsdf.inputs[tex_name])

    return mat

def create_primitive(shape: str, size: tuple = (1, 1, 1), location: tuple = (0, 0, 0)) -> bpy.types.Object:
    if shape == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, segments=32, ring_count=16, location=location)
    elif shape == "capsule":
        bpy.ops.mesh.primitive_cylinder_add(radius=0.5, depth=1.0, location=location)
        # Add hemispheres
    elif shape == "box":
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    else:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, location=location)

    obj = bpy.context.active_object
    obj.scale = size
    apply_transforms(obj)
    return obj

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
# COMPONENT LOADING
# =============================================================================

def load_component(component_type: str, component_name: str, target_obj: bpy.types.Object) -> bpy.types.Object:
    """Load a component from library and attach to target"""
    # In production, this would append from component .blend files
    # For now, create procedural components
    return create_procedural_component(component_type, component_name, target_obj)

def create_procedural_component(comp_type: str, name: str, parent: bpy.types.Object) -> bpy.types.Object:
    """Create procedural component geometry"""
    obj = None

    if comp_type == "eyes":
        # Create eye geometry
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.08, segments=16, ring_count=8)
        obj = bpy.context.active_object
        obj.name = f"{parent.name}_{name}"
        obj.scale = (1.0, 0.6, 1.0)

    elif comp_type == "mouths":
        # Create mouth geometry
        bpy.ops.mesh.primitive_cylinder_add(radius=0.06, depth=0.02)
        obj = bpy.context.active_object
        obj.name = f"{parent.name}_{name}"
        obj.rotation_euler = (radians(90), 0, 0)

    elif comp_type == "accessories":
        # Create accessory (cone: radius1=radius, radius2=0 for point)
        bpy.ops.mesh.primitive_cone_add(radius1=0.08, radius2=0.0, depth=0.2)
        obj = bpy.context.active_object
        obj.name = f"{parent.name}_{name}"

    if obj:
        apply_transforms(obj)
        obj.parent = parent
        link_to_collection(obj, f"Components_{comp_type}")

    return obj

# =============================================================================
# FACE RIG CREATION
# =============================================================================

def create_face_rig(food_obj: bpy.types.Object, rig_name: str) -> bpy.types.Object:
    """Create standard 6-bone face rig for food"""
    # Create armature
    bpy.ops.object.armature_add(location=(0, 0, 0))
    arm = bpy.context.active_object
    arm.name = rig_name
    arm.show_in_front = True

    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')

    bones_data = [
        ("root", (0, 0, 0), (0, 0, 0.1)),
        ("face", (0, 0, 0.1), (0, 0, 0.2)),
        ("eye_L", (-0.05, 0, 0.13), (-0.05, 0, 0.17)),
        ("eye_R", (0.05, 0, 0.13), (0.05, 0, 0.17)),
        ("mouth", (0, -0.03, 0.1), (0, -0.03, 0.14)),
        ("brow", (0, 0.03, 0.16), (0, 0.03, 0.2)),
    ]

    for bone_name, head, tail in bones_data:
        bone = arm.data.edit_bones.new(bone_name)
        bone.head = Vector(head)
        bone.tail = Vector(tail)
        if bone_name != "root":
            bone.parent = arm.data.edit_bones["root" if bone_name == "face" else "face"]
        bone.use_connect = False

    bpy.ops.object.mode_set(mode='OBJECT')

    # Parent food to armature (armature modifier)
    mod = food_obj.modifiers.new(name="Armature", type='ARMATURE')
    mod.object = arm
    mod.use_bone_envelopes = False
    mod.use_vertex_groups = True

    # Create vertex groups
    for bone_name in ["root", "face", "eye_L", "eye_R", "mouth", "brow"]:
        vg = food_obj.vertex_groups.new(name=bone_name)

    link_to_collection(arm, "Rig")
    link_to_collection(food_obj, "Geometry")

    return arm

def create_stack_points(food_obj: bpy.types.Object):
    """Create 6 standard StackPoints"""
    points = [
        ("StackPoint_Top", (0, 0, 1)),
        ("StackPoint_Bottom", (0, 0, -1)),
        ("StackPoint_Front", (0, 1, 0)),
        ("StackPoint_Back", (0, -1, 0)),
        ("StackPoint_Side_L", (-1, 0, 0)),
        ("StackPoint_Side_R", (1, 0, 0)),
    ]

    for name, offset in points:
        empty = bpy.data.objects.new(name, None)
        empty.empty_display_type = 'ARROWS'
        empty.empty_display_size = 0.1
        empty.location = Vector(offset)
        empty.parent = food_obj
        link_to_collection(empty, "StackPoints")

# =============================================================================
# ANIMATION CREATION
# =============================================================================

def create_food_animations(armature: bpy.types.Object, food_name: str):
    """Create 10 standard food animations"""
    animations = {
        "idle": 60,
        "wobble": 30,
        "eye_blink": 20,
        "mouth_shapes": 40,
        "brow_express": 30,
        "full_face": 60,
        "celebrate": 60,
        "react_drop": 20,
        "react_mutation": 40,
        "root_stability": 30,
    }

    for anim_name, frames in animations.items():
        action = bpy.data.actions.new(name=f"{food_name}_{anim_name}")
        armature.animation_data_create()
        armature.animation_data.action = action

        bpy.context.view_layer.objects.active = armature
        bpy.ops.object.mode_set(mode='POSE')

        # Add keyframes based on animation type
        if anim_name == "idle":
            # Subtle breathing
            for bone_name in ["root", "face"]:
                bone = armature.pose.bones.get(bone_name)
                if bone:
                    bone.keyframe_insert("location", frame=1)
                    bone.location.z += 0.005
                    bone.keyframe_insert("location", frame=30)
                    bone.location.z -= 0.01
                    bone.keyframe_insert("location", frame=60)

        elif anim_name == "wobble":
            # Side-to-side wobble
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("rotation_euler", frame=1)
                root.rotation_euler.z = radians(5)
                root.keyframe_insert("rotation_euler", frame=10)
                root.rotation_euler.z = radians(-5)
                root.keyframe_insert("rotation_euler", frame=20)
                root.rotation_euler.z = 0
                root.keyframe_insert("rotation_euler", frame=30)

        elif anim_name == "eye_blink":
            for eye in ["eye_L", "eye_R"]:
                bone = armature.pose.bones.get(eye)
                if bone:
                    bone.keyframe_insert("scale", frame=1)
                    bone.scale.y = 0.1
                    bone.keyframe_insert("scale", frame=5)
                    bone.scale.y = 1.0
                    bone.keyframe_insert("scale", frame=10)

        elif anim_name == "mouth_shapes":
            mouth = armature.pose.bones.get("mouth")
            if mouth:
                mouth.keyframe_insert("scale", frame=1)
                mouth.scale.y = 1.5
                mouth.keyframe_insert("scale", frame=15)
                mouth.scale.y = 0.5
                mouth.keyframe_insert("scale", frame=30)
                mouth.scale.y = 1.0
                mouth.keyframe_insert("scale", frame=40)

        # ... similar for other animations

        bpy.ops.object.mode_set(mode='OBJECT')

    # Set default action
    armature.animation_data.action = bpy.data.actions.get(f"{food_name}_idle")

# =============================================================================
# FOOD GENERATION
# =============================================================================

def generate_food(spec: FoodSpec) -> bpy.types.Object:
    """Generate a complete food asset from spec"""
    # Clear scene
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for coll in bpy.data.collections:
        if coll.users == 0:
            bpy.data.collections.remove(coll)

    # Create collections
    create_collection("Geometry")
    create_collection("Rig")
    create_collection("StackPoints")
    create_collection("Components_eyes")
    create_collection("Components_mouths")
    create_collection("Components_accessories")

    # Create base geometry
    food_obj = create_primitive(spec.base_shape)
    food_obj.name = f"{spec.name}_v1"

    # Add subdivision for organic shapes
    if spec.base_shape in ["sphere", "capsule"]:
        add_subdivision(food_obj, levels=2)

    # Decimate to target
    decimate_to_target(food_obj, spec.tris_target)

    # Create materials
    for mat_spec in spec.materials:
        mat = create_material(mat_spec)
        if food_obj.data.materials:
            food_obj.data.materials[0] = mat
        else:
            food_obj.data.materials.append(mat)

    # Load components
    for comp_type, comp_name in spec.components.items():
        load_component(comp_type, comp_name, food_obj)

    # Add accessories
    for acc_name in spec.accessories:
        load_component("accessories", acc_name, food_obj)

    # Apply mutation if specified
    if spec.mutation and spec.mutation in MUTATIONS:
        apply_mutation(food_obj, spec.mutation)

    # Create face rig
    rig = create_face_rig(food_obj, f"arm_{spec.name}_face_v1")

    # Create stack points
    create_stack_points(food_obj)

    # Create animations
    create_food_animations(rig, spec.name)

    # Create LODs
    create_lods(food_obj, spec.name)

    return food_obj

def apply_mutation(obj: bpy.types.Object, mutation: str):
    """Apply mutation material changes"""
    mut = MUTATIONS[mutation]
    for mat in obj.data.materials:
        if mat.use_nodes:
            bsdf = None
            for node in mat.node_tree.nodes:
                if node.type == 'BSDF_PRINCIPLED':
                    bsdf = node
                    break
            if bsdf:
                if 'metallic' in mut:
                    bsdf.inputs['Metallic'].default_value = mut['metallic']
                if 'roughness' in mut:
                    bsdf.inputs['Roughness'].default_value = mut['roughness']
                if 'ior' in mut:
                    bsdf.inputs['IOR'].default_value = mut['ior']
                if 'transmission' in mut:
                    bsdf.inputs['Transmission Weight'].default_value = mut['transmission']
                if 'emission' in mut:
                    # Emission Color expects 4 values (RGBA)
                    emission = mut['emission']
                    if len(emission) == 4:
                        bsdf.inputs['Emission Color'].default_value = (*emission[:3], 1.0)
                        bsdf.inputs['Emission Strength'].default_value = emission[3]
                    elif len(emission) == 3:
                        bsdf.inputs['Emission Color'].default_value = (*emission, 1.0)
                        bsdf.inputs['Emission Strength'].default_value = 1.0

def create_lods(base_obj: bpy.types.Object, name: str):
    """Create LOD1 (50%) and LOD2 (25%)"""
    for lod_level, ratio in [(1, 0.5), (2, 0.25)]:
        lod_obj = base_obj.copy()
        lod_obj.data = base_obj.data.copy()
        lod_obj.name = f"{name}_lod{lod_level}_v1"

        # Link to scene first
        bpy.context.scene.collection.objects.link(lod_obj)

        mod = lod_obj.modifiers.new(name=f"Decimate_LOD{lod_level}", type='DECIMATE')
        mod.ratio = ratio
        mod.use_collapse_triangulate = True

        bpy.context.view_layer.objects.active = lod_obj
        bpy.ops.object.modifier_apply(modifier=mod.name)

        link_to_collection(lod_obj, f"Geometry_LOD{lod_level}")

# =============================================================================
# BATCH PRODUCTION
# =============================================================================

def build_food_specs(tier: str) -> List[FoodSpec]:
    """Build FoodSpec objects for a tier"""
    config = FOOD_DEFINITIONS[tier]
    specs = []

    food_list = []
    for subcat, foods in config["subcategories"].items():
        for food in foods:
            food_list.append((food, subcat))

    # Select requested count
    selected = food_list[:config["count"]]

    for name, subcat in selected:
        # Determine base shape
        if subcat in ["fruit", "vegetable"]:
            base_shape = "sphere"
        elif subcat == "snack":
            base_shape = "capsule" if "donut" not in name else "custom"
        else:
            base_shape = "box"

        # Select components based on tier
        components = {}
        if tier in ["uncommon", "rare", "epic", "legendary", "mythic"]:
            components["eyes"] = random.choice(COMPONENT_TYPES["eyes"])
            components["mouths"] = random.choice(COMPONENT_TYPES["mouths"])
        if tier in ["rare", "epic", "legendary", "mythic"]:
            components["accessories"] = random.choice(COMPONENT_TYPES["accessories"])

        # Select accessories
        accessories = []
        if tier in ["uncommon", "rare", "epic", "legendary", "mythic"]:
            acc_count = 1 if tier == "uncommon" else (2 if tier == "rare" else 3)
            accessories = random.sample(COMPONENT_TYPES["accessories"], min(acc_count, len(COMPONENT_TYPES["accessories"])))

        # Materials
        materials = []
        mat_count = 1 if tier == "common" else (2 if tier == "uncommon" else 3)
        for i in range(mat_count):
            materials.append(MaterialSpec(
                name=f"mat_{name}_{i}_v1",
                base_color=(random.uniform(0.3, 1.0), random.uniform(0.3, 1.0), random.uniform(0.3, 1.0), 1.0),
                metallic=random.uniform(0.0, 0.3) if tier in ["legendary", "mythic"] else 0.0,
                roughness=random.uniform(0.3, 0.7),
            ))

        # Mutation for legendary/mythic
        mutation = None
        if tier == "legendary":
            mutation = random.choice(["golden", "diamond"])
        elif tier == "mythic":
            mutation = random.choice(["rainbow", "radioactive"])

        spec = FoodSpec(
            name=name,
            tier=tier,
            subcategory=subcat,
            base_shape=base_shape,
            components=components,
            materials=materials,
            accessories=accessories,
            tris_target=config["tris_budget"],
            mutation=mutation,
            custom_data={"unique_rig": config.get("unique_rig", False)}
        )
        specs.append(spec)

    return specs

def save_food(food_obj: bpy.types.Object, spec: FoodSpec):
    """Save food to .blend file"""
    output_path = OUTPUT_DIR / spec.subcategory / spec.tier / f"{spec.name}.blend"
    output_path.parent.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.save_as_mainfile(filepath=str(output_path))
    print(f"  Saved: {output_path}")

def produce_tier(tier: str):
    """Produce all foods for a tier"""
    print(f"\n{'='*60}")
    print(f"PRODUCING TIER: {tier.upper()} ({FOOD_DEFINITIONS[tier]['count']} foods)")
    print(f"{'='*60}")

    specs = build_food_specs(tier)

    for i, spec in enumerate(specs):
        print(f"\n[{i+1}/{len(specs)}] Generating {spec.name} ({spec.subcategory})...")
        food_obj = generate_food(spec)
        save_food(food_obj, spec)
        print(f"  Tris: ~{spec.tris_target}, Materials: {len(spec.materials)}, Accessories: {len(spec.accessories)}")
        if spec.mutation:
            print(f"  Mutation: {spec.mutation}")

# =============================================================================
# MAIN
# =============================================================================

def main():
    import argparse
    import sys

    # Handle Blender's -- argument separator
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = argv[1:]

    parser = argparse.ArgumentParser(description="Phase 1 Food Factory Batch Production")
    parser.add_argument("--tier", choices=list(FOOD_DEFINITIONS.keys()), required=True, help="Food tier to produce")
    parser.add_argument("--count", type=int, help="Override count for tier")
    parser.add_argument("--all", action="store_true", help="Produce all tiers sequentially")
    args = parser.parse_args(argv)

    if args.all:
        for tier in ["common", "uncommon", "rare", "epic", "legendary", "mythic"]:
            produce_tier(tier)
    else:
        if args.count:
            FOOD_DEFINITIONS[args.tier]["count"] = args.count
        produce_tier(args.tier)

    print("\n✅ Batch production complete!")

if __name__ == "__main__":
    main()