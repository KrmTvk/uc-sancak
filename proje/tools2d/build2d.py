#!/usr/bin/env python3
"""Üç Sancak 2D çizim hattı.

LPC Revised (ElizaWy), Source of Tales ve LPC karakter üreticisi çizimlerinden
oyunun kullandığı atlasları üretir:
  assets/2d/ground.png      zemin geçiş karoları (32 px, köşe maskesi başına bir karo)
  assets/2d/props.png/.json ağaç, kaya, ev, eşya gibi duran nesneler
  assets/2d/chars/*.png     karakter atlasları (lpc_compose.py çıktısı) + kurt
"""
import json
import os
import random
import shutil

import numpy as np
from PIL import Image, ImageDraw

E = "/home/claude/ext/elizawy/"
S = "/home/claude/ext/sot/tiles/"
C = "/home/claude/ext/concordia/mods/concordia/images/enemies/"
OUT = "/home/claude/ucs_godot/assets/2d/"
os.makedirs(OUT + "chars", exist_ok=True)
T = 32


def load(p):
    return Image.open(p).convert("RGBA")


def tile(im, cx, cy):
    return im.crop((cx * T, cy * T, cx * T + T, cy * T + T))


def comp2(a, b):
    o = a.copy()
    o.alpha_composite(b)
    return o


# ---------------- zemin ----------------
# maske bitleri: TL=1 TR=2 BL=4 BR=8
def classic(im):
    """Klasik LPC biçimi (3x6): iç köşeler sağ üstte, dış blob 2-4. satırlarda."""
    m = {}
    m[8], m[12], m[4] = tile(im, 0, 2), tile(im, 1, 2), tile(im, 2, 2)
    m[10], m[15], m[5] = tile(im, 0, 3), tile(im, 1, 3), tile(im, 2, 3)
    m[2], m[3], m[1] = tile(im, 0, 4), tile(im, 1, 4), tile(im, 2, 4)
    m[7], m[11] = tile(im, 1, 0), tile(im, 2, 0)
    m[13], m[14] = tile(im, 1, 1), tile(im, 2, 1)
    m[9] = comp2(m[1], m[8])
    m[6] = comp2(m[2], m[4])
    fills = [tile(im, i, 5) for i in range(3)]
    return m, fills


def revised(im):
    """LPC Revised çimen biçimi."""
    m = {}
    m[8], m[12], m[4] = tile(im, 0, 0), tile(im, 1, 0), tile(im, 2, 0)
    m[10], m[15], m[5] = tile(im, 0, 1), tile(im, 1, 1), tile(im, 2, 1)
    m[2], m[3], m[1] = tile(im, 0, 2), tile(im, 1, 2), tile(im, 2, 2)
    m[7], m[11] = tile(im, 0, 6), tile(im, 1, 6)
    m[13], m[14] = tile(im, 0, 7), tile(im, 1, 7)
    m[9] = comp2(m[1], m[8])
    m[6] = comp2(m[2], m[4])
    fills = [tile(im, x, y) for y in (1, 2) for x in (3, 4, 5)]
    return m, fills


def quadrant(fills):
    """Kenarı keskin kesilen döşeme (meydan taşı)."""
    m = {}
    for mask in range(1, 16):
        t = Image.new("RGBA", (T, T))
        for bit, (qx, qy) in [(1, (0, 0)), (2, (16, 0)), (4, (0, 16)), (8, (16, 16))]:
            if mask & bit:
                t.paste(fills[0].crop((qx, qy, qx + 16, qy + 16)), (qx, qy))
        m[mask] = t
    return m, fills


def ground():
    summer = load(E + "Terrain/terrain_summer.png")
    autumn = load(E + "Terrain/terrain_autumn.png")
    rows = []
    dirt_f = [tile(summer, x, y) for y in (3, 4) for x in (3, 4, 5)]
    rows.append(({}, dirt_f))                                   # 0 taban toprak
    rows.append(classic(load(S + "lavarock.png")))             # 1 kavruk toprak
    rows.append(revised(summer))                               # 2 yaz çimeni
    rows.append(revised(autumn))                               # 3 güz çimeni
    hb = load(E + "Structure/Floor/Herringbone A.png")
    plaza_f = [hb.crop((0, 0, 32, 32))]
    rows.append(quadrant(plaza_f))                             # 4 meydan taşı (balıksırtı)
    rows.append(classic(load(S + "water.png")))                # 5 su A
    rows.append(classic(load(S + "water_anim.png")))           # 6 su B
    rows.append(classic(load(S + "lava.png")))                 # 7 lav
    dung_f = [hb.crop((32, 0, 64, 32))]
    rows.append(quadrant(dung_f))                              # 8 zindan zemini
    NF = 6
    atlas = Image.new("RGBA", ((16 + NF) * T, len(rows) * T))
    for r, (m, fills) in enumerate(rows):
        for mask, t in m.items():
            atlas.alpha_composite(t, (mask * T, r * T))
        for i in range(NF):
            atlas.alpha_composite(fills[i % len(fills)], ((16 + i) * T, r * T))
    atlas.save(OUT + "ground.png")
    print("ground", atlas.size)


# ---------------- nesneler ----------------
PROPS = []  # (ad, görüntü, çapa_x, çapa_y)


def tight(im):
    b = im.getbbox()
    return im.crop(b) if b else im


def add(name, im, ax=None, ay=None):
    im = tight(im)
    PROPS.append((name, im, im.width / 2 if ax is None else ax, im.height - 2 if ay is None else ay))


def cut(path, rect):
    return load(path).crop(rect)


def palisade():
    """Sivri uçlu kütük (çit direği)."""
    rnd = random.Random(3)
    W, H = 14, 46
    im = Image.new("RGBA", (W, H))
    px = im.load()
    pal = [(43, 26, 18), (74, 47, 28), (102, 68, 40), (128, 88, 54), (156, 112, 70)]
    for y in range(H):
        for x in range(W):
            if y < 8:
                half = (y + 1) * (W // 2) // 8
                if abs(x - (W - 1) / 2) > half:
                    continue
            u = x / (W - 1)
            edge = x == 0 or x == W - 1 or (y < 8 and abs(x - (W - 1) / 2) >= (y + 1) * (W // 2) // 8 - 1)
            if edge:
                c = pal[0]
            else:
                k = 1 + int(3.2 * (0.25 + 0.75 * np.sin(u * np.pi)) - (0.6 if u > .7 else 0))
                k = max(1, min(4, k + (1 if rnd.random() < .08 else 0) - (1 if rnd.random() < .12 else 0)))
                c = pal[k]
            if y in (30, 31) and not edge:
                c = pal[0] if y == 30 else pal[1]
            if y == H - 1:
                c = pal[0]
            px[x, y] = c + (255,)
    return im


KEY = [(42, 10, 42), (80, 0, 80), (120, 0, 120), (160, 0, 160), (200, 0, 200), (240, 0, 240)]


def gate_tower():
    """Kapı kulesi: kalın kütük gövde, ahşap çatı ve sancak renginde bayrak."""
    W, H = 40, 96
    im = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(im)
    # gövde (iki kalın kütük)
    for i, x0 in enumerate((8, 20)):
        d.rectangle((x0, 40, x0 + 11, H - 1), fill=(43, 26, 18))
        d.rectangle((x0 + 1, 40, x0 + 10, H - 2), fill=(102, 68, 40))
        d.rectangle((x0 + 3, 40, x0 + 6, H - 2), fill=(128, 88, 54))
        d.line((x0 + 4, 41, x0 + 4, H - 3), fill=(156, 112, 70))
        for yy in (58, 80):
            d.line((x0 + 1, yy, x0 + 10, yy), fill=(74, 47, 28))
    # gözetleme katı
    d.rectangle((4, 30, 35, 42), fill=(43, 26, 18))
    d.rectangle((5, 31, 34, 41), fill=(116, 80, 48))
    for x in range(6, 34, 5):
        d.line((x, 31, x, 41), fill=(90, 60, 36))
    # çatı
    d.polygon([(2, 31), (20, 12), (38, 31)], fill=(43, 26, 18))
    d.polygon([(4, 30), (20, 14), (36, 30)], fill=(92, 52, 34))
    d.polygon([(20, 14), (36, 30), (22, 30)], fill=(70, 40, 26))
    # bayrak direği + bayrak (KEY renkleri oyunda sancak rengine döner)
    d.line((20, 0, 20, 14), fill=(43, 26, 18))
    d.polygon([(21, 1), (33, 3), (30, 6), (33, 9), (21, 8)], fill=KEY[3])
    d.line((21, 1, 33, 3), fill=KEY[5])
    d.line((21, 8, 33, 9), fill=KEY[1])
    return im


def flag_pole():
    W, H = 30, 120
    im = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(im)
    d.rectangle((3, 2, 6, H - 1), fill=(43, 26, 18))
    d.rectangle((4, 2, 5, H - 2), fill=(150, 110, 70))
    d.ellipse((1, 0, 8, 6), fill=(230, 190, 80), outline=(80, 60, 20))
    # taş kaide
    d.rectangle((0, H - 8, 9, H - 1), fill=(60, 60, 70))
    d.rectangle((1, H - 7, 8, H - 2), fill=(140, 140, 150))
    return im


def props():
    sm = E + "Terrain/trees_summer.png"
    au = E + "Terrain/trees_autumn.png"
    wi = E + "Terrain/trees_winter.png"
    oak = [(128, 16, 223, 109), (224, 16, 319, 116), (320, 16, 415, 141), (128, 144, 223, 237), (224, 144, 319, 244), (417, 112, 511, 237)]
    dark = [(128, 272, 223, 365), (224, 272, 319, 372), (320, 272, 415, 397)]
    pine = [(132, 389, 217, 493), (228, 389, 313, 500), (324, 421, 409, 512), (420, 357, 505, 493)]
    for i, r in enumerate(oak):
        add("oak%d" % i, cut(sm, r))
        add("aut%d" % i, cut(au, r))
    for i, r in enumerate(dark):
        add("dark%d" % i, cut(sm, r))
    for i, r in enumerate(pine):
        add("pine%d" % i, cut(sm, r))
    for i, r in enumerate([(246, 16, 314, 116), (246, 144, 314, 244), (246, 272, 314, 372)]):
        add("bare%d" % i, cut(wi, r))
    add("dead0", cut(sm, (3, 274, 93, 397)))
    add("stump", cut(sm, (26, 437, 69, 468)))
    add("wither", load(S + "whitheredtree1.png"))
    rk = E + "Terrain/Rocks, Grasslands.png"
    sets = {"g": 0, "b": 128, "s": 256}
    for k, oy in sets.items():
        add("rock_%s_big" % k, cut(rk, (0, oy, 64, oy + 91)))
        add("rock_%s_tall" % k, cut(rk, (68, oy, 118, oy + 63)))
        add("rock_%s_round" % k, cut(rk, (130, oy + 3, 189, oy + 57)))
        add("rock_%s_flat" % k, cut(rk, (64, oy + 65, 122, oy + 95)))
        add("rock_%s_small" % k, cut(rk, (129, oy + 71, 158, oy + 95)))
        add("rock_%s_tiny" % k, cut(rk, (163, oy + 77, 190, oy + 91)))
    pl = E + "Terrain/plants_summer.png"
    for i in range(6):
        add("bush%d" % i, cut(pl, (i * 32, 0, i * 32 + 32, 32)))
    for i, r in enumerate([(355, 0, 380, 53), (386, 0, 413, 53), (263, 23, 285, 51), (295, 23, 317, 51), (259, 63, 286, 106)]):
        add("reed%d" % i, cut(pl, r))
    add("cypress", cut(pl, (2, 70, 31, 127)))
    add("fern0", cut(pl, (99, 77, 154, 128)))
    add("fern1", cut(pl, (160, 76, 247, 128)))
    fl = E + "Terrain/flowers.png"
    for i in range(9):
        add("rose%d" % i, cut(fl, (i * 32, 37, i * 32 + 32, 64)))
        add("flw%d" % i, cut(fl, (i * 32 + 4, 70, i * 32 + 28, 90)))
        add("fls%d" % i, cut(fl, (i * 32 + 7, 131, i * 32 + 25, 153)))
    mu = E + "Terrain/mushrooms.png"
    for i, (x, y) in enumerate([(96, 0), (128, 0), (160, 0), (96, 32), (128, 32), (160, 32), (96, 64), (128, 64), (160, 64)]):
        add("mush%d" % i, cut(mu, (x, y, x + 32, y + 32)))
    # yapılar
    add("house0", load(E + "Structure/Structures/Brick House A.png"))
    add("house1", load(E + "Structure/Structures/Brick House B.png"))
    add("house2", load(E + "Structure/Structures/Paneled House A.png"))
    add("fountain", load(E + "Structure/Misc/Fountain A.png"))
    add("palisade", palisade())
    add("gatetower", gate_tower())
    add("flagpole", flag_pole(), 5, 118)
    add("barrel", cut(E + "Objects/Furniture/Barrel.png", (0, 0, 32, 64)))
    add("barrels", cut(E + "Objects/Furniture/Barrel.png", (96, 0, 160, 64)))
    add("crate", cut(E + "Objects/Furniture/Crate.png", (0, 0, 32, 32)))
    add("crates", cut(E + "Objects/Furniture/Crate.png", (0, 32, 64, 64)))
    ch = load(E + "Objects/Furniture/Chest.png")
    add("chest", ch.crop((0, 0, 32, 32)))
    add("chest_gold", ch.crop((32, 0, 64, 32)))
    add("anvil", cut(E + "Objects/Furniture/Smithing/Anvils.png", (0, 0, 32, 32)))
    lamp = load(E + "Objects/Furniture/Lighting, Outdoors.png")
    add("lamp", lamp.crop((0, 0, 32, 96)))
    fire = load(E + "Objects/Small Items/Fire, Camp.png")
    for i in range(4):
        add("fire%d" % i, fire.crop((i * 32, 32, i * 32 + 32, 64)))
    ws = load(E + "Objects/Furniture/Wolf Stone.png")
    for i, (x, y) in enumerate([(0, 0), (64, 0), (0, 64), (64, 64)]):
        add("seal%d" % i, ws.crop((x, y, x + 64, y + 64)))
    for k, f in [("demir", "Ore, Iron.png"), ("gumus", "Ore, Silver.png"), ("altin", "Ore, Gold.png")]:
        o = load(E + "Objects/Small Items/Ores & Ingots/" + f)
        add("ore_" + k, o.crop((0, 0, 32, 32)))
        add("ore2_" + k, o.crop((32, 0, 64, 32)))
    add("tent", load(S + "tent.png"))
    gv = load(S + "gravestones.png")
    add("grave0", gv.crop((0, 0, 32, 48)))
    add("grave1", gv.crop((32, 0, 64, 48)))
    add("grave2", gv.crop((0, 48, 32, 96)))
    add("well", cut(S + "lpc-well.png", (0, 0, 64, 96)))
    add("swords", load(S + "crossed_swords.png"))
    tr = load(S + "castle_lightsources.png")
    add("torch", tr.crop((96, 0, 160, 110)))
    pi = load(E + "Structure/Pillars/Stone Pillar A.png")
    add("pillar", pi.crop((96, 0, 128, 384)))
    jw = load(E + "Structure/Walls/Jagged Stone Walls.png")
    add("dwall", jw.crop((0, 192, 96, 288)), 0, 96)
    add("sign", cut(S + "signpost.png", (0, 0, 32, 64)))
    # paketleme
    PROPS.sort(key=lambda p: -p[1].height)
    W = 1024
    x = y = sh = 0
    meta = {}
    places = []
    for name, im, ax, ay in PROPS:
        if x + im.width > W:
            x = 0
            y += sh + 1
            sh = 0
        places.append((im, x, y))
        meta[name] = [x, y, im.width, im.height, round(ax, 1), round(ay, 1)]
        x += im.width + 1
        sh = max(sh, im.height)
    H = y + sh
    atlas = Image.new("RGBA", (W, H))
    for im, px, py in places:
        atlas.alpha_composite(im, (px, py))
    atlas.save(OUT + "props.png")
    json.dump(meta, open(OUT + "props.json", "w"), indent=0, sort_keys=True)
    print("props", atlas.size, len(meta))


# ---------------- kurt ----------------
def wolf():
    im = load(C + "wolf.png")
    rows = {"n": 7, "w": 1, "s": 3, "e": 5}
    anims = {"walk": list(range(0, 10)), "slash": list(range(10, 15)), "hurt": list(range(19, 23))}
    out = Image.new("RGBA", (64 * 10, 64 * 4 * 3))
    meta = {}
    y = 0
    for an, cols in anims.items():
        for r, d in enumerate(["n", "w", "s", "e"]):
            for i, c in enumerate(cols):
                out.alpha_composite(im.crop((c * 64, rows[d] * 64, c * 64 + 64, rows[d] * 64 + 64)), (i * 64, y + r * 64))
        meta[an] = {"x": 0, "y": y, "w": 64, "h": 64, "n": len(cols), "rows": 4, "ax": 32, "ay": 58}
        y += 256
    out.save(OUT + "chars/wolf.png")
    return {"anims": meta, "size": list(out.size)}


def chars():
    src = "/home/claude/work2d/chars_out/"
    idx = json.load(open(src + "chars.json"))
    for n in idx:
        shutil.copy(src + n + ".png", OUT + "chars/" + n + ".png")
    idx["wolf"] = wolf()
    json.dump(idx, open(OUT + "chars/chars.json", "w"), indent=0, sort_keys=True)
    print("chars", len(idx))


ground()
props()
chars()
