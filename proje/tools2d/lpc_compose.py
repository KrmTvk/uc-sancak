#!/usr/bin/env python3
"""LPC karakter birleştirici.

Universal LPC Spritesheet Character Generator tanımlarını (sheet_definitions)
okuyup seçilen parçaları z sırasına göre üst üste koyar, her karakter için tek
bir atlas PNG ve kare bilgisi içeren JSON üretir.

Kullanım: python3 lpc_compose.py <lpc_repo> <çıkış_klasörü> [karakter ...]
"""
import json
import os
import subprocess
import sys

from PIL import Image

LPC = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/ext/lpc"
OUT = sys.argv[2] if len(sys.argv) > 2 else "/home/claude/work2d/chars_out"
ONLY = set(sys.argv[3:])
DEFS = os.path.join(LPC, "sheet_definitions")
SHEETS = os.path.join(LPC, "spritesheets")

FILES = set()
with open("/home/claude/work2d/lpc_files.txt") as f:
    for line in f:
        FILES.add(line.strip()[len("spritesheets/"):])

CUSTOM = {
    "slash_128": ("slash", 128), "backslash_128": ("backslash", 128), "halfslash_128": ("halfslash", 128),
    "thrust_oversize": ("thrust", 192), "slash_oversize": ("slash", 192), "walk_128": ("walk", 128),
    "thrust_128": ("thrust", 128),
}
# Kare sayıları (64 px gövde dosyalarından ölçülür, burada yedek)
ANCHOR = (32, 58)  # 64'lük karede ayak noktası

PALS = {}
for mat in ["hair", "cloth", "body", "metal", "wood", "eye"]:
    meta = json.load(open(os.path.join(LPC, "palette_definitions", mat, "meta_%s.json" % mat)))
    pal = {}
    for fn in os.listdir(os.path.join(LPC, "palette_definitions", mat)):
        if fn.startswith("meta_"):
            continue
        d = json.load(open(os.path.join(LPC, "palette_definitions", mat, fn)))
        for k, v in d.items():
            if isinstance(v, list):
                pal.setdefault(k, v)
    PALS[mat] = (meta.get("base"), pal)

KEY = ["#2a0a2a", "#500050", "#780078", "#a000a0", "#c800c8", "#f000f0"]


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def recolor(img, mat, target, keep0=False, frm=None):
    """Malzemenin taban paletindeki renkleri hedef palete çevirir."""
    base, pal = PALS[mat]
    if frm:
        base = frm
    src = [hexrgb(c) for c in pal[base]]
    if target == "KEY":
        dst = [hexrgb(c) for c in KEY]
    elif isinstance(target, list):
        dst = [hexrgb(c) for c in target]
    else:
        dst = [hexrgb(c) for c in pal[target]]
    m = {}
    for i, (s, d) in enumerate(zip(src, dst)):
        if keep0 and i == 0:
            continue
        m[s] = d
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            t = m.get((r, g, b))
            if t:
                px[x, y] = (t[0], t[1], t[2], a)
    return img


def checkout(paths):
    paths = sorted(set("spritesheets/" + p for p in paths if not os.path.exists(os.path.join(SHEETS, p))))
    for i in range(0, len(paths), 200):
        subprocess.run(["git", "-C", LPC, "checkout", "HEAD", "--"] + paths[i:i + 200], check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def load_def(name):
    return json.load(open(os.path.join(DEFS, name + ".json")))


def find_file(base, anim, variant):
    """Standart (64 px) bir animasyonun dosyasını bulur."""
    cands = []
    if variant:
        cands.append(base + anim + "/" + variant + ".png")
    cands.append(base + anim + ".png")
    for c in cands:
        if c in FILES:
            return c
    pre = base + anim + "/"
    for f in sorted(FILES):
        if f.startswith(pre) and f.endswith(".png") and "/" not in f[len(pre):]:
            return f
    return None


def find_custom(base, variant):
    cands = []
    if variant:
        cands.append(base + variant + ".png")
    cands.append(base.rstrip("/") + ".png")
    for c in cands:
        if c in FILES:
            return c
    for f in sorted(FILES):
        if f.startswith(base) and f.endswith(".png") and "/" not in f[len(base):]:
            return f
    return None


def layers_for(item, body, anim):
    """(zPos, dosya, kare_boyutu, renk) listesi döndürür."""
    d = load_def(item["def"])
    out = []
    variant = item.get("variant")
    custom_used = False
    for k in sorted(d.keys()):
        if not k.startswith("layer_"):
            continue
        L = d[k]
        path = L.get(body) or L.get("male") or L.get("female")
        if not path:
            continue
        z = L.get("zPos", 0) + item.get("dz", 0)
        ca = L.get("custom_animation")
        if ca:
            if ca not in CUSTOM or CUSTOM[ca][0] != anim:
                continue
            f = find_custom(path, variant)
            if f:
                out.append((z, f, CUSTOM[ca][1], item))
                custom_used = True
        else:
            f = find_file(path, anim, variant)
            if f:
                out.append((z, f, 64, item))
    return out


def compose_anim(spec, anim):
    """Bir animasyonun 4 yön × N kareden oluşan görüntüsünü üretir (128 tuval)."""
    body = spec.get("body", "male")
    all_layers = []
    for it in spec["items"]:
        all_layers += layers_for(it, body, anim)
    if not all_layers:
        return None
    checkout([f for _, f, _, _ in all_layers])
    # Kare sayısı: 64'lük katmanlardan
    nfr = 0
    rows = 4
    body_l = [t for t in all_layers if t[3] is spec["items"][0]]
    for z, f, fs, it in (body_l or all_layers):
        im = Image.open(os.path.join(SHEETS, f))
        nfr = max(nfr, im.width // fs)
        if fs == 64:
            rows = min(rows, max(1, im.height // 64)) if anim == "hurt" else rows
    if anim == "hurt":
        rows = 1
    C = spec.get("canvas", 128)
    off = (C - 64) // 2
    frames = [[Image.new("RGBA", (C, C)) for _ in range(nfr)] for _ in range(rows)]
    all_layers.sort(key=lambda t: t[0])
    for z, f, fs, it in all_layers:
        im = Image.open(os.path.join(SHEETS, f)).convert("RGBA")
        if it.get("recolor"):
            for mat, tgt in it["recolor"].items():
                frm = None
                if isinstance(tgt, dict):
                    frm = tgt.get("from")
                    tgt = tgt["to"]
                im = recolor(im, mat.split(":")[0], tgt, keep0=(tgt == "KEY"), frm=frm)
        o = (C - fs) // 2
        for r in range(rows):
            for c in range(min(nfr, im.width // fs)):
                if (r + 1) * fs > im.height:
                    continue
                cell = im.crop((c * fs, r * fs, (c + 1) * fs, (r + 1) * fs))
                frames[r][c].alpha_composite(cell, (o, o))
    return frames, nfr, rows, off


def trim_box(frames):
    box = None
    for row in frames:
        for fr in row:
            b = fr.getbbox()
            if b:
                box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    return box


def build(name, spec):
    anims = {}
    for anim in spec["anims"]:
        src = anim
        alias = anim
        if isinstance(anim, (list, tuple)):
            alias, src = anim
        r = compose_anim(spec, src)
        if r is None:
            print("  ! animasyon yok:", name, src)
            continue
        frames, nfr, rows, off = r
        if spec.get("maxf"):
            nfr = min(nfr, spec["maxf"])
            frames = [row[:nfr] for row in frames]
        box = trim_box(frames)
        if box is None:
            continue
        # birkaç piksel pay
        box = (max(0, box[0] - 1), max(0, box[1] - 1), box[2] + 1, box[3] + 1)
        w = box[2] - box[0]
        h = box[3] - box[1]
        ax = off + ANCHOR[0] - box[0]
        ay = off + ANCHOR[1] - box[1]
        anims[alias] = {"frames": [[fr.crop(box) for fr in row] for row in frames], "n": nfr, "rows": rows, "w": w, "h": h, "ax": ax, "ay": ay}
    # raf paketleme
    W = 2048
    x = y = 0
    shelf = 0
    meta = {}
    places = []
    for alias, a in anims.items():
        bw = a["w"] * a["n"]
        bh = a["h"] * a["rows"]
        if bw > W:
            raise SystemExit("çok geniş " + name + alias)
        if x + bw > W:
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
    os.makedirs(OUT, exist_ok=True)
    atlas.save(os.path.join(OUT, name + ".png"))
    return {"anims": meta, "size": [usedW, H]}


def main():
    CHARS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "chars.json")))
    index_path = os.path.join(OUT, "chars.json")
    index = json.load(open(index_path)) if os.path.exists(index_path) else {}
    for name, spec in CHARS.items():
        if ONLY and name not in ONLY:
            continue
        print("karakter:", name)
        index[name] = build(name, spec)
        print("  ", index[name]["size"], {k: (v["n"], v["w"], v["h"]) for k, v in index[name]["anims"].items()})
    json.dump(index, open(index_path, "w"), indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
