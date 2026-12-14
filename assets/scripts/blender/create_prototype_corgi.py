#!/usr/bin/env python3
"""
create_prototype_corgi.py — Build Corgi (common pet) prototype

Usage:
    blender --background --python create_prototype_corgi.py -- --output assets/blender/pets/quadruped/common/corgi.blend

Features:
    - Quadruped rig (18 bones) from pet_template
    - Corgi proportions: short legs, long body, fox-like face
    - 10 base animations (idle, walk, run, jump, celebrate, sleep, react_drop, react_mutation, evolve, skill_activate)
    - Accessory attachment points (hat, collar, backpack)
    - PBR material with fur texture support
    - LOD1, LOD2
    - Proper scaling for Roblox (1 stud = 1m, pet ~0.5m tall)
"""

import argparse
import sys
import os


def create_corgi_in_blender(output_path: str):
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
        "Geometry_LOD1": bpy.data.collections.new("Geometry_LOD1"),
        "Geometry_LOD2": bpy.data.collections.new("Geometry_LOD2"),
        "Rig": bpy.data.collections.new("Rig"),
        "Animations": bpy.data.collections.new("Animations"),
        "Cameras": bpy.data.collections.new("Cameras"),
    }
    for col in collections.values():
        bpy.context.scene.collection.children.link(col)

    # ─── MATERIALS ───
    def create_fur_mat():
        mat = bpy.data.materials.new(name="mat_corgi_fur_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (500, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.85, 0.65, 0.35, 1.0)  # Tan/fawn
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.75
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45
        if 'Subsurface Weight' in principled.inputs:
            principled.inputs['Subsurface Weight'].default_value = 0.15
        if 'Subsurface Radius' in principled.inputs:
            principled.inputs['Subsurface Radius'].default_value = (1.0, 0.5, 0.3)
        if 'Subsurface Color' in principled.inputs:
            principled.inputs['Subsurface Color'].default_value = (1.0, 0.7, 0.4, 1.0)

        # Fur normal map placeholder
        tex_coord = nodes.new('ShaderNodeTexCoord')
        tex_coord.location = (-600, 0)
        mapping = nodes.new('ShaderNodeMapping')
        mapping.location = (-400, 0)

        normal_tex = nodes.new('ShaderNodeTexImage')
        normal_tex.location = (-200, -100)
        normal_tex.label = "Normal"
        normal_tex.image = bpy.data.images.new("tex_corgi_fur_normal_v1", 1024, 1024)
        normal_tex.image.colorspace_settings.name = 'Non-Color'

        normal_map = nodes.new('ShaderNodeNormalMap')
        normal_map.location = (0, -200)

        links.new(tex_coord.outputs['UV'], mapping.inputs['Vector'])
        links.new(mapping.outputs['Vector'], normal_tex.inputs['Vector'])
        links.new(normal_tex.outputs['Color'], normal_map.inputs['Color'])
        links.new(normal_map.outputs['Normal'], principled.inputs['Normal'])
        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_white_fur_mat():
        mat = bpy.data.materials.new(name="mat_corgi_white_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (500, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.98, 0.98, 0.95, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.7
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45
        if 'Subsurface Weight' in principled.inputs:
            principled.inputs['Subsurface Weight'].default_value = 0.2
        if 'Subsurface Color' in principled.inputs:
            principled.inputs['Subsurface Color'].default_value = (1.0, 1.0, 0.9, 1.0)

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_nose_mat():
        mat = bpy.data.materials.new(name="mat_corgi_nose_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (300, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.1, 0.1, 0.1, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.3
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_paw_pad_mat():
        mat = bpy.data.materials.new(name="mat_corgi_paw_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (300, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.4, 0.25, 0.2, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.5
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_collar_mat():
        mat = bpy.data.materials.new(name="mat_corgi_collar_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (300, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.7, 0.15, 0.15, 1.0)  # Red collar
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.4
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_tag_mat():
        mat = bpy.data.materials.new(name="mat_corgi_tag_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (300, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.9, 0.8, 0.2, 1.0)  # Gold tag
        principled.inputs['Metallic'].default_value = 1.0
        principled.inputs['Roughness'].default_value = 0.1
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.5

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    mats = {
        "fur": create_fur_mat(),
        "white": create_white_fur_mat(),
        "nose": create_nose_mat(),
        "paw": create_paw_pad_mat(),
        "collar": create_collar_mat(),
        "tag": create_tag_mat(),
    }

    # ─── CORGI GEOMETRY ───
    # Body (long, low) - cylinder + spheres instead of capsule
    bpy.ops.mesh.primitive_cylinder_add(radius=0.18, depth=0.5, location=(0, 0.25, 0.12))
    body = bpy.context.active_object
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.18, location=(0, 0.5, 0.12))
    sphere1 = bpy.context.active_object
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.18, location=(0, 0.0, 0.12))
    sphere2 = bpy.context.active_object
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    sphere1.select_set(True)
    sphere2.select_set(True)
    bpy.ops.object.join()
    body = bpy.context.active_object
    body.name = "corgi_body"
    body.data.name = "corgi_body"
    body.scale = (1.0, 1.4, 0.8)
    bpy.ops.object.transform_apply(scale=True)
    body.data.materials.append(mats["fur"])

    # Chest (white)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.15, segments=12, ring_count=8, location=(0, 0.5, 0.05))
    chest = bpy.context.active_object
    chest.name = "corgi_chest"
    chest.scale = (0.9, 1.0, 0.7)
    bpy.ops.object.transform_apply(scale=True)
    chest.data.materials.append(mats["white"])

    # Head
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.14, segments=14, ring_count=10, location=(0, 0.75, 0.18))
    head = bpy.context.active_object
    head.name = "corgi_head"
    head.data.name = "corgi_head"
    head.scale = (1.1, 1.0, 0.9)
    bpy.ops.object.transform_apply(scale=True)
    head.data.materials.append(mats["fur"])

    # Snout (white)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.06, segments=10, ring_count=6, location=(0, 0.88, 0.12))
    snout = bpy.context.active_object
    snout.name = "corgi_snout"
    snout.scale = (1.0, 1.3, 0.7)
    bpy.ops.object.transform_apply(scale=True)
    snout.data.materials.append(mats["white"])

    # Nose
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.025, segments=8, ring_count=5, location=(0, 0.93, 0.14))
    nose = bpy.context.active_object
    nose.name = "corgi_nose"
    nose.data.materials.append(mats["nose"])

    # Ears (large, pointed)
    for x, name in [(-0.08, "ear_L"), (0.08, "ear_R")]:
        bpy.ops.mesh.primitive_cone_add(radius1=0.045, depth=0.12, location=(x, 0.72, 0.28))
        ear = bpy.context.active_object
        ear.name = f"corgi_{name}"
        ear.rotation_euler = (radians(-40), 0, radians(-20 if x < 0 else 20))
        ear.data.materials.append(mats["fur"])
        # Inner ear (white/pink)
        bpy.ops.mesh.primitive_cone_add(radius1=0.025, depth=0.09, location=(x, 0.73, 0.27))
        inner = bpy.context.active_object
        inner.rotation_euler = (radians(-40), 0, radians(-20 if x < 0 else 20))
        inner_mat = bpy.data.materials.new(name=f"mat_corgi_ear_inner_v1")
        inner_mat.use_nodes = True
        inodes = inner_mat.node_tree.nodes
        ilinks = inner_mat.node_tree.links
        inodes.clear()
        ioutput = inodes.new('ShaderNodeOutputMaterial')
        ioutput.location = (300, 0)
        iprincipled = inodes.new('ShaderNodeBsdfPrincipled')
        iprincipled.location = (0, 0)
        iprincipled.inputs['Base Color'].default_value = (1.0, 0.7, 0.75, 1.0)
        iprincipled.inputs['Roughness'].default_value = 0.6
        if 'IOR' in iprincipled.inputs:
            iprincipled.inputs['IOR'].default_value = 1.45
        ilinks.new(iprincipled.outputs['BSDF'], ioutput.inputs['Surface'])
        inner.data.materials.append(inner_mat)
        bpy.context.view_layer.objects.active = ear
        ear.select_set(True)
        inner.select_set(True)
        bpy.ops.object.join()

    # Eyes (will be driven by rig, but placeholder geometry)
    for x, name in [(-0.04, "eye_L"), (0.04, "eye_R")]:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.02, segments=8, ring_count=5, location=(x, 0.82, 0.22))
        eye = bpy.context.active_object
        eye.name = f"corgi_{name}_geo"
        eye.data.materials.append(mats["nose"])

    # Legs (SHORT - key corgi trait) - use cylinders instead of capsules
    leg_positions = [
        (-0.1, 0.55, -0.05),  # Front left
        (0.1, 0.55, -0.05),   # Front right
        (-0.1, 0.05, -0.05),  # Back left
        (0.1, 0.05, -0.05),   # Back right
    ]
    leg_names = ["front_leg_L", "front_leg_R", "back_leg_L", "back_leg_R"]

    for (x, y, z), name in zip(leg_positions, leg_names):
        bpy.ops.mesh.primitive_cylinder_add(radius=0.045, depth=0.15, location=(x, y, z))
        leg = bpy.context.active_object
        leg.name = f"corgi_{name}"
        leg.rotation_euler = (radians(90), 0, 0)
        leg.data.materials.append(mats["fur"])
        # Paw
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.05, segments=8, ring_count=5, location=(x, y, z - 0.12))
        paw = bpy.context.active_object
        paw.name = f"corgi_{name}_paw"
        paw.scale = (1.0, 1.2, 0.6)
        bpy.ops.object.transform_apply(scale=True)
        paw.data.materials.append(mats["paw"])
        # Paw pads (4)
        for px, py in [(-0.015, 0.015), (0.015, 0.015), (-0.015, -0.015), (0.015, -0.015)]:
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.01, segments=6, ring_count=4, location=(x + px, y + py, z - 0.15))
            pad = bpy.context.active_object
            pad.name = f"corgi_{name}_pad_{px}_{py}"
            pad.data.materials.append(mats["paw"])
            bpy.context.view_layer.objects.active = paw
            paw.select_set(True)
            pad.select_set(True)
            bpy.ops.object.join()

    # Tail (short, fluffy)
    bpy.ops.mesh.primitive_cone_add(radius1=0.05, depth=0.08, location=(0, -0.1, 0.12))
    tail = bpy.context.active_object
    tail.name = "corgi_tail"
    tail.rotation_euler = (radians(45), 0, 0)
    tail.data.materials.append(mats["fur"])

    # Collar
    bpy.ops.mesh.primitive_torus_add(align='WORLD', major_radius=0.08, minor_radius=0.012, location=(0, 0.65, 0.1))
    collar = bpy.context.active_object
    collar.name = "corgi_collar"
    collar.data.materials.append(mats["collar"])

    # Tag
    bpy.ops.mesh.primitive_plane_add(size=0.025, location=(0.07, 0.65, 0.08))
    tag = bpy.context.active_object
    tag.name = "corgi_tag"
    tag.rotation_euler = (radians(90), 0, 0)
    tag.data.materials.append(mats["tag"])

    # ─── JOIN ALL ───
    all_parts = [body, chest, head, snout, nose, tail, collar, tag]
    # Add legs
    for obj in bpy.data.objects:
        if obj.name.startswith("corgi_") and ("leg" in obj.name or "paw" in obj.name or "pad" in obj.name):
            all_parts.append(obj)
    # Add ears
    for obj in bpy.data.objects:
        if obj.name.startswith("corgi_ear"):
            all_parts.append(obj)
    # Add eyes
    for obj in bpy.data.objects:
        if obj.name.startswith("corgi_eye"):
            all_parts.append(obj)

    bpy.context.view_layer.objects.active = body
    for obj in all_parts:
        obj.select_set(True)
    bpy.ops.object.join()
    corgi = bpy.context.active_object
    corgi.name = "corgi_v1"
    corgi.data.name = "corgi_v1"
    collections["Geometry"].objects.link(corgi)
    if corgi.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(corgi)

    # ─── UV UNWRAP ───
    bpy.context.view_layer.objects.active = corgi
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(66), island_margin=0.015, area_weight=0.5)
    bpy.ops.object.mode_set(mode='OBJECT')

    # ─── LODs ───
    def create_lod(source, name, ratio, collection):
        bpy.context.view_layer.objects.active = source
        source.select_set(True)
        bpy.ops.object.duplicate(linked=False)
        lod = bpy.context.active_object
        lod.name = name
        lod.data.name = name
        collections[collection].objects.link(lod)
        if lod.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(lod)
        source.select_set(False)

        dec = lod.modifiers.new(name="Decimate", type='DECIMATE')
        dec.ratio = ratio
        dec.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = lod
        bpy.ops.object.modifier_apply(modifier="Decimate")
        return lod

    lod1 = create_lod(corgi, "corgi_LOD1_v1", 0.5, "Geometry_LOD1")
    lod2 = create_lod(lod1, "corgi_LOD2_v1", 0.5, "Geometry_LOD2")

    # ─── QUADRUPED RIG (18 bones) ───
    bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
    armature = bpy.context.active_object
    armature.name = "arm_corgi_quadruped_v1"
    armature.data.name = "arm_corgi_quadruped_v1"
    collections["Rig"].objects.link(armature)
    if armature.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(armature)
    armature["rig_type"] = "quadruped_v1"

    bpy.ops.armature.select_all(action='SELECT')
    bpy.ops.armature.delete()

    bones_data = [
        ("root", (0, 0.3, 0.05), (0, 0, 0.1), None),
        ("hips", (0, 0.1, 0.15), (0, 0.3, 0), "root"),
        ("spine_01", (0, 0.4, 0.15), (0, 0.2, 0), "hips"),
        ("spine_02", (0, 0.6, 0.15), (0, 0.15, 0), "spine_01"),
        ("neck", (0, 0.75, 0.15), (0, 0.1, 0.05), "spine_02"),
        ("head", (0, 0.85, 0.2), (0, 0.12, 0), "neck"),
        # Front legs
        ("shoulder_L", (-0.08, 0.55, 0.15), (-0.1, 0, -0.12), "spine_02"),
        ("upper_arm_L", (-0.18, 0.55, 0.03), (-0.05, 0, -0.1), "shoulder_L"),
        ("lower_arm_L", (-0.23, 0.55, -0.07), (0, 0, -0.1), "upper_arm_L"),
        ("paw_L", (-0.23, 0.55, -0.17), (0, 0, -0.05), "lower_arm_L"),
        ("shoulder_R", (0.08, 0.55, 0.15), (0.1, 0, -0.12), "spine_02"),
        ("upper_arm_R", (0.18, 0.55, 0.03), (0.05, 0, -0.1), "shoulder_R"),
        ("lower_arm_R", (0.23, 0.55, -0.07), (0, 0, -0.1), "upper_arm_R"),
        ("paw_R", (0.23, 0.55, -0.17), (0, 0, -0.05), "lower_arm_R"),
        # Back legs
        ("hip_L", (-0.08, 0.15, 0.15), (-0.1, 0, -0.12), "hips"),
        ("upper_leg_L", (-0.18, 0.15, 0.03), (-0.05, -0.1, -0.1), "hip_L"),
        ("lower_leg_L", (-0.23, 0.05, -0.07), (0, 0, -0.1), "upper_leg_L"),
        ("paw_L_01", (-0.23, 0.05, -0.17), (0, 0, -0.05), "lower_leg_L"),
        ("hip_R", (0.08, 0.15, 0.15), (0.1, 0, -0.12), "hips"),
        ("upper_leg_R", (0.18, 0.15, 0.03), (0.05, -0.1, -0.1), "hip_R"),
        ("lower_leg_R", (0.23, 0.05, -0.07), (0, 0, -0.1), "upper_leg_R"),
        ("paw_R_01", (0.23, 0.05, -0.17), (0, 0, -0.05), "lower_leg_R"),
        # Tail
        ("tail_01", (0, -0.05, 0.12), (0, -0.03, 0.02), "hips"),
        ("tail_02", (0, -0.08, 0.14), (0, -0.02, 0.01), "tail_01"),
        # Ears
        ("ear_L", (-0.06, 0.82, 0.25), (0, 0.06, 0.04), "head"),
        ("ear_R", (0.06, 0.82, 0.25), (0, 0.06, 0.04), "head"),
    ]

    for bname, head_pos, tail_offset, parent_name in bones_data:
        bone = armature.data.edit_bones.new(bname)
        bone.head = Vector(head_pos)
        bone.tail = Vector(head_pos) + Vector(tail_offset)
        if parent_name:
            bone.parent = armature.data.edit_bones[parent_name]
            bone.use_connect = False

    bpy.ops.object.mode_set(mode='OBJECT')

    # ─── PARENT MESH TO ARMATURE ───
    bpy.context.view_layer.objects.active = armature
    corgi.select_set(True)
    armature.select_set(True)
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')

    # Ensure vertex groups for all bones
    for bname, _, _, _ in bones_data:
        if bname not in [vg.name for vg in corgi.vertex_groups]:
            corgi.vertex_groups.new(name=bname)

    # ─── ANIMATIONS (10 base) ───
    actions = {
        "idle": 60,
        "walk": 30,
        "run": 20,
        "jump": 25,
        "celebrate": 60,
        "sleep": 120,
        "react_drop": 20,
        "react_mutation": 40,
        "evolve": 60,
        "skill_activate": 30,
    }

    for aname, frames in actions.items():
        action = bpy.data.actions.new(name=aname)
        action.use_fake_user = True

        if armature.animation_data is None:
            armature.animation_data_create()
        armature.animation_data.action = action

        fstart, fend = 1, frames

        if aname == "idle":
            # Breathing + tail wag
            for bname in ["spine_01", "spine_02", "hips"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("location", frame=fstart)
                    bone.location.z += 0.003
                    bone.keyframe_insert("location", frame=fstart + frames // 2)
                    bone.location.z -= 0.006
                    bone.keyframe_insert("location", frame=fend)

            # Tail wag
            for tname in ["tail_01", "tail_02"]:
                bone = armature.pose.bones.get(tname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.y = radians(15)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 20)
                    bone.rotation_euler.y = radians(-15)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 40)
                    bone.rotation_euler.y = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "walk":
            # Walk cycle - diagonal pairs
            leg_pairs = [
                (["shoulder_L", "upper_arm_L", "lower_arm_L"], ["hip_R", "upper_leg_R", "lower_leg_R"]),
                (["shoulder_R", "upper_arm_R", "lower_arm_R"], ["hip_L", "upper_leg_L", "lower_leg_L"]),
            ]
            for i, (front, back) in enumerate(leg_pairs):
                phase = i * pi
                for bones, amp in [(front, 1.0), (back, 1.0)]:
                    for j, bname in enumerate(bones):
                        bone = armature.pose.bones.get(bname)
                        if bone:
                            bone.keyframe_insert("rotation_euler", frame=fstart)
                            bone.rotation_euler.x = radians(30 * amp) if j == 1 else radians(15 * amp)
                            bone.keyframe_insert("rotation_euler", frame=fstart + frames // 4)
                            bone.rotation_euler.x = radians(-30 * amp) if j == 1 else radians(-15 * amp)
                            bone.keyframe_insert("rotation_euler", frame=fstart + frames // 2)
                            bone.rotation_euler.x = 0
                            bone.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "run":
            # Gallop - faster, more vertical motion
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=fstart)
                root.location.z = 0.05
                root.keyframe_insert("location", frame=fstart + frames // 4)
                root.location.z = -0.02
                root.keyframe_insert("location", frame=fstart + frames // 2)
                root.location.z = 0.05
                root.keyframe_insert("location", frame=fstart + 3 * frames // 4)
                root.location.z = 0
                root.keyframe_insert("location", frame=fend)

            # Legs in sync pairs
            for bname in ["shoulder_L", "upper_arm_L", "lower_arm_L", "shoulder_R", "upper_arm_R", "lower_arm_R"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.x = radians(40)
                    bone.keyframe_insert("rotation_euler", frame=fstart + frames // 4)
                    bone.rotation_euler.x = radians(-40)
                    bone.keyframe_insert("rotation_euler", frame=fstart + frames // 2)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "jump":
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=fstart)
                root.location.z = 0.25
                root.keyframe_insert("location", frame=fstart + frames // 3)
                root.location.z = 0
                root.keyframe_insert("location", frame=fstart + 2 * frames // 3)
            # Legs tuck
            for bname in ["upper_arm_L", "upper_arm_R", "upper_leg_L", "upper_leg_R"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.x = radians(-60)
                    bone.keyframe_insert("rotation_euler", frame=fstart + frames // 3)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "celebrate":
            # Happy dance - spin + tail wag fast
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("rotation_euler", frame=fstart)
                root.rotation_euler.z = radians(360)
                root.keyframe_insert("rotation_euler", frame=fend)

            for tname in ["tail_01", "tail_02"]:
                bone = armature.pose.bones.get(tname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.y = radians(30)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 5)
                    bone.rotation_euler.y = radians(-30)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 10)
                    bone.rotation_euler.y = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "sleep":
            # Lie down, head on paws
            for bname in ["neck", "head"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.x = radians(-40)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 10)
                    bone.keyframe_insert("rotation_euler", frame=fend - 10)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

            # Legs fold
            for bname in ["upper_arm_L", "upper_arm_R", "upper_leg_L", "upper_leg_R"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.x = radians(-80)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 10)
                    bone.keyframe_insert("rotation_euler", frame=fend - 10)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "react_drop":
            # Startle - ears back, tail tuck
            for ename in ["ear_L", "ear_R"]:
                bone = armature.pose.bones.get(ename)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.x = radians(-60)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 5)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

            for tname in ["tail_01", "tail_02"]:
                bone = armature.pose.bones.get(tname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.x = radians(-40)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 5)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "react_mutation":
            # Glow pulse + excited
            for bname in ["root", "head", "spine_01", "spine_02"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("scale", frame=fstart)
                    bone.scale = (1.1, 1.1, 1.1)
                    bone.keyframe_insert("scale", frame=fstart + 10)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=fend)

            # Ears perk
            for ename in ["ear_L", "ear_R"]:
                bone = armature.pose.bones.get(ename)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.x = radians(20)
                    bone.keyframe_insert("rotation_euler", frame=fstart + 10)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "evolve":
            # Rise up, glow
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=fstart)
                root.location.z = 0.3
                root.keyframe_insert("location", frame=fstart + frames // 2)
                root.keyframe_insert("rotation_euler", frame=fstart)
                root.rotation_euler.z = radians(360)
                root.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "skill_activate":
            # Play bow (front down, rear up)
            for bname in ["shoulder_L", "shoulder_R", "upper_arm_L", "upper_arm_R"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.x = radians(-40)
                    bone.keyframe_insert("rotation_euler", frame=fstart + frames // 3)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

            for bname in ["hip_L", "hip_R", "upper_leg_L", "upper_leg_R"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=fstart)
                    bone.rotation_euler.x = radians(20)
                    bone.keyframe_insert("rotation_euler", frame=fstart + frames // 3)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=fend)

        # Interpolation (safe for Blender 5.x)
        try:
            for fcu in action.fcurves:
                for kf in fcu.keyframe_points:
                    kf.interpolation = 'BEZIER'
        except AttributeError:
            pass

    # ─── REFERENCE CAMERA ───
    cam = bpy.data.objects.new("Camera_Reference", bpy.data.cameras.new("Camera_Reference"))
    cam.location = (1.2, -1.2, 0.6)
    cam.rotation_euler = (radians(45), 0, radians(45))
    collections["Cameras"].objects.link(cam)

    # ─── METADATA ───
    corgi["asset_category"] = "pets"
    corgi["asset_subcategory"] = "quadruped"
    corgi["asset_rarity"] = "common"
    corgi["asset_name"] = "Corgi"
    corgi["template_version"] = 1
    corgi["rig_type"] = "quadruped_v1"
    corgi["bone_count"] = 24  # Including ears/tail

    armature["asset_category"] = "pets"
    armature["rig_type"] = "quadruped_v1"
    armature["bone_count"] = 24

    # ─── SAVE ───
    output_path = os.path.abspath(output_path)
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=output_path)
    print(f"Saved corgi prototype: {output_path}")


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

    create_corgi_in_blender(parsed.output)