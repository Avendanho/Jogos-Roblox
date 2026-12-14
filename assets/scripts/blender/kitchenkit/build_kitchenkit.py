"""
Build the DON'T DROP THE FOOD! Giant Kitchen Lobby & 9 Transformable Portals kit.
Style: Micro-Chefs in a Giant Kitchen (Toy Story / Ratatouille low-poly flat-color).
CRITICAL: ZERO black outlines on architecture/environment/furniture (outline=0) ->
  - Zero z-fighting on KayKit ovens/counters
  - Clean, dynamic, bright low-poly shading
  - Black cartoon outlines are reserved EXCLUSIVELY for collectible Brainrot foods & pets!
CONVENTION: Every directional asset's FRONT faces Blender -Y => Roblox -Z (CFrame.lookAt LookVector!).
"""
import bpy
import sys
import os
import math
import json
import random
from mathutils import Vector, Matrix

ROOT = r"c:\Users\adrie\OneDrive\Área de Trabalho\Jogos Roblox"
sys.path.append(os.path.join(ROOT, r"assets\scripts\blender\hubkit"))
import importlib
import hubkit_lib as H
importlib.reload(H)

OUT = os.path.join(ROOT, "assets", "kitchenkit", "glb")
MANIFEST = os.path.join(ROOT, "assets", "kitchenkit", "kitchenkit_manifest.json")
FOOD = os.path.join(ROOT, r"assets\Models\GLB format")
KR = os.path.join(ROOT, r"assets\KayKit_Restaurant_Bits_1.0_FREE\Assets\gltf")

C = {
    "cream": H.hx("#FFF5E4"),
    "cream_dk": H.hx("#E8D8BE"),
    "wood": H.hx("#D99B5E"),
    "wood_dk": H.hx("#AE7440"),
    "wood_lt": H.hx("#ECC189"),
    "mint": H.hx("#6AD9C5"),
    "mint_lt": H.hx("#B8F2E6"),
    "mint_dk": H.hx("#3FA998"),
    "ice": H.hx("#9EE7FF"),
    "ice_lt": H.hx("#DDF6FF"),
    "red": H.hx("#E84A5F"),
    "red_dk": H.hx("#B83246"),
    "orange": H.hx("#FF8A3D"),
    "gold": H.hx("#FFD046"),
    "gold_dk": H.hx("#DDA424"),
    "charcoal": H.hx("#333642"),
    "charcoal_lt": H.hx("#4D5263"),
    "steel": H.hx("#C4CED9"),
    "steel_dk": H.hx("#8C99A8"),
    "brick": H.hx("#D96B43"),
    "brick_dk": H.hx("#B24E2E"),
    "purple": H.hx("#8E5CF6"),
    "purple_dk": H.hx("#5C35B5"),
    "cyan": H.hx("#38E8FF"),
    "cheese": H.hx("#FFD449"),
    "cheese_dk": H.hx("#E5AE24"),
    "pink": H.hx("#FF7EB6"),
    "green": H.hx("#58C964"),
    "green_dk": H.hx("#3A9B47"),
    "white": H.hx("#FFFFFF"),
    "white_dk": H.hx("#E3E8EF"),
}

manifest = {}
if os.path.exists(MANIFEST):
    with open(MANIFEST, "r", encoding="utf-8") as fh:
        manifest = json.load(fh)

FILTERS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def wanted(name):
    return not FILTERS or any(f in name for f in FILTERS)


def kit(path, recolor=None, name="tmp"):
    ms = H.import_model(path)
    if not ms:
        raise RuntimeError("No meshes in " + path)
    return H.object_from_imported(ms, name, recolor)


def xf(o, s=1.0, rz=0.0, rx=0.0, ry=0.0, loc=(0, 0, 0)):
    M = (
        Matrix.Translation(Vector(loc))
        @ Matrix.Rotation(math.radians(rz), 4, "Z")
        @ Matrix.Rotation(math.radians(ry), 4, "Y")
        @ Matrix.Rotation(math.radians(rx), 4, "X")
    )
    if isinstance(s, (tuple, list)):
        S = Matrix.Diagonal((s[0], s[1], s[2], 1))
    else:
        S = Matrix.Scale(s, 4)
    o.data.transform(M @ S)
    return o


def finish(o, name, category):
    # ZERO black outline on kitchen architecture/props/portals!
    info = H.apply_palette_and_export(o, os.path.join(OUT, name + ".glb"))
    info["category"] = category
    info["outline"] = 0
    manifest[name] = info
    print(f"[KitchenKit] {name}: tris={info['tris']} colors={info['colors']} bbox={info['bbox_min']}..{info['bbox_max']}")


def make_striped_awning(width, depth, height, col_a, col_b, stripes=7):
    """Chunky solid striped awning facing Blender -Y (Roblox -Z front)."""
    mb = H.MB()
    sw = width / stripes
    for i in range(stripes):
        col = col_a if i % 2 == 0 else col_b
        col_dk = H.shade(col, 0.88)
        cx = -width / 2 + (i + 0.5) * sw
        # High at +Y back, slopes down toward -Y front!
        mb.box((cx, depth * 0.25, height * 0.85), (sw * 1.01, depth * 0.54, 0.52), col)
        mb.box((cx, -depth * 0.22, height * 0.52), (sw * 1.01, depth * 0.54, 0.52), col)
        mb.box((cx, -depth * 0.45, height * 0.16), (sw * 1.01, 0.42, height * 0.55), col_dk)
    return mb.to_object("awning")


def make_arch_portal_frame(mb, outer_w, outer_h, thickness, depth, col_main, col_trim, col_base=None):
    """Builds a clean walkable portal gateway arch (opening ~14w x 18h) centered at X=0, ground Z=0."""
    pillar_w = (outer_w - 15.0) / 2.0
    col_b = col_base or col_trim
    # Base feet
    for sx in (-1, 1):
        px = sx * (7.5 + pillar_w * 0.5)
        mb.box((px, 0, 1.2), (pillar_w + 1.6, depth + 1.6, 2.4), col_b)
        mb.box((px, 0, outer_h * 0.45), (pillar_w, depth, outer_h * 0.9), col_main)
    # Top lintel beam
    lintel_h = max(3.6, outer_h - 19.0)
    mb.box((0, 0, 19.0 + lintel_h * 0.5), (outer_w + 1.4, depth + 1.2, lintel_h), col_main)
    # Crown trim
    mb.box((0, 0, 19.0 + lintel_h + 0.7), (outer_w + 2.4, depth + 2.0, 1.4), col_trim)


JOBS = []


def job(name):
    def deco(fn):
        JOBS.append((name, fn))
        return fn
    return deco


def add_box_rot(mb, center, size, col, rx=0.0, ry=0.0, rz=0.0, smooth=False):
    """Add a 3D box rotated around X, Y, Z (degrees) to an MB builder."""
    cx, cy, cz = center
    sx, sy, sz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
    R = (
        Matrix.Rotation(math.radians(rz), 3, "Z")
        @ Matrix.Rotation(math.radians(ry), 3, "Y")
        @ Matrix.Rotation(math.radians(rx), 3, "X")
    )
    pts = []
    for dz in (-sz, sz):
        for dy in (-sy, sy):
            for dx in (-sx, sx):
                p = R @ Vector((dx, dy, dz))
                pts.append(mb.v((cx + p.x, cy + p.y, cz + p.z)))
    for quad in ([0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]):
        mb.f([pts[i] for i in quad], col, smooth)


def add_curved_arch(mb, cx, cy, z_spring, radius, segs, thick, depth, col_a, col_b=None, start_deg=0.0, end_deg=180.0):
    """Build a crisp semicircular/horseshoe arch spanning start_deg..end_deg in the X-Z plane (front faces -Y)."""
    for i in range(segs):
        a0 = math.radians(start_deg + (end_deg - start_deg) * (i / segs))
        a1 = math.radians(start_deg + (end_deg - start_deg) * ((i + 1) / segs))
        am = (a0 + a1) * 0.5
        seg_len = radius * abs(a1 - a0) * 1.12
        px = cx + math.cos(am) * radius
        pz = z_spring + math.sin(am) * radius
        col = col_a if (col_b is None or i % 2 == 0) else col_b
        add_box_rot(mb, (px, cy, pz), (seg_len, depth, thick), col, ry=-math.degrees(am - math.pi * 0.5))


# =============================================================================
# A) 9 BESPOKE SCULPTED CENTRAL PORTAL MONUMENTS (NON-BOXY! UNIQUE SILHOUETTES!)
#    All centered at X=0, Y=0, Z>=0, opening facing -Y (Roblox -Z front)
#    Clean open doorway ~15 studs wide x 19 studs tall for our swirling 4-layer vortex!
# =============================================================================

@job("portal_ice_cream")
def _portal_ice_cream():
    """Sculpted Glacial Crystal-Ice Arch with Jagged Frost Shards, Dripping Icicles, Berry Glaze & Ice Cream!"""
    mb = H.MB()
    ice_deep = H.hx("#48BFE8")
    ice_mid = H.hx("#7CE0FF")
    ice_bright = H.hx("#C4F4FF")
    snow = H.hx("#F6FCFF")
    glaze = H.hx("#FF7EB6")
    # Faceted crystalline glacial ice pillars + angled glacier blocks (NO flat rectangular box!)
    for sx in (-1, 1):
        px = sx * 10.6
        # Snowy glacier base mound
        mb.ico((px, 0, 1.4), 5.6, snow, scale=(1.15, 1.05, 0.55), subdiv=2, smooth=True)
        # Sculpted faceted ice pillars (stacked tapered hex crystals!)
        mb.cylinder((px, 0, 1.2), 3.6, 8.5, ice_deep, sides=6, r_top=3.2)
        mb.cylinder((px - sx * 0.4, 0, 9.5), 3.3, 8.2, ice_mid, sides=6, r_top=2.8)
        # Protruding jagged glacier crystal shards jutting diagonally outward!
        add_box_rot(mb, (px + sx * 3.2, -1.2, 6.2), (2.2, 2.2, 7.6), ice_bright, rx=12, ry=sx * 28, rz=sx * 18)
        add_box_rot(mb, (px + sx * 3.8, 1.4, 12.8), (2.0, 2.0, 8.4), ice_mid, rx=-14, ry=sx * 36, rz=sx * -12)
        add_box_rot(mb, (px + sx * 2.4, -2.0, 18.4), (1.8, 1.8, 6.4), ice_bright, rx=18, ry=sx * 24, rz=sx * 25)
    # Sculpted Curved Glacial Ice Archway + Snow Cap + Melting Strawberry Glaze!
    add_curved_arch(mb, 0, 0, 15.6, 10.6, 11, 4.4, 7.2, ice_mid, ice_bright, 8, 172)
    add_curved_arch(mb, 0, 0, 16.5, 12.2, 11, 2.4, 7.8, snow, ice_bright, 14, 166)
    # Dripping pink strawberry frosting dollops along the icy arch!
    for deg in (25, 48, 72, 90, 108, 132, 155):
        a = math.radians(deg)
        gx = math.cos(a) * 11.4
        gz = 16.4 + math.sin(a) * 11.4
        mb.ico((gx, -3.4, gz), 1.75, glaze, scale=(1.1, 0.7, 1.45), subdiv=1, smooth=True)
        mb.ico((gx, 3.4, gz), 1.75, glaze, scale=(1.1, 0.7, 1.45), subdiv=1, smooth=True)
    # 9 Crisp Hanging Glacial Icicle Teeth framing the swirling icy portal mouth!
    for ix, h in [(-6.4, 2.6), (-4.8, 3.5), (-3.0, 2.2), (-1.4, 3.2), (0.0, 2.5), (1.6, 3.4), (3.2, 2.1), (4.8, 3.3), (6.4, 2.5)]:
        arch_z = 15.6 + math.sqrt(max(1.0, 8.6 * 8.6 - ix * ix))
        mb.cylinder((ix, -3.0, arch_z - h), 0.14, h, ice_bright, sides=6, r_top=0.72)
        mb.cylinder((ix, 3.0, arch_z - h), 0.14, h, ice_bright, sides=6, r_top=0.72)
    parts = [mb.to_object("ice_crystal_arch")]
    ic = kit(os.path.join(FOOD, "ice-cream.glb"), None, "ic")
    H.normalize(ic, 13.0, "z")
    xf(ic, ry=-12, loc=(-16.2, -1.8, 0))
    parts.append(ic)
    pop = kit(os.path.join(FOOD, "popsicle.glb"), None, "pop")
    H.normalize(pop, 12.0, "z")
    xf(pop, rz=22, ry=10, loc=(16.2, -1.8, 0))
    parts.append(pop)
    sd = kit(os.path.join(FOOD, "sundae.glb"), None, "sd")
    H.normalize(sd, 9.5, "z")
    xf(sd, loc=(0, 0, 28.8))
    parts.append(sd)
    o = H.join(parts, "portal_ice_cream")
    H.normalize(o, None, center=False, ground=True)
    finish(o, "portal_ice_cream", "portal")


@job("portal_pasta")
def _portal_pasta():
    """Giant Silver Fork Pillars Wrapped in Coiled Golden Spaghetti Ribbons & Tuscan Arch!"""
    mb = H.MB()
    pasta = H.hx("#FFD452")
    pasta_dk = H.hx("#E5AE2C")
    sauce = H.hx("#D9382E")
    basil = H.hx("#48B856")
    # Two monumental vertical Silver Forks forming the arched pillars!
    for sx in (-1, 1):
        px = sx * 10.8
        # Carved wooden Tuscan pedestal base
        mb.cylinder((px, 0, 0), 3.6, 2.2, C["wood_dk"], sides=10, top_col=C["wood"])
        # Giant silver fork handle rising vertically
        mb.cylinder((px, 0, 2.0), 1.4, 15.5, C["steel"], sides=10, top_col=C["white"], r_top=1.7)
        # Fork head & 3 curved silver tines at top!
        mb.box((px, 0, 18.2), (4.4, 1.4, 2.2), C["steel"])
        for tx in (-1.4, 0.0, 1.4):
            mb.cylinder((px + tx, 0, 19.2), 0.35, 4.6, C["white"], sides=8, r_top=0.18)
        # Helical coiled golden spaghetti ribbons spiraling up each fork!
        for k in range(8):
            hz = 3.5 + k * 1.85
            add_box_rot(mb, (px, 0, hz), (4.8, 4.6, 1.0), pasta if k % 2 == 0 else pasta_dk, rx=10, ry=sx * 14, rz=k * 32)
    # Grand Curved Golden Spaghetti Ribbon Arch bridging between the twin forks!
    add_curved_arch(mb, 0, 0, 15.4, 10.6, 12, 3.8, 5.8, pasta, pasta_dk, 6, 174)
    # Plump glossy marinara meatballs & fresh basil leaves nestled into the golden spaghetti arch!
    for deg in (32, 65, 115, 148):
        a = math.radians(deg)
        mx = math.cos(a) * 11.2
        mz = 15.4 + math.sin(a) * 11.2
        mb.ico((mx, -2.6, mz), 1.9, sauce, subdiv=2, smooth=True)
        add_box_rot(mb, (mx + 1.1, -3.2, mz + 1.2), (2.4, 0.5, 1.2), basil, rz=25, ry=20)
    parts = [mb.to_object("pasta_fork_arch")]
    pz = kit(os.path.join(FOOD, "pizza.glb"), None, "pz")
    H.normalize(pz, 12.0, "max")
    xf(pz, rx=-28, loc=(0, -1.2, 26.8))
    parts.append(pz)
    pot = kit(os.path.join(FOOD, "pot-stew.glb"), None, "pot")
    H.normalize(pot, 10.0, "max")
    xf(pot, loc=(-15.8, -2.2, 0))
    parts.append(pot)
    tm = kit(os.path.join(FOOD, "tomato.glb"), None, "tm")
    H.normalize(tm, 7.5, "max")
    xf(tm, loc=(15.8, -2.2, 0))
    parts.append(tm)
    o = H.join(parts, "portal_pasta")
    H.normalize(o, None, center=False, ground=True)
    finish(o, "portal_pasta", "portal")


@job("portal_bbq")
def _portal_bbq():
    """Sculpted Volcanic Kettle-Grill Jaws with Curved Iron Grate Arch, Glowing Embers & Domed Red Lid!"""
    mb = H.MB()
    ember = H.hx("#FF6A1A")
    lava = H.hx("#FFD038")
    # Curved cast-iron lower kettle fire-bowls flanking the portal mouth
    for sx in (-1, 1):
        px = sx * 10.8
        mb.cylinder((px, 0, 0), 4.4, 3.6, C["charcoal"], sides=10, top_col=C["charcoal_lt"], r_top=4.9)
        # Jagged glowing charcoal ember mounds spilling out of the fire bowls!
        for ex, ey, ez, er in [(0, -2.2, 4.0, 2.0), (sx * 1.8, -1.0, 4.4, 1.7), (-sx * 1.4, -2.6, 3.8, 1.5)]:
            mb.ico((px + ex, ey, ez), er, ember if ez < 4.2 else lava, subdiv=1)
        # Curved tapered heavy cast-iron side ribs rising into the grill arch
        mb.cylinder((px, 0, 3.6), 3.1, 13.5, C["charcoal"], sides=10, r_top=2.7)
        mb.cylinder((px, -2.8, 8.5), 0.7, 1.2, C["steel"], sides=8)
    # Horseshoe metallic iron grill-arch + parallel steel grate rods crowning the opening!
    add_curved_arch(mb, 0, 0, 15.2, 10.8, 11, 3.8, 6.8, C["charcoal"], C["charcoal_lt"], 6, 174)
    for gx in range(-7, 8, 2):
        mb.cylinder((gx, -2.8, 19.6), 0.25, 3.4, C["steel"], sides=6)
    # Colossal glossy red domed Kettle Grill Lid hinged proudly open overhead + chrome chimney vent!
    mb.ico((0, 1.8, 26.8), 12.2, C["red"], scale=(1.22, 0.85, 0.62), subdiv=2, bottom_col=C["charcoal"], smooth=True)
    mb.cylinder((0, 1.8, 33.8), 2.4, 1.6, C["steel"], sides=10, top_col=C["white"])
    mb.cylinder((6.5, 1.2, 30.8), 1.4, 5.2, C["charcoal_lt"], sides=8, top_col=C["steel"])
    parts = [mb.to_object("bbq_kettle_arch")]
    for sx, fn in ((-16.2, "meat-ribs.glb"), (16.2, "skewer.glb")):
        m = kit(os.path.join(FOOD, fn), None, "m")
        H.normalize(m, 11.5, "max")
        xf(m, rz=sx * 1.8, ry=sx * -0.9, loc=(sx, -2.4, 0))
        parts.append(m)
    o = H.join(parts, "portal_bbq")
    H.normalize(o, None, center=False, ground=True)
    finish(o, "portal_bbq", "portal")


@job("portal_bakery")
def _portal_bakery():
    """Semicircular Stone-Domed Wood-Fired Patisserie Oven Arch with Brick Voussoirs & Croissant Crest!"""
    mb = H.MB()
    stone = H.hx("#F3E1C4")
    stone_dk = H.hx("#D8BE96")
    # Rounded terracotta-and-stone masonry shoulders (NO flat box!)
    for sx in (-1, 1):
        px = sx * 10.8
        mb.cylinder((px, 0, 0), 4.6, 2.6, stone_dk, sides=10, top_col=stone)
        mb.cylinder((px, 0, 2.6), 3.8, 13.6, C["brick"], sides=10, r_top=3.6)
        # Protruding warm stone quoins wrapping around the curved pillar
        for qz in (5.2, 9.6, 14.0):
            mb.cylinder((px, -1.8, qz), 2.6, 1.6, stone, sides=8)
    # Authentic Semicircular Stone Voussoir Arch (13 alternating stone & terracotta keystone blocks!)
    add_curved_arch(mb, 0, 0, 15.6, 10.8, 13, 4.4, 8.0, stone, C["brick"], 4, 176)
    # Domed warm artisan clay oven hood curving above the stone arch!
    mb.ico((0, 0.8, 25.0), 11.0, C["brick_dk"], scale=(1.15, 0.72, 0.56), subdiv=2, smooth=True)
    # Cozy tapered round brick chimney rising on top-right
    mb.cylinder((9.2, 0.5, 23.0), 2.6, 11.5, C["brick"], sides=10, r_top=2.1)
    mb.cylinder((9.2, 0.5, 34.4), 2.8, 1.4, stone, sides=10)
    parts = [mb.to_object("bakery_dome_oven")]
    cr = kit(os.path.join(FOOD, "croissant.glb"), None, "cr")
    H.normalize(cr, 12.5, "max")
    xf(cr, loc=(-1.2, -2.5, 29.5))
    parts.append(cr)
    cup = kit(os.path.join(FOOD, "cupcake.glb"), None, "cup")
    H.normalize(cup, 10.5, "z")
    xf(cup, loc=(-16.0, -2.0, 0))
    parts.append(cup)
    lf = kit(os.path.join(FOOD, "loaf-baguette.glb"), None, "lf")
    H.normalize(lf, 13.0, "max")
    xf(lf, rx=68, ry=-12, loc=(16.0, -2.0, 0))
    parts.append(lf)
    o = H.join(parts, "portal_bakery")
    H.normalize(o, None, center=False, ground=True)
    finish(o, "portal_bakery", "portal")


@job("portal_fruit")
def _portal_fruit():
    """Giant Braided Wicker Orchard Basket Arch Wrapped in Lush Tropical Vines & Bursting Fruits!"""
    mb = H.MB()
    wicker_a = H.hx("#D99A52")
    wicker_b = H.hx("#B87634")
    leaf_a = H.hx("#4EC95E")
    leaf_b = H.hx("#7CE672")
    blossom = H.hx("#FF6B8A")
    # Two overflowing round wooden orchard barrels flanking the entrance
    for sx in (-1, 1):
        px = sx * 11.0
        mb.cylinder((px, 0, 0), 4.4, 10.5, wicker_a, sides=12, top_col=wicker_b, r_top=4.9)
        for bz in (2.2, 6.2, 9.5):
            mb.cylinder((px, 0, bz), 4.95, 0.7, C["wood_dk"], sides=12)
        # Sturdy braided basket-handle risers curving inward
        mb.cylinder((px, 0, 10.2), 2.5, 7.0, wicker_b, sides=10, r_top=2.3)
    # Colossal Curved Braided Wicker Basket Handle Arch (NO striped awning!)
    add_curved_arch(mb, 0, 0, 15.8, 11.0, 13, 3.8, 5.4, wicker_a, wicker_b, 4, 176)
    # Lush sculpted tropical leaf clusters & bright hibiscus blossoms winding along the basket arch!
    for idx, deg in enumerate((16, 36, 58, 82, 102, 124, 146, 164)):
        a = math.radians(deg)
        lx = math.cos(a) * 11.6
        lz = 15.8 + math.sin(a) * 11.6
        mb.ico((lx, -2.6 if idx % 2 == 0 else 2.4, lz), 2.3, leaf_a if idx % 2 == 0 else leaf_b, scale=(1.2, 0.7, 0.9), subdiv=1, smooth=True)
        if idx % 2 == 1:
            mb.ico((lx, -3.2, lz + 0.8), 1.3, blossom, subdiv=1, smooth=True)
    parts = [mb.to_object("fruit_basket_arch")]
    for fn, loc, sz in [
        ("watermelon.glb", (-16.2, -2.2, 0), 11.0),
        ("pineapple.glb", (16.2, -2.2, 0), 13.0),
        ("strawberry.glb", (-5.2, -1.2, 26.8), 8.2),
        ("banana.glb", (5.2, -1.2, 26.8), 9.0),
    ]:
        f = kit(os.path.join(FOOD, fn), None, "f")
        H.normalize(f, sz, "max")
        xf(f, loc=loc)
        parts.append(f)
    o = H.join(parts, "portal_fruit")
    H.normalize(o, None, center=False, ground=True)
    finish(o, "portal_fruit", "portal")


@job("portal_fastfood")
def _portal_fastfood():
    """Sweeping 1950s Retro Googie Drive-In Chrome & Red Arch with Starburst Burger Marquee!"""
    mb = H.MB()
    chrome = H.hx("#E2ECF5")
    # Sweeping outward-tilted 1950s retro parabolic fins (NO striped awning!)
    for sx in (-1, 1):
        # Retro checkered pedestal base
        mb.box((sx * 11.2, 0, 1.4), (6.4, 7.6, 2.8), C["charcoal"])
        mb.box((sx * 11.2, 0, 3.0), (5.8, 7.0, 0.9), chrome)
        # Dynamic sweeping tilted crimson Googie fin rising & flaring outward!
        add_box_rot(mb, (sx * 11.6, 0, 12.2), (4.4, 5.6, 18.8), C["red"], ry=sx * -10)
        # Sleek twin chrome speed-stripes along the outer edge of each fin
        add_box_rot(mb, (sx * 14.0, 0, 12.5), (1.1, 6.2, 17.5), chrome, ry=sx * -10)
        add_box_rot(mb, (sx * 15.2, 0, 13.0), (0.9, 5.0, 14.5), C["gold"], ry=sx * -10)
    # Bold curved retro neon golden arch spanning between the Googie fins!
    add_curved_arch(mb, 0, 0, 15.2, 11.2, 11, 3.8, 6.2, C["gold"], C["red"], 10, 170)
    # Retro starburst diamond crest platform at the apex
    add_box_rot(mb, (0, 0, 27.6), (11.5, 6.5, 2.2), chrome)
    parts = [mb.to_object("diner_googie_arch")]
    bg = kit(os.path.join(FOOD, "burger-cheese-double.glb"), None, "bg")
    H.normalize(bg, 13.5, "max")
    xf(bg, loc=(0, 0, 28.8))
    parts.append(bg)
    fr = kit(os.path.join(FOOD, "fries.glb"), None, "fr")
    H.normalize(fr, 11.8, "z")
    xf(fr, ry=-10, loc=(-17.2, -2.0, 0))
    parts.append(fr)
    sd = kit(os.path.join(FOOD, "soda.glb"), None, "sd")
    H.normalize(sd, 12.2, "z")
    xf(sd, ry=10, loc=(17.2, -2.0, 0))
    parts.append(sd)
    o = H.join(parts, "portal_fastfood")
    H.normalize(o, None, center=False, ground=True)
    finish(o, "portal_fastfood", "portal")


@job("portal_nightmarket")
def _portal_nightmarket():
    """Sweeping Upturned-Eaves Myojin Torii Gate with Crossed Chopsticks, Glowing Lanterns & Ramen!"""
    mb = H.MB()
    vermilion = H.hx("#E83842")
    vermilion_dk = H.hx("#B82430")
    neon_pink = H.hx("#FF52B8")
    # Tapered round vermilion Torii columns on carved dark-stone plinths
    for sx in (-1, 1):
        mb.cylinder((sx * 10.6, 0, 0), 3.6, 3.4, C["charcoal"], sides=10, top_col=C["charcoal_lt"], r_top=3.0)
        mb.cylinder((sx * 10.6, 0, 3.4), 2.4, 21.0, vermilion, sides=12, r_top=2.0)
        # Vertical glowing neon plaque mounted on each pillar
        mb.box((sx * 10.6, -2.5, 11.5), (1.8, 0.6, 7.5), neon_pink if sx < 0 else C["cyan"])
    # Lower horizontal tie beam (nuki) + center ornamental strut
    mb.box((0, 0, 20.4), (28.5, 3.0, 2.2), vermilion)
    mb.box((0, 0, 22.8), (3.4, 2.8, 3.0), C["charcoal"])
    mb.box((0, -1.5, 22.8), (2.4, 0.5, 2.2), C["gold"])
    # Sweeping curved upturned kasagi top roof beam (7 curved segments lifting upward at the ends!)
    for i in range(-3, 4):
        tx = i * 5.2
        lift = (abs(i) ** 1.7) * 0.65
        tilt = i * 6.5
        add_box_rot(mb, (tx, 0, 25.0 + lift), (5.8, 4.6, 2.2), vermilion_dk, ry=-tilt)
        add_box_rot(mb, (tx, 0, 26.6 + lift), (6.0, 5.4, 1.4), C["charcoal"], ry=-tilt)
    # Giant crossed wooden chopsticks framing the top ramen bowl!
    add_box_rot(mb, (-3.2, 0.8, 31.0), (0.9, 0.9, 13.5), C["wood_lt"], ry=28)
    add_box_rot(mb, (3.2, 0.8, 31.0), (0.9, 0.9, 13.5), C["wood_lt"], ry=-28)
    # 4 Staggered glowing chochin paper lanterns hanging beneath the upturned eaves!
    for sx, lx, lz, lcol in [(-1, -14.2, 16.2, C["gold"]), (1, 14.2, 16.2, neon_pink), (-1, -17.5, 20.5, C["cyan"]), (1, 17.5, 20.5, C["gold"])]:
        mb.cylinder((lx, -1.8, lz), 2.0, 4.0, lcol, sides=10)
        mb.cylinder((lx, -1.8, lz + 4.0), 1.3, 0.7, C["charcoal"], sides=10)
        mb.cylinder((lx, -1.8, lz - 0.7), 1.3, 0.7, C["charcoal"], sides=10)
    parts = [mb.to_object("myojin_torii")]
    rm = kit(os.path.join(FOOD, "bowl-soup.glb"), None, "rm")
    H.normalize(rm, 11.5, "max")
    xf(rm, loc=(0, -0.5, 27.6))
    parts.append(rm)
    su = kit(os.path.join(FOOD, "sushi-salmon.glb"), None, "su")
    H.normalize(su, 9.5, "max")
    xf(su, loc=(-16.0, -2.0, 0))
    parts.append(su)
    ds = kit(os.path.join(FOOD, "dim-sum.glb"), None, "ds")
    H.normalize(ds, 9.5, "max")
    xf(ds, loc=(16.0, -2.0, 0))
    parts.append(ds)
    o = H.join(parts, "portal_nightmarket")
    H.normalize(o, None, center=False, ground=True)
    finish(o, "portal_nightmarket", "portal")


@job("portal_cheese")
def _portal_cheese():
    """Sculpted Swiss-Cheese Wedge Citadel Arch with Round Craters, Turrets & Dripping Melted Fondue!"""
    mb = H.MB()
    fondue = H.hx("#FFF094")
    # Tapered wedge-shaped golden cheese citadel towers!
    for sx in (-1, 1):
        px = sx * 10.8
        mb.cylinder((px, 0, 0), 4.6, 2.0, C["wood"], sides=10, top_col=C["wood_lt"])
        mb.cylinder((px, 0, 2.0), 4.2, 16.5, C["cheese"], sides=8, r_top=3.3)
        # Round carved Swiss cheese crater dimples on front & back (ROUND cylinders, NOT square boxes!)
        for cz, cr in [(6.4, 1.45), (12.2, 1.85), (16.4, 1.25)]:
            mb.ico((px + sx * 0.4, -3.5, cz), cr, C["cheese_dk"], scale=(1.0, 0.42, 1.0), subdiv=1, smooth=True)
            mb.ico((px + sx * 0.4, 3.5, cz), cr, C["cheese_dk"], scale=(1.0, 0.42, 1.0), subdiv=1, smooth=True)
    # Curved Golden Gouda Citadel Arch + Carved Battlement Merlons along top!
    add_curved_arch(mb, 0, 0, 15.6, 10.8, 11, 4.4, 7.6, C["cheese"], C["cheese_dk"], 6, 174)
    # Glossy dripping melted fondue teardrops hanging cleanly from the cheese arch!
    for ix, drop_len in [(-5.6, 2.4), (-2.6, 3.4), (0.4, 2.8), (3.4, 3.6), (6.0, 2.2)]:
        az = 15.6 + math.sqrt(max(1.0, 8.6 * 8.6 - ix * ix))
        mb.cylinder((ix, -3.2, az - drop_len), 0.35, drop_len, fondue, sides=8, r_top=0.85)
        mb.ico((ix, -3.2, az - drop_len), 0.72, fondue, subdiv=1, smooth=True)
    parts = [mb.to_object("cheese_citadel_arch")]
    ch = kit(os.path.join(FOOD, "cheese.glb"), None, "ch")
    H.normalize(ch, 13.5, "max")
    xf(ch, loc=(0, 0, 27.6))
    parts.append(ch)
    ch2 = kit(os.path.join(FOOD, "cheese-cut.glb"), None, "ch2")
    H.normalize(ch2, 11.0, "max")
    xf(ch2, loc=(-16.2, -2.0, 0))
    parts.append(ch2)
    ch3 = kit(os.path.join(FOOD, "cheese.glb"), None, "ch3")
    H.normalize(ch3, 10.0, "max")
    xf(ch3, rz=140, loc=(16.2, -2.0, 0))
    parts.append(ch3)
    o = H.join(parts, "portal_cheese")
    H.normalize(o, None, center=False, ground=True)
    finish(o, "portal_cheese", "portal")


@job("portal_cosmic")
def _portal_cosmic():
    """Sculpted Cosmic Microwave Stargate with Full Circular Ring, Orbiting Saturn Halo & Neon Console!"""
    mb = H.MB()
    indigo = H.hx("#321B6B")
    violet = H.hx("#6F3CE8")
    # Sleek beveled circular Stargate ring encircling the glowing cosmic vortex!
    add_curved_arch(mb, 0, 0, 12.0, 11.6, 20, 3.8, 6.2, indigo, violet, -32, 212)
    # Sturdy glowing sci-fi pedestal cradles anchoring the circular ring to the floor
    for sx in (-1, 1):
        mb.box((sx * 11.6, 0, 2.4), (5.2, 8.2, 4.8), C["charcoal"])
        mb.box((sx * 11.6, -4.2, 2.4), (3.8, 0.5, 2.4), C["cyan"])
    # Tilted Orbiting Saturn Energy Ring wrapping dynamically around the Stargate!
    for i in range(18):
        a = math.radians(i * 20.0)
        rx = math.cos(a) * 16.2
        ry = math.sin(a) * 9.5
        rz = 15.5 + math.sin(a) * 4.8
        add_box_rot(mb, (rx, ry, rz), (4.8, 1.4, 1.0), C["cyan"] if i % 2 == 0 else C["pink"], rx=22, rz=math.degrees(a) + 90)
    # Tactile Cosmic Microwave control console tucked neatly on right flank
    mb.box((14.4, -2.8, 11.5), (4.2, 3.2, 13.5), C["charcoal"])
    mb.box((14.4, -4.5, 15.2), (3.0, 0.5, 2.6), C["cyan"])
    for r in range(3):
        mb.box((14.4, -4.5, 11.4 - r * 2.2), (2.4, 0.5, 1.2), C["pink"] if r % 2 == 0 else C["gold"])
    # Floating crystal-orb cosmic spire at the crown
    mb.cylinder((0, 0, 25.0), 0.9, 4.8, C["steel"], sides=8)
    mb.ico((0, 0, 30.8), 2.8, C["cyan"], subdiv=2, smooth=True)
    o = mb.to_object("portal_cosmic")
    H.normalize(o, None, center=False, ground=True)
    finish(o, "portal_cosmic", "portal")


@job("base_boutique_roof")
def _base_boutique_roof():
    """Sleek Modern Arched Patisserie Glasshouse Conservatory Roof & Cornice (replaces ugly kiosk awning!). Front = -Y."""
    mb = H.MB()
    brass = H.hx("#E5B852")
    glass_tint = H.hx("#DDF4FF")
    # Clean square boutique cornice ring (39.6 x 39.6 outer rim, open clear skylight center)
    w, h = 39.6, 1.5
    mb.box((0, -w * 0.5 + 0.9, h * 0.5), (w, 1.8, h), C["cream"])
    mb.box((0, w * 0.5 - 0.9, h * 0.5), (w, 1.8, h), C["cream"])
    mb.box((-w * 0.5 + 0.9, 0, h * 0.5), (1.8, w - 3.6, h), C["cream"])
    mb.box((w * 0.5 - 0.9, 0, h * 0.5), (1.8, w - 3.6, h), C["cream"])
    # Subtle golden brass accent trim lining the top lip of the cornice
    mb.box((0, -w * 0.5 + 0.5, h + 0.25), (w + 0.4, 0.9, 0.5), brass)
    mb.box((0, w * 0.5 - 0.5, h + 0.25), (w + 0.4, 0.9, 0.5), brass)
    mb.box((-w * 0.5 + 0.5, 0, h + 0.25), (0.9, w - 1.0, 0.5), brass)
    mb.box((w * 0.5 - 0.5, 0, h + 0.25), (0.9, w - 1.0, 0.5), brass)
    # 5 Graceful Curved Arched Conservatory Ribs arching over the glasshouse skylight (X = -16..+16)
    for rx in (-16.0, -8.0, 0.0, 8.0, 16.0):
        for i in range(8):
            a0 = math.radians(12 + i * (156 / 8))
            a1 = math.radians(12 + (i + 1) * (156 / 8))
            am = (a0 + a1) * 0.5
            r = 18.8
            py = -math.cos(am) * r
            pz = h + math.sin(am) * 5.8
            seg_len = 5.4
            add_box_rot(mb, (rx, py, pz), (0.85, seg_len, 0.75), brass if rx == 0 else C["cream"], rx=math.degrees(math.atan2(5.8 * math.cos(am), r * math.sin(am))))
    # Longitudinal ridge spine beam along the curved crown apex + delicate corner brass finials
    mb.box((0, 0, h + 5.9), (34.0, 1.1, 0.9), brass)
    for sx in (-1, 1):
        for sy in (-1, 1):
            mb.ico((sx * 19.2, sy * 19.2, h + 1.2), 1.1, brass, subdiv=1, smooth=True)
    # Sleek modern curved glass-and-brass entrance canopy eyebrow (clean solid pastel-ivory, NO stripes!)
    mb.box((0, -21.2, 0.6), (15.5, 3.6, 0.65), C["cream"])
    mb.box((0, -23.0, 0.6), (15.8, 0.5, 0.95), brass)
    o = mb.to_object("base_boutique_roof")
    H.normalize(o, None, center=False, ground=True)
    finish(o, "base_boutique_roof", "base")


# =============================================================================
# B) CLEAN PLAYER BASE PIECES (ZERO BLACK OUTLINE, ZERO Z-FIGHTING!)
# =============================================================================

@job("base_counter_backline")
def _base_backline():
    """Clean KayKit kitchen equipment line (outline=0 -> ZERO red z-fighting triangles!). Front = -Y."""
    parts = []
    k = lambda src: kit(os.path.join(KR, src + ".gltf"), None, "p")
    line = ["fridge_A_decorated", "kitchencounter_straight_A_decorated", "stove_multi_decorated",
            "oven", "kitchencounter_straight_A_decorated", "fridge_A_decorated"]
    for i, src in enumerate(line):
        x = -5.0 + i * 2.0
        parts.append(xf(k(src), loc=(x, 0, 0)))
    o = H.join(parts, "base_counter_backline")
    xf(o, 2.2)
    H.normalize(o, None)
    finish(o, "base_counter_backline", "base")


@job("base_display_pedestal")
def _display_pedestal():
    """Creative Patisserie Display Counter Pedestal for Glass Cloche Vitrine (replaces flat floor circles!)."""
    mb = H.MB()
    # Warm fluted bakery counter pedestal base
    mb.cylinder((0, 0, 0.0), 3.1, 0.6, C["wood_dk"], sides=12)
    mb.cylinder((0, 0, 0.6), 2.6, 2.4, C["cream"], sides=12, top_col=C["cream_dk"], r_top=2.75)
    mb.cylinder((0, 0, 3.0), 3.15, 0.55, C["wood"], sides=12, top_col=C["wood_lt"])
    # Golden & porcelain serving platter on top (Glass Cloche dome sits right on this!)
    mb.cylinder((0, 0, 3.55), 2.65, 0.35, C["gold"], sides=16, top_col=C["white"])
    o = mb.to_object("base_display_pedestal")
    H.normalize(o, None)
    finish(o, "base_display_pedestal", "base")


@job("base_cash_register")
def _cash_register():
    """Cute Retro 3D Cash Register on a Front Counter (for automatic cash collection!). Front = -Y."""
    mb = H.MB()
    # Front counter cabinet
    mb.box((0, 0, 1.8), (5.6, 3.4, 3.6), C["cream"])
    mb.box((0, 0, 3.8), (6.0, 3.8, 0.5), C["wood"])
    # Retro cash register body
    mb.box((0, 0.1, 4.65), (3.4, 2.4, 1.2), C["mint_dk"])
    mb.box((0, 0.35, 5.75), (3.2, 1.6, 1.4), C["mint"])
    # Cash drawer + brass handle
    mb.box((0, -1.2, 4.55), (2.8, 0.25, 0.7), C["gold_dk"])
    mb.box((0, -1.4, 4.55), (0.9, 0.25, 0.25), C["gold"])
    # Little price display flag on top
    mb.box((0.9, 0.4, 6.9), (1.3, 0.4, 1.0), C["charcoal"])
    mb.box((0.9, 0.18, 6.9), (1.0, 0.1, 0.6), C["green"])
    # Tilted keypad buttons
    for r in range(2):
        for c in range(3):
            mb.box((-0.8 + c * 0.8, -0.55 - r * 0.4, 5.35 - r * 0.2), (0.45, 0.3, 0.25), C["white"])
    o = mb.to_object("base_cash_register")
    H.normalize(o, None)
    finish(o, "base_cash_register", "base")


@job("base_composter_blender")
def _composter_blender():
    """Built-in Countertop Organic Blender Composter (replaces random stew pot on the floor!). Front = -Y."""
    mb = H.MB()
    # Corner counter cabinet matching the kitchen
    mb.box((0, 0, 1.8), (4.4, 4.4, 3.6), C["cream"])
    mb.box((0, 0, 3.8), (4.8, 4.8, 0.5), C["wood"])
    # Green eco-blender motor base
    mb.cylinder((0, 0, 4.05), 1.4, 1.6, C["green"], sides=12, top_col=C["green_dk"], r_top=1.2)
    mb.box((0, -1.35, 4.8), (1.1, 0.3, 0.7), C["gold"])
    # Pitcher & lid
    mb.cylinder((0, 0, 5.65), 1.1, 2.8, C["ice_lt"], sides=12, top_col=C["ice"], r_top=1.45)
    mb.cylinder((0, 0, 8.45), 1.55, 0.5, C["green_dk"], sides=12)
    mb.cylinder((0, 0, 8.95), 0.55, 0.45, C["gold"], sides=10)
    # Handle
    mb.box((1.55, 0, 7.0), (0.45, 0.45, 2.0), C["green_dk"])
    o = mb.to_object("base_composter_blender")
    H.normalize(o, None)
    finish(o, "base_composter_blender", "base")


@job("base_patisserie_awning")
def _patisserie_awning():
    """Crisp scalloped striped entrance awning (outline=0). Front = -Y."""
    o = make_striped_awning(24.0, 5.5, 3.2, C["red"], C["cream"], stripes=9)
    H.normalize(o, None)
    finish(o, "base_patisserie_awning", "base")


# =============================================================================
# C) 3 CLEAN HUB SERVICE COUNTERS (SHOP, PETS, REBIRTH) — ZERO OUTLINE!
# =============================================================================

COUNTER_SPECS = {
    "hub_counter_shop": (C["red"], C["cream"], ["frying-pan", "burger-cheese", "fries"]),
    "hub_counter_pets": (C["purple"], C["cream"], ["egg", "egg", "egg"]),
    "hub_counter_rebirth": (C["gold"], C["cream"], ["cake-birthday"]),
}
for nm, (ca, cb, goods) in COUNTER_SPECS.items():
    def _hc(nm=nm, ca=ca, cb=cb, goods=goods):
        parts = []
        for x in (-1.0, 1.0):
            parts.append(xf(kit(os.path.join(KR, "kitchencounter_straight_A_decorated.gltf"), None, "c"), loc=(x, 0, 0)))
        for x in (-2.05, 2.05):
            parts.append(xf(kit(os.path.join(KR, "pillar_A.gltf"), None, "p"), loc=(x, -0.85, 0)))
            parts.append(xf(kit(os.path.join(KR, "pillar_A.gltf"), None, "p"), loc=(x, 0.85, 0)))
        aw = make_striped_awning(5.2, 2.9, 1.35, ca, cb, stripes=7)
        xf(aw, loc=(0, -0.1, 3.65))
        parts.append(aw)
        for i, g in enumerate(goods):
            go = kit(os.path.join(FOOD, g + ".glb"), None, "g")
            H.normalize(go, 1.1 if len(goods) > 1 else 1.85, "max")
            xf(go, loc=((i - (len(goods) - 1) / 2) * 1.15, 0.05, 2.12))
            parts.append(go)
        o = H.join(parts, nm)
        xf(o, 2.6)  # Front already faces -Y!
        H.normalize(o, None)
        finish(o, nm, "hub_counter")
    job(nm)(_hc)


# =============================================================================
# D) GIANT KITCHEN BACKGROUND PROPS (TOY STORY / RATATOUILLE SCALE, ZERO OUTLINE!)
# =============================================================================

GIANT_KAY = [
    ("giant_fridge_tower", "fridge_A_decorated.gltf", 58.0, "z"),
    ("giant_stove_tower", "stove_multi_decorated.gltf", 38.0, "z"),
    ("giant_oven_tower", "oven.gltf", 42.0, "z"),
    ("giant_jar_tall", "jar_A_large.gltf", 22.0, "z"),
    ("giant_jar_wide", "jar_C_large.gltf", 18.0, "z"),
    ("giant_crate_produce", "crate_tomatoes.gltf", 16.0, "max"),
    ("giant_table_bistro", "table_round_A_decorated.gltf", 12.0, "max"),
]
for nm, fn, size, axis in GIANT_KAY:
    def _gk(nm=nm, fn=fn, size=size, axis=axis):
        o = kit(os.path.join(KR, fn), None, nm)
        H.normalize(o, size, axis)
        finish(o, nm, "giant_prop")
    job(nm)(_gk)

GIANT_KENNEY = [
    ("giant_coffee_mug", "cup-coffee.glb", 20.0, "z"),
    ("giant_stockpot", "pot-stew.glb", 26.0, "max"),
    ("giant_cutting_board", "cutting-board.glb", 32.0, "max"),
    ("giant_frying_pan", "frying-pan.glb", 28.0, "max"),
    ("giant_ketchup_bottle", "bottle-ketchup.glb", 24.0, "z"),
]
for nm, fn, size, axis in GIANT_KENNEY:
    def _gkn(nm=nm, fn=fn, size=size, axis=axis):
        o = kit(os.path.join(FOOD, fn), None, nm)
        H.normalize(o, size, axis)
        finish(o, nm, "giant_prop")
    job(nm)(_gkn)


# -----------------------------------------------------------------------------
for name, fn in JOBS:
    if not wanted(name):
        continue
    H.reset()
    try:
        fn()
    except Exception as e:
        import traceback
        traceback.print_exc()
        print(f"[KitchenKit] FAILED {name}: {e}")
    with open(MANIFEST, "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, indent=1)

print("[KitchenKit] DONE", len(manifest))
