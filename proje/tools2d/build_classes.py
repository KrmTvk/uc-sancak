"""Bozok ve Goblin sınıf görünümleri, cinsiyetler ve ayrı silah katmanları.

Sınıf atlasları silahsız birleştirilir; silahlar ayrı katmanlar olarak (gövdenin
arkası "_b", önü "_f") her silah görünümü için bir kez üretilir. Oyun sırasında
eldeki eşyaya göre doğru silah katmanı gövdenin üstüne/altına çizilir.

Kullanım: python3 build_classes.py
"""
import hashlib
import json
import os
import sys

sys.argv = [sys.argv[0]]
import lpc_compose as L  # noqa: E402

OUT = "/home/claude/work2d/chars_out"
WOUT = "/home/claude/work2d/wpn_out"
os.makedirs(WOUT, exist_ok=True)

SKIN = {"b": "olive", "g": "green"}
ANIMS = {"akinci": ["walk", "slash", "hurt", "sit"], "yayci": ["walk", "shoot", "hurt", "sit"],
         "simya": ["walk", "thrust", "hurt", "sit"]}


def it(d, **kw):
    x = {"def": d}
    x.update(kw)
    return x


def body(race, body_t):
    if race == "b":
        return [it("body/body", recolor={"body": SKIN[race]})]
    return [it("body/body", recolor={"body": "green"})]


def head(race, g):
    if race == "g":
        return [it("head/heads/fantasy/heads_goblin")]
    return [it("head/heads/human/heads_human_%s" % ("male" if g == "m" else "female"), recolor={"body": "olive"})]


def spec(cls, race, g):
    """Her ırk × cinsiyet × sınıf için ayrı bir görünüm (gövde tipi de değişir)."""
    items = []
    if cls == "akinci":
        bt = "muscular" if (race == "g" and g == "m") else ("female" if g == "f" else "male")
        items += body(race, bt) + head(race, g)
        if race == "b":
            if g == "m":
                items += [it("hair/short/hair_plain", recolor={"hair": "black"}),
                          it("hair/beards/beards_trimmed", recolor={"hair": "black"})]
            else:
                items += [it("hair/long/hair_long_straight", recolor={"hair": "black"})]
            items += [it("legs/legs_armour", recolor={"metal": "iron"}),
                      it("feet/boots/feet_boots_basic", recolor={"cloth": "brown"}),
                      it("torso/armour/torso_armour_plate", recolor={"metal": "steel"}),
                      it("arms/arms_armour", recolor={"metal": "steel"}),
                      it("torso/cape/cape_solid", recolor={"cloth": "KEY"}),
                      it("headwear/helmets/helmets/hat_helmet_pointed", recolor={"metal": "steel"}),
                      it("weapons/shields/shield_round", variant="silver")]
        else:
            if g == "m":
                items += [it("arms/bauldron", recolor={"cloth": "leather"}),
                          it("arms/arms_armour", recolor={"metal": "iron"}),
                          it("torso/waist/obi/belt_obi", variant="black"),
                          it("legs/pants/legs_pants", recolor={"cloth": "charcoal"}),
                          it("feet/boots/feet_boots_basic", recolor={"cloth": "black"}),
                          it("torso/cape/cape_tattered", recolor={"cloth": "KEY"}),
                          it("headwear/helmets/helmets/hat_helmet_barbarian_viking", recolor={"metal": "iron"})]
            else:
                items += [it("hair/long/hair_long_straight", recolor={"hair": "raven"}),
                          it("legs/legs_armour", recolor={"metal": "iron"}),
                          it("feet/boots/feet_boots_basic", recolor={"cloth": "black"}),
                          it("torso/armour/torso_armour_plate", recolor={"metal": "iron"}),
                          it("arms/bauldron", recolor={"cloth": "leather"}),
                          it("torso/cape/cape_tattered", recolor={"cloth": "KEY"}),
                          it("headwear/helmets/helmets/hat_helmet_barbarian_viking", recolor={"metal": "iron"})]
    elif cls == "yayci":
        bt = "female" if g == "f" else "male"
        items += body(race, bt) + head(race, g)
        if race == "b":
            if g == "m":
                items += [it("hair/short/hair_messy2", recolor={"hair": "dark_brown"}),
                          it("hair/mustaches/beards_mustache", recolor={"hair": "dark_brown"}),
                          it("torso/shirts/longsleeve/torso_clothes_longsleeve", recolor={"cloth": "brown"})]
            else:
                items += [it("hair/long/hair_long_straight", recolor={"hair": "dark_brown"}),
                          it("torso/shirts/longsleeve/torso_clothes_longsleeve", recolor={"cloth": "tan"})]
            items += [it("legs/pants/legs_pants", recolor={"cloth": "brown"}),
                      it("feet/boots/feet_boots_basic", recolor={"cloth": "leather"}),
                      it("torso/armour/torso_armour_leather", recolor={"cloth": {"to": "walnut", "from": "leather"}}),
                      it("torso/backpack/quiver", variant="quiver"),
                      it("torso/cape/cape_solid", recolor={"cloth": "KEY"}),
                      it("headwear/hats/caps/hat_cap_leather", variant="brown")]
        else:
            if g == "f":
                items += [it("hair/long/hair_long_straight", recolor={"hair": "raven"}),
                          it("torso/shirts/longsleeve/torso_clothes_longsleeve", recolor={"cloth": "forest"})]
            items += [it("legs/pants/legs_pants", recolor={"cloth": "forest"}),
                      it("feet/boots/feet_boots_basic", recolor={"cloth": "black"}),
                      it("torso/armour/torso_armour_leather", recolor={"cloth": {"to": "charcoal", "from": "leather"}}),
                      it("torso/backpack/quiver", variant="quiver"),
                      it("torso/cape/cape_tattered", recolor={"cloth": "KEY"}),
                      it("headwear/coverings/hoods/hat_hood_sack_cloth", recolor={"cloth": "forest"})]
    else:
        bt = "female" if g == "f" else "male"
        items += body(race, bt) + head(race, g)
        if race == "b":
            if g == "m":
                items += [it("hair/short/hair_plain", recolor={"hair": "white"}),
                          it("hair/beards/beards_winter", recolor={"hair": "white"}),
                          it("torso/shirts/longsleeve/torso_clothes_longsleeve", recolor={"cloth": "navy"}),
                          it("legs/skirts/legs_skirts_plain", recolor={"cloth": "navy"}),
                          it("torso/waist/belt_robe", variant="white")]
            else:
                items += [it("hair/long/hair_long_straight", recolor={"hair": "white"}),
                          it("torso/shirts/longsleeve/torso_clothes_longsleeve", recolor={"cloth": "sky"}),
                          it("legs/skirts/legs_skirts_plain", recolor={"cloth": "navy"}),
                          it("torso/waist/belt_robe", variant="white")]
            items += [it("feet/shoes/feet_shoes_basic", recolor={"cloth": "brown"}),
                      it("torso/cape/cape_trim", recolor={"cloth": {"to": "KEY", "from": "brown"}}),
                      it("headwear/hats/magic/hat_magic_celestial", variant="blue")]
        else:
            if g == "m":
                items += [it("torso/shirts/longsleeve/torso_clothes_longsleeve", recolor={"cloth": "purple"}),
                          it("legs/skirts/legs_skirts_plain", recolor={"cloth": "purple"}),
                          it("torso/waist/belt_robe", variant="teal")]
            else:
                items += [it("hair/long/hair_long_straight", recolor={"hair": "raven"}),
                          it("torso/shirts/longsleeve/torso_clothes_longsleeve", recolor={"cloth": "black"}),
                          it("legs/skirts/legs_skirts_plain", recolor={"cloth": "maroon"}),
                          it("torso/waist/belt_robe", variant="teal")]
            items += [it("feet/shoes/feet_shoes_basic", recolor={"cloth": "black"}),
                      it("torso/cape/cape_solid", recolor={"cloth": "KEY"}),
                      it("headwear/hats/magic/hat_magic_large", variant="brown")]
    return {"body": bt, "anims": ANIMS[cls], "items": items}


GOB_NPC = {
    "demirci": [it("legs/pants/legs_pants", recolor={"cloth": "charcoal"}), it("feet/boots/feet_boots_basic", recolor={"cloth": "black"}),
                it("torso/shirts/sleeveless/torso_clothes_sleeveless", recolor={"cloth": "gray"}), it("torso/aprons/torso_aprons_apron", variant="brown")],
    "aktar": [it("legs/skirts/legs_skirts_plain", recolor={"cloth": "forest"}), it("feet/shoes/feet_shoes_basic", recolor={"cloth": "brown"}),
              it("torso/shirts/longsleeve/torso_clothes_longsleeve", recolor={"cloth": "forest"}),
              it("headwear/coverings/hoods/hat_hood_cloth", recolor={"cloth": "forest"})],
    "pazar": [it("legs/pants/legs_pants", recolor={"cloth": "brown"}), it("feet/boots/feet_boots_basic", recolor={"cloth": "brown"}),
              it("torso/shirts/longsleeve/torso_clothes_longsleeve", recolor={"cloth": "orange"}), it("torso/backpack/backpack_basket", variant="round")],
    "aga": [it("legs/pants/legs_pants", recolor={"cloth": "black"}), it("feet/boots/feet_boots_basic", recolor={"cloth": "black"}),
            it("torso/armour/torso_armour_plate", recolor={"metal": "gold"}), it("torso/cape/cape_trim", recolor={"cloth": {"to": "maroon", "from": "brown"}}),
            it("headwear/helmets/helmets/hat_helmet_barbarian_viking", recolor={"metal": "gold"})],
    "kule": [it("legs/pants/legs_pants", recolor={"cloth": "charcoal"}), it("feet/boots/feet_boots_basic", recolor={"cloth": "black"}),
             it("torso/torso_chainmail", recolor={"metal": "iron"}), it("torso/jacket/torso_jacket_tabard", variant="green"),
             it("headwear/helmets/helmets/hat_helmet_barbarian_nasal", recolor={"metal": "iron"}),
             it("weapons/polearm/weapon_polearm_spear", variant="iron")],
}

# Silah görünümleri: (kimlik, sınıf, tanımlar)
W = "weapons/"
WEAPONS = [
    ("kilic", "akinci", [it(W + "sword/weapon_sword_arming", variant="steel")]),
    ("altinkilic", "akinci", [it(W + "sword/weapon_sword_arming", variant="gold")]),
    ("pala", "akinci", [it(W + "sword/weapon_sword_saber")]),
    ("yatagan", "akinci", [it(W + "sword/weapon_sword_scimitar")]),
    ("uzunkilic", "akinci", [it(W + "sword/weapon_sword_longsword")]),
    ("karakilic", "akinci", [it(W + "sword/weapon_sword_katana")]),
    ("balta", "akinci", [it(W + "blunt/weapon_blunt_waraxe")]),
    ("gurz", "akinci", [it(W + "blunt/weapon_blunt_mace")]),
    ("topuz", "akinci", [it(W + "blunt/weapon_blunt_flail")]),
    ("aykilic", "akinci", [it(W + "sword/weapon_sword_glowsword", variant="blue")]),
    ("atesilic", "akinci", [it(W + "sword/weapon_sword_glowsword", variant="red")]),
    ("agacyay", "yayci", [it(W + "ranged/bow/weapon_ranged_bow_normal", variant="light")]),
    ("bozkiryay", "yayci", [it(W + "ranged/bow/weapon_ranged_bow_recurve", variant="medium")]),
    ("kizilyay", "yayci", [it(W + "ranged/bow/weapon_ranged_bow_recurve", variant="red")]),
    ("karayay", "yayci", [it(W + "ranged/bow/weapon_ranged_bow_great", variant="dark")]),
    ("tunclyay", "yayci", [it(W + "ranged/bow/weapon_ranged_bow_recurve", variant="brass")]),
    ("bakiryay", "yayci", [it(W + "ranged/bow/weapon_ranged_bow_normal", variant="copper")]),
    ("gumusyay", "yayci", [it(W + "ranged/bow/weapon_ranged_bow_great", variant="silver")]),
    ("altinyay", "yayci", [it(W + "ranged/bow/weapon_ranged_bow_great", variant="gold")]),
    ("asa", "simya", [it(W + "magic/weapon_magic_simple")]),
    ("budakasa", "simya", [it(W + "magic/weapon_magic_gnarled", variant="medium")]),
    ("karaasa", "simya", [it(W + "magic/weapon_magic_gnarled", variant="dark")]),
    ("halkaasa", "simya", [it(W + "magic/weapon_magic_loop", variant="brass")]),
    ("yilanasa", "simya", [it(W + "magic/weapon_magic_s", variant="silver")]),
    ("elmasasa", "simya", [it(W + "magic/weapon_magic_diamond", variant="gold")]),
    ("buzkristal", "simya", [it(W + "magic/weapon_magic_diamond", variant="silver"), it(W + "magic/weapon_magic_crystal", variant="blue")]),
    ("zehirkristal", "simya", [it(W + "magic/weapon_magic_diamond", variant="silver"), it(W + "magic/weapon_magic_crystal", variant="green")]),
    ("morkristal", "simya", [it(W + "magic/weapon_magic_diamond", variant="silver"), it(W + "magic/weapon_magic_crystal", variant="purple")]),
    ("ateskristal", "simya", [it(W + "magic/weapon_magic_diamond", variant="silver"), it(W + "magic/weapon_magic_crystal", variant="red")]),
    ("guneskristal", "simya", [it(W + "magic/weapon_magic_diamond", variant="silver"), it(W + "magic/weapon_magic_crystal", variant="yellow")]),
]
ARROW = it(W + "ranged/bow/weapon_ranged_bow_arrow")
WANIMS = {"akinci": ["walk", "slash", "hurt"], "yayci": ["walk", "shoot", "hurt"], "simya": ["walk", "thrust", "hurt"]}


def compose_part(spec, anim, front):
    """Gizli gövde katmanıyla kare sayısını bulur, yalnız silah katmanlarını çizer."""
    bodyit = spec["items"][0]
    all_layers = []
    for x in spec["items"]:
        all_layers += L.layers_for(x, spec["body"], anim)
    L.checkout([f for _, f, _, _ in all_layers])
    from PIL import Image
    nfr = 0
    for z, f, fs, x in all_layers:
        if x is bodyit:
            nfr = max(nfr, Image.open(os.path.join(L.SHEETS, f)).width // fs)
    rows = 1 if anim == "hurt" else 4
    C = 192
    off = (C - 64) // 2
    frames = [[Image.new("RGBA", (C, C)) for _ in range(nfr)] for _ in range(rows)]
    lays = [t for t in all_layers if t[3] is not bodyit and ((t[0] >= 10) == front)]
    lays.sort(key=lambda t: t[0])
    for z, f, fs, x in lays:
        im = Image.open(os.path.join(L.SHEETS, f)).convert("RGBA")
        o = (C - fs) // 2
        for r in range(rows):
            for c in range(min(nfr, im.width // fs)):
                if (r + 1) * fs > im.height:
                    continue
                frames[r][c].alpha_composite(im.crop((c * fs, r * fs, (c + 1) * fs, (r + 1) * fs)), (o, o))
    return frames, nfr, rows, off


def pack(name, anims, outdir):
    from PIL import Image
    Wd = 2048
    x = y = shelf = 0
    meta = {}
    places = []
    for alias, a in anims.items():
        bw = a["w"] * a["n"]
        bh = a["h"] * a["rows"]
        if x + bw > Wd:
            x = 0
            y += shelf
            shelf = 0
        places.append((alias, x, y))
        meta[alias] = {"x": x, "y": y, "w": a["w"], "h": a["h"], "n": a["n"], "rows": a["rows"], "ax": a["ax"], "ay": a["ay"]}
        x += bw
        shelf = max(shelf, bh)
    H = y + shelf
    usedW = max(m["x"] + m["w"] * m["n"] for m in meta.values())
    atlas = Image.new("RGBA", (usedW, H))
    for alias, px, py in places:
        a = anims[alias]
        for r, row in enumerate(a["frames"]):
            for c, fr in enumerate(row):
                atlas.alpha_composite(fr, (px + c * a["w"], py + r * a["h"]))
    atlas.save(os.path.join(outdir, name + ".png"))
    return {"anims": meta, "size": [usedW, H]}


def build_weapon(wid, cls, items):
    items = list(items) + ([ARROW] if cls == "yayci" else [])
    spec = {"body": "male", "items": [it("body/body")] + items}
    anims = {}
    for anim in WANIMS[cls]:
        for front in (False, True):
            frames, nfr, rows, off = compose_part(spec, anim, front)
            box = L.trim_box(frames)
            if box is None:
                continue
            box = (max(0, box[0] - 1), max(0, box[1] - 1), box[2] + 1, box[3] + 1)
            anims[anim + ("_f" if front else "_b")] = {
                "frames": [[fr.crop(box) for fr in row] for row in frames], "n": nfr, "rows": rows,
                "w": box[2] - box[0], "h": box[3] - box[1], "ax": off + L.ANCHOR[0] - box[0], "ay": off + L.ANCHOR[1] - box[1]}
    return pack(wid, anims, WOUT)


def main():
    only = set(os.environ.get("ONLY", "").split(",")) - {""}
    specs = {}
    for cls in ["akinci", "yayci", "simya"]:
        for race in ["b", "g"]:
            for g in ["m", "f"]:
                sp = spec(cls, race, g)
                sp["canvas"] = 128
                specs["%s_%s%s" % (cls, race, g)] = sp
    for n, its in GOB_NPC.items():
        g = "f" if n == "aktar" else "m"
        specs[n + "_g"] = {"body": "female" if g == "f" else "male", "anims": ["walk"],
                           "items": body("g", "male") + head("g", g) + its}
    idx_path = os.path.join(OUT, "chars.json")
    idx = json.load(open(idx_path))
    for n, sp in specs.items():
        if only and n not in only and "chars" not in only:
            continue
        print("karakter", n)
        idx[n] = L.build(n, sp)
    json.dump(idx, open(idx_path, "w"), indent=1, sort_keys=True)
    # Silahlar
    widx = {}
    for wid, cls, items in WEAPONS:
        if only and wid not in only and "wpn" not in only:
            continue
        print("silah", wid)
        widx[wid] = build_weapon(wid, cls, items)
        widx[wid]["cls"] = cls
    if widx:
        wp = os.path.join(WOUT, "wpn.json")
        old = json.load(open(wp)) if os.path.exists(wp) else {}
        old.update(widx)
        json.dump(old, open(wp, "w"), indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
