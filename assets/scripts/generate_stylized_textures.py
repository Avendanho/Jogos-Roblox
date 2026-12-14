"""
Generates 16 ultra-crisp, studio-grade stylized Roblox textures & transparent VFX sprites
(Adopt Me / Restaurant Tycoon 2 / Pet Simulator 99 clean cartoon aesthetic) using pure
numpy + zlib PNG encoding (runs inside Blender 5.3's Python with zero extra packages!).
"""
import os
import math
import struct
import zlib
import numpy as np

OUT_DIR = r"c:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox\assets\stylized_textures"
os.makedirs(OUT_DIR, exist_ok=True)


def save_png(path, rgba_float):
    """Save HxWx4 float32 [0..1] RGBA array to crisp PNG."""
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
    print(f"[TexGen] Saved {os.path.basename(path)} ({w}x{h}, {len(png)} bytes)")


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
    """Smooth periodic 2D value noise (100% seamless!)."""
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
    out[:, :, :3] = rgb
    return out


# 1) Warm Cream & Sand Beveled Kitchen Floor Tiles (Adopt Me / Restaurant Tycoon 2!)
def gen_kitchen_marble_tile():
    u, v = make_grid(512, 512)
    tiles = 4
    tu = (u * tiles) % 1.0
    tv = (v * tiles) % 1.0
    ix = np.floor(u * tiles).astype(np.int32)
    iy = np.floor(v * tiles).astype(np.int32)
    alt = ((ix + iy) % 2 == 0)[..., None]

    c1 = hx("#FFF6E6")
    c2 = hx("#F4E4C8")
    grout = hx("#D9C4A3")
    rgb = np.where(alt, c1, c2)

    # Subtle diagonal marble sheen per tile
    n = tile_noise(u, v, 8, seed=11) * 0.6 + tile_noise(u, v, 16, seed=22) * 0.4
    vein = smoothstep(0.62, 0.78, np.sin((u * 4 + v * 3 + n * 1.4) * math.tau) * 0.5 + 0.5)
    rgb = rgb * (1.0 - 0.045 * vein[..., None])

    # Crisp soft bevel highlight on top-left and shadow on bottom-right of each tile
    hi = ((tu < 0.06) | (tv < 0.06)).astype(np.float32) * 0.045
    sh = ((tu > 0.94) | (tv > 0.94)).astype(np.float32) * 0.05
    rgb = np.clip(rgb + hi[..., None] - sh[..., None], 0, 1)

    # Clean grout lines
    edge = np.minimum(np.minimum(tu, 1 - tu), np.minimum(tv, 1 - tv))
    gmask = (1.0 - smoothstep(0.015, 0.032, edge))[..., None]
    rgb = rgb * (1 - gmask) + grout * gmask
    save_png(os.path.join(OUT_DIR, "tex_kitchen_marble_tile.png"), pack_rgb(rgb))


# 2) Clean Pastel Mint Subway Tile Backsplash (Overcooked / Restaurant Tycoon!)
def gen_subway_tile_mint():
    u, v = make_grid(512, 512)
    rows, cols = 8, 4
    row = np.floor(v * rows).astype(np.int32)
    su = (u * cols + (row % 2) * 0.5) % 1.0
    sv = (v * rows) % 1.0
    col_idx = np.floor(u * cols + (row % 2) * 0.5).astype(np.int32)
    rng = np.random.RandomState(7)
    shades = rng.uniform(-0.025, 0.025, (rows, cols + 2)).astype(np.float32)
    tint = shades[row % rows, col_idx % (cols + 2)][..., None]

    base = hx("#C8EFE4") + tint
    grout = hx("#9AD1C2")
    # Glossy stylized bevel
    hi = smoothstep(0.16, 0.04, sv) * 0.055 + smoothstep(0.10, 0.02, su) * 0.035
    sh = smoothstep(0.84, 0.96, sv) * 0.055 + smoothstep(0.90, 0.98, su) * 0.035
    rgb = np.clip(base + hi[..., None] - sh[..., None], 0, 1)

    gx = np.minimum(su, 1 - su)
    gy = np.minimum(sv, 1 - sv)
    gmask = np.maximum(1 - smoothstep(0.014, 0.028, gx), 1 - smoothstep(0.028, 0.052, gy))[..., None]
    rgb = rgb * (1 - gmask) + grout * gmask
    save_png(os.path.join(OUT_DIR, "tex_subway_tile_mint.png"), pack_rgb(rgb))


# 3) Cozy Pastel Striped Patisserie Wallpaper
def gen_wallpaper_stripes():
    u, v = make_grid(512, 512)
    stripes = 8
    su = (u * stripes) % 1.0
    alt = (np.floor(u * stripes).astype(np.int32) % 2 == 0)[..., None]
    c1 = hx("#FFF7E8")
    c2 = hx("#FCEAD0")
    pin = hx("#F2D4A8")
    rgb = np.where(alt, c1, c2)
    # Delicate vertical pinstripe accent
    line = (1.0 - smoothstep(0.02, 0.045, np.abs(su - 0.5)))[..., None] * 0.25
    rgb = rgb * (1 - line) + pin * line
    save_png(os.path.join(OUT_DIR, "tex_wallpaper_stripes.png"), pack_rgb(rgb))


# 4) Stylized Cartoon Butcher-Block Oak Wood Planks
def gen_wood_butcherblock():
    u, v = make_grid(512, 512)
    planks = 6
    pid = np.floor(v * planks).astype(np.int32)
    pv = (v * planks) % 1.0
    pu = (u * 2 + (pid % 2) * 0.5) % 1.0
    palette = [hx("#DFA15E"), hx("#D49350"), hx("#E5AC6A"), hx("#CE8C48"), hx("#DCA05B"), hx("#D79652")]
    rgb = np.zeros((512, 512, 3), dtype=np.float32)
    for i in range(planks):
        rgb[pid == i] = palette[i]
    # Stylized smooth wood-grain wavy stripes
    n = tile_noise(u, v, 8, seed=42)
    grain = np.sin((v * 24 + n * 2.2) * math.tau) * 0.5 + 0.5
    rgb = rgb * (0.94 + 0.08 * grain[..., None])
    # Plank seams
    seam_v = 1.0 - smoothstep(0.025, 0.055, np.minimum(pv, 1 - pv))
    seam_u = 1.0 - smoothstep(0.008, 0.018, np.minimum(pu, 1 - pu))
    smask = np.maximum(seam_v, seam_u)[..., None] * 0.55
    rgb = rgb * (1 - smask) + hx("#8A5628") * smask
    save_png(os.path.join(OUT_DIR, "tex_wood_butcherblock.png"), pack_rgb(rgb))


# 5) Italian Checkered Gingham Tablecloth (Pasta Portal Circle!)
def gen_checkered_italian():
    u, v = make_grid(512, 512)
    n = 6
    ix = np.floor(u * n).astype(np.int32) % 2
    iy = np.floor(v * n).astype(np.int32) % 2
    rgb = np.zeros((512, 512, 3), dtype=np.float32)
    rgb[(ix == 0) & (iy == 0)] = hx("#FFF8EE")
    rgb[(ix == 1) & (iy == 1)] = hx("#E33B4D")
    rgb[(ix != iy)] = hx("#F48A95")
    # Soft woven cloth texture lines
    weave = (np.sin(u * 120 * math.tau) * np.sin(v * 120 * math.tau)) * 0.02
    rgb = np.clip(rgb + weave[..., None], 0, 1)
    save_png(os.path.join(OUT_DIR, "tex_checkered_italian.png"), pack_rgb(rgb))


# 6) Retro 1950s Diner Checkerboard (Fast Food Portal Circle!)
def gen_diner_checkered():
    u, v = make_grid(512, 512)
    n = 6
    alt = ((np.floor(u * n).astype(np.int32) + np.floor(v * n).astype(np.int32)) % 2 == 0)[..., None]
    rgb = np.where(alt, hx("#FFF8EE"), hx("#2E3140"))
    # Subtle glossy sheen
    tu = (u * n) % 1.0
    tv = (v * n) % 1.0
    edge = np.minimum(np.minimum(tu, 1 - tu), np.minimum(tv, 1 - tv))
    gmask = (1.0 - smoothstep(0.015, 0.035, edge))[..., None] * 0.25
    rgb = rgb * (1 - gmask) + hx("#8B8F9E") * gmask
    save_png(os.path.join(OUT_DIR, "tex_diner_checkered.png"), pack_rgb(rgb))


# 7) Stylized Pastel Ice Glacier & Snow Sparkle (Ice Cream Portal Circle & Snow Ground!)
def gen_ice_glacier():
    u, v = make_grid(512, 512)
    n1 = tile_noise(u, v, 6, seed=91)
    n2 = tile_noise(u, v, 14, seed=92)
    base = hx("#C9F1FF") * (1 - 0.18 * n1[..., None]) + hx("#94DFFF") * (0.18 * n1[..., None])
    # Crisp ice crack veins & bright snow glints
    crack = 1.0 - smoothstep(0.0, 0.08, np.abs(n1 - 0.5))
    glint = smoothstep(0.84, 0.94, n2)
    rgb = np.clip(base + crack[..., None] * 0.16 + glint[..., None] * 0.22, 0, 1)
    save_png(os.path.join(OUT_DIR, "tex_ice_glacier_tile.png"), pack_rgb(rgb))


# 8) BBQ Charcoal Grill Grates & Glowing Cartoon Embers
def gen_bbq_embers():
    u, v = make_grid(512, 512)
    n = tile_noise(u, v, 8, seed=66) * 0.65 + tile_noise(u, v, 16, seed=67) * 0.35
    glow = smoothstep(0.32, 0.78, n)[..., None]
    rgb = hx("#2B2328") * (1 - glow) + (hx("#FF551A") * 0.65 + hx("#FFD038") * 0.35) * glow
    # Crisp dark charcoal metallic grill bars over the embers!
    bar = (1.0 - smoothstep(0.07, 0.12, np.abs(((u * 8) % 1.0) - 0.5)))[..., None]
    cross = (1.0 - smoothstep(0.04, 0.08, np.abs(((v * 2) % 1.0) - 0.5)))[..., None]
    metal = np.maximum(bar, cross)
    rgb = rgb * (1 - metal) + hx("#3B3F4A") * metal
    save_png(os.path.join(OUT_DIR, "tex_bbq_embers_grate.png"), pack_rgb(rgb))


# 9) Warm Bakery Terracotta Tiles with Soft Flour Dust
def gen_bakery_terracotta():
    u, v = make_grid(512, 512)
    n = 4
    tu, tv = (u * n) % 1.0, (v * n) % 1.0
    ix, iy = np.floor(u * n).astype(np.int32), np.floor(v * n).astype(np.int32)
    alt = ((ix + iy) % 2 == 0)[..., None]
    rgb = np.where(alt, hx("#E58C5A"), hx("#D97A4A"))
    flour = smoothstep(0.65, 0.90, tile_noise(u, v, 6, seed=31))[..., None] * 0.24
    rgb = rgb * (1 - flour) + hx("#FFF6E5") * flour
    edge = np.minimum(np.minimum(tu, 1 - tu), np.minimum(tv, 1 - tv))
    gmask = (1.0 - smoothstep(0.02, 0.045, edge))[..., None]
    rgb = rgb * (1 - gmask) + hx("#F4D8B8") * gmask
    save_png(os.path.join(OUT_DIR, "tex_bakery_terracotta.png"), pack_rgb(rgb))


# 10) Cosmic Stylized Starry Galaxy Floor
def gen_cosmic_galaxy():
    u, v = make_grid(512, 512)
    n1 = tile_noise(u, v, 5, seed=101)
    n2 = tile_noise(u, v, 10, seed=102)
    rgb = hx("#1E1242") * (1 - n1[..., None]) + hx("#4A1E8A") * n1[..., None]
    neb = smoothstep(0.55, 0.85, n2)[..., None] * 0.45
    rgb = rgb * (1 - neb) + hx("#2AD8FF") * neb
    # Crisp twinkling stars
    rng = np.random.RandomState(103)
    for _ in range(90):
        sx, sy = rng.uniform(0.02, 0.98), rng.uniform(0.02, 0.98)
        sr = rng.uniform(0.005, 0.015)
        d = np.sqrt((u - sx) ** 2 + (v - sy) ** 2)
        s = (1.0 - smoothstep(0.0, sr, d))[..., None]
        col = hx("#FFF6C4") if rng.rand() > 0.35 else hx("#FF8CE0")
        rgb = np.clip(rgb + col * s, 0, 1)
    save_png(os.path.join(OUT_DIR, "tex_cosmic_galaxy.png"), pack_rgb(rgb))


# 10b) Golden Swiss Cheese Floor Tile (512x512)
def gen_cheese_swiss():
    u, v = make_grid(512, 512)
    n1 = tile_noise(u, v, 8, seed=111)
    rgb = hx("#FFD44D") * (0.94 + 0.08 * n1[..., None])
    # Stylized smooth recessed cheese holes (tile-wrapping!)
    holes = [
        (0.18, 0.22, 0.105),
        (0.62, 0.16, 0.075),
        (0.84, 0.44, 0.115),
        (0.38, 0.56, 0.090),
        (0.14, 0.78, 0.070),
        (0.68, 0.80, 0.110),
        (0.46, 0.88, 0.055),
        (0.86, 0.14, 0.055),
    ]
    for cx, cy, rad in holes:
        du = np.abs(u - cx)
        du = np.minimum(du, 1.0 - du)
        dv = np.abs(v - cy)
        dv = np.minimum(dv, 1.0 - dv)
        d = np.sqrt(du * du + dv * dv)
        inside = 1.0 - smoothstep(rad * 0.88, rad, d)
        rim_hi = (1.0 - smoothstep(rad * 0.92, rad * 1.12, d)) * (1.0 - inside)
        # Inner shadow offset down-right
        du2 = ((u - cx + 0.5) % 1.0) - 0.5 - rad * 0.18
        dv2 = ((v - cy + 0.5) % 1.0) - 0.5 - rad * 0.18
        d_in = np.sqrt(du2 * du2 + dv2 * dv2)
        deep = 1.0 - smoothstep(rad * 0.55, rad * 0.95, d_in)
        hole_col = hx("#E09318") * (1 - deep[..., None]) + hx("#B86B0C") * deep[..., None]
        rgb = rgb * (1 - inside[..., None]) + hole_col * inside[..., None]
        rgb = rgb * (1 - rim_hi[..., None] * 0.45) + hx("#FFF3B0") * (rim_hi[..., None] * 0.45)
    save_png(os.path.join(OUT_DIR, "tex_cheese_swiss.png"), pack_rgb(rgb))


# 10c) Tokyo Night Market Dark Indigo Tile with Neon Cyan/Pink Grout (512x512)
def gen_nightmarket_tile():
    u, v = make_grid(512, 512)
    tiles = 4
    tu = (u * tiles) % 1.0
    tv = (v * tiles) % 1.0
    ci = np.floor(u * tiles).astype(int)
    cj = np.floor(v * tiles).astype(int)
    n1 = tile_noise(u, v, 10, seed=112)
    base = hx("#21203A") * (1 - n1[..., None] * 0.25) + hx("#2E2C52") * (n1[..., None] * 0.25)
    grout = np.maximum(
        np.maximum(1.0 - smoothstep(0.02, 0.055, tu), smoothstep(0.945, 0.98, tu)),
        np.maximum(1.0 - smoothstep(0.02, 0.055, tv), smoothstep(0.945, 0.98, tv)),
    )
    glow_band = np.maximum(
        np.maximum(1.0 - smoothstep(0.02, 0.12, tu), smoothstep(0.88, 0.98, tu)),
        np.maximum(1.0 - smoothstep(0.02, 0.12, tv), smoothstep(0.88, 0.98, tv)),
    )
    alt = ((ci + cj) % 2 == 0)[..., None].astype(np.float32)
    neon_col = hx("#FF4DA6") * alt + hx("#3BE8FF") * (1 - alt)
    rgb = base * (1 - glow_band[..., None] * 0.28) + neon_col * (glow_band[..., None] * 0.28)
    rgb = rgb * (1 - grout[..., None] * 0.85) + neon_col * (grout[..., None] * 0.85)
    save_png(os.path.join(OUT_DIR, "tex_nightmarket_neon.png"), pack_rgb(rgb))


# =============================================================================
# TRANSPARENT REAL WEATHER VFX SPRITES (NO FUZZY DOTS!)
# =============================================================================

# 11) Real Crisp 6-Pointed Crystalline Cartoon Snowflake (256x256 RGBA!)
def gen_vfx_snowflake():
    size = 256
    u, v = make_grid(size, size)
    x = (u - 0.5) * 2.0
    y = (v - 0.5) * 2.0
    r = np.sqrt(x * x + y * y)
    ang = np.arctan2(y, x)
    # 6-fold rotational symmetry!
    sector = math.pi / 3.0
    a = np.abs(((ang + math.pi) % sector) - sector * 0.5)
    # Local coords along main arm (px along arm, py perpendicular)
    px = r * np.cos(a)
    py = r * np.sin(a)

    # Main crystalline arm + center hexagon + 2 pairs of crisp V-branches!
    arm = (1.0 - smoothstep(0.032, 0.062, py)) * (1.0 - smoothstep(0.78, 0.86, px))
    core = 1.0 - smoothstep(0.14, 0.21, r)

    # Branch 1 at px=0.38, Branch 2 at px=0.60 angled 55 deg
    def branch(origin_x, length, width):
        bx = px - origin_x
        by = py
        ca, sa = math.cos(math.radians(52)), math.sin(math.radians(52))
        lx = bx * ca + by * sa
        ly = np.abs(-bx * sa + by * ca)
        return (1.0 - smoothstep(width * 0.6, width, ly)) * smoothstep(-0.02, 0.02, lx) * (1.0 - smoothstep(length * 0.85, length, lx))

    b1 = branch(0.34, 0.30, 0.048)
    b2 = branch(0.56, 0.22, 0.044)
    tip = 1.0 - smoothstep(0.04, 0.09, np.sqrt((px - 0.82) ** 2 + py ** 2))

    shape = np.clip(np.maximum.reduce([arm, core, b1, b2, tip]), 0.0, 1.0)
    glow = (1.0 - smoothstep(0.1, 0.92, r)) * 0.22
    alpha = np.clip(np.maximum(shape, glow), 0.0, 1.0)

    rgba = np.zeros((size, size, 4), dtype=np.float32)
    # Bright icy-white center with soft sky-blue outer sheen
    col = hx("#FFFFFF") * shape[..., None] + hx("#BEEFFF") * (1 - shape[..., None])
    rgba[:, :, :3] = col
    rgba[:, :, 3] = alpha
    save_png(os.path.join(OUT_DIR, "vfx_snowflake.png"), rgba)


# 12) Crystalline Ice-Shard & Frost-Fern Screen Freeze Vignette (1024x576 RGBA, clear center!)
def gen_vfx_frost_screen():
    w, h = 1024, 576
    u, v = make_grid(w, h)
    dx = (u - 0.5) * 2.0
    dy = (v - 0.5) * 2.0
    ellip = np.sqrt(dx * dx * 0.92 + dy * dy * 1.10)
    ang = np.arctan2(dy, dx)

    # Radial sharp ice-shard spikes pointing INWARD from the edges/corners!
    spike1 = np.abs(np.sin(ang * 18.0 + 0.4)) ** 1.8
    spike2 = np.abs(np.sin(ang * 31.0 - 1.1)) ** 2.4
    spike3 = np.abs(np.cos(ang * 53.0 + 2.3)) ** 3.0
    n_med = tile_noise(u, v, 14, seed=501)
    n_fine = tile_noise(u, v, 36, seed=502)
    n_crisp = tile_noise(u, v, 72, seed=503)

    # Corner boost (stronger ice buildup in all 4 screen corners!)
    corner = np.minimum(1.0, (np.abs(dx) * np.abs(dy)) ** 0.75 * 1.25)
    shard_reach = 0.22 * spike1 + 0.14 * spike2 + 0.08 * spike3 + 0.26 * corner + (n_med - 0.5) * 0.16

    # Main translucent icy haze border (center < 0.65 stays 100% crystal clear!)
    base_frost = smoothstep(0.76, 1.24, ellip + shard_reach * 0.85)
    # Sharp crystalline ice needles & jagged frost teeth along the inner freeze rim
    needle_mask = smoothstep(0.84, 1.06, ellip + shard_reach) * (1.0 - smoothstep(1.18, 1.48, ellip))
    ridge = np.clip(1.0 - np.abs(n_fine - 0.5) * 6.5, 0.0, 1.0)
    micro_ice = smoothstep(0.54, 0.82, n_crisp)
    crystal_veins = np.clip(ridge * 0.85 + micro_ice * 0.45, 0.0, 1.0) * smoothstep(0.72, 1.02, ellip + shard_reach * 0.9)

    # Stamp crisp glowing snowflakes tucked into all 4 frozen corners!
    corner_flakes = np.zeros((h, w), dtype=np.float32)
    aspect = w / float(h)
    flake_spots = [
        (0.055, 0.095, 0.068, 0.2),
        (0.945, 0.095, 0.068, -0.3),
        (0.055, 0.905, 0.068, 0.5),
        (0.945, 0.905, 0.068, -0.1),
        (0.135, 0.055, 0.042, 0.8),
        (0.865, 0.945, 0.042, 0.1),
        (0.032, 0.255, 0.038, -0.4),
        (0.968, 0.745, 0.038, 0.4),
    ]
    for fx, fy, fr, frot in flake_spots:
        lx = (u - fx) * aspect / fr
        ly = (v - fy) / fr
        rr = np.sqrt(lx * lx + ly * ly)
        aa = np.abs(((np.arctan2(ly, lx) + frot + math.pi) % (math.pi / 3.0)) - math.pi / 6.0)
        ppx = rr * np.cos(aa)
        ppy = rr * np.sin(aa)
        arm = (1.0 - smoothstep(0.05, 0.11, ppy)) * (1.0 - smoothstep(0.78, 0.95, ppx))
        bx = ppx - 0.42
        ca, sa = math.cos(math.radians(54)), math.sin(math.radians(54))
        br_x = bx * ca + ppy * sa
        br_y = np.abs(-bx * sa + ppy * ca)
        br = (1.0 - smoothstep(0.04, 0.09, br_y)) * smoothstep(-0.02, 0.03, br_x) * (1.0 - smoothstep(0.28, 0.36, br_x))
        corner_flakes = np.maximum(corner_flakes, np.clip(np.maximum(arm, br), 0.0, 1.0))

    alpha = np.clip(base_frost * 0.68 + needle_mask * 0.24 + crystal_veins * 0.42 + corner_flakes * 0.78, 0.0, 0.94)
    # Deep frosty glacier-cyan outer border, bright crisp snow-white crystal veins & corner snowflakes!
    ice_base = hx("#6FD8FF") * smoothstep(0.85, 1.38, ellip)[..., None] + hx("#BCEEFF") * (1.0 - smoothstep(0.85, 1.38, ellip)[..., None])
    highlight = np.clip(crystal_veins * 0.75 + corner_flakes + needle_mask * 0.35, 0.0, 1.0)[..., None]
    ice_col = ice_base * (1.0 - highlight) + hx("#FFFFFF") * highlight

    rgba = np.zeros((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = ice_col
    rgba[:, :, 3] = alpha
    save_png(os.path.join(OUT_DIR, "vfx_frost_screen.png"), rgba)


# 13) Crisp Cartoon Raindrop Streak (128x256 RGBA)
def gen_vfx_rain_streak():
    w, h = 128, 256
    u, v = make_grid(w, h)
    x = (u - 0.5) * 2.0
    y = (v - 0.5) * 2.0
    # Teardrop elongated streak
    width = 0.18 * (0.35 + 0.65 * smoothstep(-0.9, 0.8, y))
    a = (1.0 - smoothstep(width * 0.4, width, np.abs(x))) * smoothstep(-0.95, -0.3, y) * (1.0 - smoothstep(0.65, 0.95, y))
    rgba = np.zeros((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = hx("#D6F2FF")
    rgba[:, :, 3] = np.clip(a, 0, 1)
    save_png(os.path.join(OUT_DIR, "vfx_rain_streak.png"), rgba)


# 14) Glowing 4-Point Cartoon Heat Ember / Star Sparkle (256x256 RGBA)
def gen_vfx_ember_spark():
    s = 256
    u, v = make_grid(s, s)
    x, y = (u - 0.5) * 2.0, (v - 0.5) * 2.0
    r = np.sqrt(x * x + y * y)
    star = np.exp(-np.abs(x) * 9.0) * np.exp(-np.abs(y) * 2.2) + np.exp(-np.abs(y) * 9.0) * np.exp(-np.abs(x) * 2.2)
    core = np.exp(-r * 3.8)
    alpha = np.clip(star * 0.9 + core * 0.9, 0.0, 1.0) * (1.0 - smoothstep(0.75, 0.98, r))
    rgba = np.zeros((s, s, 4), dtype=np.float32)
    rgba[:, :, :3] = hx("#FFFFFF") * core[..., None] + hx("#FFD56B") * (1 - core[..., None])
    rgba[:, :, 3] = alpha
    save_png(os.path.join(OUT_DIR, "vfx_ember_spark.png"), rgba)


# 15) Stylized Cartoon Swirling Leaf (256x256 RGBA)
def gen_vfx_wind_leaf():
    s = 256
    u, v = make_grid(s, s)
    x, y = (u - 0.5) * 2.0, (v - 0.5) * 2.0
    # Rotated almond leaf shape
    ca, sa = math.cos(math.radians(35)), math.sin(math.radians(35))
    lx, ly = x * ca - y * sa, x * sa + y * ca
    body = 1.0 - smoothstep(0.0, 0.08, (lx * lx) / 0.55 + (ly * ly) / 0.16 - 1.0)
    vein = (1.0 - smoothstep(0.015, 0.04, np.abs(ly))) * body
    rgba = np.zeros((s, s, 4), dtype=np.float32)
    rgba[:, :, :3] = hx("#7AE36B") * (1 - vein[..., None] * 0.4) + hx("#D4FFBA") * (vein[..., None] * 0.4)
    rgba[:, :, 3] = np.clip(body, 0, 1)
    save_png(os.path.join(OUT_DIR, "vfx_wind_leaf.png"), rgba)


# 16) Glossy Cartoon Toxic Bubble (256x256 RGBA)
def gen_vfx_toxic_bubble():
    s = 256
    u, v = make_grid(s, s)
    x, y = (u - 0.5) * 2.0, (v - 0.5) * 2.0
    r = np.sqrt(x * x + y * y)
    rim = smoothstep(0.55, 0.84, r) * (1.0 - smoothstep(0.84, 0.95, r))
    fill = (1.0 - smoothstep(0.84, 0.95, r)) * 0.32
    shine = 1.0 - smoothstep(0.08, 0.22, np.sqrt((x + 0.34) ** 2 + (y + 0.34) ** 2))
    alpha = np.clip(rim * 0.92 + fill + shine * 0.85, 0.0, 1.0)
    rgba = np.zeros((s, s, 4), dtype=np.float32)
    rgba[:, :, :3] = hx("#8EFF54") * (1 - shine[..., None]) + hx("#FFFFFF") * shine[..., None]
    rgba[:, :, 3] = alpha
    save_png(os.path.join(OUT_DIR, "vfx_toxic_bubble.png"), rgba)


gen_kitchen_marble_tile()
gen_subway_tile_mint()
gen_wallpaper_stripes()
gen_wood_butcherblock()
gen_checkered_italian()
gen_diner_checkered()
gen_ice_glacier()
gen_bbq_embers()
gen_bakery_terracotta()
gen_cosmic_galaxy()
gen_cheese_swiss()
gen_nightmarket_tile()
gen_vfx_snowflake()
gen_vfx_frost_screen()
gen_vfx_rain_streak()
gen_vfx_ember_spark()
gen_vfx_wind_leaf()
gen_vfx_toxic_bubble()
print("[TexGen] ALL 18 TEXTURES & VFX SPRITES GENERATED!")
