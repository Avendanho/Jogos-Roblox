# Blender Pipeline Scripts — DON'T DROP THE FOOD!

## Overview
This directory contains Python automation scripts for the Blender → Roblox asset pipeline. All scripts are designed to run inside Blender's Python environment (5.3.1+ with Python 3.13).

## Prerequisites
- **Blender 5.3.1+** installed and in PATH (or use full path)
- Run from Blender: `blender --background --python script.py -- [args]`

## Quick Start Commands

### 1. Create Template Files
```bash
# Food template (parametric base with facial rig + stack points)
blender --background --python create_food_template.py -- --output assets/blender/templates/food_template.blend

# Pet templates (4 rig types)
blender --background --python create_pet_template.py -- --output assets/blender/templates --rig all

# Prop template (modular gondola system)
blender --background --python create_prop_template.py -- --output assets/blender/templates/prop_template.blend

# Component library (eyes, mouths, accessories)
blender --background --python create_component_library.py -- --output assets/blender/components
```

### 2. Create Prototype Assets (6 required for Phase 0 validation)
```bash
# 1. Strawberry (common food)
blender --background --python create_prototype_strawberry.py -- --output assets/blender/foods/fruit/common/strawberry.blend

# 2. Golden Burger (legendary food)
blender --background --python create_prototype_golden_burger.py -- --output assets/blender/foods/special/legendary/golden_burger.blend

# 3. Corgi (common pet)
blender --background --python create_prototype_corgi.py -- --output assets/blender/pets/quadruped/common/corgi.blend

# 4. Modular Gondola (prop)
blender --background --python create_prototype_gondola.py -- --output assets/blender/props/supermarket/gondola.blend

# 5. Idle Animation Test
blender --background --python create_prototype_idle_test.py -- --output assets/blender/foods/test/idle_test.blend

# 6. Frozen Mutation Variant
blender --background --python create_prototype_frozen_mutation.py -- --output assets/blender/foods/mutations/frozen/strawberry_frozen.blend
```

### 3. Validate Scenes
```bash
# Validate all
python validate_scene.py --input assets/blender --output assets/validation_report.json

# Validate single file
blender --background --python validate_scene.py -- --file assets/blender/foods/fruit/common/strawberry.blend --category foods --subcategory fruit --rarity common --output assets/validation_strawberry.json
```

### 4. Export All to GLB + Manifest
```bash
# Full export (run from Blender for each file, or use orchestrator)
blender --background --python export_all.py -- --input assets/blender --output assets/exported --manifest assets/exported/manifest.json

# Or use orchestrator script (runs outside Blender, calls Blender per file)
python export_all.py --input assets/blender --output assets/exported --manifest assets/exported/manifest.json
```

### 5. Generate Master Manifest + Luau Module
```bash
python generate_manifest.py --input assets/exported --output assets/exported/manifest.json --luau src/shared/AssetManifest.luau --checklist assets/exported/STUDIO_CHECKLIST.md
```

## Script Details

### create_food_template.py
Creates `food_template.blend` with:
- Parametric base geometry (UV sphere, customizable)
- Facial rig: `food_face_v1` (6 bones: root, face, eye_L, eye_R, mouth, brow)
- 6 StackPoints (Top, Bottom, Side_L, Side_R, Front, Back)
- PBR material template with texture nodes (BaseColor, Normal, ORM)
- 5 animations: idle, wobble, celebrate, react_drop, react_mutation
- Collections: Geometry, Rig, StackPoints, Cameras, Reference

### create_pet_template.py
Creates 4 pet template files:
- `pet_template_quadruped.blend` (18 bones: dog, cat, fox, etc.)
- `pet_template_biped.blend` (22 bones: monkey, penguin, meerkat)
- `pet_template_flyer.blend` (16 bones: bird, bat, butterfly)
- `pet_template_swimmer.blend` (14 bones: fish, axolotl, dolphin)

Each includes:
- Proxy geometry (low poly)
- Complete armature with proper hierarchy
- Vertex groups with auto weights
- 10 base animations: idle, walk, run, jump, celebrate, sleep, react_drop, react_mutation, evolve, skill_activate
- Fur/skin material template with subsurface scattering
- Collections: Geometry, Rig, Animations, Cameras, Reference

### create_prop_template.py
Creates `prop_template.blend` with modular supermarket pieces:
- Gondola base, corner, endcap
- Shelves (3 heights), back panels, brackets
- Signage (illuminated), price tag holders
- Shopping cart (basket, wheels, handle)
- Pedestal system (base, column, top)
- LOD0, LOD1, LOD2 (50% decimation each)
- Collision meshes (convex hull)
- Snap points for modular assembly
- Tiling PBR materials (wood, metal, glass, sign)

### create_component_library.py
Creates 37 component files in `assets/blender/components/`:
- **Eyes (12)**: round, almond, dot, sparkle, heart, star, X, spiral, pixel, slitted, droopy, angry
- **Mouths (10)**: smile, open, frown, tongue, teeth, cat, surprised, grimace, smirk, zipper
- **Accessories (15)**: baseball hat, beanie, crown, party hat, chef hat, round/square/aviator/sunglasses glasses, bow tie, hair bow, scarf, backpack, headphones, cape

### Prototype Scripts

#### create_prototype_strawberry.py
Common food prototype with:
- Strawberry shape (tapered sphere + lobes + calyx + 120 seeds)
- Facial rig (food_face_v1)
- 6 StackPoints
- 5 animations
- LOD1 (50% decimation)
- PBR materials: fruit (subsurface), calyx, seeds

#### create_prototype_golden_burger.py
Legendary food prototype with:
- 7 layers: bun_bottom, patty, cheese (with drips), lettuce (frilly), tomato, bacon (3 strips), bun_top (with sesame)
- Accessories: aviator sunglasses, gold chain
- Facial rig (food_face_v1)
- 6 StackPoints
- 5 animations + golden pulse
- Gold PBR material (metallic=0.95, roughness=0.15, emission)
- LOD1, LOD2

#### create_prototype_corgi.py
Common pet prototype with:
- Corgi proportions (long body, short legs, large ears)
- Quadruped rig (24 bones including ears/tail)
- 10 base animations with corgi-specific motion (tail wag, play bow)
- Materials: fur (subsurface), white chest, nose, paw pads, collar, tag
- LOD1, LOD2

#### create_prototype_gondola.py
Modular prop prototype with:
- 3 module types: base (1×0.6m), corner (0.6×0.6m), endcap (1×0.3m)
- Shelves at 3 heights, back panels, brackets
- Signage (top banner, side sign, price tag holders)
- LOD0, LOD1, LOD2 for each module
- Collision meshes
- Snap points (vertical, horizontal, corner, item placement)
- Tiling wood/metal/glass/sign materials

#### create_prototype_idle_test.py
Animation validation asset with:
- Simple sphere + food_face_v1 rig
- 10 test animations covering all rig features:
  1. idle - breathing
  2. wobble - rotation
  3. celebrate - jump+spin
  4. react_drop - squash
  5. react_mutation - pulse
  6. eye_blink - eye isolation
  7. mouth_shapes - mouth range
  8. brow_express - brow movement
  9. full_face - coordinated expression
  10. root_stability - root isolation test

#### create_prototype_frozen_mutation.py
Geometry-delta mutation variant with:
- Based on strawberry geometry
- Crystalline deformation (6-fold symmetry)
- Frost coating shell
- Icicles (bottom + calyx)
- 80 surface crystals
- 30 particle mesh (for Roblox VFX)
- Ice material (glass + subsurface mix, transmission=0.85)
- Frost material (high subsurface, emission)
- Icicle material (pure glass)
- Same rig/animations as base (driven by material in Roblox)

## Validation Checklist (Phase 0)

After running all scripts, verify in Roblox Studio:

| Asset | Checks |
|-------|--------|
| **Strawberry** | MeshPart imports, 6 StackPoints align, SurfaceAppearance works, 5 AnimationIds valid, idle plays, wobble deform |
| **Golden Burger** | 7 layers visible, accessories parented to head, gold material metallic, 5 anims + pulse, StackPoints |
| **Corgi** | 24 bones import, 10 AnimationIds, walk/run cycles smooth, tail wags, play bow works, LODs switch |
| **Gondola** | 3 modules import, snap points align, LODs visible at distance, collision works, tiling textures |
| **Idle Test** | All 10 animations import, eye_blink isolates eyes, mouth_shapes shows range, root_stability holds |
| **Frozen Strawberry** | Geometry delta visible (crystals, icicles), ice material transmits, particle mesh imports, same StackPoints |

## Performance Targets (Mobile)
| Asset | Tris (LOD0) | Tris (LOD1) | Draw Calls | Texture Mem |
|-------|-------------|-------------|------------|-------------|
| Strawberry | ~2,500 | ~1,250 | 2 | <2 MB |
| Golden Burger | ~8,000 | ~4,000 | 4 | <4 MB |
| Corgi | ~5,000 | ~2,500 | 3 | <3 MB |
| Gondola Base | ~3,500 | ~1,750 | 2 | <2 MB |

## Directory Structure After Generation
```
assets/
├── blender/
│   ├── templates/
│   │   ├── food_template.blend
│   │   ├── pet_template_quadruped.blend
│   │   ├── pet_template_biped.blend
│   │   ├── pet_template_flyer.blend
│   │   ├── pet_template_swimmer.blend
│   │   └── prop_template.blend
│   ├── components/
│   │   ├── eyes/ (12 .blend)
│   │   ├── mouths/ (10 .blend)
│   │   └── accessories/ (15 .blend)
│   ├── foods/
│   │   ├── fruit/common/strawberry.blend
│   │   ├── special/legendary/golden_burger.blend
│   │   ├── mutations/frozen/strawberry_frozen.blend
│   │   └── test/idle_test.blend
│   └── pets/quadruped/common/corgi.blend
│   └── props/supermarket/gondola.blend
├── exported/
│   ├── foods/.../*.glb
│   ├── pets/.../*.glb
│   ├── props/.../*.glb
│   ├── manifest.json
│   └── STUDIO_CHECKLIST.md
└── validation_report.json
```

## Troubleshooting

### Blender not found
```bash
# Add to PATH (Windows)
set PATH=%PATH%;"C:\Program Files\Blender Foundation\Blender 5.3"
# Or use full path
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python script.py -- --output ...
```

### Python version mismatch
Scripts require Blender 5.3.1+ (Python 3.13). If using older Blender:
- `bpy.ops.export_scene.obj` → `bpy.ops.wm.obj_export`
- `Material.use_nodes` deprecation warnings (still works)

### Export fails
- Check triangulation: meshes must be triangulated for glTF tangents
- Apply all transforms before export (Ctrl+A → All Transforms)
- Ensure UV maps exist on all meshes

### Animation import issues
- Action names must be lowercase_underscore
- Frame rate: 30 FPS
- Root bone must be named "root"
- No NLA strips (use actions only)

## Next Steps After Phase 0
1. Review validation_report.json for errors
2. Import 6 prototypes in Roblox Studio
3. Test StackController with strawberry
4. Test PetController with corgi
5. Test modular assembly with gondola
6. Test mutation material swap (strawberry → frozen)
7. Present results for Phase 0 approval
8. Begin mass production (Food Factory → Pet Factory → Mutation Factory)