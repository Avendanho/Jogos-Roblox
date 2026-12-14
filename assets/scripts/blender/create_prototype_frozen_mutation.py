#!/usr/bin/env python3
"""
create_prototype_frozen_mutation.py — Build Frozen Mutation variant (geometry delta)

Usage:
    blender --background --python create_prototype_frozen_mutation.py -- --output assets/blender/foods/mutations/frozen/strawberry_frozen.blend

Features:
    - Based on strawberry prototype
    - Geometry deltas: ice crystals, frost coating, crystalline structure
    - Frozen material (subsurface scattering, transmission)
    - Ice particle system (exported as mesh for Roblox)
    - Same rig/animations as base (driven by material/VFX in Roblox)
    - StackPoints preserved
"""

import argparse
import sys
import os

def create_frozen_mutation_in_blender(output_path: str):
    import bpy
    import bmesh
    from mathutils import Vector, Euler, Matrix
    from math import radians, sin, cos, pi
    import random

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
        "VFX_Mesh": bpy.data.collections.new("VFX_Mesh"),  # Ice particles as mesh
        "Cameras": bpy.data.collections.new("Cameras"),
    }
    for col in collections.values():
        bpy.context.scene.collection.children.link(col)

    # ─── MATERIALS ───
    def create_ice_mat():
        mat = bpy.data.materials.new(name="mat_frozen_ice_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (500, 0)

        # Mix shader: glass + subsurface
        mix = nodes.new('ShaderNodeMixShader')
        mix.location = (200, 0)

        # Glass component
        glass = nodes.new('ShaderNodeBsdfPrincipled')
        glass.location = (0, 100)
        glass.inputs['Base Color'].default_value = (0.7, 0.9, 1.0, 1.0)
        glass.inputs['Metallic'].default_value = 0.0
        glass.inputs['Roughness'].default_value = 0.05
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in glass.inputs:
            glass.inputs['IOR'].default_value = 1.31
        glass.inputs['Transmission Weight'].default_value = 0.85
        glass.inputs['IOR'].default_value = 1.31
        glass.inputs['Emission Strength'].default_value = 0.1
        glass.inputs['Emission Color'].default_value = (0.7, 0.9, 1.0, 1.0)

        # Subsurface component (frost)
        frost = nodes.new('ShaderNodeBsdfPrincipled')
        frost.location = (0, -100)
        frost.inputs['Base Color'].default_value = (0.85, 0.95, 1.0, 1.0)
        frost.inputs['Metallic'].default_value = 0.0
        frost.inputs['Roughness'].default_value = 0.4
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in frost.inputs:
            frost.inputs['IOR'].default_value = 1.31
        frost.inputs['Subsurface Weight'].default_value = 0.6
        if 'Subsurface Radius' in frost.inputs:
            frost.inputs['Subsurface Radius'].default_value = (0.5, 0.8, 1.2)
        if 'Subsurface Color' in frost.inputs:
            frost.inputs['Subsurface Color'].default_value = (0.6, 0.8, 1.0, 1.0)

        # Fresnel factor for mix
        fresnel = nodes.new('ShaderNodeFresnel')
        fresnel.location = (-200, 0)
        fresnel.inputs['IOR'].default_value = 1.31

        links.new(fresnel.outputs['Fac'], mix.inputs['Fac'])
        links.new(glass.outputs['BSDF'], mix.inputs[1])
        links.new(frost.outputs['BSDF'], mix.inputs[2])
        links.new(mix.outputs['Shader'], output.inputs['Surface'])
        return mat

    def create_frost_coating_mat():
        mat = bpy.data.materials.new(name="mat_frozen_frost_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.9, 0.98, 1.0, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.6
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45
        principled.inputs['Subsurface Weight'].default_value = 0.3
        if 'Subsurface Color' in principled.inputs:
            principled.inputs['Subsurface Color'].default_value = (0.7, 0.9, 1.0, 1.0)
        principled.inputs['Emission Strength'].default_value = 0.05
        principled.inputs['Emission Color'].default_value = (0.8, 0.95, 1.0, 1.0)

        # Normal map for frost crystals
        tex_coord = nodes.new('ShaderNodeTexCoord')
        tex_coord.location = (-600, 0)
        mapping = nodes.new('ShaderNodeMapping')
        mapping.location = (-400, 0)
        mapping.inputs['Scale'].default_value = (8.0, 8.0, 8.0)

        normal_tex = nodes.new('ShaderNodeTexImage')
        normal_tex.location = (-200, -100)
        normal_tex.label = "Normal"
        normal_tex.image = bpy.data.images.new("tex_frozen_frost_normal_v1", 1024, 1024)
        normal_tex.image.colorspace_settings.name = 'Non-Color'

        normal_map = nodes.new('ShaderNodeNormalMap')
        normal_map.location = (0, -200)

        links.new(tex_coord.outputs['UV'], mapping.inputs['Vector'])
        links.new(mapping.outputs['Vector'], normal_tex.inputs['Vector'])
        links.new(normal_tex.outputs['Color'], normal_map.inputs['Color'])
        links.new(normal_map.outputs['Normal'], principled.inputs['Normal'])
        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_icicle_mat():
        mat = bpy.data.materials.new(name="mat_frozen_icicle_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.6, 0.85, 1.0, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.02
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.31
        principled.inputs['Transmission Weight'].default_value = 0.9
        principled.inputs['IOR'].default_value = 1.31

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    mats = {
        "ice": create_ice_mat(),
        "frost": create_frost_coating_mat(),
        "icicle": create_icicle_mat(),
    }

    # ─── BASE STRAWBERRY GEOMETRY (frozen version) ───
    # Body - more angular, crystalline
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.45, segments=24, ring_count=18)
    body = bpy.context.active_object
    body.name = "strawberry_frozen_body"
    body.data.name = "strawberry_frozen_body"

    # Crystalline deformation
    bpy.ops.object.mode_set(mode='EDIT')
    bm = bmesh.from_edit_mesh(body.data)
    bm.verts.ensure_lookup_table()

    random.seed(42)
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        if z > -0.2:  # Top portion
            # Add crystalline facets
            xy_vec = Vector((x, y))
            if xy_vec.length > 1e-6:
                angle = xy_vec.angle_signed(Vector((1, 0)))
            else:
                angle = 0.0
            # 6-fold symmetry for ice crystals
            crystal_factor = 1.0 + 0.08 * sin(6 * angle + random.uniform(-0.2, 0.2))
            # Vertical facets
            vertical_factor = 1.0 + 0.04 * sin(8 * z * pi / 0.9)
            v.co.x *= crystal_factor * vertical_factor
            v.co.y *= crystal_factor * vertical_factor

    bmesh.update_edit_mesh(body.data)
    bpy.ops.object.mode_set(mode='OBJECT')

    body.data.materials.append(mats["ice"])

    # Frost coating (thin shell)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.465, segments=24, ring_count=18)
    frost = bpy.context.active_object
    frost.name = "strawberry_frozen_frost"
    frost.data.name = "strawberry_frozen_frost"
    frost.data.materials.append(mats["frost"])

    # Calyx (frozen leaves)
    calyx_parts = []
    for i in range(5):
        angle = i * 2 * pi / 5
        bpy.ops.mesh.primitive_cone_add(radius1=0.06, depth=0.15, location=(
            0.18 * cos(angle), 0.18 * sin(angle), 0.6
        ))
        leaf = bpy.context.active_object
        leaf.name = f"strawberry_frozen_calyx_{i}"
        leaf.rotation_euler = (radians(-30), 0, angle + radians(90))
        # Make leaves more rigid/crystalline
        bpy.ops.object.mode_set(mode='EDIT')
        bm = bmesh.from_edit_mesh(leaf.data)
        for v in bm.verts:
            v.co.z *= 0.7  # Flatten
        bmesh.update_edit_mesh(leaf.data)
        bpy.ops.object.mode_set(mode='OBJECT')
        leaf.data.materials.append(mats["ice"])
        calyx_parts.append(leaf)

    # Icicles (hanging from bottom and calyx)
    icicles = []
    # Bottom icicle
    bpy.ops.mesh.primitive_cone_add(radius1=0.04, depth=0.2, location=(0, 0, -0.5))
    icicle = bpy.context.active_object
    icicle.name = "strawberry_frozen_icicle_bottom"
    icicle.rotation_euler = (radians(180), 0, 0)
    icicle.data.materials.append(mats["icicle"])
    icicles.append(icicle)

    # Calyx icicles
    for i in range(5):
        angle = i * 2 * pi / 5
        bpy.ops.mesh.primitive_cone_add(radius1=0.02, depth=0.12, location=(
            0.22 * cos(angle), 0.22 * sin(angle), 0.65
        ))
        ic = bpy.context.active_object
        ic.name = f"strawberry_frozen_icicle_calyx_{i}"
        ic.rotation_euler = (radians(-60), 0, angle + radians(90))
        ic.data.materials.append(mats["icicle"])
        icicles.append(ic)

    # Ice crystals on surface (small protrusions)
    crystals = []
    random.seed(123)
    for _ in range(80):
        theta = random.uniform(0, 2 * pi)
        phi = random.uniform(0, pi * 0.8)
        r = 0.47 + random.uniform(0, 0.02)
        x = r * sin(phi) * cos(theta)
        y = r * sin(phi) * sin(theta)
        z = r * cos(phi)

        bpy.ops.mesh.primitive_cone_add(radius1=0.008, depth=0.03, location=(x, y, z))
        cry = bpy.context.active_object
        cry.name = f"strawberry_frozen_crystal_{_}"
        # Orient outward
        dir_vec = Vector((x, y, z)).normalized()
        cry.rotation_euler = dir_vec.to_track_quat('Z', 'Y').to_euler()
        cry.data.materials.append(mats["icicle"])
        crystals.append(cry)

    # Ice particle mesh (for VFX - exported as static mesh, animated in Roblox)
    particles = []
    random.seed(456)
    for _ in range(30):
        # Random position around strawberry
        theta = random.uniform(0, 2 * pi)
        phi = random.uniform(0, pi)
        r = 0.6 + random.uniform(0, 0.3)
        x = r * sin(phi) * cos(theta)
        y = r * sin(phi) * sin(theta)
        z = r * cos(phi)

        bpy.ops.mesh.primitive_uv_sphere_add(radius=random.uniform(0.01, 0.025), segments=6, ring_count=4, location=(x, y, z))
        part = bpy.context.active_object
        part.name = f"strawberry_frozen_particle_{_}"
        part.data.materials.append(mats["icicle"])
        particles.append(part)

    # ─── JOIN MAIN GEOMETRY ───
    main_geo = [body, frost] + calyx_parts + icicles + crystals
    bpy.context.view_layer.objects.active = body
    for obj in main_geo:
        obj.select_set(True)
    bpy.ops.object.join()
    frozen = bpy.context.active_object
    frozen.name = "strawberry_frozen_v1"
    frozen.data.name = "strawberry_frozen_v1"
    collections["Geometry"].objects.link(frozen)
    if frozen.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(frozen)
    print(f"After main join: frozen = {frozen.name}")

    # DESELECT ALL before particle join
    bpy.ops.object.select_all(action='DESELECT')

    # Join particles separately (VFX mesh) - find by name pattern
    particle_objs = [obj for obj in bpy.data.objects if obj.name.startswith("strawberry_frozen_particle_")]
    print(f"Found {len(particle_objs)} particles")
    if particle_objs:
        bpy.context.view_layer.objects.active = particle_objs[0]
        for p in particle_objs:
            p.select_set(True)
        bpy.ops.object.join()
        particle_mesh = bpy.context.active_object
        particle_mesh.name = "strawberry_frozen_particles_v1"
        particle_mesh.data.name = "strawberry_frozen_particles_v1"
        collections["VFX_Mesh"].objects.link(particle_mesh)
        if particle_mesh.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(particle_mesh)
    print(f"After particle join: objects = {[o.name for o in bpy.data.objects if 'frozen' in o.name.lower()]}")

    # Re-find frozen object
    frozen = bpy.data.objects.get("strawberry_frozen_v1")
    if not frozen:
        raise RuntimeError("Failed to find frozen object after joins")

    # ─── UV UNWRAP ───
    bpy.context.view_layer.objects.active = frozen
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(66), island_margin=0.015)
    bpy.ops.object.mode_set(mode='OBJECT')

    # ─── LOD1 ───
    bpy.context.view_layer.objects.active = frozen
    frozen.select_set(True)
    bpy.ops.object.duplicate(linked=False)
    lod1 = bpy.context.active_object
    lod1.name = "strawberry_frozen_LOD1_v1"
    lod1.data.name = "strawberry_frozen_LOD1_v1"
    collections["Geometry_LOD1"].objects.link(lod1)
    if lod1.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(lod1)
    frozen.select_set(False)

    dec = lod1.modifiers.new(name="Decimate_LOD1", type='DECIMATE')
    dec.ratio = 0.5
    dec.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = lod1
    bpy.ops.object.modifier_apply(modifier="Decimate_LOD1")

    # ─── FACIAL RIG (same as base strawberry) ───
    bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
    armature = bpy.context.active_object
    armature.name = "arm_strawberry_frozen_face_v1"
    armature.data.name = "arm_strawberry_frozen_face_v1"
    collections["Rig"].objects.link(armature)
    if armature.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(armature)
    armature["rig_type"] = "food_face_v1"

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
    frozen.select_set(True)
    armature.select_set(True)
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')

    # Vertex groups
    for bname, _, _, _ in bones_data:
        if bname not in [vg.name for vg in frozen.vertex_groups]:
            frozen.vertex_groups.new(name=bname)

    # ─── STACKPOINTS (same as base) ───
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

    # ─── ANIMATIONS (same as base, but with frozen-specific variations) ───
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
            # Subtle crystalline vibration
            for bname in ["face", "mouth", "brow"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("location", frame=fstart)
                    bone.location.z += 0.002
                    bone.keyframe_insert("location", frame=fstart + frames // 2)
                    bone.location.z -= 0.004
                    bone.keyframe_insert("location", frame=fend)

        elif aname == "wobble":
            # Rigid wobble (less deformation)
            for bname in ["root", "face"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.z = radians(3)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 7)
                    bone.rotation_euler.z = radians(-3)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 15)
                    bone.rotation_euler.z = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "celebrate":
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=fstart)
                root.location.z = 0.12
                root.keyframe_insert("location", frame=fstart + 15)
                root.location.z = 0
                root.keyframe_insert("location", frame=fstart + 30)
                root.keyframe_insert("rotation_euler", frame=fstart)
                root.rotation_euler.z = radians(360)
                root.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "react_drop":
            # Brittle crack (scale down slightly)
            face = armature.pose.bones.get("face")
            if face:
                face.keyframe_insert("scale", frame=fstart)
                face.scale = (1.1, 1.1, 0.7)
                face.keyframe_insert("scale", frame=fstart + 5)
                face.scale = (1.0, 1.0, 1.0)
                face.keyframe_insert("scale", frame=fend)

        elif aname == "react_mutation":
            # Intense cold pulse
            for bname in ["root", "face", "eye_L", "eye_R"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("scale", frame=fstart)
                    bone.scale = (1.08, 1.08, 1.08)
                    bone.keyframe_insert("scale", frame=fstart + 10)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=fend)

        # Set interpolation (safe for Blender 5.x)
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
    frozen["asset_category"] = "foods"
    frozen["asset_subcategory"] = "fruit"
    frozen["asset_rarity"] = "common"
    frozen["asset_name"] = "Frozen Strawberry"
    frozen["template_version"] = 1
    frozen["stack_point_count"] = 6
    frozen["mutation"] = "frozen"
    frozen["base_asset_id"] = "foods_fruit_common_strawberry"
    frozen["geometry_delta"] = True
    frozen["has_vfx_mesh"] = True

    armature["asset_category"] = "foods"
    armature["rig_type"] = "food_face_v1"
    armature["bone_count"] = 6

    # ─── SAVE ───
    output_path = os.path.abspath(output_path)
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=output_path)
    print(f"Saved frozen mutation prototype: {output_path}")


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

    create_frozen_mutation_in_blender(parsed.output)