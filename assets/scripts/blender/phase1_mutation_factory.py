#!/usr/bin/env python3
"""
Phase 1 - Mutation Factory: Batch Production System
Generates 15 mutations with material/geometry/VFX variants.

Mutation Types (3 per tier × 5 tiers):
1. Material Swap (common) - Color/metallic/roughness changes
2. Geometry Delta (uncommon) - Added meshes (crystals, frost, etc.)
3. VFX + Material (rare) - Particle systems, animated emissions
4. Full Replacement (epic) - Complete mesh swap + rig
5. Reality Warp (legendary/mythic) - Shader distortion, post-process

Usage:
    python phase1_mutation_factory.py --all
    python phase1_mutation_factory.py --tier common
"""

import bpy
import bmesh
import json
import random
from pathlib import Path
from mathutils import Vector
from math import radians
from dataclasses import dataclass, field
from typing import List, Dict, Optional
import argparse

# =============================================================================
# CONFIGURATION
# =============================================================================

BASE_DIR = r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\blender"
OUTPUT_DIR = Path(BASE_DIR) / "mutations"

# Mutation definitions - 15 total across 5 tiers
MUTATION_DEFINITIONS = {
    "common": {
        "count": 3,
        "type": "material_swap",
        "mutations": [
            ("golden", "Metallic gold finish", {"metallic": 1.0, "roughness": 0.2, "color": (1.0, 0.84, 0.0)}),
            ("silvered", "Polished silver finish", {"metallic": 0.9, "roughness": 0.1, "color": (0.75, 0.75, 0.75)}),
            ("copper", "Copper patina finish", {"metallic": 0.8, "roughness": 0.4, "color": (0.72, 0.45, 0.2)}),
        ]
    },
    "uncommon": {
        "count": 3,
        "type": "geometry_delta",
        "mutations": [
            ("frozen", "Crystalline ice coating", {"geometry": "crystals", "material": "ice", "particles": "frost"}),
            ("crystallized", "Gemstone growths", {"geometry": "gems", "material": "gem", "particles": "sparkle"}),
            ("overgrown", "Vines and moss", {"geometry": "vines", "material": "organic", "particles": "pollen"}),
        ]
    },
    "rare": {
        "count": 3,
        "type": "vfx_material",
        "mutations": [
            ("radioactive", "Glowing green aura", {"emission": (0.2, 1.0, 0.2, 2.0), "pulse": True, "particles": "rad"}),
            ("shadow", "Dark void tendrils", {"emission": (0.1, 0.0, 0.2, 1.5), "dissolve": True, "particles": "shadow"}),
            ("electric", "Arcing lightning", {"emission": (0.2, 0.6, 1.0, 3.0), "arc": True, "particles": "spark"}),
        ]
    },
    "epic": {
        "count": 3,
        "type": "full_replacement",
        "mutations": [
            ("diamond", "Pure diamond form", {"geometry": "diamond", "ior": 2.42, "dispersion": True}),
            ("obsidian", "Volcanic glass", {"geometry": "obsidian", "emission": (1.0, 0.3, 0.0, 1.0), "lava_veins": True}),
            ("celestial", "Starlight body", {"geometry": "celestial", "emission_animated": True, "stars": True}),
        ]
    },
    "legendary": {
        "count": 3,
        "type": "reality_warp",
        "mutations": [
            ("rainbow", "Prismatic shift", {"anisotropy": 0.8, "hue_shift": True, "chromatic_aberration": True}),
            ("void", "Reality tear", {"dissolve_shader": True, "gravity_well": True, "time_dilation": True}),
            ("phoenix", "Eternal flame", {"fire_sim": True, "ash_particles": True, "rebirth_cycle": True}),
        ]
    }
}

# Base food to apply mutations to (for testing)
BASE_FOODS = ["strawberry", "golden_burger", "idle_test"]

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

def create_material(name: str, **params):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    bsdf = nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.location = (0, 0)

    # Apply parameters
    if 'color' in params:
        bsdf.inputs['Base Color'].default_value = params['color'] + (1.0,) if len(params['color']) == 3 else params['color']
    if 'metallic' in params:
        bsdf.inputs['Metallic'].default_value = params['metallic']
    if 'roughness' in params:
        bsdf.inputs['Roughness'].default_value = params['roughness']
    if 'ior' in params:
        bsdf.inputs['IOR'].default_value = params['ior']
    if 'transmission' in params:
        bsdf.inputs['Transmission Weight'].default_value = params['transmission']
    if 'emission' in params:
        em = params['emission']
        if len(em) >= 4:
            bsdf.inputs['Emission Color'].default_value = (*em[:3], 1.0)
            bsdf.inputs['Emission Strength'].default_value = em[3]
        elif len(em) == 3:
            bsdf.inputs['Emission Color'].default_value = (*em, 1.0)
            bsdf.inputs['Emission Strength'].default_value = 1.0
    if 'anisotropy' in params:
        # Anisotropy may not be available in all Blender versions
        try:
            bsdf.inputs['Anisotropy'].default_value = params['anisotropy']
        except KeyError:
            pass
    if 'anisotropy_rotation' in params:
        try:
            bsdf.inputs['Anisotropy Rotation'].default_value = params['anisotropy_rotation']
        except KeyError:
            pass

    bsdf.inputs['IOR'].default_value = params.get('ior', 1.45)

    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (300, 0)
    links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])

    return mat

def create_geometry(geom_type: str, parent: bpy.types.Object, scale: float = 1.0) -> List[bpy.types.Object]:
    """Create procedural mutation geometry"""
    objects = []

    if geom_type == "crystals":
        # Ice crystals
        for i in range(8):
            bpy.ops.mesh.primitive_cone_add(radius1=0.03*scale, radius2=0.0, depth=0.15*scale)
            crystal = bpy.context.active_object
            crystal.name = f"{parent.name}_crystal_{i}"
            # Random position on surface
            angle = (i / 8) * 2 * 3.14159
            height = random.uniform(-0.3, 0.5) * scale
            crystal.location = (0.4*scale*radians(angle), 0.4*scale*radians(angle), height)
            crystal.rotation_euler = (radians(random.uniform(-30, 30)), 0, radians(angle))
            crystal.parent = parent
            objects.append(crystal)

    elif geom_type == "gems":
        # Gemstones
        for i in range(6):
            bpy.ops.mesh.primitive_ico_sphere_add(radius=0.04*scale, subdivisions=2)
            gem = bpy.context.active_object
            gem.name = f"{parent.name}_gem_{i}"
            angle = (i / 6) * 2 * 3.14159
            gem.location = (0.35*scale*radians(angle), 0.35*scale*radians(angle), random.uniform(-0.2, 0.4)*scale)
            gem.parent = parent
            objects.append(gem)

    elif geom_type == "vines":
        # Vine curves
        for i in range(4):
            curve = bpy.data.curves.new(name=f"vine_{i}", type='CURVE')
            curve.dimensions = '3D'
            spline = curve.splines.new('BEZIER')
            spline.bezier_points.add(5)
            for j, pt in enumerate(spline.bezier_points):
                pt.co = (0, 0, j * 0.15 * scale)
                pt.handle_left_type = 'AUTO'
                pt.handle_right_type = 'AUTO'
            curve.bevel_depth = 0.015 * scale
            curve.bevel_resolution = 4
            obj = bpy.data.objects.new(f"{parent.name}_vine_{i}", curve)
            obj.location = (random.uniform(-0.3, 0.3)*scale, random.uniform(-0.3, 0.3)*scale, 0)
            obj.parent = parent
            bpy.context.scene.collection.objects.link(obj)
            objects.append(obj)

    elif geom_type == "diamond":
        # Full diamond geometry
        bpy.ops.mesh.primitive_ico_sphere_add(radius=0.5*scale, subdivisions=3)
        diamond = bpy.context.active_object
        diamond.name = f"{parent.name}_diamond_body"
        diamond.parent = parent
        objects.append(diamond)

    elif geom_type == "obsidian":
        # Obsidian with lava veins
        bpy.ops.mesh.primitive_cube_add(size=1.0*scale)
        obsidian = bpy.context.active_object
        obsidian.name = f"{parent.name}_obsidian_body"
        # Add displacement for lava veins
        mod = obsidian.modifiers.new(name="Displace", type='DISPLACE')
        tex = bpy.data.textures.new(name="LavaVeins", type='VORONOI')
        mod.texture = tex
        mod.strength = 0.05 * scale
        obsidian.parent = parent
        objects.append(obsidian)

    elif geom_type == "celestial":
        # Star field body
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5*scale, segments=32, ring_count=16)
        celestial = bpy.context.active_object
        celestial.name = f"{parent.name}_celestial_body"
        celestial.parent = parent
        objects.append(celestial)

    return objects

def create_particle_system(obj: bpy.types.Object, ptype: str):
    """Add particle system for mutation VFX"""
    ps = obj.modifiers.new(name=f"Particles_{ptype}", type='PARTICLE_SYSTEM')
    psys = ps.particle_system
    settings = psys.settings
    settings.count = 100
    settings.frame_start = 1
    settings.frame_end = 250
    settings.lifetime = 50
    settings.emit_from = 'VOLUME'
    settings.distribution = 'RAND'
    settings.particle_size = 0.02

    if ptype == "frost":
        settings.render_type = 'HALO'
        # Frost particles - would need material
    elif ptype == "sparkle":
        settings.render_type = 'HALO'
    elif ptype == "pollen":
        settings.render_type = 'OBJECT'
    elif ptype == "rad":
        settings.render_type = 'HALO'
    elif ptype == "shadow":
        settings.render_type = 'HALO'
    elif ptype == "spark":
        settings.render_type = 'HALO'

    return ps

def apply_material_swap(base_obj: bpy.types.Object, mutation_name: str, params: Dict):
    """Apply material-only mutation"""
    mat = create_material(f"mat_{base_obj.name}_{mutation_name}", **params)
    if base_obj.data.materials:
        base_obj.data.materials[0] = mat
    else:
        base_obj.data.materials.append(mat)
    return base_obj

def apply_geometry_delta(base_obj: bpy.types.Object, mutation_name: str, params: Dict):
    """Apply geometry + material mutation"""
    geom_type = params.get('geometry', 'crystals')
    mat_type = params.get('material', 'ice')
    particle_type = params.get('particles', None)

    # Create mutation geometry
    geo_objects = create_geometry(geom_type, base_obj)

    # Apply mutation material to new geometry
    if mat_type == "ice":
        mut_mat = create_material(f"mat_{base_obj.name}_{mutation_name}_ice",
            color=(0.6, 0.8, 1.0), transmission=0.8, roughness=0.1, ior=1.31,
            emission=(0.6, 0.8, 1.0, 0.3))
    elif mat_type == "gem":
        mut_mat = create_material(f"mat_{base_obj.name}_{mutation_name}_gem",
            color=(0.8, 0.4, 1.0), metallic=0.5, roughness=0.05, ior=1.8)
    elif mat_type == "organic":
        mut_mat = create_material(f"mat_{base_obj.name}_{mutation_name}_organic",
            color=(0.2, 0.6, 0.2), roughness=0.8)
    else:
        mut_mat = create_material(f"mat_{base_obj.name}_{mutation_name}", color=(1,1,1))

    for geo in geo_objects:
        if geo.data.materials:
            geo.data.materials[0] = mut_mat
        else:
            geo.data.materials.append(mut_mat)

    # Add particles
    if particle_type:
        create_particle_system(base_obj, particle_type)

    return base_obj

def apply_vfx_material(base_obj: bpy.types.Object, mutation_name: str, params: Dict):
    """Apply VFX + material mutation"""
    # Material with emission
    em = params.get('emission', (1,1,1,1))
    mat = create_material(f"mat_{base_obj.name}_{mutation_name}",
        color=(0.1, 0.1, 0.1), emission=em, metallic=0.2, roughness=0.5)

    if base_obj.data.materials:
        base_obj.data.materials[0] = mat
    else:
        base_obj.data.materials.append(mat)

    # Particles
    particle_type = params.get('particles', 'spark')
    create_particle_system(base_obj, particle_type)

    # Animated emission driver (pulse)
    if params.get('pulse'):
        driver = mat.node_tree.animation_data_create().drivers.new('nodes["Principled BSDF"].inputs[20].default_value')
        driver.driver.expression = "0.5 + 0.5*sin(frame/10)"

    # Arc effect for electric
    if params.get('arc'):
        # Create arc geometry
        create_geometry("arc", base_obj)

    return base_obj

def apply_full_replacement(base_obj: bpy.types.Object, mutation_name: str, params: Dict):
    """Replace entire geometry with mutation form"""
    geom_type = params.get('geometry', 'diamond')

    # Hide original
    base_obj.hide_viewport = True
    base_obj.hide_render = True

    # Create new geometry
    geo_objects = create_geometry(geom_type, base_obj, scale=1.0)

    # Apply mutation material
    if mutation_name == "diamond":
        mut_mat = create_material(f"mat_{base_obj.name}_diamond",
            color=(0.9, 0.95, 1.0), transmission=1.0, roughness=0.0, ior=2.42,
            emission=(0.8, 0.9, 1.0, 0.2))
    elif mutation_name == "obsidian":
        mut_mat = create_material(f"mat_{base_obj.name}_obsidian",
            color=(0.05, 0.05, 0.05), roughness=0.3,
            emission=(1.0, 0.3, 0.0, 1.0))
        # Add lava vein material as second slot
        lava_mat = create_material(f"mat_{base_obj.name}_lava",
            color=(1.0, 0.3, 0.0), emission=(1.0, 0.3, 0.0, 5.0))
        for geo in geo_objects:
            geo.data.materials.append(lava_mat)
    elif mutation_name == "celestial":
        mut_mat = create_material(f"mat_{base_obj.name}_celestial",
            color=(0.1, 0.05, 0.3), emission=(0.8, 0.8, 1.0, 0.5),
            metallic=0.1, roughness=0.2)
    else:
        mut_mat = create_material(f"mat_{base_obj.name}_{mutation_name}")

    for geo in geo_objects:
        if geo.data.materials:
            geo.data.materials[0] = mut_mat
        else:
            geo.data.materials.append(mut_mat)

    # Add animated emission for celestial
    if params.get('emission_animated'):
        driver = mut_mat.node_tree.animation_data_create().drivers.new('nodes["Principled BSDF"].inputs[20].default_value')
        driver.driver.expression = "0.3 + 0.2*sin(frame/5)"

    if params.get('stars'):
        # Add star particles
        create_particle_system(base_obj, "stars")

    return base_obj

def apply_reality_warp(base_obj: bpy.types.Object, mutation_name: str, params: Dict):
    """Apply shader-based reality distortion"""
    # This would use custom shaders in production
    # For now, create visual approximation

    if mutation_name == "rainbow":
        # Anisotropic rainbow material
        mat = create_material(f"mat_{base_obj.name}_rainbow",
            color=(1.0, 1.0, 1.0), anisotropy=0.8, anisotropy_rotation=0.5,
            metallic=0.3, roughness=0.2)
        # Animate anisotropy rotation
        driver = mat.node_tree.animation_data_create().drivers.new('nodes["Principled BSDF"].inputs[17].default_value')
        driver.driver.expression = "frame/100"

    elif mutation_name == "void":
        # Dissolve shader effect
        mat = create_material(f"mat_{base_obj.name}_void",
            color=(0.0, 0.0, 0.0), transmission=0.5, roughness=0.1,
            emission=(0.2, 0.0, 0.4, 0.8))
        # Animated dissolve
        driver = mat.node_tree.animation_data_create().drivers.new('nodes["Principled BSDF"].inputs[20].default_value')
        driver.driver.expression = "0.8 + 0.2*sin(frame/20)"

    elif mutation_name == "phoenix":
        # Fire material
        mat = create_material(f"mat_{base_obj.name}_phoenix",
            color=(1.0, 0.4, 0.0), emission=(1.0, 0.4, 0.0, 2.0),
            metallic=0.0, roughness=0.9)
        # Animated fire
        driver = mat.node_tree.animation_data_create().drivers.new('nodes["Principled BSDF"].inputs[20].default_value')
        driver.driver.expression = "2.0 + sin(frame/3)*0.5"
        create_particle_system(base_obj, "fire")

    if base_obj.data.materials:
        base_obj.data.materials[0] = mat
    else:
        base_obj.data.materials.append(mat)

    return base_obj

MUTATION_APPLIERS = {
    "material_swap": apply_material_swap,
    "geometry_delta": apply_geometry_delta,
    "vfx_material": apply_vfx_material,
    "full_replacement": apply_full_replacement,
    "reality_warp": apply_reality_warp,
}

# =============================================================================
# MAIN PRODUCTION
# =============================================================================

def produce_mutation_tier(tier: str):
    """Produce all mutations for a tier"""
    config = MUTATION_DEFINITIONS[tier]
    mtype = config["type"]
    applier = MUTATION_APPLIERS[mtype]

    print(f"\n{'='*60}")
    print(f"PRODUCING MUTATION TIER: {tier.upper()} ({config['count']} mutations)")
    print(f"Type: {mtype}")
    print(f"{'='*60}")

    for i, (mut_name, mut_desc, mut_params) in enumerate(config["mutations"]):
        print(f"\n[{i+1}/{config['count']}] Generating {mut_name}: {mut_desc}")

        # Apply to each base food for testing
        for base_food in BASE_FOODS:
            # Clear scene
            bpy.ops.object.select_all(action='SELECT')
            bpy.ops.object.delete()
            for coll in bpy.data.collections:
                if coll.users == 0:
                    bpy.data.collections.remove(coll)

            create_collection("Geometry")
            create_collection("Rig")
            create_collection("Particles")

            # Create base food (simplified sphere for testing)
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, segments=32, ring_count=16)
            base_obj = bpy.context.active_object
            base_obj.name = f"{base_food}_base"

            # Apply mutation
            applier(base_obj, mut_name, mut_params)

            # Save
            output_path = OUTPUT_DIR / tier / f"{mut_name}_{base_food}.blend"
            output_path.parent.mkdir(parents=True, exist_ok=True)
            bpy.ops.wm.save_as_mainfile(filepath=str(output_path))
            print(f"  Saved: {output_path}")

# =============================================================================
# MAIN
# =============================================================================

def main():
    parser = argparse.ArgumentParser(description="Phase 1 Mutation Factory Batch Production")
    parser.add_argument("--tier", choices=list(MUTATION_DEFINITIONS.keys()), help="Mutation tier")
    parser.add_argument("--all", action="store_true", help="Produce all tiers")

    # Handle Blender's -- argument separator
    import sys
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = argv[1:]

    args = parser.parse_args(argv)

    if args.all:
        for tier in ["common", "uncommon", "rare", "epic", "legendary"]:
            produce_mutation_tier(tier)
    elif args.tier:
        produce_mutation_tier(args.tier)
    else:
        print("Specify --tier or --all")

    print("\n✅ Mutation batch production complete!")

if __name__ == "__main__":
    main()