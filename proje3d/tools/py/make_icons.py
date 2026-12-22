"""Üç Sancak 3D: beceri ve arayüz simgelerini cairo ile çizer (özgün çizim)."""
import math, os, sys
import cairocffi as cairo

OUT = sys.argv[1] if len(sys.argv) > 1 else "icons"
os.makedirs(OUT, exist_ok=True)
S = 128

def new():
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
    c = cairo.Context(surf)
    c.scale(S, S)
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    return surf, c

def hexc(h, a=1.0):
    h = h.lstrip('#')
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)

def rrect(c, x, y, w, h, r):
    c.new_sub_path()
    c.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    c.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    c.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    c.close_path()

def bg(c, col1, col2):
    """Beceri simgesi zemini: yuvarlak köşeli kare, ışınsal renk, altın çerçeve"""
    rrect(c, .03, .03, .94, .94, .16)
    g = cairo.RadialGradient(.5, .38, .05, .5, .5, .72)
    g.add_color_stop_rgba(0, *hexc(col1))
    g.add_color_stop_rgba(1, *hexc(col2))
    c.set_source(g)
    c.fill_preserve()
    c.set_line_width(.045)
    c.set_source_rgba(*hexc('#e8c879'))
    c.stroke()
    rrect(c, .075, .075, .85, .85, .13)
    c.set_line_width(.012)
    c.set_source_rgba(0, 0, 0, .35)
    c.stroke()

def ink(c, fill=('#fff6dc', '#e2b864'), lw=.035, outline=(0, 0, 0, .8)):
    """Geçerli yolu açık renk degrade ile doldur, koyu kontur"""
    g = cairo.LinearGradient(0, .15, 0, .9)
    g.add_color_stop_rgba(0, *hexc(fill[0]))
    g.add_color_stop_rgba(1, *hexc(fill[1]))
    c.set_source_rgba(*outline)
    c.set_line_width(lw)
    c.stroke_preserve()
    c.set_source(g)
    c.fill()

def sword(c, cx, cy, ang, L=.62, w=.075, fill=('#ffffff', '#c9d3dc')):
    c.save()
    c.translate(cx, cy)
    c.rotate(ang)
    # bıçak
    c.move_to(0, -L / 2 - .06)
    c.line_to(w / 2, -L / 2 + .02)
    c.line_to(w / 2, L * .18)
    c.line_to(-w / 2, L * .18)
    c.line_to(-w / 2, -L / 2 + .02)
    c.close_path()
    ink(c, fill)
    # balçak
    rrect(c, -.13, L * .18, .26, .05, .02)
    ink(c, ('#f3d27a', '#a8741f'))
    # kabza
    rrect(c, -.025, L * .18 + .05, .05, .13, .015)
    ink(c, ('#8a5a35', '#4e2f19'))
    c.arc(0, L * .18 + .2, .035, 0, 2 * math.pi)
    ink(c, ('#f3d27a', '#a8741f'))
    c.restore()

def arrow(c, x1, y1, x2, y2, fill=('#fff6dc', '#e2b864'), lw=.04):
    ang = math.atan2(y2 - y1, x2 - x1)
    c.save()
    c.set_line_width(lw + .03)
    c.set_source_rgba(0, 0, 0, .8)
    c.move_to(x1, y1); c.line_to(x2, y2); c.stroke()
    c.set_line_width(lw)
    c.set_source_rgba(*hexc('#c89a5a'))
    c.move_to(x1, y1); c.line_to(x2, y2); c.stroke()
    # uç
    c.translate(x2, y2)
    c.rotate(ang)
    c.move_to(.09, 0); c.line_to(-.05, .055); c.line_to(-.02, 0); c.line_to(-.05, -.055); c.close_path()
    ink(c, ('#ffffff', '#b8c4cf'), .025)
    c.restore()
    # tüy
    c.save()
    c.translate(x1, y1)
    c.rotate(ang)
    for s in (1, -1):
        c.move_to(.0, 0); c.line_to(-.06, s * .05); c.line_to(.07, s * .05); c.line_to(.11, 0); c.close_path()
        ink(c, ('#e85b4a', '#9a2a20'), .02)
    c.restore()

def shield(c, cx, cy, s=1.0, fill=('#7fb0ff', '#2a5aa8')):
    c.save(); c.translate(cx, cy); c.scale(s, s)
    c.move_to(0, -.3)
    c.curve_to(.12, -.24, .22, -.25, .27, -.27)
    c.curve_to(.29, .02, .2, .2, 0, .32)
    c.curve_to(-.2, .2, -.29, .02, -.27, -.27)
    c.curve_to(-.22, -.25, -.12, -.24, 0, -.3)
    c.close_path()
    ink(c, fill, .04)
    c.move_to(0, -.2); c.line_to(0, .2)
    c.move_to(-.17, -.05); c.line_to(.17, -.05)
    c.set_line_width(.04); c.set_source_rgba(*hexc('#f3d27a')); c.stroke()
    c.restore()

def flask(c, liquid, cx=.5, cy=.56):
    c.save(); c.translate(cx, cy)
    c.move_to(-.07, -.36); c.line_to(.07, -.36); c.line_to(.07, -.2)
    c.curve_to(.3, -.12, .3, .3, 0, .3)
    c.curve_to(-.3, .3, -.3, -.12, -.07, -.2)
    c.close_path()
    c.set_source_rgba(0, 0, 0, .85); c.set_line_width(.05); c.stroke_preserve()
    c.set_source_rgba(1, 1, 1, .25); c.fill()
    # sıvı
    c.save()
    c.arc(0, .06, .215, 0, 2 * math.pi); c.clip()
    c.rectangle(-.3, -.04, .6, .4)
    g = cairo.LinearGradient(0, -.05, 0, .3)
    g.add_color_stop_rgba(0, *hexc(liquid[0])); g.add_color_stop_rgba(1, *hexc(liquid[1]))
    c.set_source(g); c.fill()
    c.restore()
    c.arc(-.08, .0, .04, 0, 2 * math.pi); c.set_source_rgba(1, 1, 1, .7); c.fill()
    rrect(c, -.09, -.42, .18, .08, .02); ink(c, ('#c08a52', '#6e4523'), .03)
    c.restore()

def flame(c, cx, cy, s, cols=('#fff2a0', '#ff8a1a', '#c8300c')):
    c.save(); c.translate(cx, cy); c.scale(s, s)
    for k, col in enumerate(cols[::-1]):
        f = 1 - k * .28
        c.save(); c.scale(f, f)
        c.move_to(0, -.42)
        c.curve_to(.12, -.2, .32, -.12, .28, .1)
        c.curve_to(.26, .3, .1, .36, 0, .36)
        c.curve_to(-.1, .36, -.26, .3, -.28, .1)
        c.curve_to(-.3, -.08, -.16, -.12, -.12, -.28)
        c.curve_to(-.06, -.2, -.02, -.3, 0, -.42)
        c.close_path()
        if k == 0:
            c.set_source_rgba(0, 0, 0, .7); c.set_line_width(.05); c.stroke_preserve()
        c.set_source_rgba(*hexc(col)); c.fill()
        c.restore()
    c.restore()

def bolt(c, cx, cy, s, fill=('#ffffff', '#ffe066')):
    c.save(); c.translate(cx, cy); c.scale(s, s)
    pts = [(.06, -.42), (-.2, .04), (-.02, .04), (-.1, .42), (.22, -.08), (.04, -.08), (.14, -.42)]
    c.move_to(*pts[0])
    for p in pts[1:]:
        c.line_to(*p)
    c.close_path()
    ink(c, fill, .04)
    c.restore()

def snow(c, cx, cy, r, col='#e8f6ff'):
    c.save(); c.translate(cx, cy)
    for k in range(6):
        c.save(); c.rotate(k * math.pi / 3)
        c.move_to(0, 0); c.line_to(0, -r)
        c.move_to(0, -r * .55); c.line_to(r * .22, -r * .78)
        c.move_to(0, -r * .55); c.line_to(-r * .22, -r * .78)
        c.restore()
    c.set_source_rgba(0, 0, 0, .7); c.set_line_width(.085); c.stroke_preserve()
    c.set_source_rgba(*hexc(col)); c.set_line_width(.045); c.stroke()
    c.restore()

def save(surf, name):
    surf.write_to_png(os.path.join(OUT, name + ".png"))

# ---------------- beceriler ----------------
W1, W2 = '#d1663a', '#4a1a10'   # savaşçı: kızıl
A1, A2 = '#5fb35a', '#163d1c'   # okçu: yeşil
M1, M2 = '#7a6ee8', '#1c1650'   # büyücü: mor

# Kılıç Fırtınası
surf, c = new(); bg(c, W1, W2)
for k in range(3):
    c.save(); c.translate(.5, .52); c.rotate(k * 2.1)
    c.arc(0, 0, .3, -1.3, .2)
    c.set_source_rgba(1, .9, .6, .8); c.set_line_width(.05); c.stroke()
    c.restore()
sword(c, .5, .52, .8, .58)
save(surf, "sk_firtina")
# Kalkan Darbesi
surf, c = new(); bg(c, W1, W2)
for k in range(7):
    a = k * math.pi * 2 / 7
    c.move_to(.5 + math.cos(a) * .3, .5 + math.sin(a) * .3); c.line_to(.5 + math.cos(a) * .44, .5 + math.sin(a) * .44)
c.set_source_rgba(1, .9, .5, .9); c.set_line_width(.04); c.stroke()
shield(c, .5, .5, 1.05)
save(surf, "sk_kalkan")
# Hücum
surf, c = new(); bg(c, W1, W2)
for k, y in enumerate((.32, .5, .68)):
    c.move_to(.1, y); c.line_to(.38 - k % 2 * .08, y)
c.set_source_rgba(1, .85, .55, .85); c.set_line_width(.045); c.stroke()
sword(c, .6, .5, math.pi / 2, .6)
save(surf, "sk_hucum")
# Savaş Narası
surf, c = new(); bg(c, W1, W2)
c.move_to(.22, .62); c.curve_to(.26, .38, .46, .26, .7, .24); c.line_to(.74, .4)
c.curve_to(.56, .42, .42, .52, .36, .7); c.close_path()
ink(c, ('#fff0c8', '#c99a4a'))
for k, r in enumerate((.12, .2, .28)):
    c.arc(.74, .32, r, -.9, .9)
    c.set_source_rgba(1, .7, .3, .9 - k * .2); c.set_line_width(.04); c.stroke()
save(surf, "sk_nara")
# Çoklu Atış
surf, c = new(); bg(c, A1, A2)
for a in (-.55, -.27, 0, .27, .55):
    ang = -math.pi / 2 + a
    arrow(c, .5 - math.cos(ang) * .1, .82 - math.sin(ang) * .1, .5 + math.cos(ang) * .58, .82 + math.sin(ang) * .58)
save(surf, "sk_coklu")
# Keskin Atış
surf, c = new(); bg(c, A1, A2)
c.arc(.68, .32, .16, 0, 2 * math.pi); c.set_source_rgba(1, .95, .6, .35); c.fill()
for k in range(8):
    a = k * math.pi / 4
    c.move_to(.68 + math.cos(a) * .08, .32 + math.sin(a) * .08); c.line_to(.68 + math.cos(a) * (.2 if k % 2 == 0 else .13), .32 + math.sin(a) * (.2 if k % 2 == 0 else .13))
c.set_source_rgba(1, 1, .8, .95); c.set_line_width(.03); c.stroke()
arrow(c, .2, .8, .66, .34, lw=.05)
save(surf, "sk_keskin")
# Geri Sıçra
surf, c = new(); bg(c, A1, A2)
c.arc_negative(.5, .58, .26, -.2, math.pi + .6)
c.set_source_rgba(0, 0, 0, .8); c.set_line_width(.11); c.stroke_preserve()
c.set_source_rgba(*hexc('#e8ffd8')); c.set_line_width(.06); c.stroke()
ax, ay = .5 + math.cos(math.pi + .6) * .26, .58 + math.sin(math.pi + .6) * .26
c.move_to(ax - .15, ay - .02); c.line_to(ax + .04, ay - .14); c.line_to(ax + .06, ay + .08); c.close_path()
ink(c, ('#e8ffd8', '#8fd07a'))
for k in range(3):
    c.move_to(.62 + k * .08, .78); c.line_to(.7 + k * .08, .86)
c.set_source_rgba(.8, 1, .7, .8); c.set_line_width(.03); c.stroke()
save(surf, "sk_sicra")
# Ok Yağmuru
surf, c = new(); bg(c, A1, A2)
c.move_to(.2, .32); c.curve_to(.18, .16, .38, .12, .44, .2); c.curve_to(.52, .08, .74, .12, .74, .26)
c.curve_to(.86, .28, .86, .42, .74, .42); c.line_to(.24, .42); c.curve_to(.12, .42, .12, .32, .2, .32); c.close_path()
ink(c, ('#ffffff', '#b9c6cf'))
for x in (.28, .46, .64):
    arrow(c, x + .05, .44, x - .03, .86, lw=.03)
save(surf, "sk_yagmur")
# Ateş Topu
surf, c = new(); bg(c, M1, M2)
for k in range(3):
    c.move_to(.12 + k * .06, .82 - k * .02); c.line_to(.36, .6)
c.set_source_rgba(1, .6, .2, .6); c.set_line_width(.04); c.stroke()
c.save(); c.translate(.56, .44); c.rotate(.75); flame(c, 0, 0, .85); c.restore()
save(surf, "sk_ates")
# Buz Halkası
surf, c = new(); bg(c, M1, M2)
c.arc(.5, .5, .34, 0, 2 * math.pi)
c.set_source_rgba(0, 0, 0, .6); c.set_line_width(.08); c.stroke_preserve()
c.set_source_rgba(.6, .9, 1, .9); c.set_line_width(.04); c.stroke()
snow(c, .5, .5, .25)
save(surf, "sk_buz")
# Şimşek
surf, c = new(); bg(c, M1, M2)
c.arc(.5, .5, .3, 0, 2 * math.pi); c.set_source_rgba(1, 1, .7, .18); c.fill()
bolt(c, .5, .5, 1.05)
save(surf, "sk_simsek")
# Şifa Kalkanı
surf, c = new(); bg(c, M1, M2)
shield(c, .5, .52, 1.0, ('#b4ffd0', '#2c9a5a'))
c.rectangle(.44, .34, .12, .34); c.rectangle(.33, .45, .34, .12)
ink(c, ('#ffffff', '#d9ffe6'), .03)
save(surf, "sk_sifa")

# ---------------- arayüz simgeleri (saydam zemin) ----------------
def ui(name, draw):
    surf, c = new()
    draw(c)
    save(surf, name)

def d_attack(c):
    sword(c, .5, .5, .78, .7); sword(c, .5, .5, -.78, .7)
ui("ui_attack", d_attack)

def d_attack_bow(c):
    # arbalet
    c.save(); c.translate(.5, .5); c.rotate(-.78)
    rrect(c, -.05, -.34, .1, .66, .03); ink(c, ('#b88552', '#5e3a1e'))
    c.move_to(-.36, -.12); c.curve_to(-.2, -.3, .2, -.3, .36, -.12)
    c.set_source_rgba(0, 0, 0, .8); c.set_line_width(.09); c.stroke_preserve()
    c.set_source_rgba(*hexc('#d9b27a')); c.set_line_width(.05); c.stroke()
    c.move_to(-.36, -.12); c.line_to(0, .02); c.line_to(.36, -.12)
    c.set_source_rgba(1, 1, 1, .85); c.set_line_width(.015); c.stroke()
    c.restore()
    arrow(c, .36, .64, .74, .26, lw=.035)
ui("ui_attack_bow", d_attack_bow)

def d_staff(c):
    c.save(); c.translate(.5, .5); c.rotate(.6)
    rrect(c, -.035, -.22, .07, .6, .03); ink(c, ('#b88552', '#5e3a1e'))
    c.arc(0, -.3, .13, 0, 2 * math.pi)
    g = cairo.RadialGradient(-.03, -.33, .01, 0, -.3, .14)
    g.add_color_stop_rgba(0, 1, 1, 1, 1); g.add_color_stop_rgba(1, .45, .5, 1, 1)
    c.set_source_rgba(0, 0, 0, .8); c.set_line_width(.04); c.stroke_preserve(); c.set_source(g); c.fill()
    c.move_to(-.13, -.22); c.curve_to(-.2, -.4, -.05, -.48, 0, -.45)
    c.move_to(.13, -.22); c.curve_to(.2, -.4, .05, -.48, 0, -.45)
    c.set_source_rgba(*hexc('#f3d27a')); c.set_line_width(.035); c.stroke()
    c.restore()
ui("ui_attack_staff", d_staff)

def d_dodge(c):
    for k in range(3):
        c.arc(.5, .5, .16 + k * .1, math.pi * .9 + k * .3, math.pi * 2.2 + k * .3)
        c.set_source_rgba(0, 0, 0, .7); c.set_line_width(.08); c.stroke_preserve()
        c.set_source_rgba(.85, .95, 1, 1 - k * .2); c.set_line_width(.045); c.stroke()
    c.move_to(.78, .3); c.line_to(.9, .5); c.line_to(.68, .5); c.close_path(); ink(c, ('#ffffff', '#bcd6ea'))
ui("ui_dodge", d_dodge)
ui("ui_pot_hp", lambda c: flask(c, ('#ff6a5a', '#9a1010')))
ui("ui_pot_mp", lambda c: flask(c, ('#6ab0ff', '#1a3aa0')))

def d_bag(c):
    c.move_to(.22, .4); c.curve_to(.2, .82, .3, .86, .5, .86); c.curve_to(.7, .86, .8, .82, .78, .4); c.close_path()
    ink(c, ('#d49a5c', '#7a4a22'))
    c.move_to(.32, .4); c.curve_to(.3, .14, .7, .14, .68, .4)
    c.set_source_rgba(0, 0, 0, .8); c.set_line_width(.09); c.stroke_preserve()
    c.set_source_rgba(*hexc('#e6b878')); c.set_line_width(.05); c.stroke()
    rrect(c, .2, .36, .6, .1, .04); ink(c, ('#c98a4a', '#6a3c18'))
    c.arc(.5, .58, .06, 0, 2 * math.pi); ink(c, ('#ffe08a', '#c08a20'))
ui("ui_bag", d_bag)

def d_book(c):
    c.move_to(.5, .3); c.curve_to(.4, .22, .24, .22, .14, .26); c.line_to(.14, .78); c.curve_to(.26, .74, .4, .74, .5, .82)
    c.curve_to(.6, .74, .74, .74, .86, .78); c.line_to(.86, .26); c.curve_to(.76, .22, .6, .22, .5, .3); c.close_path()
    ink(c, ('#b58cff', '#5a2ea8'))
    c.move_to(.5, .3); c.line_to(.5, .82); c.set_source_rgba(0, 0, 0, .6); c.set_line_width(.03); c.stroke()
    c.save(); c.translate(.5, .14); bolt(c, 0, .0, .28); c.restore()
ui("ui_skills", d_book)

def d_scroll(c):
    rrect(c, .24, .2, .52, .62, .04); ink(c, ('#fff3cf', '#d8b87a'))
    for y in (.2, .82):
        rrect(c, .18, y - .05, .64, .1, .05); ink(c, ('#d9a85a', '#7a4f1e'))
    for y in (.36, .48, .6):
        c.move_to(.32, y); c.line_to(.68, y)
    c.set_source_rgba(.4, .25, .1, .8); c.set_line_width(.03); c.stroke()
    c.arc(.62, .7, .06, 0, 2 * math.pi); ink(c, ('#ff6a5a', '#a01818'), .025)
ui("ui_quest", d_scroll)

def d_map(c):
    c.move_to(.14, .26); c.line_to(.38, .18); c.line_to(.62, .26); c.line_to(.86, .18); c.line_to(.86, .76); c.line_to(.62, .84); c.line_to(.38, .76); c.line_to(.14, .84); c.close_path()
    ink(c, ('#f4e2b0', '#c9a668'))
    c.move_to(.38, .18); c.line_to(.38, .76); c.move_to(.62, .26); c.line_to(.62, .84)
    c.set_source_rgba(0, 0, 0, .35); c.set_line_width(.02); c.stroke()
    c.move_to(.24, .66); c.curve_to(.36, .5, .5, .62, .58, .44); c.curve_to(.64, .34, .7, .36, .74, .34)
    c.set_dash([.04, .03]); c.set_source_rgba(.75, .2, .15, .95); c.set_line_width(.03); c.stroke(); c.set_dash([])
    c.move_to(.7, .28); c.line_to(.78, .4); c.move_to(.78, .28); c.line_to(.7, .4)
    c.set_source_rgba(.75, .1, .1, 1); c.set_line_width(.035); c.stroke()
ui("ui_map", d_map)

def d_gear(c):
    c.save(); c.translate(.5, .5)
    n = 8
    c.move_to(.36, 0)
    for k in range(n):
        a0 = k * 2 * math.pi / n
        for a, r in ((a0 - .17, .36), (a0 - .12, .44), (a0 + .12, .44), (a0 + .17, .36), (a0 + 2 * math.pi / n - .17, .36)):
            c.line_to(math.cos(a) * r, math.sin(a) * r)
    c.close_path()
    c.new_sub_path(); c.arc_negative(0, 0, .14, 2 * math.pi, 0)
    c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
    ink(c, ('#eef2f6', '#8c9aa8'))
    c.restore()
ui("ui_gear", d_gear)

def d_talk(c):
    c.move_to(.2, .22); c.line_to(.8, .22); c.curve_to(.88, .22, .88, .3, .88, .32); c.line_to(.88, .6)
    c.curve_to(.88, .68, .82, .7, .78, .7); c.line_to(.46, .7); c.line_to(.28, .86); c.line_to(.32, .7); c.line_to(.2, .7)
    c.curve_to(.14, .7, .12, .64, .12, .6); c.line_to(.12, .32); c.curve_to(.12, .26, .16, .22, .2, .22); c.close_path()
    ink(c, ('#fff6dc', '#e2b864'))
    for x in (.34, .5, .66):
        c.arc(x, .46, .045, 0, 2 * math.pi); c.set_source_rgba(.35, .22, .1, 1); c.fill()
ui("ui_talk", d_talk)

def d_lock(c):
    c.arc(.5, .4, .16, math.pi, 2 * math.pi)
    c.set_source_rgba(0, 0, 0, .85); c.set_line_width(.11); c.stroke_preserve()
    c.set_source_rgba(.85, .85, .85, 1); c.set_line_width(.06); c.stroke()
    rrect(c, .28, .4, .44, .36, .06); ink(c, ('#ffe08a', '#b07a18'))
    c.arc(.5, .55, .05, 0, 2 * math.pi); c.set_source_rgba(.2, .12, .05, 1); c.fill()
ui("ui_lock", d_lock)

def d_coin(c):
    c.arc(.5, .5, .32, 0, 2 * math.pi); ink(c, ('#fff0a0', '#c88a10'), .05)
    c.arc(.5, .5, .22, 0, 2 * math.pi); c.set_source_rgba(.6, .38, .05, .9); c.set_line_width(.03); c.stroke()
    c.move_to(.5, .36); c.line_to(.56, .48); c.line_to(.5, .64); c.line_to(.44, .48); c.close_path(); c.set_source_rgba(.6, .38, .05, .9); c.fill()
ui("ui_coin", d_coin)

# eşya yuvaları
ui("it_silah", lambda c: sword(c, .5, .5, .78, .74))
ui("it_silah_okcu", d_attack_bow)
ui("it_silah_buyucu", d_staff)

def d_armor(c):
    c.move_to(.3, .2); c.line_to(.42, .26); c.line_to(.58, .26); c.line_to(.7, .2); c.line_to(.86, .32); c.line_to(.78, .48)
    c.line_to(.7, .44); c.line_to(.7, .82); c.line_to(.3, .82); c.line_to(.3, .44); c.line_to(.22, .48); c.line_to(.14, .32); c.close_path()
    ink(c, ('#d8dde4', '#7d8996'))
    c.move_to(.5, .3); c.line_to(.5, .8)
    for y in (.44, .56, .68):
        c.move_to(.32, y); c.line_to(.68, y)
    c.set_source_rgba(0, 0, 0, .3); c.set_line_width(.02); c.stroke()
ui("it_zirh", d_armor)

def d_helm(c):
    c.move_to(.2, .66); c.curve_to(.18, .3, .34, .18, .5, .18); c.curve_to(.66, .18, .82, .3, .8, .66); c.line_to(.62, .66)
    c.line_to(.58, .48); c.line_to(.42, .48); c.line_to(.38, .66); c.close_path()
    ink(c, ('#e0e6ec', '#7d8996'))
    c.move_to(.5, .18); c.line_to(.5, .48); c.set_source_rgba(0, 0, 0, .35); c.set_line_width(.025); c.stroke()
    c.move_to(.5, .18); c.curve_to(.56, .06, .7, .08, .74, .12); c.set_source_rgba(.85, .2, .15, 1); c.set_line_width(.05); c.stroke()
    rrect(c, .17, .64, .66, .1, .04); ink(c, ('#f3d27a', '#a8741f'))
ui("it_kask", d_helm)

def d_boot(c):
    c.move_to(.34, .16); c.line_to(.6, .16); c.line_to(.6, .58); c.line_to(.82, .66); c.curve_to(.88, .7, .86, .82, .8, .82)
    c.line_to(.3, .82); c.line_to(.3, .58); c.close_path()
    ink(c, ('#b88552', '#5e3a1e'))
    rrect(c, .3, .14, .34, .1, .03); ink(c, ('#d9a85a', '#7a4f1e'))
    c.move_to(.3, .74); c.line_to(.86, .74); c.set_source_rgba(0, 0, 0, .4); c.set_line_width(.025); c.stroke()
ui("it_cizme", d_boot)

def d_neck(c):
    c.move_to(.2, .18); c.curve_to(.2, .5, .38, .6, .5, .62); c.curve_to(.62, .6, .8, .5, .8, .18)
    c.set_source_rgba(0, 0, 0, .8); c.set_line_width(.06); c.stroke_preserve()
    c.set_source_rgba(*hexc('#f3d27a')); c.set_line_width(.03); c.stroke()
    c.arc(.5, .7, .14, 0, 2 * math.pi); ink(c, ('#8ad8ff', '#1a5aa8'), .04)
    c.arc(.5, .7, .07, 0, 2 * math.pi); ink(c, ('#ffffff', '#cfe8ff'), .02)
    c.arc(.5, .7, .03, 0, 2 * math.pi); c.set_source_rgba(.05, .1, .3, 1); c.fill()
ui("it_kolye", d_neck)

def d_pelt(c):
    c.move_to(.24, .24); c.curve_to(.4, .3, .6, .3, .76, .24); c.curve_to(.72, .4, .84, .5, .8, .62); c.curve_to(.7, .66, .66, .8, .5, .84)
    c.curve_to(.34, .8, .3, .66, .2, .62); c.curve_to(.16, .5, .28, .4, .24, .24); c.close_path()
    ink(c, ('#e2d2b4', '#8a7456'))
ui("it_post", d_pelt)

def d_tail(c):
    c.move_to(.2, .8); c.curve_to(.3, .5, .4, .3, .7, .2); c.curve_to(.86, .16, .9, .3, .78, .36); c.curve_to(.6, .44, .5, .6, .36, .84); c.close_path()
    ink(c, ('#f0a060', '#a0501e'))
    c.move_to(.7, .2); c.curve_to(.86, .16, .9, .3, .78, .36); c.curve_to(.74, .3, .72, .26, .7, .2); c.close_path()
    c.set_source_rgba(1, 1, 1, .95); c.fill()
ui("it_kuyruk", d_tail)
print("ok", len(os.listdir(OUT)))
