class_name World
extends RefCounted
## Sabit tohumla üretilen dünya: göller, lav, damarlar, ağaçlar, yükseklik.
## Aynı tohum her makinede aynı dünyayı verir; sunucu ile istemci aynı haritayı görür.

const W := DB.W
const CX := DB.CX
const CY := DB.CY
const TOWN_R := DB.TOWN_R
const ROADS := [0.0, PI / 2.0, PI, PI * 1.5]
const HG := 241
const HS := W / (HG - 1)

var lava: Array = []
var lakes: Array = []
var veins: Array = []
var trees: Array = []
var rocks: Array = []
var deco: Array = []
var pali: Array = []
var torches: Array = []
var hgt := PackedFloat32Array()

## Köy evleri: [açı (derece), ev çizimi (0 büyük taş ev, 1 tuğla ev, 2 ahşap ev)]
const HOUSE_SPEC := [[27, 1], [63, 2], [117, 0], [153, 2], [207, 1], [243, 0], [297, 2], [333, 1]]
## Kara Oba otağlarının açıları
const YURT_SPEC := [22, 46, 70, 110, 134, 158, 202, 226, 250, 290, 314, 338]
## Ak Yurt'un dış halkasındaki ek evler (köy 7.4'te genişledi)
const HOUSE_SPEC2 := [[45, 2], [135, 1], [225, 2], [315, 1]]
## Ev çizimlerinin yerdeki izi (yarım genişlik, yarım derinlik) piksel; 3 = otağ
const HOUSE_FOOT := [[98, 34], [70, 30], [58, 28], [44, 22]]
## Ongun taşları: [x farkı, y farkı (köy merkezine göre), başlangıç sahibi ırk]
const ONGUN_SPEC := [[1080, 960, 1], [-1080, 960, 1], [1050, -1050, 0], [-1050, -1050, 0], [2175, 375, 0], [-2175, 375, 1]]
const ONGUN_NAMES := ["Doğu Yarı", "Batı Yarı", "Kuzey Yel", "Kuzey Kaya", "Gün Doğusu", "Gün Batısı"]
var towns := []
var onguns := []
var houses := []
var npcs := [
	{"id": "demirci", "name": "Demirci Ural", "x": CX - 170, "y": CY + 50, "r": 0},
	{"id": "aktar", "name": "Aktar Selvi", "x": CX + 170, "y": CY + 50, "r": 0},
	{"id": "pazar", "name": "Pazarcı Kerem", "x": CX - 40, "y": CY + 250, "r": 0},
	{"id": "aga", "name": "Ağa Bora", "x": CX - 90, "y": CY - 210, "r": 0},
	{"id": "kule", "name": "Kule Bekçisi Tamay", "x": CX - 455, "y": CY + 540, "r": 0},
	{"id": "arena", "name": "Arena Ustası Bars", "sheet": "akinci_bm", "x": CX + 150, "y": CY - 190, "r": 0},
]
var pole := {"x": CX, "y": CY - 40}
## Işınlanma anıtları (her köyde bir) ve ırka göre bölge ışınlanma noktaları
var anit := []
## Ağaçlar için ızgara: çarpışma denetimi yalnız yakındaki hücrelere bakar
var tgrid := {}
var wps := [[], []]
var warp := {"x": CX + 60, "y": CY - 1725}
var dg := {"x": W + 900, "y": CY, "h": 440.0}

var _seed := 7

func _sr() -> float:
	_seed = (_seed * 16807) % 2147483647
	return float(_seed) / 2147483647.0

func _init() -> void:
	var ox := CX - road_off(DB.OBA_D)
	var oy := CY + DB.OBA_D
	towns = [{"x": CX, "y": CY, "r": TOWN_R, "race": 0, "name": "Ak Yurt"}, {"x": ox, "y": oy, "r": DB.OBA_R, "race": 1, "name": DB.RACES[1].town}]
	for i in ONGUN_SPEC.size():
		var o: Array = ONGUN_SPEC[i]
		onguns.append({"id": i, "x": CX + float(o[0]), "y": CY + float(o[1]), "own0": int(o[2]), "name": ONGUN_NAMES[i]})
	for a in YURT_SPEC:
		var r := deg_to_rad(a)
		var f: Array = HOUSE_FOOT[3]
		houses.append({"x": ox + cos(r) * 300, "y": oy + sin(r) * 280, "fa": PI / 2, "hw": float(f[0]), "hd": float(f[1]), "v": 3})
	npcs.append_array([
		{"id": "demirci", "name": "Demirci Gürbüz", "x": ox - 110, "y": oy + 20, "r": 1},
		{"id": "aktar", "name": "Aktar Zıpzıp", "x": ox + 110, "y": oy + 20, "r": 1},
		{"id": "pazar", "name": "Pazarcı Çıtır", "x": ox - 30, "y": oy + 125, "r": 1},
		{"id": "aga", "name": "Gob Beyi Hırlak", "x": ox - 60, "y": oy - 115, "r": 1},
		{"id": "kule", "name": "Kule Bekçisi Sivri", "x": ox + 70, "y": oy - 120, "r": 1},
		{"id": "arena", "name": "Arena Ustası Kıtkıt", "sheet": "akinci_gm", "x": ox - 90, "y": oy + 120, "r": 1},
	])
	# dolaşan köylüler (konuşur, dükkânı yoktur)
	npcs.append_array([
		{"id": "v1", "name": "Avcı Tekin", "sheet": "yayci_bm", "amb": true, "x": CX + 260, "y": CY + 170, "r": 0},
		{"id": "v2", "name": "Ebe Ana", "sheet": "simya_bf", "amb": true, "x": CX - 230, "y": CY - 120, "r": 0},
		{"id": "v3", "name": "Bekçi Aybüke", "sheet": "akinci_bf", "amb": true, "x": CX + 120, "y": CY - 250, "r": 0},
		{"id": "v4", "name": "Ozan Dede", "sheet": "simya_bm", "amb": true, "x": CX + 60, "y": CY + 120, "r": 0},
		{"id": "v5", "name": "Tuzakçı Fıs", "sheet": "yayci_gm", "amb": true, "x": ox + 150, "y": oy + 110, "r": 1},
		{"id": "v6", "name": "Kocakarı Gubi", "sheet": "simya_gf", "amb": true, "x": ox - 150, "y": oy - 40, "r": 1},
		{"id": "v7", "name": "Nöbetçi Kıtır", "sheet": "akinci_gm", "amb": true, "x": ox + 20, "y": oy - 180, "r": 1},
	])
	for n in npcs:
		n["hx"] = n.x
		n["hy"] = n.y
	for i in HOUSE_SPEC.size():
		var s: Array = HOUSE_SPEC[i]
		var a := deg_to_rad(s[0])
		var r := 520.0
		var f: Array = HOUSE_FOOT[s[1]]
		# fa = PI/2: hw yatay (x), hd dikey (y) yarım ölçü
		houses.append({"x": CX + cos(a) * r, "y": CY + sin(a) * r, "fa": PI / 2, "hw": float(f[0]), "hd": float(f[1]), "v": int(s[1])})
	for s in HOUSE_SPEC2:
		var a2 := deg_to_rad(s[0])
		var f2: Array = HOUSE_FOOT[s[1]]
		houses.append({"x": CX + cos(a2) * 625, "y": CY + sin(a2) * 610, "fa": PI / 2, "hw": float(f2[0]), "hd": float(f2[1]), "v": int(s[1])})
	_gen_lava()
	_gen_deco()
	_gen_height()
	anit = [{"x": CX - 150, "y": CY - 100, "race": 0}, {"x": ox, "y": oy - 215, "race": 1}]
	for r in 2:
		wps[r] = _gen_wps(towns[r].x, towns[r].y)
	for tr in trees:
		var key := Vector2i(int(tr.x / 100), int(tr.y / 100))
		if not tgrid.has(key):
			tgrid[key] = []
		tgrid[key].append(tr)

## Her bölge için köyden ilk uygun nokta: gölde, lavda, köyde değil, kenara yakın değil
func _gen_wps(hx: float, hy: float) -> Array:
	var out := []
	for t in 5:
		var best = null
		var d := 300.0
		while best == null and d < W:
			for k in 24:
				var a: float = -PI / 2 + k * TAU / 24 * (1 if k % 2 == 0 else -1)
				var x: float = hx + cos(a) * d
				var y: float = hy + sin(a) * d
				if x < 260 or y < 260 or x > W - 260 or y > W - 260:
					continue
				if tier_at(x, y) != t or near_town(x, y, 260) or in_lake(x, y, 90) or in_lava(x, y, 90) or near_ongun(x, y, 160):
					continue
				# bölgenin biraz içine gir: komşu noktalar da aynı bölgede olsun
				if tier_at(x + 120, y) != t or tier_at(x - 120, y) != t or tier_at(x, y + 120) != t or tier_at(x, y - 120) != t:
					continue
				best = {"x": x, "y": y, "t": t}
				break
			d += 60.0
		out.append(best if best != null else {"x": hx, "y": hy + 400, "t": t})
	return out

# ---------- sorgular ----------
## En yakın köye uzaklık (bölgeler köylerden dışarı doğru zorlaşır)
func town_dist(x: float, y: float) -> float:
	var d := U.hyp(x - CX, y - CY)
	if towns.size() > 1:
		d = minf(d, U.hyp(x - towns[1].x, y - towns[1].y))
	return d

func tier_at(x: float, y: float) -> int:
	var d := town_dist(x, y) + U.nz(x, y) * 165.0
	return 0 if d < 1275 else (1 if d < 2025 else (2 if d < 2925 else (3 if d < 3600 else 4)))

## Bir köyün içinde mi (köyün sırası, yoksa -1)
func town_at(x: float, y: float, m := 0.0) -> int:
	for i in towns.size():
		var t: Dictionary = towns[i]
		if U.hyp(x - t.x, y - t.y) < t.r + m:
			return i
	return -1

func near_town(x: float, y: float, m: float) -> bool:
	return town_at(x, y, m) >= 0

func near_ongun(x: float, y: float, m: float) -> bool:
	for o in onguns:
		if U.hyp(x - o.x, y - o.y) < m:
			return true
	return false

func home(race: int) -> Dictionary:
	var t: Dictionary = towns[clampi(race, 0, towns.size() - 1)]
	return {"x": t.x, "y": t.y + 90}

static func road_off(t: float) -> float:
	return sin(t * .004) * 70.0 + sin(t * .011) * 22.0

func near_road(x: float, y: float, w: float) -> bool:
	var dx := x - CX
	var dy := y - CY
	for a in ROADS:
		var c := cos(a)
		var s := sin(a)
		var t := dx * c + dy * s
		var p := -dx * s + dy * c
		if t > 0 and absf(p - road_off(t)) < w:
			return true
	return false

func road_dist(x: float, y: float) -> float:
	var m := 1e9
	var dx := x - CX
	var dy := y - CY
	for a in ROADS:
		var c := cos(a)
		var s := sin(a)
		var t := dx * c + dy * s
		var p := -dx * s + dy * c
		if t > TOWN_R - 80:
			m = minf(m, absf(p - road_off(t)))
	return m

func in_lava(x: float, y: float, m := 0.0) -> bool:
	for l in lava:
		if U.hyp(l.x - x, l.y - y) < l.r + m:
			return true
	return false

func in_lake(x: float, y: float, m := 0.0) -> bool:
	for l in lakes:
		if U.hyp(l.x - x, l.y - y) < l.r + m:
			return true
	return false

func in_town(x: float, y: float) -> bool:
	return town_at(x, y) >= 0

func is_gate_angle(a: float) -> bool:
	for g in ROADS:
		if U.ang_diff(a, g) < .17:
			return true
	return false

## Arazi yüksekliği (mantık birimi).
func h_at(x: float, y: float) -> float:
	if x > W + 50:
		return 0.0
	var fx := clampf(x / HS, 0, HG - 1.001)
	var fy := clampf(y / HS, 0, HG - 1.001)
	var i := int(fx)
	var j := int(fy)
	var u := fx - i
	var v := fy - j
	var a := hgt[j * HG + i]
	var b := hgt[j * HG + i + 1]
	var c := hgt[(j + 1) * HG + i]
	var d := hgt[(j + 1) * HG + i + 1]
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v

# ---------- üretim ----------
func _gen_lava() -> void:
	_seed = 99
	var k := 0
	while lava.size() < 60 and k < 9000:
		k += 1
		var x := _sr() * W
		var y := _sr() * W
		var r := 40 + _sr() * 60
		if x < 150 or y < 150 or x > W - 150 or y > W - 150 or tier_at(x, y) != 3 or near_road(x, y, 100):
			continue
		var bad := false
		for l in lava:
			if U.hyp(l.x - x, l.y - y) < l.r + r + 90:
				bad = true
				break
		if not bad:
			lava.append({"x": x, "y": y, "r": r})
	k = 0
	while lakes.size() < 12 and k < 8000:
		k += 1
		var x := _sr() * W
		var y := _sr() * W
		var r := 90 + _sr() * 60
		var t := mini(3, tier_at(x, y))
		if t > 1 or x < 300 or y < 300 or x > W - 300 or y > W - 300 or near_town(x, y, 260) or near_road(x, y, r + 90) or near_ongun(x, y, r + 140):
			continue
		var bad := false
		for l in lakes:
			if U.hyp(l.x - x, l.y - y) < l.r + r + 250:
				bad = true
				break
		if not bad:
			lakes.append({"x": x, "y": y, "r": r})
	k = 0
	while veins.size() < 140 and k < 12000:
		k += 1
		var x := _sr() * W
		var y := _sr() * W
		var t := mini(3, tier_at(x, y))
		if x < 200 or y < 200 or x > W - 200 or y > W - 200 or near_town(x, y, 250) or near_road(x, y, 60) or in_lava(x, y, 60) or in_lake(x, y, 80) or near_ongun(x, y, 160):
			continue
		if t == 0 and _sr() < .6:
			continue
		var kind := "demir"
		if t == 1:
			kind = "demir" if _sr() < .6 else "gumus"
		elif t == 2:
			kind = "gumus" if _sr() < .6 else "altin"
		elif t == 3:
			kind = "altin"
		veins.append({"x": x, "y": y, "t": t, "k": kind, "cd": 0.0, "id": veins.size()})

func _gen_deco() -> void:
	_seed = 7
	var k := 0
	while trees.size() < 1900 and k < 36000:
		k += 1
		var x := _sr() * W
		var y := _sr() * W
		if near_town(x, y, 110) or near_road(x, y, 60) or near_ongun(x, y, 130) or x < 40 or y < 40 or x > W - 40 or y > W - 40:
			continue
		var t := mini(3, tier_at(x, y))
		if (t == 1 and _sr() < .45) or (t == 3 and (_sr() < .6 or in_lava(x, y, 40))) or in_lake(x, y, 40):
			continue
		trees.append({"x": x, "y": y, "t": t, "s": .8 + _sr() * .5, "v": _sr(), "ice": tier_at(x, y) == 4})
	for i in 570:
		var side := i % 4
		var u := _sr() * W
		var o := _sr() * 90
		var x: float = u if side == 0 else (W - o if side == 1 else (u if side == 2 else o))
		var y: float = o if side == 0 else (u if side == 1 else (W - o if side == 2 else u))
		trees.append({"x": x, "y": y, "t": mini(3, tier_at(x, y)), "s": 1 + _sr() * .5, "v": _sr(), "ice": tier_at(x, y) == 4})
	for i in 700:
		var x := _sr() * W
		var y := _sr() * W
		if near_town(x, y, 60) or near_road(x, y, 40) or in_lava(x, y, 30) or near_ongun(x, y, 90):
			continue
		rocks.append({"x": x, "y": y, "s": .6 + _sr() * .9, "v": _sr(), "t": mini(3, tier_at(x, y)), "ice": tier_at(x, y) == 4})
	for i in 3200:
		var x := _sr() * W
		var y := _sr() * W
		if near_town(x, y, 30) or near_road(x, y, 30) or in_lake(x, y, 10) or in_lava(x, y, 10):
			continue
		deco.append({"x": x, "y": y, "t": mini(3, tier_at(x, y)), "k": _sr(), "v": _sr(), "ice": tier_at(x, y) == 4})
	var a := 0.0
	while a < TAU:
		if not is_gate_angle(a):
			pali.append({"x": CX + cos(a) * TOWN_R, "y": CY + sin(a) * TOWN_R, "a": a})
		a += 52.0 / TOWN_R
	for g in ROADS:
		for s in [-1, 1]:
			var b: float = g + s * .22
			torches.append({"x": CX + cos(b) * (TOWN_R - 22), "y": CY + sin(b) * (TOWN_R - 22)})
	torches.append({"x": CX - 60, "y": CY - 30})
	torches.append({"x": CX + 60, "y": CY - 30})
	var ob: Dictionary = towns[1]
	for g in ROADS:
		for s in [-1, 1]:
			var b: float = g + s * .26
			torches.append({"x": ob.x + cos(b) * (ob.r - 22), "y": ob.y + sin(b) * (ob.r - 22)})

func _gen_height() -> void:
	hgt.resize(HG * HG)
	for j in HG:
		for i in HG:
			var x := i * HS
			var y := j * HS
			var r := U.hyp(x - CX, y - CY)
			var h := (U.nz(x * 1.7, y * 1.7) * .6 + U.nz(x * 4.1 + 300, y * 3.7) * .4) * 70 + 28
			var m := U.sstep(TOWN_R + 100, TOWN_R + 420, r) * U.sstep(40, 190, road_dist(x, y))
			for l in lava:
				var d := U.hyp(x - l.x, y - l.y)
				if d < l.r + 170:
					m *= U.sstep(l.r * .7, l.r + 170, d)
			for l in lakes:
				var d := U.hyp(x - l.x, y - l.y)
				if d < l.r + 200:
					m *= U.sstep(l.r + 10, l.r + 200, d)
			var dw := U.hyp(x - warp.x, y - warp.y)
			if dw < 420:
				m *= U.sstep(170, 420, dw)
			var e := maxf(absf(x - CX), absf(y - CY))
			hgt[j * HG + i] = h * m + U.sstep(W / 2 - 460, W / 2, e) * (420 + U.nz(x * 3, y * 3) * 120)
