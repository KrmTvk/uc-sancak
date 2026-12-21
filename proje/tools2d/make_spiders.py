#!/usr/bin/env python3
"""LPC örümcekleri (Stephen "Redshrike" Challener, William.Thompsonj; CC-BY 3.0 / OGA-BY 3.0)
oyunun karakter atlası biçimine çevirir: walk (6 kare), slash (4 saldırı karesi), hurt (4 ölüm karesi).
Kaynak: 640x320, 64 px kareler; satırlar yukarı, sol, aşağı, sağ; ilk 4 sütun saldırı, son 6 yürüme; 5. satır ölüm.
Kullanım: python3 make_spiders.py"""
import json
from PIL import Image
SRC = "/home/claude/ext/lpc_spiders/"
OUT = "/home/claude/ucs_godot/assets/2d/chars/"
VAR = {"orumcek": "spider09.png", "kordul": "spider03.png"}


def build(name, fn):
    im = Image.open(SRC + fn).convert("RGBA")
    out = Image.new("RGBA", (64 * 6, 64 * 9))
    for r in range(4):
        for i, c in enumerate(range(4, 10)):
            out.alpha_composite(im.crop((c * 64, r * 64, c * 64 + 64, r * 64 + 64)), (i * 64, r * 64))
        for i, c in enumerate(range(0, 4)):
            out.alpha_composite(im.crop((c * 64, r * 64, c * 64 + 64, r * 64 + 64)), (i * 64, 256 + r * 64))
    for i in range(4):
        out.alpha_composite(im.crop((i * 64, 256, i * 64 + 64, 320)), (i * 64, 512))
    # ayak noktası: aşağı bakan yürüme karelerinin en alt dolu satırı
    bot = 0
    for i in range(6):
        bb = out.crop((i * 64, 128, i * 64 + 64, 192)).getbbox()
        if bb:
            bot = max(bot, bb[3])
    out.save(OUT + name + ".png")
    ay = bot - 3
    meta = {"walk": {"x": 0, "y": 0, "w": 64, "h": 64, "n": 6, "rows": 4, "ax": 32, "ay": ay},
            "slash": {"x": 0, "y": 256, "w": 64, "h": 64, "n": 4, "rows": 4, "ax": 32, "ay": ay},
            "hurt": {"x": 0, "y": 512, "w": 64, "h": 64, "n": 4, "rows": 1, "ax": 32, "ay": ay}}
    return {"anims": meta, "size": list(out.size)}


idx = json.load(open(OUT + "chars.json"))
for n, f in VAR.items():
    idx[n] = build(n, f)
    print(n, idx[n]["anims"]["walk"]["ay"])
json.dump(idx, open(OUT + "chars.json", "w"), indent=0, sort_keys=True)
