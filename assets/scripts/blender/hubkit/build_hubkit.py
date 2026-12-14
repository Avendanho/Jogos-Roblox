"""
Build the DON'T DROP THE FOOD! low-poly Hub kit.
Usage: blender -b --factory-startup -P build_hubkit.py -- [filter_substring ...]
Outputs GLBs to assets/hubkit/glb and a manifest assets/hubkit/hubkit_manifest.json
"""
import bpy, sys, os, math, json, random
from mathutils import Vector, Matrix

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import importlib
import hubkit_lib as H
importlib.reload(H)

ROOT = r"c:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox"
OUT = os.path.join(ROOT, "assets", "hubkit", "glb")
MANIFEST = os.path.join(ROOT, "assets", "hubkit", "hubkit_manifest.json")
NAT = os.path.join(ROOT, r"assets\Models\GLTF format")
FOOD = os.path.join(ROOT, r"assets\Models\GLB format")
KR = os.path.join(ROOT, r"assets\KayKit_Restaurant_Bits_1.0_FREE\Assets\gltf")
KF = os.path.join(ROOT, r"AssetsIA\KayKit_Forest_Nature_Pack_1.0_FREE\Assets\gltf")
HOL = os.path.join(ROOT, r"AssetsIA\Models\GLB format")

# ---------------------------------------------------------------------------
# FOOD PALETTE (sRGB) — every recolor comes from here
# ---------------------------------------------------------------------------
P = {
    "frost_green": "#7BD64F",   # pistachio frosting (island tops / grass)
    "frost_green_dk": "#5FBF3F",
    "choco": "#7B4631",
    "choco_dk": "#5E3324",
    "cream": "#FFF0D2",
    "strawberry": "#F2668B",
    "cookie": "#D99A5B",
    "cookie_dk": "#B97A43",
    "caramel": "#EBA84F",
    "caramel_dk": "#C7843A",
    "vanilla": "#FBE6B4",
    "leaf_green": "#7CD94E",
    "leaf_green_dk": "#58BC3F",
    "leaf_pink": "#FF9ACB",
    "leaf_lemon": "#FFD95E",
    "leaf_mint": "#7EE6C6",
    "trunk": "#8B5A3C",
    "trunk_dk": "#6E432B",
    "cloud": "#FFFFFF",
    "cloud_shadow": "#D8E8FF",
}
C = {k: H.hx(v) for k, v in P.items()}

NATURE_BASE = {
    "grass": P["frost_green"],
    "dirt": P["choco"],
    "stone": P["cookie"],
    "stoneDark": P["cookie_dk"],
    "wood": P["caramel"],
    "woodDark": P["caramel_dk"],
    "woodBark": P["trunk"],
    "woodBarkDark": P["trunk_dk"],
}


def leaves(color, dark=None):
    d = dict(NATURE_BASE)
    d.update({"leafsGreen": color, "leafsDark": dark or color, "leafsFall": color, "leafs": color})
    return {"mat_colors": d}


manifest = {}
if os.path.exists(MANIFEST):
    with open(MANIFEST, "r", encoding="utf-8") as fh:
        manifest = json.load(fh)

FILTERS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def wanted(name):
    return not FILTERS or any(f in name for f in FILTERS)


def finish(o, name, category, outline=None):
    if outline is None:
        outline = H.default_outline(o)
    H.add_outline(o, outline)
    info = H.apply_palette_and_export(o, os.path.join(OUT, name + ".glb"))
    info["category"] = category
    info["outline"] = outline
    manifest[name] = info
    print(f"[HubKit] {name}: tris={info['tris']} colors={info['colors']} bbox={info['bbox_min']}..{info['bbox_max']}")


def kit(path, recolor=None, name="tmp"):
    ms = H.import_model(path)
    if not ms:
        raise RuntimeError("no meshes in " + path)
    return H.object_from_imported(ms, name, recolor)


def xf(o, s=1.0, rz=0.0, rx=0.0, loc=(0, 0, 0)):
    M = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(rx), 4, "X")
    if isinstance(s, (tuple, list)):
        S = Matrix.Diagonal((s[0], s[1], s[2], 1))
    else:
        S = Matrix.Scale(s, 4)
    o.data.transform(M @ S)
    return o


# ---------------------------------------------------------------------------
# PROCEDURAL TERRAIN: floating cake islands
# ---------------------------------------------------------------------------

def smooth_noise(seed, n_terms=4):
    rnd = random.Random(seed)
    terms = [(k, rnd.uniform(0, math.tau), 1.0 / (1 + i)) for i, k in enumerate(rnd.sample([2, 3, 4, 5, 6, 7, 9], n_terms))]
    norm = sum(t[2] for t in terms)
    return lambda th: sum(a * math.sin(k * th + ph) for k, ph, a in terms) / norm


def make_island(name, R, seed=1, sides=None, under_scale=0.55, top_col="frost_green"):
    rnd = random.Random(seed)
    sides = sides or max(28, int(R * 1.15))
    shape = smooth_noise(seed)
    drip_n = smooth_noise(seed + 17, 3)
    D = 1.0 + R * 0.035          # drip depth
    ch1 = 1.0 + R * 0.03         # upper chocolate band
    cr = 0.7 + R * 0.014         # cream filling
    ch2 = 1.6 + R * 0.05         # lower chocolate band
    under = R * under_scale      # cookie underside depth

    mb = H.MB()
    th = [math.tau * i / sides for i in range(sides)]
    rad = [R * (1 + 0.07 * shape(t)) for t in th]

    def ring(mul, z, jr=0.0, jz=0.0, zfun=None):
        idx = []
        for i, t in enumerate(th):
            r = rad[i] * mul * (1 + rnd.uniform(-jr, jr))
            zz = z + (zfun(i, t) if zfun else 0) + rnd.uniform(-jz, jz)
            idx.append(mb.v((math.cos(t) * r, math.sin(t) * r, zz)))
        return idx

    def band(a, b, col, alt=None, smooth=True):
        for i in range(sides):
            j = (i + 1) % sides
            c = col
            if alt is not None and (i % 2 == 1):
                c = alt
            mb.f([a[i], a[j], b[j], b[i]], c, smooth)

    green = C[top_col]
    green_dk = H.shade(green, 0.93)

    # top surface (gentle bumps), fan + 2 inner rings
    center = mb.v((0, 0, 0.0))
    r_in1 = ring(0.38, 0.0, jz=0.12)
    r_in2 = ring(0.72, 0.0, jz=0.18)
    r_top = ring(0.97, 0.0)
    for i in range(sides):
        j = (i + 1) % sides
        mb.f([center, r_in1[i], r_in1[j]], green, False)
    band(r_in1, r_in2, green, None, False)
    band(r_in2, r_top, green, None, False)
    # rounded frosting lip + drips
    r_lip = ring(1.0, -0.45 - R * 0.004)

    def drip(i, t):
        d = max(0.0, drip_n(t * 2.3 + 0.7)) ** 1.6
        return -(0.5 + D * d * 1.25) * (1.0 if i % 2 == 0 else 0.55)

    r_drip = ring(1.01, -0.8, zfun=drip)
    band(r_top, r_lip, green)
    band(r_lip, r_drip, green_dk)
    z1 = -0.9 - D * 1.25 - ch1
    r_c1 = ring(1.0, z1)
    band(r_drip, r_c1, C["choco"])
    r_cr_a = ring(1.035, z1 - 0.05)
    r_cr_b = ring(1.035, z1 - 0.05 - cr)
    r_c2a = ring(1.0, z1 - 0.1 - cr)
    band(r_c1, r_cr_a, C["cream"])
    band(r_cr_a, r_cr_b, C["cream"])
    band(r_cr_b, r_c2a, C["cream"])
    z2 = z1 - 0.1 - cr - ch2
    r_c2b = ring(0.985, z2)
    band(r_c2a, r_c2b, C["choco"])
    # cookie underside (faceted, jagged)
    r_u1 = ring(0.86, z2 - under * 0.22, jr=0.05, jz=under * 0.04)
    r_u2 = ring(0.62, z2 - under * 0.52, jr=0.08, jz=under * 0.06)
    r_u3 = ring(0.30, z2 - under * 0.82, jr=0.12, jz=under * 0.06)
    band(r_c2b, r_u1, C["cookie"], C["cookie_dk"], False)
    band(r_u1, r_u2, C["cookie_dk"], C["cookie"], False)
    band(r_u2, r_u3, C["cookie"], C["cookie_dk"], False)
    tip = mb.v((rnd.uniform(-R * 0.05, R * 0.05), rnd.uniform(-R * 0.05, R * 0.05), z2 - under))
    for i in range(sides):
        j = (i + 1) % sides
        mb.f([r_u3[j], r_u3[i], tip], C["cookie_dk"] if i % 2 else C["cookie"], False)
    o = mb.to_object(name)
    return o


def make_cloud(name, seed):
    rnd = random.Random(seed)
    mb = H.MB()
    n = rnd.randint(4, 6)
    for i in range(n):
        x = (i - (n - 1) / 2) * rnd.uniform(5.5, 7.0)
        r = rnd.uniform(5.0, 8.5) * (1.25 if abs(i - (n - 1) / 2) < 1 else 1.0)
        mb.ico((x, rnd.uniform(-2.5, 2.5), r * 0.55), r, C["cloud"], scale=(1, 0.8, 0.8), subdiv=2, bottom_col=C["cloud_shadow"], smooth=True)
    return mb.to_object(name)


def make_slab(name, outline_pts, thick, top_col, side_col, inner_scale=None, inner_col=None):
    """Flat path/plaza slab from a 2D outline (CCW)."""
    mb = H.MB()
    n = len(outline_pts)
    top = [mb.v((x, y, 0.0)) for x, y in outline_pts]
    bot = [mb.v((x, y, -thick)) for x, y in outline_pts]
    if inner_scale:
        cx = sum(p[0] for p in outline_pts) / n
        cy = sum(p[1] for p in outline_pts) / n
        inner = [mb.v((cx + (x - cx) * inner_scale, cy + (y - cy) * inner_scale, 0.02)) for x, y in outline_pts]
        for i in range(n):
            j = (i + 1) % n
            mb.f([top[i], top[j], inner[j], inner[i]], top_col)
        mb.f(inner, inner_col)
    else:
        mb.f(top, top_col)
    mb.f(list(reversed(bot)), side_col)
    for i in range(n):
        j = (i + 1) % n
        mb.f([bot[i], bot[j], top[j], top[i]], side_col)
    return mb.to_object(name)


def stadium(L, W, seg=10):
    r = W / 2
    pts = []
    for i in range(seg + 1):
        a = -math.pi / 2 + math.pi * i / seg
        pts.append((L / 2 - r + math.cos(a) * r, math.sin(a) * r))
    for i in range(seg + 1):
        a = math.pi / 2 + math.pi * i / seg
        pts.append((-L / 2 + r + math.cos(a) * r, math.sin(a) * r))
    return pts


def circle(R, seg=48):
    return [(math.cos(math.tau * i / seg) * R, math.sin(math.tau * i / seg) * R) for i in range(seg)]


# ---------------------------------------------------------------------------
# ASSET REGISTRY
# ---------------------------------------------------------------------------
JOBS = []


def job(name):
    def deco(fn):
        JOBS.append((name, fn))
        return fn
    return deco


# --- terrain ---------------------------------------------------------------
for nm, R, seed in [("island_main", 84, 3), ("island_base", 33, 11), ("island_base_b", 33, 29),
                    ("island_small", 18, 41), ("island_medium", 24, 53), ("island_tiny", 8, 67)]:
    def _f(nm=nm, R=R, seed=seed):
        o = make_island(nm, R, seed)
        finish(o, nm, "terrain", outline=min(0.4, 0.12 + R * 0.004))
    job(nm)(_f)

for i in range(3):
    def _c(i=i):
        o = make_cloud(f"cloud_{i}", 100 + i)
        finish(o, f"cloud_{i}", "sky", outline=0.45)
    job(f"cloud_{i}")(_c)


@job("plaza_disc")
def _plaza():
    o = make_slab("plaza_disc", circle(34, 56), 0.5, C["caramel"], C["caramel_dk"], inner_scale=0.92, inner_col=C["vanilla"])
    finish(o, "plaza_disc", "terrain", outline=0.18)


@job("path_strip")
def _path():
    o = make_slab("path_strip", stadium(40, 11), 0.4, C["caramel"], C["caramel_dk"], inner_scale=0.9, inner_col=C["vanilla"])
    finish(o, "path_strip", "terrain", outline=0.15)


# --- trees (Kenney nature + KayKit Forest chunky trees, vibrant candy/green recolors) ---
TREES = [
    ("tree_default", "green", 18), ("tree_default", "pink", 16), ("tree_oak", "green", 19), ("tree_oak", "lemon", 17),
    ("tree_fat", "pink", 16), ("tree_fat", "mint", 16), ("tree_detailed", "green", 20), ("tree_pineRoundA", "green", 22),
    ("tree_pineTallA", "green", 24), ("tree_cone", "mint", 18), ("tree_palmTall", "green", 21), ("tree_blocks", "lemon", 17),
]
LEAF = {"green": (P["leaf_green"], P["leaf_green_dk"]), "pink": (P["leaf_pink"], "#F27DB6"),
        "lemon": (P["leaf_lemon"], "#F2C543"), "mint": (P["leaf_mint"], "#5FD1AE")}
for src, var, size in TREES:
    nm = f"{src}_{var}"

    def _t(src=src, var=var, size=size, nm=nm):
        o = kit(os.path.join(NAT, src + ".glb"), leaves(*LEAF[var]), nm)
        H.normalize(o, size, "z")
        finish(o, nm, "tree")
    job(nm)(_t)

# KayKit Forest chunky cartoon trees (match Inspiracao round lush silhouettes!)
KAY_TREES = [
    ("Tree_1_A_Color1", "kay_tree_round_green", 20, None),
    ("Tree_2_A_Color1", "kay_tree_pine_green", 22, None),
    ("Tree_3_A_Color1", "kay_tree_lush_green", 19, None),
    ("Tree_4_A_Color1", "kay_tree_tall_green", 21, None),
    ("Bush_1_A_Color1", "kay_bush_round", 6.5, None),
    ("Bush_3_A_Color1", "kay_bush_berry", 5.5, None),
]
for src, nm, size, rec in KAY_TREES:
    def _kt(src=src, nm=nm, size=size, rec=rec):
        o = kit(os.path.join(KF, src + ".gltf"), rec, nm)
        H.normalize(o, size, "z")
        finish(o, nm, "tree")
    job(nm)(_kt)

# --- nature props ------------------------------------------------------------
NATURE_PROPS = [
    ("rock_largeA", 11), ("rock_largeC", 11), ("rock_tallA", 12), ("stone_largeA", 9), ("stone_tallB", 11),
    ("plant_bushLarge", 7), ("plant_bush", 5), ("plant_bushDetailed", 6), ("grass_large", 3),
    ("flower_redA", 3), ("flower_yellowA", 3), ("flower_purpleA", 3),
    ("mushroom_red", 4.5), ("mushroom_redGroup", 5.5), ("mushroom_tanTall", 5),
    ("fence_simple", 9), ("stump_round", 4), ("log_stack", 6.5), ("lily_large", 4.5),
]
for src, size in NATURE_PROPS:
    def _n(src=src, size=size):
        rec = {"mat_colors": dict(NATURE_BASE, colorRed=P["strawberry"], _defaultMat=P["cream"])}
        o = kit(os.path.join(NAT, src + ".glb"), rec, src)
        H.normalize(o, size, "max")
        finish(o, src, "nature")
    job(src)(_n)

# --- giant food landmarks (Kenney Food Kit, native food colors) -------------
FOODS = [
    ("donut-sprinkles", 14), ("donut-chocolate", 13), ("cupcake", 12), ("ice-cream", 17), ("lollypop", 17),
    ("cake-birthday", 13), ("burger-cheese", 12), ("pizza", 14), ("watermelon", 12), ("popsicle", 15),
    ("sundae", 13), ("candy-bar", 12), ("cookie-chocolate", 10), ("taco", 10), ("sushi-salmon", 9),
    ("croissant", 10), ("pancakes", 10), ("waffle", 10), ("cherries", 9), ("strawberry", 9), ("apple", 8),
    ("banana", 10), ("pineapple", 13), ("muffin", 10), ("hot-dog", 11), ("fries", 11), ("soda", 12),
    ("cake", 12), ("pie", 11), ("whipped-cream", 10), ("egg", 5), ("plate-dinner", 6), ("cutting-board-round", 6),
    ("frying-pan", 7), ("rollingPin", 7), ("whisk", 5),
]
for src, size in FOODS:
    nm = "food_" + src.replace("-", "_")

    def _fd(src=src, size=size, nm=nm):
        o = kit(os.path.join(FOOD, src + ".glb"), None, nm)
        H.normalize(o, size, "max")
        finish(o, nm, "food")
    job(nm)(_fd)


@job("portal_donut")
def _portal():
    # Smooth chunky low-poly frosted pink cartoon Donut Portal Arch with 3D sprinkles on BOTH front and back!
    mb = H.MB()
    maj_r = 12.2
    min_r = 4.2
    maj_seg = 24
    min_seg = 12
    z_center = maj_r + min_r * 0.72
    dough = H.hx("#E8A456")
    dough_dk = H.hx("#D48B3E")
    frost = H.hx("#FF7AB8")
    frost_hi = H.hx("#FF99CA")

    rings = []
    for i in range(maj_seg):
        th = math.tau * i / maj_seg
        cx, cz = math.cos(th) * maj_r, z_center + math.sin(th) * maj_r
        rx, rz = math.cos(th), math.sin(th)
        ring = []
        for j in range(min_seg):
            ph = math.tau * j / min_seg
            # Slightly puff out frosting on the front/back and upper arc
            r_loc = min_r * (1.08 if abs(math.sin(ph)) > 0.35 else 1.0)
            px = cx + rx * math.cos(ph) * r_loc
            py = math.sin(ph) * r_loc * 1.05
            pz = cz + rz * math.cos(ph) * r_loc
            ring.append(mb.v((px, py, pz)))
        rings.append(ring)

    for i in range(maj_seg):
        ni = (i + 1) % maj_seg
        th = math.tau * (i + 0.5) / maj_seg
        for j in range(min_seg):
            nj = (j + 1) % min_seg
            ph = math.tau * (j + 0.5) / min_seg
            # Pink frosting covers both front/back outer faces & upper arch; golden dough peeks at outer rim & bottom!
            wave = 0.22 * math.sin(th * 6.0)
            is_frost = (abs(math.sin(ph)) > (0.28 + wave)) or (math.sin(th) > 0.2 and math.cos(ph) < 0.3)
            if is_frost:
                col = frost_hi if math.sin(th) > 0.35 else frost
            else:
                col = dough if math.sin(th) > -0.2 else dough_dk
            mb.f([rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]], col, True)

    # Chunky 3D colorful cartoon sprinkles on BOTH front (+Y) and back (-Y)!
    sp_cols = [H.hx("#FFE14D"), H.hx("#5CE1FF"), H.hx("#7BE86B"), H.hx("#FFFFFF"), H.hx("#B97AFF")]
    rnd = random.Random(42)
    for idx in range(28):
        th = math.tau * idx / 28.0 + rnd.uniform(-0.08, 0.08)
        if math.sin(th) < -0.55:
            continue
        for side in (-1, 1):
            r_sp = maj_r + rnd.uniform(-2.0, 2.0)
            sx = math.cos(th) * r_sp
            sz = z_center + math.sin(th) * r_sp
            sy = side * (min_r * 1.04)
            col = sp_cols[(idx + (0 if side > 0 else 2)) % len(sp_cols)]
            mb.box((sx, sy, sz), (1.45, 0.55, 0.55), col, rot_z=0.0)

    # Two golden biscuit feet grounding the donut arch
    for sx in (-10.2, 10.2):
        mb.cylinder((sx, 0, 0), 3.4, 3.6, C["cookie"], sides=10, top_col=C["caramel"], r_top=2.9)

    o = mb.to_object("portal_donut")
    H.normalize(o, 34, "z")
    finish(o, "portal_donut", "landmark", outline=0.4)


# --- holiday / candy props -------------------------------------------------
HOLIDAY = [("candy-cane-red", 9), ("candy-cane-green", 9), ("gingerbread-man", 6), ("lantern", 4),
           ("present-a-round", 3.5), ("present-b-cube", 3.5), ("bench", 7), ("lights-colored", 8)]
for src, size in HOLIDAY:
    nm = "candy_" + src.replace("-", "_")

    def _h(src=src, size=size, nm=nm):
        o = kit(os.path.join(HOL, src + ".glb"), None, nm)
        H.normalize(o, size, "max")
        finish(o, nm, "candy")
    job(nm)(_h)

# --- restaurant props (KayKit, x2 => studs) --------------------------------
KAY_PROPS = ["table_round_A_decorated", "table_round_A_small", "chair_A", "crate_tomatoes", "crate_cheese", "crate_buns",
             "crate_carrots", "pot_A_stew", "stove_multi_decorated", "fridge_A_decorated", "kitchencounter_straight_A_decorated"]
for src in KAY_PROPS:
    nm = "kay_" + src

    def _k(src=src, nm=nm):
        o = kit(os.path.join(KR, src + ".gltf"), None, nm)
        xf(o, 2.0)
        H.normalize(o, None)
        finish(o, nm, "restaurant")
    job(nm)(_k)


# --- composites --------------------------------------------------------------

def compose(parts, name):
    o = H.join(parts, name)
    return o


def make_striped_awning(width, depth, height, col_a, col_b, stripes=7):
    """Chunky solid low-poly striped cartoon awning (like Inspiracao/mapa1.jpg!) — visible & bright from every angle."""
    mb = H.MB()
    sw = width / stripes
    for i in range(stripes):
        col = col_a if i % 2 == 0 else col_b
        col_dk = H.shade(col, 0.88)
        cx = -width / 2 + (i + 0.5) * sw
        # Solid chunky sloped canopy beam (built in 3 stepped boxes for crisp cartoon overhang!)
        mb.box((cx, -depth * 0.25, height * 0.85), (sw * 1.02, depth * 0.55, 0.55), col)
        mb.box((cx, depth * 0.22, height * 0.52), (sw * 1.02, depth * 0.55, 0.55), col)
        # Bold front valance flap hanging down cleanly
        mb.box((cx, depth * 0.45, height * 0.16), (sw * 1.02, 0.42, height * 0.55), col_dk)
    return mb.to_object("awning")


@job("base_kitchen_shell")
def _kitchen_shell():
    """Modular Base Kitchen shell (<15k tris for Roblox 20k limit!): crisp checkered kitchen floor + KayKit walls/windows/pillars + scalloped striped awning."""
    parts = []
    k = lambda src: kit(os.path.join(KR, src + ".gltf"), None, "p")
    # Crisp flat-shaded 10x10 black-and-cream checkered kitchen floor slab (super lightweight, 0 wasted tris!)
    fl_mb = H.MB()
    c_white = H.hx("#FFF5E4")
    c_dark = H.hx("#3A3544")
    c_side = H.hx("#D99A5B")
    for ix in range(-5, 5):
        for iy in range(-5, 5):
            col = c_white if (ix + iy) % 2 == 0 else c_dark
            fl_mb.box((ix * 2 + 1, iy * 2 + 1, 0.25), (2.0, 2.0, 0.5), col)
    parts.append(fl_mb.to_object("floor_checkered"))
    # back wall (y = -10) - clean walls to stay comfortably under Roblox 20k tri limit
    for ix in range(-2, 3):
        parts.append(xf(k("wall"), loc=(ix * 4, -10 + 0.25, 0.5)))
    # side walls (open windows for breezy cartoon diner feel)
    for side in (-1, 1):
        for iy in range(-2, 3):
            src = "wall_window_open" if iy in (-1, 1) else "wall"
            parts.append(xf(k(src), rz=90, loc=(side * (10 - 0.25), iy * 4, 0.5)))
    # front corner walls (wide open entrance in middle)
    for side in (-1, 1):
        parts.append(xf(k("wall_half"), rz=0 if side < 0 else 180, loc=(side * 10, 10 - 0.25, 0.5)))
        parts.append(xf(k("pillar_A"), loc=(side * 6, 10 - 0.3, 0.5)))
    # Chunky striped cartoon awning right over the front entrance!
    aw = make_striped_awning(12.6, 3.6, 2.0, H.hx("#F25C78"), H.hx("#FFF7EC"), stripes=7)
    xf(aw, loc=(0, 11.4, 3.7))
    parts.append(aw)
    o = compose(parts, "base_kitchen_shell")
    xf(o, 2.0)
    H.normalize(o, None)
    finish(o, "base_kitchen_shell", "building", outline=0.22)


@job("base_kitchen_backline")
def _kitchen_backline():
    """Modular KayKit kitchen equipment line (<17k tris for Roblox 20k limit!): fridges, stove, oven, counters."""
    parts = []
    k = lambda src: kit(os.path.join(KR, src + ".gltf"), None, "p")
    line = ["fridge_A_decorated", "kitchencounter_straight_A_decorated", "stove_multi_decorated",
            "oven", "fridge_A_decorated"]
    for i, src in enumerate(line):
        x = -4 + i * 2
        parts.append(xf(k(src), rz=180, loc=(x, 0, 0)))
    o = compose(parts, "base_kitchen_backline")
    xf(o, 2.2)
    H.normalize(o, None)
    finish(o, "base_kitchen_backline", "building", outline=0.14)


STALL_COLORS = {
    "shop": (H.hx("#F25C78"), H.hx("#FFF7EC")),     # Red & cream awning
    "pets": (H.hx("#A855F7"), H.hx("#FFF7EC")),     # Purple & cream awning (like Inspiracao/mapa1.jpg!)
    "rebirth": (H.hx("#F5B027"), H.hx("#FFF7EC")),  # Gold & cream awning
    "top": (H.hx("#3B9BF6"), H.hx("#FFF7EC")),      # Sky blue & cream awning
}
STALLS = {
    "shop": ["frying-pan", "burger-cheese", "fries"],
    "pets": ["egg", "egg", "egg"],
    "rebirth": ["cake-birthday"],
    "top": ["cookie-chocolate", "donut-sprinkles", "cupcake"],
}
for key, goods in STALLS.items():
    nm = "stall_" + key

    def _s(key=key, goods=goods, nm=nm):
        parts = []
        for x in (-1, 1):
            parts.append(xf(kit(os.path.join(KR, "kitchencounter_straight_A_decorated.gltf"), None, "c"), loc=(x, 0, 0)))
        for x in (-2.05, 2.05):
            parts.append(xf(kit(os.path.join(KR, "pillar_A.gltf"), None, "p"), loc=(x, -0.85, 0)))
            parts.append(xf(kit(os.path.join(KR, "pillar_A.gltf"), None, "p"), loc=(x, 0.85, 0)))
        ca, cb = STALL_COLORS[key]
        aw = make_striped_awning(5.0, 2.8, 1.35, ca, cb, stripes=7)
        xf(aw, loc=(0, 0.15, 3.65))
        parts.append(aw)
        for i, g in enumerate(goods):
            go = kit(os.path.join(FOOD, g + ".glb"), None, "g")
            H.normalize(go, 1.05 if len(goods) > 1 else 1.75, "max")
            xf(go, loc=((i - (len(goods) - 1) / 2) * 1.15, -0.05, 2.12))
            parts.append(go)
        o = compose(parts, nm)
        xf(o, 2.4, rz=180)  # counter faces +Y => Roblox -Z (towards hub centre)
        H.normalize(o, None)
        finish(o, nm, "building", outline=0.16)
    job(nm)(_s)


@job("bridge_wood")
def _bridge():
    # Warm golden-caramel wooden plank bridge (recolor stone planks to warm caramel wood too!)
    bridge_mats = dict(NATURE_BASE)
    bridge_mats["stone"] = P["caramel"]
    bridge_mats["stoneDark"] = P["caramel_dk"]
    bridge_mats["wood"] = "#E3A65D"
    bridge_mats["woodDark"] = "#B97A3E"
    bridge_mats["woodBark"] = P["trunk"]
    parts = []
    for i in range(5):
        parts.append(xf(kit(os.path.join(NAT, "bridge_wood.glb"), {"mat_colors": bridge_mats}, "b"), loc=(0, (i - 2) * 1.0, 0)))
    o = compose(parts, "bridge_wood")
    xf(o, 10.0)
    H.normalize(o, None, ground=False)
    finish(o, "bridge_wood", "terrain", outline=0.16)


# ---------------------------------------------------------------------------
for name, fn in JOBS:
    if not wanted(name):
        continue
    H.reset()
    try:
        fn()
    except Exception as e:
        import traceback
        traceback.print_exc()
        print(f"[HubKit] FAILED {name}: {e}")
    with open(MANIFEST, "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, indent=1)
print("[HubKit] DONE", len(manifest))
