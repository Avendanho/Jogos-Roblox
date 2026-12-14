#!/usr/bin/env python3
"""
create_pet_template.py — Generate pet template .blend files for all rig types

Usage:
    blender --background --python create_pet_template.py -- --output assets/blender/templates --rig all

Rig Types:
    - quadruped: 18 bones (dog, cat, fox, etc.)
    - biped: 22 bones (monkey, penguin, meerkat)
    - flyer: 16 bones (bird, bat, butterfly)
    - swimmer: 14 bones (fish, axolotl, dolphin)

Each template includes:
    - Base proxy geometry (low poly)
    - Complete armature with proper bone hierarchy
    - Vertex groups with automatic weights
    - 10 base animation actions
    - StackPoints for pet attachment (if needed)
    - Material template (PBR with fur/skin support)
    - Collections organized
    - Custom properties for metadata
"""

import argparse
import sys
import os

# This script runs INSIDE Blender
def create_pet_template_in_blender(output_dir: str, rig_type: str):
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

    # ─── Helper: Create object in specific collection ───
    def create_in_collection(obj, collection_name):
        """Link object to custom collection and remove from scene collection"""
        coll = collections[collection_name]
        coll.objects.link(obj)
        if obj.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(obj)

    # ─── Helper: Safe Principled BSDF setup for Blender 5.x ───
    def setup_principled(principled, base_color, metallic=0.0, roughness=0.5, **kwargs):
        principled.inputs['Base Color'].default_value = base_color
        principled.inputs['Metallic'].default_value = metallic
        principled.inputs['Roughness'].default_value = roughness
        # Specular removed in Blender 5.x - use IOR
        def safe_set(input_name, value):
            try:
                if input_name in principled.inputs:
                    principled.inputs[input_name].default_value = value
            except Exception:
                pass

        safe_set('IOR', kwargs.get('ior', 1.45))
        safe_set('Subsurface Weight', kwargs.get('subsurface', 0.0))
        safe_set('Subsurface Radius', kwargs.get('subsurface_radius', (1.0, 0.2, 0.1)))
        safe_set('Subsurface Color', kwargs.get('subsurface_color', (1.0, 1.0, 1.0, 1.0)))
        safe_set('Specular Tint', kwargs.get('specular_tint', 0.0))
        # Sheen inputs for fur/cloth
        safe_set('Sheen Weight', kwargs.get('sheen', 0.0))
        safe_set('Sheen Roughness', kwargs.get('sheen_roughness', 0.5))
        safe_set('Sheen Tint', kwargs.get('sheen_tint', 0.0))

    # ─── Helper: Safe interpolation ───
    def set_bezier_interpolation(action):
        try:
            for fcu in action.fcurves:
                for kf in fcu.keyframe_points:
                    kf.interpolation = 'BEZIER'
        except AttributeError:
            pass

    # ─── Create Collections ───
    collections = {
        "Geometry": bpy.data.collections.new("Geometry"),
        "Rig": bpy.data.collections.new("Rig"),
        "Animations": bpy.data.collections.new("Animations"),
        "Cameras": bpy.data.collections.new("Cameras"),
        "Reference": bpy.data.collections.new("Reference"),
    }
    for col in collections.values():
        bpy.context.scene.collection.children.link(col)

    # ─── Rig Specifications ───
    RIG_SPECS = {
        "quadruped": {
            "name": "quadruped_v1",
            "bones": 18,
            "proxy_shape": "dog",
            "scale": (0.6, 1.0, 0.5),
            "bones_data": [
                ("root", (0, 0, 0), (0, 0, 0.15), None),
                ("hips", (0, 0, 0.15), (0, 0.4, 0), "root"),
                ("spine_01", (0, 0.4, 0.15), (0, 0.3, 0), "hips"),
                ("spine_02", (0, 0.7, 0.15), (0, 0.25, 0), "spine_01"),
                ("neck", (0, 0.95, 0.15), (0, 0.2, 0.1), "spine_02"),
                ("head", (0, 1.15, 0.25), (0, 0.2, 0), "neck"),
                ("shoulder_L", (-0.15, 0.7, 0.15), (-0.25, 0, -0.2), "spine_02"),
                ("upper_arm_L", (-0.4, 0.7, -0.05), (-0.25, 0, -0.2), "shoulder_L"),
                ("lower_arm_L", (-0.65, 0.7, -0.25), (-0.1, 0, -0.2), "upper_arm_L"),
                ("paw_L", (-0.75, 0.7, -0.45), (0, 0, -0.1), "lower_arm_L"),
                ("shoulder_R", (0.15, 0.7, 0.15), (0.25, 0, -0.2), "spine_02"),
                ("upper_arm_R", (0.4, 0.7, -0.05), (0.25, 0, -0.2), "shoulder_R"),
                ("lower_arm_R", (0.65, 0.7, -0.25), (0.1, 0, -0.2), "upper_arm_R"),
                ("paw_R", (0.75, 0.7, -0.45), (0, 0, -0.1), "lower_arm_R"),
                ("hip_L", (-0.12, 0.2, 0.15), (-0.2, 0, -0.2), "hips"),
                ("upper_leg_L", (-0.32, 0.2, -0.05), (-0.15, -0.3, -0.15), "hip_L"),
                ("lower_leg_L", (-0.47, -0.1, -0.2), (0, 0, -0.2), "upper_leg_L"),
                ("paw_L_01", (-0.47, -0.1, -0.4), (0, 0, -0.1), "lower_leg_L"),
                ("hip_R", (0.12, 0.2, 0.15), (0.2, 0, -0.2), "hips"),
                ("upper_leg_R", (0.32, 0.2, -0.05), (0.15, -0.3, -0.15), "hip_R"),
                ("lower_leg_R", (0.47, -0.1, -0.2), (0, 0, -0.2), "upper_leg_R"),
                ("paw_R_01", (0.47, -0.1, -0.4), (0, 0, -0.1), "lower_leg_R"),
                ("tail_01", (0, -0.1, 0.15), (0, -0.2, 0.1), "hips"),
                ("tail_02", (0, -0.3, 0.25), (0, -0.2, 0.1), "tail_01"),
                ("tail_03", (0, -0.5, 0.35), (0, -0.15, 0.05), "tail_02"),
                ("ear_L", (-0.1, 1.15, 0.35), (0, 0.15, 0.1), "head"),
                ("ear_R", (0.1, 1.15, 0.35), (0, 0.15, 0.1), "head"),
            ],
            "animations": {
                "idle": 60, "walk": 30, "run": 20, "jump": 25,
                "celebrate": 60, "sleep": 120, "react_drop": 20,
                "react_mutation": 40, "evolve": 60, "skill_activate": 30
            }
        },
        "biped": {
            "name": "biped_v1",
            "bones": 22,
            "proxy_shape": "humanoid",
            "scale": (0.4, 0.4, 0.8),
            "bones_data": [
                ("root", (0, 0, 0), (0, 0, 0.1), None),
                ("hips", (0, 0, 0.1), (0, 0, 0.3), "root"),
                ("spine_01", (0, 0, 0.4), (0, 0, 0.15), "hips"),
                ("spine_02", (0, 0, 0.55), (0, 0, 0.15), "spine_01"),
                ("spine_03", (0, 0, 0.7), (0, 0, 0.15), "spine_02"),
                ("neck", (0, 0, 0.85), (0, 0, 0.1), "spine_03"),
                ("head", (0, 0, 0.95), (0, 0.15, 0), "neck"),
                ("shoulder_L", (-0.1, 0, 0.8), (-0.15, 0, -0.1), "spine_03"),
                ("upper_arm_L", (-0.25, 0, 0.7), (-0.2, 0, -0.2), "shoulder_L"),
                ("lower_arm_L", (-0.45, 0, 0.5), (-0.15, 0, -0.15), "upper_arm_L"),
                ("hand_L", (-0.6, 0, 0.35), (-0.05, 0, -0.05), "lower_arm_L"),
                ("thumb_L", (-0.65, 0.02, 0.33), (0, 0, -0.03), "hand_L"),
                ("index_L", (-0.63, 0.05, 0.33), (0, 0, -0.04), "hand_L"),
                ("shoulder_R", (0.1, 0, 0.8), (0.15, 0, -0.1), "spine_03"),
                ("upper_arm_R", (0.25, 0, 0.7), (0.2, 0, -0.2), "shoulder_R"),
                ("lower_arm_R", (0.45, 0, 0.5), (0.15, 0, -0.15), "upper_arm_R"),
                ("hand_R", (0.6, 0, 0.35), (0.05, 0, -0.05), "lower_arm_R"),
                ("thumb_R", (0.65, -0.02, 0.33), (0, 0, -0.03), "hand_R"),
                ("index_R", (0.63, -0.05, 0.33), (0, 0, -0.04), "hand_R"),
                ("hip_L", (-0.08, 0, 0.1), (-0.05, 0, -0.1), "hips"),
                ("upper_leg_L", (-0.13, 0, 0.0), (-0.05, 0, -0.3), "hip_L"),
                ("lower_leg_L", (-0.18, 0, -0.3), (0, 0, -0.25), "upper_leg_L"),
                ("foot_L", (-0.18, 0, -0.55), (0.1, 0, 0), "lower_leg_L"),
                ("toe_L", (-0.18, 0.1, -0.55), (0, 0, 0), "foot_L"),
                ("hip_R", (0.08, 0, 0.1), (0.05, 0, -0.1), "hips"),
                ("upper_leg_R", (0.13, 0, 0.0), (0.05, 0, -0.3), "hip_R"),
                ("lower_leg_R", (0.18, 0, -0.3), (0, 0, -0.25), "upper_leg_R"),
                ("foot_R", (0.18, 0, -0.55), (0.1, 0, 0), "lower_leg_R"),
                ("toe_R", (0.18, -0.1, -0.55), (0, 0, 0), "foot_R"),
            ],
            "animations": {
                "idle": 60, "walk": 30, "run": 20, "jump": 25,
                "celebrate": 60, "sleep": 120, "react_drop": 20,
                "react_mutation": 40, "evolve": 60, "skill_activate": 30
            }
        },
        "flyer": {
            "name": "flyer_v1",
            "bones": 16,
            "proxy_shape": "bird",
            "scale": (0.5, 0.8, 0.4),
            "bones_data": [
                ("root", (0, 0, 0), (0, 0, 0.05), None),
                ("hips", (0, 0, 0.05), (0, 0.2, 0), "root"),
                ("spine", (0, 0.2, 0.05), (0, 0.2, 0.05), "hips"),
                ("neck", (0, 0.4, 0.1), (0, 0.15, 0.05), "spine"),
                ("head", (0, 0.55, 0.15), (0, 0.1, 0), "neck"),
                ("shoulder_L", (-0.1, 0.3, 0.1), (-0.15, 0.1, 0), "spine"),
                ("wing_01_L", (-0.25, 0.4, 0.1), (-0.3, 0.2, 0), "shoulder_L"),
                ("wing_02_L", (-0.55, 0.6, 0.1), (-0.3, 0.1, 0), "wing_01_L"),
                ("wing_03_L", (-0.85, 0.7, 0.1), (-0.2, 0, 0), "wing_02_L"),
                ("shoulder_R", (0.1, 0.3, 0.1), (0.15, 0.1, 0), "spine"),
                ("wing_01_R", (0.25, 0.4, 0.1), (0.3, 0.2, 0), "shoulder_R"),
                ("wing_02_R", (0.55, 0.6, 0.1), (0.3, 0.1, 0), "wing_01_R"),
                ("wing_03_R", (0.85, 0.7, 0.1), (0.2, 0, 0), "wing_02_R"),
                ("tail", (0, -0.1, 0.05), (0, -0.2, 0), "hips"),
                ("leg_L", (-0.05, 0.1, 0.0), (0, 0, -0.15), "hips"),
                ("leg_R", (0.05, 0.1, 0.0), (0, 0, -0.15), "hips"),
            ],
            "animations": {
                "idle": 60, "walk": 30, "run": 20, "jump": 25,
                "celebrate": 60, "sleep": 120, "react_drop": 20,
                "react_mutation": 40, "evolve": 60, "skill_activate": 30
            }
        },
        "swimmer": {
            "name": "swimmer_v1",
            "bones": 14,
            "proxy_shape": "fish",
            "scale": (0.4, 1.0, 0.3),
            "bones_data": [
                ("root", (0, 0, 0), (0, 0.15, 0), None),
                ("hips", (0, 0.15, 0), (0, 0.3, 0), "root"),
                ("spine_01", (0, 0.45, 0), (0, 0.2, 0), "hips"),
                ("spine_02", (0, 0.65, 0), (0, 0.15, 0), "spine_01"),
                ("head", (0, 0.8, 0), (0, 0.15, 0), "spine_02"),
                ("pectoral_L", (-0.1, 0.35, 0), (-0.2, 0.1, 0), "spine_01"),
                ("pectoral_R", (0.1, 0.35, 0), (0.2, 0.1, 0), "spine_01"),
                ("pelvic_L", (-0.08, 0.55, -0.05), (-0.15, 0, -0.1), "spine_02"),
                ("pelvic_R", (0.08, 0.55, -0.05), (0.15, 0, -0.1), "spine_02"),
                ("dorsal", (0, 0.5, 0.1), (0, 0.15, 0.05), "spine_01"),
                ("anal", (0, 0.6, -0.05), (0, 0.1, -0.05), "spine_02"),
                ("caudal", (0, 0.95, 0), (0, 0.2, 0), "head"),
            ],
            "animations": {
                "idle": 60, "walk": 30, "run": 20, "jump": 25,
                "celebrate": 60, "sleep": 120, "react_drop": 20,
                "react_mutation": 40, "evolve": 60, "skill_activate": 30
            }
        }
    }

    if rig_type not in RIG_SPECS:
        print(f"Unknown rig type: {rig_type}. Available: {list(RIG_SPECS.keys())}")
        return

    spec = RIG_SPECS[rig_type]

    # ─── Proxy Geometry ───
    if spec["proxy_shape"] == "dog":
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0.5, 0.15))
        body = bpy.context.active_object
        body.scale = (0.3, 0.6, 0.25)
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.25, location=(0, 1.1, 0.3))
        head = bpy.context.active_object
        head.scale = (1.0, 1.2, 0.9)
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.mesh.primitive_cone_add(radius1=0.1, depth=0.3, location=(0, 1.35, 0.2))
        snout = bpy.context.active_object
        snout.rotation_euler = (radians(-90), 0, 0)
        for x in [-0.12, 0.12]:
            bpy.ops.mesh.primitive_cone_add(radius1=0.05, depth=0.15, location=(x, 1.15, 0.45))
            ear = bpy.context.active_object
            ear.rotation_euler = (radians(-60), 0, radians(-30 if x < 0 else 30))
        bpy.context.view_layer.objects.active = body
        body.select_set(True)
        head.select_set(True)
        snout.select_set(True)
        for obj in bpy.data.objects:
            if obj.name.startswith("Cone") and obj != snout:
                obj.select_set(True)
        bpy.ops.object.join()
        proxy = body

    elif spec["proxy_shape"] == "humanoid":
        # Use cylinder + sphere instead of capsule
        bpy.ops.mesh.primitive_cylinder_add(radius=0.2, depth=0.6, location=(0, 0, 0.5))
        body = bpy.context.active_object
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.18, location=(0, 0, 0.95))
        head = bpy.context.active_object
        bpy.context.view_layer.objects.active = body
        body.select_set(True)
        head.select_set(True)
        bpy.ops.object.join()
        proxy = body

    elif spec["proxy_shape"] == "bird":
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.25, location=(0, 0.3, 0))
        body = bpy.context.active_object
        body.scale = (0.8, 1.2, 0.6)
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.12, location=(0, 0.6, 0.1))
        head = bpy.context.active_object
        bpy.ops.mesh.primitive_cone_add(radius1=0.04, depth=0.12, location=(0, 0.7, 0.1))
        beak = bpy.context.active_object
        beak.rotation_euler = (radians(-90), 0, 0)
        bpy.context.view_layer.objects.active = body
        body.select_set(True)
        head.select_set(True)
        beak.select_set(True)
        bpy.ops.object.join()
        proxy = body

    elif spec["proxy_shape"] == "fish":
        # Use cylinder instead of capsule
        bpy.ops.mesh.primitive_cylinder_add(radius=0.2, depth=1.0, location=(0, 0.5, 0))
        body = bpy.context.active_object
        body.scale = (0.6, 1.0, 0.4)
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.mesh.primitive_plane_add(size=0.3, location=(0, 1.0, 0))
        tail = bpy.context.active_object
        tail.rotation_euler = (0, radians(90), 0)
        bpy.context.view_layer.objects.active = body
        body.select_set(True)
        tail.select_set(True)
        bpy.ops.object.join()
        proxy = body

    proxy.name = f"pet_proxy_{rig_type}_v1"
    proxy.data.name = f"pet_proxy_{rig_type}_v1"
    create_in_collection(proxy, "Geometry")

    proxy.scale = spec["scale"]
    bpy.ops.object.transform_apply(scale=True)

    # UV Unwrap
    bpy.context.view_layer.objects.active = proxy
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode='OBJECT')

    # ─── Material Template ───
    mat = bpy.data.materials.new(name=f"mat_pet_{rig_type}_v1")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (400, 0)

    principled = nodes.new('ShaderNodeBsdfPrincipled')
    principled.location = (0, 0)
    setup_principled(principled, (0.6, 0.4, 0.3, 1.0), metallic=0.0, roughness=0.7,
                     subsurface=0.1, subsurface_radius=(1.0, 0.3, 0.1),
                     subsurface_color=(0.8, 0.5, 0.4, 1.0))

    tex_coord = nodes.new('ShaderNodeTexCoord')
    tex_coord.location = (-600, 0)
    mapping = nodes.new('ShaderNodeMapping')
    mapping.location = (-400, 0)

    base_tex = nodes.new('ShaderNodeTexImage')
    base_tex.location = (-200, 200)
    base_tex.label = "BaseColor"
    base_tex.image = bpy.data.images.new(f"tex_pet_{rig_type}_basecolor_v1", 1024, 1024)

    normal_tex = nodes.new('ShaderNodeTexImage')
    normal_tex.location = (-200, 0)
    normal_tex.label = "Normal"
    normal_tex.image = bpy.data.images.new(f"tex_pet_{rig_type}_normal_v1", 1024, 1024)
    normal_tex.image.colorspace_settings.name = 'Non-Color'

    normal_map = nodes.new('ShaderNodeNormalMap')
    normal_map.location = (0, -200)

    orm_tex = nodes.new('ShaderNodeTexImage')
    orm_tex.location = (-200, -200)
    orm_tex.label = "ORM"
    orm_tex.image = bpy.data.images.new(f"tex_pet_{rig_type}_orm_v1", 1024, 1024)
    orm_tex.image.colorspace_settings.name = 'Non-Color'

    separate_rgb = nodes.new('ShaderNodeSeparateColor')
    separate_rgb.location = (0, -300)

    links.new(tex_coord.outputs['UV'], mapping.inputs['Vector'])
    links.new(mapping.outputs['Vector'], base_tex.inputs['Vector'])
    links.new(mapping.outputs['Vector'], normal_tex.inputs['Vector'])
    links.new(mapping.outputs['Vector'], orm_tex.inputs['Vector'])
    links.new(base_tex.outputs['Color'], principled.inputs['Base Color'])
    links.new(normal_tex.outputs['Color'], normal_map.inputs['Color'])
    links.new(normal_map.outputs['Normal'], principled.inputs['Normal'])
    links.new(orm_tex.outputs['Color'], separate_rgb.inputs['Color'])
    links.new(separate_rgb.outputs['Red'], principled.inputs['Roughness'])
    links.new(separate_rgb.outputs['Green'], principled.inputs['Metallic'])
    # B channel (occlusion) - not directly connected in Blender 5.x

    links.new(principled.outputs['BSDF'], output.inputs['Surface'])

    if proxy.data.materials:
        proxy.data.materials[0] = mat
    else:
        proxy.data.materials.append(mat)

    # ─── Armature ───
    bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
    armature = bpy.context.active_object
    armature.name = f"arm_pet_{rig_type}_v1"
    armature.data.name = f"arm_pet_{rig_type}_v1"
    create_in_collection(armature, "Rig")
    armature["rig_type"] = spec["name"]

    bpy.ops.armature.select_all(action='SELECT')
    bpy.ops.armature.delete()

    for bname, head, tail_offset, parent_name in spec["bones_data"]:
        bone = armature.data.edit_bones.new(bname)
        bone.head = Vector(head)
        bone.tail = Vector(head) + Vector(tail_offset)
        if parent_name:
            bone.parent = armature.data.edit_bones[parent_name]
            bone.use_connect = False

    bpy.ops.object.mode_set(mode='OBJECT')

    # Parent Proxy to Armature
    bpy.context.view_layer.objects.active = armature
    proxy.select_set(True)
    armature.select_set(True)
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')

    # Vertex Groups for All Bones
    bpy.context.view_layer.objects.active = proxy
    for bname, _, _, _ in spec["bones_data"]:
        if bname not in [vg.name for vg in proxy.vertex_groups]:
            proxy.vertex_groups.new(name=bname)

    # ─── Animation Actions ───
    for aname, frame_count in spec["animations"].items():
        action = bpy.data.actions.new(name=aname)
        action.use_fake_user = True

        if armature.animation_data is None:
            armature.animation_data_create()
        armature.animation_data.action = action

        frame_start = 1
        frame_end = frame_count

        if aname == "idle":
            for bone_name in ["spine_01", "spine_02", "hips", "root"]:
                bone = armature.pose.bones.get(bone_name)
                if bone:
                    bone.keyframe_insert("location", frame=frame_start)
                    bone.location.z += 0.01
                    bone.keyframe_insert("location", frame=frame_start + frame_count // 2)
                    bone.location.z -= 0.02
                    bone.keyframe_insert("location", frame=frame_end)

        elif aname == "walk":
            leg_bones = [b for b in spec["bones_data"] if "leg" in b[0].lower() or "arm" in b[0].lower() or "wing" in b[0].lower()]
            for i, (bname, _, _, _) in enumerate(leg_bones):
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=frame_start)
                    bone.rotation_euler.x = radians(30) if i % 2 == 0 else radians(-30)
                    bone.keyframe_insert("rotation_euler", frame=frame_start + frame_count // 4)
                    bone.rotation_euler.x = radians(-30) if i % 2 == 0 else radians(30)
                    bone.keyframe_insert("rotation_euler", frame=frame_start + frame_count // 2)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=frame_end)

        elif aname == "run":
            for bone_name in ["root", "hips", "spine_01", "spine_02"]:
                bone = armature.pose.bones.get(bone_name)
                if bone:
                    bone.keyframe_insert("location", frame=frame_start)
                    bone.location.z += 0.02
                    bone.keyframe_insert("location", frame=frame_start + frame_count // 4)
                    bone.location.z -= 0.04
                    bone.keyframe_insert("location", frame=frame_start + frame_count // 2)
                    bone.location.z = 0
                    bone.keyframe_insert("location", frame=frame_end)

        elif aname == "jump":
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=frame_start)
                root.location.z = 0.3
                root.keyframe_insert("location", frame=frame_start + frame_count // 3)
                root.location.z = 0
                root.keyframe_insert("location", frame=frame_start + 2 * frame_count // 3)

        elif aname == "celebrate":
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("rotation_euler", frame=frame_start)
                root.rotation_euler.z = radians(720)
                root.keyframe_insert("rotation_euler", frame=frame_end)

        elif aname == "sleep":
            for bone_name in ["neck", "head"]:
                bone = armature.pose.bones.get(bone_name)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=frame_start)
                    bone.rotation_euler.x = radians(-40)
                    bone.keyframe_insert("rotation_euler", frame=frame_start + 10)
                    bone.keyframe_insert("rotation_euler", frame=frame_end - 10)
                    bone.rotation_euler.x = 0
                    bone.keyframe_insert("rotation_euler", frame=frame_end)

        elif aname == "react_drop":
            for bone_name in ["root", "head", "neck"]:
                bone = armature.pose.bones.get(bone_name)
                if bone:
                    bone.keyframe_insert("scale", frame=frame_start)
                    bone.scale = (1.1, 1.1, 0.8)
                    bone.keyframe_insert("scale", frame=frame_start + 5)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=frame_end)

        elif aname == "react_mutation":
            for bone_name in ["root", "head", "spine_01"]:
                bone = armature.pose.bones.get(bone_name)
                if bone:
                    bone.keyframe_insert("scale", frame=frame_start)
                    bone.scale = (1.15, 1.15, 1.15)
                    bone.keyframe_insert("scale", frame=frame_start + frame_count // 4)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=frame_end)

        elif aname == "evolve":
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=frame_start)
                root.location.z = 0.5
                root.keyframe_insert("location", frame=frame_start + frame_count // 2)
                root.keyframe_insert("rotation_euler", frame=frame_start)
                root.rotation_euler.z = radians(360)
                root.keyframe_insert("rotation_euler", frame=frame_end)

        elif aname == "skill_activate":
            for bone_name in ["head", "neck", "spine_01"]:
                bone = armature.pose.bones.get(bone_name)
                if bone:
                    bone.keyframe_insert("rotation_euler", frame=frame_start)
                    bone.rotation_euler.y = radians(20)
                    bone.keyframe_insert("rotation_euler", frame=frame_start + frame_count // 3)
                    bone.rotation_euler.y = radians(-20)
                    bone.keyframe_insert("rotation_euler", frame=frame_start + 2 * frame_count // 3)
                    bone.rotation_euler.y = 0
                    bone.keyframe_insert("rotation_euler", frame=frame_end)

        set_bezier_interpolation(action)

    # ─── Reference Camera ───
    cam = bpy.data.objects.new("Camera_Reference", bpy.data.cameras.new("Camera_Reference"))
    cam.location = (2.0, -2.0, 1.0)
    cam.rotation_euler = (radians(50), 0, radians(45))
    create_in_collection(cam, "Cameras")

    # ─── Custom Properties ───
    proxy["asset_category"] = "pets"
    proxy["rig_type"] = spec["name"]
    proxy["template_version"] = 1

    armature["asset_category"] = "pets"
    armature["rig_type"] = spec["name"]
    armature["bone_count"] = len(spec["bones_data"])

    # ─── Save ───
    output_path = os.path.join(os.path.abspath(output_dir), f"pet_template_{rig_type}.blend")
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=output_path)
    print(f"Saved pet template: {output_path}")


# ─── CLI Entry Point ───
if __name__ == "__main__":
    argv = sys.argv
    if "--" in argv:
        idx = argv.index("--")
        args = argv[idx + 1:]
    else:
        args = argv[1:]

    parser = argparse.ArgumentParser()
    parser.add_argument("--output", required=True)
    parser.add_argument("--rig", default="quadruped", choices=["quadruped", "biped", "flyer", "swimmer", "all"])
    parsed = parser.parse_args(args)

    if parsed.rig == "all":
        for rig in ["quadruped", "biped", "flyer", "swimmer"]:
            create_pet_template_in_blender(parsed.output, rig)
    else:
        create_pet_template_in_blender(parsed.output, parsed.rig)