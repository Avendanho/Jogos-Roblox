import bpy

bpy.ops.wm.open_mainfile(filepath=r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\blender\foods\fruit\common\strawberry.blend")

for obj in bpy.data.objects:
    print(f"Object: {obj.name}, Type: {obj.type}")
    if obj.type == 'MESH':
        tri_count = 0
        for poly in obj.data.polygons:
            tri_count += max(1, poly.loop_total - 2)
        print(f"  Tris: {tri_count}")