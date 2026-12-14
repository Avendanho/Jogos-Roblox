#!/usr/bin/env python3
"""
generate_manifest.py — Consolidate per-asset manifest entries into master manifest.json

Usage:
    python generate_manifest.py --input assets/exported --output assets/exported/manifest.json
    python generate_manifest.py --input assets/exported --category foods --output assets/exported/manifest_foods.json

Features:
    - Merges individual asset entries (from export_all.py)
    - Computes cross-asset statistics
    - Validates manifest completeness
    - Generates Luau AssetManifest module
    - Creates mutation variant mappings
    - Outputs Studio import checklist
"""

import argparse
import json
import sys
from pathlib import Path
from typing import Dict, List, Optional, Any, Set
from dataclasses import dataclass, asdict, field
from datetime import datetime
from collections import defaultdict


@dataclass
class ManifestStats:
    total_assets: int = 0
    by_category: Dict[str, int] = field(default_factory=lambda: defaultdict(int))
    by_rarity: Dict[str, int] = field(default_factory=lambda: defaultdict(int))
    by_subcategory: Dict[str, int] = field(default_factory=lambda: defaultdict(int))
    total_tris: int = 0
    total_verts: int = 0
    total_textures: int = 0
    total_animations: int = 0
    rigged_assets: int = 0
    assets_with_stackpoints: int = 0
    polycount_budget_usage: Dict[str, float] = field(default_factory=dict)
    missing_animation_ids: int = 0
    missing_materials: int = 0


class ManifestGenerator:
    def __init__(self, input_root: Path, verbose: bool = True):
        self.input_root = Path(input_root)
        self.verbose = verbose
        self.assets: Dict[str, Dict] = {}
        self.stats = ManifestStats()

    def log(self, msg: str, level: str = "INFO"):
        if self.verbose or level in ("ERROR", "WARN"):
            prefix = {"INFO": ">>", "WARN": "!!", "ERROR": "XX", "OK": "OK", "DEBUG": ".."}.get(level, "::")
            print(f"[{datetime.now().strftime('%H:%M:%S')}] {prefix} {msg}")

    def discover_entries(self) -> List[Path]:
        """Find all manifest entry files"""
        entries = []
        # Check if input is a master manifest.json file
        if self.input_root.is_file() and self.input_root.suffix == '.json':
            return [self.input_root]
        for cat in ["foods", "pets", "props", "environments", "mutations"]:
            cat_path = self.input_root / cat
            if cat_path.exists():
                entries.extend(cat_path.rglob("*_entry.json"))
        return sorted(entries)

    def load_asset_entry(self, entry_file: Path) -> List[Dict]:
        """Load and validate asset entries (supports both individual and master manifest)"""
        try:
            with open(entry_file) as f:
                data = json.load(f)

            # If master manifest with "assets" key, return all entries
            if "assets" in data:
                return list(data["assets"].values())

            # Single entry
            required = ["asset_id", "name", "category", "mesh_file", "tri_count"]
            for field in required:
                if field not in data:
                    self.log(f"Missing required field '{field}' in {entry_file}", "ERROR")
                    return []

            return [data]
        except Exception as e:
            self.log(f"Failed to load {entry_file}: {e}", "ERROR")
            return []

    def process_entries(self):
        """Load all entries and compute stats"""
        entry_files = self.discover_entries()
        self.log(f"Found {len(entry_files)} manifest file(s)")

        for entry_file in entry_files:
            entries = self.load_asset_entry(entry_file)
            for data in entries:
                asset_id = data["asset_id"]
                self.assets[asset_id] = data

                # Update stats
                self.stats.total_assets += 1
                self.stats.by_category[data["category"]] += 1
                self.stats.by_rarity[data.get("rarity", "common")] += 1
                self.stats.by_subcategory[data.get("subcategory", "misc")] += 1
                self.stats.total_tris += data.get("tri_count", 0)
                self.stats.total_verts += data.get("vertex_count", 0)
                self.stats.total_animations += len(data.get("animations", {}))
                if data.get("rig_type"):
                    self.stats.rigged_assets += 1
                if data.get("stack_points"):
                    self.stats.assets_with_stackpoints += 1
                if not data.get("animation_ids"):
                    self.stats.missing_animation_ids += len(data.get("animations", {}))
                if not data.get("materials"):
                    self.stats.missing_materials += 1

        # Budget usage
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
            },
            "mutations": {
                "common": {"tris": 1500, "verts": 1000, "bones": 0, "textures": 2},
                "uncommon": {"tris": 2500, "verts": 1500, "bones": 0, "textures": 3},
                "rare": {"tris": 4000, "verts": 2500, "bones": 0, "textures": 4},
                "epic": {"tris": 6000, "verts": 4000, "bones": 0, "textures": 5},
                "legendary": {"tris": 8000, "verts": 5000, "bones": 0, "textures": 6},
            },
        }
        for cat, rarities in BUDGETS.items():
            cat_assets = [a for a in self.assets.values() if a["category"] == cat]
            if cat_assets:
                total_tris = sum(a.get("tri_count", 0) for a in cat_assets)
                avg_tris = total_tris / len(cat_assets) if cat_assets else 0
                max_budget = max(r.get("tris", 0) for r in rarities.values())
                self.stats.polycount_budget_usage[cat] = avg_tris / max_budget if max_budget > 0 else 0

        self.log(f"Loaded {self.stats.total_assets} assets", "OK")

    def validate_completeness(self) -> List[str]:
        """Check for common issues"""
        issues = []

        # Check for duplicate asset_ids
        seen = set()
        for aid in self.assets:
            if aid in seen:
                issues.append(f"Duplicate asset_id: {aid}")
            seen.add(aid)

        # Foods without stack points
        for aid, asset in self.assets.items():
            if asset["category"] == "foods" and not asset.get("stack_points"):
                issues.append(f"Food missing stack points: {aid}")

            # Pets without rig
            if asset["category"] == "pets" and not asset.get("rig_type"):
                issues.append(f"Pet missing rig: {aid}")

            # Missing mesh file - look in export directory
            export_root = self.input_root.parent if self.input_root.is_file() else self.input_root
            mesh_path = export_root / asset["category"] / asset.get("subcategory", "") / asset["mesh_file"]
            if not mesh_path.exists():
                # Try alternate paths
                found = False
                for alt in [export_root / asset["mesh_file"],
                           export_root / asset["category"] / asset["mesh_file"]]:
                    if alt.exists():
                        found = True
                        break
                if not found:
                    issues.append(f"Mesh file not found: {asset['mesh_file']} for {aid}")

        # Animation ID completeness
        for aid, asset in self.assets.items():
            anims = asset.get("animations", {})
            anim_ids = asset.get("animation_ids", {})
            for anim_name in anims:
                if anim_name not in anim_ids:
                    issues.append(f"Missing AnimationId for {aid}.{anim_name}")

        return issues

    def build_mutation_map(self) -> Dict[str, Dict[str, str]]:
        """Build mutation variant mapping: {base_asset_id: {mutation_id: variant_asset_id}}"""
        mutation_map = defaultdict(dict)

        for aid, asset in self.assets.items():
            # Check if this is a variant (has mutation in metadata or name)
            meta = asset.get("metadata", {})
            base_id = meta.get("base_asset_id")
            mutation = meta.get("mutation")

            if base_id and mutation:
                mutation_map[base_id][mutation] = aid

            # Also check name pattern: category_subcat_rarity_name_mutation
            parts = aid.split("_")
            if len(parts) >= 5:
                # Last part might be mutation
                potential_mutation = parts[-1]
                known_mutations = {"golden", "diamond", "rainbow", "toxic", "frozen", "electric",
                                   "cosmic", "glitched", "shadow", "celestial", "infernal",
                                   "neon", "crystal", "void", "prismatic", "transcendent"}
                if potential_mutation in known_mutations:
                    base = "_".join(parts[:-1])
                    if base in self.assets:
                        mutation_map[base][potential_mutation] = aid

        return dict(mutation_map)

    def build_pet_evolution_map(self) -> Dict[str, List[str]]:
        """Build pet evolution chains from metadata"""
        evo_map = defaultdict(list)

        for aid, asset in self.assets.items():
            if asset["category"] != "pets":
                continue
            meta = asset.get("metadata", {})
            evolves_from = meta.get("evolves_from")
            if evolves_from:
                evo_map[evolves_from].append(aid)

        return dict(evo_map)

    def generate_luau_module(self, output_path: Path):
        """Generate Luau AssetManifest module for runtime use"""
        self.log("Generating Luau AssetManifest module...")

        lines = [
            "--!strict",
            "-- Auto-generated by generate_manifest.py",
            f"-- Generated: {datetime.now().isoformat()}",
            "",
            "local AssetManifest = {}",
            "",
            "AssetManifest.Version = 1",
            f'AssetManifest.Generated = "{datetime.now().isoformat()}"',
            "",
            "-- Asset ID -> Asset Data",
            "AssetManifest.Assets = {",
        ]

        for aid, asset in sorted(self.assets.items()):
            lines.append(f'	["{aid}"] = {{')
            lines.append(f'		name = "{asset["name"]}",')
            lines.append(f'		category = "{asset["category"]}",')
            lines.append(f'		subcategory = "{asset.get("subcategory", "")}",')
            lines.append(f'		rarity = "{asset.get("rarity", "common")}",')
            lines.append(f'		mesh = "{asset["mesh_file"]}",')
            lines.append(f'		triCount = {asset.get("tri_count", 0)},')

            # Stack points
            if asset.get("stack_points"):
                lines.append("		stackPoints = {")
                for sp in asset["stack_points"]:
                    lines.append(f'			{{ name = "{sp["name"]}", position = Vector3.new({sp["position"][0]}, {sp["position"][1]}, {sp["position"][2]}) }},')
                lines.append("		},")

            # Rig
            if asset.get("rig_type"):
                lines.append(f'		rigType = "{asset["rig_type"]}",')
                if asset.get("bone_names"):
                    lines.append("		boneNames = {")
                    for bn in asset["bone_names"]:
                        lines.append(f'			"{bn}",')
                    lines.append("		},")

            # Animations
            if asset.get("animations"):
                lines.append("		animations = {")
                for aname, afile in asset["animations"].items():
                    anim_id = asset.get("animation_ids", {}).get(aname, "")
                    lines.append(f'			{aname} = {{ file = "{afile}", animationId = "{anim_id}" }},')
                lines.append("		},")

            # Materials
            if asset.get("materials"):
                lines.append("		materials = {")
                for mat in asset["materials"]:
                    lines.append(f'			{{ name = "{mat["name"]}", surfaceAppearance = {{',)
                    sa = mat.get("surface_appearance", {})
                    for k, v in sa.items():
                        if isinstance(v, list):
                            lines.append(f'				{k} = {{ {v[0]}, {v[1]}, {v[2]} }},')
                        else:
                            lines.append(f'				{k} = "{v}",')
                    lines.append("			} }},")
                lines.append("		},")

            # Variants
            if asset.get("variants"):
                lines.append("		variants = {")
                for mut, vfile in asset["variants"].items():
                    lines.append(f'			{mut} = "{vfile}",')
                lines.append("		},")

            # Tags
            if asset.get("tags"):
                lines.append("		tags = {")
                for tag in asset["tags"]:
                    lines.append(f'			"{tag}",')
                lines.append("		},")

            lines.append("	},")

        lines.extend([
            "}",
            "",
            "-- Category -> [Asset IDs]",
            "AssetManifest.ByCategory = {",
        ])

        by_cat = defaultdict(list)
        for aid, asset in self.assets.items():
            by_cat[asset["category"]].append(aid)

        for cat, aids in sorted(by_cat.items()):
            lines.append(f'	{cat} = {{')
            for aid in sorted(aids):
                lines.append(f'		"{aid}",')
            lines.append("	},")

        lines.extend([
            "}",
            "",
            "-- Mutation variants",
            "AssetManifest.MutationVariants = {",
        ])

        mut_map = self.build_mutation_map()
        for base, variants in sorted(mut_map.items()):
            lines.append(f'	["{base}"] = {{')
            for mut, var_aid in sorted(variants.items()):
                lines.append(f'		{mut} = "{var_aid}",')
            lines.append("	},")

        lines.extend([
            "}",
            "",
            "-- Pet evolution chains",
            "AssetManifest.PetEvolutions = {",
        ])

        evo_map = self.build_pet_evolution_map()
        for base, evos in sorted(evo_map.items()):
            lines.append(f'	["{base}"] = {{')
            for ev in sorted(evos):
                lines.append(f'		"{ev}",')
            lines.append("	},")

        lines.extend([
            "}",
            "",
            "-- Lookup helpers",
            "function AssetManifest.Get(assetId: string)",
            '	return AssetManifest.Assets[assetId]',
            "end",
            "",
            "function AssetManifest.GetByCategory(category: string)",
            '	return AssetManifest.ByCategory[category] or {}',
            "end",
            "",
            "function AssetManifest.GetMutationVariant(baseId: string, mutation: string)",
            '	local variants = AssetManifest.MutationVariants[baseId]',
            '	return variants and variants[mutation]',
            "end",
            "",
            "function AssetManifest.GetPetEvolutions(baseId: string)",
            '	return AssetManifest.PetEvolutions[baseId] or {}',
            "end",
            "",
            "return AssetManifest",
        ])

        output_path.parent.mkdir(parents=True, exist_ok=True)
        output_path.write_text("\n".join(lines))
        self.log(f"Luau module written: {output_path}", "OK")

    def generate_studio_checklist(self, output_path: Path):
        """Generate Studio import checklist"""
        self.log("Generating Studio import checklist...")

        lines = [
            "# Roblox Studio Import Checklist",
            f"Generated: {datetime.now().isoformat()}",
            f"Total Assets: {self.stats.total_assets}",
            "",
            "## Import Order",
            "1. Upload all textures (BaseColor, Normal, ORM, Emission) → Get AssetIds",
            "2. Upload all GLB meshes → Get MeshIds",
            "3. Upload all Animation GLBs → Get AnimationIds",
            "4. Create SurfaceAppearances with texture AssetIds",
            "5. Apply SurfaceAppearances to MeshParts",
            "6. Import AnimationIds into AssetManifest module",
            "7. Test in-game with FoodFactory/PetFactory",
            "",
            "## Asset Upload Checklist",
        ]

        # Group by category
        by_cat = defaultdict(list)
        for aid, asset in self.assets.items():
            by_cat[asset["category"]].append((aid, asset))

        for cat in ["foods", "pets", "props", "environments", "mutations"]:
            if cat not in by_cat:
                continue
            lines.append(f"\n### {cat.title()} ({len(by_cat[cat])} assets)")
            for aid, asset in sorted(by_cat[cat]):
                lines.append(f"- [ ] **{aid}** ({asset.get('rarity', 'common')})")
                lines.append(f"  - Mesh: `{asset['mesh_file']}` ({asset.get('tri_count', 0)} tris)")
                if asset.get("materials"):
                    lines.append(f"  - Materials: {len(asset['materials'])} SurfaceAppearances needed")
                if asset.get("animations"):
                    lines.append(f"  - Animations: {len(asset['animations'])} AnimationIds needed")
                    for aname in asset["animations"]:
                        lines.append(f"    - [ ] {aname}")
                if asset.get("stack_points"):
                    lines.append(f"  - StackPoints: {len(asset['stack_points'])} defined")

        # Texture upload list
        lines.append("\n## Texture Upload List")
        textures = set()
        for asset in self.assets.values():
            for mat in asset.get("materials", []):
                sa = mat.get("surface_appearance", {})
                for k, v in sa.items():
                    if isinstance(v, str) and v:
                        textures.add(v)

        for tex in sorted(textures):
            lines.append(f"- [ ] {tex}")

        lines.append("\n## Animation Upload List")
        for aid, asset in self.assets.items():
            for aname, afile in asset.get("animations", {}).items():
                lines.append(f"- [ ] {aid}.{aname} → `{afile}`")

        output_path.parent.mkdir(parents=True, exist_ok=True)
        output_path.write_text("\n".join(lines), encoding='utf-8')
        self.log(f"Studio checklist written: {output_path}", "OK")

    def write_master_manifest(self, output_path: Path):
        """Write consolidated manifest.json"""
        mutation_map = self.build_mutation_map()
        evo_map = self.build_pet_evolution_map()

        manifest = {
            "version": "1.0",
            "generated": datetime.now().isoformat(),
            "generator": "generate_manifest.py",
            "stats": asdict(self.stats),
            "assets": self.assets,
            "mutationVariants": mutation_map,
            "petEvolutions": evo_map,
            "categories": {
                cat: {
                    "count": len([a for a in self.assets.values() if a["category"] == cat]),
                    "subcategories": list(set(a.get("subcategory", "") for a in self.assets.values() if a["category"] == cat)),
                    "rarities": list(set(a.get("rarity", "") for a in self.assets.values() if a["category"] == cat)),
                }
                for cat in ["foods", "pets", "props", "environments", "mutations"]
                if any(a["category"] == cat for a in self.assets.values())
            }
        }

        output_path.parent.mkdir(parents=True, exist_ok=True)
        with open(output_path, 'w') as f:
            json.dump(manifest, f, indent=2)

        self.log(f"Master manifest written: {output_path}", "OK")

    def run(self, output_manifest: Path, output_luau: Path = None, output_checklist: Path = None):
        """Main entry point"""
        self.process_entries()

        issues = self.validate_completeness()
        if issues:
            self.log("Validation issues found:", "WARN")
            for issue in issues:
                self.log(f"  - {issue}", "WARN")
        else:
            self.log("All validation checks passed", "OK")

        self.write_master_manifest(output_manifest)

        if output_luau:
            self.generate_luau_module(output_luau)

        if output_checklist:
            self.generate_studio_checklist(output_checklist)

        # Print summary
        self.log("=== MANIFEST SUMMARY ===")
        self.log(f"Total Assets: {self.stats.total_assets}")
        self.log(f"  Foods: {self.stats.by_category.get('foods', 0)}")
        self.log(f"  Pets: {self.stats.by_category.get('pets', 0)}")
        self.log(f"  Props: {self.stats.by_category.get('props', 0)}")
        self.log(f"  Environments: {self.stats.by_category.get('environments', 0)}")
        self.log(f"Total Tris: {self.stats.total_tris:,}")
        self.log(f"Total Animations: {self.stats.total_animations}")
        self.log(f"Rigged Assets: {self.stats.rigged_assets}")
        self.log(f"Assets with StackPoints: {self.stats.assets_with_stackpoints}")
        self.log(f"Missing AnimationIds: {self.stats.missing_animation_ids}")
        self.log(f"Validation Issues: {len(issues)}")


def main():
    # Handle Blender's -- argument separator
    argv = sys.argv
    if "--" in argv:
        idx = argv.index("--")
        args_list = argv[idx + 1:]
    else:
        args_list = argv[1:]

    parser = argparse.ArgumentParser(description="Generate master manifest from asset entries")
    parser.add_argument("--input", default="assets/exported", help="Exported assets root")
    parser.add_argument("--output", default="assets/exported/manifest.json", help="Master manifest output")
    parser.add_argument("--luau", default="src/shared/AssetManifest.luau", help="Luau module output")
    parser.add_argument("--checklist", default="assets/exported/STUDIO_CHECKLIST.md", help="Studio checklist output")
    parser.add_argument("--verbose", action="store_true", default=True)

    args = parser.parse_args(args_list)

    generator = ManifestGenerator(Path(args.input), verbose=args.verbose)
    generator.run(
        output_manifest=Path(args.output),
        output_luau=Path(args.luau),
        output_checklist=Path(args.checklist)
    )


if __name__ == "__main__":
    main()