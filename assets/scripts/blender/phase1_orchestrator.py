#!/usr/bin/env python3
"""
Phase 1 Master Orchestrator
Runs all factories in sequence with validation checkpoints.

Usage:
    python phase1_orchestrator.py --all
    python phase1_orchestrator.py --factory foods --tier common
    python phase1_orchestrator.py --factory pets --archetype quadruped
    python phase1_orchestrator.py --factory mutations --tier rare
    python phase1_orchestrator.py --factory environments --component sectors
"""

import subprocess
import sys
import os
import argparse
from pathlib import Path
from datetime import datetime

BASE_DIR = r"C:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox"
SCRIPTS_DIR = Path(BASE_DIR) / "assets" / "scripts" / "blender"
BLENDER_EXE = r"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"

FACTORIES = {
    "components": {
        "script": "create_component_library_batch.py",
        "description": "Generate component library (eyes, mouths, accessories)",
        "args": ["--type"],
        "default_type": "all",
    },
    "foods": {
        "script": "phase1_food_factory.py",
        "description": "Food Factory batch production",
        "args": ["tier"],
        "tiers": ["common", "uncommon", "rare", "epic", "legendary", "mythic"],
    },
    "pets": {
        "script": "phase1_pet_factory.py",
        "description": "Pet Factory batch production",
        "args": ["archetype"],
        "archetypes": ["quadruped", "biped", "flyer", "swimmer"],
    },
    "mutations": {
        "script": "phase1_mutation_factory.py",
        "description": "Mutation Factory batch production",
        "args": ["tier"],
        "tiers": ["common", "uncommon", "rare", "epic", "legendary"],
    },
    "environments": {
        "script": "phase1_environment_factory.py",
        "description": "Environment Factory batch production",
        "args": ["component"],
        "components": ["sectors", "restaurants", "hazards", "gondolas", "all"],
    },
}

VALIDATION_SCRIPT = SCRIPTS_DIR / "validate_scene.py"
EXPORT_SCRIPT = SCRIPTS_DIR / "export_all.py"
MANIFEST_SCRIPT = SCRIPTS_DIR / "generate_manifest.py"

def run_command(cmd, description, cwd=None):
    """Run a command and return success status"""
    print(f"\n{'='*60}")
    print(f"RUNNING: {description}")
    print(f"CMD: {' '.join(cmd)}")
    print(f"{'='*60}")

    try:
        result = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='replace', cwd=cwd or BASE_DIR, timeout=600)
        if result.returncode == 0:
            print(f"✅ SUCCESS: {description}")
            if result.stdout:
                # Print last 10 lines
                lines = result.stdout.strip().split('\n')
                for line in lines[-10:]:
                    print(f"  {line}")
            return True
        else:
            print(f"❌ FAILED: {description}")
            print(f"Return code: {result.returncode}")
            if result.stderr:
                print(f"STDERR: {result.stderr[-2000:]}")
            if result.stdout:
                print(f"STDOUT: {result.stdout[-2000:]}")
            return False
    except subprocess.TimeoutExpired:
        print(f"⏱️ TIMEOUT: {description}")
        return False
    except Exception as e:
        print(f"💥 ERROR: {description} - {e}")
        return False

def validate_category(category: str):
    """Validate a category of assets"""
    print(f"\n🔍 Validating {category}...")
    cmd = [BLENDER_EXE, "-b", "-P", str(VALIDATION_SCRIPT), "--", "--category", category, "--input", f"{BASE_DIR}/assets/blender"]
    return run_command(cmd, f"Validate {category}")

def export_all():
    """Export all assets to GLB"""
    print("\n📦 Exporting all assets...")
    cmd = [BLENDER_EXE, "-b", "-P", str(EXPORT_SCRIPT), "--", "--input", f"{BASE_DIR}/assets/blender", "--output", f"{BASE_DIR}/assets/exported", "--manifest", f"{BASE_DIR}/assets/exported/manifest.json"]
    return run_command(cmd, "Export all assets")

def generate_manifest():
    """Generate master manifest"""
    print("\n📋 Generating manifest...")
    cmd = [BLENDER_EXE, "-b", "-P", str(MANIFEST_SCRIPT), "--", "--input", f"{BASE_DIR}/assets/exported", "--output", f"{BASE_DIR}/assets/exported/manifest.json"]
    return run_command(cmd, "Generate manifest")

def run_factory(factory_name: str, **kwargs):
    """Run a specific factory"""
    factory = FACTORIES[factory_name]
    script_path = SCRIPTS_DIR / factory["script"]

    if not script_path.exists():
        print(f"❌ Script not found: {script_path}")
        return False

    cmd = [BLENDER_EXE, "-b", "-P", str(script_path), "--"]

    # Add arguments (factory args don't have -- prefix, but CLI needs it)
    for arg in factory.get("args", []):
        if arg in kwargs:
            cmd.extend([f"--{arg}", kwargs[arg]])
        elif "default_type" in factory and arg == "type":
            cmd.extend([f"--{arg}", factory["default_type"]])

    desc = factory["description"]
    if kwargs:
        desc += f" ({', '.join(f'{k}={v}' for k,v in kwargs.items())})"

    return run_command(cmd, desc)

def run_all_phase1():
    """Run complete Phase 1 production"""
    print("\n" + "="*60)
    print("PHASE 1 MASTER PRODUCTION STARTED")
    print(f"Timestamp: {datetime.now().isoformat()}")
    print("="*60)

    results = {}

    # 1. Component Library (prerequisite)
    print("\n📦 STEP 1: Component Library")
    results["components"] = run_factory("components")

    # 2. Foods (all tiers)
    print("\n🍔 STEP 2: Food Factory")
    for tier in FACTORIES["foods"]["tiers"]:
        results[f"foods_{tier}"] = run_factory("foods", tier=tier)
        # Validate after each tier
        if results[f"foods_{tier}"]:
            validate_category("foods")

    # 3. Pets (all archetypes)
    print("\n🐕 STEP 3: Pet Factory")
    for archetype in FACTORIES["pets"]["archetypes"]:
        results[f"pets_{archetype}"] = run_factory("pets", archetype=archetype)
        if results[f"pets_{archetype}"]:
            validate_category("pets")

    # 4. Mutations (all tiers)
    print("\n✨ STEP 4: Mutation Factory")
    for tier in FACTORIES["mutations"]["tiers"]:
        results[f"mutations_{tier}"] = run_factory("mutations", tier=tier)
        if results[f"mutations_{tier}"]:
            validate_category("mutations")

    # 5. Environments (all components)
    print("\n🏪 STEP 5: Environment Factory")
    results["environments"] = run_factory("environments", component="all")
    if results["environments"]:
        validate_category("props")  # environments export as props

    # 6. Export all
    print("\n📦 STEP 6: Export & Manifest")
    results["export"] = export_all()
    if results["export"]:
        results["manifest"] = generate_manifest()

    # Summary
    print("\n" + "="*60)
    print("PHASE 1 PRODUCTION SUMMARY")
    print("="*60)
    for step, success in results.items():
        status = "✅ PASS" if success else "❌ FAIL"
        print(f"  {step}: {status}")

    all_passed = all(results.values())
    print(f"\nOverall: {'✅ ALL PASSED' if all_passed else '❌ SOME FAILED'}")

    return all_passed

def main():
    # Handle Blender's -- argument separator
    argv = sys.argv
    if "--" in argv:
        idx = argv.index("--")
        args_list = argv[idx + 1:]
    else:
        args_list = argv[1:]

    parser = argparse.ArgumentParser(description="Phase 1 Master Orchestrator")
    parser.add_argument("--factory", choices=list(FACTORIES.keys()), help="Run specific factory")
    parser.add_argument("--tier", help="Tier for food/mutation factory")
    parser.add_argument("--archetype", help="Archetype for pet factory")
    parser.add_argument("--component", help="Component for environment factory")
    parser.add_argument("--all", action="store_true", help="Run complete Phase 1")
    parser.add_argument("--validate", action="store_true", help="Run validation after factory")
    parser.add_argument("--export", action="store_true", help="Export after factory")
    parser.add_argument("--manifest", action="store_true", help="Generate manifest after export")

    args = parser.parse_args(args_list)

    if args.all:
        success = run_all_phase1()
        sys.exit(0 if success else 1)

    if args.factory:
        if args.factory in ["foods", "mutations"] and not args.tier:
            print(f"❌ --tier required for {args.factory}")
            sys.exit(1)
        if args.factory == "pets" and not args.archetype:
            print("❌ --archetype required for pets")
            sys.exit(1)
        if args.factory == "environments" and not args.component:
            print("❌ --component required for environments")
            sys.exit(1)

        kwargs = {}
        if args.tier: kwargs["tier"] = args.tier
        if args.archetype: kwargs["archetype"] = args.archetype
        if args.component: kwargs["component"] = args.component

        success = run_factory(args.factory, **kwargs)

        if success and args.validate:
            cat_map = {"foods": "foods", "pets": "pets", "mutations": "mutations", "environments": "props"}
            if args.factory in cat_map:
                validate_category(cat_map[args.factory])

        if success and args.export:
            export_all()

        if success and args.manifest:
            generate_manifest()

        sys.exit(0 if success else 1)

    parser.print_help()

if __name__ == "__main__":
    main()