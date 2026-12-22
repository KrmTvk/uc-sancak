class_name Land
extends RefCounted
## 3D dünya: arazi yüksekliği, yollar, iki köy, kamplar, ağaçlar ve çarpışma (XZ düzleminde daire/parça).
## Düğümleri build() kurar; oyun mantığı yalnızca bu sınıftaki veriyi kullanır (ekransız testte de çalışır).

const HALF := 130.0          # haritanın yarı genişliği (m)
const EDGE := 116.0          # yürünebilir sınır
const BSC := 7.0             # bina ölçeği
const TSC := 6.0             # ağaç ölçeği

var noise := FastNoiseLite.new()
var roads := []              # [PackedVector2Array]
var towns := []              # {name, race, c: Vector2, r, gates: [açı]}
var camps := []              # {id, type, lv, c, n, r, resp, name}
var circles := []            # [Vector2, r] engeller
var segs := []               # [a, b, r] çit parçaları
var trees := []              # [Vector2, tür, ölçek, dönüş]
var rocks := []
var props := []              # {m: model yolu, p: Vector3, ry, sc}
var tents := []              # kamera önünü kesen çadırlar
var fires := []              # köy ateşleri (Vector2)
var buildings := []          # {m, p: Vector2, ry, sc, r}
var npcs := []               # {id, name, role, race, model, p: Vector2, ry}
var spawn := [Vector2(0, -70), Vector2(0, 74)]
var cgrid := {}              # 8 m ızgara: engel listeleri

func _init() -> void:
	noise.seed = 4242
	noise.frequency = .012
	noise.fractal_octaves = 3
	towns = [{"name": "Ak Yurt", "race": 0, "c": Vector2(0, -80), "r": 24.0}, {"name": "Kızıl Oyuk", "race": 1, "c": Vector2(0, 84), "r": 22.0}]
	roads = [
		PackedVector2Array([Vector2(0, -80), Vector2(0, -56), Vector2(5, -30), Vector2(0, 0), Vector2(-5, 28), Vector2(0, 58), Vector2(0, 84)]),
		PackedVector2Array([Vector2(0, 0), Vector2(36, 5), Vector2(78, -4), Vector2(128, 0)]),
		PackedVector2Array([Vector2(0, 0), Vector2(-40, -6), Vector2(-84, 4), Vector2(-128, 0)]),
		PackedVector2Array([Vector2(0, -80), Vector2(-24, -80), Vector2(-60, -74)]),
		PackedVector2Array([Vector2(0, 84), Vector2(26, 84), Vector2(62, 78)]),
	]
	_gen_camps()
	_gen_towns()
	_gen_nature()
	_index()

# ---------- yükseklik ----------
func road_dist(p: Vector2) -> float:
	var best := 1e9
	for rd in roads:
		for i in rd.size() - 1:
			best = minf(best, _seg_dist(p, rd[i], rd[i + 1]))
	return best

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), .0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func town_at(p: Vector2, m := 0.0) -> int:
	for i in towns.size():
		if p.distance_to(towns[i].c) < float(towns[i].r) + m:
			return i
	return -1

## Arazi yüksekliği: hafif tepeler, köyler ve yollar düz, kenarda dağlar
func h(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var base := noise.get_noise_2d(x, z) * 3.2 + noise.get_noise_2d(x * 3.1 + 70, z * 3.1) * .5
	var flat := 1.0
	for tw in towns:
		flat *= _sstep(float(tw.r) + 4.0, float(tw.r) + 26.0, p.distance_to(tw.c))
	flat *= _sstep(2.5, 11.0, road_dist(p))
	var e := maxf(absf(x), absf(z))
	var mount := _sstep(EDGE - 6.0, HALF, e) * 14.0
	return base * flat + mount

static func _sstep(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func ground_col(x: float, z: float) -> Color:
	var p := Vector2(x, z)
	var n := noise.get_noise_2d(x * 2.3 + 11, z * 2.3)
	var c := Color(.42, .62, .27).lerp(Color(.55, .7, .3), clampf(n * .8 + .5, 0, 1))
	var rd := road_dist(p)
	if rd < 3.4:
		c = c.lerp(Color(.74, .61, .43), clampf((3.4 - rd) / 1.4, 0, 1))
	for tw in towns:
		var d := p.distance_to(tw.c)
		if d < float(tw.r) - 2.0:
			var plaza := Color(.8, .69, .5) if int(tw.race) == 0 else Color(.74, .5, .37)
			c = c.lerp(plaza, clampf((float(tw.r) - 2.0 - d) / 6.0, 0, .85))
	var e := maxf(absf(x), absf(z))
	if e > EDGE - 4:
		c = c.lerp(Color(.45, .45, .4), clampf((e - EDGE + 4) / 12.0, 0, 1))
	return c

func pos3(p: Vector2, lift := 0.0) -> Vector3:
	return Vector3(p.x, h(p.x, p.y) + lift, p.y)

# ---------- kamplar ----------
func _gen_camps() -> void:
	var defs := [
		["kurt", 1, Vector2(-24, -46), 3], ["kurt", 1, Vector2(26, -48), 3], ["kurt", 1, Vector2(-22, 50), 3], ["kurt", 1, Vector2(24, 50), 3],
		["cakal", 1, Vector2(-44, -28), 4], ["cakal", 2, Vector2(44, -24), 4], ["cakal", 1, Vector2(-44, 28), 4], ["cakal", 2, Vector2(42, 26), 4],
		["kurt", 2, Vector2(-62, -8), 4], ["kurt", 2, Vector2(64, 12), 4],
		["kurt", 3, Vector2(-88, 22), 5], ["kurt", 4, Vector2(90, -20), 5],
		["akboru", 5, Vector2(100, 34), 1],
		["geyik", 1, Vector2(-70, -60), 3], ["geyik", 1, Vector2(72, 62), 3], ["geyik", 1, Vector2(66, -64), 2], ["geyik", 1, Vector2(-66, 64), 2],
	]
	var names := {"kurt": ["Kurt Yatağı", "Kurt Sırtı", "Boz Kurt Korusu", "Kurt Oyuğu"], "cakal": ["Çakal Deresi", "Çakal Çalılığı"], "akboru": ["Ak Börü'nün İni"], "geyik": ["Geyik Çayırı"]}
	var k := 0
	for d in defs:
		var nl: Array = names[d[0]]
		var nm: String = nl[k % nl.size()]
		if d[0] == "kurt" and int(d[1]) >= 3:
			nm = "Kurt İni"
		camps.append({"id": camps.size(), "type": d[0], "lv": d[1], "c": d[2], "n": d[3], "r": (8.5 if int(d[1]) >= 3 else 6.0) if d[0] != "akboru" else 3.0, "resp": 14.0 if d[0] != "akboru" else 60.0, "name": nm})
		k += 1

# ---------- köyler ----------
func _gen_towns() -> void:
	# Ak Yurt (Bozok, mavi) ve Kızıl Oyuk (Goblin, yeşil): binalar meydana bakar
	var A: Vector2 = towns[0].c
	var O: Vector2 = towns[1].c
	_bld("blue/building_tavern_blue", A + Vector2(0, -12), A)
	_bld("blue/building_blacksmith_blue", A + Vector2(-13, -4), A)
	_bld("blue/building_market_blue", A + Vector2(13, -4), A)
	_bld("blue/building_home_A_blue", A + Vector2(-15, 9), A)
	_bld("blue/building_home_B_blue", A + Vector2(15, 9), A)
	_bld("blue/building_home_A_blue", A + Vector2(-8, -17), A, 6.0)
	_bld("blue/building_windmill_blue", A + Vector2(14, -16), A)
	_bld("blue/building_well_blue", A + Vector2(5, 3), A, 5.0)
	_bld("blue/building_tower_A_blue", A + Vector2(-18, -14), A, 6.0)
	_bld("green/building_tavern_green", O + Vector2(0, 12), O)
	_bld("green/building_blacksmith_green", O + Vector2(-12, 4), O)
	_bld("green/building_market_green", O + Vector2(12, 4), O)
	_bld("green/building_well_green", O + Vector2(-5, -3), O, 5.0)
	_bld("green/building_tower_A_green", O + Vector2(17, 13), O, 6.0)
	for i in 5:
		var a := -PI / 2 + (i - 2) * .55
		var tp := O + Vector2(cos(a), sin(a)) * 14.0
		if absf(tp.x) < 4:
			continue
		props.append({"m": "props/tent", "p": tp, "ry": atan2(O.x - tp.x, O.y - tp.y), "sc": 7.0})
		circles.append([tp, 1.9])
		tents.append({"m": "tent", "p": tp, "r": 2.6, "sc": 4.6})
	# bayraklar, fıçılar, sandıklar
	for fp in [A + Vector2(-4, 6), A + Vector2(4, 6)]:
		props.append({"m": "props/flag_blue", "p": fp, "ry": 0.0, "sc": 9.0})
	for fp in [O + Vector2(-4, -6), O + Vector2(4, -6)]:
		props.append({"m": "props/flag_green", "p": fp, "ry": PI, "sc": 9.0})
	for pp in [[A + Vector2(-9, -2), "barrel"], [A + Vector2(-10, -1), "barrel"], [A + Vector2(9, -1.5), "crate_A_big"], [A + Vector2(10, -2.5), "crate_A_small"], [A + Vector2(-11, 4), "weaponrack"],
			[O + Vector2(8, 1), "barrel"], [O + Vector2(-9, 0), "crate_A_big"], [O + Vector2(-10, 1.2), "sack"], [O + Vector2(9, 2), "wheelbarrow"]]:
		props.append({"m": "props/" + pp[1], "p": pp[0], "ry": 0.4, "sc": 4.0})
		circles.append([pp[0], .5])
	# çit (Ak Yurt tahta çit, Kızıl Oyuk taş duvar); dört kapı
	for ti in 2:
		var tw: Dictionary = towns[ti]
		var R: float = tw.r
		var piece: float = 3.4 if ti == 0 else 2.0 * 3.2
		var n := int(TAU * R / piece)
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var am := (a0 + a1) / 2.0
			if _gate(am):
				continue
			var p0: Vector2 = tw.c + Vector2(cos(a0), sin(a0)) * R
			var p1: Vector2 = tw.c + Vector2(cos(a1), sin(a1)) * R
			var mid := (p0 + p1) / 2.0
			var ry := atan2(p1.x - p0.x, p1.y - p0.y)
			if ti == 0:
				props.append({"m": "neutral/fence_wood_straight", "p": mid, "ry": ry, "sc": 3.0, "bx": 0.0})
			else:
				props.append({"m": "neutral/wall_straight", "p": mid, "ry": ry + PI / 2, "sc": 3.2})
			segs.append([p0, p1, .45])
	# ateş başı, talim alanı, yükler (her iki köyde de; goblin tarafında ayna)
	for ti in 2:
		var C: Vector2 = towns[ti].c
		var s := 1.0 if ti == 0 else -1.0
		var F := C + Vector2(-5.5, 3.5) * s
		fires.append(F)
		circles.append([F, .8])
		for e in [["props/resource_lumber", Vector2(-9.6, 6.4), .8, 4.5, .9], ["props/target", Vector2(-12.5, 15.5), 2.2, 7.0, .6], ["props/target", Vector2(-9.5, 17.0), 2.6, 7.0, .6], ["props/bucket_arrows", Vector2(-9.0, 14.0), 0.0, 5.0, .3],
				["props/crate_long_A", Vector2(8.6, 6.8), .5, 5.0, .9], ["props/sack", Vector2(9.9, 5.7), 1.2, 4.5, .4], ["props/crate_open", Vector2(8.0, 14.6), .2, 4.5, .6], ["props/barrel", Vector2(9.2, 15.2), 0.0, 4.5, .5],
				["props/bucket_water", Vector2(6.6, 4.4), 0.0, 4.5, .3], ["props/pallet", Vector2(16.5, 2.5), .3, 5.0, .7], ["props/wheelbarrow", Vector2(12.4, 13.0), 1.9, 4.5, .7]]:
			var p: Vector2 = C + e[1] * s
			if _on_building(p, float(e[4])):
				continue
			props.append({"m": e[0], "p": p, "ry": float(e[2]) + (0.0 if ti == 0 else PI), "sc": e[3]})
			circles.append([p, e[4]])
		# çit kenarındaki ağaçlar
		for k in 16:
			var a := TAU * (k + .5) / 16.0
			var tp := C + Vector2(cos(a), sin(a)) * (float(towns[ti].r) - 3.0)
			if _gate(a) or absf(tp.x - C.x) < 5 or _on_building(tp, 2.2):
				continue
			trees.append([tp, "tree_single_A" if k % 3 else "tree_single_B", TSC * (.75 + .1 * (k % 3)), a * 3.0])
			circles.append([tp, .55])
	# köylüler ve dükkânlar
	var roles := [["bey", Vector2(0, -6.5)], ["aktar", Vector2(11, 1.5)], ["demirci", Vector2(-11, 1.5)]]
	var names := [{"bey": "Ağa Bora", "aktar": "Aktar Selvi", "demirci": "Demirci Gürbüz"}, {"bey": "Gob Beyi Hırlak", "aktar": "Aktar Zıpzıp", "demirci": "Demirci Kıtkıt"}]
	var models := {"bey": "Barbarian", "aktar": "Rogue_Hooded", "demirci": "Barbarian"}
	for ti in 2:
		var C: Vector2 = towns[ti].c
		for rl in roles:
			var off: Vector2 = rl[1] * (1.0 if ti == 0 else -1.0)
			var p := C + off
			npcs.append({"base": "Idle", "id": rl[0] + str(ti), "role": rl[0], "name": names[ti][rl[0]], "race": ti, "model": models[rl[0]], "p": p, "ry": atan2(C.x - p.x, C.y - p.y)})

		var sg := 1.0 if ti == 0 else -1.0
		var folk := [["Kapı Nöbetçisi", "Knight", Vector2(-3.6, 21.0), PI, "Idle"], ["Kapı Nöbetçisi", "Knight", Vector2(3.6, 21.0), PI, "Idle"], ["Çoban Yusuf", "Rogue_Hooded", Vector2(-7.6, 2.4), 99.0, "Sit_Floor_Idle"], ["Oduncu Kerem", "Barbarian", Vector2(-3.6, 5.0), 99.0, "Sit_Floor_Idle"], ["Talimci Döne", "Rogue", Vector2(-9.6, 12.6), 99.0, "Idle"]]
		if ti == 1:
			folk = [["Oyuk Bekçisi", "Barbarian", Vector2(-3.6, 19.0), PI, "Idle"], ["Oyuk Bekçisi", "Barbarian", Vector2(3.6, 19.0), PI, "Idle"], ["Kazancı Gıdık", "Rogue_Hooded", Vector2(-7.6, 2.4), 99.0, "Sit_Floor_Idle"], ["Çırak Fıs", "Mage", Vector2(-3.6, 5.0), 99.0, "Sit_Floor_Idle"], ["Nişancı Cızbız", "Rogue", Vector2(-9.6, 12.6), 99.0, "Idle"]]
		for k in folk.size():
			var fk: Array = folk[k]
			var p: Vector2 = C + fk[2] * sg
			var ry: float = fk[3]
			if ry > 90.0:
				var to: Vector2 = fires[ti] if k < 4 else C + Vector2(-11, 16.5) * sg
				ry = atan2(to.x - p.x, to.y - p.y)
			else:
				ry = 0.0 if ti == 0 else PI
			npcs.append({"id": "koylu%d_%d" % [ti, k], "role": "koylu", "say": k, "name": fk[0], "race": ti, "model": fk[1], "p": p, "ry": ry, "base": fk[4]})

func _on_building(p: Vector2, r: float) -> bool:
	for b in buildings:
		if p.distance_to(b.p) < float(b.r) + r + .4:
			return true
	return false

static func _gate(a: float) -> bool:
	for g in [0.0, PI / 2, PI, -PI / 2, TAU]:
		if absf(wrapf(a - g, -PI, PI)) < .17:
			return true
	return false

func _bld(m: String, p: Vector2, face: Vector2, sc := BSC) -> void:
	var ry := atan2(face.x - p.x, face.y - p.y)
	var r := 2.6 * sc / BSC
	if m.contains("tavern") or m.contains("market"):
		r = 3.6 * sc / BSC
	elif m.contains("well"):
		r = 1.2
	elif m.contains("tower"):
		r = 2.2
	buildings.append({"m": m, "p": p, "ry": ry, "sc": sc, "r": r})
	circles.append([p, r])

# ---------- doğa ----------
func _gen_nature() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var tries := 0
	while trees.size() < 520 and tries < 9000:
		tries += 1
		var p := Vector2(rng.randf_range(-EDGE + 2, EDGE - 2), rng.randf_range(-EDGE + 2, EDGE - 2))
		var dens := noise.get_noise_2d(p.x * 1.7 + 400, p.y * 1.7) * .5 + .5
		var e := maxf(absf(p.x), absf(p.y))
		if e > EDGE - 16:
			dens += .35
		if rng.randf() > dens * dens * 1.6:
			continue
		if not _free(p, 3.0):
			continue
		var kind := "tree_single_A" if rng.randf() < .55 else "tree_single_B"
		trees.append([p, kind, TSC * rng.randf_range(.8, 1.25), rng.randf_range(0, TAU)])
		circles.append([p, .55])
	tries = 0
	while rocks.size() < 110 and tries < 5000:
		tries += 1
		var p := Vector2(rng.randf_range(-EDGE + 2, EDGE - 2), rng.randf_range(-EDGE + 2, EDGE - 2))
		if not _free(p, 2.0):
			continue
		var kinds := ["rock_single_A", "rock_single_B", "rock_single_C", "rock_single_D", "rock_single_E"]
		var sc := rng.randf_range(4.0, 8.0)
		rocks.append([p, kinds[rng.randi() % kinds.size()], sc, rng.randf_range(0, TAU)])
		circles.append([p, .14 * sc])

	# kamp süsleri: çevresinde kayalar ve kesik kütükler
	for c in camps:
		var pas := String(c.type) == "geyik"
		for k in (3 if pas else 6):
			var a := rng.randf() * TAU
			var p: Vector2 = c.c + Vector2.from_angle(a) * (float(c.r) + rng.randf_range(2.2, 4.0))
			if road_dist(p) < 4.0 or town_at(p, 5.0) >= 0:
				continue
			if k % 3 == 2:
				rocks.append([p, "tree_single_A_cut", 5.5, a])
				circles.append([p, .45])
			else:
				var sc := rng.randf_range(5.0, 9.5) * (1.15 if c.type == "akboru" else 1.0)
				rocks.append([p, ["rock_single_A", "rock_single_C", "rock_single_E"][k % 3], sc, a * 2.0])
				circles.append([p, .14 * sc])

## Ağaç/kaya için boş yer: yoldan, köyden, kamp merkezinden uzak
func _free(p: Vector2, m: float) -> bool:
	if road_dist(p) < 4.0 + m:
		return false
	if town_at(p, 8.0 + m) >= 0:
		return false
	for c in camps:
		if p.distance_to(c.c) < float(c.r) + 2.0:
			return false
	for s in spawn:
		if p.distance_to(s) < 10:
			return false
	return true

func _index() -> void:
	cgrid.clear()
	for i in circles.size():
		var c: Vector2 = circles[i][0]
		var k := Vector2i(floori(c.x / 8.0), floori(c.y / 8.0))
		if not cgrid.has(k):
			cgrid[k] = []
		cgrid[k].append(i)

# ---------- çarpışma ----------
## Bir dairenin (p, r) engellerden itilmiş yeni konumu
func resolve(p: Vector2, r: float, race := -1) -> Vector2:
	var k := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var lst = cgrid.get(k + Vector2i(dx, dy))
			if lst == null:
				continue
			for i in lst:
				var c: Vector2 = circles[i][0]
				var cr: float = circles[i][1] + r
				var d := p - c
				var l := d.length()
				if l < cr and l > .0001:
					p = c + d / l * cr
	for s in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		if absf(p.x - a.x) > 6 or absf(p.y - a.y) > 6:
			continue
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0, 1)
		var q := a + ab * t
		var d := p - q
		var l := d.length()
		var rr: float = float(s[2]) + r
		if l < rr and l > .0001:
			p = q + d / l * rr
	p.x = clampf(p.x, -EDGE, EDGE)
	p.y = clampf(p.y, -EDGE, EDGE)
	return p

## Kamera ile oyuncu arasında bina varsa uzaklığın ne kadarı açık (0-1)
func cam_clear(look: Vector3, off: Vector3) -> float:
	var best := 1.0
	var a := Vector2(look.x, look.z)
	var o := Vector2(off.x, off.z)
	var ln := o.length()
	if ln < .5:
		return 1.0
	for b in buildings + tents:
		var r: float = float(b.r) * 1.12 + (1.2 if String(b.m).contains("well") else .3)
		var c: Vector2 = b.p - a
		if c.length() > ln + r or c.length() < r:
			continue
		var along := c.dot(o) / ln
		if along < 0.0:
			continue
		var side := absf(c.cross(o)) / ln
		if side >= r:
			continue
		var t := (along - sqrt(r * r - side * side)) / ln
		var top: float = float(b.sc) * (1.5 if String(b.m).contains("tower") or String(b.m).contains("windmill") else 1.05)
		if t < 1.0 and look.y + off.y * t < top + h(b.p.x, b.p.y):
			best = minf(best, maxf(.28, t - .03))
	return best

## Kamera ile oyuncu arasındaki ağaçları geçici gizle
var tree_ref := {}        # ağaç sırası -> [MultiMesh, örnek, dönüşüm]
var hidden_trees := {}
func hide_trees(cam: Vector3, look: Vector3) -> void:
	var a := Vector2(look.x, look.z)
	var b := Vector2(cam.x, cam.z)
	var now := {}
	for i in tree_ref:
		var p: Vector2 = trees[i][0]
		if absf(p.x - b.x) > 14.0 or absf(p.y - b.y) > 14.0:
			continue
		if (_seg_dist(p, a, b) < .29 * float(trees[i][2]) and p.distance_to(a) > .8) or p.distance_to(b) < 3.6:
			now[i] = true
	for i in now:
		if not hidden_trees.has(i):
			var e: Array = tree_ref[i]
			e[0].set_instance_transform(e[1], (e[2] as Transform3D).scaled_local(Vector3.ONE * .001))
	for i in hidden_trees:
		if not now.has(i):
			var e: Array = tree_ref[i]
			e[0].set_instance_transform(e[1], e[2])
	hidden_trees = now

func blocked(p: Vector2, r: float) -> bool:
	return resolve(p, r).distance_to(p) > .05

## Izgara üzerinde yol bulma (ilk kullanımda kurulur)
const CELL := 1.5
var astar: AStarGrid2D
func _nav() -> void:
	astar = AStarGrid2D.new()
	var n := int(EDGE / CELL)
	astar.region = Rect2i(-n, -n, n * 2 + 1, n * 2 + 1)
	astar.cell_size = Vector2(CELL, CELL)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for c in circles:
		_solid(c[0], float(c[1]) + .5)
	for s in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var k := int(a.distance_to(b) / .7) + 1
		for i in k + 1:
			_solid(a.lerp(b, float(i) / k), float(s[2]) + .5)

func _solid(p: Vector2, r: float) -> void:
	var c0 := Vector2i(((p - Vector2(r, r)) / CELL).floor())
	var c1 := Vector2i(((p + Vector2(r, r)) / CELL).ceil())
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			if (Vector2(x, y) * CELL).distance_to(p) < r and astar.is_in_boundsv(Vector2i(x, y)):
				astar.set_point_solid(Vector2i(x, y))

func _open_cell(p: Vector2) -> Vector2i:
	var c := Vector2i((p / CELL).round())
	for r in 7:
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var q := c + Vector2i(dx, dy)
				if astar.is_in_boundsv(q) and not astar.is_point_solid(q):
					return q
	return c

func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	if astar == null:
		_nav()
	var ids := astar.get_id_path(_open_cell(from), _open_cell(to))
	var out := PackedVector2Array()
	for i in ids.size():
		if i == 0 and ids.size() > 1:
			continue
		out.append(Vector2(ids[i]) * CELL)
	return out

# ---------- düğümleri kur ----------
func build(parent: Node3D, quality_high: bool) -> void:
	parent.add_child(_ground_mesh())
	for b in buildings:
		var n := _inst("res://assets/buildings/" + b.m + ".gltf")
		if n == null:
			continue
		n.position = pos3(b.p)
		n.rotation.y = b.ry
		n.scale = Vector3.ONE * float(b.sc)
		parent.add_child(n)
	for pr in props:
		var n := _inst("res://assets/" + ("buildings/" if String(pr.m).begins_with("neutral") else "") + pr.m + ".gltf")
		if n == null:
			continue
		n.position = pos3(pr.p)
		n.rotation.y = pr.ry
		n.scale = Vector3.ONE * float(pr.sc)
		parent.add_child(n)
	_multimesh(parent, trees, "nature", quality_high)
	_multimesh(parent, rocks, "nature", quality_high)
	for f in fires:
		_fire(parent, f)
	_grass(parent, 5200)
	_mountains(parent)

func _inst(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		push_warning("model yok: " + path)
		return null
	var ps: PackedScene = load(path)
	return ps.instantiate() as Node3D

func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := _first_mesh(c)
		if m != null:
			return m
	return null

## Ağaç ve kayaları türe göre MultiMesh ile çiz (telefonda hafif)
func _multimesh(parent: Node3D, list: Array, dir: String, shadows: bool) -> void:
	var by := {}
	# 65 m'lik parçalar: kamera dışındaki parça hiç çizilmez
	var ord := {}
	if list == trees:
		for i in list.size():
			ord[list[i][0]] = i
	for e in list:
		var ck := "%s|%d|%d" % [e[1], floori(e[0].x / 65.0), floori(e[0].y / 65.0)]
		if not by.has(ck):
			by[ck] = []
		by[ck].append(e)
	for ck in by:
		var kind: String = ck.get_slice("|", 0)
		var arr: Array = by[ck]
		var src := _inst("res://assets/" + dir + "/" + kind + ".gltf")
		if src == null:
			continue
		var mi := _first_mesh(src)
		if mi == null:
			src.free()
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mi.mesh
		mm.instance_count = arr.size()
		for i in arr.size():
			var e: Array = arr[i]
			var p: Vector2 = e[0]
			var b := Basis(Vector3.UP, e[3]).scaled(Vector3.ONE * float(e[2]))
			var tf := Transform3D(b, pos3(p, -.05))
			mm.set_instance_transform(i, tf)
			if ord.has(p):
				tree_ref[ord[p]] = [mm, i, tf]
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.get_surface_override_material(0) != null:
			mmi.material_override = mi.get_surface_override_material(0)
		parent.add_child(mmi)
		src.free()

## Köy ateşi: çapraz odunlar, taş halka, alev parçacıkları
func _fire(parent: Node3D, p: Vector2) -> void:
	var n := Node3D.new()
	n.position = pos3(p)
	parent.add_child(n)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(.3, .19, .11)
	wood.roughness = 1.0
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(.5, .5, .53)
	stone.roughness = 1.0
	var log_m := CylinderMesh.new()
	log_m.top_radius = .09
	log_m.bottom_radius = .11
	log_m.height = 1.3
	log_m.radial_segments = 6
	log_m.rings = 0
	for k in 4:
		var l := MeshInstance3D.new()
		l.mesh = log_m
		l.material_override = wood
		l.rotation = Vector3(deg_to_rad(62), k * PI / 2.0 + .3, 0)
		l.position = Vector3(sin(k * PI / 2.0 + .3), 0, cos(k * PI / 2.0 + .3)) * .3 + Vector3(0, .28, 0)
		n.add_child(l)
	var st_m := SphereMesh.new()
	st_m.radius = .2
	st_m.height = .3
	st_m.radial_segments = 6
	st_m.rings = 3
	for k in 9:
		var s := MeshInstance3D.new()
		s.mesh = st_m
		s.material_override = stone
		s.position = Vector3(cos(k * TAU / 9.0), .06, sin(k * TAU / 9.0)) * .85
		n.add_child(s)
	var ps := CPUParticles3D.new()
	ps.amount = 22
	ps.lifetime = .8
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	ps.emission_sphere_radius = .25
	ps.direction = Vector3.UP
	ps.spread = 8.0
	ps.initial_velocity_min = 1.0
	ps.initial_velocity_max = 2.0
	ps.gravity = Vector3.ZERO
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1))
	cv.add_point(Vector2(1, .05))
	ps.scale_amount_curve = cv
	ps.scale_amount_min = .7
	ps.scale_amount_max = 1.2
	var gr := Gradient.new()
	gr.set_color(0, Color(1, .85, .35))
	gr.set_color(1, Color(.9, .2, .05))
	ps.color_ramp = gr
	var fm := SphereMesh.new()
	fm.radius = .2
	fm.height = .46
	fm.radial_segments = 6
	fm.rings = 3
	ps.mesh = fm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	ps.material_override = m
	ps.position.y = .3
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ps)

## Harita kenarındaki dağ halkası
func _mountains(parent: Node3D) -> void:
	var kinds := ["mountain_A_grass_trees", "mountain_B_grass_trees", "mountain_C_grass_trees", "mountain_A_grass", "mountain_B_grass"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var step := 20.0
	var x := -HALF
	while x <= HALF:
		for side in 4:
			var p: Vector2
			match side:
				0: p = Vector2(x, -HALF + 6)
				1: p = Vector2(x, HALF - 6)
				2: p = Vector2(-HALF + 6, x)
				_: p = Vector2(HALF - 6, x)
			var n := _inst("res://assets/nature/" + kinds[rng.randi() % kinds.size()] + ".gltf")
			if n == null:
				continue
			n.position = Vector3(p.x, h(p.x, p.y) - 3.0, p.y)
			n.rotation.y = rng.randf_range(0, TAU)
			n.scale = Vector3.ONE * rng.randf_range(13.0, 17.0)
			parent.add_child(n)
		x += step

func _ground_mesh() -> MeshInstance3D:
	var step := 2.0
	var n := int(HALF * 2 / step)
	var w := n + 1
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var us := PackedVector2Array()
	vs.resize(w * w)
	ns.resize(w * w)
	cs.resize(w * w)
	us.resize(w * w)
	for j in w:
		for i in w:
			var x := -HALF + i * step
			var z := -HALF + j * step
			var k := j * w + i
			vs[k] = Vector3(x, h(x, z), z)
			us[k] = Vector2(x, z) / 5.0
			# uyumluluk çizicisi köşe rengini doğrusal bekler
			cs[k] = ground_col(x, z).srgb_to_linear()
	for j in w:
		for i in w:
			var l := vs[j * w + maxi(0, i - 1)].y
			var r := vs[j * w + mini(n, i + 1)].y
			var u := vs[maxi(0, j - 1) * w + i].y
			var d := vs[mini(n, j + 1) * w + i].y
			ns[j * w + i] = Vector3(l - r, step * 2.0, u - d).normalized()
	var ix := PackedInt32Array()
	ix.resize(n * n * 6)
	var q := 0
	for j in n:
		for i in n:
			var a := j * w + i
			for v in [a, a + 1, a + w, a + 1, a + w + 1, a + w]:
				ix[q] = v
				q += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = us
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	var tx: Texture2D = load("res://assets/tex/ground.png")
	if tx:
		var im := tx.get_image()
		if im.is_compressed():
			im.decompress()
		im.generate_mipmaps()
		m.albedo_texture = ImageTexture.create_from_image(im)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = m
	mi.name = "Ground"
	return mi

## Çimen öbekleri ve kır çiçekleri (tek çizim çağrısı)
func _grass(parent: Node3D, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for kind in 2:
		var mesh := ArrayMesh.new()
		var vs := PackedVector3Array()
		var ns := PackedVector3Array()
		var cs := PackedColorArray()
		if kind == 0:
			for b in 5:
				var a := b * 1.3
				var o := Vector3(cos(a), 0, sin(a)) * .12
				var side := Vector3(-sin(a), 0, cos(a)) * .035
				var tip := o * 2.6 + Vector3(0, .34 + .05 * (b % 3), 0)
				for v in [[o - side, .72], [o + side, .72], [tip, 1.25]]:
					vs.append(v[0])
					ns.append(Vector3.UP)
					cs.append(Color(v[1], v[1], v[1]))
		else:
			for b in 5:
				var a := b * TAU / 5.0
				var c0 := Vector3(0, .3, 0)
				var p1 := c0 + Vector3(cos(a - .5), .25, sin(a - .5)) * .1
				var p2 := c0 + Vector3(cos(a + .5), .25, sin(a + .5)) * .1
				for v in [c0, p1, p2]:
					vs.append(v)
					ns.append(Vector3.UP)
					cs.append(Color(1, 1, 1))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_COLOR] = cs
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var pts := []
		var want := count if kind == 0 else int(count / 7.0)
		var tries := 0
		while pts.size() < want and tries < want * 6:
			tries += 1
			var p := Vector2(rng.randf_range(-EDGE, EDGE), rng.randf_range(-EDGE, EDGE))
			if noise.get_noise_2d(p.x * 3.0, p.y * 3.0 + 90) < (-.12 if kind == 0 else .1):
				continue
			if town_at(p, -1.0) >= 0 or road_dist(p) < 3.2:
				continue
			pts.append(p)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = pts.size()
		var fl := [Color(1, .92, .45), Color(1, 1, 1), Color(.95, .5, .55), Color(.65, .6, 1)]
		for i in pts.size():
			var p: Vector2 = pts[i]
			var sc := rng.randf_range(.8, 1.5)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), pos3(p, -.02)))
			var c := ground_col(p.x, p.y) if kind == 0 else (fl[int(p.x * .13 + p.y * .07 + 400) % 4] as Color)
			mm.set_instance_color(i, c.srgb_to_linear() * (rng.randf_range(.85, 1.1) if kind == 0 else 1.0))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Grass" + str(kind)
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		m.metallic_specular = 0.0
		mmi.material_override = m
		parent.add_child(mmi)

## Küçük harita için üstten renkli görüntü
func map_image(px: int) -> Image:
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	for j in px:
		for i in px:
			var x := -HALF + (i + .5) * HALF * 2 / px
			var z := -HALF + (j + .5) * HALF * 2 / px
			var c := ground_col(x, z)
			var hh := h(x, z)
			c = c.darkened(clampf(-hh * .03, -.1, .2))
			img.set_pixel(i, j, c)
	for t in trees:
		var q: Vector2 = (t[0] + Vector2(HALF, HALF)) * px / (HALF * 2)
		var x0 := int(q.x)
		var y0 := int(q.y)
		if x0 >= 0 and y0 >= 0 and x0 < px and y0 < px:
			img.set_pixel(x0, y0, Color(.2, .4, .2))
	for b in buildings:
		var q: Vector2 = (b.p + Vector2(HALF, HALF)) * px / (HALF * 2)
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				var xx := int(q.x) + dx
				var yy := int(q.y) + dy
				if xx >= 0 and yy >= 0 and xx < px and yy < px:
					img.set_pixel(xx, yy, Color(.75, .45, .32))
	return img
