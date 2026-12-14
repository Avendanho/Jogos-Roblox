import bpy
import bmesh

for obj in bpy.data.objects:
    if obj.type == 'MESH':
        print(f'{obj.name}: {len(obj.data.vertices)} verts, {len(obj.data.polygons)} polys')
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        print(f'  tris: {len(bm.faces)}')
        bm.free()