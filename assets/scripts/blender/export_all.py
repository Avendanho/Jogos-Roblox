#!/usr/bin/env python3
"""
export_all.py — Export all assets from Blender to Roblox-ready GLB + manifest

Usage:
    python export_all.py --input assets/blender --output assets/exported --manifest assets/exported/manifest.json
    python export_all.py --category foods --variants all
    python export_all.py --validate-only

Requirements:
    - Blender 5.3.1+ (Python 3.13 internal)
    - Run from Blender: blender --background --python export_all.py -- [args]
    - Or with bpy available: python export_all.py [args]

Export Pipeline:
    1. Discover .blend files in category folders
    2. For each file: open, validate, export GLB (Draco compressed)
    3. Export textures (BaseColor, Normal, ORM, Emission) as WebP/KTX2
    4. Export animations as separate GLB + AnimationId mapping
    5. Generate/update manifest.json with all metadata
"""

import argparse
import json
import os
import sys
import subprocess
import shutil
from pathlib import Path
from datetime import datetime
from typing import Dict, List, Optional, Any
from dataclasses import dataclass, asdict, field
import hashlib

# =============================================================================
# CONFIGURATION
# =============================================================================

@dataclass
class ExportConfig:
    """Export settings matching BLENDER_PIPELINE.md specs"""
    # Paths
    input_root: str = "assets/blender"
    output_root: str = "assets/exported"

    # Geometry
    apply_modifiers: bool = True
    triangulate: bool = True
    tangents: bool = True
    y_up: bool = True

    # Compression (Roblox Open Cloud does NOT support KHR_draco_mesh_compression)
    draco_compression: bool = False
    draco_level: int = 0  # Disabled for Roblox compatibility
    meshoptimizer: bool = True

    # Materials
    export_materials: bool = True
    material_format: str = "GLB_EMBEDDED"  # or "SEPARATE_TEXTURES"
    texture_format: str = "WEBP"  # WEBP, KTX2, PNG
    texture_max_size: int = 1024

    # Animations
    export_animations: bool = True
    animation_format: str = "GLB_SEPARATE"  # SEPARATE per action
    fps: int = 30

    # Roblox specifics
    collision_fidelity: str = "Box"  # Box, Hull, PreciseConvexDecomposition
    pivot_mode: str = "ORIGIN"  # ORIGIN, CENTER, BOTTOM

    # Output
    overwrite: bool = True
    verbose: bool = True


@dataclass
class AssetManifestEntry:
    """Single asset entry in manifest.json"""
    # Identity
    asset_id: str
    name: str
    category: str  # foods, pets, props, environments
    subcategory: str  # e.g., "fruit", "quadruped", "gondola"
    rarity: str  # common, uncommon, rare, epic, legendary, mythic

    # Source
    source_file: str
    source_hash: str  # SHA256 of .blend
    blender_version: str
    export_date: str

    # Geometry
    mesh_file: str  # relative to manifest
    tri_count: int
    vertex_count: int
    bounds_min: List[float]  # [x,y,z]
    bounds_max: List[float]  # [x,y,z]
    pivot_offset: List[float]  # [x,y,z] from origin

    # Stacking (foods only)
    stack_points: List[Dict[str, Any]] = field(default_factory=list)  # [{name, position, rotation, scale}]
    stack_bounds: Optional[Dict[str, List[float]]] = None  # {min, max}

    # Rigging (pets/animated foods)
    rig_type: Optional[str] = None  # quadruped_v1, biped_v1, flyer_v1, swimmer_v1, food_face_v1
    bone_count: int = 0
    bone_names: List[str] = field(default_factory=list)

    # Animations
    animations: Dict[str, str] = field(default_factory=dict)  # {action_name: animation_file}
    animation_ids: Dict[str, str] = field(default_factory=dict)  # {action_name: Roblox AssetId}

    # Materials
    materials: List[Dict[str, Any]] = field(default_factory=list)  # SurfaceAppearance configs

    # Variants
    variants: Dict[str, str] = field(default_factory=dict)  # {mutation_id: mesh_file}

    # Performance
    lods: Dict[str, str] = field(default_factory=dict)  # {lod_name: mesh_file}
    draw_calls: int = 1
    texture_memory_mb: float = 0.0

    # Tags
    tags: List[str] = field(default_factory=list)
    metadata: Dict[str, Any] = field(default_factory=dict)


# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================

def log(msg: str, level: str = "INFO", verbose: bool = True):
    """Structured logging"""
    if verbose or level in ("ERROR", "WARN"):
        prefix = {"INFO": ">>", "WARN": "!!", "ERROR": "XX", "OK": "OK", "DEBUG": ".."}.get(level, "::")
        print(f"[{datetime.now().strftime('%H:%M:%S')}] {prefix} {msg}")


def file_hash(path: Path) -> str:
    """SHA256 hash of file"""
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(8192), b""):
            h.update(chunk)
    return h.hexdigest()[:16]  # Short hash for manifest


def run_blender_script(script_path: Path, blend_file: Path, args: List[str] = None) -> subprocess.CompletedProcess:
    """Run a Python script inside Blender background mode"""
    blender_exe = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
    cmd = [
        blender_exe,
        "--background",
        str(blend_file),
        "--python", str(script_path),
        "--"
    ]
    if args:
        cmd.extend(args)
    # Use utf-8 encoding to handle Blender output
    return subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='replace', timeout=300)


def discover_blend_files(root: Path, category: str = None, pattern: str = "*.blend") -> List[Path]:
    """Find all .blend files in category folders"""
    files = []
    if category:
        cat_path = root / category
        if cat_path.exists():
            files.extend(cat_path.rglob(pattern))
    else:
        for cat in ["foods", "food", "pets", "props", "environments", "templates", "mutations"]:
            cat_path = root / cat
            if cat_path.exists():
                files.extend(cat_path.rglob(pattern))
    return sorted(set(files))


def parse_asset_metadata(blend_file: Path, input_root: Path, category: str) -> tuple[str, str, str]:
    """
    Parse subcategory, rarity, and asset name from blend file path.
    Handles different folder structures per category.
    """
    rel = blend_file.relative_to(input_root)
    parts = rel.parts
    stem = blend_file.stem

    if category == "foods" or category == "food":
        # foods/fruit/common/apple.blend -> subcategory=fruit, rarity=common
        subcategory = parts[1] if len(parts) > 1 else "misc"
        rarity = parts[2] if len(parts) > 2 else "common"
    elif category == "mutations":
        # mutations/common/copper_strawberry.blend -> subcategory=common (rarity), rarity=mutation_type
        # mutations/frozen/frozen_strawberry.blend -> subcategory=frozen (type), rarity=mutation_name
        if len(parts) >= 3:
            subcategory = parts[1]  # rarity or type (common, uncommon, rare, epic, legendary, frozen)
            rarity = parts[2].replace('.blend', '')  # mutation name
        else:
            subcategory = "misc"
            rarity = stem
    elif category == "pets":
        # pets/quadruped/common/corgi.blend -> subcategory=quadruped, rarity=common
        subcategory = parts[1] if len(parts) > 1 else "misc"
        rarity = parts[2] if len(parts) > 2 else "common"
    elif category == "environments":
        # environments/gondolas/gondola.blend -> subcategory=gondolas, rarity=base
        # environments/sectors/bakery.blend -> subcategory=sectors, rarity=base
        # environments/hazards/gate.blend -> subcategory=hazards, rarity=base
        # environments/restaurants/stall.blend -> subcategory=restaurants, rarity=base
        subcategory = parts[1] if len(parts) > 1 else "misc"
        rarity = "base"
    elif category == "props":
        # props/gondolas/gondola.blend -> subcategory=gondolas, rarity=base
        subcategory = parts[1] if len(parts) > 1 else "misc"
        rarity = "base"
    else:
        subcategory = parts[1] if len(parts) > 1 else "misc"
        rarity = parts[2] if len(parts) > 2 else "common"

    return subcategory, rarity, stem


# =============================================================================
# EXPORT SCRIPT (runs INSIDE Blender)
# =============================================================================

BLENDER_EXPORT_SCRIPT = r'''
import bpy
import json
import sys
import os
from pathlib import Path
from mathutils import Vector, Matrix
from datetime import datetime

# ─── Parse args passed after -- ───
argv = sys.argv
if "--" in argv:
    idx = argv.index("--")
    args = argv[idx + 1:]
else:
    args = []

import argparse
parser = argparse.ArgumentParser()
parser.add_argument("--output", required=True)
parser.add_argument("--asset-id", required=True)
parser.add_argument("--category", required=True)
parser.add_argument("--subcategory", default="")
parser.add_argument("--rarity", default="common")
parser.add_argument("--config", required=True)  # JSON config file
parser.add_argument("--manifest-entry", required=True)  # Output JSON path
parsed = parser.parse_args(args)

# ─── Load config ───
with open(parsed.config) as f:
    cfg = json.load(f)

output_dir = Path(parsed.output)
output_dir.mkdir(parents=True, exist_ok=True)

asset_id = parsed.asset_id
blend_path = bpy.data.filepath
source_hash = ""  # Will be filled by caller

# ─── Scene Validation ───
def validate_scene():
    errors = []
    warnings = []

    # Must have at least one mesh
    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    if not meshes:
        errors.append("No mesh objects in scene")

    # Check for applied transforms
    for obj in meshes:
        if any(abs(v) > 0.001 for v in obj.location):
            warnings.append(f"Object '{obj.name}' has non-zero location")
        if any(abs(v - 1.0) > 0.001 for v in obj.scale):
            warnings.append(f"Object '{obj.name}' has non-uniform scale")

    # Check StackPoints for foods
    if parsed.category == "foods":
        stack_points = [o for o in bpy.data.objects if o.name.startswith("StackPoint_")]
        if not stack_points:
            warnings.append("No StackPoint_* objects found (required for stacking)")

    # Check rig for pets
    if parsed.category == "pets":
        armatures = [o for o in bpy.data.objects if o.type == 'ARMATURE']
        if not armatures:
            errors.append("Pet must have an Armature")
        else:
            arm = armatures[0]
            if not arm.data.bones:
                errors.append("Armature has no bones")

    return errors, warnings

errors, warnings = validate_scene()
if errors:
    print(json.dumps({"success": False, "errors": errors, "warnings": warnings}))
    sys.exit(1)

# ─── Apply Transforms & Modifiers ───
if cfg.get("apply_modifiers", True):
    for obj in bpy.data.objects:
        if obj.type == 'MESH':
            bpy.context.view_layer.objects.active = obj
            obj.select_set(True)
            # Apply all modifiers
            for mod in obj.modifiers:
                try:
                    bpy.ops.object.modifier_apply(modifier=mod.name)
                except:
                    pass
            obj.select_set(False)

# Apply transforms
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.select_all(action='DESELECT')

# ─── Triangulate ───
if cfg.get("triangulate", True):
    for obj in bpy.data.objects:
        if obj.type == 'MESH':
            bpy.context.view_layer.objects.active = obj
            obj.select_set(True)
            # Triangulate in edit mode
            bpy.ops.object.mode_set(mode='EDIT')
            bpy.ops.mesh.select_all(action='SELECT')
            bpy.ops.mesh.quads_convert_to_tris(quad_method='BEAUTY', ngon_method='BEAUTY')
            bpy.ops.object.mode_set(mode='OBJECT')
            obj.select_set(False)

# ─── Compute Tangents (for normal maps) ───
if cfg.get("tangents", True):
    for obj in bpy.data.objects:
        if obj.type == 'MESH':
            mesh = obj.data
            if not mesh.uv_layers:
                # Create default UV if missing
                mesh.uv_layers.new(name="UVMap")
            # Ensure tangents via mesh.calc_tangents (requires UV)
            try:
                mesh.calc_tangents(uvmap="UVMap")
            except:
                pass

# ─── Collect StackPoints ───
stack_points = []
if parsed.category == "foods":
    for obj in bpy.data.objects:
        if obj.name.startswith("StackPoint_"):
            # World position
            pos = obj.matrix_world.translation
            rot = obj.matrix_world.to_euler('XYZ')
            scale = obj.matrix_world.to_scale()
            stack_points.append({
                "name": obj.name,
                "position": [pos.x, pos.y, pos.z],
                "rotation": [rot.x, rot.y, rot.z],
                "scale": [scale.x, scale.y, scale.z]
            })

# ─── Collect Rig Info ───
rig_type = None
bone_names = []
bone_count = 0
if parsed.category == "pets":
    armatures = [o for o in bpy.data.objects if o.type == 'ARMATURE']
    if armatures:
        arm = armatures[0]
        rig_type = arm.get("rig_type", "quadruped_v1")
        bone_names = [b.name for b in arm.data.bones]
        bone_count = len(bone_names)

# ─── Bounds Calculation ───
all_verts = []
for obj in bpy.data.objects:
    if obj.type == 'MESH':
        for v in obj.data.vertices:
            all_verts.append(obj.matrix_world @ v.co)

if all_verts:
    min_v = Vector((min(v.x for v in all_verts), min(v.y for v in all_verts), min(v.z for v in all_verts)))
    max_v = Vector((max(v.x for v in all_verts), max(v.y for v in all_verts), max(v.z for v in all_verts)))
    bounds_min = [min_v.x, min_v.y, min_v.z]
    bounds_max = [max_v.x, max_v.y, max_v.z]
else:
    bounds_min = [0, 0, 0]
    bounds_max = [1, 1, 1]

# ─── Pivot Offset ───
# Find root object (parent of all meshes or first mesh)
root_obj = None
for obj in bpy.data.objects:
    if obj.type == 'MESH' and obj.parent is None:
        root_obj = obj
        break
if not root_obj and bpy.data.objects:
    root_obj = bpy.data.objects[0]

pivot_offset = [0, 0, 0]
if root_obj:
    pivot_offset = [root_obj.location.x, root_obj.location.y, root_obj.location.z]

# ─── Export GLB ───
glb_path = output_dir / f"{asset_id}.glb"

# Select export objects
export_objects = [o for o in bpy.data.objects if o.type in ('MESH', 'ARMATURE')]
for obj in export_objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = export_objects[0] if export_objects else None

bpy.ops.export_scene.gltf(
    filepath=str(glb_path),
    export_format='GLB',
    use_selection=True,
    export_draco_mesh_compression_enable=cfg.get("draco_compression", True),
    export_draco_mesh_compression_level=cfg.get("draco_level", 6),
    export_tangents=cfg.get("tangents", True),
    export_yup=cfg.get("y_up", True),
    export_apply=cfg.get("apply_modifiers", True),
    export_animations=cfg.get("export_animations", True),
    # export_frame_rate not available in Blender 5.3
    export_force_sampling=True,
    export_nla_strips=False,
    export_current_frame=False,
)

# Deselect
for obj in export_objects:
    obj.select_set(False)

# ─── Export Animations Separately ───
animation_files = {}
animation_ids = {}  # Filled post-upload to Roblox
if cfg.get("export_animations", True) and parsed.category in ("pets", "foods", "food", "mutations"):
    actions = list(bpy.data.actions)
    for action in actions:
        # Create temp file with only this action
        anim_path = output_dir / f"{asset_id}_{action.name}.glb"

        # Assign action to armature
        armatures = [o for o in bpy.data.objects if o.type == 'ARMATURE']
        if armatures:
            arm = armatures[0]
            if arm.animation_data:
                arm.animation_data.action = action

            # Export just armature + meshes with this action
            export_objects = [o for o in bpy.data.objects if o.type in ('MESH', 'ARMATURE')]
            for obj in export_objects:
                obj.select_set(True)
            bpy.context.view_layer.objects.active = arm

            bpy.ops.export_scene.gltf(
                filepath=str(anim_path),
                export_format='GLB',
                use_selection=True,
                export_draco_mesh_compression_enable=cfg.get("draco_compression", True),
                export_draco_mesh_compression_level=cfg.get("draco_level", 6),
                export_animations=True,
                # export_frame_rate not available in Blender 5.3
                export_force_sampling=True,
                export_nla_strips=False,
                export_current_frame=False,
            )

            for obj in export_objects:
                obj.select_set(False)

            animation_files[action.name] = f"{asset_id}_{action.name}.glb"

# ─── Collect Material Info ───
materials = []
for mat in bpy.data.materials:
    if mat.use_nodes:
        mat_info = {
            "name": mat.name,
            "surface_appearance": {}
        }
        # Extract PBR nodes
        for node in mat.node_tree.nodes:
            if node.type == 'BSDF_PRINCIPLED':
                mat_info["surface_appearance"]["ColorMap"] = ""
                mat_info["surface_appearance"]["MetalnessMap"] = ""
                mat_info["surface_appearance"]["RoughnessMap"] = ""
                mat_info["surface_appearance"]["NormalMap"] = ""
                # Check connected textures
                for input_name in ['Base Color', 'Metallic', 'Roughness', 'Normal']:
                    socket = node.inputs.get(input_name)
                    if socket and socket.is_linked:
                        tex_node = socket.links[0].from_node
                        if tex_node.type == 'TEX_IMAGE' and tex_node.image:
                            mat_info["surface_appearance"][input_name.replace(' ', '') + "Map"] = tex_node.image.name
                # Emission
                if node.inputs['Emission Strength'].default_value > 0:
                    mat_info["surface_appearance"]["EmissiveMap"] = ""
                    mat_info["surface_appearance"]["EmissiveColor"] = [
                        node.inputs['Emission Color'].default_value[0],
                        node.inputs['Emission Color'].default_value[1],
                        node.inputs['Emission Color'].default_value[2],
                    ]
        materials.append(mat_info)

# ─── Tri/Vertex Count ───
tri_count = 0
vert_count = 0
for obj in bpy.data.objects:
    if obj.type == 'MESH':
        mesh = obj.data
        vert_count += len(mesh.vertices)
        # Approximate tri count from polygons
        for poly in mesh.polygons:
            tri_count += max(1, poly.loop_total - 2)

# ─── Build Manifest Entry ───
entry = {
    "asset_id": asset_id,
    "name": Path(blend_path).stem,
    "category": parsed.category,
    "subcategory": parsed.subcategory,
    "rarity": parsed.rarity,
    "source_file": str(Path(blend_path).relative_to(Path(blend_path).parents[2])),  # Relative to assets/
    "source_hash": source_hash,
    "blender_version": bpy.app.version_string,
    "export_date": datetime.now().isoformat(),
    "mesh_file": f"{asset_id}.glb",
    "tri_count": tri_count,
    "vertex_count": vert_count,
    "bounds_min": bounds_min,
    "bounds_max": bounds_max,
    "pivot_offset": pivot_offset,
    "stack_points": stack_points,
    "rig_type": rig_type,
    "bone_count": bone_count,
    "bone_names": bone_names,
    "animations": animation_files,
    "animation_ids": animation_ids,
    "materials": materials,
    "variants": {},
    "lods": {},
    "draw_calls": len([o for o in bpy.data.objects if o.type == 'MESH']),
    "texture_memory_mb": 0.0,
    "tags": [],
    "metadata": {}
}

# ─── Write Manifest Entry ───
with open(parsed.manifest_entry, 'w') as f:
    json.dump(entry, f, indent=2)

print(json.dumps({"success": True, "entry": entry, "warnings": warnings}))
'''


# =============================================================================
# MAIN EXPORT ORCHESTRATOR
# =============================================================================

class ExportOrchestrator:
    def __init__(self, config: ExportConfig):
        self.config = config
        self.manifest: Dict[str, AssetManifestEntry] = {}
        self.temp_dir = Path("temp_export")
        self.temp_dir.mkdir(exist_ok=True)

        # Write Blender export script to temp
        self.blender_script = self.temp_dir / "blender_export.py"
        self.blender_script.write_text(BLENDER_EXPORT_SCRIPT, encoding='utf-8')

        # Config for Blender script
        self.blender_config = self.temp_dir / "export_config.json"
        self.blender_config.write_text(json.dumps(asdict(config)), encoding='utf-8')

    def export_asset(self, blend_file: Path, asset_id: str, category: str,
                     subcategory: str, rarity: str) -> Optional[AssetManifestEntry]:
        """Export a single .blend file"""
        log(f"Exporting {asset_id} from {blend_file.name}")

        # Output directory
        out_dir = Path(self.config.output_root) / category / subcategory
        out_dir.mkdir(parents=True, exist_ok=True)

        # Manifest entry file in output directory (for generate_manifest.py to find)
        entry_file = out_dir / f"{asset_id}_entry.json"

        # Run Blender export
        result = run_blender_script(
            self.blender_script,
            blend_file,
            [
                "--output", str(out_dir),
                "--asset-id", asset_id,
                "--category", category,
                "--subcategory", subcategory,
                "--rarity", rarity,
                "--config", str(self.blender_config),
                "--manifest-entry", str(entry_file)
            ]
        )

        if result.returncode != 0:
            log(f"Blender export failed for {asset_id}: {result.stderr}", "ERROR")
            return None

        # Read manifest entry from file (more reliable than stdout parsing)
        try:
            with open(entry_file, 'r', encoding='utf-8') as f:
                entry_data = json.load(f)
            entry_data["source_hash"] = file_hash(blend_file)

            # Create manifest entry object
            entry = AssetManifestEntry(**entry_data)

            log(f"Exported {asset_id}: {entry.tri_count} tris, {len(entry.animations)} animations", "OK")
            return entry

        except (json.JSONDecodeError, FileNotFoundError) as e:
            log(f"Failed to read entry file for {asset_id}: {e}", "ERROR")
            log(f"stdout: {result.stdout[-500:]}", "DEBUG")
            log(f"stderr: {result.stderr[-500:]}", "DEBUG")
            return None

    def export_category(self, category: str, variant_filter: str = None):
        """Export all assets in a category"""
        blend_files = discover_blend_files(Path(self.config.input_root), category)

        log(f"Found {len(blend_files)} files in {category}")

        for blend_file in blend_files:
            # Skip templates
            if "template" in blend_file.name.lower():
                continue

            # Parse metadata from path (handles different structures per category)
            subcategory, rarity, asset_name = parse_asset_metadata(
                blend_file, Path(self.config.input_root), category
            )

            # Filter by variant if specified
            if variant_filter and variant_filter != "all":
                # Could filter by mutation variant in filename
                pass

            asset_id = f"{category}_{subcategory}_{rarity}_{asset_name}"

            entry = self.export_asset(blend_file, asset_id, category, subcategory, rarity)
            if entry:
                self.manifest[asset_id] = entry

    def generate_manifest(self, manifest_path: Path):
        """Write consolidated manifest.json"""
        manifest_data = {
            "version": "1.0",
            "generated": datetime.now().isoformat(),
            "blender_version": "5.3.1",
            "config": asdict(self.config),
            "assets": {k: asdict(v) for k, v in self.manifest.items()}
        }

        manifest_path.parent.mkdir(parents=True, exist_ok=True)
        with open(manifest_path, 'w') as f:
            json.dump(manifest_data, f, indent=2)

        log(f"Manifest written: {manifest_path} ({len(self.manifest)} assets)", "OK")

    def run(self, categories: List[str] = None, manifest_path: Path = None):
        """Main entry point"""
        if categories is None:
            categories = ["foods", "food", "pets", "props", "environments", "mutations"]

        log(f"Starting export for categories: {categories}")

        for cat in categories:
            self.export_category(cat)

        if manifest_path:
            self.generate_manifest(manifest_path)

        log("Export complete!", "OK")
        return self.manifest


# =============================================================================
# CLI
# =============================================================================

def main():
    # Handle Blender's -- argument separator
    argv = sys.argv
    if "--" in argv:
        idx = argv.index("--")
        args_list = argv[idx + 1:]
    else:
        args_list = argv[1:]

    parser = argparse.ArgumentParser(description="Export all assets to Roblox-ready GLB")
    parser.add_argument("--input", default="assets/blender", help="Input blender root")
    parser.add_argument("--output", default="assets/exported", help="Output root")
    parser.add_argument("--manifest", default="assets/exported/manifest.json", help="Manifest output")
    parser.add_argument("--category", action="append", help="Specific category to export")
    parser.add_argument("--variants", default="all", help="Variant filter")
    parser.add_argument("--validate-only", action="store_true", help="Only validate, don't export")
    parser.add_argument("--verbose", action="store_true", default=True)

    args = parser.parse_args(args_list)

    config = ExportConfig(
        input_root=args.input,
        output_root=args.output,
        verbose=args.verbose
    )

    orchestrator = ExportOrchestrator(config)

    if args.validate_only:
        # Just validate scenes
        log("Validate-only mode not fully implemented yet", "WARN")
    else:
        orchestrator.run(categories=args.category, manifest_path=Path(args.manifest))


if __name__ == "__main__":
    main()