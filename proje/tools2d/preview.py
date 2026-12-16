"""Gövde + silah katmanı önizlemesi: python3 preview.py out.png char:weapon ..."""
import json, sys
from PIL import Image
CI = json.load(open('/home/claude/work2d/chars_out/chars.json'))
WI = json.load(open('/home/claude/work2d/wpn_out/wpn.json'))
ATK = {"akinci": "slash", "yayci": "shoot", "simya": "thrust"}
def frame(img, a, d, i):
    row = d if a["rows"] == 4 else 0
    return img.crop((a["x"] + i * a["w"], a["y"] + row * a["h"], a["x"] + (i + 1) * a["w"], a["y"] + (row + 1) * a["h"])), (a["ax"], a["ay"])
def draw(canvas, pos, cname, wid, anim, d, i):
    ci = CI[cname]; cimg = Image.open('/home/claude/work2d/chars_out/%s.png' % cname)
    layers = []
    if wid and anim + "_b" in WI[wid]["anims"]:
        layers.append((Image.open('/home/claude/work2d/wpn_out/%s.png' % wid), WI[wid]["anims"][anim + "_b"]))
    layers.append((cimg, ci["anims"][anim]))
    if wid and anim + "_f" in WI[wid]["anims"]:
        layers.append((Image.open('/home/claude/work2d/wpn_out/%s.png' % wid), WI[wid]["anims"][anim + "_f"]))
    for img, a in layers:
        fr, (ax, ay) = frame(img, a, d, min(i, a["n"] - 1))
        canvas.alpha_composite(fr, (pos[0] - ax, pos[1] - ay))
out = sys.argv[1]; items = sys.argv[2:]
cols = 8; cw = 96; chh = 96
cv = Image.new("RGBA", (cols * cw, len(items) * chh), (70, 110, 60, 255))
for r, s in enumerate(items):
    cname, wid = (s.split(":") + [""])[:2]
    cls = cname.split("_")[0]
    at = ATK.get(cls, "walk")
    n = CI[cname]["anims"][at]["n"]
    shots = [("walk", 2, 0), ("walk", 1, 0), ("walk", 0, 0), ("walk", 3, 0), (at, 2, n // 2), (at, 3, n // 2), (at, 1, n - 2), ("hurt", 0, 3)]
    for c, (an, d, i) in enumerate(shots):
        draw(cv, (c * cw + cw // 2, r * chh + 78), cname, wid, an, d, i)
cv = cv.resize((cv.width * 2, cv.height * 2), Image.NEAREST)
cv.convert("RGB").save(out)
