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
	g.hpP += DB.MOUNT_HP * int(p.get("mount_lv", 0))
	var eb = p.get("ebuf")
	if eb is Dictionary:
		if float(eb.get("kudret", 0.0)) > 0:
			g.atkP += 15
		if float(eb.get("kalkan", 0.0)) > 0:
			g.defP += 25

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
			for s in ["zir", "kas", "tak", "eld", "ciz", "yuz", "kup"]:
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
	tut_flag("book")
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
	tut_flag("goto")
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

# ---------- beceri seçimi ----------
func sk_pick(i: int, k: int) -> Dictionary:
	i = clampi(i, 0, 2)
	k = clampi(k, 0, 1)
	if k == 1 and P.lv < int(DB.SK_ALT[P.cls][i].lv):
		return _bad(DB.SK_ALT[P.cls][i].n + " Lv." + str(DB.SK_ALT[P.cls][i].lv) + "'de açılır")
	if not (P.get("sk_pick") is Array) or P.sk_pick.size() < 2:
		P["sk_pick"] = [[0, 0, 0], [0, 0, 0]]
	P.sk_pick[clampi(int(P.get("sk_set", 0)), 0, 1)][i] = k
	P.skCd[i] = maxf(P.skCd[i], 1.0)
	var d: Dictionary = skd(i)
	return _ok(String(d.n) + " seçildi")

func sk_set(s: int) -> Dictionary:
	P["sk_set"] = clampi(s, 0, 1)
	return _ok("Beceri seti " + str(P.sk_set + 1))

# ---------- üretim ----------
static func recipe(id: String) -> Array:
	for r in DB.RECIPES:
		if r[0] == id:
			return r
	return []

func can_craft(r: Array) -> bool:
	if P.gold < int(r[4]):
		return false
	for k in r[3]:
		if int(P.mat.get(k, 0)) < int(r[3][k]):
			return false
	return true

func craft(id: String, slot := "") -> Dictionary:
	var r: Array = recipe(id)
	if r.is_empty():
		return {}
	if not can_craft(r):
		return _bad("Malzeme ya da altın yetmiyor")
	var out: Dictionary = r[5]
	if out.has("it"):
		if P.inv.size() >= DB.BAG:
			return _bad("Çanta dolu")
		var ok := false
		for s in DB.SLOTS:
			if s.k == slot:
				ok = true
		if not ok:
			slot = U.pick(DB.SLOTS).k
	P.gold -= int(r[4])
	for k in r[3]:
		P.mat[k] = int(P.mat.get(k, 0)) - int(r[3][k])
		if P.mat[k] <= 0:
			P.mat.erase(k)
	var msg := String(r[1]) + " üretildi"
	if out.has("hp"):
		P.hpPot += int(out.hp)
	elif out.has("mp"):
		P.mpPot += int(out.mp)
	elif out.has("mat"):
		add_mat(String(out.mat[0]), int(out.mat[1]))
	elif out.has("it"):
		var it: Dictionary = mk_item(slot, P.lv, int(out.it), P.cls)
		P.inv.append(it)
		ev("bag_new", {})
		msg = iname(it) + " üretildi"
	P["crafted"] = int(P.get("crafted", 0)) + 1
	tut_flag("craft")
	beep(660, .25, "triangle", .05, 300)
	fx("ring", P.x, P.y, {"life": .5, "R": 60, "col": "#f2c94c"})
	return _ok(msg)

## İksir kullan: Kudret ve Kalkan iksiri 10 dakika
func use_elx(k: String) -> Dictionary:
	if not k in ["kudret", "kalkan"] or int(P.mat.get(k, 0)) <= 0:
		return {}
	P.mat[k] -= 1
	if P.mat[k] <= 0:
		P.mat.erase(k)
	if not (P.get("ebuf") is Dictionary):
		P["ebuf"] = {}
	P.ebuf[k] = DB.ELX_T
	P.st = stats()
	beep(784, .3, "sine", .05, 300)
	return _ok(DB.MATS[k][0] + " içildi: 10 dakika")

# ---------- define avı ----------
func define_start() -> Dictionary:
	if int(P.mat.get("harita", 0)) <= 0:
		return _bad("Hazine Haritan yok")
	if P.get("dfn") != null:
		return _bad("Zaten bir definenin peşindesin: altın oku takip et")
	var px: float = P.x
	var py: float = P.y
	for k in 60:
		var a := U.rnd(0, TAU)
		var d := U.rnd(700, 1400)
		var tx: float = px + cos(a) * d
		var ty: float = py + sin(a) * d
		if tx < 200 or ty < 200 or tx > W - 200 or ty > W - 200 or world.near_town(tx, ty, 300) or not world.open_ground(tx, ty, 60):
			continue
		P.mat.harita -= 1
		if P.mat.harita <= 0:
			P.mat.erase("harita")
		P["dfn"] = {"x": tx, "y": ty, "g": false, "t": world.tier_at(tx, ty)}
		toast("Hazine haritası açıldı! Altın ok defineyi gösteriyor", "#f2c94c")
		log_("Define " + DB.TIER_NAMES[clampi(int(P.dfn.t), 0, 4)] + "'nda. Yanına gidip Kaz'a dokun.", "#f2c94c")
		return {"close": true}
	return _bad("Burada harita okunmuyor, biraz yürü ve yeniden dene")

func define_near() -> bool:
	var D = P.get("dfn")
	return D != null and U.hyp(float(D.x) - P.x, float(D.y) - P.y) < 70

func define_dig() -> Dictionary:
	var D = P.get("dfn")
	if D == null or not define_near():
		return {}
	for m in mobs:
		if m.get("dfg", false) and not m.dead:
			return _bad("Önce define bekçilerini yen")
	if not bool(D.g) and randf() < .55:
		D.g = true
		var tr: int = clampi(int(D.t), 0, 4)
		var L: Array = DB.TIER_LV[tr]
		var lv: int = clampi(maxi(P.lv, L[0]), L[0], L[1] + 4)
		for i in 3:
			var a := U.rnd(0, TAU)
			mk_mob(U.pick(DB.TIER_MOBS[tr]), D.x + cos(a) * 90, D.y + sin(a) * 90, lv, {"dfg": true, "state": "chase", "name": "Define Bekçisi"})
		toast("Define bekçileri uyandı!", "#ff8a6b")
		shake(.3)
		return {}
	var g: int = int(round(DB.DEF_GOLD * (1.0 + P.lv * .25) * rw_mul("gold")))
	for i in 5:
		drop(D.x, D.y, "gold", g / 5)
	drop(D.x, D.y, "item", roll_item(P.lv, 2))
	if randf() < .5:
		drop(D.x, D.y, "item", roll_item(P.lv, 2 if randf() < .8 else 3))
	drop(D.x, D.y, "mat", "efsun")
	drop(D.x, D.y, "shard", 1)
	if randf() < .3:
		drop(D.x, D.y, "mat", "musk")
	if randf() < .15:
		drop(D.x, D.y, "pet", roll_pet(1))
	if randf() < .25:
		drop(D.x, D.y, "mat", "harita")
	P["dfn"] = null
	P["dfk"] = int(P.get("dfk", 0)) + 1
	burst(D.x, D.y, "#f2c94c", 40, 260, 4)
	fx("boom", D.x, D.y, {"life": .5, "R": 90, "col": "#ffd34d"})
	toast("Define bulundu!", "#ffd34d")
	beep(988, .5, "triangle", .06, 600)
	return {}

func cur_action():
	var ca = super()
	# define yerinde durunca kazmak önce gelir (yakındaki cevher, balık ya da sandık yerine)
	if P != null and started and dg == null and P.dead <= 0 and fish == null and mine == null and define_near() and (ca == null or not String(ca.a).begins_with("talk:")):
		return {"l": "Defineyi kaz", "a": "dig", "hot": true}
	if P != null and started and P.dead <= 0 and near_anit() != null and fish == null and mine == null:
		if ca == null or String(ca.a).begins_with("talk:"):
			return {"l": "Anıt: Işınlan", "a": "anit", "hot": false}
	# 8.1 Görev Panosu
	if P != null and started and P.dead <= 0 and fish == null and mine == null and call("near_board") != null:
		if ca == null or String(ca.a).begins_with("talk:"):
			var rd: int = int(call("pano_ready"))
			return {"l": "Görev Panosu" + (" (" + str(rd) + " hazır)" if rd > 0 else ""), "a": "pano", "hot": rd > 0}
	return ca

# ---------- binek ----------
func mount_up() -> Dictionary:
	if not P.horse:
		return _bad("Önce bir binek kurt al")
	var lv: int = int(P.get("mount_lv", 0))
	if lv >= DB.MOUNT_MAX:
		return _bad("Binek en üst seviyede")
	var c: Array = DB.mount_cost(lv + 1)
	if P.gold < int(c[0]) or int(P.mat.get("yem", 0)) < int(c[1]):
		return _bad("Altın ya da Pet Yemi yetmiyor")
	P.gold -= int(c[0])
	P.mat.yem -= int(c[1])
	if P.mat.yem <= 0:
		P.mat.erase("yem")
	P["mount_lv"] = lv + 1
	P.st = stats()
	beep(659, .35, "triangle", .05, 400)
	return _ok("Binek seviye " + str(lv + 1) + ": hız +%" + str(int(round(DB.MOUNT_SPD * (lv + 1) * 100))) + ", can +%" + str(snappedf(DB.MOUNT_HP * (lv + 1), .1)))

func mount_mul() -> float:
	return 1.5 + DB.MOUNT_SPD * int(P.get("mount_lv", 0)) if P != null else 1.5

# ---------- ilk adımlar ----------
func tut_flag(k: String) -> void:
	if P == null or int(P.get("tut", 0)) >= DB.TUT.size():
		return
	if not (P.get("tutf") is Dictionary):
		P["tutf"] = {}
	P.tutf[k] = true
	var i: int = int(P.get("tut", 0))
	while i < DB.TUT.size() and P.tutf.has(DB.TUT[i][2]):
		var e: Array = DB.TUT[i]
		P.gold += int(e[3])
		toast("İlk Adımlar: " + e[0] + " tamam! +" + U.fmt(int(e[3])) + " altın", "#7dd3ff")
		i += 1
		if i >= DB.TUT.size():
			add_mat("musk", 1)
			log_("İlk Adımlar bitti: Koruma Muskası kazandın", "#7dd3ff")
	P["tut"] = i

func tut_text() -> String:
	var i: int = int(P.get("tut", 0)) if P != null else 99
	if i >= DB.TUT.size():
		return ""
	return "İlk Adımlar " + str(i + 1) + "/" + str(DB.TUT.size()) + ": " + DB.TUT[i][1]

# ---------- 7.1 zamanlayıcıları ----------
func upd_x(dt: float) -> void:
	var eb = P.get("ebuf")
	if eb is Dictionary and not eb.is_empty():
		for k in eb.keys():
			eb[k] -= dt
			if eb[k] <= 0:
				eb.erase(k)
				log_(DB.MATS[k][0] + " etkisi bitti")

# ---------- ışınlanma anıtı ----------
func near_anit():
	if P == null or dg != null:
		return null
	for an in world.anit:
		if int(an.race) == int(P.race) and U.hyp(an.x - P.x, an.y - P.y) < 90:
			return an
	return null

## Anıttan ışınlanılabilecek yerler: [kimlik, ad, x, y, renk, açıklama]
func tp_list() -> Array:
	var out := []
	var W2: Array = world.wps[clampi(int(P.race), 0, 1)]
	for t in W2.size():
		var w: Dictionary = W2[t]
		var names := []
		for k in DB.TIER_MOBS[t]:
			names.append(DB.MOBS[k].name)
		out.append(["z" + str(t), DB.TIER_NAMES[t], w.x, w.y, DB.TIER_COL[t], "Lv." + str(DB.TIER_LV[t][0]) + "-" + str(DB.TIER_LV[t][1]) + " · " + ", ".join(names)])
	out.append(["han", "Tarafsız Han", world.towns[2].x + 60, world.towns[2].y + 215, "#e8d39a", "Kanlı Geçit'in ortası · iki ırka açık, Hancı'dan iksir"])
	out.append(["war", "Savaş Meydanı", world.warp.x, world.warp.y + 120, "#ffb35c", "Kanlı Geçit · sancak savaşının yeri" + (" · şu an savaş var!" if war != null else "")])
	var wbs = get("wb")
	if wbs is Dictionary and String(wbs.st) == "live":
		out.append(["wb", "Dünya boss'u", float(wbs.x) + 160, float(wbs.y) + 120, "#ff9a3d", String(call("wb_place")) + " · boss'un yanına"])
	for o in ong:
		if int(o.own) == int(P.race):
			out.append(["og" + str(o.id), String(o.name) + " ongunu", o.x, o.y + 90, DB.RACES[int(P.race)].col, "Irkının ongun taşı"])
	return out

func teleport(id: String, _n := 0) -> Dictionary:
	if near_anit() == null:
		return _bad("Işınlanmak için köyündeki anıtın yanında ol")
	for e in tp_list():
		if e[0] == id:
			fx("ring", P.x, P.y, {"life": .6, "R": 70, "col": "#7dd3ff"})
			burst(P.x, P.y, "#9fe0ff", 24, 220, 3)
			P.x = float(e[2])
			P.y = float(e[3])
			P.mount = false
			cam.x = P.x
			cam.y = P.y
			go = null
			auto_tgt = null
			auto_home = Vector2(P.x, P.y)
			inp.x = 0.0
			inp.y = 0.0
			P.ivt = maxf(float(P.ivt), 2.0)
			fx("ring", P.x, P.y, {"life": .8, "R": 90, "col": "#7dd3ff"})
			burst(P.x, P.y, "#9fe0ff", 30, 240, 3)
			beep(880, .35, "sine", .05, 600)
			toast("Işınlandın: " + String(e[1]), "#9fe0ff")
			ev("teleport", {})
			return {"close": true}
	return {}
