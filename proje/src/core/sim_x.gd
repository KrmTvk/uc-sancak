extends "res://src/core/sim_sys.gd"
## 7.0 sistemleri: kanal (dünya modu), etkinlik saatleri, seviye yolu,
## koleksiyon kitabı, oto av ayarları ve oturum sayaçları, yürüyerek gitme,
## aylık giriş takvimi.

func _inv_idx(id: String) -> int:
	for i in P.inv.size():
		if P.inv[i].id == id:
			return i
	return -1

func _ok(s: String) -> Dictionary:
	return {"msg": s, "ok": true}

func _bad(s: String) -> Dictionary:
	return {"msg": s, "ok": false}

static func bon_text(b: Dictionary) -> String:
	var a := []
	for k in b:
		a.append("+%" + str(b[k]) + " " + DB.BON_N.get(k, k))
	return ", ".join(a)

var auto := {"av": false, "sk": false}
var auto_tgt = null
var _auto_pot := 0.0
var auto_home := Vector2.ZERO
var auto_st := ""

# ---------- kanal ----------
func kanal() -> Dictionary:
	return DB.KANAL[clampi(int(P.get("kanal", 1)), 0, 2)] if P != null else DB.KANAL[1]

func set_kanal(i: int) -> Dictionary:
	i = clampi(i, 0, 2)
	var was: int = int(P.get("kanal", 1))
	P["kanal"] = i
	P["kanal_set"] = true
	if was != i:
		# canavarlar yeni kanalın gücüyle yeniden doğsun
		mobs = mobs.filter(func(o): return o.boss or o.raid or dg != null)
		next_raid = minf(next_raid, U.rnd(100, 160) * float(DB.KANAL[i].raid))
		log_("Kanal " + str(i + 1) + " · " + DB.KANAL[i].n + " kanalına geçtin.", DB.KANAL[i].c)
	ev("save", {})
	return _ok("Kanal " + str(i + 1) + " · " + DB.KANAL[i].n)

# ---------- etkinlik saatleri ----------
var evt := {"k": "", "t": DB.EVT_FIRST, "i": -1}

func evt_on(k: String) -> bool:
	return evt.k == k and evt.t > 0

func evt_def():
	for e in DB.EVTS:
		if e.k == evt.k:
			return e
	return null

func upd_evt(dt: float) -> void:
	if P == null:
		return
	evt.t -= dt
	if evt.t > 0:
		return
	if evt.k == "":
		evt.i = (int(evt.i) + 1 + randi() % 2) % DB.EVTS.size()
		var e: Dictionary = DB.EVTS[evt.i]
		evt.k = e.k
		evt.t = DB.EVT_LIFE
		toast(e.n + " başladı!", e.c)
		log_("[Etkinlik] " + e.n + ": " + e.d + " (" + str(int(DB.EVT_LIFE / 60)) + " dk)", e.c, true)
		beep(784, .35, "triangle", .05, 300)
	else:
		var e = evt_def()
		if e != null:
			log_("[Etkinlik] " + e.n + " bitti. Sonraki etkinlik " + str(int(DB.EVT_EVERY / 60)) + " dk sonra.", "#cfc8d8", true)
		evt.k = ""
		evt.t = DB.EVT_EVERY

## Kanal, etkinlik ve oyun içi çarpanlar
func rw_mul(k: String) -> float:
	if P == null:
		return 1.0
	var K: Dictionary = kanal()
	match k:
		"mob":
			return float(K.mob)
		"pen":
			return float(K.pen)
		"raid":
			return float(K.raid)
		"xp":
			return float(K.rw) * (2.0 if evt_on("xp") else 1.0)
		"gold":
			return float(K.rw) * (2.0 if evt_on("gold") else 1.0)
		"drop":
			return float(K.rw) * (2.0 if evt_on("drop") else 1.0)
	return 1.0

# ---------- seviye yolu ve kitap bonusları ----------
func _xbon(p: Dictionary, g: Dictionary) -> void:
	for e in DB.LVROAD[clampi(int(p.get("cls", 0)), 0, 2)]:
		if int(p.get("lv", 1)) >= int(e[0]):
			for bk in e[1]:
				g[bk] += e[1][bk]
	var n: int = book_tier_of(int(p.get("book_pts", 0)))
	for i in n:
		var b: Dictionary = DB.BOOK_T[i][1]
		for bk in b:
			g[bk] += b[bk]
	if evt_on("drop"):
		g.luck += 10

## Nadirlik şansı: kitaptaki "nadir eşya bulma" bonusu üst nadirliklerin payını büyütür.
func roll_r(w: Array) -> int:
	var lk: float = float(P.st.g.get("luck", 0.0)) / 100.0 if P != null and P.has("st") else 0.0
	if lk <= 0:
		return super(w)
	var ww: Array = [float(w[0]), float(w[1]) * (1 + lk), float(w[2]) * (1 + lk * 1.5), float(w[3]) * (1 + lk * 2)]
	var sum: float = ww[0] + ww[1] + ww[2] + ww[3]
	var x: float = U.rnd(0, sum)
	var r := 0
	while r < 3 and x >= ww[r]:
		x -= ww[r]
		r += 1
	return r

# ---------- koleksiyon kitabı ----------
static func istar(it: Dictionary) -> int:
	var p: int = int(it.get("p", 0))
	return clampi(int(it.r) + 1 + (1 if p >= 5 else 0) + (1 if p >= 9 else 0), 1, 6)

## Eşyanın kitaptaki yeri: takım parçası, silah adı ya da yuva + ad
static func book_key(it: Dictionary) -> String:
	if String(it.get("set", "")) != "":
		return "t:" + String(it.set) + ":" + String(it.slot)
	var nm: String = String(it.get("bn", ""))
	if it.slot == "sil":
		if nm == "":
			for L in DB.WPN:
				for w in L:
					if String(it.name).ends_with(w[1]) and w[1].length() > nm.length():
						nm = w[1]
		return "s:" + nm if nm != "" else ""
	if nm == "":
		for n in DB.INAME.get(it.slot, []):
			if String(it.name).ends_with(n):
				nm = n
		if nm == "":
			var last: String = String(it.name).split(" ", false)[-1]
			for n in DB.INAME.get(it.slot, []):
				if String(n).ends_with(last):
					nm = n
					break
	return "e:" + String(it.slot) + ":" + nm if nm != "" else ""

## Kitap sayfaları: [anahtar, ad, yuva, görünüm]
func book_entries(page: String) -> Array:
	var out := []
	var race: int = int(P.race)
	match page:
		"sil":
			for c in 3:
				for w in DB.WPN[c * 2 + race]:
					out.append(["s:" + w[1], w[1], "sil", w[0]])
		"ekip":
			for s in ["zir", "kas", "tak"]:
				for n in DB.INAME[s]:
					out.append(["e:" + s + ":" + n, n, s, ""])
		"set":
			for k in DB.SETS:
				if int(DB.SETS[k].race) == race:
					for s in ["sil", "zir", "kas", "tak"]:
						out.append(["t:" + k + ":" + s, DB.SETS[k].w + " " + slot_name(s), s, DB.def_wpn(int(P.cls), race, 3) if s == "sil" else ""])
	return out

func mob_stars(n: int) -> int:
	var s := 0
	for th in DB.BOOK_MK:
		if n >= th:
			s += 1
	return s

func book_calc() -> int:
	var bk: Dictionary = P.get("book", {})
	var s := 0
	for k in bk:
		s += int(DB.BOOK_SV[clampi(int(bk[k]), 0, 6)])
	for k in DB.SETS:
		var all := true
		for sl in ["sil", "zir", "kas", "tak"]:
			if not bk.has("t:" + k + ":" + sl):
				all = false
		if all:
			s += DB.BOOK_SET
	var kt: Dictionary = P.get("kt", {})
	for k in kt:
		s += mob_stars(int(kt[k])) * DB.BOOK_MP
	return s

static func book_tier_of(pts: int) -> int:
	var n := 0
	for e in DB.BOOK_T:
		if pts >= int(e[0]):
			n += 1
	return n

## Eşyayı kitaba eklersen kazanacağın puan (0 ise eklenemez)
func book_gain(it: Dictionary) -> int:
	var k := book_key(it)
	if k == "":
		return 0
	var cur: int = int(P.get("book", {}).get(k, 0))
	var ns := istar(it)
	if ns <= cur:
		return 0
	return int(DB.BOOK_SV[ns]) - int(DB.BOOK_SV[cur])

func book_add(id: String) -> Dictionary:
	var i: int = _inv_idx(id)
	if i < 0:
		return _bad("Eşya çantada değil")
	var it: Dictionary = P.inv[i]
	var gain := book_gain(it)
	if gain <= 0:
		return _bad("Kitapta bu eşyanın daha iyisi var")
	var k := book_key(it)
	if not P.has("book"):
		P["book"] = {}
	P.book[k] = istar(it)
	P.inv.remove_at(i)
	beep(880, .2, "triangle", .05, 300)
	book_check()
	return _ok(iname(it) + " kitaba eklendi: +" + str(gain) + " puan")

## Çantadaki uygun Normal ve Nadir eşyaların hepsini ekler (takılılar hariç).
func book_add_low() -> Dictionary:
	var n := 0
	var g := 0
	for it in P.inv.duplicate():
		if int(it.r) <= 1:
			var gn := book_gain(it)
			if gn > 0:
				var r := book_add(String(it.id))
				if r.get("ok", false):
					n += 1
					g += gn
	if n == 0:
		return _bad("Eklenecek Normal ya da Nadir eşya yok")
	return _ok(str(n) + " eşya kitaba eklendi: +" + str(g) + " puan")

## Yeni basamağa ulaşıldıysa ödülünü verir.
func book_check() -> void:
	var pts := book_calc()
	P["book_pts"] = pts
	var have: int = int(P.get("book_t", 0))
	var now := book_tier_of(pts)
	while have < now:
		var e: Array = DB.BOOK_T[have]
		have += 1
		P.gold += int(e[2])
		if String(e[3]) != "":
			add_mat(String(e[3]), 1 if e[3] == "musk" else 10)
		toast("Koleksiyon basamağı " + str(have) + "!", "#7dd3ff")
		log_("Koleksiyon basamağı " + str(have) + ": " + bon_text(e[1]) + " kalıcı · " + U.fmt(int(e[2])) + " altın", "#7dd3ff")
		beep(1046, .4, "triangle", .06, 500)
	P["book_t"] = have
	P.st = stats()

# ---------- sayaçlar ----------
var auto_ss := {"t": 0.0, "k": 0, "xp": 0, "g": 0}

func stat_hook(k: String, v = 0) -> void:
	if P == null:
		return
	match k:
		"kill":
			if not P.has("kt"):
				P["kt"] = {}
			var before: int = mob_stars(int(P.kt.get(v, 0)))
			P.kt[v] = int(P.kt.get(v, 0)) + 1
			if mob_stars(int(P.kt[v])) > before:
				var nm: String = String(DB.MOBS[v].name) if DB.MOBS.has(v) else String(v)
				log_("Koleksiyon: " + nm + " " + "★".repeat(mob_stars(int(P.kt[v]))), "#7dd3ff")
				book_check()
			if auto.av:
				auto_ss.k += 1
		"xp":
			if auto.av:
				auto_ss.xp += int(v)
		"gold":
			if auto.av:
				auto_ss.g += int(v)

# ---------- oto av ayarları ----------
func aset() -> Dictionary:
	if not P.has("aset") or not (P.aset is Dictionary):
		P["aset"] = DB.AV_DEF.duplicate(true)
	for k in DB.AV_DEF:
		if not P.aset.has(k):
			P.aset[k] = DB.AV_DEF[k] if not (DB.AV_DEF[k] is Array) else DB.AV_DEF[k].duplicate()
	return P.aset

func aset_act(k: String, v: String) -> Dictionary:
	var A := aset()
	match k:
		"r":
			A.r = (int(A.r) + 1) % DB.AV_R.size()
		"hp":
			A.hp = clampi(int(A.hp) + int(v), 10, 80)
		"mp":
			A.mp = clampi(int(A.mp) + int(v), 0, 60)
		"sk":
			var i := clampi(int(v), 0, 2)
			A.sk[i] = not bool(A.sk[i])
		"up", "dn":
			var i: int = A.so.find(int(v))
			var j: int = i - 1 if k == "up" else i + 1
			if i >= 0 and j >= 0 and j < 3:
				var tmp = A.so[i]
				A.so[i] = A.so[j]
				A.so[j] = tmp
		"reset":
			P["aset"] = DB.AV_DEF.duplicate(true)
		_:
			if A.has(k):
				A[k] = not bool(A[k])
	return {}

# ---------- yürüyerek gitme ----------
var go = null   # {"x", "y", "n"}

func goto(x: float, y: float, n: String) -> void:
	go = {"x": x, "y": y, "n": n}
	toast(n + " yolunda", "#a8e88a")

func upd_go() -> void:
	if go == null or P == null or P.dead > 0:
		return
	var man: Vector2 = inp.get("man", Vector2.ZERO)
	if man != Vector2.ZERO:
		go = null
		return
	var dx: float = float(go.x) - P.x
	var dy: float = float(go.y) - P.y
	var d := U.hyp(dx, dy)
	if d < 70:
		toast(String(go.n) + " · vardın", "#a8e88a")
		go = null
		inp.x = 0.0
		inp.y = 0.0
		return
	inp.x = dx / d
	inp.y = dy / d

# ---------- aylık giriş takvimi ----------
static func month_days() -> int:
	var d := Time.get_date_dict_from_system()
	var m: int = int(d.month)
	if m == 2:
		var y: int = int(d.year)
		return 29 if (y % 4 == 0 and (y % 100 != 0 or y % 400 == 0)) else 28
	return 30 if m in [4, 6, 9, 11] else 31

## Ayın n. gün ödülü (1'den başlar). 7, 14, 21, 28 ve son gün büyük ödül.
static func login_r(n: int) -> Dictionary:
	var g: int = 250 + n * 60
	match n:
		7:
			return {"g": g * 2, "musk": 1, "yem": 10}
		14:
			return {"g": g * 2, "it": 2, "sh": 3}
		21:
			return {"g": g * 3, "pet": 1, "musk": 1}
		28:
			return {"g": g * 3, "it": 3, "sh": 5}
		29, 30, 31:
			if n == month_days():
				return {"g": g * 4, "pet": 2, "musk": 2}
	if n % 5 == 0:
		return {"g": g, "hp": 8, "mp": 8}
	if n % 3 == 0:
		return {"g": g, "yem": 5}
	return {"g": g}

static func login_big(n: int) -> bool:
	return n in [7, 14, 21, 28] or n == month_days()

func _month() -> String:
	return Time.get_date_string_from_system().substr(0, 7)

func login_check() -> void:
	if String(P.get("login_m", "")) != _month():
		P["login_m"] = _month()
		P["login_n"] = 0
	P["login_c"] = String(P.get("login_d", "")) == Time.get_date_string_from_system()
	P["login_s"] = int(P.get("login_n", 0)) + (0 if P.login_c else 1)

func login_can() -> bool:
	if P == null:
		return false
	if String(P.get("login_m", "")) != _month():
		return true
	return String(P.get("login_d", "")) != Time.get_date_string_from_system() and int(P.get("login_n", 0)) < month_days()

func claim_login() -> Dictionary:
	login_check()
	if not login_can():
		return {}
	var n: int = int(P.get("login_n", 0)) + 1
	var r: Dictionary = login_r(n)
	P["login_n"] = n
	P["login_d"] = Time.get_date_string_from_system()
	P["login_c"] = true
	P["login_s"] = n
	if r.has("g"):
		P.gold += login_gold(int(r.g))
	P.hpPot += int(r.get("hp", 0))
	P.mpPot += int(r.get("mp", 0))
	P.shards += int(r.get("sh", 0))
	if r.has("yem"):
		add_mat("yem", int(r.yem))
	if r.has("musk"):
		add_mat("musk", int(r.musk))
	if r.has("it"):
		var it = mk_item(U.pick(DB.SLOTS).k, P.lv, int(r.it), P.cls)
		if P.inv.size() < DB.BAG:
			P.inv.append(it)
	if r.has("pet"):
		give_pet(mk_pet(randi() % 10, int(r.pet), P.race))
	beep(1046, .4, "triangle", .06, 500)
	ev("save", {})
	return {"msg": str(n) + ". gün ödülü alındı!", "ok": true}

func login_gold(g: int) -> int:
	return int(round(g * (1.0 + P.lv * .15)))

# ---------- çanta ----------
func sort_bag() -> Dictionary:
	var order := {"sil": 0, "zir": 1, "kas": 2, "tak": 3}
	P.inv.sort_custom(func(a, b):
		if int(a.r) != int(b.r):
			return int(a.r) > int(b.r)
		if order.get(a.slot, 9) != order.get(b.slot, 9):
			return order.get(a.slot, 9) < order.get(b.slot, 9)
		if int(a.get("p", 0)) != int(b.get("p", 0)):
			return int(a.get("p", 0)) > int(b.get("p", 0))
		return int(a.il) > int(b.il))
	return _ok("Çanta sıralandı")
