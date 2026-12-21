extends RefCounted
## Oyun mantığının çekirdeği: durum, olaylar, varlıklar, savaş.
## Görüntüye hiç dokunmaz. Görüntü, "events" kuyruğundaki olayları okuyarak çizer.
## İleride çok oyunculu sürümde bu sınıf sunucuda çalışacak.

const W := DB.W
const CX := DB.CX
const CY := DB.CY
const TOWN_R := DB.TOWN_R

var world: World
var events: Array = []          # [[tür, veri], ...] görüntü ve arayüz için
var P = null                    # oyuncu sözlüğü (kaydedilen veri + anlık durum)
var inp = {"x": 0.0, "y": 0.0, "atk": false}

# ---------- dünya durumu ----------
var t = 0.0
var day = 30.0
var mobs: Array = []
var stones: Array = []
var proj: Array = []
var drops: Array = []
var zones: Array = []           # ok yağmuru gibi süreli alan hasarları
var boss = null
var next_stone = 20.0
var next_raid = 110.0
var control = 0.0
var bless_t = 0.0
var quest = null
var paused = false
var started = false
var pop_t = 0.0
var save_t = 10.0
var pet = null
var ong := []          # ongun taşlarının durumu (ırk savaşı)
var mk: Array = []
var cash = 0
var stock = null
var mk_t = 0.0
var mk_tick = 4.0
var full_t = 0.0
var mq = {"i": 0, "p": 0}
var bc = [0, 0, 0, 0, 0]
var chests: Array = []
var chest_t = 200.0
var mercs: Array = []
var war = null
var war_t = 300.0
var dg = null
var fish = null
var mine = null
var cam = {"x": DB.AX, "y": DB.AY}
var _uid = 1
var _iid = 0

func _init() -> void:
	world = World.new()
	_iid = int(Time.get_unix_time_from_system()) % 10000000

func uid() -> int:
	_uid += 1
	return _uid

# ---------- olaylar ----------
func ev(kind: String, d := {}) -> void:
	events.append([kind, d])

func toast(s: String, c := "#ffffff") -> void:
	ev("toast", {"t": s, "c": c})

func log_(s: String, c := "", ann := false) -> void:
	var d := {"t": s}
	if c != "":
		d["c"] = c
	if ann:
		d["ann"] = true
	ev("log", d)

func txt(x: float, y: float, s, c := "#ffffff", big := false) -> void:
	ev("txt", {"x": x, "y": y, "t": str(s), "c": c, "big": big})

func burst(x: float, y: float, c: String, n := 10, sp := 160.0, sz := 3.0) -> void:
	ev("burst", {"x": x, "y": y, "c": c, "n": n, "sp": sp, "sz": sz})

func fx(kind: String, x: float, y: float, o := {}) -> void:
	var d = {"type": kind, "x": x, "y": y, "life": .35}
	d.merge(o, true)
	ev("fx", d)

func beep(f: float, d := .08, type := "square", v := .05, slide := 0.0) -> void:
	ev("snd", {"f": f, "d": d, "w": type, "v": v, "s": slide})

func shake(v: float) -> void:
	ev("shake", {"v": v})

func town_name() -> String:
	if P == null:
		return "Köy"
	var i: int = world.town_at(P.x, P.y)
	return world.towns[i].name if i >= 0 else "Köy"

## Oyuncunun ırkına ait ongun sayısı
func og_count() -> int:
	if P == null:
		return 0
	var n := 0
	for o in ong:
		if int(o.own) == int(P.race):
			n += 1
	return n

func tip(k: String) -> void:
	if P == null or P.tips.has(k):
		return
	P.tips[k] = 1
	ev("tip", {"k": k})

# ---------- zaman ----------
func light() -> float:
	var d = day
	return 1.0 if d < 140 else (1.0 - (d - 140) / 20.0 if d < 160 else (0.0 if d < 225 else (d - 225) / 15.0))

func is_night() -> bool:
	return light() < .5

func in_town(o = null) -> bool:
	if o == null:
		o = P
	return world.town_at(o.x, o.y) >= 0

# ---------- oyuncu ----------
func new_player(nm: String, ban: int, cls: int, race := 0, gen := 0) -> Dictionary:
	return {"name": nm, "ban": ban, "cls": cls, "race": race, "gen": gen, "ogc": 0, "lv": 1, "xp": 0, "gold": 150, "hpPot": 5, "mpPot": 3, "shards": 0, "w": 0, "a": 0,
		"stones": 0, "bosses": 0, "raids": 0, "pet": false, "pets": [], "pet_on": "", "clan": "", "stall": [], "seen": 0.0, "login_d": "", "login_s": 0, "login_c": true, "titles": [], "wbk": 0, "arena": {}, "inv": [], "eq": {}, "horse": false, "at": {"guc": 0, "day": 0, "cev": 0, "zek": 0},
		"sp": 0, "kp": 0, "sl": [1, 1, 1], "kills": 0, "nk": 0, "msold": 0, "bk": {}, "ach": {}, "tips": {}, "time": 0.0, "mat": {}, "daily": null,
		"fishN": 0, "mineN": 0, "dgWin": 0, "warWin": 0, "title": "", "login_m": "", "login_n": 0, "kanal": 1, "kanal_set": false, "book": {}, "book_t": 0, "kt": {},
		"sk_set": 0, "sk_pick": [[0, 0, 0], [0, 0, 0]], "mount_lv": 0, "tut": 0, "tutf": {}, "ebuf": {}, "dfn": null, "dfk": 0, "crafted": 0}

func init_player(p: Dictionary) -> Dictionary:
	var defs = new_player(p.get("name", "Yolcu"), int(p.get("ban", 0)), int(p.get("cls", 0)), int(p.get("race", 0)), int(p.get("gen", 0)))
	for k in defs:
		if not p.has(k) or p[k] == null and k != "daily":
			p[k] = defs[k]
	for k in ["race", "gen", "ogc", "ban", "cls", "lv", "xp", "gold", "hpPot", "mpPot", "shards", "w", "a", "stones", "bosses", "raids", "sp", "kp", "kills", "nk", "msold", "fishN", "mineN", "dgWin", "warWin"]:
		p[k] = int(p[k])
	p.race = clampi(int(p.race), 0, 1)
	p.gen = clampi(int(p.gen), 0, 1)
	if not p.eq.has("sil") or p.eq.sil == null:
		p.eq["sil"] = mk_item_for("sil", 1, 0, p.cls, p.race)
	# eski kayıtlar: genel silah/zırh yuvası artık eşyanın kendi + seviyesi
	for it in p.inv + p.eq.values():
		if it != null:
			fix_item(it, p)
	if int(p.w) > 0 and p.eq.get("sil") != null:
		p.eq.sil.p = maxi(int(p.eq.sil.p), mini(DB.MAX_PLUS, int(p.w)))
	if int(p.a) > 0 and p.eq.get("zir") != null:
		p.eq.zir.p = maxi(int(p.eq.zir.p), mini(DB.MAX_PLUS, int(p.a)))
	p.w = 0
	p.a = 0
	# eski tilki yoldaş: ırkının ilk ganimetçi peti olarak gelir, oto toplaması açık
	if bool(p.get("pet", false)) and p.pets.is_empty():
		var op: Dictionary = mk_pet(4 if p.race == 0 else 8, 0, p.race)
		op.food = DB.FEED_AUTO
		p.pets.append(op)
		p.pet_on = op.id
	p.pet = false
	for pp in p.pets:
		pp.k = int(pp.k)
		pp.r = int(pp.r)
		pp.race = int(pp.race)
		pp.food = int(pp.food)
		pp.lv = int(pp.lv)
	var hm: Dictionary = world.home(p.race)
	p.merge({"mount": false, "zone": -9, "zt": 0.0, "lavaT": 0.0, "x": hm.x, "y": hm.y, "face": -PI / 2, "atkT": 0.0, "swing": 0.0,
		"skCd": [0.0, 0.0, 0.0], "buffs": {}, "walk": 0.0, "moving": 0, "dead": 0.0, "ivt": 0.0, "dash": null, "hurt": 0.0, "fa": "", "faS": 0.0, "healPw": 1.0,
		"combo": 0, "comboT": 0.0}, true)
	P = p
	p["st"] = stats()
	p.hp = p.st.maxHp
	p.mp = p.st.maxMp
	return p

func gear(p: Dictionary) -> Dictionary:
	var g = {"atk": 0.0, "hp": 0.0, "def": 0.0, "crit": 0.0, "aspd": 0.0, "spd": 0.0, "hpP": 0.0, "atkP": 0.0, "ls": 0.0, "mp": 0.0, "xp": 0.0, "gold": 0.0, "skp": 0.0,
		"defP": 0.0, "luck": 0.0, "enh": 0.0}
	for k in p.eq:
		var it = p.eq[k]
		if it == null:
			continue
		var pm: float = DB.PLUS_M[clampi(int(it.get("p", 0)), 0, DB.MAX_PLUS)]
		if it.slot == "sil" or it.slot == "eld":
			g.atk += it.base * pm
		elif it.has("base"):
			g.hp += it.base * pm
			g.def += it.get("def", 0) * pm
		for b in it.bon:
			var key: String = "hpP" if b[0] == "hp" else ("atkP" if b[0] == "atk" else b[0])
			g[key] += b[1]
		for c in it.get("sock", []):
			if c != null and DB.CRY.has(c):
				g[DB.CRY[c][0]] += DB.CRY[c][1]
	for pp in p.get("pets", []):
		if pp.id == p.get("pet_on", ""):
			g[pet_def(pp)[2]] += pet_bonus(pp)
	# takım bonusları
	var sc := {}
	for k in p.eq:
		var it = p.eq[k]
		if it != null and String(it.get("set", "")) != "":
			sc[it.set] = int(sc.get(it.set, 0)) + 1
	for s in sc:
		if DB.SETS.has(s):
			for e in DB.SETS[s].b:
				if sc[s] >= e[0]:
					for bk in e[1]:
						g[bk] += e[1][bk]
	# unvan bonusu
	var tt: String = String(p.get("title", ""))
	if tt != "":
		for u in DB.UNVAN:
			if u[0] == tt:
				for bk in u[4]:
					g[bk] += u[4][bk]
	_xbon(p, g)
	return g

## Alt sınıfta: seviye yolu ve koleksiyon kitabı bonusları
func _xbon(_p: Dictionary, _g: Dictionary) -> void: pass
## Alt sınıfta: kanal ve etkinlik çarpanları ("xp", "gold", "drop", "mob", "pen")
func rw_mul(_k: String) -> float: return 1.0
## Alt sınıfta: oto av oturumu ve koleksiyon sayaçları
func stat_hook(_k: String, _v = 0) -> void: pass
## Alt sınıfta: binek hız çarpanı (binek seviyesiyle artar)
func mount_mul() -> float: return 1.5

func stats(p = null) -> Dictionary:
	if p == null:
		p = P
	var c: Dictionary = DB.CLASSES[p.cls]
	var b: Dictionary = DB.BANNERS[p.ban]
	var L: int = p.lv
	var buffs: Dictionary = p.get("buffs", {})
	var wind: bool = buffs.get("wind", 0.0) > 0
	var rage: bool = buffs.get("rage", 0.0) > 0
	var g = gear(p)
	var A: Dictionary = p.at
	return {
		"maxHp": int(round(((c.hp + c.hpL * (L - 1)) * b.def + g.hp) * (1 + g.hpP / 100.0) * (1 + .025 * A.day))),
		"maxMp": int(round((c.mp + c.mpL * (L - 1)) * (1 + g.mp / 100.0) * (1 + .02 * A.zek))),
		"skm": (1 + .02 * A.zek) * (1 + g.skp / 100.0),
		"atk": (c.atk + c.atkL * (L - 1) + g.atk) * b.atk * (1 + g.atkP / 100.0) * (1 + .015 * A.guc) * (1.2 if rage else 1.0),
		"dr": 100.0 / (100.0 + g.def * (1 + g.defP / 100.0)),
		"spd": c.speed * b.spd * (1.35 if wind else 1.0) * (1 + g.spd / 100.0),
		"crit": .08 + (.3 if wind else 0.0) + g.crit / 100.0 + .003 * A.cev,
		"cd": c.cd * (.7 if wind else 1.0) / (1 + g.aspd / 100.0 + .005 * A.cev),
		"ls": g.ls / 100.0 + (.04 if rage else 0.0), "xpB": g.xp / 100.0 + og_count() * DB.ONGUN_B, "goldB": g.gold / 100.0 + og_count() * DB.ONGUN_B, "g": g}

func lv_mul(l: int) -> float:
	var d: int = l - P.lv
	return .2 if d <= -10 else (.5 if d <= -6 else (1.0 if d < 0 else 1.0 + minf(.5, d * .05)))

# ---------- varlıklar ----------
func mk_mob(type: String, x: float, y: float, lv: int, o := {}) -> Dictionary:
	var b: Dictionary = DB.MOBS[type]
	var n = (1.3 if is_night() else 1.0) * (rw_mul("mob") if dg == null else 1.0)
	var s = 1 + .34 * (lv - 1)
	var m = {"id": uid(), "type": type, "x": x, "y": y, "lv": lv, "hx": x, "hy": y, "r": b.r, "maxHp": int(round(b.hp * s * n)),
		"atk": b.atk * (1 + .24 * (lv - 1)) * n, "spd": b.spd, "xp": int(round(b.xp * (1 + .32 * (lv - 1)) * (1.5 if is_night() else 1.0))),
		"acd": U.rnd(.3, 1), "state": "idle", "wt": U.rnd(0, 2), "wa": null, "vx": 0.0, "vy": 0.0, "hit": 0.0, "slow": 0.0, "face": U.rnd(0, TAU),
		"swing": 0.0, "moving": 0, "ranged": b.get("ranged", false), "dead": false, "boss": false, "raid": false, "war": 0, "dg": 0,
		"ban": 0, "cls": 0, "name": b.name, "charge": null, "blink": null, "swv": null, "fb": 0.0, "ch": 0.0, "sp": 0.0}
	m.merge(o, true)
	m.hp = m.maxHp
	mobs.append(m)
	return m

func foes() -> Array:
	var a = []
	for m in mobs:
		if m.hp > 0 and not m.dead:
			a.append(m)
	for s in stones:
		if s.fall <= 0 and s.hp > 0:
			a.append(s)
	return a

func nearest(x: float, y: float, max_d: float, list = null):
	var best = null
	var bd = max_d
	for e in (list if list != null else foes()):
		var d: float = U.hyp(e.x - x, e.y - y) - e.r
		if d < bd:
			bd = d
			best = e
	return best

# ---------- yaratık kampları (7.8) ----------
## Her kampın durumu: kaç canavarı yaşıyor, ölenler ne zaman yeniden doğacak, şu an sahnede mi
var slot_st := {}

func slot_state(s: Dictionary) -> Dictionary:
	if not slot_st.has(s.id):
		slot_st[s.id] = {"alive": int(s.n), "resp": [], "on": false}
	return slot_st[s.id]

## Kamp oyuncuya yaklaşınca canavarları sahneye çıkar, uzaklaşınca kaldırır (sayısı korunur).
## Ölen her canavar kampın süresi dolunca aynı kampta yeniden doğar; oyuncu uzaktayken de süre işler.
func populate() -> void:
	var f = P if started and P != null else cam
	for m in mobs:
		if not m.has("slot") and U.dist(m, f) > 1600 and not m.boss and not m.has("og") and not m.has("ograid"):
			m.dead = true
	var live := {}
	for m in mobs:
		if m.has("slot") and not m.dead and m.hp > 0:
			live[m.slot] = int(live.get(m.slot, 0)) + 1
	for s in world.slots_near(f.x, f.y, 2000):
		var st: Dictionary = slot_state(s)
		if st.on:
			# sahnedeki sayı azaldıysa ölmüşler (kim öldürürse öldürsün): yeniden doğma sırasına yaz
			var c: int = int(live.get(s.id, 0))
			while c < int(st.alive):
				st.alive = int(st.alive) - 1
				st.resp.append(t + float(s.resp) * U.rnd(.85, 1.15))
		var i := 0
		while i < st.resp.size():
			if t >= float(st.resp[i]):
				st.resp.remove_at(i)
				st.alive = mini(int(st.alive) + 1, int(s.n))
				if st.on:
					slot_spawn(s, true)
			else:
				i += 1
		var d := U.hyp(s.x - f.x, s.y - f.y)
		if d < 1350 and not st.on:
			st.on = true
			for k in int(st.alive):
				slot_spawn(s, false)
		elif d > 1750 and st.on:
			st.on = false
			for m in mobs:
				if int(m.get("slot", -1)) == int(s.id):
					m.dead = true
	mobs = mobs.filter(func(m): return not m.dead)

## Kampın içinde bir canavar doğur (göl ve lav dışında); görünürse mor bir parıltıyla belirir
func slot_spawn(s: Dictionary, show: bool) -> void:
	for k in 8:
		var a := U.rnd(0, TAU)
		var rr := sqrt(randf()) * float(s.r)
		var x: float = s.x + cos(a) * rr
		var y: float = s.y + sin(a) * rr * .8
		if world.in_lake(x, y, 20) or world.in_lava(x, y, 10):
			continue
		mk_mob(String(s.type), x, y, int(s.lv) + (1 if is_night() else 0), {"slot": int(s.id), "sx": float(s.x), "sy": float(s.y), "sr": float(s.r)})
		if show:
			burst(x, y, "#c9b8ff", 12, 120, 3)
		return

func spawn_stone(ann: bool):
	for k in 30:
		var x: float
		var y: float
		if P != null and started and randf() < .55:
			var a = U.rnd(0, TAU)
			var d = U.rnd(450, 850)
			x = P.x + cos(a) * d
			y = P.y + sin(a) * d
		else:
			x = U.rnd(200, W - 200)
			y = U.rnd(200, W - 200)
		if x < 150 or y < 150 or x > W - 150 or y > W - 150 or world.near_town(x, y, 220) or not world.open_ground(x, y, 50) or world.in_lava(x, y, 60):
			continue
		var tr = world.tier_at(x, y)
		var L: Array = DB.TIER_LV[tr]
		var lv = U.ri(L[0], L[1])
		var s = {"id": uid(), "isStone": true, "x": x, "y": y, "lv": lv, "t": tr, "r": 30, "maxHp": int(round(270 * (1 + .35 * (lv - 1)))),
			"fall": 1.1 if ann else 0.0, "wave": 0, "pulse": 6.0, "hit": 0.0, "dead": false}
		s.hp = s.maxHp
		stones.append(s)
		if ann:
			toast("Gökten bir mühür taşı düştü!", "#d6a6ff")
			beep(140, .5, "sawtooth", .04, -80)
		return s
	return null

func stone_hit(s: Dictionary) -> void:
	var f: float = float(s.hp) / s.maxHp
	var want = 3 if f < .25 else (2 if f < .5 else (1 if f < .75 else 0))
	while s.wave < want:
		s.wave += 1
		for i in (3 if s.t > 0 else 2):
			var a = U.rnd(0, TAU)
			var m = mk_mob(U.pick(DB.TIER_MOBS[s.t]), s.x + cos(a) * 80, s.y + sin(a) * 60, maxi(1, s.lv - 1))
			m.state = "chase"
		burst(s.x, s.y - 50, "#c07bff", 16, 220, 3)
		log_("Taştan canavarlar çıktı!")

func spawn_boss(tr := 3, sx = null, sy = null) -> void:
	var type: String = DB.BOSS_T[tr]
	var x = CX + 900
	var y = CY
	if sx != null:
		var a = atan2(sy - P.y, sx - P.x)
		x = clampf(sx + cos(a) * 180, 120, W - 120)
		y = clampf(sy + sin(a) * 180, 120, W - 120)
	else:
		for k in 40:
			var a = U.rnd(0, TAU)
			var d = U.rnd(550, 800)
			var tx: float = P.x + cos(a) * d
			var ty: float = P.y + sin(a) * d
			if tx > 200 and ty > 200 and tx < W - 200 and ty < W - 200 and not world.near_town(tx, ty, 320):
				x = tx
				y = ty
				break
	var lv: int = DB.BOSS_LV[tr]
	var m = mk_mob(type, x, y, lv, {"boss": true, "fb": 3.0, "ch": 6.0, "sp": 8.0, "state": "chase"})
	var b: Dictionary = DB.MOBS[type]
	m.maxHp = int(round(b.hp * (1 + .22 * (lv - 1))))
	m.hp = m.maxHp
	m.atk = b.atk * (1 + .24 * (lv - 1))
	boss = m
	toast(b.name + " uyandı!", "#ff6b4a")
	log_("Haritadaki kırmızı işaret: " + b.name)
	shake(.4)
	beep(80, 1, "sawtooth", .07, -30)
	tip("boss")

func spawn_raid() -> void:
	if P == null or P.lv < 3 or in_town() or P.dead > 0:
		return
	var others = [0, 1, 2].filter(func(i): return i != P.ban)
	var bi: int = U.pick(others)
	var bn: Dictionary = DB.BANNERS[bi]
	var a = U.rnd(0, TAU)
	var x = clampf(P.x + cos(a) * 600, 150, W - 150)
	var y = clampf(P.y + sin(a) * 600, 150, W - 150)
	for i in 3:
		var cl = 1 if i == 2 else U.ri(0, 2)
		mk_mob("asker", x + U.rnd(-50, 50), y + U.rnd(-50, 50), maxi(1, P.lv + U.ri(-1, 1)), {"raid": true, "ban": bi, "cls": cl, "ranged": cl != 0, "state": "chase", "race": 1 - int(P.race),
			"name": bn.name.split(" ")[0] + " " + DB.title(1 - int(P.race), cl, 0)})
	toast(bn.name + " baskını!", bn.col)
	log_("Rakip sancak askerleri geliyor")
	beep(220, .4, "square", .05, 120)

func spawn_pet() -> void:
	var ap = active_pet()
	if ap == null:
		pet = null
		return
	pet = {"x": P.x - 30, "y": P.y + 12, "face": 0.0, "walk": 0.0, "bite": 0.0, "moving": 0, "k": ap.k, "race": ap.race, "r": ap.r, "id": ap.id}

# ---------- petler ----------
func mk_pet(k: int, r: int, race: int) -> Dictionary:
	_iid += 1
	return {"id": "p" + String.num_int64(_iid, 36), "k": k, "r": r, "race": race, "food": 0, "lv": 1,
		"f": {"gold": true, "pot": true, "0": true, "1": true, "2": true, "3": true, "mat": true}}

static func pet_def(p: Dictionary) -> Array:
	return DB.PETS[int(p.race)][int(p.k)]

static func pet_name(p: Dictionary) -> String:
	return DB.PET_R[int(p.r)].n + " " + pet_def(p)[1]

## Pet bonusu: taban × nadirlik × seviye (her seviye +%10)
static func pet_bonus(p: Dictionary) -> float:
	var d: Array = pet_def(p)
	return snappedf(float(d[3]) * DB.PET_R[int(p.r)].m * (1.0 + .1 * (int(p.lv) - 1)), .1)

func active_pet():
	if P == null:
		return null
	for p in P.pets:
		if p.id == P.pet_on:
			return p
	return null

func roll_pet(boost := 0) -> Dictionary:
	var w = [[86, 12.5, 1.5], [70, 25, 5], [50, 38, 12]][mini(2, boost)]
	var x = U.rnd(0, 100)
	var r := 0
	if x >= w[0]:
		r = 1 if x < w[0] + w[1] else 2
	return mk_pet(randi() % 10, r, P.race)

func give_pet(p: Dictionary) -> bool:
	if P.pets.size() >= DB.MAX_PETS:
		var g: int = DB.PET_R[int(p.r)].price / 4
		P.gold += g
		log_("Pet yuvası dolu: " + pet_name(p) + " " + U.fmt(g) + " altına satıldı")
		return false
	P.pets.append(p)
	if active_pet() == null:
		P.pet_on = p.id
		spawn_pet()
	toast("Yeni pet: " + pet_name(p), DB.PET_R[int(p.r)].c)
	if int(p.r) == 2:
		beep(988, .5, "triangle", .06, 600)
	ev("save", {})
	return true

# ---------- savaş ----------
func hurt(e: Dictionary, mult: float, o := {}) -> void:
	if P == null or e.hp <= 0 or e.dead:
		return
	var st: Dictionary = P.st
	var crit = randf() < st.crit
	var d: float = st.atk * mult * U.rnd(.85, 1.15) * (1.8 if crit else 1.0)
	if float(e.get("shk", 0.0)) > 0:
		d *= 1.15
	if float(e.get("frz", 0.0)) > 0:
		d *= 1.2
	e.hp -= d
	e.hit = .12
	if st.ls > 0:
		P.hp = minf(st.maxHp, P.hp + d * st.ls)
	var is_stone: bool = e.get("isStone", false)
	if not is_stone:
		if o.has("kb") and not e.boss:
			var a = atan2(e.y - P.y, e.x - P.x)
			e.vx += cos(a) * o.kb
			e.vy += sin(a) * o.kb
		if o.has("slow"):
			e.slow = o.slow
		e.state = "chase"
	txt(e.x + U.rnd(-8, 8), e.y, int(round(d)), "#ffd34d" if crit else "#ffffff", crit)
	burst(e.x, e.y, "#c07bff" if is_stone else "#fff4e0", 8 if crit else 4, 140, 2.5)
	fx("spark", e.x, e.y, {"life": .22, "R": 40 if crit else 26, "col": "#ffd34d" if crit else "#fff4e0"})
	beep(520 if crit else 300, .05, "square", .025, -120)
	beep(0, .06 if crit else .04, "noise", .05 if crit else .03)
	if crit or o.get("heavy", false):
		ev("hitstop", {"t": .07 if crit else .05})
		if crit:
			shake(.12)
	ev("hit", {"id": e.id})
	if not is_stone and String(o.get("el", "")) != "":
		el_apply(e, d, String(o.el))
	if e.hp <= 0:
		if is_stone:
			break_stone(e)
		else:
			kill_mob(e)
	elif is_stone:
		stone_hit(e)

## Element etkileri: ateş yanma, buz don, yıldırım şok ve sıçrama, zehir yığını.
func el_apply(e: Dictionary, d: float, el: String) -> void:
	match el:
		"fire":
			e["brn_n"] = mini(5, int(e.get("brn_n", 0)) + 1) if float(e.get("brn_t", 0.0)) > 0 else 1
			e["brn_t"] = 4.0
			e["brn_d"] = maxf(float(e.get("brn_d", 0.0)) if float(e.get("brn_t", 0.0)) > 0 else 0.0, d * .06)
		"poison":
			e["psn_n"] = mini(6, int(e.get("psn_n", 0)) + 1) if float(e.get("psn_t", 0.0)) > 0 else 1
			e["psn_t"] = 5.0
			e["psn_d"] = maxf(float(e.get("psn_d", 0.0)), d * .05)
		"ice":
			e.slow = maxf(float(e.slow), 2.0)
			e["ice_c"] = int(e.get("ice_c", 0)) + 1
			if e.ice_c >= 3 and float(e.get("frz", 0.0)) <= 0:
				e.ice_c = 0
				e["frz"] = .5 if e.boss else 1.2
				txt(e.x, e.y - 20, "Dondu", "#9fe0ff")
		"shock":
			e["shk"] = 5.0
			var n := 0
			for o in foes():
				if n >= 2:
					break
				if o.id == e.id or o.get("isStone", false) or o.hp <= 0:
					continue
				if U.hyp(o.x - e.x, o.y - e.y) < 140:
					n += 1
					fx("spark", o.x, o.y, {"life": .25, "R": 30, "col": "#ffe066"})
					o.hp -= d * .3
					o.hit = .12
					o["shk"] = maxf(float(o.get("shk", 0.0)), 2.5)
					txt(o.x, o.y, int(round(d * .3)), "#ffe066")
					if o.hp <= 0:
						kill_mob(o)

## Süreli element hasarları (yanma ve zehir) ve durum süreleri. Canavar ölürse true.
func el_tick(m: Dictionary, dt: float) -> bool:
	if m.has("shk") and m.shk > 0:
		m.shk -= dt
	if m.has("frz") and m.frz > 0:
		m.frz -= dt
	var dmg := 0.0
	if float(m.get("brn_t", 0.0)) > 0:
		m.brn_t -= dt
		dmg += m.brn_n * m.brn_d * dt * (1.25 if m.hp < m.maxHp * .3 else 1.0)
	if float(m.get("psn_t", 0.0)) > 0:
		m.psn_t -= dt
		dmg += m.psn_n * m.psn_d * dt
	if dmg <= 0:
		return false
	m.hp -= dmg
	m["dot_a"] = float(m.get("dot_a", 0.0)) + dmg
	m["dot_k"] = float(m.get("dot_k", 0.0)) - dt
	if m.dot_k <= 0:
		m.dot_k = 1.0
		txt(m.x + U.rnd(-10, 10), m.y, int(round(m.dot_a)), "#ff9a3d" if float(m.get("brn_t", 0.0)) > 0 else "#8ee06a")
		m.dot_a = 0.0
	if m.hp <= 0 and not m.dead and P != null:
		kill_mob(m)
		return true
	return false

func aoe(x: float, y: float, R: float, mult: float, o := {}) -> void:
	for e in foes():
		if U.hyp(e.x - x, e.y - y) < R + e.r:
			hurt(e, mult, o)

func hurt_p(amount: float) -> void:
	if P == null or P.dead > 0 or P.ivt > 0 or P.dash != null or in_town():
		return
	var d: float = amount * P.st.dr * (.5 if P.buffs.get("iron", 0.0) > 0 else 1.0) * U.rnd(.9, 1.1)
	if float(P.buffs.get("mshield", 0.0)) > 0 and P.mp > 0:
		var ab: float = minf(d * .5, P.mp)
		P.mp -= ab
		d -= ab
	P.hp -= d
	P.hurt = .15
	if P.hp > 0 and P.hp < P.st.maxHp * .35:
		tip("lowhp")
	txt(P.x, P.y, int(round(d)), "#ff6b6b")
	beep(140, .08, "square", .03, -40)
	ev("phit", {})
	if P.hp <= 0 and dg != null and dg.get("arena", false):
		# arenada ölüm yok: yenilgi sayılır, ceza yok
		P.hp = 1
		arena_end(false, "Arenada yenildin")
		return
	if P.hp <= 0:
		P.hp = 0
		P.dead = 3.0
		P.mount = false
		fish = null
		mine = null
		inp.atk = false
		toast("Yenildin… köyde dirileceksin", "#ff8a8a")
		var pen: float = rw_mul("pen")
		var loss = int(floor(U.xp_need(P.lv) * .05 * pen))
		P.xp = maxi(0, P.xp - loss)
		if loss > 0:
			log_(str(loss) + " XP kaybettin")
		if pen > 2.0:
			var gl: int = int(floor(P.gold * .03))
			P.gold -= gl
			if gl > 0:
				log_("Kıyamet: " + U.fmt(gl) + " altın kaybettin")
		stat_hook("death")
		for m in mobs:
			if m.state == "chase" and not m.boss:
				m.state = "return"

func gain_xp(v: float) -> void:
	var g = int(round(v * (1.5 if bless_t > 0 else 1.0) * (1 + P.st.xpB)))
	P.xp += g
	stat_hook("xp", g)
	while P.lv < DB.MAX_LV and P.xp >= U.xp_need(P.lv):
		P.xp -= U.xp_need(P.lv)
		P.lv += 1
		P.sp += 3
		P.kp += 1
		tip("stat")
		P.st = stats()
		P.hp = P.st.maxHp
		P.mp = P.st.maxMp
		toast("Seviye " + str(P.lv) + "!", "#f2c94c")
		fx("lvl", P.x, P.y, {"life": 1.2})
		beep(660, .3, "triangle", .06, 400)
		for s in DB.CLASSES[P.cls].sk:
			if s.lv == P.lv:
				log_("Yeni beceri açıldı: " + s.n)
		if P.lv == 4 and P.pets.is_empty():
			var np: Dictionary = mk_pet(randi() % 10, 0, P.race)
			P.pets.append(np)
			P.pet_on = np.id
			spawn_pet()
			toast("Yeni pet: " + pet_name(np), DB.PET_R[0].c)
			log_("Petini " + str(DB.FEED_AUTO) + " kez besle, yerdeki ganimeti kendisi toplasın.")
		ev("save", {})
	if P.lv >= DB.MAX_LV:
		while P.xp >= U.xp_need(DB.MAX_LV):
			P.xp -= U.xp_need(DB.MAX_LV)
			P.sp += 1
			toast("Ustalık! +1 durum puanı", "#f2c94c")

func drop(x: float, y: float, type: String, v) -> void:
	var a = U.rnd(0, TAU)
	var s = U.rnd(40, 110)
	drops.append({"id": uid(), "x": x, "y": y, "type": type, "v": v, "vx": cos(a) * s, "vy": sin(a) * s, "z": 0.0, "vz": U.rnd(160, 240), "age": 0.0, "dead": false})

func pickup(d: Dictionary) -> void:
	if d.dead:
		return
	d.dead = true
	match d.type:
		"gold":
			var g = int(round(d.v * (1 + P.st.goldB)))
			P.gold += g
			stat_hook("gold", g)
			txt(d.x, d.y, "+" + str(g), "#f2c94c")
		"item":
			if P.inv.size() >= DB.BAG:
				d.dead = false
				if full_t <= 0:
					full_t = 2.5
					txt(P.x, P.y, "Çanta dolu", "#ff8a8a")
					log_("Çanta dolu: sat ya da pazara koy")
				return
			P.inv.append(d.v)
			tip("item")
			if d.v.r >= 1:
				q_prog("item")
			txt(d.x, d.y, d.v.name, DB.RAR[d.v.r].c, d.v.r >= 2)
			log_(DB.RAR[d.v.r].n + " eşya: " + d.v.name)
			ev("bag_new", {})
			if d.v.r == 3:
				toast("Efsanevi eşya!", DB.RAR[3].c)
				beep(988, .5, "triangle", .06, 600)
		"pet":
			give_pet(d.v)
			txt(d.x, d.y, pet_name(d.v), DB.PET_R[int(d.v.r)].c, true)
		"hp":
			P.hpPot += d.v
			txt(d.x, d.y, "+Kırmızı iksir", "#ff8a8a")
		"mp":
			P.mpPot += d.v
			txt(d.x, d.y, "+Mavi iksir", "#8ab8ff")
		"mat":
			add_mat(d.v)
			txt(d.x, d.y, "+" + DB.MATS[d.v][0], DB.MATS[d.v][1], d.v == "efsun" or d.v == "kitap")
		_:
			P.shards += d.v
			txt(d.x, d.y, "+Mühür parçası", "#d6a6ff", true)
			log_("Mühür parçası buldun")
	beep(880 if d.type == "gold" else 1200, .05, "triangle", .03, 200)

func check_control() -> void:
	if control >= 100:
		control = 0
		bless_t = 120
		toast("Sancak Bereketi! 2 dk +%50 XP", DB.BANNERS[P.ban].col)
		log_("Bölge senin sancağının oldu")
		beep(523, .5, "triangle", .06, 520)

## 8.1 Panoda bu malzeme isteniyor mu (Sim'de gerçek hali)
func pano_wants(_m: String) -> bool:
	return false

func kill_mob(m: Dictionary) -> void:
	m.dead = true
	var b: Dictionary = DB.MOBS[m.type]
	var n = (1.5 if is_night() else 1.0) * rw_mul("gold")
	gain_xp(m.xp * lv_mul(m.lv) * rw_mul("xp"))
	stat_hook("kill", m.type)
	var dk: float = rw_mul("drop")
	P.kills += 1
	if is_night():
		P.nk += 1
	if m.boss and m.type in DB.BOSS_T:
		P.bk[m.type] = 1
	d_prog("kill")
	m.charge = null
	m.blink = null
	m.slow = 0
	ev("die", {"id": m.id})
	drop(m.x, m.y, "gold", maxi(1, int(round(U.ri(b.gold[0], b.gold[1]) * (1 + .2 * (m.lv - 1)) * n))))
	if randf() < .08:
		drop(m.x, m.y, "hp", 1)
	if randf() < .05:
		drop(m.x, m.y, "mp", 1)
	if not m.boss and randf() < (.3 if m.raid else .07) * dk:
		drop(m.x, m.y, "item", roll_item(m.lv, 1 if m.raid or world.tier_at(m.x, m.y) >= 3 else 0))
	if not m.boss and randf() < (.02 if m.raid else .004) * minf(dk, 2.0):
		drop(m.x, m.y, "pet", roll_pet(0))
	if randf() < .035:
		drop(m.x, m.y, "mat", "yem")
	# 8.1 canavar malzemesi (panoda isteniyorsa daha sık düşer)
	var mm: String = String(DB.MOB_MAT.get(m.type, ""))
	if mm != "" and not m.boss and randf() < (DB.MAT_DROP_Q if pano_wants(mm) else DB.MAT_DROP) * minf(dk, 1.5):
		drop(m.x, m.y, "mat", mm)
	if m.raid:
		control = minf(100, control + 5)
		P.raids += 1
		q_prog("raid")
		if randf() < .4:
			drop(m.x, m.y, "shard", 1)
		check_control()
	if m.boss:
		if m.get("wb", false):
			wb_reward(m)
		boss = null
		P.bosses += 1
		var T: int = DB.BOSS_T.find(m.type)
		for i in 6:
			drop(m.x, m.y, "gold", int(round(U.ri(b.gold[0], b.gold[1]) * (1 + .1 * (m.lv - 1)) / 6.0)))
		for i in T + 1:
			drop(m.x, m.y, "shard", 1)
		drop(m.x, m.y, "hp", 3)
		drop(m.x, m.y, "mp", 2)
		drop(m.x, m.y, "item", roll_item(m.lv, mini(3, T + 2)))
		if T >= 1:
			drop(m.x, m.y, "item", roll_item(m.lv, T + 1))
		drop(m.x, m.y, "mat", "kitap")
		drop(m.x, m.y, "mat", "efsun")
		if randf() < .3:
			drop(m.x, m.y, "pet", roll_pet(mini(2, 1 + T / 2)))
		toast(b.name + " yenildi!", "#ffb35c")
		shake(.8)
		q_prog("boss")
		mq_prog("boss", m.type)
		ev("save", {})
	burst(m.x, m.y, "#ff7a3d" if m.boss else b.body, 60 if m.boss else 14, 360 if m.boss else 200, 5 if m.boss else 3.5)
	q_prog("kill", m.type)
	if not m.boss:
		mq_prog("killany")
		if is_night():
			q_prog("night")

func break_stone(s: Dictionary) -> void:
	s.dead = true
	var n = 1.5 if is_night() else 1.0
	gain_xp(80 * (1 + .45 * (s.lv - 1)) * n)
	for i in 5:
		drop(s.x, s.y, "gold", int(round(U.ri(8, 16) * (1 + .25 * (s.lv - 1)) * n)))
	# Ayaz Ufku (5. bölge) da sayılır: eskiden yalnız 4 bölgelik tablo vardı ve orada taş kırınca ödül kesiliyordu
	if randf() < [.4, .7, 1.0, 1.0, 1.0][clampi(int(s.t), 0, 4)]:
		drop(s.x, s.y, "shard", 1)
	if s.t >= 2 and randf() < .5:
		drop(s.x, s.y, "shard", 1)
	if s.t >= 3:
		drop(s.x, s.y, "shard", 1)
	drop(s.x, s.y, "item", roll_item(s.lv, 2 if s.t >= 2 else 1))
	if randf() < .25:
		drop(s.x, s.y, "mat", rnd_cry())
	if randf() < .08:
		drop(s.x, s.y, "mat", "efsun")
	if randf() < .06:
		drop(s.x, s.y, "pet", roll_pet(1 if s.t >= 2 else 0))
	d_prog("stone")
	drop(s.x, s.y, "hp" if randf() < .5 else "mp", 1)
	P.stones += 1
	control = minf(100, control + 10)
	q_prog("stone")
	burst(s.x, s.y, "#c07bff", 40, 320, 4)
	burst(s.x, s.y, "#2a2233", 20, 240, 5)
	shake(.5)
	fx("ring", s.x, s.y, {"life": .6, "R": 180, "col": "#c07bff"})
	ev("stone_break", {"id": s.id})
	toast("Mühür taşı kırıldı!", "#d6a6ff")
	beep(90, .6, "sawtooth", .06, -40)
	bc[s.t] += 1
	if bc[s.t] >= 4 and boss == null:
		bc[s.t] = 0
		spawn_boss(s.t, s.x, s.y)
	mq_prog("stone")
	check_control()

# Alt sınıfta tanımlananlar (burada boş gövde):
func q_prog(_k: String, _m := "") -> void: pass
func mq_prog(_k: String, _v := "") -> void: pass
func d_prog(_k: String, _n := 1) -> void: pass
func add_mat(_k: String, _n := 1) -> void: pass
func rnd_cry() -> String: return "kr_k"
func roll_item(_lv: int, _boost := 0) -> Dictionary: return {}
func mk_item(_slot: String, _il: int, _r: int, _cls: int) -> Dictionary: return {}
func wb_reward(_m: Dictionary) -> void: pass
func arena_end(_win: bool, _msg := "") -> void: pass
func upd_arena(_dt: float) -> void: pass
func mk_item_for(_slot: String, _il: int, _r: int, _cls: int, _race: int) -> Dictionary: return {}
func fix_item(_it: Dictionary, _p: Dictionary) -> void: pass
