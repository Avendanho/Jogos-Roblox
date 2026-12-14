#!/usr/bin/env python3
"""
create_prototype_golden_burger.py — Build Golden Burger (legendary food) prototype

Usage:
    blender --background --python create_prototype_golden_burger.py -- --output assets/blender/foods/special/legendary/golden_burger.blend

Features:
    - Multi-layer construction (bun, patty, cheese, lettuce, tomato, bacon, top bun)
    - Facial rig with expressive face
    - Accessories: aviator sunglasses, gold chain
    - Golden material (PBR metallic)
    - 6 StackPoints
    - 5 animations + mutation variants
    - LOD1, LOD2
"""

import argparse
import sys
import os


def create_golden_burger_in_blender(output_path: str):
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
        "Accessories": bpy.data.collections.new("Accessories"),
        "Rig": bpy.data.collections.new("Rig"),
        "StackPoints": bpy.data.collections.new("StackPoints"),
        "Cameras": bpy.data.collections.new("Cameras"),
    }
    for col in collections.values():
        bpy.context.scene.collection.children.link(col)

    # ─── MATERIALS ───
    def create_gold_mat():
        mat = bpy.data.materials.new(name="mat_gold_burger_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.95, 0.78, 0.15, 1.0)  # Gold
        principled.inputs['Metallic'].default_value = 0.95
        principled.inputs['Roughness'].default_value = 0.15
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.5
        if 'Anisotropic' in principled.inputs:
            principled.inputs['Anisotropic'].default_value = 0.1
        if 'Anisotropic Rotation' in principled.inputs:
            principled.inputs['Anisotropic Rotation'].default_value = 0.25

        # Emission for glow
        if 'Emission Strength' in principled.inputs:
            principled.inputs['Emission Strength'].default_value = 0.3
        if 'Emission Color' in principled.inputs:
            principled.inputs['Emission Color'].default_value = (1.0, 0.9, 0.3, 1.0)

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_bun_mat():
        mat = bpy.data.materials.new(name="mat_bun_gold_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.9, 0.7, 0.2, 1.0)
        principled.inputs['Metallic'].default_value = 0.6
        principled.inputs['Roughness'].default_value = 0.35
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45
        if 'Subsurface Weight' in principled.inputs:
            principled.inputs['Subsurface Weight'].default_value = 0.1
        if 'Subsurface Color' in principled.inputs:
            principled.inputs['Subsurface Color'].default_value = (1.0, 0.8, 0.3, 1.0)

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_cheese_mat():
        mat = bpy.data.materials.new(name="mat_cheese_gold_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (1.0, 0.85, 0.1, 1.0)
        principled.inputs['Metallic'].default_value = 0.7
        principled.inputs['Roughness'].default_value = 0.25
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.5

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_lettuce_mat():
        mat = bpy.data.materials.new(name="mat_lettuce_gold_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.6, 0.85, 0.2, 1.0)
        principled.inputs['Metallic'].default_value = 0.3
        principled.inputs['Roughness'].default_value = 0.5
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_tomato_mat():
        mat = bpy.data.materials.new(name="mat_tomato_gold_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.95, 0.3, 0.2, 1.0)
        principled.inputs['Metallic'].default_value = 0.4
        principled.inputs['Roughness'].default_value = 0.4
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45
        if 'Subsurface Weight' in principled.inputs:
            principled.inputs['Subsurface Weight'].default_value = 0.2
        if 'Subsurface Color' in principled.inputs:
            principled.inputs['Subsurface Color'].default_value = (1.0, 0.5, 0.3, 1.0)

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_bacon_mat():
        mat = bpy.data.materials.new(name="mat_bacon_gold_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.85, 0.55, 0.15, 1.0)
        principled.inputs['Metallic'].default_value = 0.5
        principled.inputs['Roughness'].default_value = 0.3
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.5

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_glass_mat():
        mat = bpy.data.materials.new(name="mat_glass_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.05, 0.05, 0.05, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.02
        # Specular removed in Blender 5.x - IOR already set
        principled.inputs['IOR'].default_value = 1.5
        if 'Transmission Weight' in principled.inputs:
            principled.inputs['Transmission Weight'].default_value = 0.95

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_metal_mat():
        mat = bpy.data.materials.new(name="mat_metal_gold_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.95, 0.8, 0.2, 1.0)
        principled.inputs['Metallic'].default_value = 1.0
        principled.inputs['Roughness'].default_value = 0.1
        # Specular removed in Blender 5.x
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.5

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    mats = {
        "gold": create_gold_mat(),
        "bun": create_bun_mat(),
        "cheese": create_cheese_mat(),
        "lettuce": create_lettuce_mat(),
        "tomato": create_tomato_mat(),
        "bacon": create_bacon_mat(),
        "glass": create_glass_mat(),
        "metal": create_metal_mat(),
    }

    # ─── BURGER LAYERS (bottom to top) ───
    # Each layer is a separate object for easy rigging/animation
    layers = []

    # Bottom bun
    bpy.ops.mesh.primitive_cylinder_add(radius=0.45, depth=0.12, location=(0, 0, 0.06))
    bun_bottom = bpy.context.active_object
    bun_bottom.name = "burger_bun_bottom"
    bun_bottom.data.name = "burger_bun_bottom"
    bun_bottom.data.materials.append(mats["bun"])
    layers.append(("bun_bottom", bun_bottom, 0.06))

    # Patty
    bpy.ops.mesh.primitive_cylinder_add(radius=0.42, depth=0.08, location=(0, 0, 0.18))
    patty = bpy.context.active_object
    patty.name = "burger_patty"
    patty.data.name = "burger_patty"
    patty.data.materials.append(mats["gold"])
    layers.append(("patty", patty, 0.18))

    # Cheese (melted, slightly larger)
    bpy.ops.mesh.primitive_cylinder_add(radius=0.44, depth=0.03, location=(0, 0, 0.23))
    cheese = bpy.context.active_object
    cheese.name = "burger_cheese"
    cheese.data.name = "burger_cheese"
    cheese.data.materials.append(mats["cheese"])
    # Add melt drips
    for i in range(6):
        angle = i * 2 * pi / 6
        bpy.ops.mesh.primitive_cone_add(radius1=0.015, depth=0.05, location=(
            0.43 * cos(angle), 0.43 * sin(angle), 0.215
        ))
        drip = bpy.context.active_object
        drip.name = f"burger_cheese_drip_{i}"
        drip.rotation_euler = (0, 0, angle)
        drip.data.materials.append(mats["cheese"])
        bpy.context.view_layer.objects.active = cheese
        cheese.select_set(True)
        drip.select_set(True)
        bpy.ops.object.join()
    layers.append(("cheese", cheese, 0.23))

    # Lettuce (frilly)
    bpy.ops.mesh.primitive_cylinder_add(radius=0.48, depth=0.02, location=(0, 0, 0.26))
    lettuce = bpy.context.active_object
    lettuce.name = "burger_lettuce"
    lettuce.data.name = "burger_lettuce"
    lettuce.data.materials.append(mats["lettuce"])
    # Frills
    bpy.ops.object.mode_set(mode='EDIT')
    bm = bmesh.from_edit_mesh(lettuce.data)
    bm.verts.ensure_lookup_table()
    for v in bm.verts:
        if abs(v.co.z) < 0.01:  # Edge vertices
            if v.co.x != 0 or v.co.y != 0:
                angle = (Vector((v.co.x, v.co.y))).angle_signed(Vector((1, 0)))
            else:
                angle = 0
            v.co.x += 0.02 * sin(12 * angle)
            v.co.y += 0.02 * sin(12 * angle)
    bmesh.update_edit_mesh(lettuce.data)
    bpy.ops.object.mode_set(mode='OBJECT')
    layers.append(("lettuce", lettuce, 0.26))

    # Tomato slice
    bpy.ops.mesh.primitive_cylinder_add(radius=0.4, depth=0.04, location=(0, 0, 0.29))
    tomato = bpy.context.active_object
    tomato.name = "burger_tomato"
    tomato.data.name = "burger_tomato"
    tomato.data.materials.append(mats["tomato"])
    layers.append(("tomato", tomato, 0.29))

    # Bacon strips (3)
    bacon_parts = []
    for i in range(3):
        angle = (i - 1) * 0.5
        bpy.ops.mesh.primitive_cube_add(size=0.08, location=(0.15 * sin(angle), 0, 0.32))
        bacon = bpy.context.active_object
        bacon.name = f"burger_bacon_{i}"
        bacon.scale = (2.5, 0.4, 1.0)
        bacon.rotation_euler = (0, 0, angle)
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        bacon.data.materials.append(mats["bacon"])
        bacon_parts.append(bacon)

    bpy.context.view_layer.objects.active = bacon_parts[0]
    for b in bacon_parts:
        b.select_set(True)
    bpy.ops.object.join()
    bacon = bpy.context.active_object
    bacon.name = "burger_bacon"
    layers.append(("bacon", bacon, 0.32))

    # Top bun (domed)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.45, segments=16, ring_count=10, location=(0, 0, 0.45))
    bun_top = bpy.context.active_object
    bun_top.name = "burger_bun_top"
    bun_top.data.name = "burger_bun_top"
    bun_top.scale = (1.0, 1.0, 0.5)
    bpy.ops.object.transform_apply(scale=True)
    # Cut bottom half
    bpy.ops.object.mode_set(mode='EDIT')
    bm = bmesh.from_edit_mesh(bun_top.data)
    bm.verts.ensure_lookup_table()
    for v in bm.verts:
        if v.co.z < 0:
            v.co.z = 0
    bmesh.update_edit_mesh(bun_top.data)
    bpy.ops.object.mode_set(mode='OBJECT')
    bun_top.location = (0, 0, 0.45)
    bpy.ops.object.transform_apply(location=True)
    bun_top.data.materials.append(mats["bun"])
    # Sesame seeds
    import random
    random.seed(123)
    for _ in range(30):
        theta = random.uniform(0, 2 * pi)
        phi = random.uniform(0, pi * 0.45)
        r = 0.43
        x = r * sin(phi) * cos(theta)
        y = r * sin(phi) * sin(theta)
        z = r * cos(phi) + 0.45
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.008, segments=5, ring_count=4, location=(x, y, z))
        seed = bpy.context.active_object
        seed.name = f"burger_sesame_{_}"
        seed.data.materials.append(mats["gold"])
        bpy.context.view_layer.objects.active = bun_top
        bun_top.select_set(True)
        seed.select_set(True)
        bpy.ops.object.join()
    layers.append(("bun_top", bun_top, 0.45))

    # ─── ACCESSORIES ───
    # Aviator sunglasses
    bpy.ops.mesh.primitive_torus_add(align='WORLD', major_radius=0.09, minor_radius=0.006)
    glass_left = bpy.context.active_object
    glass_left.name = "burger_glasses_left"
    glass_left.location = (-0.13, 0.1, 0.35)
    glass_left.data.materials.append(mats["glass"])

    bpy.ops.mesh.primitive_torus_add(align='WORLD', major_radius=0.09, minor_radius=0.006)
    glass_right = bpy.context.active_object
    glass_right.name = "burger_glasses_right"
    glass_right.location = (0.13, 0.1, 0.35)
    glass_right.data.materials.append(mats["glass"])

    # Bridge
    bpy.ops.mesh.primitive_cylinder_add(radius=0.004, depth=0.26, location=(0, 0.1, 0.35))
    bridge = bpy.context.active_object
    bridge.name = "burger_glasses_bridge"
    bridge.rotation_euler = (0, radians(90), 0)
    bridge.data.materials.append(mats["metal"])

    # Temples
    for x in [-0.22, 0.22]:
        bpy.ops.mesh.primitive_cylinder_add(radius=0.0035, depth=0.12, location=(x, 0.1, 0.35))
        temple = bpy.context.active_object
        temple.rotation_euler = (0, radians(90), 0)
        temple.data.materials.append(mats["metal"])
        bpy.context.view_layer.objects.active = glass_left
        glass_left.select_set(True)
        temple.select_set(True)
        bpy.ops.object.join()

    bpy.context.view_layer.objects.active = glass_left
    glass_left.select_set(True)
    glass_right.select_set(True)
    bridge.select_set(True)
    bpy.ops.object.join()
    glasses = bpy.context.active_object
    glasses.name = "burger_aviators"
    collections["Accessories"].objects.link(glasses)
    if glasses.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(glasses)

    # Gold chain
    chain_parts = []
    for i in range(12):
        angle = i * 2 * pi / 12
        bpy.ops.mesh.primitive_torus_add(align='WORLD', major_radius=0.02, minor_radius=0.004)
        link = bpy.context.active_object
        link.name = f"burger_chain_link_{i}"
        link.location = (0.18 * cos(angle), 0.18 * sin(angle), 0.25)
        link.rotation_euler = (radians(90), 0, angle)
        link.data.materials.append(mats["metal"])
        chain_parts.append(link)

    bpy.context.view_layer.objects.active = chain_parts[0]
    for c in chain_parts:
        c.select_set(True)
    bpy.ops.object.join()
    chain = bpy.context.active_object
    chain.name = "burger_gold_chain"
    collections["Accessories"].objects.link(chain)
    if chain.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(chain)

    # ─── JOIN ALL LAYERS ───
    all_geo = [l[1] for l in layers]
    bpy.context.view_layer.objects.active = all_geo[0]
    for obj in all_geo:
        obj.select_set(True)
    bpy.ops.object.join()
    burger = bpy.context.active_object
    burger.name = "golden_burger_v1"
    burger.data.name = "golden_burger_v1"
    collections["Geometry"].objects.link(burger)
    if burger.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(burger)

    # ─── UV UNWRAP ───
    bpy.context.view_layer.objects.active = burger
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(66), island_margin=0.015)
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

    lod1 = create_lod(burger, "golden_burger_LOD1_v1", 0.5, "Geometry_LOD1")
    lod2 = create_lod(lod1, "golden_burger_LOD2_v1", 0.5, "Geometry_LOD2")

    # ─── FACIAL RIG ───
    bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
    armature = bpy.context.active_object
    armature.name = "arm_golden_burger_face_v1"
    armature.data.name = "arm_golden_burger_face_v1"
    collections["Rig"].objects.link(armature)
    if armature.name in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.unlink(armature)
    armature["rig_type"] = "food_face_v1"

    bpy.ops.armature.select_all(action='SELECT')
    bpy.ops.armature.delete()

    bones_data = [
        ("root", (0, 0, 0), (0, 0, 0.1), None),
        ("face", (0, 0, 0.1), (0, 0, 0.4), "root"),
        ("eye_L", (-0.12, 0.15, 0.4), (0, 0, 0.05), "face"),
        ("eye_R", (0.12, 0.15, 0.4), (0, 0, 0.05), "face"),
        ("mouth", (0, -0.1, 0.3), (0, 0, 0.08), "face"),
        ("brow", (0, 0.12, 0.45), (0, 0, 0.1), "face"),
    ]

    for bname, head, tail_offset, parent_name in bones_data:
        bone = armature.data.edit_bones.new(bname)
        bone.head = Vector(head)
        bone.tail = Vector(head) + Vector(tail_offset)
        if parent_name:
            bone.parent = armature.data.edit_bones[parent_name]
            bone.use_connect = False

    bpy.ops.object.mode_set(mode='OBJECT')

    # Parent
    bpy.context.view_layer.objects.active = armature
    burger.select_set(True)
    armature.select_set(True)
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')

    # Vertex groups
    for bname, _, _, _ in bones_data:
        if bname not in [vg.name for vg in burger.vertex_groups]:
            burger.vertex_groups.new(name=bname)

    # Parent accessories to armature (object-level, will follow face bone via vertex groups)
    for acc_name in ["burger_aviators", "burger_gold_chain"]:
        acc = bpy.data.objects.get(acc_name)
        if acc:
            bpy.context.view_layer.objects.active = armature
            acc.select_set(True)
            armature.select_set(True)
            bpy.ops.object.parent_set(type='OBJECT', keep_transform=True)

    # ─── STACKPOINTS ───
    stack_points = [
        ("StackPoint_Top", (0, 0, 0.58)),
        ("StackPoint_Bottom", (0, 0, -0.08)),
        ("StackPoint_Side_L", (-0.48, 0, 0.2)),
        ("StackPoint_Side_R", (0.48, 0, 0.2)),
        ("StackPoint_Front", (0, 0.45, 0.2)),
        ("StackPoint_Back", (0, -0.45, 0.2)),
    ]

    for name, loc in stack_points:
        sp = bpy.data.objects.new(name, None)
        sp.empty_display_type = 'SPHERE'
        sp.empty_display_size = 0.04
        sp.location = loc
        collections["StackPoints"].objects.link(sp)

    # ─── ANIMATIONS ───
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
            # Breathing + glasses glint
            for bname in ["face", "mouth", "brow"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("location", frame=fstart)
                    bone.location.z += 0.004
                    bone.keyframe_insert("location", frame=fstart + frames // 2)
                    bone.location.z -= 0.008
                    bone.keyframe_insert("location", frame=fend)

        elif aname == "wobble":
            # Burger wobble (layers shift)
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
            # Jump + spin + confetti (VFX would be separate)
            root = armature.pose.bones.get("root")
            if root:
                root.keyframe_insert("location", frame=fstart)
                root.location.z = 0.2
                root.keyframe_insert("location", frame=fstart + 15)
                root.location.z = 0
                root.keyframe_insert("location", frame=fstart + 30)
                root.keyframe_insert("rotation_euler", frame=fstart)
                root.rotation_euler.z = radians(720)
                root.keyframe_insert("rotation_euler", frame=fend)

        elif aname == "react_drop":
            # Squash (layers compress)
            face = armature.pose.bones.get("face")
            if face:
                face.keyframe_insert("scale", frame=fstart)
                face.scale = (1.2, 1.2, 0.5)
                face.keyframe_insert("scale", frame=fstart + 5)
                face.scale = (1.0, 1.0, 1.0)
                face.keyframe_insert("scale", frame=fend)

        elif aname == "react_mutation":
            # Golden pulse
            for bname in ["root", "face", "eye_L", "eye_R"]:
                bone = armature.pose.bones.get(bname)
                if bone:
                    bone.keyframe_insert("scale", frame=fstart)
                    bone.scale = (1.15, 1.15, 1.15)
                    bone.keyframe_insert("scale", frame=fstart + 10)
                    bone.scale = (1.0, 1.0, 1.0)
                    bone.keyframe_insert("scale", frame=fend)

        # Interpolation (safe for Blender 5.x)
        try:
            for fcu in action.fcurves:
                for kf in fcu.keyframe_points:
                    kf.interpolation = 'BEZIER'
        except AttributeError:
            pass

    # ─── REFERENCE CAMERA ───
    cam = bpy.data.objects.new("Camera_Reference", bpy.data.cameras.new("Camera_Reference"))
    cam.location = (1.5, -1.5, 1.0)
    cam.rotation_euler = (radians(50), 0, radians(45))
    collections["Cameras"].objects.link(cam)

    # ─── METADATA ───
    burger["asset_category"] = "foods"
    burger["asset_subcategory"] = "special"
    burger["asset_rarity"] = "legendary"
    burger["asset_name"] = "Golden Burger"
    burger["template_version"] = 1
    burger["stack_point_count"] = 6
    burger["has_accessories"] = True
    burger["accessory_list"] = ["burger_aviators", "burger_gold_chain"]

    armature["asset_category"] = "foods"
    armature["rig_type"] = "food_face_v1"
    armature["bone_count"] = 6

    # ─── SAVE ───
    output_path = os.path.abspath(output_path)
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=output_path)
    print(f"Saved golden burger prototype: {output_path}")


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

    create_golden_burger_in_blender(parsed.output)