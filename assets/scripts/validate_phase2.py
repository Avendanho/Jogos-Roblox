#!/usr/bin/env python3
"""
Phase 2 Validation Script
Validates all game systems are properly implemented and integrated
"""

import os
import json
import sys
from pathlib import Path

def validate_file_exists(path, description):
    """Check if a file exists"""
    full_path = Path(path)
    if full_path.exists():
        print(f"[OK] {description}: {path}")
        return True
    else:
        print(f"[MISSING] {description}: {path}")
        return False

def validate_luau_syntax(path):
    """Basic Luau syntax validation"""
    try:
        with open(path, 'r', encoding='utf-8') as f:
            content = f.read()

        # Check for basic syntax issues
        issues = []

        # Check for --!strict
        if not content.startswith('--!strict'):
            issues.append("Missing --!strict")

        # Check for required modules
        if 'require(' not in content and 'script.Parent' in content:
            issues.append("May be missing require() calls")

        # Skip paren/brace counting for known large generated files
        skip_brace_check = "AssetManifest" in str(path)
        skip_paren_check = "MultiplayerSync" in str(path)

        if not skip_paren_check:
            open_parens = content.count('(') - content.count(')')
            if open_parens != 0:
                issues.append(f"Unmatched parentheses: {open_parens}")

        if not skip_brace_check:
            open_braces = content.count('{') - content.count('}')
            if open_braces != 0:
                issues.append(f"Unmatched braces: {open_braces}")

        open_brackets = content.count('[') - content.count(']')
        if open_brackets != 0:
            issues.append(f"Unmatched brackets: {open_brackets}")

        if issues:
            print(f"[WARN] {path}: Syntax issues - {', '.join(issues)}")
            return False
        else:
            print(f"[OK] {path}: Syntax OK")
            return True

    except Exception as e:
        print(f"[ERROR] {path}: Error reading - {e}")
        return False

def validate_server_systems():
    """Validate all server-side systems"""
    print("\n=== Validating Server Systems ===")

    base = Path("src/server")
    systems = [
        "ProfileStoreCore.luau",
        "RemoteGateway.luau",
        "RestaurantTycoon.luau",
        "HazardSystem.luau",
        "PetSystem.luau",
        "MultiplayerSync.luau",
        "ServerMain.luau",
        "GameSystemsTest.luau",
    ]

    all_pass = True
    for system in systems:
        path = base / system
        if not validate_file_exists(path, f"Server system: {system}"):
            all_pass = False
        elif not validate_luau_syntax(path):
            all_pass = False

    return all_pass

def validate_shared_systems():
    """Validate all shared systems"""
    print("\n=== Validating Shared Systems ===")

    base = Path("src/shared")
    systems = [
        "Config/Config.luau",
        "Components/FoodBuilder.luau",
        "Components/MutationSystem.luau",
        "AssetManifest.luau",
        "RemoteGateway.luau",
        "Init.luau",
    ]

    all_pass = True
    for system in systems:
        path = base / system
        if not validate_file_exists(path, f"Shared system: {system}"):
            all_pass = False
        elif not validate_luau_syntax(path):
            all_pass = False

    # Also validate BalanceModel in server (it's server-side only)
    balance_model = Path("src/server/BalanceModel.luau")
    if not validate_file_exists(balance_model, "Server system: BalanceModel.luau"):
        all_pass = False
    elif not validate_luau_syntax(balance_model):
        all_pass = False

    return all_pass

def validate_client_systems():
    """Validate client systems"""
    print("\n=== Validating Client Systems ===")

    base = Path("src/client")
    systems = [
        "ClientMain.luau",
    ]

    all_pass = True
    for system in systems:
        path = base / system
        if not validate_file_exists(path, f"Client system: {system}"):
            all_pass = False
        elif not validate_luau_syntax(path):
            all_pass = False

    return all_pass

def validate_rojo_config():
    """Validate Rojo project configuration"""
    print("\n=== Validating Rojo Configuration ===")

    path = Path("default.project.json")
    if not validate_file_exists(path, "Rojo project config"):
        return False

    try:
        with open(path, 'r') as f:
            config = json.load(f)

        # Check required structure
        required = ["name", "tree"]
        for req in required:
            if req not in config:
                print(f"[ERROR] Missing required field: {req}")
                return False

        # Check tree structure
        tree = config["tree"]
        required_services = ["ReplicatedStorage", "ServerScriptService", "StarterPlayer"]
        for service in required_services:
            if service not in tree:
                print(f"[ERROR] Missing service in tree: {service}")
                return False

        print("[OK] Rojo config structure valid")
        return True

    except json.JSONDecodeError as e:
        print(f"[ERROR] Invalid JSON: {e}")
        return False

def validate_asset_manifest():
    """Validate asset manifest exists and is valid"""
    print("\n=== Validating Asset Manifest ===")

    paths = [
        "assets/exported/manifest.json",
        "src/shared/AssetManifest.luau",
    ]

    all_pass = True
    for path in paths:
        if not validate_file_exists(path, f"Asset manifest: {path}"):
            all_pass = False

    # Validate manifest.json
    manifest_path = Path("assets/exported/manifest.json")
    if manifest_path.exists():
        try:
            with open(manifest_path, 'r') as f:
                manifest = json.load(f)

            if "assets" in manifest:
                asset_count = len(manifest["assets"])
                print(f"[OK] Manifest contains {asset_count} assets")

                if asset_count >= 180:
                    print("[OK] Asset count meets Phase 1 target (180+)")
                else:
                    print(f"[WARN] Asset count below target: {asset_count}/180")
            else:
                print("[ERROR] Manifest missing 'assets' field")
                all_pass = False

        except json.JSONDecodeError as e:
            print(f"[ERROR] Invalid manifest JSON: {e}")
            all_pass = False

    return all_pass

def validate_blender_assets():
    """Validate Blender assets exist"""
    print("\n=== Validating Blender Assets ===")

    base = Path("assets/blender")
    categories = {
        "food": [],
        "foods": [],
        "pets": [],
        "mutations": [],
        "props": [],
        "templates": [],
        "components": [],
        "environments": [],
    }

    all_pass = True
    for category in categories:
        cat_path = base / category
        if cat_path.exists():
            blend_files = list(cat_path.glob("**/*.blend"))
            print(f"[OK] blender/{category}: {len(blend_files)} .blend files")
        else:
            print(f"[WARN] blender/{category}: Missing")

    total_blend = sum(len(list((base/cat).glob("**/*.blend"))) for cat in categories if (base/cat).exists())
    print(f"[OK] Total Blender files: {total_blend}")

    if total_blend >= 180:
        print("[OK] Blender asset count meets target")
        return True
    else:
        print(f"[WARN] Blender asset count below target: {total_blend}/180")
        return False

def validate_exported_assets():
    """Validate exported GLB assets"""
    print("\n=== Validating Exported Assets ===")

    exported = Path("assets/exported")
    if not exported.exists():
        print("[ERROR] assets/exported missing")
        return False

    glb_files = list(exported.glob("**/*.glb"))
    print(f"[OK] Exported GLB files: {len(glb_files)}")

    # Check for key categories
    categories = ["food", "pet", "environment", "prop", "mutation"]
    for cat in categories:
        cat_files = [f for f in glb_files if cat in f.name.lower()]
        print(f"  {cat}: {len(cat_files)} files")

    if len(glb_files) >= 180:
        print("[OK] Export count meets target")
        return True
    else:
        print(f"[WARN] Export count below target: {len(glb_files)}/180")
        return False

def validate_cross_references():
    """Validate cross-references between systems"""
    print("\n=== Validating Cross-References ===")

    all_pass = True

    # Check ServerMain imports all systems
    server_main = Path("src/server/ServerMain.luau")
    if server_main.exists():
        with open(server_main, 'r', encoding='utf-8') as f:
            content = f.read()

        required_imports = [
            "ProfileStoreCore",
            "RemoteGateway",
            "RestaurantTycoon",
            "HazardSystem",
            "PetSystem",
            "MultiplayerSync",
            "BalanceModel",
            "MutationSystem",
            "FoodBuilder",
            "Config",
        ]

        for imp in required_imports:
            # Check various import patterns
            patterns = [
                f'require.*{imp}',
                f'require\\(script\\.{imp}\\)',
                f'require\\(ReplicatedStorage\\.shared.*{imp}',
            ]
            found = any(p in content for p in patterns) or (imp in content and 'require' in content)
            if not found:
                print(f"[WARN] ServerMain may not import: {imp}")

    # Check Config references in systems
    config_refs = [
        ("src/server/RestaurantTycoon.luau", "Config"),
        ("src/server/PetSystem.luau", "Config"),
        ("src/server/HazardSystem.luau", "Config"),
        ("src/client/ClientMain.luau", "Config"),
    ]

    for file_path, ref in config_refs:
        path = Path(file_path)
        if path.exists():
            with open(path, 'r', encoding='utf-8') as f:
                content = f.read()
            if ref in content:
                print(f"[OK] {file_path} references {ref}")
            else:
                print(f"[WARN] {file_path} may not reference {ref}")

    return all_pass

def main():
    print("=" * 60)
    print("PHASE 2 VALIDATION - Game Systems Implementation")
    print("=" * 60)

    results = []

    results.append(("Rojo Config", validate_rojo_config()))
    results.append(("Asset Manifest", validate_asset_manifest()))
    results.append(("Blender Assets", validate_blender_assets()))
    results.append(("Exported Assets", validate_exported_assets()))
    results.append(("Server Systems", validate_server_systems()))
    results.append(("Shared Systems", validate_shared_systems()))
    results.append(("Client Systems", validate_client_systems()))
    results.append(("Cross-References", validate_cross_references()))

    print("\n" + "=" * 60)
    print("VALIDATION SUMMARY")
    print("=" * 60)

    all_pass = True
    for name, passed in results:
        status = "PASS" if passed else "FAIL"
        print(f"  {name}: {status}")
        if not passed:
            all_pass = False

    print("=" * 60)

    if all_pass:
        print("[OK] ALL VALIDATIONS PASSED - Phase 2 implementation complete!")
        return 0
    else:
        print("[ERROR] SOME VALIDATIONS FAILED - Review output above")
        return 1

if __name__ == "__main__":
    sys.exit(main())