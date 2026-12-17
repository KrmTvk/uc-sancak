extends "res://src/core/sim_act.gd"
## Görevler, eşyalar, pazar, malzemeler, günlükler, sandıklar, balık/maden,
## paralı askerler, sancak savaşı ve Mühür Kulesi zindanı.

# ---------- yan görevler ----------
func new_quest() -> void:
	var l: int = P.lv
	var tier = 0 if l < 6 else (1 if l < 13 else (2 if l < 22 else 3))
	var o = [{"k": "kill", "m": U.pick(DB.TIER_MOBS[tier]), "n": U.ri(6, 10)}, {"k": "stone", "n": U.ri(1, 2)}, {"k": "up", "n": 1},
		{"k": "night", "n": U.ri(6, 10)}, {"k": "item", "n": U.ri(1, 2)}]
	if l >= 3:
		o.append({"k": "raid", "n": 3})
	if l >= 4:
		o.append({"k": "boss", "n": 1})
	if l >= 5:
		o.append({"k": "msell", "n": 1})
	var q: Dictionary = U.pick(o).duplicate()
	if quest != null and q.k == quest.k:
		q = U.pick(o).duplicate()
	q["p"] = 0
	q["m"] = q.get("m", "")
	quest = q

func quest_text(q: Dictionary) -> String:
	if q.k == "kill":
		return DB.MOBS[q.m].name + " avla"
	return DB.QN.get(q.k, "")

func q_rew() -> Dictionary:
	return {"x": int(round(U.xp_need(P.lv) * .3)), "g": 40 + P.lv * 30}

func q_prog(k: String, m := "") -> void:
	var q = quest
	if q == null or q.k != k or (k == "kill" and q.m != m):
		return
	q.p += 1
	if q.p >= q.n:
		var r = q_rew()
		P.gold += r.g
		log_("Görev ödülü: " + str(r.x) + " XP, " + str(r.g) + " altın")
		toast("Görev tamam!", "#7dffb0")
		new_quest()
		gain_xp(r.x)

# ---------- ana hikâye ----------
func mq_text() -> String:
	if mq.i >= DB.MQ.size():
		return ""
	var q: Dictionary = DB.MQ[mq.i]
	var s: String = q.t
	if q.k in ["killany", "stone", "msell"]:
		s += " " + str(mq.p) + "/" + str(q.n)
	if q.k == "boss" and not (boss != null and boss.type == q.b):
		s += " (taş " + str(bc[DB.BOSS_T.find(q.b)]) + "/4)"
	return s

func mq_done() -> void:
	var i: int = mq.i
	var r: Dictionary = DB.MQR[i]
	P.gold += r.g
	if r.has("sh"):
		P.shards += r.sh
	var it = null
	if r.has("it"):
		it = roll_item(P.lv, r.it)
		if P.inv.size() < DB.BAG:
			P.inv.append(it)
			ev("bag_new", {})
		else:
			drop(P.x, P.y, "item", it)
	if r.has("title"):
		P.title = r.title
	mq = {"i": i + 1, "p": 0}
	toast("Destan tamamlandı!" if i + 1 >= DB.MQ.size() else "Ana görev tamam!", "#f2c94c")
	log_("Ödül: " + U.fmt(r.g) + " altın" + (", " + str(r.sh) + " parça" if r.has("sh") else "") + (", " + it.name if it != null else "") + (", unvan: " + r.title if r.has("title") else ""))
	beep(784, .5, "triangle", .06, 400)
	gain_xp(round(U.xp_need(P.lv) * .5))
	ev("save", {})
	if i + 1 >= DB.MQ.size():
		ev("ending", {})

func mq_prog(k: String, v := "") -> void:
	if mq.i >= DB.MQ.size():
		return
	var q: Dictionary = DB.MQ[mq.i]
	if q.k != k:
		return
	if k == "boss":
		if v == q.b:
			mq_done()
		return
	mq.p += 1
	if mq.p >= q.n:
		mq_done()

func mq_check() -> void:
	if mq.i >= DB.MQ.size() or P == null:
		return
	var q: Dictionary = DB.MQ[mq.i]
	if (q.k == "lv" and P.lv >= q.n) or (q.k == "wlvl" and P.eq.get("sil") != null and int(P.eq.sil.get("p", 0)) >= q.n) or (q.k == "zone" and P.zone == q.n):
		mq_done()

# ---------- eşyalar ----------
func mk_item(slot: String, il: int, r: int, cls: int) -> Dictionary:
	return mk_item_for(slot, il, r, cls, P.race if P != null else 0)

## Silahın görünümü: nadirlik arttıkça listenin sonundaki gösterişli silahlar çıkar.
static func wpn_pick(cls: int, race: int, r: int) -> Array:
	var L: Array = DB.WPN[cls * 2 + race]
	var n := L.size()
	var lo: int = [0, 1, 2, n - 2][r]
	var hi: int = [1, 2, n - 2, n - 1][r]
	return L[U.ri(lo, hi)]

func mk_item_for(slot: String, il: int, r: int, cls: int, race: int) -> Dictionary:
	var R: Dictionary = DB.RAR[r]
	_iid += 1
	var it = {"id": "i" + String.num_int64(_iid, 36), "slot": slot, "il": il, "r": r, "bon": [], "p": 0}
	var nb: String
	if slot == "sil":
		var w: Array = wpn_pick(cls, race, r)
		it["vis"] = w[0]
		it["cls"] = cls
		nb = w[1]
	else:
		nb = U.pick(DB.INAME[slot])
	var pre: String = U.pick(DB.IPRE[r])
	it["name"] = (pre + " " if pre != "" and not nb.begins_with(pre) else "") + nb
	it["bn"] = nb
	# Destansı ve Efsanevi eşyanın yarısı bir takımın parçasıdır
	if r >= 2 and randf() < .5 and slot in DB.SET_SLOTS:
		set_item(it, race)
	if slot == "sil":
		it["base"] = int(round((3 + il * 1.5) * R.m))
	elif slot == "zir":
		it["base"] = int(round((15 + il * 7) * R.m))
		it["def"] = int(round((2 + il * .9) * R.m))
	elif slot == "kas":
		it["base"] = int(round((8 + il * 4) * R.m))
		it["def"] = int(round((1 + il * .5) * R.m))
	elif slot == "eld":
		it["base"] = int(round((1 + il * .5) * R.m))
	elif slot == "ciz":
		it["base"] = int(round((6 + il * 3) * R.m))
		it["def"] = int(round((1 + il * .4) * R.m))
	roll_bon(it, R.b + (1 if slot in ["tak", "yuz", "kup"] else 0))
	return it

func roll_bon(it: Dictionary, n: int) -> void:
	var ks: Array = DB.BON.keys()
	it.bon = []
	while n > 0 and ks.size() > 0:
		n -= 1
		var k: String = ks.pop_at(randi() % ks.size())
		var b: Array = DB.BON[k]
		it.bon.append([k, int(round(U.rnd(b[1], b[2]) * (1.3 if it.r == 3 else 1.0)))])

func roll_r(w: Array) -> int:
	var x = U.rnd(0, 100)
	var r = 0
	while r < 3 and x >= w[r]:
		x -= w[r]
		r += 1
	return r

## Efsanevi çok nadir: sıradan canavarda binde 3 civarı, boss'larda daha sık.
func roll_item(lv: int, boost := 0) -> Dictionary:
	var tbl = [[78, 18, 3.7, .3], [55, 33, 10, 2], [20, 50, 24, 6], [0, 35, 45, 20]]
	var r = roll_r(tbl[mini(3, boost)])
	var cls: int = P.cls if P != null else 0
	if randf() < .25:
		cls = U.ri(0, 2)
	return mk_item(U.pick(DB.SLOTS).k, clampi(lv + U.ri(-1, 1), 1, DB.MAX_LV), r, cls)

## Eski kayıtlardaki eşyaları yeni düzene getirir (görünüm, sınıf, + seviyesi).
func fix_item(it: Dictionary, p: Dictionary) -> void:
	if not it.has("p"):
		it["p"] = 0
	it.p = int(it.p)
	if it.slot == "sil" and not it.has("vis"):
		var w: Array = wpn_pick(int(p.cls), int(p.race), int(it.r))
		it["vis"] = w[0]
		it["cls"] = int(p.cls)
		var pre: String = U.pick(DB.IPRE[int(it.r)])
		it["name"] = (pre + " " if pre != "" else "") + w[1]
		it["bn"] = w[1]
		it.base = int(round((3 + it.il * 1.5) * DB.RAR[it.r].m))
	elif it.slot == "zir" and it.has("base"):
		it.base = int(round((15 + it.il * 7) * DB.RAR[it.r].m))
		it.def = int(round((2 + it.il * .9) * DB.RAR[it.r].m))
	elif it.slot == "kas" and it.has("base"):
		it.base = int(round((8 + it.il * 4) * DB.RAR[it.r].m))
		it.def = int(round((1 + it.il * .5) * DB.RAR[it.r].m))

## Eşyayı ırkına uygun bir takımın parçası yapar.
static func set_item(it: Dictionary, race: int, key := "") -> void:
	if key == "":
		var ks := []
		for k in DB.SETS:
			if int(DB.SETS[k].race) == race:
				ks.append(k)
		key = U.pick(ks)
	it["set"] = key
	var w: String = DB.SETS[key].w
	if not String(it.name).begins_with(w):
		it.name = w + " " + String(it.name).split(" ", false)[-1] if it.slot != "sil" else w + " " + it.name

static func iname(it: Dictionary) -> String:
	var pl: int = int(it.get("p", 0))
	return it.name + (" +" + str(pl) if pl > 0 else "")

static func ival(it: Dictionary) -> int:
	var pm: float = DB.PLUS_M[clampi(int(it.get("p", 0)), 0, DB.MAX_PLUS)]
	return int(round((20 + it.il * 12) * DB.RAR[it.r].v * pm * pm))

static func ireq(it: Dictionary) -> int:
	return maxi(1, it.il - 2)

static func imap(it: Dictionary) -> Dictionary:
	var o = {}
	var pm: float = DB.PLUS_M[clampi(int(it.get("p", 0)), 0, DB.MAX_PLUS)]
	if it.slot == "sil" or it.slot == "eld":
		o["atkF"] = int(round(it.base * pm))
	elif it.has("base"):
		o["hpF"] = int(round(it.base * pm))
		o["def"] = int(round(it.def * pm))
	for b in it.bon:
		o[b[0]] = o.get(b[0], 0) + b[1]
	return o

static func fstat(k: String, v) -> String:
	var sg = "+" if v > 0 else "-"
	if DB.ILBL.has(k):
		return sg + str(absi(int(v))) + " " + DB.ILBL[k]
	return sg + "%" + str(absi(int(v))) + " " + DB.BON[k][0]

static func istats(it: Dictionary) -> Array:
	var a = []
	var m = imap(it)
	for k in m:
		a.append(fstat(k, m[k]))
	return a

static func slot_name(k: String) -> String:
	for s in DB.SLOTS:
		if s.k == k:
			return s.n
	return k

func find_item(id: String):
	for i in P.inv:
		if i.id == id:
			return i
	for k in P.eq:
		var i = P.eq[k]
		if i != null and i.id == id:
			return i
	return null

func socks(it: Dictionary) -> Array:
	if not it.has("sock"):
		var a = []
		a.resize(it.r)
		it["sock"] = a
	return it.sock

# ---------- malzemeler ----------
func add_mat(k: String, n := 1) -> void:
	P.mat[k] = P.mat.get(k, 0) + n

func rnd_cry() -> String:
	return U.pick(DB.CRY.keys())

# ---------- günlük görevler ----------
static func today() -> String:
	var d = Time.get_date_dict_from_system()
	return "%d-%d-%d" % [d.year, d.month, d.day]

func daily_check() -> void:
	var td = today()
	if P.daily != null and P.daily.d == td:
		return
	var h = 7
	for ch in td.to_utf8_buffer():
		h = (h * 31 + ch) & 0xffffffff
	var idx = range(DB.DPOOL.size())
	idx.sort_custom(func(a, b): return ((a * 7919 + h) % 97) < ((b * 7919 + h) % 97))
	var q = []
	for i in idx.slice(0, 4):
		var dp: Array = DB.DPOOL[i]
		q.append({"k": dp[0], "n": dp[1], "t": dp[2], "p": 0, "c": 0})
	P.daily = {"d": td, "q": q, "all": 0}

func d_prog(k: String, n := 1) -> void:
	if P == null or P.daily == null:
		return
	for q in P.daily.q:
		if q.k == k and not q.c:
			q.p = mini(q.n, q.p + n)
			if q.p >= q.n:
				q.c = 1
				var g: int = 200 + P.lv * 20
				var c = rnd_cry()
				P.gold += g
				add_mat(c)
				toast("Günlük görev tamam!", "#7dffb0")
				log_("Günlük ödül: " + U.fmt(g) + " altın, " + DB.MATS[c][0])
	if not P.daily.all and P.daily.q.all(func(q): return q.c):
		P.daily.all = 1
		add_mat("efsun")
		add_mat("kitap")
		toast("Bütün günlük görevler bitti!", "#f2c94c")
		log_("Bonus: Efsun Taşı ve Beceri Kitabı")

# ---------- hazine sandıkları ----------
func spawn_chest() -> void:
	for k in 30:
		var a = U.rnd(0, TAU)
		var d = U.rnd(500, 900)
		var x: float = P.x + cos(a) * d
		var y: float = P.y + sin(a) * d
		if x < 150 or y < 150 or x > W - 150 or y > W - 150 or world.near_town(x, y, 200) or not world.open_ground(x, y, 40):
			continue
		var tr = world.tier_at(x, y)
		var L: Array = DB.TIER_LV[tr]
		var lv = U.ri(L[0], L[1])
		chests.append({"id": uid(), "x": x, "y": y, "lv": lv, "t": tr, "life": 300.0, "gold": false})
		for i in 3:
			var b = U.rnd(0, TAU)
			mk_mob(U.pick(DB.TIER_MOBS[tr]), x + cos(b) * 90, y + sin(b) * 70, lv)
		toast("Hazine sandığı belirdi!", "#f2c94c")
		log_("Altın ok hazine sandığını gösteriyor. Bekçilerine dikkat.")
		beep(660, .4, "triangle", .05, 330)
		return

func open_chest(c: Dictionary, gold := false) -> void:
	var n = 1.5 if is_night() else 1.0
	for i in 4:
		drop(c.x, c.y, "gold", int(round(U.ri(15, 30) * (1 + .25 * (c.lv - 1)) * n)))
	drop(c.x, c.y, "item", roll_item(c.lv, 2 if gold else 1))
	if gold:
		drop(c.x, c.y, "item", roll_item(c.lv, 3))
	drop(c.x, c.y, "mat", rnd_cry())
	if gold or randf() < .35:
		drop(c.x, c.y, "mat", "efsun")
	if gold:
		drop(c.x, c.y, "mat", "kitap")
	burst(c.x, c.y, "#f2c94c", 30, 260, 4)
	fx("ring", c.x, c.y, {"life": .6, "R": 120, "col": "#f2c94c"})
	beep(880, .5, "triangle", .06, 440)
	d_prog("chest")

# ---------- balık ve maden ----------
func near_lake():
	if P == null:
		return null
	for l in world.lakes:
		var d = U.hyp(l.x - P.x, l.y - P.y)
		if d < l.r + 55 and d > l.r - 30:
			return l
	return null

func near_vein():
	if P == null:
		return null
	for v in world.veins:
		if v.cd <= 0 and U.hyp(v.x - P.x, v.y - P.y) < 75:
			return v
	return null

func start_fish() -> void:
	var l = near_lake()
	if l == null:
		return
	var a = atan2(l.y - P.y, l.x - P.x)
	P.face = a
	fish = {"ph": "wait", "t": U.rnd(2, 5), "px": P.x, "py": P.y, "bx": P.x + cos(a) * 70, "by": P.y + sin(a) * 70}
	log_("Olta atıldı… vurgunu bekle")
	beep(400, .1, "sine", .03, -100)

func reel() -> void:
	var f = fish
	if f == null:
		return
	if f.ph != "bite":
		fish = null
		log_("Erken çektin, balık kaçtı")
		return
	var tr = world.tier_at(P.x, P.y)
	var r = U.rnd(0, 100)
	var k = "f_altin" if r < 5 else ("f_yayin" if r < 20 + tr * 5 else ("f_alabalik" if r < 50 else "f_sazan"))
	add_mat(k)
	P.fishN += 1
	txt(P.x, P.y, DB.MATS[k][0], DB.MATS[k][1], k == "f_altin")
	log_(DB.MATS[k][0] + " tuttun!")
	if k == "f_altin" and randf() < .4:
		add_mat("efsun")
		log_("Balığın karnından Efsun Taşı çıktı!")
	burst(f.bx, f.by, "#bfe6ff", 14, 160, 3)
	beep(990, .2, "triangle", .05, 300)
	fish = null
	d_prog("fish")

func start_mine() -> void:
	var v = near_vein()
	if v == null:
		return
	P.face = atan2(v.y - P.y, v.x - P.x)
	mine = {"v": v, "t": 2.4, "px": P.x, "py": P.y, "hit": 0.0}
	log_("Kazıyorsun…")

func upd_gather(dt: float) -> void:
	var f = fish
	if f != null:
		if U.hyp(P.x - f.px, P.y - f.py) > 6 or P.dead > 0:
			fish = null
			log_("Olta toplandı")
		else:
			f.t -= dt
			if f.ph == "wait" and f.t <= 0:
				f.ph = "bite"
				f.t = 1.3
				burst(f.bx, f.by, "#bfe6ff", 10, 120, 3)
				beep(700, .15, "square", .05, 200)
				toast("ÇEK!", "#bfe6ff")
			elif f.ph == "bite" and f.t <= 0:
				fish = null
				log_("Balık kaçtı")
	var m = mine
	if m != null:
		if U.hyp(P.x - m.px, P.y - m.py) > 6 or P.dead > 0:
			mine = null
		else:
			m.t -= dt
			m.hit -= dt
			if m.hit <= 0:
				m.hit = .6
				P.swing = .25
				P.fa = ""
				burst(m.v.x, m.v.y, DB.MATS[m.v.k][1], 6, 140, 3)
				beep(320, .06, "square", .03, -80)
			if m.t <= 0:
				var v: Dictionary = m.v
				var n = U.ri(1, 2)
				add_mat(v.k, n)
				P.mineN += 1
				txt(v.x, v.y, "+" + str(n) + " " + DB.MATS[v.k][0], DB.MATS[v.k][1])
				if randf() < .22:
					var c = rnd_cry()
					add_mat(c)
					log_(DB.MATS[c][0] + " buldun!")
				if randf() < .05:
					add_mat("efsun")
					log_("Efsun Taşı buldun!")
				v.cd = 180.0
				mine = null
				d_prog("mine")
				beep(520, .2, "triangle", .04, 200)
	for v in world.veins:
		if v.cd > 0:
			v.cd -= dt

# ---------- paralı askerler ----------
func merc_cost() -> int:
	return 250 + P.lv * 35

func merc_def(k: String):
	for m in DB.MERC:
		if m.k == k:
			return m
	return null

func hire_merc(k: String) -> bool:
	var d = merc_def(k)
	if d == null or P.gold < merc_cost():
		return false
	var ex = null
	for m in mercs:
		if m.k == k:
			ex = m
	if ex == null and mercs.size() >= 2:
		return false
	P.gold -= merc_cost()
	if ex != null:
		ex.t = 600.0
	else:
		mercs.append({"id": uid(), "k": k, "d": d, "x": P.x + U.rnd(-40, 40), "y": P.y + 40, "face": 0.0, "t": 600.0, "atkT": 0.0, "swing": 0.0, "walk": 0.0, "moving": 0})
	return true

func upd_mercs(dt: float) -> void:
	var keep = []
	for m in mercs:
		m.t -= dt
		if m.t <= 0:
			log_(m.d.n + " görevini bitirdi")
		else:
			keep.append(m)
	mercs = keep
	for i in mercs.size():
		var m: Dictionary = mercs[i]
		m.atkT -= dt
		if m.swing > 0:
			m.swing -= dt
		m.moving = 0
		var sp = 240.0
		var has_t = false
		var tx = 0.0
		var ty = 0.0
		var tg = null
		if P.dead <= 0:
			tg = nearest(P.x, P.y, 320)
		if m.k == "sifaci" and P.dead <= 0 and P.hp < P.st.maxHp * .8 and m.atkT <= 0:
			m.atkT = 2.5
			P.hp = minf(P.st.maxHp, P.hp + P.st.maxHp * .08)
			fx("ring", P.x, P.y, {"life": .5, "R": 60, "col": "#7dffb0"})
			txt(P.x, P.y, "+şifa", "#7dffb0")
			m.swing = .25
			m.face = atan2(P.y - m.y, P.x - m.x)
		if tg != null:
			var d: float = U.hyp(tg.x - m.x, tg.y - m.y) - tg.r
			m.face = atan2(tg.y - m.y, tg.x - m.x)
			if d > m.d.range:
				has_t = true
				tx = tg.x
				ty = tg.y
			elif m.atkT <= 0:
				m.atkT = m.d.cd
				m.swing = .25
				if m.k == "kalkan":
					hurt(tg, .5, {"kb": 80})
				else:
					proj.append({"id": uid(), "k": "arrow" if m.k == "okcu" else "orb", "x": m.x, "y": m.y, "vx": cos(m.face) * 620, "vy": sin(m.face) * 620,
						"life": .7, "mult": .4, "pierce": 0, "hit": {}, "aoe": 40.0 if m.k == "sifaci" else 0.0, "enemy": false, "dead": false})
		else:
			var a: float = P.face + PI + (.7 if i > 0 else -.7)
			has_t = true
			tx = P.x + cos(a) * 60
			ty = P.y + sin(a) * 60
		if has_t:
			var dx: float = tx - m.x
			var dy: float = ty - m.y
			var d = U.hyp(dx, dy)
			if d > 900:
				m.x = P.x
				m.y = P.y + 30
			elif d > 10:
				var s = minf(sp, d * 4) * dt
				m.x += dx / d * s
				m.y += dy / d * s
				m.walk += dt * 11
				m.moving = 1
				if tg == null:
					m.face = atan2(dy, dx)

# ---------- sancak savaşı ----------
func start_war() -> void:
	war = {"t": 150.0, "cap": 0.0, "sp": 3.0, "joined": 0, "won": 0}
	toast("Sancak Savaşı başladı!", "#ffb35c")
	log_("Savaş Meydanı'na git, bayrağın yanında dur ve rakip askerleri temizle.")
	beep(330, .6, "sawtooth", .05, 220)

func upd_war(dt: float) -> void:
	var w: Dictionary = war
	var wp: Dictionary = world.warp
	w.t -= dt
	w.sp -= dt
	var d = U.dist(P, wp)
	if d < 700:
		w.joined = 1
	if w.sp <= 0:
		w.sp = 11.0
		if d < 1400:
			var others = [0, 1, 2].filter(func(i): return i != P.ban)
			for i in 2:
				var bi: int = U.pick(others)
				var a = U.rnd(0, TAU)
				var cl = U.ri(0, 2)
				mk_mob("asker", wp.x + cos(a) * 260, wp.y + sin(a) * 260, maxi(1, P.lv + U.ri(-1, 1)), {"raid": true, "war": 1, "race": 1 - int(P.race), "ban": bi, "cls": cl,
					"ranged": cl != 0, "state": "chase", "name": DB.BANNERS[bi].name.split(" ")[0] + " " + DB.title(1 - int(P.race), cl, 0)})
	var en = 0
	for m in mobs:
		if m.war and m.hp > 0 and not m.dead and U.dist(m, wp) < 150:
			en += 1
	if d < 140 and P.dead <= 0 and en == 0:
		w.cap = minf(100, w.cap + 4 * dt)
	elif en > 0 and d >= 140:
		w.cap = maxf(0, w.cap - 2 * dt)
	if w.cap >= 100:
		end_war(true)
	elif w.t <= 0:
		end_war(false)

func end_war(win: bool) -> void:
	var w: Dictionary = war
	war = null
	war_t = U.rnd(330, 420)
	if win:
		var g: int = 500 + P.lv * 50
		P.gold += g
		P.shards += 2
		add_mat("efsun")
		control = minf(100, control + 40)
		P.warWin += 1
		toast("Bayrak senin! Sancak Savaşı kazanıldı", "#f2c94c")
		log_("Ödül: " + U.fmt(g) + " altın, 2 parça, Efsun Taşı")
		check_control()
	else:
		toast("Sancak Savaşı bitti")
		if w.joined and w.cap > 0:
			P.gold += 150
			log_("Katılım ödülü: 150 altın")
	if w.joined:
		d_prog("war")
	for m in mobs:
		m.war = 0
	ev("save", {})

# ---------- Mühür Kulesi ----------
func dg_cost() -> int:
	return 300 + P.lv * 30

func dg_clamp(o: Dictionary) -> void:
	var G: Dictionary = world.dg
	o.x = clampf(o.x, G.x - G.h + 40, G.x + G.h - 40)
	o.y = clampf(o.y, G.y - G.h + 40, G.y + G.h - 40)

func enter_dungeon() -> bool:
	if P.lv < 10 or P.gold < dg_cost() or dg != null:
		return false
	var G: Dictionary = world.dg
	P.gold -= dg_cost()
	mobs.clear()
	boss = null
	proj.clear()
	fish = null
	mine = null
	dg = {"f": 1, "w": 0, "st": "fight", "waveT": 2.0, "portal": null, "chest": null, "exit": null}
	P.x = G.x
	P.y = G.y + 300
	P.mount = false
	for m in mercs:
		m.x = P.x + U.rnd(-50, 50)
		m.y = P.y + 40
	if pet != null:
		pet.x = P.x - 30
		pet.y = P.y + 20
	cam.x = P.x
	cam.y = P.y
	ev("dungeon", {"on": true})
	toast("Mühür Kulesi · Kat 1", "#d6a6ff")
	log_("Her katta dalgaları temizle, 5. katta Kule Efendisi bekliyor.")
	beep(200, .8, "sawtooth", .05, -60)
	ev("save", {})
	return true

func leave_dungeon(msg := "") -> void:
	dg = null
	mobs = mobs.filter(func(m): return not m.dg)
	boss = null
	proj.clear()
	var hm: Dictionary = world.home(P.race)
	P.x = hm.x
	P.y = hm.y
	for m in mercs:
		m.x = P.x + U.rnd(-50, 50)
		m.y = P.y + 40
	if pet != null:
		pet.x = P.x - 30
		pet.y = P.y
	cam.x = P.x
	cam.y = P.y
	ev("dungeon", {"on": false})
	if msg != "":
		toast(msg)
	ev("save", {})

func dg_wave() -> void:
	var g: Dictionary = dg
	var G: Dictionary = world.dg
	var lv: int = maxi(1, P.lv + g.f - 2)
	if g.f == 5 and g.w == 0:
		var b = mk_mob("kuleb", G.x, G.y - 120, P.lv + 3, {"boss": true, "dg": 1, "fb": 4.0, "ch": 9.0, "sp": 10.0, "state": "chase"})
		var bd: Dictionary = DB.MOBS.kuleb
		b.maxHp = int(round(bd.hp * (1 + .22 * (b.lv - 1))))
		b.hp = b.maxHp
		b.atk = bd.atk * (1 + .24 * (b.lv - 1))
		boss = b
		toast("Kule Efendisi uyandı!", "#ff6b4a")
		tip("boss")
	var n: int = 2 if g.f == 5 else 3 + g.f
	for i in n:
		var a = U.rnd(0, TAU)
		var r = U.rnd(250, 360)
		var m = mk_mob(U.pick(["golem", "golge", "ayi", "kertenkele", "haydut", "cadi"]), G.x + cos(a) * r, G.y + sin(a) * r, lv, {"dg": 1, "state": "chase"})
		m.hx = m.x
		m.hy = m.y

func upd_dungeon(dt: float) -> void:
	if dg.get("arena", false):
		upd_arena(dt)
		return
	var g: Dictionary = dg
	var G: Dictionary = world.dg
	if g.st == "fight":
		var alive = false
		for m in mobs:
			if m.dg and m.hp > 0 and not m.dead:
				alive = true
				break
		if not alive:
			g.waveT -= dt
			if g.waveT <= 0:
				if g.w < (1 if g.f == 5 else 2):
					dg_wave()
					g.w += 1
					g.waveT = 1.5
				elif g.f < 5:
					g.st = "portal"
					g.portal = {"x": G.x, "y": G.y - 300}
					toast("Kat temizlendi! Kapıdan geç", "#7dffb0")
					d_prog("dungeon")
				else:
					g.st = "chest"
					g.chest = {"x": G.x, "y": G.y}
					P.dgWin += 1
					d_prog("dungeon")
					toast("Kule fethedildi!", "#f2c94c")
	elif g.st == "portal" and U.dist(P, g.portal) < 60:
		g.f += 1
		g.w = 0
		g.st = "fight"
		g.waveT = 1.5
		g.portal = null
		P.x = G.x
		P.y = G.y + 300
		cam.x = P.x
		cam.y = P.y
		toast("Mühür Kulesi · Kat " + str(g.f), "#d6a6ff")
		beep(300, .5, "sine", .05, 200)
	elif g.st == "done" and g.exit != null and U.dist(P, g.exit) < 60:
		leave_dungeon("Kuleden çıktın")

# ---------- bağlam düğmesi ----------
## Ekrandaki turuncu düğme ne yapacak? {l: etiket, a: eylem, hot: yanıp sönsün mü}
func cur_action():
	if P == null or not started or P.dead > 0 or paused:
		return null
	if fish != null:
		return {"l": "ÇEK!" if fish.ph == "bite" else "Bekle… (çek)", "a": "reel", "hot": fish.ph == "bite"}
	if mine != null:
		return {"l": "Kazılıyor…", "a": "", "hot": false}
	if dg != null:
		if dg.st == "chest" and U.dist(P, dg.chest) < 80:
			return {"l": "Altın sandığı aç", "a": "dgchest", "hot": false}
		return null
	for c in chests:
		if U.dist(c, P) < 75:
			return {"l": "Sandığı aç", "a": "chest:" + str(c.id), "hot": false}
	var n = near_npc()
	if n != null:
		return {"l": n.name.split(" ")[0] + " ile konuş", "a": "talk:" + n.id, "hot": false}
	if near_vein() != null:
		return {"l": "Cevher kaz", "a": "mine", "hot": false}
	if near_lake() != null:
		return {"l": "Balık tut", "a": "fish", "hot": false}
	return null

# ---------- başarımlar ----------
func ach_value(key: String) -> int:
	match key:
		"bk":
			return P.bk.size()
		"up":
			var mx := 0
			for k in P.eq:
				if P.eq[k] != null:
					mx = maxi(mx, int(P.eq[k].get("p", 0)))
			return mx
		"leg":
			for k in P.eq:
				if P.eq[k] != null and P.eq[k].r == 3:
					return 1
			return 0
		"set":
			for s in DB.SET_SLOTS:
				if not P.eq.has(s) or P.eq[s] == null or P.eq[s].r < 2:
					return 0
			return 1
		"horse":
			return 1 if P.horse else 0
		"mq":
			return mq.i
	return int(P.get(key, 0))

func check_ach() -> void:
	for a in DB.ACH:
		var id: String = a[0]
		if not P.ach.has(id) and ach_value(a[3]) >= a[4]:
			P.ach[id] = 1
			var r: Dictionary = a[5]
			P.gold += r.g
			if r.has("sh"):
				P.shards += r.sh
			toast("Başarım: " + a[1], "#f2c94c")
			log_("Başarım ödülü: " + U.fmt(r.g) + " altın" + (", " + str(r.sh) + " parça" if r.has("sh") else ""))
			beep(880, .4, "triangle", .05, 440)

# ---------- demirci, aktar, pazar ----------
## Eşya basma bedeli: eşyanın değerine ve + seviyesine göre artar.
static func enh_cost(it: Dictionary) -> Dictionary:
	var n: int = int(it.get("p", 0))
	var base: float = (20 + it.il * 12) * DB.RAR[it.r].v
	return {"g": int(round(base * (.35 + .3 * n) + 40 * pow(n + 1, 1.6))), "s": maxi(0, n - 4)}

## Eşyayı bir + basamak yukarı basmayı dener. Nadir ve üstü eşya başarısızlıkta
## yanar (çantadan silinir); Koruma Muskası varsa muska yanar, eşya kalır.
func enhance(id: String) -> Dictionary:
	var it = find_item(id)
	if it == null:
		return {}
	var n: int = int(it.get("p", 0))
	if n >= DB.MAX_PLUS:
		return {"msg": "Bu eşya en yüksek seviyede (+" + str(n) + ")", "ok": false}
	var c = enh_cost(it)
	if P.gold < c.g or P.shards < c.s:
		return {"msg": "Yeterli altın ya da parça yok", "ok": false}
	P.gold -= c.g
	P.shards -= c.s
	q_prog("up")
	if randf() * 100 < DB.ENH_RATE[n]:
		it.p = n + 1
		beep(880, .3, "triangle", .06, 500)
		ev("enh", {"ok": true})
		return {"msg": "Başarılı! " + iname(it), "ok": true}
	if int(it.r) == 0:
		beep(200, .3, "square", .04, -60)
		ev("enh", {"ok": false})
		return {"msg": "Başarısız. " + iname(it) + " olarak kaldı.", "ok": false}
	if int(P.mat.get("musk", 0)) > 0:
		P.mat.musk -= 1
		beep(300, .35, "triangle", .05, -120)
		ev("enh", {"ok": false})
		return {"msg": "Başarısız! Koruma Muskası yandı, eşya kurtuldu.", "ok": false}
	# eşya yanar
	var nm: String = iname(it)
	var i: int = P.inv.find(it)
	if i >= 0:
		P.inv.remove_at(i)
	else:
		for k in P.eq.keys():
			if P.eq[k] == it:
				P.eq.erase(k)
	if not P.eq.has("sil") or P.eq.sil == null:
		P.eq["sil"] = mk_item_for("sil", 1, 0, P.cls, P.race)
	P.st = stats()
	beep(140, .5, "sawtooth", .06, -90)
	ev("enh", {"ok": false, "burn": true})
	return {"msg": nm + " yandı ve yok oldu!", "ok": false, "burn": true}

func buy_pot(k: String, n: int) -> void:
	var p = (30 if k == "hp" else 25) * n
	if P.gold < p:
		return
	P.gold -= p
	if k == "hp":
		P.hpPot += n
	else:
		P.mpPot += n
	beep(1000, .08, "triangle", .04, 200)

func shard_price() -> int:
	return 400 + P.lv * 60

func refresh_stock() -> void:
	var L: int = P.lv
	var items = []
	for i in 6:
		var it = mk_item(U.pick(DB.SLOTS).k, clampi(L + U.ri(-2, 2), 1, DB.MAX_LV), roll_r([25, 45, 25, 5]), P.cls)
		items.append({"it": it, "price": int(round(ival(it) * 1.6))})
	var pets = []
	for i in 3:
		var w := U.rnd(0, 100)
		var r := 0 if w < 70 else (1 if w < 95 else 2)
		if i == 2 and r == 0:
			r = 1
		pets.append(mk_pet(randi() % 10, r, P.race))
	stock = {"items": items, "sh": 3, "ef": 2, "kt": 1, "pets": pets}
	mk_t = 180.0

func market_tick() -> void:
	for l in mk:
		if not l.sold and randf() < l.p:
			l.sold = true
			cash += l.price
			P.msold += 1
			q_prog("msell")
			mq_prog("msell")
			log_("Pazarda satıldı: " + l.it.name + " (+" + U.fmt(l.price) + " altın)")
			beep(1320, .12, "triangle", .04, 200)

# ---------- ongunlar (ırk savaşı) ----------
## Haritadaki ongun taşları iki ırk arasında el değiştirir. Düşman ırkın ongununu
## bekçilerini yenip yanında durarak alırsın; kendi ongunlarına arada baskın gelir.
var og_raid_t := 240.0

func init_onguns(saved = null) -> void:
	ong = []
	# 8.0: dünya değiştiyse eski kayıttaki ongun sahipleri geçersiz (ongunların yeri değişti)
	var owns = saved.get("ong") if saved != null and int(saved.get("wv", 1)) == DB.WORLD_V else null
	for o in world.onguns:
		var own: int = o.own0
		if owns is Array and owns.size() > int(o.id):
			own = clampi(int(owns[o.id]), 0, 1)
		ong.append({"id": int(o.id), "x": o.x, "y": o.y, "name": o.name, "own": own, "cap": 0.0, "gt": 0.0, "raid": null, "t": world.tier_at(o.x, o.y)})
	og_raid_t = 240.0

func og_online() -> bool:
	return get_meta("online", false)

func _og_mobs(o: Dictionary, key: String) -> int:
	var n := 0
	for m in mobs:
		if not m.dead and m.hp > 0 and int(m.get(key, -1)) == int(o.id):
			n += 1
	return n

func _og_lv(o: Dictionary) -> int:
	var L: Array = DB.TIER_LV[o.t]
	return clampi(P.lv + 1, L[0], L[1] + 2)

func _og_soldiers(o: Dictionary, race: int, n: int, key: String, R: float) -> void:
	for i in n:
		var a := i * TAU / n + randf() * .5
		var cl := 1 if i % 3 == 1 else U.ri(0, 2)
		var x: float = o.x + cos(a) * R
		var y: float = o.y + sin(a) * R * .8
		var gn := randi() % 2
		var m = mk_mob("asker", x, y, _og_lv(o), {"race": race, "gen": gn, "ban": U.ri(0, 2), "cls": cl, "ranged": cl != 0,
			"name": DB.title(race, cl, gn)})
		m[key] = int(o.id)
		m.hx = o.x + cos(a) * 60
		m.hy = o.y + sin(a) * 50

func upd_onguns(dt: float) -> void:
	if P == null:
		return
	var me: int = int(P.race)
	for o in ong:
		o.gt -= dt
		var d := U.hyp(P.x - o.x, P.y - o.y)
		if int(o.own) != me:
			var guards := _og_mobs(o, "og")
			if d < 760 and guards == 0 and o.gt <= 0 and P.dead <= 0:
				_og_soldiers(o, int(o.own), 4 if o.t >= 2 else 3, "og", 80)
				o.gt = 50.0
				guards = _og_mobs(o, "og")
			if d < 520:
				tip("ongun")
			if d < 115 and guards == 0 and P.dead <= 0:
				var was: float = o.cap
				o.cap += dt * 100.0 / 7.0
				if int(was / 25) != int(o.cap / 25) and o.cap < 100:
					txt(o.x, o.y - 70, "%" + str(int(o.cap / 25) * 25), DB.RACES[me].col)
				if o.cap >= 100:
					og_capture(o)
			else:
				o.cap = maxf(0, o.cap - dt * 25)
		elif o.raid != null:
			o.raid.t -= dt
			var left := _og_mobs(o, "ograid")
			if left == 0:
				o.raid = null
				var g := 40 + 60 * int(o.t)
				P.gold += g
				gain_xp(U.xp_need(P.lv) * .08)
				toast(o.name + " ongunu savunuldu! +" + str(g) + " altın", DB.RACES[me].col)
				beep(660, .3, "triangle", .05, 300)
			elif o.raid.t <= 0:
				o.raid = null
				for m in mobs:
					if int(m.get("ograid", -1)) == int(o.id):
						m.dead = true
				set_ongun(int(o.id), 1 - me, true)
	# baskınlar (çevrimiçi değilken)
	if og_online() or P.lv < 5 or P.dead > 0:
		return
	og_raid_t -= dt
	if og_raid_t > 0:
		return
	og_raid_t = U.rnd(300, 420)
	var cands := []
	for o in ong:
		if int(o.own) == me and o.raid == null and DB.TIER_LV[o.t][0] <= P.lv + 1:
			cands.append(o)
	if cands.is_empty():
		return
	var o: Dictionary = U.pick(cands)
	var er := 1 - me
	o.raid = {"t": 100.0}
	_og_soldiers(o, er, 4, "ograid", 60)
	toast(DB.RACES[er].pl + " " + o.name + " ongununa saldırıyor!", DB.RACES[er].col)
	log_("Ongunu korumak için 100 saniyen var. Ekran kenarındaki kırmızı ok yolu gösterir.")
	beep(180, .6, "sawtooth", .05, -40)

func og_capture(o: Dictionary) -> void:
	var me: int = int(P.race)
	o.cap = 0.0
	o.raid = null
	set_ongun(int(o.id), me, false)
	var g := 80 + 80 * int(o.t)
	P.gold += g
	gain_xp(U.xp_need(P.lv) * .18)
	P.ogc = int(P.get("ogc", 0)) + 1
	if randf() < .25:
		drop(o.x, o.y + 30, "pet", roll_pet(1))
	toast(o.name + " ongunu artık " + DB.RACES[me].pl + "ın!", DB.RACES[me].col)
	log_("+" + str(g) + " altın. Her ongun ırkına %4 XP ve altın verir.")
	burst(o.x, o.y - 40, DB.RACES[me].col, 30, 260, 4)
	fx("ring", o.x, o.y, {"R": 160, "col": DB.RACES[me].col, "life": .8})
	beep(523, .14, "triangle", .05, 0)
	beep(784, .3, "triangle", .05, 200)
	ev("ongun", {"i": int(o.id), "r": me})
	ev("save", {})

## Ongunun sahibini değiştirir. Sunucudan gelen değişiklikler de buradan geçer.
func set_ongun(i: int, r: int, announce := true) -> void:
	if i < 0 or i >= ong.size():
		return
	var o: Dictionary = ong[i]
	if int(o.own) == r:
		return
	o.own = r
	o.cap = 0.0
	o.raid = null
	o.gt = 0.0
	if announce and P != null:
		var lost: bool = r != int(P.race)
		log_(o.name + " ongunu " + DB.RACES[r].pl + "a geçti" + (" (kaybettin)" if lost else ""))
		if lost:
			toast(o.name + " ongunu düştü", DB.RACES[r].col)
		if not og_online():
			ev("ongun", {"i": i, "r": r})

func musk_price() -> int:
	return 900 + P.lv * 45


# ---------- pet eylemleri ----------
func pet_by(id: String):
	for p in P.pets:
		if p.id == id:
			return p
	return null

## Besle: Pet Yemi ya da herhangi bir balık. Her 5 yemde pet bir seviye atlar.
func feed_pet(id: String) -> Dictionary:
	var p = pet_by(id)
	if p == null:
		return {}
	var food := ""
	for k in ["yem", "f_sazan", "f_alabalik", "f_yayin", "f_altin"]:
		if int(P.mat.get(k, 0)) > 0:
			food = k
			break
	if food == "":
		return {"msg": "Yemin yok. Aktardan Pet Yemi al ya da balık tut.", "ok": false}
	P.mat[food] -= 1
	p.food = int(p.food) + 1
	var msg := pet_name(p) + " doydu (" + str(p.food) + ")"
	if p.food % 5 == 0 and int(p.lv) < 10:
		p.lv = int(p.lv) + 1
		msg = pet_name(p) + " seviye " + str(p.lv) + "!"
	beep(900, .12, "triangle", .04, 200)
	if p.food == DB.FEED_AUTO:
		toast("Otomatik Toplama açıldı!", "#7dffb0")
		ev("pet_auto", {"id": p.id})
		msg = pet_name(p) + " artık yerdeki ganimeti topluyor"
	P.st = stats()
	return {"msg": msg, "ok": true}
