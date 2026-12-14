import bpy
import bmesh
import sys
import os

# Add the scripts directory to path
sys.path.insert(0, r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\scripts\blender")

from phase1_food_factory import create_primitive, add_subdivision, decimate_to_target, FoodSpec

# Clear scene
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()

# Create a test food
spec = FoodSpec(
    name="test_apple",
    tier="common",
    subcategory="fruit",
    base_shape="sphere",
    tris_target=800
)

# Create base geometry
food_obj = create_primitive(spec.base_shape)
food_obj.name = f"{spec.name}_v1"

# Add subdivision for organic shapes
if spec.base_shape in ["sphere", "capsule"]:
    add_subdivision(food_obj, levels=2)

# Decimate to target
decimate_to_target(food_obj, spec.tris_target)

# Check tris
bm = bmesh.new()
bm.from_mesh(food_obj.data)
bmesh.ops.triangulate(bm, faces=bm.faces)
print(f"Base mesh tris: {len(bm.faces)}")
bm.free()

# Check for modifiers
print(f"Modifiers on base: {[m.name for m in food_obj.modifiers]}")

# Test LOD creation
from phase1_food_factory import create_lods
create_lods(food_obj, spec.name)

# Check LODs
for obj in bpy.data.objects:
    if obj.type == 'MESH' and obj.name.startswith("test_apple"):
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        print(f"{obj.name}: {len(bm.faces)} tris, modifiers: {[m.name for m in obj.modifiers]}")
        bm.free()

print("Test passed!" if all(len([m for m in obj.modifiers]) == 0 for obj in bpy.data.objects if obj.type == 'MESH' and obj.name.startswith("test_apple")) else "Test FAILED - modifiers remain!")
