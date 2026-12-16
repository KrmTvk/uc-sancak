"""Silah simgeleri: her silah görünümünün doğuya bakan yürüme karesinden 40x40 simge."""
import json
from PIL import Image
WI = json.load(open('wpn_out/wpn.json'))
S = 40
names = sorted(WI)
cols = 8
atlas = Image.new("RGBA", (cols * S, ((len(names) + cols - 1) // cols) * S))
for i, n in enumerate(names):
    img = Image.open('wpn_out/%s.png' % n).convert("RGBA")
    an = WI[n]["anims"]
    # en çok silahı gösteren kare: saldırı animasyonunun ortası, doğu yönü
    best = None
    for base in ["walk", "hurt"]:
        parts = [an[k] for k in (base + "_b", base + "_f") if k in an]
        if not parts:
            continue
        nf = min(p["n"] for p in parts)
        for r in range(4):
            for f in range(nf):
                cv = Image.new("RGBA", (192, 192))
                for a in parts:
                    rr = r if a["rows"] == 4 else 0
                    c = img.crop((a["x"] + f * a["w"], a["y"] + rr * a["h"], a["x"] + (f + 1) * a["w"], a["y"] + (rr + 1) * a["h"]))
                    cv.alpha_composite(c, (96 - a["ax"], 150 - a["ay"]))
                bb = cv.getbbox()
                if not bb:
                    continue
                cnt = sum(1 for p in cv.crop(bb).get_flattened_data() if p[3] > 0)
                if best is None or cnt > best[0]:
                    best = (cnt, cv.crop(bb))
    ic = best[1]
    k = min((S - 4) / ic.width, (S - 4) / ic.height)
    k = max(1, int(k)) if k >= 1 else k
    ic = ic.resize((max(1, int(ic.width * k)), max(1, int(ic.height * k))), Image.NEAREST if k >= 1 else Image.LANCZOS)
    x, y = (i % cols) * S, (i // cols) * S
    atlas.alpha_composite(ic, (x + (S - ic.width) // 2, y + (S - ic.height) // 2))
    WI[n]["icon"] = [x, y, S, S]
atlas.save('wpn_out/icons.png')
json.dump(WI, open('wpn_out/wpn.json', 'w'), indent=1, sort_keys=True)
big = atlas.resize((atlas.width * 3, atlas.height * 3), Image.NEAREST)
bg = Image.new("RGBA", big.size, (40, 30, 50, 255)); bg.alpha_composite(big); bg.convert("RGB").save('/home/claude/shots/wicons.png')
print(len(names))
