class_name World
extends RefCounted
## Sabit tohumla üretilen dünya: göller, lav, damarlar, ağaçlar, yükseklik.
## Aynı tohum her makinede aynı dünyayı verir; sunucu ile istemci aynı haritayı görür.

const W := DB.W
## Ak Yurt'un merkezi (köy içi yerler buna göre); dünyanın merkezi CX, CY
const AX := DB.AX
const AY := DB.AY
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
## Köy ve Savaş Meydanı süsleri: çizim de çarpışma da buradan okunur.
## k: çizim adı, t: köy sırası (-2 = Savaş Meydanı), r: katı yarıçap (0 = üstünden geçilir),
## oy: ayak izi merkezinin y kayması, s: yerleşimde boş bırakılacak yarıçap
var props: Array = []
## Köy pazar yerleri: her köyde tezgâh kurulabilecek noktalar (masa ortası; satıcı 22 px arkasında durur)
var stall_spots := [[], []]
## 7.8 Yaratık kampları ("slot"): haritanın belli yerlerinde küme küme canavar. Öldürülen canavar
## bir süre sonra aynı kampta yeniden doğar. Köylerden uzaklaştıkça kampların seviyesi adım adım artar.
## {id, x, y, t (bölge), type, lv, n (canavar sayısı), r (yayılma), resp (yeniden doğma sn)}
var slots: Array = []
var sgrid := {}
## Sonradan kurulan katı şeyler (açık tezgâhlar): [{x, y, r}]
var dyn: Array = []
const PROP_R := {"fountain": [32, -14], "well": [30, -14], "sign": [6, -2], "anvil": [13, -4], "barrel": [12, -6], "barrels": [22, -10],
	"crates": [28, -8], "crate": [11, -6], "lamp": [6, -2], "flagpole": [6, -2], "seal1": [26, -10], "seal3": [26, -10],
	"rock_g_small": [10, -4], "fire0": [16, -6], "tent": [46, -20]}
const PROP_SOFT := {"bush": 14, "rose": 13, "mush": 8, "fern": 20, "swords": 16}

## Köy evleri: [açı (derece), ev çizimi (0 büyük taş ev, 1 tuğla ev, 2 ahşap ev)]
const HOUSE_SPEC := [[27, 1], [63, 2], [117, 0], [153, 2], [207, 1], [243, 0], [297, 2], [333, 1]]
## Kızıl Oyuk otağlarının açıları
const YURT_SPEC := [22, 46, 70, 110, 134, 158, 202, 226, 250, 290, 314, 338]
## Ak Yurt'un dış halkasındaki ek evler (köy 7.4'te genişledi)
const HOUSE_SPEC2 := [[45, 2], [135, 1], [225, 2], [315, 1]]
## Ev çizimlerinin yerdeki izi (yarım genişlik, yarım derinlik) piksel; 3 = otağ
const HOUSE_FOOT := [[98, 34], [70, 30], [58, 28], [44, 22]]
## Ongun taşları (8.0): [köy, x farkı, y farkı, başlangıç sahibi ırk]; köy 0 Ak Yurt, 1 Kızıl Oyuk, 2 Tarafsız Han
## İkişer ongun her ırkın kendi yarısında, ikisi ortadaki Kanlı Geçit cephesinde (Han'ın doğusunda)
const ONGUN_SPEC := [[0, 1250, 650, 0], [0, -1250, 650, 0], [1, 1250, -650, 1], [1, -1250, -650, 1], [2, 1250, -420, 0], [2, 1250, 420, 1]]
const ONGUN_NAMES := ["Kurt Sırtı", "Kuzey Kaya", "Kara Orman", "Eski Kervansaray", "Kızıl Yamaç", "Kara Pınar"]
## Yol ağı: [başlangıç, bitiş]; yol başlangıçta tam köy merkezinden çıkar, sona doğru kıvrımı söner
var roads := []
## Haritada adı yazan yerler: [{n, x, y}]
var marks := []
## 8.1 Görev Panoları: Ak Yurt, Kızıl Oyuk ve Tarafsız Han'daki tabelalar [{x, y, t}]
var boards := []
var towns := []
var onguns := []
var houses := []
var npcs := [
	{"id": "demirci", "name": "Demirci Ural", "x": AX - 170, "y": AY + 50, "r": 0},
	{"id": "aktar", "name": "Aktar Selvi", "x": AX + 170, "y": AY + 50, "r": 0},
	{"id": "pazar", "name": "Pazarcı Kerem", "x": AX - 40, "y": AY + 250, "r": 0},
	{"id": "aga", "name": "Ağa Bora", "x": AX - 90, "y": AY - 210, "r": 0},
	{"id": "kule", "name": "Kule Bekçisi Tamay", "x": AX - 135, "y": AY + 600, "r": 0},
	{"id": "arena", "name": "Arena Ustası Bars", "sheet": "akinci_bm", "x": AX + 150, "y": AY - 190, "r": 0},
]
var pole := {"x": AX, "y": AY - 40}
## Işınlanma anıtları (her köyde bir) ve ırka göre bölge ışınlanma noktaları
var anit := []
## Ağaçlar için ızgara: çarpışma denetimi yalnız yakındaki hücrelere bakar
var tgrid := {}
var vgrid := {}
var wps := [[], []]
## Savaş Meydanı: Kanlı Geçit'te, Han'ın batısındaki yolun kuzey kıyısında (yeri _init'te)
var warp := {"x": CX - 1250.0, "y": CY - 210.0}
var dg := {"x": W + 900, "y": CY, "h": 440.0}

var _seed := 7

func _sr() -> float:
	_seed = (_seed * 16807) % 2147483647
	return float(_seed) / 2147483647.0

func _init() -> void:
	var ox := DB.OX
	var oy := DB.OY
	# 2: Tarafsız Han (race -1): iki ırka da açık, canavar girmez, savaşılmaz
	towns = [{"x": AX, "y": AY, "r": TOWN_R, "race": 0, "name": "Ak Yurt"}, {"x": ox, "y": oy, "r": DB.OBA_R, "race": 1, "name": DB.RACES[1].town},
		{"x": CX, "y": CY, "r": DB.HAN_R, "race": -1, "name": "Tarafsız Han"}]
	_gen_roads()
	for i in ONGUN_SPEC.size():
		var o: Array = ONGUN_SPEC[i]
		var tw0: Dictionary = towns[int(o[0])]
		onguns.append({"id": i, "x": float(tw0.x) + float(o[1]), "y": float(tw0.y) + float(o[2]), "own0": int(o[3]), "name": ONGUN_NAMES[i]})
	# Savaş Meydanı Han'ın batı yolunun 210 px kuzeyinde
	var wr := road_pt(roads[8], 1250.0)
	warp = {"x": wr.x, "y": wr.y - 210.0}
	marks = [{"n": "Kanlı Geçit", "x": CX - 300.0, "y": CY - 640.0, "big": true}, {"n": "Sarıtaş Maden", "x": AX - 1900.0, "y": AY + 1250.0},
		{"n": "Eski Maden", "x": DB.OX + 1900.0, "y": DB.OY - 1250.0}, {"n": "Çakal Deresi", "x": river_x(CY + 1500.0) + 120.0, "y": CY + 1500.0}]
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
		{"id": "arena", "name": "Arena Ustası Kıtkıt", "sheet": "akinci_gm", "x": ox - 165, "y": oy + 125, "r": 1},
	])
	# dolaşan köylüler (konuşur, dükkânı yoktur)
	npcs.append_array([
		{"id": "v1", "name": "Avcı Tekin", "sheet": "yayci_bm", "amb": true, "x": AX + 260, "y": AY + 170, "r": 0},
		{"id": "v2", "name": "Ebe Ana", "sheet": "simya_bf", "amb": true, "x": AX - 230, "y": AY - 120, "r": 0},
		{"id": "v3", "name": "Bekçi Aybüke", "sheet": "akinci_bf", "amb": true, "x": AX + 120, "y": AY - 250, "r": 0},
		{"id": "v4", "name": "Ozan Dede", "sheet": "simya_bm", "amb": true, "x": AX + 80, "y": AY + 180, "r": 0},
		{"id": "v5", "name": "Tuzakçı Fıs", "sheet": "yayci_gm", "amb": true, "x": ox + 150, "y": oy + 110, "r": 1},
		{"id": "v6", "name": "Kocakarı Gubi", "sheet": "simya_gf", "amb": true, "x": ox - 195, "y": oy + 45, "r": 1},
		{"id": "v7", "name": "Nöbetçi Kıtır", "sheet": "akinci_gm", "amb": true, "x": ox + 80, "y": oy - 195, "r": 1},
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
		houses.append({"x": AX + cos(a) * r, "y": AY + sin(a) * r, "fa": PI / 2, "hw": float(f[0]), "hd": float(f[1]), "v": int(s[1])})
	# --- Tarafsız Han: köşelerde han binası, ahır ve depo; ortası yolların buluştuğu avlu ---
	var hn: Dictionary = towns[2]
	houses.append({"x": hn.x + 135, "y": hn.y - 135, "fa": PI / 2, "hw": 98.0, "hd": 34.0, "v": 0})
	houses.append({"x": hn.x - 160, "y": hn.y - 150, "fa": PI / 2, "hw": 58.0, "hd": 28.0, "v": 2})
	houses.append({"x": hn.x - 150, "y": hn.y + 150, "fa": PI / 2, "hw": 70.0, "hd": 30.0, "v": 1})
	npcs.append({"id": "han", "name": "Hancı Yolgeçen", "sheet": "simya_bm", "x": hn.x + 120, "y": hn.y - 72, "r": -1, "hx": hn.x + 120, "hy": hn.y - 72})
	# 8.1 depocular: eşya saklama (Han'daki iki ırka da açık)
	var tw1: Dictionary = towns[1]
	for dp in [[AX + 165, AY - 80, 0, "Depocu Saklı", "depocu"], [tw1.x + 150, tw1.y + 60, 1, "Depocu Gizgiz", "depocu_g"], [hn.x - 160, hn.y - 90, -1, "Han Depocusu Emin", "depocu"]]:
		npcs.append({"id": "depo", "name": dp[3], "sheet": dp[4], "x": dp[0], "y": dp[1], "r": dp[2], "hx": dp[0], "hy": dp[1]})
	boards = [{"x": AX + 110, "y": AY - 34, "t": 0}, {"x": tw1.x + 80, "y": tw1.y + 150, "t": 1}, {"x": hn.x - 78, "y": hn.y + 78, "t": 2}]
	for s in HOUSE_SPEC2:
		var a2 := deg_to_rad(s[0])
		var f2: Array = HOUSE_FOOT[s[1]]
		houses.append({"x": AX + cos(a2) * 625, "y": AY + sin(a2) * 610, "fa": PI / 2, "hw": float(f2[0]), "hd": float(f2[1]), "v": int(s[1])})
	_gen_lava()
	_gen_deco()
	_gen_height()
	anit = [{"x": AX - 150, "y": AY - 100, "race": 0}, {"x": ox, "y": oy - 215, "race": 1}]
	_gen_props()
	_gen_stall_spots()
	_gen_slots()
	_name_slots()
	for r in 2:
		wps[r] = _gen_wps(towns[r].x, towns[r].y)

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
				if tier_at(x, y) != t or near_town(x, y, 260) or in_lake(x, y, 90) or in_lava(x, y, 90) or near_ongun(x, y, 160) or not open_ground(x, y, 40) or x < river_x(y) + 220:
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
	var d := U.hyp(x - AX, y - AY)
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
	# Kızıl Oyuk'ta ateşle pazar tezgâhının arası
	return {"x": t.x, "y": t.y + (90.0 if race == 0 else 72.0)}

static func road_off(t: float) -> float:
	return sin(t * .004) * 70.0 + sin(t * .011) * 22.0

## 8.0 Yol ağı: Ak Yurt - Han - Kızıl Oyuk ana yolu, köylerin öbür kapılarından harita kenarına giden yollar
## ve Han'dan doğuya, batıya giden cephe yolu. Her yol başlangıç köyünün merkezinden çıkar.
func _gen_roads() -> void:
	var A := Vector2(towns[0].x, towns[0].y)
	var O := Vector2(towns[1].x, towns[1].y)
	var H := Vector2(towns[2].x, towns[2].y)
	var e := 20.0
	var spec := [[A, H, 0, 2], [O, H, 1, 2], [A, Vector2(A.x, -e), 0, -1], [A, Vector2(-e, A.y), 0, -1], [A, Vector2(W + e, A.y), 0, -1],
		[O, Vector2(O.x, W + e), 1, -1], [O, Vector2(-e, O.y), 1, -1], [O, Vector2(W + e, O.y), 1, -1], [H, Vector2(-e, H.y), 2, -1], [H, Vector2(W + e, H.y), 2, -1]]
	roads = []
	for sp in spec:
		var a: Vector2 = sp[0]
		var b: Vector2 = sp[1]
		var d := (b - a).normalized()
		var L := a.distance_to(b)
		# köyün içinde kalan baş ve son: haritada yol olarak çizilmez (köy meydanı)
		var s0: float = float(towns[int(sp[2])].r) - 80.0
		var s1: float = L - (float(towns[int(sp[3])].r) - 80.0 if int(sp[3]) >= 0 else -10.0)
		var bb := Rect2(a, Vector2.ZERO).expand(b).grow(215.0)
		# Ak Yurt'tan çıkan yollar köy içinde eskisi gibi kıvrılır (köy yerleşimi buna göre); öbür köylerde kapıya doğru açılır
		var st: float = 0.0 if int(sp[2]) == 0 else 600.0
		roads.append({"a": a, "b": b, "d": d, "n": Vector2(-d.y, d.x), "len": L, "s0": s0, "s1": s1, "bb": bb, "st": st})

## Yolun t noktasındaki yana kayması: köy kapısında küçük, sonunda sıfır (yollar uç uca tam oturur)
func road_off_at(rd: Dictionary, t: float) -> float:
	var f0: float = 1.0 if float(rd.st) <= 0 else clampf(t / float(rd.st), 0, 1)
	return road_off(t) * f0 * clampf((float(rd.len) - t) / 900.0, 0, 1)

func road_pt(rd: Dictionary, t: float) -> Vector2:
	return rd.a + rd.d * t + rd.n * road_off_at(rd, t)

func near_road(x: float, y: float, w: float) -> bool:
	for rd in roads:
		if not rd.bb.has_point(Vector2(x, y)):
			continue
		var v: Vector2 = Vector2(x, y) - rd.a
		var t: float = v.dot(rd.d)
		if t < 0 or t > rd.len:
			continue
		if absf(v.dot(rd.n) - road_off_at(rd, t)) < w:
			return true
	return false

## En yakın yola uzaklık (köy içleri sayılmaz)
func road_dist(x: float, y: float) -> float:
	var m := 1e9
	for rd in roads:
		if not rd.bb.has_point(Vector2(x, y)):
			continue
		var v: Vector2 = Vector2(x, y) - rd.a
		var t: float = v.dot(rd.d)
		if t < float(rd.s0) or t > float(rd.s1):
			continue
		m = minf(m, absf(v.dot(rd.n) - road_off_at(rd, t)))
	return m

## 8.0 Nehir: batıda kuzeyden güneye akar; yolların kestiği yerler sığ geçittir
func river_x(y: float) -> float:
	return 1300.0 + sin(y * .0009 + .6) * 280.0 + sin(y * .0031 + 2.0) * 90.0

func river_w(y: float) -> float:
	return 44.0 + sin(y * .0023) * 8.0

func in_river(x: float, y: float, m := 0.0) -> bool:
	if absf(x - river_x(y)) >= river_w(y) + m:
		return false
	return not near_road(x, y, 50)

func in_lava(x: float, y: float, m := 0.0) -> bool:
	for l in lava:
		if U.hyp(l.x - x, l.y - y) < l.r + m:
			return true
	return false

func in_lake(x: float, y: float, m := 0.0) -> bool:
	if in_river(x, y, m):
		return true
	for l in lakes:
		if U.hyp(l.x - x, l.y - y) < l.r + m:
			return true
	return false

func near_warp(x: float, y: float, m: float) -> bool:
	return U.hyp(x - warp.x, y - warp.y) < m

func near_vein(x: float, y: float, m: float) -> bool:
	var gx := int(x / 200)
	var gy := int(y / 200)
	for i in range(gx - 1, gx + 2):
		for j in range(gy - 1, gy + 2):
			for v in vgrid.get(Vector2i(i, j), []):
				if U.hyp(v.x - x, v.y - y) < m:
					return true
	return false

func near_tree(x: float, y: float, m: float) -> bool:
	var gx := int(x / 100)
	var gy := int(y / 100)
	var cells := ceili(m / 100.0)
	for i in range(gx - cells, gx + cells + 1):
		for j in range(gy - cells, gy + cells + 1):
			for tr in tgrid.get(Vector2i(i, j), []):
				if U.hyp(tr.x - x, tr.y - y) < m + 6 * float(tr.s):
					return true
	return false

func _prop(k: String, x: float, y: float, t: int, extra := {}) -> void:
	var rr: Array = PROP_R.get(k, [0, 0])
	var soft := 0.0
	for p in PROP_SOFT:
		if k.begins_with(p):
			soft = PROP_SOFT[p]
	var d := {"k": k, "x": x, "y": y, "t": t, "r": float(rr[0]), "oy": float(rr[1]), "s": maxf(soft, float(rr[0]))}
	d.merge(extra)
	props.append(d)

## Köy süsleri. Yerler, köylülerin durduğu yeri kapatmayacak biçimde seçildi (tools/scan_place.gd denetler).
func _gen_props() -> void:
	props = []
	var by := {}
	for n in npcs:
		by[String(n.id) + str(int(n.get("r", 0)))] = n
	# --- Ak Yurt ---
	var dm: Dictionary = by["demirci0"]
	_prop("anvil", dm.x + 30, dm.y + 8, 0)
	_prop("barrel", dm.x - 34, dm.y - 10, 0)
	var ak: Dictionary = by["aktar0"]
	for i in 3:
		_prop("rose%d" % (i * 2), ak.x - 40 + i * 30, ak.y + 30, 0)
	_prop("bush1", ak.x + 42, ak.y - 6, 0)
	var pz: Dictionary = by["pazar0"]
	_prop("crates", pz.x - 46, pz.y + 4, 0)
	_prop("barrels", pz.x + 48, pz.y + 2, 0)
	_prop("crate", pz.x + 30, pz.y + 26, 0)
	_prop("fountain", AX + 80, AY + 120, 0)
	_prop("well", AX + 240, AY - 110, 0)
	_prop("sign", AX + 110, AY - 34, 0)
	_prop("flagpole", pole.x, pole.y, 0, {"flag": "main"})
	for i in 4:
		var b: float = i * PI / 2 + PI / 4
		_prop("bush%d" % (i % 6), AX + cos(b) * 330, AY + sin(b) * 295, 0)
		_prop("lamp", AX + cos(b) * 410, AY + sin(b) * 380, 0, {"light": 150.0, "ly": 60.0, "lc": Color(1, .8, .45)})
	# genişleyen köyün dış halkası: evlerin arasındaki boşluklarda çiçek tarhları
	for i in 8:
		var b2: float = i * PI / 4 + PI / 8
		var c := Vector2(AX + cos(b2) * 585, AY + sin(b2) * 560)
		if _house_near(c.x, c.y, 40) or is_gate_angle(b2):
			continue
		for k in 3:
			_prop("rose%d" % ((i + k) % 6), c.x + (k - 1) * 22, c.y + 10, 0)
	# --- Kızıl Oyuk ---
	var ob: Dictionary = towns[1]
	_prop("fire0", ob.x, ob.y + 10, 1, {"sc": 1.6, "fire": true, "light": 260.0, "ly": 20.0, "lc": Color(1, .6, .25)})
	for i in 6:
		var b3: float = i * TAU / 6 + .3
		_prop("rock_g_small", ob.x + cos(b3) * 48, ob.y + 10 + sin(b3) * 34, 1)
	_prop("seal1", ob.x - 120, ob.y - 40, 1)
	_prop("seal3", ob.x + 120, ob.y - 40, 1)
	_prop("flagpole", ob.x + 30, ob.y - 60, 1, {"flag": "oba", "mat": "oba"})
	_prop("sign", ob.x + 80, ob.y + 150, 1)
	_prop("anvil", by["demirci1"].x + 30, by["demirci1"].y + 8, 1)
	_prop("crates", by["pazar1"].x - 46, by["pazar1"].y + 4, 1)
	_prop("barrels", by["pazar1"].x + 48, by["pazar1"].y + 2, 1)
	_prop("mush4", by["aktar1"].x - 30, by["aktar1"].y + 26, 1)
	_prop("fern0", by["aktar1"].x + 40, by["aktar1"].y + 4, 1)
	# --- Tarafsız Han avlusu ---
	var hn: Dictionary = towns[2]
	_prop("well", hn.x + 165, hn.y + 150, 2)
	_prop("barrels", hn.x + 235, hn.y + 95, 2)
	_prop("crates", hn.x - 245, hn.y + 60, 2)
	_prop("sign", hn.x - 78, hn.y + 78, 2)
	_prop("fire0", hn.x + 88, hn.y + 88, 2, {"sc": 1.2, "fire": true, "light": 220.0, "ly": 20.0, "lc": Color(1, .6, .25)})
	# --- köy fenerleri (kapılarda ve meydanda) ---
	for tp in torches:
		_prop("lamp", tp.x, tp.y, town_at(tp.x, tp.y, 10), {"light": 170.0, "ly": 70.0, "lc": Color(1, .72, .35)})
	# --- Savaş Meydanı ---
	for p in [[-120, -60, "tent"], [130, 40, "tent"], [-80, 110, "swords"], [90, -110, "crates"], [60, 120, "barrels"]]:
		_prop(String(p[2]), warp.x + float(p[0]), warp.y + float(p[1]), -2)
	_prop("flagpole", warp.x, warp.y, -2)

## Pazarcının çevresinde, yolu, kapıyı, köylüleri ve süsleri kapatmayan tezgâh yerleri
func _gen_stall_spots() -> void:
	for ti in 2:
		var t: Dictionary = towns[ti]
		var pz: Dictionary = {}
		for n in npcs:
			if n.id == "pazar" and int(n.get("r", 0)) == ti:
				pz = n
		var cands := []
		var R: float = float(t.r) - 90.0
		var gx := -R
		while gx <= R:
			var gy := -R
			while gy <= R:
				if gx * gx + gy * gy <= R * R:
					cands.append(Vector2(t.x + gx, t.y + gy))
				gy += 20.0
			gx += 20.0
		cands.sort_custom(func(p, q): return p.distance_to(Vector2(pz.x, pz.y)) < q.distance_to(Vector2(pz.x, pz.y)))
		var out := []
		for c in cands:
			if out.size() >= 6:
				break
			if not stall_spot_ok(ti, c.x, c.y):
				continue
			var far := true
			for o in out:
				if o.distance_to(c) < 88:
					far = false
			if far:
				out.append(c)
		# soldan sağa, yukarıdan aşağı sırala: tezgâh sırası okunaklı olsun
		out.sort_custom(func(p, q): return p.y < q.y - 30 or (absf(p.y - q.y) <= 30 and p.x < q.x))
		stall_spots[ti] = out

## Kamplar: üçgen ızgarada yaklaşık 380 px arayla; yol, köy, göl, lav, ongun ve meydan dışında.
## Seviye bölgenin kendi aralığında köyden uzaklığa göre artar (tier_at ile aynı ölçü).
func _gen_slots() -> void:
	slots = []
	sgrid = {}
	var B := [float(DB.TOWN_R) + 300.0, 1275.0, 2025.0, 2925.0, 3600.0, 4800.0]
	var step := 380.0
	var row := 0
	var gy := 260.0
	while gy < W - 260:
		var gx := 260.0 + (step / 2.0 if row % 2 == 1 else 0.0)
		while gx < W - 260:
			var x := gx + (_sr() - .5) * 190.0
			var y := gy + (_sr() - .5) * 190.0
			var pick := _sr()
			var cnt := _sr()
			var rs := _sr()
			gx += step
			# ucuz denetimler önce: dünya kurulumu telefonda da çabuk bitsin
			if near_town(x, y, 330) or near_ongun(x, y, 260) or near_warp(x, y, 330) or in_lake(x, y, 70) or in_lava(x, y, 70):
				continue
			if near_road(x, y, 80) or not open_ground(x, y, 70):
				continue
			var t := tier_at(x, y)
			var d := town_dist(x, y) + U.nz(x, y) * 165.0
			var f := clampf((d - B[t]) / (B[t + 1] - B[t]), 0.0, 1.0)
			var L: Array = DB.TIER_LV[t]
			var lv := int(round(lerpf(float(L[0]), float(L[1]), f)))
			var ms: Array = DB.TIER_MOBS[t]
			var type: String = ms[int(pick * ms.size()) % ms.size()]
			# 8.1 Kanlı Geçit cephesinde kampların çoğu Savaş Orku
			if t >= 2 and absf(y - CY) < 720 and fmod(rs * 13.7, 1.0) < .7:
				type = "ork"
			# başlangıç kampları küçük (2-4), sonrakiler 3-5; kurtlar sürüyle bir fazla
			var n := (2 + int(cnt * 2.0) if t == 0 else 3 + int(cnt * 3.0)) + (1 if type == "kurt" else 0)
			var s := {"id": slots.size(), "x": x, "y": y, "t": t, "type": type, "lv": lv, "n": n, "r": 60.0 + n * 12.0, "resp": snappedf(16.0 + t * 5.0 + rs * 10.0, .1)}
			# komşu kamplarla iç içe olmasın: aralarında en az 40 px boşluk
			var crowded := false
			for o in slots_near(x, y, 420):
				if U.hyp(o.x - x, o.y - y) < float(o.r) + float(s.r) + 40.0:
					crowded = true
					break
			if crowded:
				continue
			slots.append(s)
			var key := Vector2i(int(x / 800), int(y / 800))
			if not sgrid.has(key):
				sgrid[key] = []
			sgrid[key].append(s)
		gy += step * .87
		row += 1

## 7.9.2 Her kampa kendi adı: bölgenin yer adı + canavarın yuva adı. Dünyada aynı ad iki kez yok;
## yuva ve yer adları eşit dağılır, yan yana iki kamp aynı yuva adını almamaya çalışır.
func _name_slots() -> void:
	var sd := 4242
	var used := {}
	var cnt := {}
	for s in slots:
		var ty := String(s.type)
		var t := int(s.t)
		var bases: Array = DB.CAMP_BASE.get(ty, [String(DB.MOBS[ty].name) + " Kampı"])
		var pres: Array = DB.CAMP_PRE[t]
		var near_b := {}
		for o in slots_near(s.x, s.y, 950):
			if o.has("nb"):
				near_b[String(o.nb)] = true
		var best := ""
		var best_b := ""
		var bsc := 1e9
		for b in bases:
			for p in pres:
				# "Kayalı Kurt Kayası" gibi tekrarlar olmasın
				if String(b).to_lower().contains(String(p).to_lower().left(3)):
					continue
				var nm := String(p) + " " + String(b)
				if used.has(nm):
					continue
				sd = (sd * 16807) % 2147483647
				var sc := float(cnt.get("b" + ty + b, 0)) * 3.0 + float(cnt.get("p" + str(t) + p, 0)) * 2.0 + float(sd) / 2147483647.0
				if near_b.has(b):
					sc += 4.0
				if sc < bsc:
					bsc = sc
					best = nm
					best_b = b
		if best == "":
			best = String(bases[0]) + " " + str(int(s.id) + 1)
			best_b = String(bases[0])
		used[best] = true
		s["nm"] = best
		s["nb"] = best_b
		var pp := best.substr(0, best.length() - best_b.length() - 1)
		cnt["b" + ty + best_b] = int(cnt.get("b" + ty + best_b, 0)) + 1
		cnt["p" + str(t) + pp] = int(cnt.get("p" + str(t) + pp, 0)) + 1

## 8.0 Haritadaki bölge adlarının yeri: her başkentin çevresinde, her bölge için birkaç ışın denenir;
## tüm harita görünümünde (1 px = 20 dünya px) başka bir ada, yer adına ya da köye değmeyen ilk yer seçilir. [x, y, bölge]
var _tlabs := []
func tier_labels() -> Array:
	if not _tlabs.is_empty():
		return _tlabs
	var taken := []
	for tw in towns:
		taken.append(Rect2(tw.x - tw.r * .55, tw.y - tw.r * .55, tw.r * 1.1, tw.r * 1.1))
	for mk in marks:
		var mw: float = String(mk.n).length() * (8.6 if mk.get("big", false) else 6.6) * 20.0
		taken.append(Rect2(mk.x - mw / 2, mk.y - 340, mw, 420))
	for o in onguns:
		var ow: float = String(o.name).length() * 6.6 * 20.0
		taken.append(Rect2(o.x - ow / 2, o.y - 420, ow, 560))
	var angs := [150.0, 30.0, 165.0, 15.0, 135.0, 45.0, 175.0, 5.0, 120.0, 60.0, 100.0, 80.0, 90.0, 70.0, 110.0, 195.0, 345.0]
	for r in 2:
		var C := Vector2(towns[r].x, towns[r].y)
		for t in 5:
			var first = null
			var placed := false
			for a in angs:
				var dv := Vector2.from_angle(deg_to_rad(a if r == 0 else -a))
				var d0 := -1.0
				var d1 := -1.0
				var d := 760.0
				while d < 5200.0:
					var p := C + dv * d
					if p.x < 300 or p.y < 300 or p.x > W - 300 or p.y > W - 300:
						break
					if tier_at(p.x, p.y) == t:
						if d0 < 0:
							d0 = d
						d1 = d
					elif d0 >= 0:
						break
					d += 25.0
				if d0 < 0 or d1 - d0 < 300:
					continue
				var q := C + dv * (d0 + d1) / 2.0
				if first == null:
					first = q
				var txt: String = DB.TIER_NAMES[t] + " " + str(DB.TIER_LV[t][0]) + "-" + str(DB.TIER_LV[t][1])
				var lw: float = txt.length() * 6.8 * 20.0
				# yazı harita kenarından taşmasın
				q.x = clampf(q.x, lw / 2 + 120, W - lw / 2 - 120)
				var rc := Rect2(q.x - lw / 2, q.y - 300, lw, 380)
				var ok := true
				for o in taken:
					if o.intersects(rc):
						ok = false
						break
				if ok:
					taken.append(rc)
					_tlabs.append([q.x, q.y, t])
					placed = true
					break
			if not placed and first != null and r == 1:
				# hiçbir yarıda yer bulunamadıysa en azından bir ad kalsın
				var has_t := false
				for e in _tlabs:
					if int(e[2]) == t:
						has_t = true
				if not has_t:
					_tlabs.append([first.x, first.y, t])
	return _tlabs

## Yakındaki kamplar (yakından uzağa)
func slots_near(x: float, y: float, rad: float) -> Array:
	var out := []
	var c := int(ceil(rad / 800.0))
	var gx := int(x / 800)
	var gy := int(y / 800)
	for i in range(gx - c, gx + c + 1):
		for j in range(gy - c, gy + c + 1):
			for s in sgrid.get(Vector2i(i, j), []):
				if U.hyp(s.x - x, s.y - y) < rad:
					out.append(s)
	out.sort_custom(func(a, b): return U.hyp(a.x - x, a.y - y) < U.hyp(b.x - x, b.y - y))
	return out

## Bir tezgâh buraya sığar mı (tools/scan_place.gd de bunu denetler)
func stall_spot_ok(ti: int, x: float, y: float) -> bool:
	var t: Dictionary = towns[ti]
	if U.hyp(x - t.x, y - t.y) > float(t.r) - 90:
		return false
	if not place_ok(x, y, 34) or not place_ok(x, y - 24, 14) or near_road(x, y, 46) or near_road(x, y - 24, 30):
		return false
	var hm := home(ti)
	if U.hyp(x - hm.x, y - hm.y) < 80:
		return false
	# kapıdan içeri giden yolu kapatma
	var C := Vector2(t.x, t.y)
	var inner: float = 380.0 if ti == 0 else 215.0
	for g in ROADS:
		var dv := Vector2(cos(g), sin(g))
		var q := Geometry2D.get_closest_point_to_segment(Vector2(x, y), C + dv * inner, C + dv * float(t.r))
		if q.distance_to(Vector2(x, y)) < 64:
			return false
	for n in npcs:
		if U.hyp(n.hx - x, n.hy - y) < 78:
			return false
	for an in anit:
		if U.hyp(an.x - x, an.y - y) < 110:
			return false
	# evin arkasında kalmasın (ev çizimi ~190 px yüksek)
	for h in houses:
		var base: float = h.y + h.hd
		if base > y and base - 200 < y and absf(h.x - x) < h.hw + 40:
			return false
	return true

func _house_near(x: float, y: float, m: float) -> bool:
	for h in houses:
		if absf(x - h.x) < h.hw + m and absf(y - h.y) < h.hd + m:
			return true
	return false

## Bu noktada katı bir şey var mı (süs, ev, anıt). Köy ve meydan dışında hep boştur.
func blocked(x: float, y: float, m := 0.0) -> bool:
	if town_at(x, y, 60 + m) < 0 and not near_warp(x, y, 300):
		return false
	for p in props:
		if p.r > 0 and absf(x - p.x) < 90 and U.hyp(x - p.x, y - (p.y + p.oy)) < p.r + m:
			return true
	if _house_near(x, y, m):
		return true
	for d in dyn:
		if U.hyp(x - d.x, y - d.y) < d.r + m:
			return true
	for an in anit:
		if U.hyp(x - an.x, y - an.y) < 30 + m:
			return true
	return false

## Biri burada durabilir mi: katı şeyler, çiçek tarhı gibi süsler, göl ve lav dışı
func place_ok(x: float, y: float, m := 16.0) -> bool:
	if blocked(x, y, m) or in_lake(x, y, m) or in_lava(x, y, m):
		return false
	for p in props:
		if p.s > 0 and absf(x - p.x) < 90 and U.hyp(x - p.x, y - (p.y + p.oy)) < p.s + m:
			return false
	return true

## Köy içinde boş bir yer (evlerin iç halkasında); köylülerin durduğu yerlerden uzak
func free_spot(ti: int, rmin := 70.0, rmax := -1.0) -> Vector2:
	var t: Dictionary = towns[clampi(ti, 0, towns.size() - 1)]
	if rmax < 0:
		rmax = 400.0 if ti == 0 else 225.0
	for k in 40:
		var a := randf() * TAU
		var r := rmin + sqrt(randf()) * (rmax - rmin)
		var x: float = t.x + cos(a) * r
		var y: float = t.y + sin(a) * r * .92
		if not place_ok(x, y, 18):
			continue
		var ok := true
		for n in npcs:
			if U.hyp(n.hx - x, n.hy - y) < 46:
				ok = false
				break
		if ok:
			return Vector2(x, y)
	var h := home(ti)
	return Vector2(h.x, h.y)

## İki nokta arası bir köyün çitini kapı dışından kesiyor mu
func fence_cross(x0: float, y0: float, x1: float, y1: float) -> bool:
	for t in towns:
		var r0 := U.hyp(x0 - t.x, y0 - t.y)
		var r1 := U.hyp(x1 - t.x, y1 - t.y)
		if (r0 < t.r) != (r1 < t.r):
			# kapı boşluğunun ortasından geç (görünen boşluk ±0.17, burada ±0.11)
			var a := atan2(y1 - t.y, x1 - t.x)
			var ok := false
			for g in ROADS:
				if U.ang_diff(a, g) < .11:
					ok = true
			if not ok:
				return true
	return false

## Köyden çıkış ya da köye dönüş için kapıdan geçen yol: [iç nokta, kapının dışı]
func gate_path(ti: int, ref: Vector2) -> Array:
	var t: Dictionary = towns[clampi(ti, 0, towns.size() - 1)]
	var C := Vector2(t.x, t.y)
	var ang := (ref - C).angle()
	var best := 0.0
	var bd := 99.0
	for g in ROADS:
		var d := U.ang_diff(ang, g)
		if d < bd:
			bd = d
			best = g
	var dv := Vector2(cos(best), sin(best))
	var inner: float = 380.0 if ti == 0 else 215.0
	return [C + dv * inner, C + dv * (float(t.r) + 90.0)]

## Köyün dışından kapıya giderken çiti kesmemek için dış çember üstünde ara noktalar (kapıya doğru sırayla)
func around_to_gate(ti: int, from: Vector2, gate_out: Vector2) -> Array:
	var t: Dictionary = towns[clampi(ti, 0, towns.size() - 1)]
	var C := Vector2(t.x, t.y)
	var R: float = float(t.r) + 90.0
	if from.distance_to(C) > R + 260:
		return []
	var a0 := (from - C).angle()
	var a1 := (gate_out - C).angle()
	var da := wrapf(a1 - a0, -PI, PI)
	var out := []
	var n := int(absf(da) / .3)
	for i in range(1, n + 1):
		var a := a0 + da * float(i) / (n + 1)
		out.append(C + Vector2(cos(a), sin(a)) * R)
	return out

## Açık arazi: sandık, mühür taşı, define ve canavar için (ağaç, damar, göl, lav, ongun ve meydan dışı)
func open_ground(x: float, y: float, m := 30.0) -> bool:
	return not (in_lake(x, y, m) or in_lava(x, y, m) or near_tree(x, y, m * .8) or near_vein(x, y, m + 10) or near_ongun(x, y, m + 60) or near_warp(x, y, 200 + m))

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
		if t > 1 or x < 300 or y < 300 or x > W - 300 or y > W - 300 or near_town(x, y, 260) or near_road(x, y, r + 90) or near_ongun(x, y, r + 140) or near_warp(x, y, r + 260) or in_river(x, y, r + 160):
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
		if x < 200 or y < 200 or x > W - 200 or y > W - 200 or near_town(x, y, 250) or near_road(x, y, 60) or in_lava(x, y, 60) or in_lake(x, y, 80) or near_ongun(x, y, 160) or near_warp(x, y, 260):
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
		_add_vein(x, y, t, kind)
	# 8.0 madenler: haritada adı yazan iki maden ocağında damar kümesi (her ırkın yarısında bir)
	for mk in marks:
		if not String(mk.n).ends_with("Maden"):
			continue
		var got := 0
		k = 0
		while got < 9 and k < 400:
			k += 1
			var a := _sr() * TAU
			var dd := 60.0 + _sr() * 300.0
			var x: float = mk.x + cos(a) * dd
			var y: float = mk.y + sin(a) * dd * .8
			if near_vein(x, y, 70) or near_road(x, y, 60) or in_lake(x, y, 80) or in_lava(x, y, 60) or near_town(x, y, 250) or near_ongun(x, y, 160):
				continue
			var t2 := mini(3, tier_at(x, y))
			_add_vein(x, y, t2, ["demir", "gumus", "altin", "altin"][t2])
			got += 1

func _add_vein(x: float, y: float, t: int, kind: String) -> void:
	veins.append({"x": x, "y": y, "t": t, "k": kind, "cd": 0.0, "id": veins.size()})
	var vk := Vector2i(int(x / 200), int(y / 200))
	if not vgrid.has(vk):
		vgrid[vk] = []
	vgrid[vk].append(veins[-1])

func _gen_deco() -> void:
	_seed = 7
	var k := 0
	while trees.size() < 1900 and k < 36000:
		k += 1
		var x := _sr() * W
		var y := _sr() * W
		if near_town(x, y, 110) or near_road(x, y, 60) or near_ongun(x, y, 130) or near_warp(x, y, 230) or near_vein(x, y, 55) or x < 40 or y < 40 or x > W - 40 or y > W - 40:
			continue
		var t := mini(3, tier_at(x, y))
		if (t == 1 and _sr() < .45) or (t == 3 and _sr() < .6) or in_lava(x, y, 40) or in_lake(x, y, 40):
			continue
		trees.append({"x": x, "y": y, "t": t, "s": .8 + _sr() * .5, "v": _sr(), "ice": tier_at(x, y) == 4})
	for i in 570:
		var side := i % 4
		var u := _sr() * W
		var o := _sr() * 90
		var x: float = u if side == 0 else (W - o if side == 1 else (u if side == 2 else o))
		var y: float = o if side == 0 else (u if side == 1 else (W - o if side == 2 else u))
		if in_lake(x, y, 30) or near_road(x, y, 40):
			continue
		trees.append({"x": x, "y": y, "t": mini(3, tier_at(x, y)), "s": 1 + _sr() * .5, "v": _sr(), "ice": tier_at(x, y) == 4})
	for tr in trees:
		var key := Vector2i(int(tr.x / 100), int(tr.y / 100))
		if not tgrid.has(key):
			tgrid[key] = []
		tgrid[key].append(tr)
	for i in 700:
		var x := _sr() * W
		var y := _sr() * W
		if near_town(x, y, 60) or near_road(x, y, 40) or in_lava(x, y, 30) or near_ongun(x, y, 90) or in_lake(x, y, 30) or near_warp(x, y, 200) or near_vein(x, y, 45) or near_tree(x, y, 28):
			continue
		rocks.append({"x": x, "y": y, "s": .6 + _sr() * .9, "v": _sr(), "t": mini(3, tier_at(x, y)), "ice": tier_at(x, y) == 4})
	for i in 3200:
		var x := _sr() * W
		var y := _sr() * W
		if near_town(x, y, 30) or near_road(x, y, 30) or in_lake(x, y, 10) or in_lava(x, y, 10) or near_warp(x, y, 175):
			continue
		deco.append({"x": x, "y": y, "t": mini(3, tier_at(x, y)), "k": _sr(), "v": _sr(), "ice": tier_at(x, y) == 4})
	var a := 0.0
	while a < TAU:
		if not is_gate_angle(a):
			pali.append({"x": AX + cos(a) * TOWN_R, "y": AY + sin(a) * TOWN_R, "a": a})
		a += 52.0 / TOWN_R
	for g in ROADS:
		for s in [-1, 1]:
			var b: float = g + s * .22
			torches.append({"x": AX + cos(b) * (TOWN_R - 22), "y": AY + sin(b) * (TOWN_R - 22)})
	torches.append({"x": AX - 60, "y": AY - 30})
	torches.append({"x": AX + 60, "y": AY - 30})
	for tw2 in [towns[1], towns[2]]:
		for g in ROADS:
			for s in [-1, 1]:
				var b: float = g + s * (.26 if int(tw2.race) == 1 else .3)
				torches.append({"x": tw2.x + cos(b) * (tw2.r - 22), "y": tw2.y + sin(b) * (tw2.r - 22)})

func _gen_height() -> void:
	hgt.resize(HG * HG)
	for j in HG:
		for i in HG:
			var x := i * HS
			var y := j * HS
			var h := (U.nz(x * 1.7, y * 1.7) * .6 + U.nz(x * 4.1 + 300, y * 3.7) * .4) * 70 + 28
			var m := U.sstep(40, 190, road_dist(x, y))
			for tw in towns:
				m *= U.sstep(float(tw.r) + 100, float(tw.r) + 420, U.hyp(x - tw.x, y - tw.y))
			var rw := river_w(y)
			m *= U.sstep(rw + 10, rw + 190, absf(x - river_x(y)))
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
