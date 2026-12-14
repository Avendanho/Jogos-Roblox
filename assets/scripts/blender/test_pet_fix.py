import bpy
import bmesh
import sys
import os

sys.path.insert(0, r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\scripts\blender")

from phase1_pet_factory import create_pet_body, add_subdivision, decimate_to_target

# Clear scene
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()

# Create a test pet body
body = create_pet_body("quadruped", "test_corgi", "common", 2500)

# Check tris
bm = bmesh.new()
bm.from_mesh(body.data)
bmesh.ops.triangulate(bm, faces=bm.faces)
print(f"Pet body tris: {len(bm.faces)}")
bm.free()

# Check for modifiers
print(f"Modifiers on body: {[m.name for m in body.modifiers]}")

print("Test passed!" if len(body.modifiers) == 0 else "Test FAILED - modifiers remain!")
