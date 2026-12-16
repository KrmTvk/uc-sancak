class_name World
extends RefCounted
## Sabit tohumla üretilen dünya: göller, lav, damarlar, ağaçlar, yükseklik.
## Aynı tohum her makinede aynı dünyayı verir; sunucu ile istemci aynı haritayı görür.

const W := DB.W
const CX := DB.CX
const CY := DB.CY
const TOWN_R := DB.TOWN_R
const ROADS := [0.0, PI / 2.0, PI, PI * 1.5]
const HG := 161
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
## Ev çizimlerinin yerdeki izi (yarım genişlik, yarım derinlik) piksel
const HOUSE_FOOT := [[98, 34], [70, 30], [58, 28]]
var houses := []
var npcs := [
	{"id": "demirci", "name": "Demirci Ural", "x": CX - 130, "y": CY + 40},
	{"id": "aktar", "name": "Aktar Selvi", "x": CX + 130, "y": CY + 40},
	{"id": "pazar", "name": "Pazarcı Kerem", "x": CX - 30, "y": CY + 200},
	{"id": "aga", "name": "Ağa Bora", "x": CX - 70, "y": CY - 175},
	{"id": "kule", "name": "Kule Bekçisi Tamay", "x": CX - 455, "y": CY + 540},
]
var pole := {"x": CX, "y": CY - 40}
var warp := {"x": CX + 40, "y": CY - 1150}
var dg := {"x": W + 900, "y": CY, "h": 440.0}

var _seed := 7

func _sr() -> float:
	_seed = (_seed * 16807) % 2147483647
	return float(_seed) / 2147483647.0

func _init() -> void:
	for i in HOUSE_SPEC.size():
		var s: Array = HOUSE_SPEC[i]
		var a := deg_to_rad(s[0])
		var r := 320.0
		var f: Array = HOUSE_FOOT[s[1]]
		# fa = PI/2: hw yatay (x), hd dikey (y) yarım ölçü
		houses.append({"x": CX + cos(a) * r, "y": CY + sin(a) * r, "fa": PI / 2, "hw": float(f[0]), "hd": float(f[1]), "v": int(s[1])})
	_gen_lava()
	_gen_deco()
	_gen_height()

# ---------- sorgular ----------
func tier_at(x: float, y: float) -> int:
	var d := U.hyp(x - CX, y - CY) + U.nz(x, y) * 110.0
	return 0 if d < 850 else (1 if d < 1350 else (2 if d < 1950 else 3))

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
	return U.hyp(x - CX, y - CY) < TOWN_R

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
	while lava.size() < 32 and k < 5000:
		k += 1
		var x := _sr() * W
		var y := _sr() * W
		var r := 40 + _sr() * 60
		if x < 150 or y < 150 or x > W - 150 or y > W - 150 or tier_at(x, y) < 3 or near_road(x, y, 100):
			continue
		var bad := false
		for l in lava:
			if U.hyp(l.x - x, l.y - y) < l.r + r + 90:
				bad = true
				break
		if not bad:
			lava.append({"x": x, "y": y, "r": r})
	k = 0
	while lakes.size() < 7 and k < 4000:
		k += 1
		var x := _sr() * W
		var y := _sr() * W
		var r := 90 + _sr() * 60
		var t := tier_at(x, y)
		if t > 1 or x < 300 or y < 300 or x > W - 300 or y > W - 300 or U.hyp(x - CX, y - CY) < TOWN_R + 260 or near_road(x, y, r + 90):
			continue
		var bad := false
		for l in lakes:
			if U.hyp(l.x - x, l.y - y) < l.r + r + 250:
				bad = true
				break
		if not bad:
			lakes.append({"x": x, "y": y, "r": r})
	k = 0
	while veins.size() < 70 and k < 6000:
		k += 1
		var x := _sr() * W
		var y := _sr() * W
		var t := tier_at(x, y)
		if x < 200 or y < 200 or x > W - 200 or y > W - 200 or U.hyp(x - CX, y - CY) < TOWN_R + 250 or near_road(x, y, 60) or in_lava(x, y, 60) or in_lake(x, y, 80):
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
	while trees.size() < 950 and k < 16000:
		k += 1
		var x := _sr() * W
		var y := _sr() * W
		var r := U.hyp(x - CX, y - CY)
		if r < TOWN_R + 110 or near_road(x, y, 60) or x < 40 or y < 40 or x > W - 40 or y > W - 40:
			continue
		var t := tier_at(x, y)
		if (t == 1 and _sr() < .45) or (t == 3 and (_sr() < .6 or in_lava(x, y, 40))) or in_lake(x, y, 40):
			continue
		trees.append({"x": x, "y": y, "t": t, "s": .8 + _sr() * .5, "v": _sr()})
	for i in 380:
		var side := i % 4
		var u := _sr() * W
		var o := _sr() * 90
		var x: float = u if side == 0 else (W - o if side == 1 else (u if side == 2 else o))
		var y: float = o if side == 0 else (u if side == 1 else (W - o if side == 2 else u))
		trees.append({"x": x, "y": y, "t": tier_at(x, y), "s": 1 + _sr() * .5, "v": _sr()})
	for i in 330:
		var x := _sr() * W
		var y := _sr() * W
		if U.hyp(x - CX, y - CY) < TOWN_R + 60 or near_road(x, y, 40) or in_lava(x, y, 30):
			continue
		rocks.append({"x": x, "y": y, "s": .6 + _sr() * .9, "v": _sr(), "t": tier_at(x, y)})
	for i in 1500:
		var x := _sr() * W
		var y := _sr() * W
		if U.hyp(x - CX, y - CY) < TOWN_R + 30 or near_road(x, y, 30) or in_lake(x, y, 10) or in_lava(x, y, 10):
			continue
		deco.append({"x": x, "y": y, "t": tier_at(x, y), "k": _sr(), "v": _sr()})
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
