#!/usr/bin/env python3
"""
Extract textures from GLB files for Roblox SurfaceAppearance creation.
Outputs individual texture files (ColorMap, MetalnessMap, RoughnessMap, NormalMap)
that can be uploaded separately to Roblox.
"""

import json
import os
import sys
import struct
import base64
from pathlib import Path
from typing import Dict, List, Optional, Tuple
import argparse

try:
    from PIL import Image
    import numpy as np
except ImportError:
    print("Installing required packages...")
    import subprocess
    subprocess.check_call([sys.executable, "-m", "pip", "install", "pillow", "numpy"])
    from PIL import Image
    import numpy as np

# ============================================================================
# GLB PARSING
# ============================================================================

def read_gltf_json(glb_path: Path) -> dict:
    """Extract and parse the JSON chunk from a GLB file."""
    with open(glb_path, 'rb') as f:
        # Read GLB header
        magic = f.read(4)
        if magic not in (b'gltf', b'glTF'):
            raise ValueError(f"Not a valid GLB file: magic={magic}")

        version = struct.unpack('<I', f.read(4))[0]
        length = struct.unpack('<I', f.read(4))[0]

        # Read chunks
        while f.tell() < length:
            chunk_length = struct.unpack('<I', f.read(4))[0]
            chunk_type = f.read(4)

            if chunk_type == b'JSON':
                json_data = f.read(chunk_length)
                return json.loads(json_data.decode('utf-8'))
            else:
                # Skip binary chunk
                f.seek(chunk_length, 1)

    raise ValueError("No JSON chunk found in GLB")

def extract_buffer_data(glb_path: Path) -> bytes:
    """Extract the binary buffer data from a GLB file."""
    with open(glb_path, 'rb') as f:
        magic = f.read(4)
        if magic not in (b'gltf', b'glTF'):
            raise ValueError(f"Not a valid GLB file: magic={magic}")

        version = struct.unpack('<I', f.read(4))[0]
        total_length = struct.unpack('<I', f.read(4))[0]

        while f.tell() < total_length:
            chunk_length = struct.unpack('<I', f.read(4))[0]
            chunk_type = f.read(4)

            if chunk_type == b'BIN\0':
                return f.read(chunk_length)
            else:
                f.seek(chunk_length, 1)

    return b''

def parse_gltf_images(gltf: dict, buffer_data: bytes, glb_path: Path) -> Dict[int, Image.Image]:
    """Extract all images from GLTF."""
    images = {}

    for idx, image_def in enumerate(gltf.get('images', [])):
        if 'bufferView' in image_def:
            # Image data is in buffer view
            buffer_view = gltf['bufferViews'][image_def['bufferView']]
            buffer = gltf['buffers'][buffer_view['buffer']]
            byte_offset = buffer_view.get('byteOffset', 0)
            byte_length = buffer_view['byteLength']

            # Extract image data
            img_data = buffer_data[byte_offset:byte_offset + byte_length]

            # Try to load as image
            try:
                from io import BytesIO
                img = Image.open(BytesIO(img_data))
                images[idx] = img.convert('RGBA')
            except Exception as e:
                print(f"Warning: Failed to load image {idx}: {e}")

        elif 'uri' in image_def:
            # External image reference (not typical in GLB)
            uri = image_def['uri']
            if uri.startswith('data:'):
                # Data URI
                header, data = uri.split(',', 1)
                img_data = base64.b64decode(data)
                try:
                    from io import BytesIO
                    img = Image.open(BytesIO(img_data))
                    images[idx] = img.convert('RGBA')
                except Exception as e:
                    print(f"Warning: Failed to load data URI image {idx}: {e}")

    return images

def get_material_textures(gltf: dict, material_idx: int) -> Dict[str, Optional[int]]:
    """Get texture indices for a material's PBR channels."""
    if material_idx >= len(gltf.get('materials', [])):
        return {}

    material = gltf['materials'][material_idx]
    pbr = material.get('pbrMetallicRoughness', {})

    texture_map = {}

    # Base color texture
    if 'baseColorTexture' in pbr:
        texture_map['color'] = pbr['baseColorTexture']['index']

    # Metallic/Roughness texture (packed in blue/green channels typically)
    if 'metallicRoughnessTexture' in pbr:
        texture_map['metallic_roughness'] = pbr['metallicRoughnessTexture']['index']

    # Normal texture
    if 'normalTexture' in material:
        texture_map['normal'] = material['normalTexture']['index']

    # Occlusion texture
    if 'occlusionTexture' in material:
        texture_map['occlusion'] = material['occlusionTexture']['index']

    # Emissive texture
    if 'emissiveTexture' in material:
        texture_map['emissive'] = material['emissiveTexture']['index']

    return texture_map

# ============================================================================
# TEXTURE PROCESSING
# ============================================================================

def separate_metallic_roughness(img: Image.Image) -> Tuple[Image.Image, Image.Image]:
    """Separate metallic/roughness packed texture into individual maps.

    Standard GLTF packing:
    - R: Occlusion (unused)
    - G: Roughness
    - B: Metallic
    - A: Unused
    """
    arr = np.array(img)

    if arr.shape[2] < 3:
        # Grayscale or RGB without enough channels
        roughness = Image.fromarray(arr[:, :, 0] if arr.ndim == 3 else arr, mode='L')
        metallic = Image.new('L', img.size, 0)
        return metallic, roughness

    # Standard GLTF packing: G=Roughness, B=Metallic
    roughness = Image.fromarray(arr[:, :, 1], mode='L')
    metallic = Image.fromarray(arr[:, :, 2], mode='L')

    return metallic, roughness

def process_normal_map(img: Image.Image) -> Image.Image:
    """Process normal map - ensure it's in correct format for Roblox."""
    # Roblox expects normal maps in standard OpenGL format (X=R, Y=G, Z=B)
    # GLTF also uses OpenGL format, so should be compatible
    return img.convert('RGB')

# ============================================================================
# MAIN EXTRACTION
# ============================================================================

def extract_textures_from_glb(glb_path: Path, output_dir: Path) -> Dict[str, Path]:
    """Extract all relevant textures from a GLB file."""
    print(f"Processing {glb_path.name}...")

    gltf = read_gltf_json(glb_path)
    buffer_data = extract_buffer_data(glb_path)
    images = parse_gltf_images(gltf, buffer_data, glb_path)

    if not images:
        print(f"  No images found in {glb_path.name}")
        return {}

    output_dir.mkdir(parents=True, exist_ok=True)
    base_name = glb_path.stem
    extracted = {}

    # Process each material
    for mat_idx, material in enumerate(gltf.get('materials', [])):
        mat_name = material.get('name', f'material_{mat_idx}').replace(' ', '_').replace('.', '_')
        texture_indices = get_material_textures(gltf, mat_idx)

        # Base color
        if 'color' in texture_indices and texture_indices['color'] in images:
            color_img = images[texture_indices['color']]
            out_path = output_dir / f"{base_name}_{mat_name}_ColorMap.png"
            color_img.save(out_path)
            extracted['ColorMap'] = out_path
            print(f"  Extracted ColorMap -> {out_path.name}")

        # Metallic/Roughness (packed)
        if 'metallic_roughness' in texture_indices and texture_indices['metallic_roughness'] in images:
            mr_img = images[texture_indices['metallic_roughness']]
            metallic, roughness = separate_metallic_roughness(mr_img)

            metallic_path = output_dir / f"{base_name}_{mat_name}_MetalnessMap.png"
            metallic.save(metallic_path)
            extracted['MetalnessMap'] = metallic_path
            print(f"  Extracted MetalnessMap -> {metallic_path.name}")

            roughness_path = output_dir / f"{base_name}_{mat_name}_RoughnessMap.png"
            roughness.save(roughness_path)
            extracted['RoughnessMap'] = roughness_path
            print(f"  Extracted RoughnessMap -> {roughness_path.name}")

        # Normal map
        if 'normal' in texture_indices and texture_indices['normal'] in images:
            normal_img = images[texture_indices['normal']]
            normal_img = process_normal_map(normal_img)
            out_path = output_dir / f"{base_name}_{mat_name}_NormalMap.png"
            normal_img.save(out_path)
            extracted['NormalMap'] = out_path
            print(f"  Extracted NormalMap -> {out_path.name}")

    return extracted

def process_manifest(manifest_path: Path, exported_root: Path, output_root: Path):
    """Process all GLB files referenced in the manifest."""
    with open(manifest_path, 'r', encoding='utf-8') as f:
        manifest = json.load(f)

    print(f"Found {len(manifest['assets'])} assets in manifest")

    all_extracted = {}

    for asset_id, asset in manifest['assets'].items():
        mesh_file = asset.get('mesh_file')
        if not mesh_file:
            continue

        # Find the actual file
        glb_path = find_file(exported_root, mesh_file)
        if not glb_path:
            print(f"Warning: {mesh_file} not found")
            continue

        # Create output directory for this asset
        asset_output_dir = output_root / asset_id
        extracted = extract_textures_from_glb(glb_path, asset_output_dir)

        if extracted:
            all_extracted[asset_id] = extracted

    # Save extraction manifest
    def path_to_str(obj):
        if isinstance(obj, Path):
            return str(obj)
        elif isinstance(obj, dict):
            return {k: path_to_str(v) for k, v in obj.items()}
        elif isinstance(obj, list):
            return [path_to_str(v) for v in obj]
        return obj

    extraction_manifest = {
        'version': '1.0',
        'generated': __import__('datetime').datetime.now().isoformat(),
        'textures': path_to_str(all_extracted)
    }

    manifest_out = output_root / 'texture_manifest.json'
    with open(manifest_out, 'w', encoding='utf-8') as f:
        json.dump(extraction_manifest, f, indent=2)

    print(f"\nExtraction complete. Manifest saved to {manifest_out}")
    print(f"Total assets with textures: {len(all_extracted)}")

    return all_extracted

def find_file(root: Path, filename: str) -> Optional[Path]:
    """Recursively find a file in the directory tree."""
    for path in root.rglob(filename):
        return path
    return None

# ============================================================================
# CLI
# ============================================================================

def main():
    parser = argparse.ArgumentParser(description='Extract textures from GLB files for Roblox')
    parser.add_argument('--manifest', default='assets/exported/manifest_full.json',
                        help='Path to manifest_full.json')
    parser.add_argument('--exported-root', default='assets/exported',
                        help='Root directory of exported GLB files')
    parser.add_argument('--output', default='assets/extracted_textures',
                        help='Output directory for extracted textures')
    parser.add_argument('--asset', help='Process only a specific asset ID')

    args = parser.parse_args()

    manifest_path = Path(args.manifest)
    exported_root = Path(args.exported_root)
    output_root = Path(args.output)

    if not manifest_path.exists():
        print(f"Error: Manifest not found at {manifest_path}")
        sys.exit(1)

    if not exported_root.exists():
        print(f"Error: Exported root not found at {exported_root}")
        sys.exit(1)

    if args.asset:
        # Process single asset
        with open(manifest_path, 'r', encoding='utf-8') as f:
            manifest = json.load(f)

        if args.asset not in manifest['assets']:
            print(f"Error: Asset {args.asset} not found in manifest")
            sys.exit(1)

        asset = manifest['assets'][args.asset]
        mesh_file = asset.get('mesh_file')
        glb_path = find_file(exported_root, mesh_file)

        if not glb_path:
            print(f"Error: {mesh_file} not found")
            sys.exit(1)

        asset_output_dir = output_root / args.asset
        extract_textures_from_glb(glb_path, asset_output_dir)
    else:
        process_manifest(manifest_path, exported_root, output_root)

if __name__ == '__main__':
    main()