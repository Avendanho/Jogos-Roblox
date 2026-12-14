#!/usr/bin/env python3
"""
create_prototype_gondola.py — Build Modular Gondola (prop) prototype

Usage:
    blender --background --python create_prototype_gondola.py -- --output assets/blender/props/supermarket/gondola.blend

Features:
    - Modular pieces: base, shelf (3 heights), back panel, corner, endcap, signage
    - LOD0, LOD1, LOD2 for each piece
    - Collision meshes (simple convex)
    - Tiling PBR materials (wood, metal, glass)
    - Snap points for modular assembly
    - Proper scaling (1m base module)
"""

import argparse
import sys
import os

def create_gondola_in_blender(output_path: str):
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
        "Geometry_LOD0": bpy.data.collections.new("Geometry_LOD0"),
        "Geometry_LOD1": bpy.data.collections.new("Geometry_LOD1"),
        "Geometry_LOD2": bpy.data.collections.new("Geometry_LOD2"),
        "Collision": bpy.data.collections.new("Collision"),
        "SnapPoints": bpy.data.collections.new("SnapPoints"),
        "Cameras": bpy.data.collections.new("Cameras"),
    }
    for col in collections.values():
        bpy.context.scene.collection.children.link(col)

    # ─── MATERIALS ───
    def create_wood_mat():
        mat = bpy.data.materials.new(name="mat_gondola_wood_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.45, 0.3, 0.2, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.7
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45

        # Tiling setup
        tex_coord = nodes.new('ShaderNodeTexCoord')
        tex_coord.location = (-600, 0)
        mapping = nodes.new('ShaderNodeMapping')
        mapping.location = (-400, 0)
        mapping.inputs['Scale'].default_value = (2.0, 2.0, 2.0)

        base_tex = nodes.new('ShaderNodeTexImage')
        base_tex.location = (-200, 200)
        base_tex.label = "BaseColor"
        base_tex.image = bpy.data.images.new("tex_gondola_wood_basecolor_v1", 1024, 1024)
        base_tex.extension = 'REPEAT'

        normal_tex = nodes.new('ShaderNodeTexImage')
        normal_tex.location = (-200, 0)
        normal_tex.label = "Normal"
        normal_tex.image = bpy.data.images.new("tex_gondola_wood_normal_v1", 1024, 1024)
        normal_tex.image.colorspace_settings.name = 'Non-Color'
        normal_tex.extension = 'REPEAT'

        normal_map = nodes.new('ShaderNodeNormalMap')
        normal_map.location = (0, -200)

        orm_tex = nodes.new('ShaderNodeTexImage')
        orm_tex.location = (-200, -200)
        orm_tex.label = "ORM"
        orm_tex.image = bpy.data.images.new("tex_gondola_wood_orm_v1", 1024, 1024)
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
        # Blue channel (Specular) not used in Blender 5.x Principled BSDF
        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_metal_mat():
        mat = bpy.data.materials.new(name="mat_gondola_metal_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.55, 0.55, 0.58, 1.0)
        principled.inputs['Metallic'].default_value = 0.85
        principled.inputs['Roughness'].default_value = 0.25
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_glass_mat():
        mat = bpy.data.materials.new(name="mat_gondola_glass_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.9, 0.95, 1.0, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.05
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.5
        principled.inputs['Transmission Weight'].default_value = 0.95
        principled.inputs['IOR'].default_value = 1.5

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    def create_sign_mat():
        mat = bpy.data.materials.new(name="mat_gondola_sign_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (400, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.95, 0.95, 0.9, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.4
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45
        principled.inputs['Emission Strength'].default_value = 0.5
        principled.inputs['Emission Color'].default_value = (1.0, 0.95, 0.8, 1.0)

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    mats = {
        "wood": create_wood_mat(),
        "metal": create_metal_mat(),
        "glass": create_glass_mat(),
        "sign": create_sign_mat(),
    }

    # ─── HELPER FUNCTIONS ───
    def safe_unlink(obj):
        """Safely unlink object from scene collection if present"""
        if obj.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(obj)

    def create_cube(name, size, location, rotation=(0,0,0), material="wood", collection="Geometry_LOD0"):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
        obj = bpy.context.active_object
        obj.name = name
        obj.data.name = name
        obj.scale = size
        obj.rotation_euler = rotation
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        obj.data.materials.append(mats[material])
        collections[collection].objects.link(obj)
        safe_unlink(obj)
        return obj

    def create_cylinder(name, radius, depth, location, rotation=(0,0,0), material="metal", collection="Geometry_LOD0"):
        bpy.ops.mesh.primitive_cylinder_add(radius=radius, depth=depth, location=location)
        obj = bpy.context.active_object
        obj.name = name
        obj.data.name = name
        obj.rotation_euler = rotation
        bpy.ops.object.transform_apply(rotation=True)
        obj.data.materials.append(mats[material])
        collections[collection].objects.link(obj)
        safe_unlink(obj)
        return obj

    def uv_unwrap(obj):
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.smart_project(angle_limit=radians(66), island_margin=0.01)
        bpy.ops.object.mode_set(mode='OBJECT')

    def create_lod(source, name, ratio, collection):
        bpy.context.view_layer.objects.active = source
        source.select_set(True)
        bpy.ops.object.duplicate(linked=False)
        lod = bpy.context.active_object
        lod.name = name
        lod.data.name = name
        collections[collection].objects.link(lod)
        safe_unlink(lod)
        source.select_set(False)

        dec = lod.modifiers.new(name="Decimate", type='DECIMATE')
        dec.ratio = ratio
        dec.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = lod
        bpy.ops.object.modifier_apply(modifier="Decimate")
        return lod

    def create_collision(source, name):
        bpy.context.view_layer.objects.active = source
        source.select_set(True)
        bpy.ops.object.duplicate(linked=False)
        col = bpy.context.active_object
        col.name = name
        col.data.name = name
        collections["Collision"].objects.link(col)
        safe_unlink(col)
        source.select_set(False)

        bpy.context.view_layer.objects.active = col
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.convex_hull()
        bpy.ops.object.mode_set(mode='OBJECT')
        col.data.materials.clear()
        return col

    def create_snap_point(name, location, normal=(0,0,1), point_type="shelf"):
        """Create snap point for modular assembly"""
        sp = bpy.data.objects.new(name, None)
        sp.empty_display_type = 'ARROWS'
        sp.empty_display_size = 0.1
        sp.location = location
        # Orient to normal
        if normal != (0, 0, 1):
            sp.rotation_euler = Vector(normal).to_track_quat('Z', 'Y').to_euler()
        sp["snap_type"] = point_type
        sp["snap_priority"] = 1
        collections["SnapPoints"].objects.link(sp)
        return sp

    # ─── GONDOLA BASE MODULE (1m x 0.6m x 1.4m) ───
    # Base shelf (bottom)
    base = create_cube("gondola_base_v1", (0.5, 0.3, 0.05), (0, 0, 0.025), material="wood")
    uv_unwrap(base)

    # Vertical posts (4 corners, metal)
    post_positions = [(-0.45, -0.25), (0.45, -0.25), (-0.45, 0.25), (0.45, 0.25)]
    for i, (x, y) in enumerate(post_positions):
        post = create_cylinder(f"gondola_post_{i}_v1", 0.025, 1.4, (x, y, 0.7), material="metal")
        uv_unwrap(post)

    # Shelves (3 levels at 0.4, 0.8, 1.2m)
    shelf_levels = [0.4, 0.8, 1.2]
    for level, z in enumerate(shelf_levels):
        shelf = create_cube(f"gondola_shelf_{level}_v1", (0.45, 0.25, 0.025), (0, 0, z), material="wood")
        uv_unwrap(shelf)
        # Shelf supports (metal brackets)
        for x in [-0.4, 0.4]:
            bracket = create_cube(f"gondola_bracket_{level}_{'L' if x < 0 else 'R'}_v1",
                                  (0.03, 0.25, 0.02), (x, 0, z - 0.02), material="metal")
            uv_unwrap(bracket)

    # Back panel (wood)
    back = create_cube("gondola_back_v1", (0.48, 0.015, 1.3), (0, -0.2575, 0.7), material="wood")
    uv_unwrap(back)

    # Top cap
    top = create_cube("gondola_top_v1", (0.5, 0.3, 0.05), (0, 0, 1.425), material="wood")
    uv_unwrap(top)

    # ─── GONDOLA CORNER (90 degree, 0.6m x 0.6m) ───
    corner_base = create_cube("gondola_corner_base_v1", (0.3, 0.3, 0.05), (0, 0, 0.025), material="wood")
    uv_unwrap(corner_base)

    corner_posts = [(-0.25, -0.25), (0.25, -0.25), (-0.25, 0.25), (0.25, 0.25)]
    for i, (x, y) in enumerate(corner_posts):
        post = create_cylinder(f"gondola_corner_post_{i}_v1", 0.025, 1.4, (x, y, 0.7), material="metal")
        uv_unwrap(post)

    for level, z in enumerate(shelf_levels):
        shelf = create_cube(f"gondola_corner_shelf_{level}_v1", (0.25, 0.25, 0.025), (0, 0, z), material="wood")
        uv_unwrap(shelf)

    corner_back1 = create_cube("gondola_corner_back1_v1", (0.28, 0.015, 1.3), (0, -0.2575, 0.7), material="wood")
    uv_unwrap(corner_back1)
    corner_back2 = create_cube("gondola_corner_back2_v1", (0.015, 0.28, 1.3), (-0.2575, 0, 0.7), material="wood")
    uv_unwrap(corner_back2)

    corner_top = create_cube("gondola_corner_top_v1", (0.3, 0.3, 0.05), (0, 0, 1.425), material="wood")
    uv_unwrap(corner_top)

    # ─── GONDOLA ENDCAP (1m x 0.3m) ───
    endcap_base = create_cube("gondola_endcap_base_v1", (0.5, 0.15, 0.05), (0, 0, 0.025), material="wood")
    uv_unwrap(endcap_base)

    endcap_posts = [(-0.45, 0), (0.45, 0)]
    for i, (x, y) in enumerate(endcap_posts):
        post = create_cylinder(f"gondola_endcap_post_{i}_v1", 0.025, 1.4, (x, y, 0.7), material="metal")
        uv_unwrap(post)

    for level, z in enumerate(shelf_levels):
        shelf = create_cube(f"gondola_endcap_shelf_{level}_v1", (0.45, 0.1, 0.025), (0, 0, z), material="wood")
        uv_unwrap(shelf)

    endcap_back = create_cube("gondola_endcap_back_v1", (0.48, 0.015, 1.3), (0, -0.1575, 0.7), material="wood")
    uv_unwrap(endcap_back)

    endcap_top = create_cube("gondola_endcap_top_v1", (0.5, 0.15, 0.05), (0, 0, 1.425), material="wood")
    uv_unwrap(endcap_top)

    # ─── SIGNAGE ───
    # Top banner (illuminated)
    sign = create_cube("gondola_sign_v1", (0.5, 0.01, 0.3), (0, 0.31, 1.55), material="sign")
    uv_unwrap(sign)

    # Side sign (vertical)
    side_sign = create_cube("gondola_side_sign_v1", (0.01, 0.25, 0.8), (0.51, 0, 0.9), material="sign")
    uv_unwrap(side_sign)

    # Price tag holder (on shelf front)
    for z in shelf_levels:
        tag = create_cube(f"gondola_tag_holder_{z}_v1", (0.3, 0.005, 0.05), (0, 0.255, z + 0.03), material="metal")
        uv_unwrap(tag)

    # ─── JOIN BASE MODULE FOR LODs ───
    base_objects = [obj for obj in collections["Geometry_LOD0"].objects if not obj.name.startswith("gondola_corner") and not obj.name.startswith("gondola_endcap") and not obj.name.startswith("gondola_sign") and not obj.name.startswith("gondola_side_sign") and not obj.name.startswith("gondola_tag")]

    bpy.context.view_layer.objects.active = base_objects[0]
    for obj in base_objects:
        obj.select_set(True)
    bpy.ops.object.join()
    gondola_base_module = bpy.context.active_object
    gondola_base_module.name = "gondola_module_base_v1"
    gondola_base_module.data.name = "gondola_module_base_v1"
    safe_unlink(gondola_base_module)

    # ─── LODs FOR BASE MODULE ───
    lod1_base = create_lod(gondola_base_module, "gondola_module_base_LOD1_v1", 0.5, "Geometry_LOD1")
    lod2_base = create_lod(lod1_base, "gondola_module_base_LOD2_v1", 0.5, "Geometry_LOD2")

    # LODs for corner
    corner_objects = [obj for obj in collections["Geometry_LOD0"].objects if obj.name.startswith("gondola_corner")]
    if corner_objects:
        bpy.context.view_layer.objects.active = corner_objects[0]
        for obj in corner_objects:
            obj.select_set(True)
        bpy.ops.object.join()
        gondola_corner = bpy.context.active_object
        gondola_corner.name = "gondola_module_corner_v1"
        gondola_corner.data.name = "gondola_module_corner_v1"
        safe_unlink(gondola_corner)

        lod1_corner = create_lod(gondola_corner, "gondola_module_corner_LOD1_v1", 0.5, "Geometry_LOD1")
        lod2_corner = create_lod(lod1_corner, "gondola_module_corner_LOD2_v1", 0.5, "Geometry_LOD2")

    # LODs for endcap
    endcap_objects = [obj for obj in collections["Geometry_LOD0"].objects if obj.name.startswith("gondola_endcap")]
    if endcap_objects:
        bpy.context.view_layer.objects.active = endcap_objects[0]
        for obj in endcap_objects:
            obj.select_set(True)
        bpy.ops.object.join()
        gondola_endcap = bpy.context.active_object
        gondola_endcap.name = "gondola_module_endcap_v1"
        gondola_endcap.data.name = "gondola_module_endcap_v1"
        safe_unlink(gondola_endcap)

        lod1_endcap = create_lod(gondola_endcap, "gondola_module_endcap_LOD1_v1", 0.5, "Geometry_LOD1")
        lod2_endcap = create_lod(lod1_endcap, "gondola_module_endcap_LOD2_v1", 0.5, "Geometry_LOD2")

    # ─── COLLISION MESHES ───
    # Base module collision
    create_collision(gondola_base_module, "col_gondola_base_module")

    if 'gondola_corner' in locals():
        create_collision(gondola_corner, "col_gondola_corner")

    if 'gondola_endcap' in locals():
        create_collision(gondola_endcap, "col_gondola_endcap")

    # ─── SNAP POINTS ───
    # Base module snap points
    # Top (for stacking another module vertically - not typical but possible)
    create_snap_point("Snap_Top", (0, 0, 1.45), (0, 0, 1), "vertical")
    create_snap_point("Snap_Bottom", (0, 0, -0.05), (0, 0, -1), "vertical")

    # Sides (for connecting modules horizontally)
    create_snap_point("Snap_Side_NegY", (0, -0.3, 0.7), (0, -1, 0), "horizontal")
    create_snap_point("Snap_Side_PosY", (0, 0.3, 0.7), (0, 1, 0), "horizontal")
    create_snap_point("Snap_Side_NegX", (-0.5, 0, 0.7), (-1, 0, 0), "horizontal")
    create_snap_point("Snap_Side_PosX", (0.5, 0, 0.7), (1, 0, 0), "horizontal")

    # Shelf snap points (for placing items)
    for z in shelf_levels:
        create_snap_point(f"Snap_Shelf_{z}", (0, 0, z + 0.05), (0, 0, 1), "item")
        create_snap_point(f"Snap_Shelf_Front_{z}", (0, 0.25, z + 0.05), (0, 1, 0), "item_front")

    # Corner snap points
    create_snap_point("Snap_Corner_Inner", (0, 0, 0.7), (0, 0, 1), "corner")
    create_snap_point("Snap_Corner_Outer_NegX", (-0.3, 0, 0.7), (-1, 0, 0), "corner")
    create_snap_point("Snap_Corner_Outer_NegY", (0, -0.3, 0.7), (0, -1, 0), "corner")

    # ─── REFERENCE CAMERA ───
    cam = bpy.data.objects.new("Camera_Reference", bpy.data.cameras.new("Camera_Reference"))
    cam.location = (2.5, -2.5, 1.5)
    cam.rotation_euler = (radians(50), 0, radians(45))
    collections["Cameras"].objects.link(cam)

    # ─── METADATA ───
    gondola_base_module["asset_category"] = "props"
    gondola_base_module["asset_subcategory"] = "supermarket"
    gondola_base_module["asset_name"] = "Gondola Module Base"
    gondola_base_module["template_version"] = 1
    gondola_base_module["modular"] = True
    gondola_base_module["module_type"] = "base"
    gondola_base_module["dimensions"] = [1.0, 0.6, 1.45]

    if 'gondola_corner' in locals():
        gondola_corner["asset_category"] = "props"
        gondola_corner["asset_subcategory"] = "supermarket"
        gondola_corner["asset_name"] = "Gondola Corner"
        gondola_corner["modular"] = True
        gondola_corner["module_type"] = "corner"
        gondola_corner["dimensions"] = [0.6, 0.6, 1.45]

    if 'gondola_endcap' in locals():
        gondola_endcap["asset_category"] = "props"
        gondola_endcap["asset_subcategory"] = "supermarket"
        gondola_endcap["asset_name"] = "Gondola Endcap"
        gondola_endcap["modular"] = True
        gondola_endcap["module_type"] = "endcap"
        gondola_endcap["dimensions"] = [1.0, 0.3, 1.45]

    # ─── SAVE ───
    output_path = os.path.abspath(output_path)
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=output_path)
    print(f"Saved modular gondola prototype: {output_path}")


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

    create_gondola_in_blender(parsed.output)