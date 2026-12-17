extends SceneTree
## Yerleşim taraması: köylü, süs, ev, anıt, ağaç, kaya, damar, göl, lav, ongun,
## ışınlanma noktaları, doğma yerleri ve yürüyen karakterler birbirinin içine giriyor mu?
## Çıktı: her sorun bir satır, sonda "SCAN <n> sorun".

var probs: Array = []
var PJ := {}

func bad(s: String) -> void:
	probs.append(s)
	print("  ✗ ", s)

func spr(k: String) -> Vector2:
	var r: Array = PJ.get(k, [0, 0, 32, 32])
	return Vector2(r[2], r[3])

func what(w: World, x: float, y: float) -> String:
	for p in w.props:
		if p.r > 0 and U.hyp(x - p.x, y - (p.y + p.oy)) < p.r:
			return "%s (%.0f,%.0f)" % [p.k, p.x - DB.AX, p.y - DB.AY]
	for h in w.houses:
		if absf(x - h.x) < h.hw and absf(y - h.y) < h.hd:
			return "ev (%.0f,%.0f)" % [h.x - DB.AX, h.y - DB.AY]
	for an in w.anit:
		if U.hyp(x - an.x, y - an.y) < 30:
			return "anıt"
	return "?"

func nm(n) -> String:
	return String(n.get("name", n.get("k", "?")))

func _initialize() -> void:
	PJ = JSON.parse_string(FileAccess.get_file_as_string("res://assets/2d/props.json"))
	var w := World.new()
	var C := Vector2(DB.AX, DB.AY)
	print("== köylüler")
	for n in w.npcs:
		var ti: int = int(n.get("r", 0))
		var t: Dictionary = w.towns[ti]
		var rc := U.hyp(n.x - t.x, n.y - t.y)
		if rc > float(t.r) - 60:
			bad("%s çite çok yakın (%.0f / %.0f)" % [nm(n), rc, t.r])
		if not w.place_ok(n.x, n.y, 16):
			bad("%s bir süsün/evin içinde (%.0f, %.0f)" % [nm(n), n.x - t.x, n.y - t.y])
		var plaza: bool = ti == 0 and absf(n.x - DB.AX) <= 300 and absf(n.y - DB.AY + 16) <= 256
		if w.near_road(n.x, n.y, 18) and ti == 0 and not plaza:
			bad("%s yolun ortasında" % nm(n))
		for m in w.npcs:
			if m != n and U.hyp(m.x - n.x, m.y - n.y) < 50:
				bad("%s ile %s üst üste" % [nm(n), nm(m)])
		# arkada kalıp görünmez olma: önündeki yüksek süs ya da ev
		for p in w.props:
			var sz := spr(p.k)
			if sz.y < 34 or sz.x < 20:
				continue
			if p.y > n.y and p.y - sz.y * .8 < n.y and absf(p.x - n.x) < sz.x * .5 + 6:
				bad("%s, %s arkasında kalıyor" % [nm(n), p.k])
		for h in w.houses:
			var hs := spr("yurt" if int(h.v) == 3 else "house%d" % h.v)
			var base: float = h.y + h.hd
			if base > n.y and base - hs.y * .85 < n.y and absf(h.x - n.x) < hs.x * .5:
				bad("%s bir evin arkasında kalıyor" % nm(n))
		for an in w.anit:
			if an.y > n.y and an.y - 130 < n.y and absf(an.x - n.x) < 34:
				bad("%s anıtın arkasında kalıyor" % nm(n))
	# ad yazıları üst üste binmesin (yazı ~5.4 dünya pikseli/harf, ~14 px yüksek)
	var labs := []
	var CJ = JSON.parse_string(FileAccess.get_file_as_string("res://assets/2d/chars/chars.json"))
	for n in w.npcs:
		var shop: bool = not n.get("amb", false)
		var sh: String = n.get("sheet", String(n.id) + ("_g" if int(n.get("r", 0)) == 1 else ""))
		var hh := 52.0
		if CJ is Dictionary and CJ.has(sh):
			hh = float(CJ[sh].anims.walk.h) * (1.12 if shop else 1.0)
		elif CJ is Dictionary and CJ.has("sheets") and CJ.sheets.has(sh):
			hh = float(CJ.sheets[sh].anims.walk.h) * (1.12 if shop else 1.0)
		else:
			bad("boy bulunamadı: " + sh)
		labs.append({"t": nm(n), "x": n.x, "y": n.y - hh - 6})
	for an in w.anit:
		labs.append({"t": "Işınlanma Anıtı", "x": an.x, "y": an.y - 150.0})
	for i in labs.size():
		for j in range(i + 1, labs.size()):
			var a: Dictionary = labs[i]
			var b: Dictionary = labs[j]
			var hw: float = (String(a.t).length() + String(b.t).length()) * 5.4 / 2.0 + 6
			if absf(a.x - b.x) < hw and absf(a.y - b.y) < 17:
				bad("ad yazıları üst üste: %s / %s" % [a.t, b.t])
	print("== süsler")
	for i in w.props.size():
		var p: Dictionary = w.props[i]
		var pc := Vector2(p.x, p.y + p.oy)
		if p.t >= 0:
			var t: Dictionary = w.towns[p.t]
			if U.hyp(p.x - t.x, p.y - t.y) > float(t.r) - 18:
				bad("%s çitin üstünde/dışında" % p.k)
		if p.r > 0 or p.s > 0:
			var rr: float = maxf(p.r, p.s * .6)
			if w._house_near(pc.x, pc.y, rr):
				bad("%s bir evin içinde (%.0f, %.0f)" % [p.k, p.x - DB.AX, p.y - DB.AY])
			for an in w.anit:
				if U.hyp(pc.x - an.x, pc.y - an.y) < 30 + rr:
					bad("%s anıtın içinde" % p.k)
		# süs evin arkasında kalıp görünmüyor mu
		var ps := spr(p.k)
		for h in w.houses:
			var hs := spr("yurt" if int(h.v) == 3 else "house%d" % h.v)
			var base: float = h.y + h.hd
			if base > p.y and base - hs.y * .8 < p.y - ps.y * .5 and absf(h.x - p.x) < hs.x * .5 - 4:
				bad("%s bir evin arkasında kalıyor (%.0f, %.0f)" % [p.k, p.x - DB.AX, p.y - DB.AY])
		for j in range(i + 1, w.props.size()):
			var q: Dictionary = w.props[j]
			var qc := Vector2(q.x, q.y + q.oy)
			var d := pc.distance_to(qc)
			var lim := 0.0
			if p.r > 0 and q.r > 0:
				lim = p.r + q.r
			elif p.r > 0 or q.r > 0:
				lim = maxf(p.r, q.r) + minf(p.s, q.s) * .5
			if lim > 0 and d < lim:
				bad("%s ile %s iç içe (%.0f px)" % [p.k, q.k, d])
	print("== evler ve anıt")
	for i in w.houses.size():
		var h: Dictionary = w.houses[i]
		var ti := w.town_at(h.x, h.y)
		if ti < 0:
			bad("ev köyün dışında")
			continue
		var t: Dictionary = w.towns[ti]
		if U.hyp(h.x - t.x, h.y - t.y) + h.hw > float(t.r) - 10:
			bad("ev çite değiyor (%.0f, %.0f)" % [h.x - t.x, h.y - t.y])
		for k in [[-1, -1], [1, -1], [-1, 1], [1, 1], [0, 0]]:
			var x: float = h.x + k[0] * h.hw
			var y: float = h.y + k[1] * h.hd
			if w.near_road(x, y, 26) and ti == 0:
				bad("ev yolun üstünde (%.0f, %.0f)" % [h.x - t.x, h.y - t.y])
				break
		for j in range(i + 1, w.houses.size()):
			var g: Dictionary = w.houses[j]
			if absf(g.x - h.x) < g.hw + h.hw + 8 and absf(g.y - h.y) < g.hd + h.hd + 8:
				bad("iki ev iç içe")
	for an in w.anit:
		if w._house_near(an.x, an.y, 40):
			bad("anıt bir evin içinde")
		var t: Dictionary = w.towns[int(an.race)]
		if U.hyp(an.x - t.x, an.y - t.y) > float(t.r) - 60:
			bad("anıt çite çok yakın")
	for ti in 2:
		if w.stall_spots[ti].size() < (3 if ti == 0 else 2):
			bad("köy %d: pazar yerinde az tezgâh yeri (%d)" % [ti, w.stall_spots[ti].size()])
		for sp in w.stall_spots[ti]:
			if not w.stall_spot_ok(ti, sp.x, sp.y):
				bad("tezgâh yeri kapalı (%.0f, %.0f)" % [sp.x - w.towns[ti].x, sp.y - w.towns[ti].y])
	for r in 2:
		var hm := w.home(r)
		if not w.place_ok(hm.x, hm.y, 16):
			bad("ırk %d doğma noktası dolu" % r)
	print("== arazi")
	var cnt := {}
	for tr in w.trees:
		var k := ""
		if w.in_lake(tr.x, tr.y, 5):
			k = "ağaç gölde"
		elif tr.x > 100 and tr.y > 100 and tr.x < DB.W - 100 and tr.y < DB.W - 100:
			if w.in_lava(tr.x, tr.y, 10):
				k = "ağaç lavda"
			elif w.near_road(tr.x, tr.y, 30):
				k = "ağaç yolda"
			elif w.near_town(tr.x, tr.y, 50):
				k = "ağaç köyde/çitte"
			elif w.near_ongun(tr.x, tr.y, 70):
				k = "ağaç ongun taşında"
			elif w.near_vein(tr.x, tr.y, 40):
				k = "ağaç cevher damarında"
			elif w.near_warp(tr.x, tr.y, 200):
				k = "ağaç Savaş Meydanı'nda"
		if k != "":
			cnt[k] = cnt.get(k, 0) + 1
	for rk in w.rocks:
		var k := ""
		if w.in_lake(rk.x, rk.y, 5):
			k = "kaya gölde"
		elif w.in_lava(rk.x, rk.y, 5):
			k = "kaya lavda"
		elif w.near_road(rk.x, rk.y, 25):
			k = "kaya yolda"
		elif w.near_town(rk.x, rk.y, 40):
			k = "kaya köyde"
		elif w.near_tree(rk.x, rk.y, 18):
			k = "kaya ağacın dibinde"
		elif w.near_vein(rk.x, rk.y, 34):
			k = "kaya damarın üstünde"
		elif w.near_warp(rk.x, rk.y, 190):
			k = "kaya Savaş Meydanı'nda"
		if k != "":
			cnt[k] = cnt.get(k, 0) + 1
	for v in w.veins:
		if w.in_lake(v.x, v.y, 40) or w.in_lava(v.x, v.y, 40) or w.near_town(v.x, v.y, 100) or w.near_road(v.x, v.y, 30) or w.near_warp(v.x, v.y, 200) or w.near_ongun(v.x, v.y, 80):
			cnt["damar kötü yerde"] = cnt.get("damar kötü yerde", 0) + 1
	for o in w.onguns:
		if w.in_lake(o.x, o.y, 60) or w.in_lava(o.x, o.y, 60) or w.near_tree(o.x, o.y, 40) or w.near_town(o.x, o.y, 150):
			bad("ongun taşı %s kötü yerde" % o.name)
		for rk in w.rocks:
			if U.hyp(rk.x - o.x, rk.y - o.y) < 50:
				bad("ongun taşı %s kayanın içinde" % o.name)
	for l in w.lakes:
		if w.near_road(l.x, l.y, l.r + 10):
			bad("göl yolu kesiyor")
		if w.near_warp(l.x, l.y, l.r + 200) or w.near_ongun(l.x, l.y, l.r + 60) or w.near_town(l.x, l.y, l.r + 40):
			bad("göl meydan/ongun/köy üstünde")
		for v in w.lava:
			if U.hyp(v.x - l.x, v.y - l.y) < v.r + l.r:
				bad("göl ile lav iç içe")
	for v in w.lava:
		if w.near_road(v.x, v.y, v.r) or w.near_town(v.x, v.y, v.r + 40) or w.near_ongun(v.x, v.y, v.r + 60) or w.near_warp(v.x, v.y, v.r + 200):
			bad("lav yol/köy/ongun/meydan üstünde")
	for k in cnt:
		bad("%s: %d" % [k, cnt[k]])
	# 7.8 yaratık kampları: açık arazide, yoldan, köyden, gölden uzak; birbirine girmez
	for sl in w.slots:
		if w.near_town(sl.x, sl.y, 300) or w.in_lake(sl.x, sl.y, 40) or w.in_lava(sl.x, sl.y, 40) or w.near_road(sl.x, sl.y, 60) or w.near_warp(sl.x, sl.y, 300):
			bad("kamp kötü yerde (%s Lv%d)" % [sl.type, sl.lv])
	for i in w.slots.size():
		for j in range(i + 1, w.slots.size()):
			var a: Dictionary = w.slots[i]
			var b: Dictionary = w.slots[j]
			if U.hyp(a.x - b.x, a.y - b.y) < float(a.r) + float(b.r):
				bad("iki kamp iç içe (%s Lv%d / %s Lv%d)" % [a.type, a.lv, b.type, b.lv])
	for r in 2:
		for p in w.wps[r]:
			if not w.open_ground(p.x, p.y, 30) or w.near_town(p.x, p.y, 200):
				bad("ışınlanma noktası (ırk %d, bölge %d) kapalı yerde" % [r, p.t])
	print("== oyun içi: doğmalar ve yürüyüşler")
	var sim = Sim.new()
	sim.start_game(sim.new_player("Tarama", 0, 1, 0, 0))
	sim.P.lv = 40
	sim.P.x = DB.AX
	sim.P.y = DB.AY + 90
	sim.update(0.05)
	# ilk açılış: yapay oyuncular meydanda yığılmasın
	var town_b := []
	for b in sim.bots:
		if w.town_at(b.x, b.y) >= 0:
			town_b.append(b)
			if not w.place_ok(b.x, b.y, 8):
				bad("yapay oyuncu %s bir şeyin içinde doğdu" % b.name)
	var crowd := 0
	for b in town_b:
		var c := 0
		for b2 in town_b:
			if U.hyp(b2.x - b.x, b2.y - b.y) < 110:
				c += 1
		crowd = maxi(crowd, c)
	print("  köyde başlayan yapay oyuncu: %d / %d, en kalabalık öbek: %d" % [town_b.size(), sim.bots.size(), crowd])
	if crowd > 3:
		bad("yapay oyuncular ilk açılışta öbekleniyor (%d)" % crowd)
	# sandık, taş, define ve dünya boss'u yerleri
	var spots := 0
	for k in 60:
		var a := randf() * TAU
		sim.P.x = DB.AX + cos(a) * U.rnd(1200, 3400)
		sim.P.y = DB.AY + sin(a) * U.rnd(1200, 3400)
		sim.chests.clear()
		sim.spawn_chest()
		for c in sim.chests:
			spots += 1
			if not w.open_ground(c.x, c.y, 20):
				bad("sandık kapalı yerde")
	print("  %d sandık yeri denendi" % spots)
	# yürüyüş: 4 dakika boyunca köylüler ve yapay oyuncular
	sim.P.x = DB.AX
	sim.P.y = DB.AY + 90
	sim.mobs.clear()
	var inside := {}
	var hit_n := {}
	var hit_b := {}
	var fence := {}
	for b in sim.bots:
		inside[b.id] = w.town_at(b.x, b.y)
	var dt := 1.0 / 20.0
	for f in 20 * 240:
		# oyuncuyu köyler arasında gezdir ki iki köyün köylüleri de dolaşsın
		if f % 600 == 0:
			var tw: Dictionary = w.towns[(f / 600) % 2]
			sim.P.x = tw.x + 200
			sim.P.y = tw.y + 300
		sim.P.hp = sim.P.st.maxHp
		sim.update(dt)
		for n in sim.world.npcs:
			if sim.world.blocked(n.x, n.y, 2):
				hit_n[nm(n)] = true
		for b in sim.bots:
			var ti: int = sim.world.town_at(b.x, b.y)
			if ti >= 0 and sim.world.blocked(b.x, b.y, 0):
				hit_b[b.name] = "%s %s → %s" % [b.st, str(b.q.size()), what(sim.world, b.x, b.y)]
			var was: int = inside[b.id]
			if was != ti:
				var tt: Dictionary = sim.world.towns[maxi(ti, was)]
				var ang := atan2(b.y - tt.y, b.x - tt.x)
				if not sim.world.is_gate_angle(ang):
					fence[b.name] = "%s %s açı %.2f köy %d ırk %d hedef (%.0f,%.0f) konum (%.0f,%.0f)" % [b.st, str(b.q.size()), ang, maxi(ti, was), b.race, b.tx - tt.x, b.ty - tt.y, b.x - tt.x, b.y - tt.y]
			inside[b.id] = ti
	for k in hit_n:
		bad("köylü %s yürürken bir şeyin içine girdi" % k)
	for k in hit_b:
		bad("yapay oyuncu %s köyde bir şeyin içine girdi (%s)" % [k, hit_b[k]])
	for k in fence:
		bad("yapay oyuncu %s çitin içinden geçti (%s)" % [k, fence[k]])
	print("SCAN %d sorun" % probs.size())
	quit()
