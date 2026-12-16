"""Petler: kurt atlasından boyanmış kurt/kedi türleri, Source of Tales yaratıkları
(yılan, yarasa, böcek, balçık) ve elle çizilmiş at ile akrep.
Çıktı: assets/2d/chars/pet_*.png ve chars.json girdileri (canlandırma biçimi aynı)."""
import json, math, colorsys, random
from PIL import Image, ImageFilter
import cairocffi as cairo

A = '/home/claude/ucs_godot/assets/2d/chars/'
SOT = '/home/claude/ext/sot/sprites/monsters/'
idx = json.load(open(A + 'chars.json'))

def hexc(h):
    h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

def ramp(img, cols, spots=None, stripes=None, fw=64, fh=64):
    """Parlaklığı verilen renk merdivenine eşler (koyu→açık); isteğe göre çizgi/benek."""
    cols = [hexc(c) for c in cols]
    im = img.convert('RGBA'); px = im.load(); W, H = im.size
    for y in range(H):
        for x in range(W):
            r, g, b, a = px[x, y]
            if a == 0: continue
            l = (0.3 * r + 0.59 * g + 0.11 * b) / 255.0
            t = min(.999, l * 1.15) * (len(cols) - 1)
            i = int(t); f = t - i
            c0, c1 = cols[i], cols[min(i + 1, len(cols) - 1)]
            c = [int(c0[k] + (c1[k] - c0[k]) * f) for k in range(3)]
            lx, ly = x % fw, y % fh
            if l > .28:
                if stripes and math.sin((lx * 1.0 + ly * .35) * stripes) > .72:
                    c = [int(v * .22) for v in c]
                if spots:
                    hsh = (((lx // 2) * 73856093) ^ ((ly // 2) * 19349663)) & 1023
                    if hsh < spots * 1024:
                        c = [int(v * .3) for v in c]
            px[x, y] = (c[0], c[1], c[2], a)
    return im

def hue(img, dh, ds=1.0, dv=1.0):
    im = img.convert('RGBA'); px = im.load(); W, H = im.size
    for y in range(H):
        for x in range(W):
            r, g, b, a = px[x, y]
            if a == 0: continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            h = (h + dh) % 1.0; s = min(1, s * ds); v = min(1, v * dv)
            r2, g2, b2 = colorsys.hsv_to_rgb(h, s, v)
            px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return im

def outline(im, col=(24, 16, 20, 255)):
    a = im.split()[3].point(lambda v: 255 if v > 40 else 0)
    big = a.filter(ImageFilter.MaxFilter(3))
    o = Image.new('RGBA', im.size, col); o.putalpha(big)
    o.alpha_composite(im)
    return o

out = {}
# --- kurttan türeyenler ---
wolf = Image.open(A + 'wolf.png')
WOLFV = {
    'bozkurt': (['#141418', '#3c3f48', '#7a7f8c', '#b8bcc6', '#e8eaf0'], None, None),
    'tilki': (['#1a0d06', '#6a2a0c', '#c8561a', '#f08a3a', '#fff0dc'], None, None),
    'kaplan': (['#1a0e06', '#7a3a0c', '#d8761e', '#f8a848', '#fff4e0'], None, .55),
    'pars': (['#1a1206', '#6e5216', '#c8a030', '#ecd070', '#fff8e0'], .09, None),
    'karpars': (['#202428', '#6c7480', '#b8c0c8', '#e4e8ec', '#ffffff'], .08, None),
    'cakal': (['#1a1408', '#5e4a26', '#a8885a', '#d4bc90', '#f4ecdc'], None, None),
    'ayi': (['#0c0806', '#2e1c10', '#5a3a22', '#7c5638', '#a88060'], None, None),
}
for k, (cols, sp, st) in WOLFV.items():
    im = ramp(wolf, cols, sp, st)
    im.save(A + 'pet_%s.png' % k)
    e = json.loads(json.dumps(idx['wolf'])); e['q'] = True
    out['pet_' + k] = e

# --- Source of Tales yaratıkları (3 kare, 32px; böcek 5 kare, 48px) ---
def sot(src, fw, fh, n, ay, tf=None):
    im = Image.open(SOT + src).convert('RGBA')
    im = im.crop((0, 0, fw * n, fh * 4))
    if tf: im = tf(im)
    return im, {'anims': {'walk': {'x': 0, 'y': 0, 'w': fw, 'h': fh, 'n': n, 'rows': 4, 'ax': fw // 2, 'ay': ay}}, 'size': list(im.size)}

SOTV = {
    'engerek': ('snake.png', 32, 32, 3, 27, None),
    'kobra': ('snake.png', 32, 32, 3, 27, lambda i: hue(i, -.17, 1.1, 1.1)),
    'mercan': ('snake.png', 32, 32, 3, 27, lambda i: hue(i, -.33, 1.2, 1.05)),
    'karayilan': ('snake.png', 32, 32, 3, 27, lambda i: hue(i, .45, .35, .55)),
    'piton': ('snake.png', 32, 32, 3, 27, lambda i: hue(i, -.22, .7, .8)),
    'bokbocegi': ('beetle.png', 48, 48, 5, 38, lambda i: ramp(i, ['#140c06', '#3e2410', '#7a4c22', '#b0804a', '#e8c890'], fw=48, fh=48)),
    'yarasa': ('bat.png', 32, 32, 3, 30, None),
    'balcik': ('slime.png', 32, 32, 3, 28, None),
    'kartal': ('bat.png', 32, 32, 3, 30, lambda i: ramp(i, ['#140c08', '#4a3018', '#8a6038', '#c8a070', '#fff4dc'], fw=32, fh=32)),
    'sahin': ('bat.png', 32, 32, 3, 30, lambda i: ramp(i, ['#101014', '#3a3a44', '#7a7684', '#c0bcc8', '#ffffff'], fw=32, fh=32)),
}
for k, (src, fw, fh, n, ay, tf) in SOTV.items():
    im, e = sot(src, fw, fh, n, ay, tf)
    im.save(A + 'pet_%s.png' % k); out['pet_' + k] = e

# --- elle çizilen at (64px, 4 kare) ---
S = 4  # çizim büyütmesi
def horse_frame(d, f, body='#8a5a32', dark='#3a2414', mane='#1e140c'):
    W = 64 * S
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, W); c = cairo.Context(surf); c.scale(S, S)
    def col(h, a=1.0):
        r, g, b = hexc(h); c.set_source_rgba(r / 255, g / 255, b / 255, a)
    def ell(x, y, rx, ry, rot=0.0):
        c.save(); c.translate(x, y); c.rotate(rot); c.scale(rx, ry); c.arc(0, 0, 1, 0, 2 * math.pi); c.restore()
    def leg(x0, y0, x1, y1, w=3.2):
        c.set_line_width(w); c.set_line_cap(cairo.LINE_CAP_ROUND); col(dark); c.move_to(x0, y0); c.line_to(x1, y1); c.stroke()
        col('#1a1210'); ell(x1, y1, 1.9, 1.3); c.fill()
    sw = math.sin(f / 4 * 2 * math.pi) * 4.0
    if d in (1, 3):  # yan görünüş (doğu çizip batıyı aynala)
        c.save()
        if d == 1: c.translate(64, 0); c.scale(-1, 1)
        leg(22, 38, 22 - sw, 56); leg(40, 38, 40 + sw, 56)
        col(mane); c.set_line_width(3); c.move_to(17, 31); c.curve_to(11, 36, 13, 44, 10, 48); c.stroke()
        col(body); ell(31, 34, 15, 8.5); c.fill()
        col(dark, .35); ell(31, 38, 13, 4); c.fill()
        col(body); c.move_to(40, 32); c.line_to(48, 17); c.line_to(54, 19); c.line_to(46, 36); c.close_path(); c.fill()
        col(body); ell(54, 21, 7.5, 4.2, .55); c.fill()
        col(dark); ell(59, 24, 2.6, 2.2, .55); c.fill()
        col(mane); c.set_line_width(2.6); c.move_to(41, 29); c.line_to(48, 16); c.stroke()
        col(mane); ell(50.5, 14.5, 1.4, 2.6, -.3); c.fill()
        col('#000000'); ell(54.5, 19.2, .9, .9); c.fill()
        leg(26, 38, 26 + sw, 56); leg(44, 37, 44 - sw, 56)
        c.restore()
    elif d == 2:  # güney: yüzü bize dönük
        leg(25, 40, 25, 57 + min(0, sw)); leg(39, 40, 39, 57 + min(0, -sw))
        col(body); ell(32, 28, 10.5, 12); c.fill()
        col(mane); c.set_line_width(2.4); c.move_to(32, 20); c.line_to(32, 36); c.stroke()
        col(body); ell(32, 41, 6.2, 8.5); c.fill()
        col(dark); ell(32, 47.5, 4, 3); c.fill()
        col(body); ell(27, 33, 1.8, 3.2, -.4); c.fill(); ell(37, 33, 1.8, 3.2, .4); c.fill()
        col('#000000'); ell(28.6, 40, 1, 1.1); c.fill(); ell(35.4, 40, 1, 1.1); c.fill()
        leg(27, 44, 27, 58 + max(0, sw)); leg(37, 44, 37, 58 + max(0, -sw))
    else:  # kuzey: sırtı bize dönük
        leg(26, 34, 26, 56 + max(0, sw)); leg(38, 34, 38, 56 + max(0, -sw))
        col(body); ell(32, 22, 5.5, 8); c.fill()
        col(body); ell(27.5, 14.5, 1.7, 3, -.4); c.fill(); ell(36.5, 14.5, 1.7, 3, .4); c.fill()
        col(body); ell(32, 35, 11, 13); c.fill()
        col(mane); c.set_line_width(2.6); c.move_to(32, 15); c.line_to(32, 30); c.stroke()
        col(mane); c.set_line_width(3.2); c.move_to(32, 46); c.curve_to(33, 51, 31, 54, 32, 57); c.stroke()
        leg(25, 44, 25, 57 + min(0, sw)); leg(39, 44, 39, 57 + min(0, -sw))
    im = Image.frombuffer('RGBA', (W, W), bytes(surf.get_data()), 'raw', 'BGRA', 0, 1)
    return im.resize((64, 64), Image.LANCZOS)

def sheet(frames_fn, fw, n, ay, name, **kw):
    im = Image.new('RGBA', (fw * n, fw * 4))
    for d in range(4):
        for f in range(n):
            im.alpha_composite(outline(frames_fn(d, f, **kw)), (f * fw, d * fw))
    im.save(A + 'pet_%s.png' % name)
    out['pet_' + name] = {'anims': {'walk': {'x': 0, 'y': 0, 'w': fw, 'h': fw, 'n': n, 'rows': 4, 'ax': fw // 2, 'ay': ay}}, 'size': list(im.size)}

sheet(horse_frame, 64, 4, 58, 'at')

# --- elle çizilen akrep (48px, yukarıdan, 4 kare) ---
def scorp_frame(d, f, body='#c8902a', dark='#5a3a10', sting='#e05030'):
    W = 48 * S
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, W); c = cairo.Context(surf); c.scale(S, S)
    def col(h, a=1.0):
        r, g, b = hexc(h); c.set_source_rgba(r / 255, g / 255, b / 255, a)
    def ell(x, y, rx, ry, rot=0.0):
        c.save(); c.translate(x, y); c.rotate(rot); c.scale(rx, ry); c.arc(0, 0, 1, 0, 2 * math.pi); c.restore()
    ang = {3: 0.0, 2: math.pi / 2, 1: math.pi, 0: -math.pi / 2}[d]
    c.translate(24, 26); c.rotate(ang); c.scale(.92, .92 if d in (1, 3) else .8)
    wig = math.sin(f / 4 * 2 * math.pi)
    c.set_line_width(1.5); c.set_line_cap(cairo.LINE_CAP_ROUND)
    for i in range(4):  # bacaklar
        x = -4 + i * 3.2; ph = wig * (1 if i % 2 else -1) * 1.8
        for s in (-1, 1):
            col(dark); c.move_to(x, s * 3); c.line_to(x - 1 + ph, s * 8); c.line_to(x - 2 + ph, s * 10.5); c.stroke()
    for s in (-1, 1):  # kıskaçlar
        col(dark); c.set_line_width(2); c.move_to(5, s * 2.5); c.line_to(10, s * 6); c.line_to(13, s * 5); c.stroke()
        col(body); ell(15, s * 4.6, 3.2, 2.2, s * -.3); c.fill()
        col(dark); c.set_line_width(1); c.move_to(16, s * 4.2); c.line_to(18.5, s * 3.0); c.stroke()
    col(body); ell(2, 0, 6, 4.2); c.fill()          # gövde
    col(body); ell(-5.5, 0, 5, 3.6); c.fill()
    col(dark, .5); c.set_line_width(.8)
    for x in (-3, -6.5): c.move_to(x, -3); c.line_to(x, 3); c.stroke()
    tx = -9.0
    for i in range(5):  # kuyruk boğumları sırta doğru kıvrılır
        a = math.pi + i * .5
        px_, py_ = tx + math.cos(a) * 0 - i * 1.5, math.sin(i * .9) * 1.2
        col(body); ell(tx - i * 2.6 + (i * i) * .55, py_, 2.4 - i * .12, 2.0 - i * .1); c.fill()
    col(sting); ell(-10 + 4 * .55 * 4 - 10.4 + 2.5, 0, 2.2, 1.5); c.fill()
    col('#000000'); ell(6.5, -1.3, .7, .7); c.fill(); ell(6.5, 1.3, .7, .7); c.fill()
    im = Image.frombuffer('RGBA', (W, W), bytes(surf.get_data()), 'raw', 'BGRA', 0, 1)
    return im.resize((48, 48), Image.LANCZOS)

sheet(scorp_frame, 48, 4, 36, 'akrep')
sheet(scorp_frame, 48, 4, 36, 'karaakrep', body='#2c2632', dark='#120e16', sting='#d02020')

idx.update(out)
json.dump(idx, open(A + 'chars.json', 'w'), indent=0, sort_keys=True)
# önizleme
names = sorted(out)
cv = Image.new('RGBA', (8 * 80, ((len(names) + 7) // 8) * 80), (70, 110, 60, 255))
for i, n in enumerate(names):
    a = out[n]['anims']['walk']; im = Image.open(A + n + '.png')
    for j, d in enumerate([2, 3]):
        fr = im.crop((a['x'], a['y'] + d * a['h'], a['x'] + a['w'], a['y'] + (d + 1) * a['h']))
        sc = 1 if a['w'] >= 64 else 1
        cv.alpha_composite(fr, ((i % 8) * 80 + 8 + j * 30 - (a['w'] - 32) // 2, (i // 8) * 80 + 80 - a['ay'] - 6))
cv.resize((cv.width * 2, cv.height * 2), Image.NEAREST).convert('RGB').save('/home/claude/shots/pets.png')
print(len(out), names)
