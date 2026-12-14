#!/usr/bin/env python3
"""
create_prop_template.py — Generate prop_template.blend for modular environment props

Usage:
    python create_prop_template.py --output assets/blender/templates/prop_template.blend
    blender --background --python create_prop_template.py -- --output assets/blender/templates/prop_template.blend

Template includes:
    - Modular Gondola system (base, shelf, corner, endcap, signage)
    - Cart system (basket, wheels, handle)
    - Pedestal system (base, column, top)
    - Material template (PBR with tiling support)
    - LOD meshes (LOD0, LOD1, LOD2)
    - Collision meshes (simple convex)
    - Collections organized for streaming
    - Custom properties for metadata
"""

import argparse
import sys
import os

def create_prop_template_in_blender(output_path: str):
    import bpy
    import bmesh
    from mathutils import Vector, Euler, Matrix
    from math import radians

    # Clear scene
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()

    # Set units
    bpy.context.scene.unit_settings.system = 'METRIC'
    bpy.context.scene.unit_settings.scale_length = 0.01

    # ─── Create Collections ───
    collections = {
        "Geometry_LOD0": bpy.data.collections.new("Geometry_LOD0"),
        "Geometry_LOD1": bpy.data.collections.new("Geometry_LOD1"),
        "Geometry_LOD2": bpy.data.collections.new("Geometry_LOD2"),
        "Collision": bpy.data.collections.new("Collision"),
        "Reference": bpy.data.collections.new("Reference"),
    }
    for col in collections.values():
        bpy.context.scene.collection.children.link(col)

    # ─── Material Template (Tiling PBR) ───
    mat = bpy.data.materials.new(name="mat_prop_template_v1")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (400, 0)

    principled = nodes.new('ShaderNodeBsdfPrincipled')
    principled.location = (0, 0)
    principled.inputs['Base Color'].default_value = (0.6, 0.55, 0.5, 1.0)  # Wood tone
    principled.inputs['Metallic'].default_value = 0.0
    principled.inputs['Roughness'].default_value = 0.7
    # Specular removed in Blender 5.x - use IOR instead
    if 'IOR' in principled.inputs:
        principled.inputs['IOR'].default_value = 1.45

    # Tiling setup
    tex_coord = nodes.new('ShaderNodeTexCoord')
    tex_coord.location = (-600, 0)

    mapping = nodes.new('ShaderNodeMapping')
    mapping.location = (-400, 0)
    mapping.inputs['Scale'].default_value = (4.0, 4.0, 4.0)  # Tile 4x

    base_tex = nodes.new('ShaderNodeTexImage')
    base_tex.location = (-200, 200)
    base_tex.label = "BaseColor"
    base_tex.image = bpy.data.images.new("tex_prop_basecolor_v1", 1024, 1024)
    base_tex.extension = 'REPEAT'

    normal_tex = nodes.new('ShaderNodeTexImage')
    normal_tex.location = (-200, 0)
    normal_tex.label = "Normal"
    normal_tex.image = bpy.data.images.new("tex_prop_normal_v1", 1024, 1024)
    normal_tex.image.colorspace_settings.name = 'Non-Color'
    normal_tex.extension = 'REPEAT'

    normal_map = nodes.new('ShaderNodeNormalMap')
    normal_map.location = (0, -200)

    orm_tex = nodes.new('ShaderNodeTexImage')
    orm_tex.location = (-200, -200)
    orm_tex.label = "ORM"
    orm_tex.image = bpy.data.images.new("tex_prop_orm_v1", 1024, 1024)
    orm_tex.image.colorspace_settings.name = 'Non-Color'
    orm_tex.extension = 'REPEAT'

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

    # ─── Helper Functions ───
    def create_cube(name, size, location, rotation=(0,0,0), collection="Geometry_LOD0"):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
        obj = bpy.context.active_object
        obj.name = name
        obj.data.name = name
        obj.scale = size
        obj.rotation_euler = rotation
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        collections[collection].objects.link(obj)
        if obj.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(obj)
        return obj

    def create_cylinder(name, radius, depth, location, rotation=(0,0,0), collection="Geometry_LOD0"):
        bpy.ops.mesh.primitive_cylinder_add(radius=radius, depth=depth, location=location)
        obj = bpy.context.active_object
        obj.name = name
        obj.data.name = name
        obj.rotation_euler = rotation
        bpy.ops.object.transform_apply(rotation=True)
        collections[collection].objects.link(obj)
        if obj.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(obj)
        return obj

    def assign_material(obj):
        if obj.data.materials:
            obj.data.materials[0] = mat
        else:
            obj.data.materials.append(mat)

    def uv_unwrap(obj):
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.smart_project(angle_limit=radians(66), island_margin=0.01)
        bpy.ops.object.mode_set(mode='OBJECT')

    # ─── GONDOLA SYSTEM ───
    # Base module (1m x 0.6m x 1.4m)
    gondola_base = create_cube("gondola_base_v1", (0.5, 0.3, 0.7), (0, 0, 0.7))
    assign_material(gondola_base)
    uv_unwrap(gondola_base)

    # Vertical posts (4 corners)
    for i, (x, y) in enumerate([(-0.45, -0.25), (0.45, -0.25), (-0.45, 0.25), (0.45, 0.25)]):
        post = create_cylinder(f"gondola_post_{i}_v1", 0.03, 1.4, (x, y, 0.7))
        assign_material(post)
        uv_unwrap(post)

    # Shelves (3 levels)
    for level, z in enumerate([0.4, 0.8, 1.2]):
        shelf = create_cube(f"gondola_shelf_{level}_v1", (0.45, 0.25, 0.02), (0, 0, z))
        assign_material(shelf)
        uv_unwrap(shelf)

    # Back panel
    back = create_cube("gondola_back_v1", (0.48, 0.01, 1.3), (0, -0.26, 0.7))
    assign_material(back)
    uv_unwrap(back)

    # Gondola Corner (90 degree)
    corner_base = create_cube("gondola_corner_base_v1", (0.35, 0.35, 0.7), (0, 0, 0.7))
    assign_material(corner_base)
    uv_unwrap(corner_base)

    for i, (x, y) in enumerate([(-0.3, -0.3), (0.3, -0.3), (-0.3, 0.3), (0.3, 0.3)]):
        post = create_cylinder(f"gondola_corner_post_{i}_v1", 0.03, 1.4, (x, y, 0.7))
        assign_material(post)
        uv_unwrap(post)

    for level, z in enumerate([0.4, 0.8, 1.2]):
        shelf = create_cube(f"gondola_corner_shelf_{level}_v1", (0.3, 0.3, 0.02), (0, 0, z))
        assign_material(shelf)
        uv_unwrap(shelf)

    # Gondola Endcap
    endcap = create_cube("gondola_endcap_v1", (0.5, 0.15, 1.4), (0, 0, 0.7))
    assign_material(endcap)
    uv_unwrap(endcap)

    for i, (x, y) in enumerate([(-0.45, 0), (0.45, 0)]):
        post = create_cylinder(f"gondola_endcap_post_{i}_v1", 0.03, 1.4, (x, y, 0.7))
        assign_material(post)
        uv_unwrap(post)

    for level, z in enumerate([0.4, 0.8, 1.2]):
        shelf = create_cube(f"gondola_endcap_shelf_{level}_v1", (0.45, 0.1, 0.02), (0, 0, z))
        assign_material(shelf)
        uv_unwrap(shelf)

    # Signage (top banner)
    sign = create_cube("gondola_sign_v1", (0.5, 0.01, 0.3), (0, 0, 1.55))
    sign.data.materials.append(mat)
    uv_unwrap(sign)

    # ─── SHOPPING CART ───
    # Basket
    cart_basket = create_cube("cart_basket_v1", (0.4, 0.3, 0.35), (0, 0, 0.4))
    assign_material(cart_basket)
    uv_unwrap(cart_basket)

    # Wheels (4)
    for i, (x, y) in enumerate([(-0.3, -0.25), (0.3, -0.25), (-0.3, 0.25), (0.3, 0.25)]):
        wheel = create_cylinder(f"cart_wheel_{i}_v1", 0.08, 0.06, (x, y, 0.08), (radians(90), 0, 0))
        assign_material(wheel)
        uv_unwrap(wheel)

    # Handle
    handle = create_cylinder("cart_handle_v1", 0.02, 0.6, (0, -0.35, 0.75), (0, radians(90), 0))
    assign_material(handle)
    uv_unwrap(handle)

    # ─── PEDESTAL SYSTEM ───
    # Base
    ped_base = create_cylinder("pedestal_base_v1", 0.4, 0.1, (0, 0, 0.05))
    assign_material(ped_base)
    uv_unwrap(ped_base)

    # Column
    ped_column = create_cylinder("pedestal_column_v1", 0.15, 1.0, (0, 0, 0.6))
    assign_material(ped_column)
    uv_unwrap(ped_column)

    # Top (display surface)
    ped_top = create_cylinder("pedestal_top_v1", 0.35, 0.05, (0, 0, 1.125))
    assign_material(ped_top)
    uv_unwrap(ped_top)

    # ─── LOD GENERATION ───
    # LOD1: ~50% triangles (remove detail, simplify)
    lod1_objects = []
    for obj in list(collections["Geometry_LOD0"].objects):
        if obj.type == 'MESH':
            # Duplicate
            bpy.context.view_layer.objects.active = obj
            obj.select_set(True)
            bpy.ops.object.duplicate(linked=False)
            lod1 = bpy.context.active_object
            lod1.name = obj.name.replace("_v1", "_LOD1_v1")
            lod1.data.name = lod1.name
            collections["Geometry_LOD1"].objects.link(lod1)
            if lod1.name in bpy.context.scene.collection.objects:
                bpy.context.scene.collection.objects.unlink(lod1)
            obj.select_set(False)

            # Decimate
            dec = lod1.modifiers.new(name="Decimate_LOD1", type='DECIMATE')
            dec.ratio = 0.5
            dec.use_collapse_triangulate = True
            bpy.context.view_layer.objects.active = lod1
            bpy.ops.object.modifier_apply(modifier="Decimate_LOD1")

            lod1_objects.append(lod1)

    # LOD2: ~25% triangles (very simple boxes)
    for obj in lod1_objects:
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.duplicate(linked=False)
        lod2 = bpy.context.active_object
        lod2.name = obj.name.replace("_LOD1_", "_LOD2_")
        lod2.data.name = lod2.name
        collections["Geometry_LOD2"].objects.link(lod2)
        if lod2.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(lod2)
        obj.select_set(False)

        dec = lod2.modifiers.new(name="Decimate_LOD2", type='DECIMATE')
        dec.ratio = 0.5
        dec.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = lod2
        bpy.ops.object.modifier_apply(modifier="Decimate_LOD2")

    # ─── COLLISION MESHES ───
    # Simple convex hulls for each major piece
    collision_names = {
        "gondola_base_v1": "col_gondola_base",
        "gondola_corner_base_v1": "col_gondola_corner",
        "gondola_endcap_v1": "col_gondola_endcap",
        "cart_basket_v1": "col_cart",
        "pedestal_base_v1": "col_pedestal_base",
        "pedestal_column_v1": "col_pedestal_column",
    }

    for src_name, col_name in collision_names.items():
        src = bpy.data.objects.get(src_name)
        if src:
            bpy.context.view_layer.objects.active = src
            src.select_set(True)
            bpy.ops.object.duplicate(linked=False)
            col = bpy.context.active_object
            col.name = col_name
            col.data.name = col_name
            collections["Collision"].objects.link(col)
            if col.name in bpy.context.scene.collection.objects:
                bpy.context.scene.collection.objects.unlink(col)
            src.select_set(False)

            # Simplify to convex hull
            bpy.context.view_layer.objects.active = col
            bpy.ops.object.mode_set(mode='EDIT')
            bpy.ops.mesh.select_all(action='SELECT')
            bpy.ops.mesh.convex_hull()
            bpy.ops.object.mode_set(mode='OBJECT')

            # Remove material
            col.data.materials.clear()

    # ─── Reference Camera ───
    cam = bpy.data.objects.new("Camera_Reference", bpy.data.cameras.new("Camera_Reference"))
    cam.location = (3.0, -3.0, 2.0)
    cam.rotation_euler = (radians(50), 0, radians(45))
    collections["Reference"].objects.link(cam)

    # ─── Custom Properties ───
    for obj in collections["Geometry_LOD0"].objects:
        obj["asset_category"] = "props"
        obj["template_version"] = 1
        obj["lod"] = "0"

    for obj in collections["Geometry_LOD1"].objects:
        obj["lod"] = "1"

    for obj in collections["Geometry_LOD2"].objects:
        obj["lod"] = "2"

    for obj in collections["Collision"].objects:
        obj["collision"] = True

    # ─── Save ───
    output_path = os.path.abspath(output_path)
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=output_path)
    print(f"Saved prop template: {output_path}")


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

    create_prop_template_in_blender(parsed.output)