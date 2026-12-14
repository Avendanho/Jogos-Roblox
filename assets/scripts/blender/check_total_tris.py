import bpy
import bmesh

total_tris = 0
total_verts = 0
for obj in bpy.data.objects:
    if obj.type == 'MESH':
        mesh = obj.data
        total_verts += len(mesh.vertices)
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        tris = len(bm.faces)
        total_tris += tris
        print(f'{obj.name}: {len(mesh.vertices)} verts, {tris} tris')
        bm.free()

print(f'Total: {total_verts} verts, {total_tris} tris')