#!/usr/bin/env python3
"""CREDITS_2D.txt dosyasını kullanılan çizimlerin yazar ve lisans bilgilerinden üretir."""
import json, os
L = '/home/claude/ext/lpc/sheet_definitions/'
chars = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'chars.json')))
import sys as _s
_s.argv = [_s.argv[0]]
import build_classes as BC
allspecs = dict(chars)
for cls in ["akinci", "yayci", "simya"]:
    for race in ["b", "g"]:
        for g in ["m", "f"]:
            allspecs["%s_%s%s" % (cls, race, g)] = BC.spec(cls, race, g)
for n, its in BC.GOB_NPC.items():
    allspecs[n + "_g"] = {"items": BC.body("g", "male") + BC.head("g", "m") + BC.head("g", "f") + its}
for wid, cls, its in BC.WEAPONS:
    allspecs["w_" + wid] = {"items": its + [BC.ARROW]}
seen = {}
for name, spec in allspecs.items():
    for it in spec['items']:
        d = json.load(open(L + it['def'] + '.json'))
        for c in d.get('credits', []):
            seen.setdefault(c['file'], c)
out = ["Üç Sancak 2D - çizim kaynakları ve lisanslar", "=============================================", "",
       "Bu oyundaki 2D çizimlerin tamamı açık lisanslı Liberated Pixel Cup (LPC) topluluk çalışmalarıdır.",
       "Çizimler karakter, nesne ve zemin atlaslarında birleştirilmiş ve yeniden renklendirilmiştir.",
       "CC-BY-SA lisanslı çizimlerden türetilen atlaslar (assets/2d) aynı lisansla (CC-BY-SA 3.0) paylaşılır.", "",
       "1) KARAKTERLER - Universal LPC Spritesheet Character Generator",
       "   https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator",
       "   Kullanılan her parça ve yazarları:", ""]
for k, c in sorted(seen.items()):
    out.append("   - %s" % k)
    out.append("     Yazarlar: %s" % ", ".join(c.get('authors', [])))
    out.append("     Lisans: %s" % ", ".join(c.get('licenses', [])))
    for u in c.get('urls', [])[:4]:
        out.append("     %s" % u)
out += ["", "2) ZEMİN, AĞAÇ, KAYA, EV, EŞYA - LPC Revised (Eliza Wyatt ve katkıda bulunanlar)",
        "   https://github.com/ElizaWy/LPC  - Lisans: OGA-BY 3.0",
        "   Sanatçılar: Eliza Wyatt (DeathsDarling), Lanea Zimmerman (Sharm), Stephen Challener (Redshrike),",
        "   Johannes Sjölund (Wulax), BlueCarrot16, BenCreating, Durrani, YuriNikolai, Hyptosis, Craftpix.net 2D Game Assets"]
for f in ['Terrain', 'Structure/Structures', 'Structure/Misc', 'Structure/Floor', 'Structure/Walls', 'Objects/Furniture', 'Objects/Small Items']:
    p = '/home/claude/ext/elizawy/' + f + '/Credits.txt'
    if os.path.exists(p):
        out.append("\n   [%s/Credits.txt]" % f)
        for line in open(p, encoding='utf-8', errors='ignore').read().splitlines():
            out.append("   " + line)
out += ["", "3) SU, LAV, KAVRUK TOPRAK, ÇADIR, MEZAR, KUYU, MEŞALE, YILAN/YARASA/BÖCEK/BALÇIK PETLER - Source of Tales",
        "   https://github.com/tales/sourceoftales - Lisans: CC-BY-SA 3.0 / GPL 3.0"]
used = ['monsters/snake.png', 'monsters/bat.png', 'monsters/beetle.png', 'monsters/slime.png', 'water.png', 'water_anim.png', 'lava.png', 'lavarock.png', 'tent.png', 'gravestones.png', 'lpc-well.png', 'crossed_swords.png', 'castle_lightsources.png', 'signpost.png', 'whitheredtree1.png']
for line in open('/home/claude/ext/sot/AUTHORS.txt', encoding='utf-8', errors='ignore').read().splitlines():
    if any((('tiles/' + u) if not u.startswith('monsters/') else ('sprites/' + u)) in line for u in used):
        out.append("   " + line.strip())
out += ["", "4) KURT - [LPC] Wolf Animation",
        "   Stephen Challener (Redshrike), William Thompson (William.Thompsonj)",
        "   https://opengameart.org/content/lpc-wolf-animation - Lisans: CC-BY 3.0 / GPL 3.0 / OGA-BY 3.0",
        "   (Concordia projesindeki 8 yönlü sayfadan alındı: https://github.com/makrohn/concordia)", "",
        "   Kurttan türetilen petler (Bozkurt, Tilki, Kaplan, Pars, Kar Parsı, Çakal, Ayı) aynı sayfanın yeniden boyanmış hâlidir.", "",
        "5) Çit direği, kapı kulesi, bayrak direği, ongun taşı, otağ (keçe çadır), At ve Akrep petleri ve silah simgeleri oyun için çizildi (CC0)."]
open('/home/claude/ucs_godot/CREDITS_2D.txt', 'w').write("\n".join(out) + "\n")
print(len(out), 'satır')
