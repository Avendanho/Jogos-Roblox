"""
Generates 8 rich hand-painted stylized Roblox textures & VFX sprites (Adopt Me! / Restaurant Tycoon 2 /
Pet Simulator 99 quality with baked warm AO, bevel highlights, terrazzo flecks, wood knots/pegs,
painted wainscoting, culinary motif wallpaper, swirling portal vortex layers, & feathered volumetric beams)
and copies 10 crisp HUD PNG icons from assetsIA/ into assets/stylized_textures_v2/.
"""
import os
import math
import shutil
import struct
import zlib
import numpy as np

ROOT = r"c:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox"
OUT_DIR = os.path.join(ROOT, "assets", "stylized_textures_v2")
os.makedirs(OUT_DIR, exist_ok=True)


def save_png(path, rgba_float):
    arr = np.clip(rgba_float * 255.0 + 0.5, 0, 255).astype(np.uint8)
    h, w, c = arr.shape
    assert c == 4
    raw = b"".join(b"\x00" + arr[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)
    print(f"[TexV2] Saved {os.path.basename(path)} ({w}x{h}, {len(png)} bytes)")


def hx(s):
    s = s.lstrip("#")
    return np.array([int(s[0:2], 16) / 255.0, int(s[2:4], 16) / 255.0, int(s[4:6], 16) / 255.0], dtype=np.float32)


def make_grid(w, h):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    return x / w, y / h


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0 + 1e-8), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def tile_noise(u, v, freq, seed=0):
    rng = np.random.RandomState(seed)
    g = rng.rand(freq, freq).astype(np.float32)
    x = (u * freq) % freq
    y = (v * freq) % freq
    x0 = np.floor(x).astype(np.int32)
    y0 = np.floor(y).astype(np.int32)
    x1 = (x0 + 1) % freq
    y1 = (y0 + 1) % freq
    fx = x - x0
    fy = y - y0
    sx = fx * fx * (3 - 2 * fx)
    sy = fy * fy * (3 - 2 * fy)
    a = g[y0, x0] * (1 - sx) + g[y0, x1] * sx
    b = g[y1, x0] * (1 - sx) + g[y1, x1] * sx
    return a * (1 - sy) + b * sy


def pack_rgb(rgb):
    h, w, _ = rgb.shape
    out = np.ones((h, w, 4), dtype=np.float32)
    out[:, :, :3] = np.clip(rgb, 0.0, 1.0)
    return out


# 1) Hand-Painted Warm Café Terrazzo Tile Floor (Baked AO + Pillowed Sheen + Chunky Terrazzo Chips!)
def gen_floor_terrazzo_cafe():
    u, v = make_grid(512, 512)
    tiles = 2
    tu = (u * tiles) % 1.0
    tv = (v * tiles) % 1.0
    ix = np.floor(u * tiles).astype(np.int32)
    iy = np.floor(v * tiles).astype(np.int32)

    # Distinct warm subtle hue variation across the 4 tiles
    tile_cols = [hx("#FFF5E4"), hx("#F9E9D0"), hx("#FCEFD9"), hx("#F5E3C7")]
    idx = (iy * 2 + ix) % 4
    rgb = np.zeros((512, 512, 3), dtype=np.float32)
    for k in range(4):
        m = (idx == k)[..., None]
        rgb += m * tile_cols[k]

    # Soft hand-painted pillowed dome highlight (brighter top-left, warm subtle shade bottom-right)
    pillow = (1.0 - smoothstep(0.0, 0.78, np.sqrt((tu - 0.36) ** 2 + (tv - 0.36) ** 2))) * 0.055
    n_soft = tile_noise(u, v, 8, seed=101) * 0.6 + tile_noise(u, v, 16, seed=102) * 0.4
    rgb = rgb * (0.96 + 0.05 * n_soft[..., None]) + pillow[..., None]

    # Chunky stylized polygonal terrazzo stone chips (wrapped seamlessly!)
    rng = np.random.RandomState(42)
    chip_palette = [hx("#E98B6A"), hx("#F4C864"), hx("#7FCBB8"), hx("#C9A682"), hx("#FFFDF9"), hx("#E6A4B8")]
    for _ in range(115):
        cx, cy = rng.uniform(0.0, 1.0), rng.uniform(0.0, 1.0)
        rx = rng.uniform(0.011, 0.028)
        ry = rng.uniform(0.008, 0.022)
        ang = rng.uniform(0, math.pi)
        col = chip_palette[rng.randint(0, len(chip_palette))]
        du = ((u - cx + 0.5) % 1.0) - 0.5
        dv = ((v - cy + 0.5) % 1.0) - 0.5
        ca, sa = math.cos(ang), math.sin(ang)
        lx = du * ca - dv * sa
        ly = du * sa + dv * ca
        # Slightly angular superellipse pebble shape
        dist = ((np.abs(lx) / rx) ** 2.4 + (np.abs(ly) / ry) ** 2.4) ** (1.0 / 2.4)
        mask = 1.0 - smoothstep(0.75, 1.0, dist)
        # Tiny warm painted AO drop-shadow under chip
        sdu = ((u - (cx + 0.004) + 0.5) % 1.0) - 0.5
        sdv = ((v - (cy + 0.004) + 0.5) % 1.0) - 0.5
        slx = sdu * ca - sdv * sa
        sly = sdu * sa + sdv * ca
        sdist = ((np.abs(slx) / rx) ** 2.4 + (np.abs(sly) / ry) ** 2.4) ** (1.0 / 2.4)
        smask = (1.0 - smoothstep(0.78, 1.05, sdist)) * (1.0 - mask)
        rgb = rgb * (1.0 - smask[..., None] * 0.14)
        rgb = rgb * (1.0 - mask[..., None] * 0.72) + col * (mask[..., None] * 0.72)

    # Baked warm bevel highlight + deep caramel grout AO
    edge = np.minimum(np.minimum(tu, 1.0 - tu), np.minimum(tv, 1.0 - tv))
    bevel_hi = ((tu < 0.055) | (tv < 0.055)).astype(np.float32) * smoothstep(0.014, 0.030, edge) * 0.08
    bevel_ao = (1.0 - smoothstep(0.018, 0.085, edge)) * 0.14
    rgb = rgb + bevel_hi[..., None] - bevel_ao[..., None] * hx("#5A3E24")
    grout = (1.0 - smoothstep(0.012, 0.026, edge))[..., None]
    rgb = rgb * (1.0 - grout) + hx("#B99974") * grout
    save_png(os.path.join(OUT_DIR, "tex_floor_terrazzo_cafe.png"), pack_rgb(rgb))


# 2) Rich Hand-Painted Honey-Oak Planks (Wood Knots, Dowel Pegs, Staggered Seams & Deep Caramel AO!)
def gen_wood_honey_planks():
    u, v = make_grid(512, 512)
    rows = 6
    row = np.floor(v * rows).astype(np.int32)
    rv = (v * rows) % 1.0
    # Staggered vertical joints (2 planks per row, offset per row)
    offsets = np.array([0.0, 0.42, 0.18, 0.65, 0.30, 0.78], dtype=np.float32)
    pu_raw = (u * 2.0 + offsets[row % rows])
    plank_idx = np.floor(pu_raw).astype(np.int32)
    ru = pu_raw % 1.0

    plank_pal = [hx("#E5A864"), hx("#D8944D"), hx("#ECB778"), hx("#CE8842"), hx("#DFA05B"), hx("#E9B06C")]
    p_hash = (row * 5 + plank_idx * 3) % len(plank_pal)
    rgb = np.zeros((512, 512, 3), dtype=np.float32)
    for k, col in enumerate(plank_pal):
        rgb += (p_hash == k)[..., None] * col

    # Chunky stylized wood grain loops + painted oval knots!
    n1 = tile_noise(u, v, 8, seed=201)
    n2 = tile_noise(u, v, 16, seed=202)
    # 3 subtle oval wood knots that distort grain smoothly around them
    knots = [(0.26, 0.24, 0.045, 0.018), (0.74, 0.58, 0.050, 0.020), (0.48, 0.90, 0.042, 0.017)]
    warp = np.zeros_like(u)
    knot_mask = np.zeros_like(u)
    for kx, ky, krx, kry in knots:
        du = ((u - kx + 0.5) % 1.0) - 0.5
        dv = ((v - ky + 0.5) % 1.0) - 0.5
        kd = np.sqrt((du / krx) ** 2 + (dv / kry) ** 2)
        warp += np.exp(-kd * 1.1) * 0.25
        knot_mask = np.maximum(knot_mask, 1.0 - smoothstep(0.65, 1.05, kd))

    grain = np.sin((v * 42.0 + n1 * 3.2 + n2 * 1.1 + warp * 8.0) * math.pi) * 0.5 + 0.5
    grain_bands = smoothstep(0.32, 0.75, grain)
    rgb = rgb * (0.91 + 0.13 * grain_bands[..., None])
    # Darken wood knots cleanly
    rgb = rgb * (1.0 - knot_mask[..., None] * 0.34) + hx("#8A4E1E") * (knot_mask[..., None] * 0.34)

    # Hand-painted dowel pegs near plank butt ends!
    peg_l = np.sqrt(((ru - 0.045) * 2.2) ** 2 + (rv - 0.28) ** 2)
    peg_l2 = np.sqrt(((ru - 0.045) * 2.2) ** 2 + (rv - 0.72) ** 2)
    peg_r = np.sqrt(((ru - 0.955) * 2.2) ** 2 + (rv - 0.28) ** 2)
    peg_r2 = np.sqrt(((ru - 0.955) * 2.2) ** 2 + (rv - 0.72) ** 2)
    pegs = 1.0 - smoothstep(0.055, 0.085, np.minimum.reduce([peg_l, peg_l2, peg_r, peg_r2]))
    rgb = rgb * (1.0 - pegs[..., None] * 0.65) + hx("#703F1A") * (pegs[..., None] * 0.65)

    # Top-edge rim highlight & thick warm caramel seam AO!
    hi_top = smoothstep(0.04, 0.11, rv) * (1.0 - smoothstep(0.11, 0.24, rv)) * 0.09
    ao_bot = smoothstep(0.76, 0.96, rv) * 0.18
    rgb = rgb + hi_top[..., None] - ao_bot[..., None]

    seam_h = np.maximum(1.0 - smoothstep(0.025, 0.055, rv), smoothstep(0.945, 0.975, rv))
    seam_v = np.maximum(1.0 - smoothstep(0.012, 0.026, ru), smoothstep(0.974, 0.988, ru))
    seam = np.maximum(seam_h, seam_v)[..., None]
    rgb = rgb * (1.0 - seam) + hx("#6F3F1B") * seam
    save_png(os.path.join(OUT_DIR, "tex_wood_honey_planks.png"), pack_rgb(rgb))


# 3) Classic Painted Bakery Wainscoting Panels (Shaker Relief + Painted AO + Beadboard!)
def gen_wall_wainscoting_cream():
    u, v = make_grid(512, 512)
    # 2 shaker panels horizontally, 1 full wainscoting height vertically!
    pu = (u * 2.0) % 1.0
    rgb = np.ones((512, 512, 3), dtype=np.float32) * hx("#FFF6E8")

    # Top rail (v < 0.14) and bottom baseboard rail (v > 0.84) with subtle vertical gradient AO
    ao_top = (1.0 - smoothstep(0.0, 0.12, v)) * 0.08
    ao_bot = smoothstep(0.86, 1.0, v) * 0.12
    rgb = rgb - (ao_top + ao_bot)[..., None] * hx("#6B5138")

    # Recessed shaker panel window: pu in [0.12, 0.88], v in [0.16, 0.82]
    in_u = smoothstep(0.11, 0.135, pu) * (1.0 - smoothstep(0.865, 0.89, pu))
    in_v = smoothstep(0.15, 0.175, v) * (1.0 - smoothstep(0.805, 0.83, v))
    panel = in_u * in_v

    # Inside panel slightly recessed warmer cream + vertical tongue-and-groove beadboard lines
    bead = (1.0 - smoothstep(0.02, 0.06, np.abs(((pu * 10.0) % 1.0) - 0.5) * 2.0)) * 0.05
    inner_col = hx("#F3E5CE") - bead[..., None] * hx("#5A4228")
    rgb = rgb * (1.0 - panel[..., None]) + inner_col * panel[..., None]

    # Painted directional shaker frame shadow (top & left inner lip) & bright highlight (bottom & right inner lip)
    top_sh = smoothstep(0.155, 0.175, v) * (1.0 - smoothstep(0.175, 0.225, v)) * in_u
    left_sh = smoothstep(0.115, 0.135, pu) * (1.0 - smoothstep(0.135, 0.18, pu)) * in_v
    bot_hi = smoothstep(0.77, 0.81, v) * (1.0 - smoothstep(0.81, 0.83, v)) * in_u
    right_hi = smoothstep(0.83, 0.87, pu) * (1.0 - smoothstep(0.87, 0.89, pu)) * in_v
    rgb = rgb - np.maximum(top_sh, left_sh)[..., None] * 0.14 + np.maximum(bot_hi, right_hi)[..., None] * 0.09

    # Subtle stile division seam between panels
    stile = (1.0 - smoothstep(0.0, 0.014, np.minimum(pu, 1.0 - pu)))[..., None]
    rgb = rgb * (1.0 - stile * 0.25) + hx("#C9B090") * (stile * 0.25)

    # Chair-rail groove line at v = 0.08 & baseboard shadow line at v = 0.88
    rail_line = (1.0 - smoothstep(0.006, 0.018, np.abs(v - 0.09))) + (1.0 - smoothstep(0.006, 0.018, np.abs(v - 0.89)))
    rgb = rgb * (1.0 - np.clip(rail_line, 0, 1)[..., None] * 0.18)
    save_png(os.path.join(OUT_DIR, "tex_wall_wainscoting_cream.png"), pack_rgb(rgb))


# 4) Cozy Patisserie Motif Wallpaper (Warm Pastel Stripes + Subtle Culinary Diamond/Star Emblems!)
def gen_wallpaper_patisserie_motif():
    u, v = make_grid(512, 512)
    stripes = 6
    su = (u * stripes) % 1.0
    sidx = np.floor(u * stripes).astype(np.int32)
    c1, c2 = hx("#FFF7E9"), hx("#FBEBD2")
    rgb = np.where((sidx % 2 == 0)[..., None], c1, c2)

    # Delicate gold-cream pinstripes along stripe edges
    pin = (1.0 - smoothstep(0.015, 0.04, np.minimum(su, 1.0 - su)))[..., None]
    rgb = rgb * (1.0 - pin * 0.22) + hx("#E8C99B") * (pin * 0.22)

    # Subtle hand-painted culinary rosette / 4-point star diamond emblems staggered in each stripe!
    cols, rows = 6, 4
    col_i = np.floor(u * cols).astype(np.int32)
    cu = (u * cols) % 1.0 - 0.5
    cv = ((v * rows + (col_i % 2) * 0.5) % 1.0) - 0.5
    # 4-point patisserie star + miniature diamond frame
    star = np.exp(-np.abs(cu) * 14.0) * np.exp(-np.abs(cv) * 4.5) + np.exp(-np.abs(cv) * 14.0) * np.exp(-np.abs(cu) * 4.5)
    diamond = 1.0 - smoothstep(0.02, 0.045, np.abs((np.abs(cu) + np.abs(cv)) - 0.26))
    dot = 1.0 - smoothstep(0.03, 0.055, np.sqrt(cu * cu + cv * cv))
    motif = np.clip(star * 0.8 + diamond * 0.55 + dot * 0.7, 0.0, 1.0)[..., None]
    rgb = rgb * (1.0 - motif * 0.14) + hx("#DFBA88") * (motif * 0.14)

    # Soft linen weave micro-warmth
    linen = (np.sin(u * 256.0 * math.pi) * np.sin(v * 256.0 * math.pi)) * 0.012
    rgb = rgb + linen[..., None]
    save_png(os.path.join(OUT_DIR, "tex_wallpaper_patisserie_motif.png"), pack_rgb(rgb))


# 5) Warm Café Stone Checkerboard (Rounded Corners + Pillowed Shading + Baked Grout AO — for Boutique Bases!)
def gen_floor_cafe_checker_stone():
    u, v = make_grid(512, 512)
    tiles = 4
    tu = (u * tiles) % 1.0
    tv = (v * tiles) % 1.0
    ix = np.floor(u * tiles).astype(np.int32)
    iy = np.floor(v * tiles).astype(np.int32)
    alt = ((ix + iy) % 2 == 0)[..., None]

    # Rounded square SDF inside each tile
    qx = np.abs(tu - 0.5) - 0.42
    qy = np.abs(tv - 0.5) - 0.42
    sdf = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2) + np.minimum(np.maximum(qx, qy), 0) - 0.045

    tile_mask = (1.0 - smoothstep(-0.015, 0.012, sdf))[..., None]
    pillow = (1.0 - smoothstep(0.0, 0.65, np.sqrt((tu - 0.40) ** 2 + (tv - 0.40) ** 2)))[..., None]
    n = tile_noise(u, v, 12, seed=301)[..., None]

    light_stone = hx("#FFF8EC") * (0.96 + 0.06 * pillow) * (0.97 + 0.05 * n)
    warm_stone = hx("#EAD2B2") * (0.95 + 0.07 * pillow) * (0.96 + 0.06 * n)
    tile_rgb = np.where(alt, light_stone, warm_stone)

    # Inner bevel AO near tile borders
    ao = smoothstep(-0.09, -0.01, sdf)[..., None] * 0.14
    tile_rgb = tile_rgb - ao * hx("#6A4C2E")

    grout_col = hx("#B3926D")
    rgb = grout_col * (1.0 - tile_mask) + tile_rgb * tile_mask
    save_png(os.path.join(OUT_DIR, "tex_floor_cafe_checker_stone.png"), pack_rgb(rgb))


# 6) Hypnotic 4-Arm Cartoon Swirling Portal Vortex (512x512 RGBA, Pure White-to-Alpha for Any World Tint!)
def gen_vfx_portal_vortex_swirl():
    s = 512
    u, v = make_grid(s, s)
    x = (u - 0.5) * 2.0
    y = (v - 0.5) * 2.0
    r = np.sqrt(x * x + y * y)
    ang = np.arctan2(y, x)

    # 4-arm swirling logarithmic energy vortex + secondary fine swirl wisps
    arms4 = np.sin(ang * 4.0 - r * 9.5) * 0.5 + 0.5
    arms4 = arms4 ** 2.1
    arms8 = (np.sin(ang * 8.0 - r * 14.0 + 1.2) * 0.5 + 0.5) ** 3.2
    core = np.exp(-r * 2.6)
    outer_fade = 1.0 - smoothstep(0.58, 0.96, r)
    inner_glow = (1.0 - smoothstep(0.05, 0.72, r)) * 0.42

    # Subtle twinkling energy specks spiraling inside the arms
    n = tile_noise(u, v, 24, seed=601)
    sparkles = smoothstep(0.76, 0.94, n) * (1.0 - smoothstep(0.1, 0.88, r))

    intensity = np.clip((arms4 * 0.78 + arms8 * 0.32 + inner_glow + core * 0.95 + sparkles * 0.55) * outer_fade, 0.0, 1.0)
    rgba = np.zeros((s, s, 4), dtype=np.float32)
    rgba[:, :, :3] = 1.0  # Pure white so Roblox Color3 tinting makes all 9 worlds super vivid!
    rgba[:, :, 3] = intensity
    save_png(os.path.join(OUT_DIR, "vfx_portal_vortex_swirl.png"), rgba)


# 7) Counter-Rotating Outer Vortex Energy Rings & Arcs (512x512 RGBA, Pure White-to-Alpha!)
def gen_vfx_portal_vortex_rings():
    s = 512
    u, v = make_grid(s, s)
    x = (u - 0.5) * 2.0
    y = (v - 0.5) * 2.0
    r = np.sqrt(x * x + y * y)
    ang = np.arctan2(y, x)

    # 3 concentric segmented swirling energy arcs
    ring1 = (1.0 - smoothstep(0.025, 0.085, np.abs(r - 0.36))) * smoothstep(0.15, 0.65, np.sin(ang * 3.0 + r * 4.0) * 0.5 + 0.5)
    ring2 = (1.0 - smoothstep(0.025, 0.095, np.abs(r - 0.60))) * smoothstep(0.10, 0.60, np.sin(ang * 5.0 - r * 5.0) * 0.5 + 0.5)
    ring3 = (1.0 - smoothstep(0.02, 0.08, np.abs(r - 0.80))) * smoothstep(0.20, 0.70, np.sin(ang * 6.0 + 1.0) * 0.5 + 0.5)
    # Soft outer halo aura
    halo = (1.0 - smoothstep(0.04, 0.22, np.abs(r - 0.70))) * 0.32
    alpha = np.clip((ring1 + ring2 + ring3 + halo) * (1.0 - smoothstep(0.84, 0.98, r)), 0.0, 1.0)

    rgba = np.zeros((s, s, 4), dtype=np.float32)
    rgba[:, :, :3] = 1.0
    rgba[:, :, 3] = alpha
    save_png(os.path.join(OUT_DIR, "vfx_portal_vortex_rings.png"), rgba)


# 8) Ultra-Soft Feathered Volumetric Sunbeam / Energy Shaft (256x512 RGBA, ZERO Blocky Edges!)
def gen_vfx_sunbeam_soft_shaft():
    w, h = 256, 512
    u, v = make_grid(w, h)
    # Smooth Gaussian-like horizontal edge feather + 3 delicate volumetric light rays inside
    hx_dist = np.abs(u - 0.5) * 2.0
    horiz = np.exp(-hx_dist * hx_dist * 3.8) * (1.0 - smoothstep(0.68, 0.98, hx_dist))
    rays = 0.72 + 0.28 * (np.sin(u * math.tau * 3.0 - 0.5) * 0.5 + 0.5)
    # Smooth top & bottom longitudinal feathering so the Beam NEVER shows flat cutoffs!
    vert = smoothstep(0.0, 0.22, v) * (1.0 - smoothstep(0.55, 1.0, v))
    alpha = np.clip(horiz * rays * vert, 0.0, 1.0)

    rgba = np.zeros((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = 1.0
    rgba[:, :, 3] = alpha
    save_png(os.path.join(OUT_DIR, "vfx_sunbeam_soft_shaft.png"), rgba)


# Copy 10 crisp HUD PNG icons from assetsIA/ into stylized_textures_v2/ for one-shot Open Cloud upload!
def copy_hud_icons():
    ess = os.path.join(ROOT, "assetsIA", "Stylized_Game_Essentials_147_Icons", "All_Icons")
    naro = os.path.join(ROOT, "assetsIA", "FreeNaroStarterIconPack", "UI")
    mapping = {
        "icon_cash.png": os.path.join(ess, "gold_coin.png"),
        "icon_backpack.png": os.path.join(ess, "inventory_menu.png"),
        "icon_shop.png": os.path.join(ess, "shopping_cart.png"),
        "icon_pets.png": os.path.join(ess, "pet_paw.png"),
        "icon_rebirth.png": os.path.join(ess, "rebirth_symbol.png"),
        "icon_ranking.png": os.path.join(ess, "mastery_trophy.png"),
        "icon_settings.png": os.path.join(ess, "settings_gear.png"),
        "icon_home.png": os.path.join(ess, "home.png"),
        "icon_sound_on.png": os.path.join(naro, "SoundOnBlackStroke.png"),
        "icon_sound_off.png": os.path.join(naro, "SoundOffBlackStroke.png"),
    }
    copied = 0
    for dst_name, src_path in mapping.items():
        if os.path.exists(src_path):
            shutil.copy2(src_path, os.path.join(OUT_DIR, dst_name))
            copied += 1
        else:
            print(f"[TexV2] WARNING missing icon: {src_path}")
    print(f"[TexV2] Copied {copied}/10 crisp HUD icons!")


gen_floor_terrazzo_cafe()
gen_wood_honey_planks()
gen_wall_wainscoting_cream()
gen_wallpaper_patisserie_motif()
gen_floor_cafe_checker_stone()
gen_vfx_portal_vortex_swirl()
gen_vfx_portal_vortex_rings()
gen_vfx_sunbeam_soft_shaft()
copy_hud_icons()
print("[TexV2] ALL 18 V2 TEXTURES, PORTAL SWIRLS, BEAM SHAFTS & HUD ICONS READY!")
