#!/usr/bin/env python3
"""
Phase 1 - Environment Factory: Batch Production System
Generates supermarket sectors, restaurant tiers, and hazard types.

Components:
- 8 Supermarket Sectors (Produce, Bakery, Meat, Dairy, Frozen, Canned, Snacks, Checkout)
- 6 Restaurant Tiers (Stall → Gourmet Skyscraper)
- 5 Hazard Types (Gates, Conveyors, Wet Floors, Fans, NPCCarts)
- Modular Gondola System (already prototyped)

Usage:
    python phase1_environment_factory.py --all
    python phase1_environment_factory.py --component sectors
    python phase1_environment_factory.py --component restaurants
    python phase1_environment_factory.py --component hazards
"""

import bpy
import bmesh
import json
import random
import sys
from pathlib import Path
from mathutils import Vector
from math import radians, pi
from dataclasses import dataclass, field
from typing import List, Dict, Optional
import argparse

# =============================================================================
# CONFIGURATION
# =============================================================================

BASE_DIR = r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\blender"
OUTPUT_DIR = Path(BASE_DIR) / "environments"

# Supermarket Sectors (8 total)
SECTORS = [
    ("produce", "Produce Section", "produce", 0),      # Green theme
    ("bakery", "Bakery", "bakery", 1),                 # Warm brown/gold
    ("meat", "Meat & Seafood", "meat", 2),             # Red/white theme
    ("dairy", "Dairy & Eggs", "dairy", 3),             # Blue/white theme
    ("frozen", "Frozen Foods", "frozen", 4),           # Ice blue theme
    ("canned", "Canned & Dry Goods", "canned", 5),     # Metal/shelf theme
    ("snacks", "Snacks & Candy", "snacks", 6),         # Bright colors
    ("checkout", "Checkout Lanes", "checkout", 7),     # Neutral/tech
]

# Restaurant Tiers (6 total)
RESTAURANT_TIERS = [
    (1, "stall", "Barraquinha", 6, 1.0, "Street food stall", 500),
    (2, "food_truck", "Food Truck", 8, 1.25, "Mobile kitchen", 1500),
    (3, "bistro", "Bistrô", 10, 1.5, "Cozy restaurant", 3000),
    (4, "diner", "Lanchonete", 12, 1.75, "Classic diner", 5000),
    (5, "restaurant", "Restaurante", 14, 2.0, "Full service", 8000),
    (6, "skyscraper", "Arranha-céu Gourmet", 16, 3.0, "Luxury tower", 15000),
]

# Hazard Types (5 total)
HAZARDS = [
    ("gate", "Swinging Gates", "rotating_barrier", "Timed rotating barriers"),
    ("conveyor", "Conveyor Belts", "moving_belt", "Directional speed zones"),
    ("wet_floor", "Wet Floor Zones", "slippery_area", "Reduced friction areas"),
    ("fan", "Industrial Fans", "air_current", "Push/pull force fields"),
    ("npc_cart", "NPC Shopping Carts", "moving_obstacle", "AI-driven carts"),
]

# Gondola module types (from prototype)
GONDOLA_MODULES = [
    ("base", "Base Module", 1.0, 1.0, 1.5),      # width, depth, height
    ("corner", "Corner Module", 1.0, 1.0, 1.5),
    ("endcap", "Endcap Module", 1.0, 0.5, 1.5),
    ("wall", "Wall Module", 2.0, 0.3, 2.0),
    ("island", "Island Module", 1.5, 1.5, 1.5),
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

def create_material(name: str, color: tuple, metallic: float = 0.0, roughness: float = 0.5, emission: tuple = (0,0,0,0), transmission: float = 0.0, ior: float = 1.45):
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
    bsdf.inputs['IOR'].default_value = ior
    if transmission > 0:
        bsdf.inputs['Transmission Weight'].default_value = transmission
    if emission[3] > 0:
        bsdf.inputs['Emission Color'].default_value = (emission[0], emission[1], emission[2], 1.0)
        bsdf.inputs['Emission Strength'].default_value = emission[3]

    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (300, 0)
    links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
    return mat

def add_collision(obj, fidelity="Box"):
    """Create collision mesh for Roblox export"""
    # Duplicate object for collision
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.duplicate(linked=False)
    col = bpy.context.active_object
    col.name = f"col_{obj.name}"
    col.data.name = f"col_{obj.data.name}"

    # Link to Collision collection
    coll = create_collection("Collision")
    coll.objects.link(col)

    # Unlink from other collections
    for c in obj.users_collection:
        c.objects.unlink(col)

    # Simplify collision mesh
    bpy.context.view_layer.objects.active = col
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    if fidelity == "Box":
        # Use convex hull for box collision
        bpy.ops.mesh.convex_hull()
    elif fidelity == "Hull":
        bpy.ops.mesh.convex_hull()
    # For "PreciseConvexDecomposition" we'd need external tool, use Hull for now
    bpy.ops.object.mode_set(mode='OBJECT')

    # Remove materials
    col.data.materials.clear()

    # Mark as collision for export
    col["collision"] = True
    col["collision_fidelity"] = fidelity

    obj.select_set(False)
    return col

def create_snap_point(name: str, parent: bpy.types.Object, location: tuple):
    empty = bpy.data.objects.new(name, None)
    empty.empty_display_type = 'ARROWS'
    empty.empty_display_size = 0.1
    empty.location = location
    empty.parent = parent
    link_to_collection(empty, "SnapPoints")
    return empty

# =============================================================================
# SECTOR GENERATION
# =============================================================================

SECTOR_COLORS = {
    "produce": [(0.2, 0.6, 0.2), (0.3, 0.7, 0.3), (0.1, 0.5, 0.1)],
    "bakery": [(0.6, 0.4, 0.2), (0.7, 0.5, 0.3), (0.8, 0.6, 0.4)],
    "meat": [(0.7, 0.2, 0.2), (0.8, 0.3, 0.3), (0.9, 0.9, 0.9)],
    "dairy": [(0.2, 0.4, 0.8), (0.3, 0.5, 0.9), (0.95, 0.95, 1.0)],
    "frozen": [(0.3, 0.6, 0.9), (0.4, 0.7, 1.0), (0.6, 0.8, 1.0)],
    "canned": [(0.5, 0.5, 0.5), (0.6, 0.6, 0.6), (0.4, 0.4, 0.4)],
    "snacks": [(1.0, 0.5, 0.0), (1.0, 0.3, 0.5), (0.5, 0.2, 0.8)],
    "checkout": [(0.3, 0.3, 0.3), (0.2, 0.2, 0.4), (0.0, 0.7, 1.0)],
}

SECTOR_PROPS = {
    "produce": ["apple_crate", "banana_stand", "lettuce_bin", "tomato_stack", "corn_pile"],
    "bakery": ["bread_rack", "croissant_tray", "cake_display", "bagel_bin", "donut_case"],
    "meat": ["meat_counter", "fish_ice_bed", "sausage_hanger", "cutting_board", "scale"],
    "dairy": ["milk_fridge", "cheese_wheel", "yogurt_shelf", "butter_tub", "egg_carton"],
    "frozen": ["freezer_door", "ice_cream_tub", "frozen_pea_bag", "pizza_box", "ice_block"],
    "canned": ["shelf_unit", "can_pyramid", "jar_row", "box_stack", "bulk_bin"],
    "snacks": ["chip_rack", "candy_jar", "cookie_box", "soda_fridge", "gumball_machine"],
    "checkout": ["register", "conveyor_belt", "bagging_area", "scanner", "card_reader"],
}

def generate_sector(sector_id: str, sector_name: str, theme: str, index: int):
    """Generate a supermarket sector"""
    # Clear scene
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for coll in bpy.data.collections:
        if coll.users == 0:
            bpy.data.collections.remove(coll)

    create_collection("Geometry")
    create_collection("Props")
    create_collection("SnapPoints")
    create_collection("Collision")
    create_collection("Lighting")

    colors = SECTOR_COLORS.get(theme, [(0.5, 0.5, 0.5)])
    props = SECTOR_PROPS.get(theme, ["crate", "shelf", "bin"])

    # Floor
    bpy.ops.mesh.primitive_plane_add(size=20, location=(0, 0, 0))
    floor = bpy.context.active_object
    floor.name = f"{sector_id}_floor"
    floor_mat = create_material(f"mat_{sector_id}_floor", colors[0], roughness=0.8)
    floor.data.materials.append(floor_mat)
    link_to_collection(floor, "Geometry")

    # Walls
    for i, (loc, rot) in enumerate([
        ((0, -10, 2.5), (0, 0, 0)),      # Back
        ((0, 10, 2.5), (0, 0, 0)),       # Front
        ((-10, 0, 2.5), (0, 0, radians(90))),  # Left
        ((10, 0, 2.5), (0, 0, radians(90))),   # Right
    ]):
        bpy.ops.mesh.primitive_plane_add(size=20, location=loc, rotation=rot)
        wall = bpy.context.active_object
        wall.name = f"{sector_id}_wall_{i}"
        wall_mat = create_material(f"mat_{sector_id}_wall", colors[1], roughness=0.7)
        wall.data.materials.append(wall_mat)
        link_to_collection(wall, "Geometry")

    # Gondola rows (3 rows, 4 modules each)
    for row in range(3):
        y_pos = -6 + row * 6
        for col in range(4):
            x_pos = -6 + col * 4

            # Base gondola module
            bpy.ops.mesh.primitive_cube_add(size=1, location=(x_pos, y_pos, 0.75))
            gondola = bpy.context.active_object
            gondola.name = f"{sector_id}_gondola_{row}_{col}"
            gondola.scale = (1.5, 0.5, 1.5)

            gondola_mat = create_material(f"mat_{sector_id}_gondola", colors[2], roughness=0.6)
            gondola.data.materials.append(gondola_mat)

            apply_transforms(gondola)
            add_collision(gondola, "Box")
            link_to_collection(gondola, "Geometry")

            # Snap points on gondola
            create_snap_point(f"Snap_{sector_id}_Gondola_{row}_{col}_Top", gondola, (0, 0, 1.0))
            create_snap_point(f"Snap_{sector_id}_Gondola_{row}_{col}_Front", gondola, (0, 0.6, 0.5))

            # Props on gondola
            for p_idx, prop_name in enumerate(props[:3]):
                bpy.ops.mesh.primitive_cube_add(size=0.3, location=(x_pos + random.uniform(-0.5, 0.5), y_pos + random.uniform(-0.3, 0.3), 1.6))
                prop = bpy.context.active_object
                prop.name = f"{sector_id}_{prop_name}_{row}_{col}_{p_idx}"
                prop_mat = create_material(f"mat_{sector_id}_{prop_name}",
                    (random.uniform(0.2, 0.8), random.uniform(0.2, 0.8), random.uniform(0.2, 0.8)),
                    roughness=0.5)
                prop.data.materials.append(prop_mat)
                apply_transforms(prop)
                link_to_collection(prop, "Props")

    # Sector sign
    bpy.ops.mesh.primitive_plane_add(size=4, location=(0, 0, 4))
    sign = bpy.context.active_object
    sign.name = f"{sector_id}_sign"
    sign.rotation_euler = (radians(-90), 0, 0)
    sign_mat = create_material(f"mat_{sector_id}_sign", colors[1], emission=(colors[1][0], colors[1][1], colors[1][2], 1.0))
    sign.data.materials.append(sign_mat)
    link_to_collection(sign, "Geometry")

    # Note: No lighting added - Roblox handles lighting in-engine

    # Save
    output_path = OUTPUT_DIR / "sectors" / f"{sector_id}.blend"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(output_path))
    print(f"  Saved sector: {output_path}")

# =============================================================================
# RESTAURANT GENERATION
# =============================================================================

TIER_COLORS = {
    1: (0.6, 0.4, 0.2),    # Stall - wood
    2: (0.8, 0.3, 0.2),    # Food Truck - red
    3: (0.4, 0.3, 0.6),    # Bistro - purple
    4: (0.8, 0.6, 0.2),    # Diner - gold/red
    5: (0.2, 0.2, 0.5),    # Restaurant - dark blue
    6: (0.1, 0.1, 0.3),    # Skyscraper - dark glass
}

def generate_restaurant(tier: int, id_name: str, display_name: str, slots: int, income_mult: float, description: str, tris_budget: int):
    """Generate a restaurant tier"""
    # Clear scene
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for coll in bpy.data.collections:
        if coll.users == 0:
            bpy.data.collections.remove(coll)

    create_collection("Geometry")
    create_collection("Props")
    create_collection("SnapPoints")
    create_collection("Collision")
    create_collection("Lighting")
    create_collection("Kitchen")
    create_collection("Dining")

    color = TIER_COLORS[tier]

    # Scale based on tier
    scale = 1.0 + (tier - 1) * 0.5
    floors = 1 if tier <= 2 else (2 if tier <= 4 else tier - 2)

    for floor_idx in range(floors):
        z_base = floor_idx * 4 * scale

        # Floor slab
        bpy.ops.mesh.primitive_plane_add(size=10*scale, location=(0, 0, z_base))
        floor_obj = bpy.context.active_object
        floor_obj.name = f"{id_name}_floor_{floor_idx}"
        floor_mat = create_material(f"mat_{id_name}_floor", color, roughness=0.7)
        floor_obj.data.materials.append(floor_mat)
        link_to_collection(floor_obj, "Geometry")

        # Walls
        for i, (loc, rot) in enumerate([
            ((0, -5*scale, z_base + 2*scale), (0, 0, 0)),
            ((0, 5*scale, z_base + 2*scale), (0, 0, 0)),
            ((-5*scale, 0, z_base + 2*scale), (0, 0, radians(90))),
            ((5*scale, 0, z_base + 2*scale), (0, 0, radians(90))),
        ]):
            bpy.ops.mesh.primitive_plane_add(size=10*scale, location=loc, rotation=rot)
            wall = bpy.context.active_object
            wall.name = f"{id_name}_wall_{floor_idx}_{i}"
            wall_mat = create_material(f"mat_{id_name}_wall", tuple(c*0.8 for c in color), roughness=0.6)
            wall.data.materials.append(wall_mat)
            link_to_collection(wall, "Geometry")

            # Windows on upper floors
            if floor_idx > 0 or tier >= 3:
                for w in range(3):
                    bpy.ops.mesh.primitive_plane_add(size=1.5*scale, location=(loc[0] + (w-1)*2*scale, loc[1], z_base + 2*scale))
                    window = bpy.context.active_object
                    window.name = f"{id_name}_window_{floor_idx}_{i}_{w}"
                    window.rotation_euler = rot
                    window_mat = create_material(f"mat_{id_name}_glass", (0.8, 0.9, 1.0), transmission=0.9, roughness=0.05)
                    window.data.materials.append(window_mat)
                    link_to_collection(window, "Geometry")

        # Dining tables (slots)
        tables_per_floor = max(1, slots // floors)
        for t in range(tables_per_floor):
            angle = (t / tables_per_floor) * 2 * pi
            r = 3 * scale
            bpy.ops.mesh.primitive_cylinder_add(radius=0.5*scale, depth=0.05*scale, location=(r*radians(angle), r*radians(angle), z_base + 0.025*scale))
            table = bpy.context.active_object
            table.name = f"{id_name}_table_{floor_idx}_{t}"
            table_mat = create_material(f"mat_{id_name}_table", tuple(c*0.6 for c in color), roughness=0.5)
            table.data.materials.append(table_mat)
            apply_transforms(table)
            link_to_collection(table, "Dining")

            # Chairs
            for c in range(4):
                chair_angle = angle + (c / 4) * 2 * pi
                bpy.ops.mesh.primitive_cube_add(size=0.3*scale, location=((r+0.7)*scale*radians(chair_angle), (r+0.7)*scale*radians(chair_angle), z_base + 0.4*scale))
                chair = bpy.context.active_object
                chair.name = f"{id_name}_chair_{floor_idx}_{t}_{c}"
                chair.data.materials.append(table_mat)
                apply_transforms(chair)
                link_to_collection(chair, "Dining")

        # Kitchen on ground floor
        if floor_idx == 0:
            # Counter
            bpy.ops.mesh.primitive_cube_add(size=3*scale, location=(0, -4*scale, z_base + 0.5*scale))
            counter = bpy.context.active_object
            counter.name = f"{id_name}_counter"
            counter.scale = (1.0, 0.3, 0.5)
            counter_mat = create_material(f"mat_{id_name}_counter", (0.3, 0.3, 0.3), metallic=0.5, roughness=0.3)
            counter.data.materials.append(counter_mat)
            apply_transforms(counter)
            add_collision(counter, "Box")
            link_to_collection(counter, "Kitchen")

            # Equipment
            for eq_name, pos in [("grill", (-1, -4, 1)), ("fridge", (1, -4, 1)), ("prep", (0, -4.5, 1))]:
                bpy.ops.mesh.primitive_cube_add(size=0.8*scale, location=(pos[0]*scale, pos[1]*scale, z_base + pos[2]*scale))
                eq = bpy.context.active_object
                eq.name = f"{id_name}_{eq_name}"
                eq_mat = create_material(f"mat_{id_name}_{eq_name}", (0.2, 0.2, 0.2), metallic=0.8, roughness=0.2)
                eq.data.materials.append(eq_mat)
                apply_transforms(eq)
                link_to_collection(eq, "Kitchen")

    # Roof
    bpy.ops.mesh.primitive_plane_add(size=11*scale, location=(0, 0, floors * 4 * scale))
    roof = bpy.context.active_object
    roof.name = f"{id_name}_roof"
    roof_mat = create_material(f"mat_{id_name}_roof", (0.1, 0.1, 0.1), roughness=0.9)
    roof.data.materials.append(roof_mat)
    link_to_collection(roof, "Geometry")

    # Sign
    bpy.ops.mesh.primitive_plane_add(size=3*scale, location=(0, 5.5*scale, floors * 2 * scale))
    sign = bpy.context.active_object
    sign.name = f"{id_name}_sign"
    sign.rotation_euler = (radians(-90), 0, 0)
    sign_mat = create_material(f"mat_{id_name}_sign", color, emission=(color[0], color[1], color[2], 2.0))
    sign.data.materials.append(sign_mat)
    link_to_collection(sign, "Geometry")

    # Save
    output_path = OUTPUT_DIR / "restaurants" / f"{id_name}.blend"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(output_path))
    print(f"  Saved restaurant: {output_path} (slots: {slots}, income: {income_mult}x)")

# =============================================================================
# HAZARD GENERATION
# =============================================================================

def generate_hazard(hazard_id: str, display_name: str, mech_type: str, description: str):
    """Generate a hazard type"""
    # Clear scene
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for coll in bpy.data.collections:
        if coll.users == 0:
            bpy.data.collections.remove(coll)

    create_collection("Geometry")
    create_collection("Collision")
    create_collection("Triggers")
    create_collection("VFX")

    if mech_type == "rotating_barrier":
        # Swinging gate
        for i in range(2):
            bpy.ops.mesh.primitive_cube_add(size=1, location=((i-0.5)*2.5, 0, 1.5))
            gate = bpy.context.active_object
            gate.name = f"{hazard_id}_gate_{i}"
            gate.scale = (0.1, 1.5, 3.0)
            gate_mat = create_material(f"mat_{hazard_id}_gate", (0.6, 0.2, 0.2), metallic=0.5, roughness=0.3)
            gate.data.materials.append(gate_mat)
            apply_transforms(gate)
            add_collision(gate, "Box")
            link_to_collection(gate, "Geometry")

            # Hinge point
            create_snap_point(f"{hazard_id}_hinge_{i}", gate, ((i-0.5)*-2.5, 0, 0))

        # Warning stripes
        for i in range(2):
            bpy.ops.mesh.primitive_plane_add(size=2, location=((i-0.5)*2.5, 0, 0.05))
            stripe = bpy.context.active_object
            stripe.name = f"{hazard_id}_stripe_{i}"
            stripe.rotation_euler = (radians(-90), 0, 0)
            stripe_mat = create_material(f"mat_{hazard_id}_stripe", (1.0, 0.0, 0.0) if i % 2 == 0 else (1.0, 1.0, 0.0), emission=(1,0,0,1) if i%2==0 else (1,1,0,1))
            stripe.data.materials.append(stripe_mat)
            link_to_collection(stripe, "VFX")

        # Trigger zone
        bpy.ops.mesh.primitive_plane_add(size=6, location=(0, 0, 0.1))
        trigger = bpy.context.active_object
        trigger.name = f"{hazard_id}_trigger"
        trigger_mat = create_material(f"mat_{hazard_id}_trigger", (1, 0, 0, 0.3))
        trigger.data.materials.append(trigger_mat)
        link_to_collection(trigger, "Triggers")

    elif mech_type == "moving_belt":
        # Conveyor belt
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0.2))
        belt = bpy.context.active_object
        belt.name = f"{hazard_id}_belt"
        belt.scale = (5.0, 1.5, 0.2)
        belt_mat = create_material(f"mat_{hazard_id}_belt", (0.2, 0.2, 0.2), metallic=0.3, roughness=0.8)
        belt.data.materials.append(belt_mat)
        apply_transforms(belt)
        add_collision(belt, "Box")
        link_to_collection(belt, "Geometry")

        # Direction arrows
        for i in range(5):
            bpy.ops.mesh.primitive_cone_add(radius1=0.1, radius2=0.0, depth=0.3, location=(-2 + i*1, 0, 0.5))
            arrow = bpy.context.active_object
            arrow.name = f"{hazard_id}_arrow_{i}"
            arrow_mat = create_material(f"mat_{hazard_id}_arrow", (1.0, 1.0, 0.0), emission=(1,1,0,1))
            arrow.data.materials.append(arrow_mat)
            link_to_collection(arrow, "VFX")

        # Side rails
        for side in [-1, 1]:
            bpy.ops.mesh.primitive_cube_add(size=1, location=(0, side*1.8, 0.6))
            rail = bpy.context.active_object
            rail.name = f"{hazard_id}_rail_{'L' if side==-1 else 'R'}"
            rail.scale = (5.0, 0.1, 1.0)
            rail_mat = create_material(f"mat_{hazard_id}_rail", (0.5, 0.5, 0.5), metallic=0.8, roughness=0.2)
            rail.data.materials.append(rail_mat)
            apply_transforms(rail)
            add_collision(rail, "Box")
            link_to_collection(rail, "Geometry")

    elif mech_type == "slippery_area":
        # Wet floor zone
        bpy.ops.mesh.primitive_cylinder_add(radius=3, depth=0.05, location=(0, 0, 0.025))
        wet = bpy.context.active_object
        wet.name = f"{hazard_id}_zone"
        wet_mat = create_material(f"mat_{hazard_id}_water", (0.1, 0.3, 0.8), transmission=0.3, roughness=0.01, ior=1.33)
        wet.data.materials.append(wet_mat)
        apply_transforms(wet)
        link_to_collection(wet, "Geometry")

        # Warning sign
        bpy.ops.mesh.primitive_cone_add(radius1=0.5, radius2=0.0, depth=1, location=(0, 3.5, 0.5))
        sign = bpy.context.active_object
        sign.name = f"{hazard_id}_warning"
        sign_mat = create_material(f"mat_{hazard_id}_warning", (1.0, 0.5, 0.0), emission=(1,0.5,0,1))
        sign.data.materials.append(sign_mat)
        apply_transforms(sign)
        link_to_collection(sign, "VFX")

        # Slip particles
        create_snap_point(f"{hazard_id}_particle_spawn", wet, (0, 0, 0.1))

    elif mech_type == "air_current":
        # Industrial fan
        bpy.ops.mesh.primitive_cylinder_add(radius=0.8, depth=0.5, location=(0, 0, 2))
        fan_base = bpy.context.active_object
        fan_base.name = f"{hazard_id}_base"
        fan_mat = create_material(f"mat_{hazard_id}_fan", (0.3, 0.3, 0.3), metallic=0.7, roughness=0.3)
        fan_base.data.materials.append(fan_mat)
        apply_transforms(fan_base)
        add_collision(fan_base, "Box")
        link_to_collection(fan_base, "Geometry")

        # Blades
        for i in range(4):
            bpy.ops.mesh.primitive_plane_add(size=1.5, location=(0, 0, 2.25))
            blade = bpy.context.active_object
            blade.name = f"{hazard_id}_blade_{i}"
            blade.rotation_euler = (radians(90), 0, radians(i * 90))
            blade_mat = create_material(f"mat_{hazard_id}_blade", (0.6, 0.6, 0.6), metallic=0.8, roughness=0.2)
            blade.data.materials.append(blade_mat)
            blade.parent = fan_base
            link_to_collection(blade, "Geometry")

        # Air flow visual
        for i in range(3):
            bpy.ops.mesh.primitive_cone_add(radius1=0.5, radius2=0.0, depth=2, location=(0, 0, 3.5 + i*2.5))
            flow = bpy.context.active_object
            flow.name = f"{hazard_id}_flow_{i}"
            flow_mat = create_material(f"mat_{hazard_id}_flow", (0.5, 0.7, 1.0), transmission=0.5, roughness=0.1, emission=(0.5,0.7,1,0.3))
            flow.data.materials.append(flow_mat)
            link_to_collection(flow, "VFX")

        # Danger zone
        bpy.ops.mesh.primitive_plane_add(size=6, location=(0, 0, 0.1))
        danger = bpy.context.active_object
        danger.name = f"{hazard_id}_danger_zone"
        danger_mat = create_material(f"mat_{hazard_id}_danger", (1.0, 0.2, 0.2, 0.3))
        danger.data.materials.append(danger_mat)
        link_to_collection(danger, "Triggers")

    elif mech_type == "moving_obstacle":
        # NPC Shopping Cart
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0.5))
        cart = bpy.context.active_object
        cart.name = f"{hazard_id}_cart"
        cart.scale = (0.8, 1.2, 0.8)
        cart_mat = create_material(f"mat_{hazard_id}_cart", (0.6, 0.6, 0.6), metallic=0.8, roughness=0.3)
        cart.data.materials.append(cart_mat)
        apply_transforms(cart)
        add_collision(cart, "Hull")
        link_to_collection(cart, "Geometry")

        # Basket
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 1.1))
        basket = bpy.context.active_object
        basket.name = f"{hazard_id}_basket"
        basket.scale = (0.7, 1.0, 0.5)
        basket.parent = cart
        basket.data.materials.append(cart_mat)
        apply_transforms(basket)
        link_to_collection(basket, "Geometry")

        # Wheels
        for wx, wy in [(-0.4, -0.6), (0.4, -0.6), (-0.4, 0.6), (0.4, 0.6)]:
            bpy.ops.mesh.primitive_cylinder_add(radius=0.1, depth=0.1, location=(wx, wy, 0.1))
            wheel = bpy.context.active_object
            wheel.name = f"{hazard_id}_wheel_{wx}_{wy}"
            wheel.rotation_euler = (radians(90), 0, 0)
            wheel_mat = create_material(f"mat_{hazard_id}_wheel", (0.1, 0.1, 0.1), roughness=0.9)
            wheel.data.materials.append(wheel_mat)
            wheel.parent = cart
            link_to_collection(wheel, "Geometry")

        # Path indicator
        for i in range(10):
            bpy.ops.mesh.primitive_torus_add(location=(i*1 - 4.5, 0, 0.1), major_radius=0.15, minor_radius=0.03)
            path_mark = bpy.context.active_object
            path_mark.name = f"{hazard_id}_path_{i}"
            path_mat = create_material(f"mat_{hazard_id}_path", (0.0, 0.8, 0.3), emission=(0,0.8,0.3,0.5))
            path_mark.data.materials.append(path_mat)
            link_to_collection(path_mark, "VFX")

    # Save
    output_path = OUTPUT_DIR / "hazards" / f"{hazard_id}.blend"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(output_path))
    print(f"  Saved hazard: {output_path}")

# =============================================================================
# GONDOLA VARIANTS
# =============================================================================

def generate_gondola_variants():
    """Generate additional gondola module variants"""
    # Clear scene
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for coll in bpy.data.collections:
        if coll.users == 0:
            bpy.data.collections.remove(coll)

    create_collection("Geometry")
    create_collection("Collision")
    create_collection("SnapPoints")

    for module_id, display_name, w, d, h in GONDOLA_MODULES:
        # Create module
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, h/2))
        module = bpy.context.active_object
        module.name = f"gondola_{module_id}_v1"
        module.scale = (w, d, h)

        # Wood material
        mat = create_material(f"mat_gondola_{module_id}_wood", (0.4, 0.3, 0.2), roughness=0.6)
        module.data.materials.append(mat)

        # Metal trim
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, h))
        trim = bpy.context.active_object
        trim.name = f"gondola_{module_id}_trim"
        trim.scale = (w+0.02, d+0.02, 0.05)
        trim_mat = create_material(f"mat_gondola_{module_id}_metal", (0.5, 0.5, 0.5), metallic=0.8, roughness=0.2)
        trim.data.materials.append(trim_mat)
        trim.parent = module

        apply_transforms(module)
        add_collision(module, "Box")
        link_to_collection(module, "Geometry")

        # Snap points
        create_snap_point(f"Snap_{module_id}_Top", module, (0, 0, h/2))
        create_snap_point(f"Snap_{module_id}_Bottom", module, (0, 0, -h/2))
        create_snap_point(f"Snap_{module_id}_Front", module, (0, d/2, 0))
        create_snap_point(f"Snap_{module_id}_Back", module, (0, -d/2, 0))
        create_snap_point(f"Snap_{module_id}_Left", module, (-w/2, 0, 0))
        create_snap_point(f"Snap_{module_id}_Right", module, (w/2, 0, 0))

        # Shelf snap points
        for shelf_h in [0.4, 0.8, 1.2]:
            if shelf_h < h:
                create_snap_point(f"Snap_{module_id}_Shelf_{shelf_h}", module, (0, 0, shelf_h - h/2))

        # Save individual module
        output_path = OUTPUT_DIR / "gondolas" / f"gondola_{module_id}.blend"
        output_path.parent.mkdir(parents=True, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(output_path))
        print(f"  Saved gondola module: {output_path}")

# =============================================================================
# MAIN
# =============================================================================

def main():
    argv = sys.argv
    if "--" in argv:
        idx = argv.index("--")
        args_list = argv[idx + 1:]
    else:
        args_list = argv[1:]

    parser = argparse.ArgumentParser(description="Phase 1 Environment Factory Batch Production")
    parser.add_argument("--component", choices=["sectors", "restaurants", "hazards", "gondolas", "all"], default="all")
    args = parser.parse_args(args_list)

    if args.component in ["sectors", "all"]:
        print(f"\n{'='*60}")
        print("GENERATING SUPERMARKET SECTORS (8)")
        print(f"{'='*60}")
        for sector_id, name, theme, index in SECTORS:
            print(f"\nGenerating {name} ({sector_id})...")
            generate_sector(sector_id, name, theme, index)

    if args.component in ["restaurants", "all"]:
        print(f"\n{'='*60}")
        print("GENERATING RESTAURANT TIERS (6)")
        print(f"{'='*60}")
        for tier, id_name, display_name, slots, income, desc, tris in RESTAURANT_TIERS:
            print(f"\nGenerating {display_name} ({id_name})...")
            generate_restaurant(tier, id_name, display_name, slots, income, desc, tris)

    if args.component in ["hazards", "all"]:
        print(f"\n{'='*60}")
        print("GENERATING HAZARD TYPES (5)")
        print(f"{'='*60}")
        for hazard_id, display_name, mech_type, desc in HAZARDS:
            print(f"\nGenerating {display_name} ({hazard_id})...")
            generate_hazard(hazard_id, display_name, mech_type, desc)

    if args.component in ["gondolas", "all"]:
        print(f"\n{'='*60}")
        print("GENERATING GONDOLA VARIANTS (5)")
        print(f"{'='*60}")
        generate_gondola_variants()

    print("\n✅ Environment batch production complete!")

if __name__ == "__main__":
    main()