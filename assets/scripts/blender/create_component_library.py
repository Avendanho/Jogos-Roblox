#!/usr/bin/env python3
"""
create_component_library.py — Generate facial features and accessories library

Usage:
    blender --background --python create_component_library.py -- --output assets/blender/components

Creates:
    - Eyes (12 variants): round, almond, dot, sparkle, heart, star, X, spiral, pixel, slitted, droopy, angry
    - Mouths (10 variants): smile, open, frown, tongue, teeth, cat, surprised, grimace, smirk, zipper
    - Accessories (15 variants): hats, glasses, bows, scarves, backpacks, headphones
    - Each as separate .blend with proper origin/pivot for attachment
"""

import argparse
import sys
import os


def create_component_in_blender(name: str, builder_func, output_dir: str, subdir: str,
                                 base_color=(0.1, 0.1, 0.1, 1.0), roughness=0.3, metallic=0.0,
                                 ior=1.45, emission=0.0, emission_color=(1.0, 1.0, 1.0, 1.0),
                                 custom_mat=None):
    """Create a single component in a fresh scene and save it"""
    import bpy
    import bmesh
    from mathutils import Vector, Euler
    from math import radians, sin, cos, pi

    # Fresh scene
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 0.01

    # Build object first (builder may need bpy context)
    obj = builder_func()
    obj.name = name
    obj.data.name = name

    # Create material in this scene
    if custom_mat:
        # Use custom material builder
        mat = custom_mat()
    else:
        mat = bpy.data.materials.new(name="mat_component_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output_node = nodes.new('ShaderNodeOutputMaterial')
        output_node.location = (300, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = base_color
        principled.inputs['Metallic'].default_value = metallic
        principled.inputs['Roughness'].default_value = roughness
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = ior
        principled.inputs['Emission Strength'].default_value = emission
        principled.inputs['Emission Color'].default_value = emission_color

        links.new(principled.outputs['BSDF'], output_node.inputs['Surface'])

    obj.data.materials.append(mat)

    # Set origin for attachment
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.origin_set(type='ORIGIN_CENTER_OF_MASS', center='BOUNDS')
    obj.location = (0, 0, 0)
    bpy.ops.object.transform_apply(location=True)

    # Save
    filepath = os.path.join(output_dir, subdir, f"{name}.blend")
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=filepath)
    print(f"Saved component: {filepath}")


def create_component_library_in_blender(output_dir: str):
    import bpy
    import bmesh
    from mathutils import Vector, Euler
    from math import radians, sin, cos, pi

    output_dir = os.path.abspath(output_dir)
    os.makedirs(output_dir, exist_ok=True)

    # ─── Shared Material ───
    def get_component_material():
        mat = bpy.data.materials.get("mat_component_v1")
        if mat:
            return mat
        mat = bpy.data.materials.new(name="mat_component_v1")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        output = nodes.new('ShaderNodeOutputMaterial')
        output.location = (300, 0)

        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.1, 0.1, 0.1, 1.0)  # Dark for eyes/mouth
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.3
        # Specular removed in Blender 5.x - use IOR
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.45

        # Emission for sparkle/glow variants
        principled.inputs['Emission Strength'].default_value = 0.0
        principled.inputs['Emission Color'].default_value = (1.0, 1.0, 1.0, 1.0)

        links.new(principled.outputs['BSDF'], output.inputs['Surface'])
        return mat

    mat = get_component_material()

    # ─── Eye Builders ───
    def build_eye_round():
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.08, segments=16, ring_count=12)
        eye = bpy.context.active_object
        eye.scale = (1.0, 1.0, 0.5)
        bpy.ops.object.transform_apply(scale=True)
        return eye

    def build_eye_almond():
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.08, segments=16, ring_count=12)
        eye = bpy.context.active_object
        eye.scale = (1.5, 1.0, 0.4)
        bpy.ops.object.transform_apply(scale=True)
        return eye

    def build_eye_dot():
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.04, segments=8, ring_count=6)
        return bpy.context.active_object

    def build_eye_sparkle():
        bpy.ops.mesh.primitive_circle_add(radius=0.08, fill_type='NGON', vertices=8)
        eye = bpy.context.active_object
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.extrude_region_move(TRANSFORM_OT_translate={"value": (0, 0, 0.01)})
        bpy.ops.object.mode_set(mode='OBJECT')
        return eye

    def build_eye_heart():
        bpy.ops.curve.primitive_bezier_circle_add(radius=0.08)
        heart = bpy.context.active_object
        heart.data.bevel_depth = 0.005
        heart.data.bevel_resolution = 4
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.curve.select_all(action='SELECT')
        for spline in heart.data.splines:
            for point in spline.bezier_points:
                if point.co.y > 0:
                    point.co.y *= 1.3
                    point.co.x *= 0.7
        bpy.ops.object.mode_set(mode='OBJECT')
        bpy.ops.object.convert(target='MESH')
        return heart

    def build_eye_star():
        bpy.ops.mesh.primitive_circle_add(radius=0.08, fill_type='NGON', vertices=10)
        eye = bpy.context.active_object
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bm = bmesh.from_edit_mesh(eye.data)
        for i, v in enumerate(bm.verts):
            if i % 2 == 0:
                v.co *= 0.4
        bmesh.update_edit_mesh(eye.data)
        bpy.ops.mesh.extrude_region_move(TRANSFORM_OT_translate={"value": (0, 0, 0.01)})
        bpy.ops.object.mode_set(mode='OBJECT')
        return eye

    def build_eye_x():
        bpy.ops.mesh.primitive_plane_add(size=0.12)
        eye = bpy.context.active_object
        bpy.ops.mesh.primitive_plane_add(size=0.12)
        eye2 = bpy.context.active_object
        eye2.rotation_euler = (0, 0, radians(90))
        bpy.context.view_layer.objects.active = eye
        eye.select_set(True)
        eye2.select_set(True)
        bpy.ops.object.join()
        return eye

    def build_eye_spiral():
        bpy.ops.curve.primitive_bezier_circle_add(radius=0.08)
        eye = bpy.context.active_object
        eye.data.bevel_depth = 0.003
        eye.data.bevel_resolution = 3
        # Create spiral by scaling points progressively
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.curve.select_all(action='SELECT')
        for spline in eye.data.splines:
            points = list(spline.bezier_points)
            for i, point in enumerate(points):
                factor = i / max(len(points) - 1, 1)
                scale = 1.0 - factor * 0.7
                point.co *= scale
                point.handle_left *= scale
                point.handle_right *= scale
        bpy.ops.object.mode_set(mode='OBJECT')
        bpy.ops.object.convert(target='MESH')
        return eye

    def build_eye_pixel():
        bpy.ops.mesh.primitive_cube_add(size=0.08)
        eye = bpy.context.active_object
        eye.scale = (1.0, 1.0, 0.3)
        bpy.ops.object.transform_apply(scale=True)
        return eye

    def build_eye_slitted():
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.08, segments=16, ring_count=12)
        eye = bpy.context.active_object
        eye.scale = (2.0, 1.0, 0.15)
        bpy.ops.object.transform_apply(scale=True)
        return eye

    def build_eye_droopy():
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.08, segments=16, ring_count=12)
        eye = bpy.context.active_object
        eye.scale = (1.2, 1.0, 0.6)
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.object.mode_set(mode='EDIT')
        bm = bmesh.from_edit_mesh(eye.data)
        for v in bm.verts:
            if v.co.z < 0:
                v.co.z *= 1.5
        bmesh.update_edit_mesh(eye.data)
        bpy.ops.object.mode_set(mode='OBJECT')
        return eye

    def build_eye_angry():
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.08, segments=16, ring_count=12)
        eye = bpy.context.active_object
        eye.scale = (1.5, 1.0, 0.4)
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.object.mode_set(mode='EDIT')
        bm = bmesh.from_edit_mesh(eye.data)
        for v in bm.verts:
            if v.co.x < -0.02 and v.co.y > 0:
                v.co.x *= 1.5
                v.co.y *= 0.5
        bmesh.update_edit_mesh(eye.data)
        bpy.ops.object.mode_set(mode='OBJECT')
        return eye

    eye_builders = [
        ("eye_round", build_eye_round),
        ("eye_almond", build_eye_almond),
        ("eye_dot", build_eye_dot),
        ("eye_sparkle", build_eye_sparkle),
        ("eye_heart", build_eye_heart),
        ("eye_star", build_eye_star),
        ("eye_x", build_eye_x),
        ("eye_spiral", build_eye_spiral),
        ("eye_pixel", build_eye_pixel),
        ("eye_slitted", build_eye_slitted),
        ("eye_droopy", build_eye_droopy),
        ("eye_angry", build_eye_angry),
    ]

    # ─── Mouth Builders ───
    def build_mouth_smile():
        bpy.ops.curve.primitive_bezier_curve_add()
        mouth = bpy.context.active_object
        mouth.data.bevel_depth = 0.008
        mouth.data.bevel_resolution = 4
        bpy.ops.object.mode_set(mode='EDIT')
        for spline in mouth.data.splines:
            for i, point in enumerate(spline.bezier_points):
                if i == 0:
                    point.co = (-0.06, -0.02, 0)
                    point.handle_left = (-0.08, -0.04, 0)
                    point.handle_right = (-0.02, 0.02, 0)
                else:
                    point.co = (0.06, -0.02, 0)
                    point.handle_left = (0.02, 0.02, 0)
                    point.handle_right = (0.08, -0.04, 0)
        bpy.ops.object.mode_set(mode='OBJECT')
        bpy.ops.object.convert(target='MESH')
        return mouth

    def build_mouth_open():
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.06, segments=12, ring_count=8)
        mouth = bpy.context.active_object
        mouth.scale = (1.2, 0.8, 0.5)
        bpy.ops.object.transform_apply(scale=True)
        return mouth

    def build_mouth_frown():
        bpy.ops.curve.primitive_bezier_curve_add()
        mouth = bpy.context.active_object
        mouth.data.bevel_depth = 0.008
        mouth.data.bevel_resolution = 4
        bpy.ops.object.mode_set(mode='EDIT')
        for spline in mouth.data.splines:
            for i, point in enumerate(spline.bezier_points):
                if i == 0:
                    point.co = (-0.06, 0.02, 0)
                    point.handle_left = (-0.08, 0.04, 0)
                    point.handle_right = (-0.02, -0.02, 0)
                else:
                    point.co = (0.06, 0.02, 0)
                    point.handle_left = (0.02, -0.02, 0)
                    point.handle_right = (0.08, 0.04, 0)
        bpy.ops.object.mode_set(mode='OBJECT')
        bpy.ops.object.convert(target='MESH')
        return mouth

    def build_mouth_tongue():
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.04, segments=10, ring_count=6)
        mouth = bpy.context.active_object
        mouth.scale = (1.0, 0.5, 0.8)
        mouth.location = (0, 0.03, -0.02)
        bpy.ops.object.transform_apply(location=True, scale=True)
        return mouth

    def build_mouth_teeth():
        bpy.ops.mesh.primitive_cube_add(size=0.02)
        mouth = bpy.context.active_object
        mouth.name = "mouth_teeth"
        for i in range(1, 6):
            bpy.ops.mesh.primitive_cube_add(size=0.02)
            tooth = bpy.context.active_object
            tooth.location = (-0.05 + i * 0.02, 0, 0)
            tooth.scale = (0.5, 1.0, 1.5)
            bpy.ops.object.transform_apply(scale=True)
            bpy.context.view_layer.objects.active = mouth
            mouth.select_set(True)
            tooth.select_set(True)
            bpy.ops.object.join()
        return mouth

    def build_mouth_cat():
        bpy.ops.curve.primitive_bezier_curve_add()
        mouth = bpy.context.active_object
        mouth.data.bevel_depth = 0.006
        mouth.data.bevel_resolution = 3
        bpy.ops.object.mode_set(mode='EDIT')
        for spline in mouth.data.splines:
            spline.bezier_points.add(2)
            for i, point in enumerate(spline.bezier_points):
                x = -0.06 + i * 0.03
                y = 0.01 * (1 if i % 2 == 0 else -1)
                point.co = (x, y, 0)
        bpy.ops.object.mode_set(mode='OBJECT')
        bpy.ops.object.convert(target='MESH')
        return mouth

    def build_mouth_surprised():
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.05, segments=12, ring_count=8)
        mouth = bpy.context.active_object
        mouth.scale = (1.0, 1.0, 0.6)
        bpy.ops.object.transform_apply(scale=True)
        return mouth

    def build_mouth_grimace():
        bpy.ops.mesh.primitive_cube_add(size=0.015)
        mouth = bpy.context.active_object
        mouth.name = "mouth_grimace"
        for i in range(1, 5):
            bpy.ops.mesh.primitive_cube_add(size=0.015)
            tooth = bpy.context.active_object
            tooth.location = (-0.04 + i * 0.02, 0, 0.01)
            tooth.scale = (0.6, 1.0, 1.0)
            bpy.ops.object.transform_apply(scale=True)
            bpy.context.view_layer.objects.active = mouth
            mouth.select_set(True)
            tooth.select_set(True)
            bpy.ops.object.join()
        for i in range(4):
            bpy.ops.mesh.primitive_cube_add(size=0.015)
            tooth = bpy.context.active_object
            tooth.location = (-0.03 + i * 0.02, 0, -0.01)
            tooth.scale = (0.6, 1.0, 1.0)
            bpy.ops.object.transform_apply(scale=True)
            bpy.context.view_layer.objects.active = mouth
            mouth.select_set(True)
            tooth.select_set(True)
            bpy.ops.object.join()
        return mouth

    def build_mouth_smirk():
        bpy.ops.curve.primitive_bezier_curve_add()
        mouth = bpy.context.active_object
        mouth.data.bevel_depth = 0.008
        mouth.data.bevel_resolution = 4
        bpy.ops.object.mode_set(mode='EDIT')
        for spline in mouth.data.splines:
            for i, point in enumerate(spline.bezier_points):
                if i == 0:
                    point.co = (-0.06, -0.01, 0)
                    point.handle_left = (-0.08, -0.03, 0)
                    point.handle_right = (-0.02, 0.02, 0)
                else:
                    point.co = (0.04, 0.02, 0)
                    point.handle_left = (0.0, 0.01, 0)
                    point.handle_right = (0.06, 0.03, 0)
        bpy.ops.object.mode_set(mode='OBJECT')
        bpy.ops.object.convert(target='MESH')
        return mouth

    def build_mouth_zipper():
        bpy.ops.mesh.primitive_cube_add(size=0.12)
        mouth = bpy.context.active_object
        mouth.scale = (1.0, 0.1, 0.02)
        bpy.ops.object.transform_apply(scale=True)
        return mouth

    mouth_builders = [
        ("mouth_smile", build_mouth_smile),
        ("mouth_open", build_mouth_open),
        ("mouth_frown", build_mouth_frown),
        ("mouth_tongue", build_mouth_tongue),
        ("mouth_teeth", build_mouth_teeth),
        ("mouth_cat", build_mouth_cat),
        ("mouth_surprised", build_mouth_surprised),
        ("mouth_grimace", build_mouth_grimace),
        ("mouth_smirk", build_mouth_smirk),
        ("mouth_zipper", build_mouth_zipper),
    ]

    # ─── Accessory Builders ───
    def build_hat_baseball():
        bpy.ops.mesh.primitive_cylinder_add(radius=0.12, depth=0.03, location=(0, 0, 0.1))
        crown = bpy.context.active_object
        bpy.ops.mesh.primitive_cylinder_add(radius=0.06, depth=0.1, location=(0.1, 0, 0.05))
        brim = bpy.context.active_object
        brim.rotation_euler = (radians(90), 0, 0)
        bpy.context.view_layer.objects.active = crown
        crown.select_set(True)
        brim.select_set(True)
        bpy.ops.object.join()
        return crown

    def build_hat_beanie():
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.11, segments=16, ring_count=8)
        hat = bpy.context.active_object
        hat.scale = (1.0, 1.0, 0.9)
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.object.mode_set(mode='EDIT')
        bm = bmesh.from_edit_mesh(hat.data)
        bm.verts.ensure_lookup_table()
        for v in bm.verts:
            if v.co.z < -0.02:
                v.co.z = -0.02
        bmesh.update_edit_mesh(hat.data)
        bpy.ops.object.mode_set(mode='OBJECT')
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.02, location=(0, 0, 0.1))
        pom = bpy.context.active_object
        bpy.context.view_layer.objects.active = hat
        hat.select_set(True)
        pom.select_set(True)
        bpy.ops.object.join()
        return hat

    def build_hat_crown():
        bpy.ops.mesh.primitive_cylinder_add(radius=0.1, depth=0.08, location=(0, 0, 0.04))
        base = bpy.context.active_object
        for i in range(5):
            angle = i * 2 * pi / 5
            bpy.ops.mesh.primitive_cone_add(radius1=0.02, depth=0.12, location=(0.08 * cos(angle), 0.08 * sin(angle), 0.14))
            point = bpy.context.active_object
            point.rotation_euler = (-angle, 0, 0)
            bpy.context.view_layer.objects.active = base
            base.select_set(True)
            point.select_set(True)
            bpy.ops.object.join()
        return base

    def build_hat_party():
        bpy.ops.mesh.primitive_cone_add(radius1=0.08, depth=0.2, location=(0, 0, 0.1))
        hat = bpy.context.active_object
        hat.rotation_euler = (radians(180), 0, 0)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.015, location=(0, 0, 0.2))
        pom = bpy.context.active_object
        bpy.context.view_layer.objects.active = hat
        hat.select_set(True)
        pom.select_set(True)
        bpy.ops.object.join()
        return hat

    def build_hat_chef():
        bpy.ops.mesh.primitive_cylinder_add(radius=0.09, depth=0.02, location=(0, 0, 0.01))
        base = bpy.context.active_object
        bpy.ops.mesh.primitive_cylinder_add(radius=0.11, depth=0.15, location=(0, 0, 0.1))
        crown = bpy.context.active_object
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.11, location=(0, 0, 0.18))
        top = bpy.context.active_object
        top.scale = (1.0, 1.0, 0.6)
        bpy.ops.object.transform_apply(scale=True)
        bpy.context.view_layer.objects.active = base
        base.select_set(True)
        crown.select_set(True)
        top.select_set(True)
        bpy.ops.object.join()
        return base

    def build_glasses_round():
        return _build_glasses("round")

    def build_glasses_square():
        return _build_glasses("square")

    def build_glasses_aviator():
        return _build_glasses("aviator")

    def build_glasses_sunglasses():
        return _build_glasses("round")

    def _build_glasses(style):
        bpy.ops.mesh.primitive_torus_add(align='WORLD', location=(0, 0, 0), major_radius=0.06, minor_radius=0.008)
        left = bpy.context.active_object
        left.location = (-0.07, 0.05, 0)
        bpy.ops.mesh.primitive_torus_add(align='WORLD', location=(0, 0, 0), major_radius=0.06, minor_radius=0.008)
        right = bpy.context.active_object
        right.location = (0.07, 0.05, 0)
        bpy.ops.mesh.primitive_cylinder_add(radius=0.005, depth=0.14, location=(0, 0.05, 0))
        bridge = bpy.context.active_object
        bridge.rotation_euler = (0, radians(90), 0)
        for x in [-0.13, 0.13]:
            bpy.ops.mesh.primitive_cylinder_add(radius=0.004, depth=0.1, location=(x, 0.05, 0))
            temple = bpy.context.active_object
            temple.rotation_euler = (0, radians(90), 0)
            bpy.context.view_layer.objects.active = left
            left.select_set(True)
            temple.select_set(True)
            bpy.ops.object.join()
        bpy.context.view_layer.objects.active = left
        left.select_set(True)
        right.select_set(True)
        bridge.select_set(True)
        bpy.ops.object.join()
        return left

    def build_bow_tie():
        bpy.ops.mesh.primitive_cube_add(size=0.04)
        center = bpy.context.active_object
        for x in [-0.06, 0.06]:
            bpy.ops.mesh.primitive_cube_add(size=0.06)
            wing = bpy.context.active_object
            wing.location = (x, 0, 0)
            wing.scale = (1.5, 1.0, 0.5)
            bpy.ops.object.transform_apply(scale=True)
            bpy.context.view_layer.objects.active = center
            center.select_set(True)
            wing.select_set(True)
            bpy.ops.object.join()
        return center

    def build_bow_hair():
        bpy.ops.mesh.primitive_cube_add(size=0.04)
        center = bpy.context.active_object
        for x in [-0.06, 0.06]:
            bpy.ops.mesh.primitive_cube_add(size=0.06)
            wing = bpy.context.active_object
            wing.location = (x, 0, 0)
            wing.scale = (1.5, 1.0, 0.5)
            bpy.ops.object.transform_apply(scale=True)
            bpy.context.view_layer.objects.active = center
            center.select_set(True)
            wing.select_set(True)
            bpy.ops.object.join()
        center.rotation_euler = (radians(90), 0, 0)
        return center

    def build_scarf():
        bpy.ops.mesh.primitive_cube_add(size=0.1)
        scarf = bpy.context.active_object
        scarf.scale = (1.5, 0.3, 0.05)
        bpy.ops.object.transform_apply(scale=True)
        for x in [-0.2, 0.2]:
            bpy.ops.mesh.primitive_cube_add(size=0.08)
            end = bpy.context.active_object
            end.location = (x, 0.15, 0)
            end.scale = (0.8, 1.5, 0.05)
            bpy.ops.object.transform_apply(scale=True)
            bpy.context.view_layer.objects.active = scarf
            scarf.select_set(True)
            end.select_set(True)
            bpy.ops.object.join()
        return scarf

    def build_backpack():
        bpy.ops.mesh.primitive_cube_add(size=0.12)
        pack = bpy.context.active_object
        pack.scale = (0.8, 0.6, 1.0)
        bpy.ops.object.transform_apply(scale=True)
        for x in [-0.08, 0.08]:
            bpy.ops.mesh.primitive_cylinder_add(radius=0.01, depth=0.3, location=(x, -0.06, 0))
            strap = bpy.context.active_object
            strap.rotation_euler = (radians(90), 0, 0)
            bpy.context.view_layer.objects.active = pack
            pack.select_set(True)
            strap.select_set(True)
            bpy.ops.object.join()
        return pack

    def build_headphones():
        bpy.ops.mesh.primitive_torus_add(align='WORLD', major_radius=0.08, minor_radius=0.015)
        left = bpy.context.active_object
        left.location = (-0.12, 0, 0)
        bpy.ops.mesh.primitive_torus_add(align='WORLD', major_radius=0.08, minor_radius=0.015)
        right = bpy.context.active_object
        right.location = (0.12, 0, 0)
        bpy.ops.mesh.primitive_cylinder_add(radius=0.008, depth=0.24, location=(0, 0, 0.08))
        band = bpy.context.active_object
        band.rotation_euler = (0, radians(90), 0)
        bpy.context.view_layer.objects.active = left
        left.select_set(True)
        right.select_set(True)
        band.select_set(True)
        bpy.ops.object.join()
        return left

    def build_cape():
        bpy.ops.mesh.primitive_plane_add(size=0.3)
        cape = bpy.context.active_object
        cape.location = (0, -0.05, 0.15)
        cape.rotation_euler = (radians(-30), 0, 0)
        bpy.ops.object.transform_apply(rotation=True)
        return cape

    accessory_builders = [
        ("hat_baseball", build_hat_baseball, "accessories"),
        ("hat_beanie", build_hat_beanie, "accessories"),
        ("hat_crown", build_hat_crown, "accessories"),
        ("hat_party", build_hat_party, "accessories"),
        ("hat_chef", build_hat_chef, "accessories"),
        ("glasses_round", build_glasses_round, "accessories"),
        ("glasses_square", build_glasses_square, "accessories"),
        ("glasses_aviator", build_glasses_aviator, "accessories"),
        ("glasses_sunglasses", build_glasses_sunglasses, "accessories"),
        ("bow_tie", build_bow_tie, "accessories"),
        ("bow_hair", build_bow_hair, "accessories"),
        ("scarf", build_scarf, "accessories"),
        ("backpack", build_backpack, "accessories"),
        ("headphones", build_headphones, "accessories"),
        ("cape", build_cape, "accessories"),
    ]

    # ─── Execute ───
    print("Creating component library...")

    for name, builder in eye_builders:
        create_component_in_blender(name, builder, output_dir, "eyes")

    # Custom material for tongue
    def tongue_mat():
        import bpy
        mat = bpy.data.materials.new(name="mat_tongue")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()
        output_node = nodes.new('ShaderNodeOutputMaterial')
        output_node.location = (300, 0)
        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (1.0, 0.4, 0.4, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.4
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.4
        links.new(principled.outputs['BSDF'], output_node.inputs['Surface'])
        return mat

    # Custom material for sunglasses
    def sunglasses_mat():
        import bpy
        mat = bpy.data.materials.new(name="mat_sunglasses")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()
        output_node = nodes.new('ShaderNodeOutputMaterial')
        output_node.location = (300, 0)
        principled = nodes.new('ShaderNodeBsdfPrincipled')
        principled.location = (0, 0)
        principled.inputs['Base Color'].default_value = (0.05, 0.05, 0.05, 1.0)
        principled.inputs['Metallic'].default_value = 0.0
        principled.inputs['Roughness'].default_value = 0.1
        if 'IOR' in principled.inputs:
            principled.inputs['IOR'].default_value = 1.5
        links.new(principled.outputs['BSDF'], output_node.inputs['Surface'])
        return mat

    for name, builder in mouth_builders:
        if name == "mouth_tongue":
            create_component_in_blender(name, builder, output_dir, "mouths", custom_mat=tongue_mat)
        else:
            create_component_in_blender(name, builder, output_dir, "mouths")

    for name, builder, subdir in accessory_builders:
        if name == "glasses_sunglasses":
            create_component_in_blender(name, builder, output_dir, subdir, custom_mat=sunglasses_mat)
        else:
            create_component_in_blender(name, builder, output_dir, subdir)

    print("Component library complete!")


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

    create_component_library_in_blender(parsed.output)