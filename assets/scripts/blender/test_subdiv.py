import bpy
import bmesh
from mathutils import Vector
from math import radians

# Clear scene
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()

# Create sphere
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, segments=32, ring_count=16)
obj = bpy.context.active_object
obj.name = 'test_sphere'

# Count initial tris
bm = bmesh.new()
bm.from_mesh(obj.data)
bmesh.ops.triangulate(bm, faces=bm.faces)
initial_tris = len(bm.faces)
bm.free()
print(f'Initial tris: {initial_tris}')

# Add subdivision
mod = obj.modifiers.new(name='Subdivision', type='SUBSURF')
mod.levels = 2
mod.render_levels = 2
mod.subdivision_type = 'CATMULL_CLARK'
bpy.context.view_layer.objects.active = obj
bpy.ops.object.modifier_apply(modifier=mod.name)

# Count after subdivision
bm = bmesh.new()
bm.from_mesh(obj.data)
bmesh.ops.triangulate(bm, faces=bm.faces)
sub_tris = len(bm.faces)
bm.free()
print(f'After subdivision tris: {sub_tris}')

# Decimate
target = 800
ratio = target / sub_tris
ratio = max(0.02, min(0.95, ratio))
print(f'Decimate ratio: {ratio}')
mod = obj.modifiers.new(name='Decimate', type='DECIMATE')
mod.ratio = ratio
mod.use_collapse_triangulate = True
bpy.context.view_layer.objects.active = obj
bpy.ops.object.modifier_apply(modifier=mod.name)

# Count after decimation
bm = bmesh.new()
bm.from_mesh(obj.data)
bmesh.ops.triangulate(bm, faces=bm.faces)
final_tris = len(bm.faces)
bm.free()
print(f'Final tris: {final_tris}')