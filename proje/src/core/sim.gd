class_name Sim
extends "res://src/core/sim_sys.gd"
## Oyunun tamamı. Tek giriş noktaları:
##   apply_cmd(komut)  -> oyuncunun her isteği (yürü, saldır, beceri, menü eylemi)
##   update(dt)        -> dünyayı ilerletir
##   events            -> görüntü ve ses için olay kuyruğu
## Online sürümde istemci komutları sunucuya yollar, sunucu bu sınıfı çalıştırır.

var music_on = true
var sfx_on = true

# ---------- komutlar ----------
func apply_cmd(c: Dictionary) -> Dictionary:
	if P == null:
		return {}
	match c.get("c", ""):
		"move":
			inp.x = c.x
			inp.y = c.y
			inp["man"] = Vector2(c.x, c.y)
		"auto":
			var k: String = c.get("k", "av")
			auto[k] = not auto.get(k, false) if not c.has("on") else bool(c.on)
			if k == "av" and not auto.av:
				var mn: Vector2 = inp.get("man", Vector2.ZERO)
				inp.x = mn.x
				inp.y = mn.y
				inp.atk = false
			toast(("Oto Av" if k == "av" else "Oto Beceri") + (" açık" if auto[k] else " kapalı"), "#7dffb0" if auto[k] else "#cfc8d8")
		"autoq":
			# oto görev: görev kutusuna dokununca av ve beceri birlikte açılır
			auto.av = true
			auto.sk = true
			auto_tgt = null
			var what := "görev"
			if quest != null and quest.k == "kill":
				what = DB.MOBS[quest.m].name + " avı"
			elif quest != null and quest.k == "stone":
				what = "mühür taşı"
			toast("Oto Görev: " + what, "#7dffb0")
		"atk":
			inp.atk = c.on
		"face":
			if P.dead <= 0:
				P.face = fposmod(float(c.a), TAU)
		"fp":
			inp["fp"] = bool(c.on)
		"view":
			inp["fp"] = c.m == "fp"
			inp["tp"] = c.m == "tp"
		"cam":
			inp["cy"] = float(c.a)
		"skill":
			use_skill(c.i)
		"pot":
			use_pot(c.k)
		"mount":
			toggle_mount()
		"action":
			return do_action(c.get("a", ""))
		"leave_dg":
			if dg != null and not paused:
				leave_dungeon("Kuleden çıktın")
		"act":
			return act(c.a)
	return {}

func do_action(a := "") -> Dictionary:
	if a == "":
		var ca = cur_action()
		if ca == null:
			return {}
		a = ca.a
	var parts = a.split(":")
	match parts[0]:
		"reel":
			reel()
		"fish":
			start_fish()
		"mine":
			start_mine()
		"chest":
			for c in chests:
				if str(c.id) == parts[1] and U.dist(c, P) < 90:
					open_chest(c)
					chests.erase(c)
					break
		"dgchest":
			if dg != null and dg.st == "chest":
				open_chest({"x": dg.chest.x, "y": dg.chest.y, "lv": P.lv + 3}, true)
				dg.st = "done"
				dg.chest = null
				dg.exit = {"x": world.dg.x, "y": world.dg.y - 300}
				log_("Çıkış kapısı açıldı")
		"talk":
			var n = near_npc()
			if n != null:
				if n.get("amb", false):
					npc_say(n, U.pick(DB.TALK.amb))
					return {}
				return {"open": n.id}
	return {}

# ---------- menü ve dükkân eylemleri ----------
## Panellerdeki her düğme bir eylem metni gönderir ("eq:i12", "buy:3" gibi).
## Dönüş: {"msg": metin, "ok": bool} ya da {"close": true}
func act(a: String) -> Dictionary:
	var p = a.split(":")
	var c = p[0]
	var x = p[1] if p.size() > 1 else ""
	var y = p[2] if p.size() > 2 else ""
	var r = {}
	match c:
		"eq":
			var i = _inv_idx(x)
			if i < 0:
				return r
			var it: Dictionary = P.inv[i]
			if P.lv < ireq(it):
				return r
			if it.slot == "sil" and int(it.get("cls", P.cls)) != P.cls:
				return {"msg": "Bu silahı yalnız " + DB.CLASSES[int(it.cls)].name + " kullanabilir", "ok": false}
			P.inv.remove_at(i)
			var old = P.eq.get(it.slot)
			if old != null:
				P.inv.insert(i, old)
			P.eq[it.slot] = it
			beep(660, .12, "triangle", .04, 200)
			r = _ok(iname(it) + " takıldı")
		"uneq":
			var it = P.eq.get(x)
			if it == null or P.inv.size() >= DB.BAG:
				return r
			P.eq.erase(x)
			P.inv.append(it)
		"sell":
			var i = _inv_idx(x)
			if i < 0:
				return r
			var g = int(round(ival(P.inv[i]) * .3))
			P.gold += g
			P.inv.remove_at(i)
			beep(880, .08, "triangle", .04, 200)
			r = _ok("+" + U.fmt(g) + " altın")
		"bulk":
			var g = 0
			var n = 0
			var keep = []
			for it in P.inv:
				if it.r <= int(x):
					g += int(round(ival(it) * .3))
					n += 1
				else:
					keep.append(it)
			P.inv = keep
			P.gold += g
			r = _ok(str(n) + " eşya satıldı, +" + U.fmt(g) + " altın") if n > 0 else _bad("Satılacak eşya yok")
		"buy":
			var s = stock.items[int(x)] if int(x) < stock.items.size() else null
			if s == null or P.gold < s.price or P.inv.size() >= DB.BAG:
				return r
			P.gold -= s.price
			P.inv.append(s.it)
			stock.items.remove_at(int(x))
			ev("bag_new", {})
			beep(1000, .1, "triangle", .04, 200)
			r = _ok(iname(s.it) + " çantana kondu")
		"buyshard":
			var pr = shard_price()
			if stock.sh < 1 or P.gold < pr:
				return r
			P.gold -= pr
			P.shards += 1
			stock.sh -= 1
			r = _ok("Mühür parçası alındı")
		"buyefsun":
			if stock.ef < 1 or P.gold < 900:
				return r
			P.gold -= 900
			stock.ef -= 1
			add_mat("efsun")
			r = _ok("Efsun Taşı alındı")
		"buykitap":
			if stock.kt < 1 or P.gold < 1600:
				return r
			P.gold -= 1600
			stock.kt -= 1
			add_mat("kitap")
			r = _ok("Beceri Kitabı alındı")
		"buyhorse":
			if P.horse or P.gold < DB.HORSE:
				return r
			P.gold -= DB.HORSE
			P.horse = true
			beep(523, .4, "triangle", .05, 300)
			r = _ok("Binek kurt senin. R tuşu ya da Bin düğmesiyle sırtına bin.")
		"efsun":
			var it = find_item(x)
			if it == null or it.r < 1 or P.mat.get("efsun", 0) <= 0:
				return r
			P.mat.efsun -= 1
			roll_bon(it, it.bon.size())
			d_prog("efsun")
			beep(1100, .3, "triangle", .05, 400)
			var bs = istats(it).filter(func(s): return "%" in s)
			r = _ok("Efsun tuttu: " + ", ".join(bs))
		"sock":
			var it = find_item(x)
			if it == null or P.mat.get(y, 0) <= 0:
				return r
			var s = socks(it)
			var i = s.find(null)
			if i < 0:
				return r
			s[i] = y
			P.mat[y] -= 1
			beep(900, .2, "triangle", .05, 300)
			r = _ok(DB.MATS[y][0] + " yuvaya oturdu")
		"sellmat":
			var g = 0
			for k in DB.SELLM:
				g += P.mat.get(k, 0) * DB.MATS[k][2]
				P.mat[k] = 0
			P.gold += g
			r = _ok("+" + U.fmt(g) + " altın")
		"merc":
			r = _ok(merc_def(x).n + " seninle") if hire_merc(x) else _bad("Altın yetmiyor ya da 2 asker zaten var")
		"dg":
			if enter_dungeon():
				return {"close": true}
			r = _bad("Seviye 10 ve " + U.fmt(dg_cost()) + " altın gerekir")
		"list":
			var i = _inv_idx(x)
			var m: Array = DB.MULT[int(y)]
			var open = mk.filter(func(l): return not l.sold).size()
			if i < 0 or open >= 6:
				return r
			var it: Dictionary = P.inv.pop_at(i)
			mk.append({"it": it, "price": int(round(ival(it) * m[0])), "p": m[2], "sold": false})
			r = _ok(iname(it) + " tezgâhta")
		"unl":
			var i = int(x)
			if i >= mk.size() or mk[i].sold or P.inv.size() >= DB.BAG:
				return r
			P.inv.append(mk[i].it)
			mk.remove_at(i)
		"cash":
			if cash <= 0:
				return r
			P.gold += cash
			r = _ok("+" + U.fmt(cash) + " altın kasadan alındı")
			cash = 0
			mk = mk.filter(func(l): return not l.sold)
			beep(1200, .2, "triangle", .05, 300)
		"login":
			r = claim_login()
		"offc":
			r = claim_offline()
		"enh":
			var res = enhance(x)
			if res.has("msg"):
				r = res
		"pon":
			var pp = pet_by(x)
			if pp == null:
				return r
			P.pet_on = "" if P.pet_on == x else x
			spawn_pet()
			P.st = stats()
			r = _ok(pet_name(pp) + (" yanında" if P.pet_on == x else " eve gönderildi"))
		"feed":
			r = feed_pet(x)
		"pf":
			var pp = pet_by(x)
			if pp != null:
				pp.f[y] = not pp.f.get(y, true)
		"prel":
			var pp = pet_by(x)
			if pp == null:
				return r
			var g: int = DB.PET_R[int(pp.r)].price / 4
			P.pets.erase(pp)
			if P.pet_on == x:
				P.pet_on = ""
				spawn_pet()
			P.gold += g
			P.st = stats()
			r = _ok(pet_name(pp) + " salındı (+" + U.fmt(g) + " altın)")
		"buypet":
			var i := int(x)
			if not stock.has("pets") or i >= stock.pets.size():
				return r
			var pp: Dictionary = stock.pets[i]
			var pr: int = DB.PET_R[int(pp.r)].price
			if P.gold < pr or P.pets.size() >= DB.MAX_PETS:
				return {"msg": "Yeterli altın yok" if P.gold < pr else "Pet yuvan dolu (en fazla " + str(DB.MAX_PETS) + ")", "ok": false}
			P.gold -= pr
			stock.pets.remove_at(i)
			give_pet(pp)
			r = _ok(pet_name(pp) + " senin!")
		"buyyem":
			var n := int(x)
			if P.gold < 40 * n:
				return r
			P.gold -= 40 * n
			add_mat("yem", n)
			beep(1000, .08, "triangle", .04, 200)
			r = _ok(str(n) + " Pet Yemi alındı")
		"buymusk":
			var pr: int = musk_price()
			if P.gold < pr:
				return r
			P.gold -= pr
			add_mat("musk")
			beep(1000, .1, "triangle", .04, 200)
			r = _ok("Koruma Muskası alındı")
		"pot":
			buy_pot(x, int(y))
		"st":
			if x == "reset":
				var s = spent()
				var cost: int = 150 * P.lv
				if s == 0:
					return r
				if P.gold < cost:
					r = _bad("Yeterli altın yok")
				else:
					P.gold -= cost
					P.sp += s
					for k in P.at:
						P.at[k] = 0
					r = _ok("Puanlar sıfırlandı")
			elif P.at.has(x):
				var n = mini(maxi(1, int(y)), P.sp)
				if n > 0:
					P.at[x] += n
					P.sp -= n
					beep(700, .06, "triangle", .03, 100)
		"sk":
			var i = int(x)
			var s: Dictionary = DB.CLASSES[P.cls].sk[i]
			if P.kp > 0 and P.lv >= s.lv and P.sl[i] < 20 and (P.sl[i] < 10 or P.mat.get("kitap", 0) > 0):
				if P.sl[i] >= 10:
					P.mat.kitap -= 1
				P.kp -= 1
				P.sl[i] += 1
				r = _ok(s.n + " seviye " + str(P.sl[i]))
				beep(880, .2, "triangle", .05, 300)
	P.st = stats()
	P.hp = minf(P.hp, P.st.maxHp)
	P.mp = minf(P.mp, P.st.maxMp)
	ev("save", {})
	return r

func spent() -> int:
	var s = 0
	for k in P.at:
		s += P.at[k]
	return s

func _inv_idx(id: String) -> int:
	for i in P.inv.size():
		if P.inv[i].id == id:
			return i
	return -1

func _ok(s: String) -> Dictionary:
	return {"msg": s, "ok": true}

func _bad(s: String) -> Dictionary:
	return {"msg": s, "ok": false}

# ---------- oyun başlat / bitir ----------
func start_game(p: Dictionary, saved = null) -> void:
	init_player(p)
	started = true
	paused = false
	boss = null
	proj = []
	drops = []
	pet = null
	mk = []
	cash = 0
	stock = null
	mk_t = 0.0
	mq = {"i": 0, "p": 0}
	bc = [0, 0, 0, 0]
	chests = []
	mercs = []
	war = null
	war_t = 300.0
	dg = null
	fish = null
	mine = null
	chest_t = 200.0
	quest = null
	control = 0.0
	if saved != null:
		control = saved.get("control", 0.0)
		var q = saved.get("quest")
		quest = q if q is Dictionary and q.has("k") else null
		mk = saved.get("mk", [])
		cash = int(saved.get("cash", 0))
		var s = saved.get("stock")
		stock = s if s is Dictionary and s.has("items") else null
		mk_t = saved.get("mkT", 0.0)
		var m = saved.get("mq")
		if m is Dictionary and m.has("i"):
			mq = {"i": int(m.i), "p": int(m.p)}
		var b = saved.get("bc")
		if b is Array and b.size() == 4:
			bc = b
	init_onguns(saved)
	if stock == null:
		refresh_stock()
	if quest == null:
		new_quest()
	daily_check()
	calc_offline(saved != null)
	login_check()
	wb = {"st": "idle", "t": DB.WB_FIRST, "x": 0.0, "y": 0.0, "id": -1, "life": 0.0}
	mobs = mobs.filter(func(o): return not o.boss and not o.raid and U.hyp(o.x - P.x, o.y - P.y) > 500)
	spawn_pet()
	cam.x = P.x
	cam.y = P.y
	next_stone = 12.0
	toast("Hoş geldin, " + P.name, DB.BANNERS[P.ban].col)
	ev("tip", {"k": "start"})
	log_(DB.RACES[P.race].town + " senin köyün. Dışarıdaki mor ışıklı mühür taşlarını ara.")
	log_("Demirci, Aktar ve Pazarcı köyünün ortasında.")
	log_("Sol üstteki ana görevi takip et; ekran kenarındaki oklar taşları ve boss'u gösterir.")
	ev("started", {})
	ev("save", {})

func to_start() -> void:
	dg = null
	war = null
	mercs = []
	chests = []
	fish = null
	mine = null
	P = null
	started = false
	paused = false
	pet = null
	boss = null
	mobs = []
	proj = []
	drops = []
	quest = null
	control = 0.0
	bless_t = 0.0
	inp = {"x": 0.0, "y": 0.0, "atk": false}
	ev("dungeon", {"on": false})

const SAVEK := ["name", "race", "gen", "ogc", "seen", "login_d", "login_s", "login_c", "ban", "cls", "lv", "xp", "gold", "hpPot", "mpPot", "shards", "w", "a", "stones", "bosses", "raids", "pet", "pets", "pet_on", "clan", "stall", "inv", "eq", "horse", "title",
	"at", "sp", "kp", "sl", "kills", "nk", "msold", "bk", "ach", "tips", "time", "mat", "daily", "fishN", "mineN", "dgWin", "warWin"]

func save_dict() -> Dictionary:
	if P == null:
		return {}
	P["seen"] = Time.get_unix_time_from_system()
	var o = {}
	for k in SAVEK:
		o[k] = P.get(k)
	var og := []
	for g in ong:
		og.append(int(g.own))
	return {"v": 4, "p": o, "ong": og, "control": control, "quest": quest, "mk": mk, "cash": cash, "stock": stock, "mkT": mk_t, "mq": mq, "bc": bc}

static func valid_save(s) -> bool:
	return s is Dictionary and s.has("p") and s.p is Dictionary and int(s.p.get("cls", -1)) in [0, 1, 2] and int(s.p.get("ban", -1)) in [0, 1, 2]

# ---------- ana döngü ----------
var _mq_t = 0.0
var _ach_t = 0.0

func update(dt: float) -> void:
	t += dt
	day = fmod(day + dt, 240.0)
	if bless_t > 0:
		bless_t -= dt
	var live: bool = started and P != null
	if live:
		P.st = stats()
		upd_auto(dt)
		upd_player(dt)
		upd_npcs(dt)
		upd_wb(dt)
		upd_gather(dt)
		if mercs.size() > 0:
			upd_mercs(dt)
		if dg != null:
			upd_dungeon(dt)
		else:
			next_stone -= dt
			if next_stone <= 0:
				next_stone = U.rnd(28, 42)
				if stones.size() < 9:
					spawn_stone(true)
			upd_onguns(dt)
			if war != null:
				upd_war(dt)
			else:
				war_t -= dt
				if war_t <= 0:
					war_t = 60.0
					if P.lv >= 5:
						start_war()
			chest_t -= dt
			if chest_t <= 0:
				chest_t = U.rnd(240, 360)
				if chests.size() < 2:
					spawn_chest()
			for c in chests:
				c.life -= dt
			chests = chests.filter(func(c): return c.life > 0)
		mk_tick -= dt
		if mk_tick <= 0:
			mk_tick = 4.0
			market_tick()
		mk_t -= dt
		if mk_t <= 0:
			refresh_stock()
		if full_t > 0:
			full_t -= dt
		if dg == null:
			next_raid -= dt
			if next_raid <= 0:
				next_raid = U.rnd(100, 160)
				spawn_raid()
		P.time += dt
		_mq_t -= dt
		if _mq_t <= 0:
			_mq_t = .5
			mq_check()
		_ach_t -= dt
		if _ach_t <= 0:
			_ach_t = 1.0
			check_ach()
			if is_night():
				tip("night")
		save_t -= dt
		if save_t <= 0:
			save_t = 10.0
			ev("save", {})
	else:
		var a = t * .04
		cam.x = CX + cos(a) * 520
		cam.y = CY + sin(a) * 380
	pop_t -= dt
	if pop_t <= 0 and dg == null:
		pop_t = .5
		populate()
	for m in mobs:
		if not m.dead:
			upd_mob(m, dt)
	separate()
	mobs = mobs.filter(func(m): return not m.dead)
	upd_stones(dt)
	upd_proj(dt)
	upd_drops(dt)
	upd_pet(dt)
	upd_zones(dt)
	if live:
		var k = minf(1, dt * 8)
		cam.x += (P.x - cam.x) * k
		cam.y += (P.y - cam.y) * k

func warm_up() -> void:
	for i in 6:
		spawn_stone(false)
	for i in 4:
		populate()

# ---------- oto av, oto beceri, oto iksir ----------
## Oyuncu yön vermediği sürece en yakın düşmana yürür ve saldırır; açıksa
## becerileri hazır oldukça kullanır, can ve mana azalınca iksir içer.
var auto := {"av": false, "sk": false}
var auto_tgt = null
var _auto_pot := 0.0

func upd_auto(dt: float) -> void:
	if P.dead > 0:
		return
	_auto_pot -= dt
	var st: Dictionary = P.st
	if (auto.av or auto.sk) and _auto_pot <= 0:
		if P.hp < st.maxHp * .38 and P.hpPot > 0:
			use_pot("hp")
			_auto_pot = 1.2
		elif P.mp < st.maxMp * .2 and P.mpPot > 0:
			use_pot("mp")
			_auto_pot = 1.2
	var man: Vector2 = inp.get("man", Vector2.ZERO)
	if not auto.av:
		if auto.sk:
			_auto_skills(nearest(P.x, P.y, DB.CLASSES[P.cls].range + 30))
		return
	if man != Vector2.ZERO or (dg == null and world.in_town(P.x, P.y) and auto_tgt == null):
		# elle yön verilince oto av bekler; köyde av yok
		if man == Vector2.ZERO and world.in_town(P.x, P.y):
			inp.x = 0.0
			inp.y = 0.0
			inp.atk = false
		auto_tgt = null
		return
	var tg = auto_tgt
	if tg == null or tg.get("dead", false) or float(tg.get("hp", 0)) <= 0 or U.hyp(tg.x - P.x, tg.y - P.y) > 1500:
		tg = _auto_pick()
		auto_tgt = tg
	if tg == null:
		inp.x = 0.0
		inp.y = 0.0
		inp.atk = false
		return
	var rng: float = DB.CLASSES[P.cls].range
	var dx: float = tg.x - P.x
	var dy: float = tg.y - P.y
	var d: float = U.hyp(dx, dy) - float(tg.get("r", 16))
	if d > rng * .8:
		inp.x = dx / maxf(1.0, U.hyp(dx, dy))
		inp.y = dy / maxf(1.0, U.hyp(dx, dy))
		inp.atk = d < rng
	else:
		inp.x = 0.0
		inp.y = 0.0
		inp.atk = true
		P.face = atan2(dy, dx)
	if auto.sk and d < rng + 30:
		_auto_skills(tg)

## Hedef seçimi görevi bilir: görevin istediği canavar ya da taş ve dünya boss'u önceliklidir.
func _auto_pick():
	var best = null
	var bd := 1400.0
	var want_m: String = String(quest.m) if quest != null and quest.k == "kill" else ""
	var want_s: bool = (quest != null and quest.k == "stone") or (mq.i < DB.MQ.size() and DB.MQ[mq.i].k == "stone")
	for e in foes():
		if dg == null and world.in_town(e.x, e.y):
			continue
		var d: float = U.hyp(e.x - P.x, e.y - P.y)
		var is_wb: bool = e.get("wb", false)
		# boss'lar ancak çok yakınsa seçilir (dünya boss'u hariç)
		if e.get("boss", false) and d > 300 and not is_wb:
			continue
		var w := d
		if is_wb:
			w = d * .2
		elif want_m != "" and String(e.get("type", "")) == want_m:
			w = d * .3
		elif want_s and e.get("isStone", false):
			w = d * .35
		if w < bd and d < 2600:
			bd = w
			best = e
	return best

func _auto_skills(tg) -> void:
	if tg == null:
		return
	var c: Dictionary = DB.CLASSES[P.cls]
	var hpk: float = P.hp / float(P.st.maxHp)
	for i in 3:
		var sk: Dictionary = c.sk[i]
		if P.lv < sk.lv or P.skCd[i] > 0 or P.mp < sk.mp:
			continue
		# 3. beceriler savunma/şifa: can azalınca kullanılır
		if i == 2 and P.cls != 1 and hpk > .65:
			continue
		use_skill(i)
		return

# ---------- günlük giriş takvimi ----------
## Bugün ilk girişse seriyi ilerletir (dün de girdiyse +1, yoksa 1. güne döner).
func login_check() -> void:
	var today := Time.get_date_string_from_system()
	if String(P.get("login_d", "")) == today:
		return
	var yday := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400)
	var s: int = int(P.get("login_s", 0))
	P["login_s"] = (s % 7) + 1 if String(P.get("login_d", "")) == yday else 1
	P["login_d"] = today
	P["login_c"] = false

func login_can() -> bool:
	return P != null and not bool(P.get("login_c", true)) and int(P.get("login_s", 0)) > 0

func login_gold(g: int) -> int:
	return int(round(g * (1.0 + P.lv * .15)))

func claim_login() -> Dictionary:
	if not login_can():
		return {}
	var r: Dictionary = DB.LOGIN_R[int(P.login_s) - 1]
	P.login_c = true
	if r.has("g"):
		P.gold += login_gold(r.g)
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
	return {"msg": str(P.login_s) + ". gün ödülü alındı!", "ok": true}

static func login_text(r: Dictionary, lv: int) -> String:
	var a := []
	if r.has("g"):
		a.append(U.fmt(int(round(r.g * (1.0 + lv * .15)))) + " altın")
	if r.has("hp"):
		a.append(str(r.hp) + " kırmızı + " + str(r.mp) + " mavi iksir")
	if r.has("yem"):
		a.append(str(r.yem) + " Pet Yemi")
	if r.has("musk"):
		a.append("Koruma Muskası")
	if r.has("sh"):
		a.append(str(r.sh) + " mühür parçası")
	if r.has("it"):
		a.append(DB.RAR[int(r.it)].n + " eşya")
	if r.has("pet"):
		a.append(DB.PET_R[int(r.pet)].n + " pet")
	return ", ".join(a)

# ---------- çevrimdışı kazanç ----------
## Sen yokken karakterin avlanmaya devam eder: en fazla 8 saatlik XP ve altın birikir.
var offline := {}

func calc_offline(from_save: bool) -> void:
	offline = {}
	var seen: float = float(P.get("seen", 0.0))
	if not from_save or seen <= 0:
		return
	var away: float = Time.get_unix_time_from_system() - seen
	if away < 180:
		return
	var h: float = minf(away / 3600.0, DB.OFF_MAX_H)
	var st: Dictionary = stats()
	offline = {"sec": int(away), "h": h,
		"xp": int(round(U.xp_need(P.lv) * .2 * h * (1 + st.xpB))),
		"g": int(round((90 + P.lv * 30) * h * (1 + st.goldB))),
		"k": int(round(h * 70)), "yem": int(h)}

func claim_offline() -> Dictionary:
	if offline.is_empty():
		return {}
	var o: Dictionary = offline
	offline = {}
	P.gold += int(o.g)
	if int(o.yem) > 0:
		add_mat("yem", int(o.yem))
	gain_xp(float(o.xp))
	beep(880, .3, "triangle", .05, 300)
	ev("save", {})
	return {"msg": "Çevrimdışı kazanç toplandı: +" + U.fmt(int(o.g)) + " altın, +" + U.fmt(int(o.xp)) + " XP", "ok": true}

# ---------- savaş gücü ----------
## Tek sayıyla karakterin gücü: saldırı (kritik ve hızla), dayanıklılık ve mana.
static func power_of(st: Dictionary) -> int:
	var off: float = st.atk * (1.0 + st.crit * .6) / maxf(.2, st.cd) * 2.2
	var tank: float = st.maxHp / maxf(.05, st.dr) * .3
	return int(round(off + tank + st.maxMp * .15 + st.ls * 400.0))

func power() -> int:
	return power_of(P.st) if P != null else 0

## Bu eşya takılsaydı güç ne olurdu?
func power_with(it: Dictionary) -> int:
	var p2: Dictionary = P.duplicate()
	var eq2: Dictionary = P.eq.duplicate()
	eq2[it.slot] = it
	p2.eq = eq2
	return power_of(stats(p2))

# ---------- dünya boss'u ----------
var wb := {"st": "idle", "t": 9999.0, "x": 0.0, "y": 0.0, "id": -1, "life": 0.0}

func wb_place() -> String:
	return DB.TIER_NAMES[clampi(world.tier_at(wb.x, wb.y), 0, 3)]

func upd_wb(dt: float) -> void:
	if P == null or P.lv < DB.WB_MIN_LV or dg != null:
		return
	match String(wb.st):
		"idle":
			wb.t -= dt
			if wb.t <= DB.WB_WARN:
				# yer seç: oyuncudan 700-1100 px uzakta, köy dışında
				for k in 40:
					var a := U.rnd(0, TAU)
					var d := U.rnd(700, 1100)
					var tx: float = P.x + cos(a) * d
					var ty: float = P.y + sin(a) * d
					if tx > 250 and ty > 250 and tx < W - 250 and ty < W - 250 and not world.near_town(tx, ty, 380) and not world.in_lake(tx, ty):
						wb.x = tx
						wb.y = ty
						break
				if wb.x == 0.0:
					wb.x = DB.CX + 900
					wb.y = DB.CY - 600
				wb.st = "warn"
				toast("Dünya Boss'u 1 dakika sonra " + wb_place() + "'da!", "#ffb35c")
				log_("Dünya Boss'u geliyor! Haritadaki taç işaretine git.")
		"warn":
			wb.t -= dt
			if wb.t <= 0:
				_wb_spawn()
		"live":
			wb.life -= dt
			var alive := false
			for m in mobs:
				if m.id == wb.id and not m.dead and m.hp > 0:
					alive = true
					break
			if not alive:
				wb.st = "idle"
				wb.t = DB.WB_EVERY
			elif wb.life <= 0:
				for m in mobs:
					if m.id == wb.id:
						m.dead = true
				if boss != null and boss.id == wb.id:
					boss = null
				toast("Dünya Boss'u çekip gitti…", "#cfc8d8")
				wb.st = "idle"
				wb.t = DB.WB_EVERY

func _wb_spawn() -> void:
	var tr: int = clampi(int(P.lv / 9), 0, 3)
	var type: String = DB.BOSS_T[tr]
	var lv: int = maxi(P.lv + 2, DB.BOSS_LV[tr])
	var m = mk_mob(type, wb.x, wb.y, lv, {"boss": true, "wb": true, "fb": 3.0, "ch": 6.0, "sp": 8.0, "state": "chase"})
	var b: Dictionary = DB.MOBS[type]
	m.maxHp = int(round(b.hp * (1 + .22 * (lv - 1)) * 3.0))
	m.hp = m.maxHp
	m.atk = b.atk * (1 + .24 * (lv - 1)) * .9
	m.name = "Dünya Boss'u: " + b.name
	if boss == null:
		boss = m
	wb.id = m.id
	wb.st = "live"
	wb.life = DB.WB_LIFE
	toast("Dünya Boss'u " + wb_place() + "'da doğdu!", "#ff7a3d")
	shake(.5)
	beep(110, .8, "sawtooth", .07, -40)

## Dünya boss'u yenilince ek ödül sandığı
func wb_reward(m: Dictionary) -> void:
	for i in 8:
		drop(m.x, m.y, "gold", int(round((300 + m.lv * 60) / 2.0)))
	drop(m.x, m.y, "item", roll_item(m.lv, 3))
	drop(m.x, m.y, "item", roll_item(m.lv, 2))
	for i in 3:
		drop(m.x, m.y, "shard", 1)
	drop(m.x, m.y, "mat", "musk")
	if randf() < .5:
		drop(m.x, m.y, "pet", roll_pet(2))
	toast("Dünya Boss'u yenildi! Ödül sandığı açıldı", "#ffd34d")
	wb.st = "idle"
	wb.t = DB.WB_EVERY
