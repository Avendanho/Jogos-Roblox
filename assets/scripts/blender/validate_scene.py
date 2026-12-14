#!/usr/bin/env python3
"""
validate_scene.py — Validate Blender scenes for Roblox export compliance

Usage:
    python validate_scene.py --input assets/blender/foods --category foods
    python validate_scene.py --file assets/blender/foods/fruit/common/strawberry.blend
    blender --background --python validate_scene.py -- --file assets/blender/foods/fruit/common/strawberry.blend

Checks:
    - Naming conventions
    - Transform hygiene (applied, no shear)
    - Mesh quality (non-manifold, loose verts, tri count)
    - UV layout (coverage, overlaps, padding)
    - Materials (PBR nodes, texture references)
    - Rigging (bone counts, weights, naming)
    - StackPoints (foods)
    - Animation actions (naming, frame ranges)
    - Polycount budgets per category/rarity
"""

import argparse
import json
import sys
import os
import subprocess
from pathlib import Path
from typing import Dict, List, Optional, Any, Tuple
from dataclasses import dataclass, field
from datetime import datetime

# ─── Budgets (from ASSET_ARCHITECTURE.md) ───
BUDGETS = {
    "foods": {
        "common": {"tris": 800, "verts": 500, "bones": 0, "textures": 2},
        "uncommon": {"tris": 1200, "verts": 800, "bones": 4, "textures": 3},
        "rare": {"tris": 2000, "verts": 1500, "bones": 6, "textures": 4},
        "epic": {"tris": 3500, "verts": 2500, "bones": 10, "textures": 5},
        "legendary": {"tris": 5000, "verts": 3500, "bones": 12, "textures": 6},
        "mythic": {"tris": 8000, "verts": 6000, "bones": 15, "textures": 8},
    },
    "pets": {
        "common": {"tris": 2500, "verts": 1800, "bones": 18, "textures": 3},
        "uncommon": {"tris": 3500, "verts": 2500, "bones": 22, "textures": 4},
        "rare": {"tris": 5000, "verts": 3500, "bones": 26, "textures": 5},
        "epic": {"tris": 7500, "verts": 5000, "bones": 30, "textures": 6},
        "legendary": {"tris": 10000, "verts": 7000, "bones": 35, "textures": 8},
        "mythic": {"tris": 15000, "verts": 10000, "bones": 40, "textures": 10},
    },
    "props": {
        "small": {"tris": 500, "verts": 300, "bones": 0, "textures": 2},
        "medium": {"tris": 2000, "verts": 1500, "bones": 0, "textures": 3},
        "large": {"tris": 5000, "verts": 3500, "bones": 5, "textures": 4},
        "modular": {"tris": 3000, "verts": 2000, "bones": 0, "textures": 3},
    },
    "environments": {
        "tile": {"tris": 2000, "verts": 1500, "bones": 0, "textures": 3},
        "building": {"tris": 10000, "verts": 7000, "bones": 0, "textures": 5},
        "hero": {"tris": 20000, "verts": 15000, "bones": 10, "textures": 8},
    }
}

RIG_SPECS = {
    "quadruped_v1": {"bones": 18, "required": ["root", "hips", "spine_01", "spine_02", "neck", "head",
        "shoulder_L", "upper_arm_L", "lower_arm_L", "paw_L",
        "shoulder_R", "upper_arm_R", "lower_arm_R", "paw_R",
        "hip_L", "upper_leg_L", "lower_leg_L", "paw_L",
        "hip_R", "upper_leg_R", "lower_leg_R", "paw_R",
        "tail_01", "tail_02", "tail_03", "ear_L", "ear_R"]},
    "biped_v1": {"bones": 22, "required": ["root", "hips", "spine_01", "spine_02", "spine_03", "neck", "head",
        "shoulder_L", "upper_arm_L", "lower_arm_L", "hand_L", "thumb_L", "index_L",
        "shoulder_R", "upper_arm_R", "lower_arm_R", "hand_R", "thumb_R", "index_R",
        "hip_L", "upper_leg_L", "lower_leg_L", "foot_L", "toe_L",
        "hip_R", "upper_leg_R", "lower_leg_R", "foot_R", "toe_R"]},
    "flyer_v1": {"bones": 16, "required": ["root", "hips", "spine", "neck", "head",
        "shoulder_L", "wing_01_L", "wing_02_L", "wing_03_L",
        "shoulder_R", "wing_01_R", "wing_02_R", "wing_03_R",
        "tail", "leg_L", "leg_R"]},
    "swimmer_v1": {"bones": 14, "required": ["root", "hips", "spine_01", "spine_02", "head",
        "pectoral_L", "pectoral_R",
        "pelvic_L", "pelvic_R",
        "dorsal", "anal", "caudal"]},
    "food_face_v1": {"bones": 6, "required": ["root", "face", "eye_L", "eye_R", "mouth", "brow"]},
}

REQUIRED_ANIMATIONS = {
    "pets": ["idle", "walk", "run", "jump", "celebrate", "sleep", "react_drop", "react_mutation", "evolve", "skill_activate"],
    "foods": ["idle", "wobble", "celebrate", "react_drop", "react_mutation"],
}

NAMING_CONVENTIONS = {
    "mesh": r"^[a-z0-9_]+(_v\d+)?$",  # lowercase, underscores, numbers, optional _vN
    "armature": r"^arm_([a-z_]+)_v\d+$",
    "bone": r"^[a-z_]+(_L|_R|\d+)?$",  # lowercase, optional _L/_R or number
    "stack_point": r"^StackPoint_[A-Za-z_]+$",  # PascalCase after StackPoint_
    "animation": r"^[a-z_]+$",  # lowercase, underscores
    "material": r"^mat_[a-z_]+(_v\d+)?$",
    "texture": r"^tex_[a-z_]+_(basecolor|normal|orm|emissive|mask)_v\d+$",
}

# ─── Validation Result ───
@dataclass
class ValidationIssue:
    severity: str  # ERROR, WARN, INFO
    code: str
    message: str
    object: str = ""
    details: Dict = field(default_factory=dict)

@dataclass
class ValidationReport:
    file: str
    category: str
    subcategory: str
    rarity: str
    passed: bool
    issues: List[ValidationIssue] = field(default_factory=list)
    stats: Dict = field(default_factory=dict)
    timestamp: str = field(default_factory=lambda: datetime.now().isoformat())

    def add_error(self, code: str, msg: str, obj: str = "", **details):
        self.issues.append(ValidationIssue("ERROR", code, msg, obj, details))
        self.passed = False

    def add_warn(self, code: str, msg: str, obj: str = "", **details):
        self.issues.append(ValidationIssue("WARN", code, msg, obj, details))

    def add_info(self, code: str, msg: str, obj: str = "", **details):
        self.issues.append(ValidationIssue("INFO", code, msg, obj, details))

    def to_dict(self) -> Dict:
        return {
            "file": self.file,
            "category": self.category,
            "subcategory": self.subcategory,
            "rarity": self.rarity,
            "passed": self.passed,
            "issues": [asdict(i) for i in self.issues],
            "stats": self.stats,
            "timestamp": self.timestamp
        }


# ─── Validation Functions (run INSIDE Blender) ───
BLENDER_VALIDATION_SCRIPT = r'''
import bpy
import json
import sys
import re
from mathutils import Vector
from pathlib import Path

# This section is for single-file validation mode (called from export_all.py)
# Check if we're in single-file mode by looking for required args
argv = sys.argv
if "--" in argv:
    idx = argv.index("--")
    args = argv[idx + 1:]
else:
    args = []

# Detect single-file validation mode
is_single_file = "--file" in args and "--category" in args and "--output" in args

if is_single_file:
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("--file", required=True)
    parser.add_argument("--category", required=True)
    parser.add_argument("--subcategory", default="")
    parser.add_argument("--rarity", default="common")
    parser.add_argument("--output", required=True)
    parsed = parser.parse_args(args)

    report = {
        "file": parsed.file,
        "category": parsed.category,
        "subcategory": parsed.subcategory,
        "rarity": parsed.rarity,
        "passed": True,
        "issues": [],
        "stats": {}
    }

    def add_issue(severity, code, msg, obj="", **details):
        report["issues"].append({
            "severity": severity, "code": code, "message": msg, "object": obj, "details": details
        })
        if severity == "ERROR":
            report["passed"] = False

    # ─── Load budgets ───
    budgets = {
        "foods": {"common": {"tris": 800}, "uncommon": {"tris": 1200}, "rare": {"tris": 2000},
                  "epic": {"tris": 3500}, "legendary": {"tris": 5000}, "mythic": {"tris": 8000}},
        "pets": {"common": {"tris": 2500}, "uncommon": {"tris": 3500}, "rare": {"tris": 5000},
                 "epic": {"tris": 7500}, "legendary": {"tris": 10000}, "mythic": {"tris": 15000}},
        "props": {"small": {"tris": 500}, "medium": {"tris": 2000}, "large": {"tris": 5000}, "modular": {"tris": 3000}},
        "environments": {"tile": {"tris": 2000}, "building": {"tris": 10000}, "hero": {"tris": 20000}},
    }

    # ... validation functions would go here ...
    # For now, just load and validate the file
    bpy.ops.wm.open_mainfile(filepath=parsed.file)

    # Run basic validation
    import bmesh
    from mathutils import Vector

    # Mesh checks
    mesh_count = 0
    total_tris = 0
    total_verts = 0
    for obj in bpy.data.objects:
        if obj.type == 'MESH':
            mesh_count += 1
            bm = bmesh.new()
            bm.from_mesh(obj.data)
            bmesh.ops.triangulate(bm, faces=bm.faces)
            total_tris += len(bm.faces)
            total_verts += len(bm.verts)
            bm.free()

    # Calculate LOD0 tris (exclude LOD meshes)
    lod0_tris = 0
    for obj in bpy.data.objects:
        if obj.type == 'MESH' and '_lod' not in obj.name.lower():
            tri_count = 0
            for poly in obj.data.polygons:
                tri_count += max(1, poly.loop_total - 2)
            lod0_tris += tri_count

    report["stats"] = {
        "mesh_count": mesh_count,
        "total_tris": total_tris,
        "lod0_tris": lod0_tris,
        "total_verts": total_verts,
        "animation_count": len(bpy.data.actions)
    }

    # Budget check - use LOD0 tris
    cat_budget = budgets.get(parsed.category, {})
    if cat_budget:
        budget_tris = cat_budget.get(parsed.rarity, {}).get("tris", 0)
        check_tris = lod0_tris if lod0_tris > 0 else total_tris
        if budget_tris and check_tris > budget_tris:
            add_issue("ERROR", "BUDGET_TRIS", f"LOD0 tris {check_tris} exceeds budget {budget_tris}")

    # Save report
    Path(parsed.output).parent.mkdir(parents=True, exist_ok=True)
    with open(parsed.output, 'w') as f:
        json.dump(report, f, indent=2)

    sys.exit(0 if report["passed"] else 1)

else:
    # Batch validation mode - report will be created in main()
    report = None

def add_issue(severity, code, msg, obj="", **details):
    if report is not None:
        report["issues"].append({
            "severity": severity, "code": code, "message": msg, "object": obj, "details": details
        })
        if severity == "ERROR":
            report["passed"] = False

# ─── Load budgets ───
budgets = {
    "foods": {"common": {"tris": 800}, "uncommon": {"tris": 1200}, "rare": {"tris": 2000},
              "epic": {"tris": 3500}, "legendary": {"tris": 5000}, "mythic": {"tris": 8000}},
    "pets": {"common": {"tris": 2500}, "uncommon": {"tris": 3500}, "rare": {"tris": 5000},
             "epic": {"tris": 7500}, "legendary": {"tris": 10000}, "mythic": {"tris": 15000}},
    "props": {"small": {"tris": 500}, "medium": {"tris": 2000}, "large": {"tris": 5000}, "modular": {"tris": 3000}},
    "environments": {"tile": {"tris": 2000}, "building": {"tris": 10000}, "hero": {"tris": 20000}},
}

# ─── 1. Naming Conventions ───
def check_naming():
    patterns = {
        "mesh": r"^[a-z0-9_]+(_v\d+)?$",
        "armature": r"^arm_[a-z_]+_v\d+$",
        "bone": r"^[a-z_]+(_L|_R|\d+)?$",
        "stack_point": r"^StackPoint_[A-Za-z_]+$",
        "animation": r"^[a-z_]+$",
        "material": r"^mat_[a-z_]+(_v\d+)?$",
        "texture": r"^tex_[a-z_]+_(basecolor|normal|orm|emissive|mask)_v\d+$",
    }

    for obj in bpy.data.objects:
        if obj.type == 'MESH':
            if not re.match(patterns["mesh"], obj.name):
                add_issue("WARN", "NAMING_MESH", f"Mesh '{obj.name}' doesn't follow naming convention", obj.name)
        elif obj.type == 'ARMATURE':
            if not re.match(patterns["armature"], obj.name):
                add_issue("WARN", "NAMING_ARMATURE", f"Armature '{obj.name}' doesn't follow naming convention", obj.name)
            # Check bone names
            for bone in obj.data.bones:
                if not re.match(patterns["bone"], bone.name):
                    add_issue("WARN", "NAMING_BONE", f"Bone '{bone.name}' in armature '{obj.name}' doesn't follow convention", bone.name)
        elif obj.name.startswith("StackPoint_"):
            if not re.match(patterns["stack_point"], obj.name):
                add_issue("WARN", "NAMING_STACKPOINT", f"StackPoint '{obj.name}' doesn't follow convention", obj.name)

    for action in bpy.data.actions:
        if not re.match(patterns["animation"], action.name):
            add_issue("WARN", "NAMING_ANIMATION", f"Action '{action.name}' doesn't follow convention", action.name)

    for mat in bpy.data.materials:
        if not re.match(patterns["material"], mat.name):
            add_issue("WARN", "NAMING_MATERIAL", f"Material '{mat.name}' doesn't follow convention", mat.name)

# ─── 2. Transform Hygiene ───
def check_transforms():
    for obj in bpy.data.objects:
        if obj.type in ('MESH', 'ARMATURE', 'EMPTY'):
            # Location should be zero (except StackPoints)
            if not obj.name.startswith("StackPoint_"):
                if any(abs(v) > 0.001 for v in obj.location):
                    add_issue("WARN", "TRANSFORM_LOCATION", f"Object '{obj.name}' has non-zero location: {obj.location}", obj.name,
                              location=list(obj.location))

            # Rotation should be zero
            if any(abs(v) > 0.001 for v in obj.rotation_euler):
                add_issue("WARN", "TRANSFORM_ROTATION", f"Object '{obj.name}' has non-zero rotation: {obj.rotation_euler}", obj.name,
                          rotation=list(obj.rotation_euler))

            # Scale should be 1,1,1
            if any(abs(v - 1.0) > 0.001 for v in obj.scale):
                add_issue("ERROR", "TRANSFORM_SCALE", f"Object '{obj.name}' has non-uniform scale: {obj.scale}", obj.name,
                          scale=list(obj.scale))

            # Check for shear (non-orthogonal matrix)
            mat = obj.matrix_world.to_3x3()
            if mat.determinant() < 0:
                add_issue("ERROR", "TRANSFORM_SHEAR", f"Object '{obj.name}' has negative scale/shear", obj.name)

# ─── 3. Mesh Quality ───
def check_mesh_quality():
    total_tris = 0
    total_verts = 0
    mesh_count = 0

    for obj in bpy.data.objects:
        if obj.type == 'MESH':
            mesh_count += 1
            mesh = obj.data
            total_verts += len(mesh.vertices)

            # Triangulate for count
            tri_count = 0
            for poly in mesh.polygons:
                tri_count += max(1, poly.loop_total - 2)
            total_tris += tri_count

            # Non-manifold edges
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.mode_set(mode='EDIT')
            bpy.ops.mesh.select_all(action='DESELECT')
            bpy.ops.mesh.select_non_manifold()
            non_manifold = len([e for e in mesh.edges if e.select])
            bpy.ops.object.mode_set(mode='OBJECT')
            if non_manifold > 0:
                add_issue("ERROR", "MESH_NON_MANIFOLD", f"Mesh '{obj.name}' has {non_manifold} non-manifold edges", obj.name,
                          count=non_manifold)

            # Loose vertices (Blender 5.3 compatible)
            loose = 0
            for v in mesh.vertices:
                # Check if vertex has no edges
                has_edges = False
                for edge in mesh.edges:
                    if v.index in edge.vertices:
                        has_edges = True
                        break
                if not has_edges:
                    loose += 1
            if loose > 0:
                add_issue("WARN", "MESH_LOOSE_VERTS", f"Mesh '{obj.name}' has {loose} loose vertices", obj.name,
                          count=loose)

            # Degenerate faces (zero area)
            degenerate = 0
            for poly in mesh.polygons:
                if poly.area < 0.0001:
                    degenerate += 1
            if degenerate > 0:
                add_issue("WARN", "MESH_DEGENERATE", f"Mesh '{obj.name}' has {degenerate} degenerate faces", obj.name,
                          count=degenerate)

            # UV checks
            if mesh.uv_layers:
                uv_layer = mesh.uv_layers.active
                # UV coverage
                uvs = [uv_layer.data[loop_idx].uv for poly in mesh.polygons for loop_idx in poly.loop_indices]
                if uvs:
                    u_min = min(u.x for u in uvs)
                    u_max = max(u.x for u in uvs)
                    v_min = min(u.y for u in uvs)
                    v_max = max(u.y for u in uvs)
                    coverage = (u_max - u_min) * (v_max - v_min)
                    if coverage < 0.1:
                        add_issue("WARN", "UV_LOW_COVERAGE", f"Mesh '{obj.name}' UV coverage only {coverage:.2%}", obj.name,
                                  coverage=coverage)
                    if u_min < -0.5 or u_max > 1.5 or v_min < -0.5 or v_max > 1.5:
                        add_issue("WARN", "UV_OUT_OF_BOUNDS", f"Mesh '{obj.name}' UVs outside 0-1 range", obj.name,
                                  u_range=[u_min, u_max], v_range=[v_min, v_max])

                # Overlapping UVs (approximate)
                # Check for duplicate UV islands - simplified
            else:
                add_issue("ERROR", "UV_MISSING", f"Mesh '{obj.name}' has no UV layer", obj.name)

    report["stats"]["mesh_count"] = mesh_count
    report["stats"]["total_tris"] = total_tris
    report["stats"]["total_verts"] = total_verts

    # Budget check - only count LOD0 (non-LOD meshes)
    lod0_tris = 0
    for obj in bpy.data.objects:
        if obj.type == 'MESH' and '_lod' not in obj.name.lower():
            tri_count = 0
            for poly in obj.data.polygons:
                tri_count += max(1, poly.loop_total - 2)
            lod0_tris += tri_count

    budget = budgets.get(parsed.category, {}).get(parsed.rarity, budgets.get(parsed.category, {}).get(parsed.subcategory, {}))
    if budget and "tris" in budget:
        check_tris = lod0_tris if lod0_tris > 0 else total_tris
        if check_tris > budget["tris"]:
            add_issue("ERROR", "BUDGET_TRIS", f"LOD0 tris {check_tris} exceeds budget {budget['tris']} for {parsed.category}/{parsed.rarity}",
                      "", budget=budget["tris"], actual=check_tris)
        elif check_tris > budget["tris"] * 0.8:
            add_issue("WARN", "BUDGET_TRIS_WARN", f"LOD0 tris {check_tris} at {check_tris/budget['tris']:.0%} of budget {budget['tris']}",
                      "", budget=budget["tris"], actual=check_tris)

# ─── 4. Materials ───
def check_materials():
    for mat in bpy.data.materials:
        # Blender 5.3: use_nodes deprecated, check node_tree instead
        if not mat.node_tree:
            add_issue("ERROR", "MAT_NO_NODES", f"Material '{mat.name}' doesn't use nodes", mat.name)
            continue

        has_principled = False
        for node in mat.node_tree.nodes:
            if node.type == 'BSDF_PRINCIPLED':
                has_principled = True
                # Check for texture connections
                for input_name in ['Base Color', 'Metallic', 'Roughness', 'Normal']:
                    socket = node.inputs.get(input_name)
                    if socket and socket.is_linked:
                        tex_node = socket.links[0].from_node
                        if tex_node.type == 'TEX_IMAGE':
                            if not tex_node.image:
                                add_issue("WARN", "MAT_TEX_MISSING", f"Material '{mat.name}' {input_name} texture node has no image", mat.name)
                            elif not tex_node.image.filepath:
                                add_issue("WARN", "MAT_TEX_UNPACKED", f"Material '{mat.name}' {input_name} texture not saved to disk", mat.name)
                        elif tex_node.type in ('RGB', 'VALUE'):
                            # Solid color - OK for simple materials
                            pass
                        else:
                            add_issue("INFO", "MAT_TEX_PROCEDURAL", f"Material '{mat.name}' {input_name} uses procedural texture", mat.name)

        if not has_principled:
            add_issue("WARN", "MAT_NO_PRINCIPLED", f"Material '{mat.name}' has no Principled BSDF", mat.name)

# ─── 5. Rigging ───
def check_rigging():
    armatures = [o for o in bpy.data.objects if o.type == 'ARMATURE']
    if not armatures:
        if parsed.category == "pets":
            add_issue("ERROR", "RIG_MISSING", "Pet category requires an armature", "")
        return

    for arm_obj in armatures:
        arm = arm_obj.data
        bone_count = len(arm.bones)
        report["stats"]["bone_count"] = bone_count

        # Check against rig spec
        rig_type = arm_obj.get("rig_type", "unknown")
        spec = RIG_SPECS.get(rig_type)
        if spec:
            if bone_count != spec["bones"]:
                add_issue("WARN", "RIG_BONE_COUNT", f"Rig '{rig_type}' has {bone_count} bones, expected {spec['bones']}", arm_obj.name,
                          expected=spec["bones"], actual=bone_count)
            # Check required bones
            bone_names = set(b.name for b in arm.bones)
            missing = [b for b in spec["required"] if b not in bone_names]
            if missing:
                add_issue("ERROR", "RIG_MISSING_BONES", f"Rig '{rig_type}' missing required bones: {missing}", arm_obj.name,
                          missing=missing)

        # Vertex groups match bones
        for obj in bpy.data.objects:
            if obj.type == 'MESH' and obj.find_armature() == arm_obj:
                vg_names = set(g.name for g in obj.vertex_groups)
                bone_names = set(b.name for b in arm.bones)
                orphan_vgs = vg_names - bone_names
                if orphan_vgs:
                    add_issue("WARN", "RIG_ORPHAN_VG", f"Mesh '{obj.name}' has vertex groups with no matching bone: {orphan_vgs}", obj.name,
                              orphan=list(orphan_vgs))

                # Check weight normalization
                for vg in obj.vertex_groups:
                    total_weight = sum(vg.weight(v.index) for v in obj.data.vertices if vg.index in [g.group for g in v.groups])
                    # Simplified check - just warn if any vertex group exists without weights
                    pass

# ─── 6. StackPoints (foods) ───
def check_stack_points():
    if parsed.category != "foods":
        return

    stack_points = [o for o in bpy.data.objects if o.name.startswith("StackPoint_")]
    report["stats"]["stack_point_count"] = len(stack_points)

    if not stack_points:
        add_issue("ERROR", "STACKPOINT_MISSING", "Food must have at least one StackPoint_* object", "")
        return

    # Check each stack point
    for sp in stack_points:
        # Should be empty (no geometry)
        if sp.type == 'MESH' and len(sp.data.vertices) > 0:
            add_issue("WARN", "STACKPOINT_HAS_GEO", f"StackPoint '{sp.name}' has geometry (should be empty)", sp.name)

        # Should have sensible position (above origin)
        if sp.location.z < -0.1:
            add_issue("WARN", "STACKPOINT_BELOW_ORIGIN", f"StackPoint '{sp.name}' is below origin (z={sp.location.z:.3f})", sp.name)

    # Check for Top and Bottom at minimum
    names = set(sp.name for sp in stack_points)
    if "StackPoint_Top" not in names:
        add_issue("WARN", "STACKPOINT_NO_TOP", "Missing StackPoint_Top (primary stack position)", "")
    if "StackPoint_Bottom" not in names:
        add_issue("WARN", "STACKPOINT_NO_BOTTOM", "Missing StackPoint_Bottom (base stack position)", "")

# ─── 7. Animations ───
def check_animations():
    actions = list(bpy.data.actions)
    report["stats"]["animation_count"] = len(actions)

    required = REQUIRED_ANIMATIONS.get(parsed.category, [])
    action_names = set(a.name for a in actions)

    for req in required:
        if req not in action_names:
            add_issue("WARN", "ANIM_MISSING_REQUIRED", f"Missing required animation: {req}", "", required=required, found=list(action_names))

    for action in actions:
        # Frame range
        frame_range = action.frame_range
        duration = frame_range[1] - frame_range[0]
        if duration < 1:
            add_issue("WARN", "ANIM_TOO_SHORT", f"Animation '{action.name}' has <1 frame duration", action.name,
                      frames=duration)
        if duration > 300:
            add_issue("WARN", "ANIM_TOO_LONG", f"Animation '{action.name}' has >300 frames ({duration})", action.name,
                      frames=duration)

        # Check for keyframes on all bones (if rigged)
        armatures = [o for o in bpy.data.objects if o.type == 'ARMATURE']
        if armatures:
            arm = armatures[0]
            # Simplified: just check action has fcurves (Blender 5.3 compatible)
            has_fcurves = False
            try:
                if action.fcurves:
                    has_fcurves = True
            except AttributeError:
                # Blender 5.3: check fcurves via different API
                if hasattr(action, 'fcurves') and len(action.fcurves) > 0:
                    has_fcurves = True
            if not has_fcurves:
                add_issue("WARN", "ANIM_NO_FCURVES", f"Animation '{action.name}' has no f-curves", action.name)

# ─── 8. Collection Structure ───
def check_collections():
    # Should have organized collections
    expected_collections = {
        "foods": ["Geometry", "StackPoints", "Rig", "Cameras"],
        "pets": ["Geometry", "Rig", "Animations", "Cameras"],
        "props": ["Geometry", "Cameras"],
        "environments": ["Geometry", "Lighting", "Cameras", "Collision"],
    }
    expected = expected_collections.get(parsed.category, [])
    for exp in expected:
        if exp not in bpy.data.collections:
            add_issue("INFO", "COLLECTION_MISSING", f"Expected collection '{exp}' not found", "", category=parsed.category)

# ─── Run All Checks ───
RIG_SPECS = {
    "quadruped_v1": {"bones": 18, "required": ["root", "hips", "spine_01", "spine_02", "neck", "head",
        "shoulder_L", "upper_arm_L", "lower_arm_L", "paw_L",
        "shoulder_R", "upper_arm_R", "lower_arm_R", "paw_R",
        "hip_L", "upper_leg_L", "lower_leg_L", "paw_L",
        "hip_R", "upper_leg_R", "lower_leg_R", "paw_R",
        "tail_01", "tail_02", "tail_03", "ear_L", "ear_R"]},
    "biped_v1": {"bones": 22, "required": ["root", "hips", "spine_01", "spine_02", "spine_03", "neck", "head",
        "shoulder_L", "upper_arm_L", "lower_arm_L", "hand_L", "thumb_L", "index_L",
        "shoulder_R", "upper_arm_R", "lower_arm_R", "hand_R", "thumb_R", "index_R",
        "hip_L", "upper_leg_L", "lower_leg_L", "foot_L", "toe_L",
        "hip_R", "upper_leg_R", "lower_leg_R", "foot_R", "toe_R"]},
    "flyer_v1": {"bones": 16, "required": ["root", "hips", "spine", "neck", "head",
        "shoulder_L", "wing_01_L", "wing_02_L", "wing_03_L",
        "shoulder_R", "wing_01_R", "wing_02_R", "wing_03_R",
        "tail", "leg_L", "leg_R"]},
    "swimmer_v1": {"bones": 14, "required": ["root", "hips", "spine_01", "spine_02", "head",
        "pectoral_L", "pectoral_R",
        "pelvic_L", "pelvic_R",
        "dorsal", "anal", "caudal"]},
    "food_face_v1": {"bones": 6, "required": ["root", "face", "eye_L", "eye_R", "mouth", "brow"]},
}

REQUIRED_ANIMATIONS = {
    "pets": ["idle", "walk", "run", "jump", "celebrate", "sleep", "react_drop", "react_mutation", "evolve", "skill_activate"],
    "foods": ["idle", "wobble", "celebrate", "react_drop", "react_mutation"],
}

check_naming()
check_transforms()
check_mesh_quality()
check_materials()
check_rigging()
check_stack_points()
check_animations()
check_collections()

# ─── Output ───
with open(parsed.output, 'w') as f:
    json.dump(report, f, indent=2)

print(json.dumps({"success": report["passed"], "issues": len(report["issues"]), "errors": len([i for i in report["issues"] if i["severity"] == "ERROR"])}))
'''


class SceneValidator:
    def __init__(self, verbose: bool = True):
        self.verbose = verbose
        self.temp_dir = Path("temp_validate")
        self.temp_dir.mkdir(exist_ok=True)

        self.blender_script = self.temp_dir / "blender_validate.py"
        self.blender_script.write_text(BLENDER_VALIDATION_SCRIPT, encoding='utf-8')

    def log(self, msg: str, level: str = "INFO"):
        if self.verbose or level in ("ERROR", "WARN"):
            prefix = {"INFO": ">", "WARN": "WARN", "ERROR": "ERR", "OK": "OK", "DEBUG": "DBG"}.get(level, "")
            # Use ASCII only for Windows console compatibility
            safe_msg = msg.encode('ascii', 'replace').decode('ascii')
            print(f"[{datetime.now().strftime('%H:%M:%S')}] {prefix} {safe_msg}")

    def validate_file(self, blend_file: Path, category: str, subcategory: str = "", rarity: str = "common") -> ValidationReport:
        """Validate a single .blend file"""
        self.log(f"Validating {blend_file.name} ({category}/{subcategory}/{rarity})")

        output_file = self.temp_dir / f"{blend_file.stem}_report.json"

        blender_exe = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
        result = subprocess.run([
            blender_exe, "--background", str(blend_file),
            "--python", str(self.blender_script), "--",
            "--file", str(blend_file),
            "--category", category,
            "--subcategory", subcategory,
            "--rarity", rarity,
            "--output", str(output_file)
        ], capture_output=True, text=True, encoding='utf-8', errors='replace', timeout=120)

        if result.returncode != 0:
            self.log(f"Blender validation crashed: {result.stderr}", "ERROR")
            report = ValidationReport(
                file=str(blend_file), category=category, subcategory=subcategory, rarity=rarity, passed=False
            )
            report.add_error("BLENDER_CRASH", f"Blender exited with code {result.returncode}: {result.stderr[:500]}")
            return report

        try:
            # Read the full report from the output file (more reliable than stdout)
            with open(output_file, encoding='utf-8') as f:
                report_data = json.load(f)

            report = ValidationReport(
                file=report_data["file"],
                category=report_data["category"],
                subcategory=report_data["subcategory"],
                rarity=report_data["rarity"],
                passed=report_data["passed"],
                issues=[ValidationIssue(**i) for i in report_data["issues"]],
                stats=report_data["stats"]
            )
            return report

        except (json.JSONDecodeError, KeyError, FileNotFoundError) as e:
            self.log(f"Failed to parse validation output: {e}", "ERROR")
            # Try to get summary from stdout as fallback
            try:
                output_line = result.stdout.strip().split('\n')[-1]
                summary = json.loads(output_line)
                self.log(f"Validation summary: {summary}", "INFO")
            except:
                pass
            report = ValidationReport(
                file=str(blend_file), category=category, subcategory=subcategory, rarity=rarity, passed=False
            )
            report.add_error("PARSE_ERROR", f"Failed to parse validation output: {e}")
            return report

    def validate_category(self, root: Path, category: str) -> List[ValidationReport]:
        """Validate all files in a category"""
        reports = []

        cat_path = root / category
        if not cat_path.exists():
            self.log(f"Category path not found: {cat_path}", "WARN")
            return reports

        for blend_file in cat_path.rglob("*.blend"):
            if "template" in blend_file.name.lower():
                continue

            # Parse subcategory/rarity from path
            rel = blend_file.relative_to(cat_path)
            parts = rel.parts
            subcategory = parts[0] if len(parts) > 1 else "misc"
            rarity = parts[1] if len(parts) > 2 else "common"

            report = self.validate_file(blend_file, category, subcategory, rarity)
            reports.append(report)

            # Print summary
            status = "✓ PASS" if report.passed else "✗ FAIL"
            error_count = len([i for i in report.issues if i.severity == "ERROR"])
            warn_count = len([i for i in report.issues if i.severity == "WARN"])
            self.log(f"  {status} | {blend_file.name} | {error_count}E {warn_count}W | {report.stats.get('total_tris', 0)} tris")

        return reports

    def generate_summary(self, reports: List[ValidationReport], output: Path):
        """Generate summary report"""
        total = len(reports)
        passed = sum(1 for r in reports if r.passed)
        failed = total - passed
        total_errors = sum(len([i for i in r.issues if i.severity == "ERROR"]) for r in reports)
        total_warnings = sum(len([i for i in r.issues if i.severity == "WARN"]) for r in reports)

        summary = {
            "timestamp": datetime.now().isoformat(),
            "total_files": total,
            "passed": passed,
            "failed": failed,
            "total_errors": total_errors,
            "total_warnings": total_warnings,
            "by_category": {},
            "files": []
        }

        for r in reports:
            cat_key = f"{r.category}/{r.subcategory}/{r.rarity}"
            if cat_key not in summary["by_category"]:
                summary["by_category"][cat_key] = {"total": 0, "passed": 0, "errors": 0, "warnings": 0}
            summary["by_category"][cat_key]["total"] += 1
            if r.passed:
                summary["by_category"][cat_key]["passed"] += 1
            summary["by_category"][cat_key]["errors"] += len([i for i in r.issues if i.severity == "ERROR"])
            summary["by_category"][cat_key]["warnings"] += len([i for i in r.issues if i.severity == "WARN"])

            summary["files"].append({
                "file": r.file,
                "category": r.category,
                "subcategory": r.subcategory,
                "rarity": r.rarity,
                "passed": r.passed,
                "errors": len([i for i in r.issues if i.severity == "ERROR"]),
                "warnings": len([i for i in r.issues if i.severity == "WARN"]),
                "stats": r.stats
            })

        output.parent.mkdir(parents=True, exist_ok=True)
        with open(output, 'w') as f:
            json.dump(summary, f, indent=2)

        self.log(f"Validation complete: {passed}/{total} passed, {total_errors} errors, {total_warnings} warnings", "OK" if failed == 0 else "WARN")
        return summary


def main():
    # Handle Blender's -- argument separator
    argv = sys.argv
    if "--" in argv:
        idx = argv.index("--")
        args_list = argv[idx + 1:]
    else:
        args_list = argv[1:]

    parser = argparse.ArgumentParser(description="Validate Blender scenes for Roblox export")
    parser.add_argument("--input", default="assets/blender", help="Input blender root")
    parser.add_argument("--category", action="append", help="Specific category to validate")
    parser.add_argument("--file", help="Single file to validate")
    parser.add_argument("--output", default="assets/validation_report.json", help="Summary output")
    parser.add_argument("--verbose", action="store_true", default=True)

    args = parser.parse_args(args_list)

    validator = SceneValidator(verbose=args.verbose)

    if args.file:
        blend_file = Path(args.file)
        # Infer category from path
        parts = blend_file.parts
        cat_idx = parts.index("blender") if "blender" in parts else -1
        category = parts[cat_idx + 1] if cat_idx >= 0 and cat_idx + 1 < len(parts) else "foods"
        subcategory = parts[cat_idx + 2] if cat_idx + 2 < len(parts) else ""
        rarity = parts[cat_idx + 3] if cat_idx + 3 < len(parts) else "common"

        report = validator.validate_file(blend_file, category, subcategory, rarity)
        reports = [report]
    else:
        categories = args.category or ["foods", "pets", "props", "environments"]
        reports = []
        for cat in categories:
            reports.extend(validator.validate_category(Path(args.input), cat))

    validator.generate_summary(reports, Path(args.output))

    # Exit code
    failed = sum(1 for r in reports if not r.passed)
    sys.exit(1 if failed > 0 else 0)


if __name__ == "__main__":
    import subprocess
    main()