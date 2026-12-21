class_name Sim
extends "res://src/core/sim_x.gd"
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
			if k == "av":
				# Oto Av becerileri de kendiliğinden kullanır
				auto.sk = auto.av
				if auto.av:
					tut_flag("auto")
					auto_home = Vector2(P.x, P.y)
					auto_ss = {"t": 0.0, "k": 0, "xp": 0, "g": 0}
					go = null
			if k == "av" and not auto.av:
				var mn: Vector2 = inp.get("man", Vector2.ZERO)
				inp.x = mn.x
				inp.y = mn.y
				inp.atk = false
			toast(("Oto Av" if k == "av" else "Oto Beceri") + (" açık" if auto[k] else " kapalı"), "#7dffb0" if auto[k] else "#cfc8d8")
			if k == "av" and auto.av:
				log_("Oto Av: en yakın canavara gider, becerileri kullanır, can azalınca iksir içer.")
		"autoq":
			# oto görev: görev kutusuna dokununca av ve beceri birlikte açılır
			auto.av = true
			auto.sk = true
			auto_tgt = null
			go = null
			auto_home = Vector2(P.x, P.y)
			auto_ss = {"t": 0.0, "k": 0, "xp": 0, "g": 0}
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
				if dg.get("arena", false):
					arena_end(false, "Arenadan çekildin")
				else:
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
		"dig":
			define_dig()
		"pano":
			if near_board() != null:
				return {"open": "pano"}
		"anit":
			if near_anit() != null:
				return {"open": "anit"}
		"talk":
			var n = near_npc()
			if n != null:
				if n.get("amb", false):
					npc_say(n, U.pick(DB.TALK.amb))
					return {}
				return {"open": n.id}
		"stall":
			var st = stall_by_id(int(parts[1]))
			if st != null and U.hyp(st.x - P.x, st.y - P.y) < 90:
				return {"open": "stall:" + str(st.id)}
		"stclose":
			var st2 = stall_by_id(int(P.get("tezgah", -1)))
			if st2 != null:
				_stall_close(st2)
				toast("Tezgâhını topladın", "#ffd34d")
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
			tut_flag("eq")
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
		"dput":
			r = depo_put(x)
		"dget":
			r = depo_get(x)
		"pteslim":
			r = pano_turn_in(int(x))
		"pdegis":
			r = pano_reroll(int(x))
		"sellmat":
			var g = 0
			for k in DB.SELLM:
				# panoda istenen malzeme satılmaz
				if pano_wants(k):
					continue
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
			var open = mk.filter(func(l): return not l.sold).size()
			if i < 0 or open >= 6:
				return r
			var it: Dictionary = P.inv[i]
			var pr: int = list_price(it, int(y))
			P.inv.remove_at(i)
			mk.append({"it": it, "price": pr, "p": 0.0, "sold": false})
			r = _ok(iname(it) + " tezgâhta: " + U.fmt(pr) + " altın")
		"stopen":
			r = stall_open(String(x) if x != null else "")
		"stbuy":
			r = buy_bmk_id(String(x))
		"sefer":
			r = sefer_start(String(x), int(y))
		"seferal":
			r = sefer_claim(String(x))
		"autoeq":
			P["autoeq"] = not (P.get("autoeq") == true)
			r = _ok("Daha güçlü eşyayı otomatik giy: " + ("açık" if P.autoeq else "kapalı"))
		"stclose":
			var st3 = stall_by_id(int(P.get("tezgah", -1)))
			if st3 != null:
				_stall_close(st3)
				r = _ok("Tezgâhını topladın")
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
		"kanal":
			r = set_kanal(int(x))
		"bk":
			if x == "low":
				r = book_add_low()
			else:
				r = book_add(x)
		"as":
			r = aset_act(x, y)
		"sort":
			r = sort_bag()
		"skset":
			r = sk_set(int(x))
		"skpick":
			r = sk_pick(int(x), int(y))
		"craft":
			r = craft(x, y)
		"use":
			if x == "harita":
				return define_start()
			r = use_elx(x)
		"mountup":
			r = mount_up()
		"tp":
			r = teleport(x, int(y) if y != "" else 0)
			if r.get("close", false):
				return r
		"goto":
			var gx := float(y)
			var gy := float(p[3]) if p.size() > 3 else 0.0
			goto(gx, gy, x)
			return {"close": true}
		"tit":
			if x == "" or x in P.titles:
				P.title = x
				P.st = stats()
				r = _ok(("Unvan takıldı: " + x) if x != "" else "Unvan çıkarıldı")
		"arena":
			r = arena_fight(int(x))
		"bmk":
			r = buy_bmk(int(x))
		"ashop":
			r = arena_buy(int(x))
		"offc":
			r = claim_offline()
		"enh":
			var res = enhance(x)
			if res.has("msg"):
				r = res
			tut_flag("enh")
		"pon":
			var pp = pet_by(x)
			if pp == null:
				return r
			if sefer_left(pp) >= 0.0:
				return _bad("Bu pet seferde")
			P.pet_on = "" if P.pet_on == x else x
			spawn_pet()
			P.st = stats()
			r = _ok(pet_name(pp) + (" yanında" if P.pet_on == x else " eve gönderildi"))
		"feed":
			r = feed_pet(x)
			tut_flag("feed")
		"pf":
			var pp = pet_by(x)
			if pp != null:
				pp.f[y] = not pp.f.get(y, true)
		"prel":
			var pp = pet_by(x)
			if pp == null:
				return r
			if sefer_left(pp) >= 0.0:
				return _bad("Seferdeki pet salınamaz")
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
				tut_flag("skill")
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


# ---------- oyun başlat / bitir ----------
func start_game(p: Dictionary, saved = null) -> void:
	init_player(p)
	px_hist = []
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
	bc = [0, 0, 0, 0, 0]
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
		var ph = saved.get("pxh", [])
		px_hist = ph if ph is Array else []
		var s = saved.get("stock")
		stock = s if s is Dictionary and s.has("items") else null
		mk_t = saved.get("mkT", 0.0)
		var m = saved.get("mq")
		if m is Dictionary and m.has("i"):
			mq = {"i": int(m.i), "p": int(m.p)}
		var b = saved.get("bc")
		if b is Array and b.size() >= 4:
			bc = b.duplicate()
			while bc.size() < 5:
				bc.append(0)
	init_onguns(saved)
	if stock == null:
		refresh_stock()
	if quest == null:
		new_quest()
	daily_check()
	calc_offline(saved != null)
	login_check()
	story_check()
	wb = {"st": "idle", "t": DB.WB_FIRST, "x": 0.0, "y": 0.0, "id": -1, "life": 0.0}
	evt = {"k": "", "t": DB.EVT_FIRST, "i": -1}
	auto = {"av": false, "sk": false}
	auto_tgt = null
	auto_home = Vector2.ZERO
	auto_ss = {"t": 0.0, "k": 0, "xp": 0, "g": 0}
	go = null
	aset()
	book_check()
	if int(P.get("tut", 0)) == 0 and P.lv >= 15:
		P["tut"] = DB.TUT.size()
	bots = []
	bmk = []
	stalls = []
	slot_st = {}
	# ilk açılışta köyde fiyat geçmişi olsun: ortalama hemen anlamlı
	if px_hist.is_empty():
		for i in 30:
			px_hist.append({"s": String(U.pick(DB.SLOTS).k), "r": [0, 0, 1, 1, 2, 3][i % 6], "k": snappedf(U.rnd(1.2, 1.9), .01)})
	world.dyn = []
	P.erase("tezgah")
	_bmk_t = 0.0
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

const SAVEK := ["name", "race", "gen", "ogc", "seen", "login_d", "login_s", "login_c", "login_m", "login_n", "kanal", "kanal_set", "book", "book_t", "kt", "aset", "sk_set", "sk_pick", "mount_lv", "tut", "tutf", "ebuf", "dfn", "dfk", "crafted", "titles", "wbk", "arena", "ban", "cls", "lv", "xp", "gold", "hpPot", "mpPot", "shards", "w", "a", "stones", "bosses", "raids", "pet", "pets", "pet_on", "clan", "stall", "inv", "eq", "horse", "title", "tezgah_t", "story", "autoeq",
	"at", "sp", "kp", "sl", "kills", "nk", "msold", "bk", "ach", "tips", "time", "mat", "daily", "fishN", "mineN", "dgWin", "warWin", "depo", "pano", "pano_n"]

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
	return {"v": 4, "wv": DB.WORLD_V, "p": o, "ong": og, "control": control, "quest": quest, "mk": mk, "cash": cash, "pxh": px_hist, "stock": stock, "mkT": mk_t, "mq": mq, "bc": bc}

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
		upd_evt(dt)
		upd_x(dt)
		upd_go()
		upd_tezgah()
		upd_pano(dt)
		upd_auto(dt)
		upd_player(dt)
		upd_npcs(dt)
		upd_wb(dt)
		if dg == null:
			upd_bots(dt)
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
				next_raid = U.rnd(100, 160) * rw_mul("raid")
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
			title_check()
			if is_night():
				tip("night")
		save_t -= dt
		if save_t <= 0:
			save_t = 10.0
			ev("save", {})
	else:
		var a = t * .04
		cam.x = DB.AX + cos(a) * 520
		cam.y = DB.AY + sin(a) * 380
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

func upd_auto(dt: float) -> void:
	if P.dead > 0:
		return
	_auto_pot -= dt
	var st: Dictionary = P.st
	var A: Dictionary = aset()
	if (auto.av or auto.sk) and _auto_pot <= 0:
		if P.hp < st.maxHp * float(A.hp) / 100.0 and P.hpPot > 0:
			use_pot("hp")
			_auto_pot = 1.2
		elif P.mp < st.maxMp * float(A.mp) / 100.0 and P.mpPot > 0:
			use_pot("mp")
			_auto_pot = 1.2
	var man: Vector2 = inp.get("man", Vector2.ZERO)
	if not auto.av:
		if auto.sk:
			_auto_skills(nearest(P.x, P.y, DB.CLASSES[P.cls].range + 30))
		return
	auto_ss.t += dt
	if go != null:
		auto_st = "Yolda"
		return
	if man != Vector2.ZERO or (dg == null and world.in_town(P.x, P.y) and auto_tgt == null):
		# elle yön verilince oto av bekler; köyde av yok
		if man == Vector2.ZERO and world.in_town(P.x, P.y):
			inp.x = 0.0
			inp.y = 0.0
			inp.atk = false
		auto_tgt = null
		auto_st = "Bekliyor" if man != Vector2.ZERO else "Köyde"
		return
	var R: float = float(DB.AV_R[clampi(int(A.r), 0, 2)][0])
	if auto_home == Vector2.ZERO or dg != null:
		auto_home = Vector2(P.x, P.y)
	var tg = auto_tgt
	if tg == null or tg.get("dead", false) or float(tg.get("hp", 0)) <= 0 or U.hyp(tg.x - P.x, tg.y - P.y) > 1500:
		tg = _auto_pick()
		auto_tgt = tg
	if tg == null:
		# alanın dışına çıktıysa başladığı yere döner
		var hd: float = U.hyp(auto_home.x - P.x, auto_home.y - P.y)
		if hd > 90 and dg == null:
			inp.x = (auto_home.x - P.x) / hd
			inp.y = (auto_home.y - P.y) / hd
			auto_st = "Alana dönüyor"
		else:
			inp.x = 0.0
			inp.y = 0.0
			auto_st = "Canavar bekliyor"
		inp.atk = false
		return
	var rng: float = DB.CLASSES[P.cls].range
	var dx: float = tg.x - P.x
	var dy: float = tg.y - P.y
	var dd: float = maxf(1.0, U.hyp(dx, dy))
	var d: float = dd - float(tg.get("r", 16))
	auto_st = "Savaşıyor" if d < rng else "Hedefe gidiyor"
	var kite: bool = bool(A.kite) and rng > 200 and not tg.get("isStone", false) and P.hp < st.maxHp * .95 and d < 90 and not tg.get("ranged", false)
	if kite:
		# menzilli sınıf: canavar dibine girince geri çekil
		inp.x = -dx / dd
		inp.y = -dy / dd
		inp.atk = true
		P.face = atan2(dy, dx)
		auto_st = "Mesafe koruyor"
	elif d > rng * .8:
		inp.x = dx / dd
		inp.y = dy / dd
		inp.atk = d < rng
	else:
		inp.x = 0.0
		inp.y = 0.0
		inp.atk = true
		P.face = atan2(dy, dx)
	if auto.sk and d < rng + 30:
		_auto_skills(tg)

## Hedef seçimi görevi bilir ve oto av ayarlarına uyar: av alanı, boss, taş, dünya boss'u, güçlü canavar.
func _auto_pick():
	var A: Dictionary = aset()
	var R: float = float(DB.AV_R[clampi(int(A.r), 0, 2)][0])
	var best = null
	var bd := 1e9
	var want_m: String = String(quest.m) if bool(A.q) and quest != null and quest.k == "kill" else ""
	var want_s: bool = bool(A.q) and ((quest != null and quest.k == "stone") or (mq.i < DB.MQ.size() and DB.MQ[mq.i].k == "stone"))
	var home: Vector2 = auto_home if auto_home != Vector2.ZERO else Vector2(P.x, P.y)
	for e in foes():
		if dg == null and world.in_town(e.x, e.y):
			continue
		var d: float = U.hyp(e.x - P.x, e.y - P.y)
		var is_wb: bool = e.get("wb", false)
		var is_st: bool = e.get("isStone", false)
		if is_wb:
			if not bool(A.wb):
				continue
		elif dg == null and U.hyp(e.x - home.x, e.y - home.y) > R:
			continue
		if is_st and not bool(A.stone):
			continue
		if e.get("boss", false) and not is_wb and (not bool(A.boss) or d > 300):
			continue
		if bool(A.strong) and not is_st and not is_wb and int(e.get("lv", 1)) >= P.lv + 5:
			continue
		var w := d
		if is_wb:
			w = d * .2
		elif want_m != "" and String(e.get("type", "")) == want_m:
			w = d * .3
		elif want_s and is_st:
			w = d * .35
		if w < bd and (d < 2600 or is_wb):
			bd = w
			best = e
	return best

func _auto_skills(tg) -> void:
	if tg == null:
		return
	var c: Dictionary = DB.CLASSES[P.cls]
	var A: Dictionary = aset()
	var hpk: float = P.hp / float(P.st.maxHp)
	for ii in A.so:
		var i: int = int(ii)
		if not bool(A.sk[i]):
			continue
		var sk: Dictionary = skd(i)
		if P.lv < sk.lv or P.skCd[i] > 0 or P.mp < sk.mp:
			continue
		# savunma ve şifa becerileri can azalınca kullanılır
		if String(sk.id) in DEF_SK and hpk > .65:
			continue
		use_skill(i)
		return

# ---------- günlük giriş takvimi (sim_x) ----------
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

# ---------- 7.7: hikâye, pet seferi, daha güçlü eşya ----------
func story_seen() -> int:
	var v = P.get("story") if P != null else null
	return int(v) if v != null else -1

## Irkın hikâyesinde bu görev sırasına ait sahne (yoksa boş)
func story_at(i: int) -> Array:
	for ch in DB.STORY[clampi(int(P.race), 0, 1)]:
		if int(ch[0]) == i:
			return ch[1]
	return []

## Ana görev ilerleyince sahne varsa bir kez göster
func story_check() -> void:
	if P == null:
		return
	var i: int = int(mq.i)
	if i > story_seen() and not story_at(i).is_empty():
		P["story"] = i
		ev("story", {"i": i})

## Açılmış sahneler (Hikâye sayfası için)
func story_list() -> Array:
	var out := []
	for ch in DB.STORY[clampi(int(P.race), 0, 1)]:
		if int(ch[0]) <= int(mq.i):
			out.append(int(ch[0]))
	return out

func mq_done() -> void:
	super()
	story_check()

## Çantaya yeni eşya girince (her yerden "bag_new" gelir) güçlü mü diye bak
func ev(kind: String, d := {}) -> void:
	super(kind, d)
	if kind == "bag_new" and P != null and started and not P.inv.is_empty():
		better_check(P.inv.back())

func now_s() -> float:
	return Time.get_unix_time_from_system()

## Pet seferi: kalan saniye (0 = döndü, -1 = seferde değil)
func sefer_left(pp: Dictionary) -> float:
	var sf = pp.get("sf")
	if sf == null:
		return -1.0
	return maxf(0.0, float(sf.t0) + float(DB.SEFER[int(sf.d)].t) - now_s())

func sefer_done_n() -> int:
	var n := 0
	if P == null:
		return 0
	for pp in P.pets:
		if sefer_left(pp) == 0.0:
			n += 1
	return n

func sefer_start(id: String, d: int) -> Dictionary:
	var f = pet_by(id)
	if f == null or d < 0 or d >= DB.SEFER.size():
		return _bad("Pet bulunamadı")
	var pp: Dictionary = f
	if pp.id == P.pet_on:
		return _bad("Yanındaki pet sefere çıkamaz; önce eve gönder")
	if sefer_left(pp) >= 0.0:
		return _bad("Bu pet zaten seferde")
	pp["sf"] = {"t0": now_s(), "d": d}
	beep(523, .15, "triangle", .04, 200)
	return _ok(pet_name(pp) + " " + String(DB.SEFER[d].n).to_lower() + "e çıktı")

## Seferden dönen petin getirdikleri (pet seviyesi ve nadirliği bereketi artırır)
func sefer_claim(id: String) -> Dictionary:
	var f = pet_by(id)
	if f == null or sefer_left(f) != 0.0:
		return _bad("Pet henüz dönmedi")
	var pp: Dictionary = f
	var S: Dictionary = DB.SEFER[int(pp.sf.d)]
	var m: float = sqrt(float(DB.PET_R[int(pp.r)].m)) * (1.0 + .1 * (int(pp.lv) - 1))
	var g: int = int(round((60 + P.lv * 12) * float(S.g) * m * U.rnd(.85, 1.15)))
	P.gold += g
	var got := [U.fmt(g) + " altın"]
	add_mat("yem", int(S.yem))
	got.append(str(S.yem) + " Pet Yemi")
	var pool := ["demir", "gumus", "altin", "f_sazan", "f_alabalik", "f_yayin", "kr_k", "kr_m", "kr_y", "kr_p"]
	for k in int(S.mat):
		var mk2: String = U.pick(pool)
		add_mat(mk2, 1)
		got.append(DB.MATS[mk2][0])
	var sh: int = int(S.sh) + (1 if randf() < fmod(float(S.sh), 1.0) else 0)
	if sh > 0:
		P.shards += sh
		got.append(str(sh) + " parça")
	if randf() < float(S.map):
		add_mat("harita", 1)
		got.append("Hazine Haritası")
	pp.erase("sf")
	stat_hook("gold", g)
	beep(880, .2, "triangle", .05, 300)
	log_(pet_name(pp) + " seferden döndü: " + ", ".join(got), "#f2c94c")
	return _ok(pet_name(pp) + " getirdi: " + ", ".join(got))

## Çantaya giren eşya şu an takılı olandan güçlüyse kart göster ya da (ayar açıksa) hemen giy
func better_check(it: Dictionary) -> void:
	if P == null or it.is_empty() or not DB.SLOTS.any(func(s): return s.k == it.get("slot", "")):
		return
	if P.lv < ireq(it) or (it.slot == "sil" and int(it.get("cls", P.cls)) != int(P.cls)):
		return
	var gain: int = power_with(it) - power()
	if gain <= 0:
		return
	if (P.get("autoeq") == true) and dg == null:
		var r = act("eq:" + String(it.id))
		if r.get("ok", false):
			toast(iname(it) + " giyildi (+" + U.fmt(gain) + " Güç)", DB.RAR[int(it.r)].c)
			return
	ev("better", {"id": String(it.id), "g": gain})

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
	return DB.TIER_NAMES[clampi(world.tier_at(wb.x, wb.y), 0, 4)]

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
					if tx > 250 and ty > 250 and tx < W - 250 and ty < W - 250 and not world.near_town(tx, ty, 380) and world.open_ground(tx, ty, 60):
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
	var tr: int = clampi(int(P.lv / 9), 0, DB.WB_T.size() - 1)
	var type: String = DB.WB_T[tr]
	var lv: int = maxi(P.lv + 2, [6, 13, 23, 36, 50, 55][tr])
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
	P.wbk = int(P.get("wbk", 0)) + 1
	wb.st = "idle"
	wb.t = DB.WB_EVERY

# ---------- unvanlar ----------
func _title_val(k: String) -> int:
	match k:
		"wbk":
			return int(P.get("wbk", 0))
		"npets":
			return P.pets.size()
		"maxp":
			var mx := 0
			for it in P.inv + P.eq.values():
				if it != null:
					mx = maxi(mx, int(it.get("p", 0)))
			return mx
		"arena10":
			return 1 if int(P.arena.get("best", 99)) <= 10 else 0
		"arena1":
			return 1 if int(P.arena.get("best", 99)) <= 1 else 0
		"mq":
			return 1 if mq.i >= DB.MQ.size() else 0
	return int(P.get(k, 0))

func title_check() -> void:
	if P == null:
		return
	if not P.get("titles") is Array:
		P.titles = []
	if String(P.get("title", "")) != "" and not P.title in P.titles:
		P.titles.append(P.title)
	for u in DB.UNVAN:
		if u[0] in P.titles:
			continue
		if _title_val(u[2]) >= int(u[3]):
			P.titles.append(u[0])
			toast("Yeni unvan: " + u[0], "#ffd34d")
			log_("Unvanı Menü > Unvanlar'dan tak: " + u[0])
			beep(1175, .4, "triangle", .06, 400)
			if String(P.get("title", "")) == "":
				P.title = u[0]


# ---------- arena ----------
func arena_init() -> void:
	if P.get("arena") is Dictionary and P.arena.has("lad"):
		return
	var lad := []
	var names: Array = DB.ARENA_NAMES.duplicate()
	names.shuffle()
	for i in DB.ARENA_N:
		var race := randi() % 2
		lad.append({"name": names[i % names.size()], "race": race, "cls": randi() % 3, "gen": randi() % 2, "ban": randi() % 3})
	lad.append({"me": true})
	P.arena = {"lad": lad, "t": DB.ARENA_TICKETS, "d": "", "best": 99, "w": 0, "ap": 0}

func arena_rank() -> int:
	arena_init()
	for i in P.arena.lad.size():
		if P.arena.lad[i].get("me", false):
			return i + 1
	return P.arena.lad.size()

func arena_daily() -> void:
	arena_init()
	var today := Time.get_date_string_from_system()
	if String(P.arena.get("d", "")) != today:
		P.arena.d = today
		P.arena.t = DB.ARENA_TICKETS

## Rakibin gücü sırasına göre: 1. sıradaki senden 4 seviye yukarıda ve Efsanevi giyer.
func arena_rival(i: int) -> Dictionary:
	var e: Dictionary = P.arena.lad[i]
	var s: float = float(DB.ARENA_N - i) / DB.ARENA_N
	var lv: int = clampi(P.lv - 2 + int(s * 6), 1, DB.MAX_LV)
	var r: int = 0 if s < .3 else (1 if s < .6 else (2 if s < .85 else 3))
	var fp: Dictionary = new_player(e.name, int(e.ban), int(e.cls), int(e.race), int(e.gen))
	fp.lv = lv
	fp.eq = {}
	for so in DB.SLOTS:
		var sl: String = so.k
		var it: Dictionary = mk_item_for(sl, lv, r, int(e.cls), int(e.race))
		it.p = int(s * 6)
		fp.eq[sl] = it
	var st: Dictionary = stats(fp)
	return {"e": e, "lv": lv, "st": st, "pw": power_of(st), "vis": String(fp.eq.sil.get("vis", "")), "r": r}

func arena_fight(i: int) -> Dictionary:
	arena_daily()
	var me: int = arena_rank() - 1
	if i < 0 or i >= me or i < me - 5:
		return {"msg": "Yalnız üstündeki 5 rakibe meydan okuyabilirsin", "ok": false}
	if int(P.arena.t) <= 0:
		return {"msg": "Bugünkü arena hakların bitti, yarın yenilenir", "ok": false}
	if dg != null or P.dead > 0:
		return {}
	var rv: Dictionary = arena_rival(i)
	P.arena.t = int(P.arena.t) - 1
	var G: Dictionary = world.dg
	var ret := {"x": P.x, "y": P.y}
	mobs.clear()
	boss = null
	proj.clear()
	fish = null
	mine = null
	dg = {"arena": true, "st": "fight", "i": i, "t": DB.ARENA_TIME, "ret": ret, "f": 0, "w": 0, "portal": null, "chest": null, "exit": null, "start": 2.0}
	P.x = G.x
	P.y = G.y + 160
	P.mount = false
	P.hp = P.st.maxHp
	P.mp = P.st.maxMp
	P.skCd = [0.0, 0.0, 0.0]
	P.buffs = {}
	auto.av = false
	cam.x = P.x
	cam.y = P.y
	var e: Dictionary = rv.e
	var st: Dictionary = rv.st
	var m = mk_mob("asker", G.x, G.y - 160, rv.lv, {"dg": 1, "arena": 1, "race": int(e.race), "gen": int(e.gen), "cls": int(e.cls), "ban": int(e.ban),
		"ranged": int(e.cls) != 0, "state": "chase", "name": e.name, "vis": rv.vis})
	m.maxHp = int(round(st.maxHp * DB.ARENA_HP))
	m.hp = m.maxHp
	m.atk = st.atk * DB.ARENA_ATK
	m.hx = m.x
	m.hy = m.y
	boss = m
	dg["rid"] = m.id
	ev("dungeon", {"on": true})
	toast("Arena: " + e.name + " (" + DB.title(int(e.race), int(e.cls), int(e.gen)) + ")", "#ffb35c")
	beep(220, .6, "sawtooth", .05, 80)
	return {"close": true}

func upd_arena(dt: float) -> void:
	dg.t -= dt
	var alive := false
	for m in mobs:
		if m.id == dg.rid and m.hp > 0 and not m.dead:
			alive = true
	if not alive:
		arena_end(true)
	elif dg.t <= 0:
		arena_end(false, "Süre doldu")

func arena_end(win: bool, msg := "") -> void:
	if dg == null or not dg.get("arena", false):
		return
	var g: Dictionary = dg
	dg = null
	mobs = mobs.filter(func(m): return not m.dg)
	boss = null
	proj.clear()
	P.dead = 0.0
	P.hp = maxf(P.hp, P.st.maxHp * .5)
	P.ivt = 2.0
	P.x = g.ret.x
	P.y = g.ret.y
	cam.x = P.x
	cam.y = P.y
	if pet != null:
		pet.x = P.x - 30
		pet.y = P.y
	ev("dungeon", {"on": false})
	var res := {"win": win}
	if win:
		var me: int = arena_rank() - 1
		var i: int = int(g.i)
		var lad: Array = P.arena.lad
		var tmp = lad[i]
		lad[i] = lad[me]
		lad[me] = tmp
		var nr: int = i + 1
		P.arena.best = mini(int(P.arena.get("best", 99)), nr)
		P.arena.w = int(P.arena.get("w", 0)) + 1
		var gold: int = 150 + P.lv * 25 + (DB.ARENA_N + 1 - nr) * 10
		var ap: int = 10 + (DB.ARENA_N + 1 - nr)
		P.gold += gold
		P.arena.ap = int(P.arena.get("ap", 0)) + ap
		res["rank"] = nr
		res["gold"] = gold
		res["ap"] = ap
		toast("Arena zaferi! Yeni sıran: " + str(nr), "#7dffb0")
		beep(988, .5, "triangle", .06, 500)
		q_prog("raid")
	else:
		P.arena.ap = int(P.arena.get("ap", 0)) + 3
		toast(msg if msg != "" else "Arenada yenildin", "#ff8a8a")
	res["msg"] = msg
	ev("arena_res", res)
	ev("save", {})

func arena_buy(i: int) -> Dictionary:
	arena_init()
	if i < 0 or i >= DB.ARENA_SHOP.size():
		return {}
	var e: Array = DB.ARENA_SHOP[i]
	if int(P.arena.get("ap", 0)) < int(e[1]):
		return {"msg": "Yeterli arena puanın yok", "ok": false}
	if (e[2] == "set2" or e[2] == "set3") and P.inv.size() >= DB.BAG:
		return {"msg": "Çantan dolu", "ok": false}
	P.arena.ap = int(P.arena.ap) - int(e[1])
	match e[2]:
		"musk":
			add_mat("musk")
		"yem":
			add_mat("yem", 10)
		"set2", "set3":
			var r: int = 2 if e[2] == "set2" else 3
			var it: Dictionary = mk_item_for(U.pick(DB.SET_SLOTS), P.lv, r, P.cls, P.race)
			if not it.has("set"):
				set_item(it, P.race)
			P.inv.append(it)
			return _ok(iname(it) + " çantana kondu")
	return _ok(e[0] + " alındı")

# ---------- yapay zekâ oyuncular ----------
## Gerçek oyuncu gibi davranırlar: köyde gezer, uygun bölgede avlanır, dünya boss'una koşar,
## sohbet eder ve senin yazdıklarına cevap verir. Ganimet ve XP almazlar; senin
## hedefine dokunmazlar ve dünya boss'unun son vuruşunu sana bırakırlar.
var bots := []
var _bot_talk_t := 12.0
var _bot_q := []
var bmk := []
var _bmk_t := 0.0

func init_bots() -> void:
	bots = []
	var names: Array = DB.BOT_NAMES.duplicate()
	names.shuffle()
	for i in DB.BOT_N:
		var race: int = i % 2
		var cls := randi() % 3
		var lv: int = clampi(P.lv + U.ri(-3, 6), 1, DB.MAX_LV)
		var r: int = 0 if lv < 10 else (1 if lv < 22 else 2)
		var w: Array = wpn_pick(cls, race, r)
		var hm: Dictionary = world.home(race)
		var clan: String = U.pick(DB.BOT_CLANS[race]) if randf() < .6 else ""
		var tit: String = U.pick(DB.UNVAN)[0] if randf() < .35 else ""
		var b := {"id": i, "name": names[i % names.size()], "race": race, "cls": cls, "gen": randi() % 2, "ban": randi() % 3, "lv": lv,
			"x": hm.x, "y": hm.y, "hx": hm.x, "hy": hm.y, "face": U.rnd(0, TAU), "moving": 0,
			"st": "town", "st_t": U.rnd(8, 70), "tx": hm.x, "ty": hm.y, "atkT": 0.0, "faT": -9.0, "clan": clan, "title": tit,
			"vis": w[0], "tgt": -1, "look_t": 0.0, "lvT": U.rnd(300, 600), "q": []}
		# ilk açılışta herkes meydana yığılmasın: bir kısmı zaten avda, kalanlar köyün dört bir yanında
		if i % 5 < 3:
			var sp := _bot_spot(b)
			b.x = sp.x
			b.y = sp.y
			b.st = "hunt"
			b.st_t = U.rnd(20, 160)
			b["sx"] = sp.x
			b["sy"] = sp.y
		else:
			var fs := world.free_spot(race)
			b.x = fs.x
			b.y = fs.y
		b.tx = b.x
		b.ty = b.y
		bots.append(b)

func _bot_spot(b: Dictionary) -> Vector2:
	var want: int = 0 if b.lv < 6 else (1 if b.lv < 13 else (2 if b.lv < 22 else (3 if b.lv < 34 else 4)))
	for k in 40:
		var x := U.rnd(300, W - 300)
		var y := U.rnd(300, W - 300)
		if world.near_town(x, y, 300) or not world.open_ground(x, y, 30):
			continue
		if world.tier_at(x, y) == want:
			return Vector2(x, y)
	return Vector2(DB.CX + U.rnd(-1200, 1200), DB.CY + U.rnd(-1200, 1200))

func _bot_go(b: Dictionary, x: float, y: float) -> void:
	b.q = []
	b.tx = x
	b.ty = y

## Köyden çık ya da köye dön: palisadın içinden değil, kapıdan geç
func _bot_route(b: Dictionary, x: float, y: float, leaving: bool) -> void:
	var ti: int = int(b.race)
	var gp: Array = world.gate_path(ti, Vector2(x, y) if leaving else Vector2(b.x, b.y))
	var q: Array
	if leaving:
		q = [gp[0], gp[1]]
		var arc: Array = world.around_to_gate(ti, Vector2(x, y), gp[1])
		arc.reverse()
		q.append_array(arc)
		q.append(Vector2(x, y))
	else:
		q = world.around_to_gate(ti, Vector2(b.x, b.y), gp[1])
		q.append_array([gp[1], gp[0], Vector2(x, y)])
	var first: Vector2 = q.pop_front()
	b.q = q
	b.tx = first.x
	b.ty = first.y

func upd_bots(dt: float) -> void:
	if P == null:
		return
	if bots.is_empty():
		init_bots()
	var wb_live: bool = String(wb.st) == "live"
	var wbm = null
	if wb_live:
		for m in mobs:
			if m.id == wb.id and not m.dead:
				wbm = m
	for b in bots:
		b.st_t -= dt
		b.atkT -= dt
		b.lvT -= dt
		if b.lvT <= 0:
			b.lvT = U.rnd(420, 720)
			if b.lv < mini(DB.MAX_LV, P.lv + 6):
				b.lv += 1
		var near_p: bool = U.hyp(b.x - P.x, b.y - P.y) < 900
		match String(b.st):
			"town":
				if b.moving == 0 and b.q.is_empty() and randf() < dt * .3:
					var fs := world.free_spot(int(b.race))
					_bot_go(b, fs.x, fs.y)
				if b.st_t <= 0:
					var sp := _bot_spot(b)
					_bot_route(b, sp.x, sp.y, true)
					b.st = "travel"
			"travel":
				if b.q.is_empty() and U.hyp(b.tx - b.x, b.ty - b.y) < 20:
					b.st = "hunt"
					b.st_t = U.rnd(60, 160)
					b["sx"] = b.x
					b["sy"] = b.y
			"hunt":
				if b.st_t <= 0:
					var fs := world.free_spot(int(b.race))
					_bot_route(b, fs.x, fs.y, false)
					b.st = "home"
				elif near_p:
					_bot_fight(b, dt, null)
				elif randf() < dt * .2:
					_bot_go(b, b.sx + U.rnd(-150, 150), b.sy + U.rnd(-150, 150))
			"stall":
				pass
			"home":
				if b.q.is_empty() and U.hyp(b.tx - b.x, b.ty - b.y) < 20:
					b.st = "town"
					b.st_t = U.rnd(20, 70)
			"boss":
				if wbm == null:
					b.st = "hunt"
					b.st_t = U.rnd(30, 90)
					b["sx"] = b.x
					b["sy"] = b.y
				else:
					_bot_fight(b, dt, wbm)
		# dünya boss'u: yakındakiler koşar
		if wbm != null and String(b.st) != "boss" and String(b.st) != "town" and String(b.st) != "stall" and b.q.is_empty() and not world.near_town(b.x, b.y, 120) and U.hyp(b.x - wbm.x, b.y - wbm.y) < 2200 and randf() < dt * .25:
			b.st = "boss"
			b.q = []
		# yürü
		var dx: float = b.tx - b.x
		var dy: float = b.ty - b.y
		var dd: float = U.hyp(dx, dy)
		if dd <= 6 and not b.q.is_empty():
			var nx: Vector2 = b.q.pop_front()
			b.tx = nx.x
			b.ty = nx.y
			dx = b.tx - b.x
			dy = b.ty - b.y
			dd = U.hyp(dx, dy)
		if dd > 6:
			var sp: float = 125.0 if String(b.st) != "town" else 70.0
			var mv := steer(b.x, b.y, dx / dd, dy / dd, minf(sp * dt, dd), 12.0)
			if mv == Vector2.ZERO:
				# yolu tıkalı: bu hedeften vazgeç
				if b.q.is_empty():
					b.tx = b.x
					b.ty = b.y
				b.moving = 0
			else:
				b.x += mv.x
				b.y += mv.y
				b.face = atan2(mv.y, mv.x)
				b.moving = 1
		else:
			b.moving = 0
	# sohbet
	_bot_talk_t -= dt
	if _bot_talk_t <= 0:
		_bot_talk_t = U.rnd(18, 45)
		bot_chatter()
	var keep := []
	for q in _bot_q:
		q.t -= dt
		if q.t <= 0:
			ev("botchat", q)
		else:
			keep.append(q)
	_bot_q = keep
	# yapay zekâ pazarı
	_bmk_t -= dt
	if _bmk_t <= 0:
		_bmk_t = 480.0
		bot_market()

func _bot_fight(b: Dictionary, dt: float, force) -> void:
	var rng: float = 60.0 if int(b.cls) == 0 else 230.0
	var tg = force
	if tg == null:
		b.look_t -= dt
		if b.tgt != -1:
			for m in mobs:
				if m.id == b.tgt and not m.dead and m.hp > 0:
					tg = m
		if tg == null and b.look_t <= 0:
			b.look_t = .6
			var bd := 420.0
			for m in mobs:
				if m.dead or m.hp <= 0 or m.boss or m.dg or m.get("og") != null or m.raid or world.near_town(m.x, m.y, 90):
					continue
				# oyuncunun yakınındaki ve vurduğu canavarlara dokunma
				if U.hyp(m.x - P.x, m.y - P.y) < 260 or m.hp < m.maxHp:
					continue
				var d: float = U.hyp(m.x - b.x, m.y - b.y)
				if d < bd:
					bd = d
					tg = m
			b.tgt = tg.id if tg != null else -1
	if tg == null:
		return
	var d: float = U.hyp(tg.x - b.x, tg.y - b.y)
	if d > rng * .85:
		_bot_go(b, tg.x - (tg.x - b.x) / maxf(d, 1) * rng * .7, tg.y - (tg.y - b.y) / maxf(d, 1) * rng * .7)
		return
	b.tx = b.x
	b.ty = b.y
	b.face = atan2(tg.y - b.y, tg.x - b.x)
	if b.atkT <= 0:
		b.atkT = U.rnd(.8, 1.2)
		b.faT = t
		var dmg: float = (10 + b.lv * 7) * U.rnd(.85, 1.15)
		if tg.get("wb", false):
			# son vuruş oyuncunun: boss'u %3'ün altına indirmez
			tg.hp = maxf(tg.maxHp * .03, tg.hp - dmg)
		else:
			tg.hp -= dmg
		burst(tg.x, tg.y - 10, "#ffffff", 4, 90, 2.0)
		if tg.hp <= 0 and not tg.get("wb", false):
			tg.hp = 0
			tg.dead = true
			burst(tg.x, tg.y, DB.MOBS[tg.type].body, 12, 180, 3)
			b.tgt = -1

## Ara ara bir yapay zekâ oyuncu sohbete yazar (genel, ırk ya da klan).
func bot_chatter() -> void:
	if bots.is_empty():
		return
	var b: Dictionary = U.pick(bots)
	var ch := "g"
	var x := randf()
	if String(P.get("clan", "")) != "" and x < .2:
		var cm := []
		for o in bots:
			if String(o.clan) == String(P.clan):
				cm.append(o)
		if cm.size() > 0:
			b = U.pick(cm)
			ch = "k"
	elif x < .45 and int(b.race) == int(P.race):
		ch = "r"
	var key := ch
	if String(wb.st) == "warn" or String(wb.st) == "live":
		key = "boss"
	_bot_q.append({"t": 0.0, "ch": ch, "n": bot_tag(b), "c": DB.BANNERS[int(b.ban)].col, "m": U.pick(DB.BOT_TALK[key])})

func bot_tag(b: Dictionary) -> String:
	return ("[" + String(b.clan) + "] " if String(b.clan) != "" else "") + String(b.name)

## Oyuncu yazınca 1-2 yapay zekâ oyuncu cevap verir.
func bot_reply(msg: String, ch: String) -> void:
	var low := msg.to_lower()
	var pool := []
	for e in DB.BOT_REPLY:
		for k in e[0]:
			if low.find(k) >= 0:
				pool = e[1]
				break
		if not pool.is_empty():
			break
	if pool.is_empty():
		if randf() < .5:
			return
		pool = ["Aynen.", "Haha :)", "Katılıyorum.", "Hadi bakalım!", "Kolay gelsin."]
	var cands := []
	for b in bots:
		if ch == "k" and String(b.clan) != String(P.get("clan", "")):
			continue
		if ch == "r" and int(b.race) != int(P.race):
			continue
		cands.append(b)
	cands.shuffle()
	for i in mini(cands.size(), 1 + (randi() % 2)):
		_bot_q.append({"t": U.rnd(1.5, 4.5) + i * 2.0, "ch": ch, "n": bot_tag(cands[i]), "c": DB.BANNERS[int(cands[i].ban)].col, "m": U.pick(pool)})

# ---------- köy tezgâhları ve köy ortalaması (7.5) ----------
## Köyün pazar yerindeki tezgâhlar: {id, ti, sp, x, y, seller, race, title, bot, me, ban}
var stalls := []
## Son satışlar: {s: yuva, r: nadirlik, k: fiyat / eşya değeri}
var px_hist := []

## Tezgâh başında: topla; yakında bir tezgâh: bak (köylüyle konuşmak daha yakınsa o önce gelir)
func cur_action():
	var ca = super()
	if P == null or not started or P.dead > 0 or dg != null or fish != null or mine != null:
		return ca
	if P.get("tezgah") != null:
		return {"l": "Tezgâhı topla", "a": "stclose", "hot": false}
	var best = null
	var bd := 64.0
	for st in stalls:
		if int(st.race) != int(P.race):
			continue
		var d := U.hyp(st.x - P.x, st.y - P.y)
		if d < bd:
			bd = d
			best = st
	if best == null:
		return ca
	if ca != null:
		if not String(ca.a).begins_with("talk:"):
			return ca
		var n = near_npc()
		if n != null and U.dist(n, P) < bd:
			return ca
	return {"l": "Tezgâha bak", "a": "stall:" + str(best.id), "hot": false}

func stall_by_id(id: int):
	for st in stalls:
		if int(st.id) == id:
			return st
	return null

func _spot_used(ti: int, i: int) -> bool:
	for st in stalls:
		if int(st.ti) == ti and int(st.sp) == i:
			return true
	return false

func _dyn_sync() -> void:
	world.dyn = []
	for st in stalls:
		world.dyn.append({"x": st.x, "y": st.y, "r": 20.0})

func _stall_close(st: Dictionary) -> void:
	stalls.erase(st)
	if st.me:
		P.erase("tezgah")
	else:
		bmk = bmk.filter(func(l): return int(l.get("st", -1)) != int(st.id))
		for b in bots:
			if int(b.id) == int(st.bot) and String(b.st) == "stall":
				b.st = "town"
				b.st_t = U.rnd(15, 60)
	_dyn_sync()

## Köydeki benzer eşyaların (aynı yuva, aynı nadirlik) tezgâh fiyatları ve son satışları.
## Eşyalar seviyeye göre değişir; bu yüzden fiyat / değer oranının ortalaması bu eşyanın değeriyle çarpılır.
func avg_price(it: Dictionary, skip := "") -> Dictionary:
	var pool := []
	for l in bmk:
		if skip != "" and String(l.it.id) == skip:
			continue
		pool.append([float(l.price) / maxf(1.0, ival(l.it)), 1.0, String(l.it.slot), int(l.it.r)])
	for l in mk:
		if skip != "" and String(l.it.id) == skip:
			continue
		if not l.sold:
			pool.append([float(l.price) / maxf(1.0, ival(l.it)), 1.0, String(l.it.slot), int(l.it.r)])
	for h in px_hist:
		pool.append([float(h.k), 2.0, String(h.s), int(h.r)])
	var s: String = it.slot
	var r: int = int(it.r)
	for lvl in 2:
		var sum := 0.0
		var w := 0.0
		var n := 0
		for e in pool:
			if e[3] == r and (lvl == 1 or e[2] == s):
				sum += e[0] * e[1]
				w += e[1]
				n += 1
		if n > 0:
			return {"v": _r5(sum / w * ival(it)), "n": n, "est": lvl == 1}
	return {"v": _r5(1.5 * ival(it)), "n": 0, "est": true}

func _r5(v: float) -> int:
	return maxi(5, int(round(v / 5.0)) * 5)

func list_price(it: Dictionary, j: int) -> int:
	var k: Array = DB.PRICE_K[clampi(j, 0, DB.PRICE_K.size() - 1)]
	return _r5(float(avg_price(it).v) * float(k[0]))

## 4 saniyelik zarda satılma şansı: köy ortalamasında %5, ucuzda daha çok, pahalıda daha az
func sale_p(price: int, it: Dictionary) -> float:
	var a: float = float(avg_price(it).v)
	return clampf(.05 * exp(-3.0 * (float(price) / maxf(1.0, a) - 1.0)), .004, .2)

func px_record(it: Dictionary, price: int) -> void:
	px_hist.append({"s": String(it.slot), "r": int(it.r), "k": snappedf(float(price) / maxf(1.0, ival(it)), .01)})
	while px_hist.size() > DB.PX_HIST:
		px_hist.pop_front()

func market_tick() -> void:
	var st = stall_by_id(int(P.get("tezgah", -1)))
	var boost: float = DB.STALL_BOOST if st != null else 1.0
	for l in mk:
		if not l.sold and randf() < sale_p(int(l.price), l.it) * boost:
			l.sold = true
			cash += l.price
			P.msold += 1
			px_record(l.it, int(l.price))
			q_prog("msell")
			mq_prog("msell")
			log_("Pazarda satıldı: " + l.it.name + " (+" + U.fmt(l.price) + " altın)")
			beep(1320, .12, "triangle", .04, 200)
			if st != null:
				txt(P.x, P.y, "+" + U.fmt(l.price) + " altın", "#f2c94c", true)
				# bir müşteri tezgâhın önüne gelir
				for b in bots:
					if int(b.race) == int(P.race) and String(b.st) == "town" and U.hyp(b.x - st.x, b.y - st.y) < 800:
						_bot_go(b, st.x + U.rnd(-26, 26), st.y + 46)
						break
	# yapay oyuncu tezgâhlarından başkaları da alır: köy ortalaması canlı kalsın
	for l in bmk.duplicate():
		if randf() < .006:
			px_record(l.it, int(l.price))
			bmk.erase(l)
			_stall_empty_check(int(l.get("st", -1)))

func _stall_empty_check(sid: int) -> void:
	var st = stall_by_id(sid)
	if st == null or st.me:
		return
	for l in bmk:
		if int(l.get("st", -1)) == sid:
			return
	_stall_close(st)

## Yapay oyuncuların köy tezgâhları: her köyde birkaç tezgâh, oyuncuya hep bir yer kalır
func bot_market() -> void:
	for st in stalls.duplicate():
		if not st.me:
			_stall_close(st)
	bmk = []
	for ti in 2:
		var spots: Array = world.stall_spots[ti]
		var free := []
		for i in spots.size():
			if not _spot_used(ti, i):
				free.append(i)
		free.shuffle()
		var want: int = mini(DB.STALL_N, spots.size() - 1) - (1 if P.get("tezgah") != null and int(P.race) == ti else 0)
		var cands: Array = bots.filter(func(b): return int(b.race) == ti and String(b.st) == "town")
		var others: Array = bots.filter(func(b): return int(b.race) == ti and String(b.st) != "town" and String(b.st) != "stall" and String(b.st) != "boss")
		cands.shuffle()
		others.shuffle()
		cands.append_array(others)
		for k in mini(want, mini(free.size(), cands.size())):
			var b: Dictionary = cands[k]
			var sp: Vector2 = spots[free[k]]
			var st := {"id": uid(), "ti": ti, "sp": free[k], "x": sp.x, "y": sp.y, "seller": String(b.name), "race": ti,
				"title": U.pick(DB.STALL_TITLES), "bot": int(b.id), "me": false, "ban": int(b.ban)}
			stalls.append(st)
			var seat := Vector2(sp.x, sp.y - 30)
			var was: String = b.st
			b.st = "stall"
			if U.hyp(b.x - P.x, b.y - P.y) > 1000:
				b.x = seat.x
				b.y = seat.y
				_bot_go(b, seat.x, seat.y)
			elif world.town_at(b.x, b.y) == ti and was == "town":
				_bot_go(b, seat.x, seat.y)
			else:
				_bot_route(b, seat.x, seat.y, false)
			b.face = PI / 2
			if ti == int(P.race):
				for j in U.ri(2, 3):
					var r: int = roll_r([45, 35, 16, 4])
					var cls: int = int(P.cls) if randf() < .6 else randi() % 3
					var it: Dictionary = mk_item_for(U.pick(DB.SLOTS).k, clampi(P.lv + U.ri(-2, 3), 1, DB.MAX_LV), r, cls, P.race)
					it.p = U.ri(0, 4)
					bmk.append({"it": it, "price": _r5(ival(it) * U.rnd(1.15, 1.95)), "seller": String(b.name), "st": st.id})
	_dyn_sync()

## Tezgâhını köyün pazar yerinde aç: oyuncuya en yakın boş yer
func stall_open(title: String) -> Dictionary:
	if P.get("tezgah") != null:
		return _bad("Tezgâhın zaten açık")
	if dg != null or P.dead > 0:
		return _bad("Şu an tezgâh açamazsın")
	var ti: int = int(P.race)
	if world.town_at(P.x, P.y, 40) != ti:
		return _bad("Tezgâhı kendi köyünün pazar yerinde açabilirsin")
	if mk.filter(func(l): return not l.sold).is_empty():
		return _bad("Önce tezgâha satılacak eşya koy")
	var spots: Array = world.stall_spots[ti]
	var best := -1
	var bd := 1e9
	for i in spots.size():
		if _spot_used(ti, i):
			continue
		var d := Vector2(P.x, P.y).distance_to(spots[i])
		if d < bd:
			bd = d
			best = i
	if best < 0:
		for st in stalls:
			if int(st.ti) == ti and not st.me:
				best = int(st.sp)
				_stall_close(st)
				break
	if best < 0:
		return _bad("Pazar yerinde boş yer yok")
	title = title.strip_edges().replace(":", " ").substr(0, 16)
	if title == "":
		title = String(P.get("tezgah_t", ""))
	if title == "":
		title = P.name + " Pazarı"
	P["tezgah_t"] = title
	var sp: Vector2 = spots[best]
	var st := {"id": uid(), "ti": ti, "sp": best, "x": sp.x, "y": sp.y, "seller": P.name, "race": ti, "title": title, "bot": -1, "me": true, "ban": int(P.ban)}
	stalls.append(st)
	P["tezgah"] = int(st.id)
	auto.av = false
	go = null
	P.x = sp.x
	P.y = sp.y - 30
	P.face = PI / 2
	cam.x = P.x
	cam.y = P.y
	_dyn_sync()
	toast("Tezgâhın açıldı: yanından geçenler daha sık alır", "#f2c94c")
	log_("Tezgâh açıkken satışlar %d kat hızlı. Yürüyünce tezgâh toplanır." % int(DB.STALL_BOOST + .5), "#f2c94c")
	return {"close": true}

## Tezgâh açıkken: yürürsen, ölürsen, zindana girersen ya da her şey satılırsa tezgâh toplanır
func upd_tezgah() -> void:
	if P == null or P.get("tezgah") == null:
		return
	var st = stall_by_id(int(P.tezgah))
	if st == null:
		P.erase("tezgah")
		return
	if mk.filter(func(l): return not l.sold).is_empty():
		_stall_close(st)
		toast("Tezgâhındaki her şey satıldı! Kasayı Pazarcı'dan topla", "#f2c94c")
	elif P.dead > 0 or dg != null or bool(auto.av) or U.hyp(P.x - st.x, P.y - (st.y - 30)) > 14:
		_stall_close(st)
		toast("Tezgâhını topladın", "#ffd34d")

func buy_bmk_id(iid: String) -> Dictionary:
	for i in bmk.size():
		if String(bmk[i].it.id) == iid:
			return buy_bmk(i)
	return _bad("Bu eşya artık satılmış")

func buy_bmk(i: int) -> Dictionary:
	if i < 0 or i >= bmk.size():
		return {}
	var l: Dictionary = bmk[i]
	if P.gold < int(l.price):
		return {"msg": "Yeterli altın yok", "ok": false}
	if P.inv.size() >= DB.BAG:
		return {"msg": "Çantan dolu", "ok": false}
	P.gold -= int(l.price)
	P.inv.append(l.it)
	px_record(l.it, int(l.price))
	bmk.remove_at(i)
	beep(1000, .1, "triangle", .04, 200)
	_stall_empty_check(int(l.get("st", -1)))
	return _ok(iname(l.it) + " alındı (" + String(l.seller) + ")")


# ---------- 8.1 Depo: köylerdeki ve Han'daki depocularda ortak, karaktere özel saklama ----------
func depo_list() -> Array:
	if not (P.get("depo") is Array):
		P["depo"] = []
	return P.depo

func depo_put(id: String) -> Dictionary:
	var i: int = _inv_idx(id)
	if i < 0:
		return _bad("Eşya bulunamadı")
	var d: Array = depo_list()
	if d.size() >= DB.DEPO_N:
		return _bad("Depo dolu (" + str(DB.DEPO_N) + ")")
	var it: Dictionary = P.inv[i]
	P.inv.remove_at(i)
	d.append(it)
	beep(520, .08, "triangle", .04)
	return _ok(iname(it) + " depoya kondu")

func depo_get(id: String) -> Dictionary:
	var d: Array = depo_list()
	for i in d.size():
		if String(d[i].id) == id:
			if P.inv.size() >= DB.BAG:
				return _bad("Çanta dolu")
			var it: Dictionary = d[i]
			d.remove_at(i)
			P.inv.append(it)
			beep(660, .08, "triangle", .04)
			return _ok(iname(it) + " çantaya alındı")
	return _bad("Eşya bulunamadı")

# ---------- 8.1 Görev Panosu: getir ve devriye işleri ----------
func near_board():
	if P == null or dg != null:
		return null
	for bd in world.boards:
		if U.hyp(bd.x - P.x, bd.y - P.y) < 80:
			return bd
	return null

## Oyuncunun seviyesine göre bölge
func pano_tier() -> int:
	for t in DB.TIER_LV.size():
		if int(P.lv) <= int(DB.TIER_LV[t][1]):
			return t
	return DB.TIER_LV.size() - 1

func pano_list() -> Array:
	if not (P.get("pano") is Array):
		P["pano"] = []
	var a: Array = P.pano
	while a.size() < DB.PANO_N:
		a.append(pano_new(a, "getir" if _pano_count(a, "getir") < DB.PANO_N - 1 else "devriye"))
	return a

func _pano_count(a: Array, k: String) -> int:
	var n := 0
	for q in a:
		if String(q.k) == k:
			n += 1
	return n

## Devriye yerleri: ongunlar, yer adları, Savaş Meydanı, Han ve kendi tarafındaki kamplar (seviyeye uygun olanlar)
func pano_places(t: int) -> Array:
	var out := []
	var home_tw: Dictionary = world.towns[int(P.race)]
	var foe_tw: Dictionary = world.towns[1 - int(P.race)]
	if t >= 1:
		var fixed := []
		for o in world.onguns:
			fixed.append([String(o.name) + " Ongunu", o.x, o.y + 90.0])
		for mk in world.marks:
			fixed.append([String(mk.n), mk.x, mk.y + 120.0])
		fixed.append(["Savaş Meydanı", world.warp.x, world.warp.y + 120.0])
		fixed.append(["Tarafsız Han", world.towns[2].x, world.towns[2].y + 200.0])
		for f in fixed:
			var ft: int = world.tier_at(f[1], f[2])
			if ft <= t + 1 and ft >= t - 1:
				out.append(f)
	for sl in world.slots:
		if int(sl.t) != t:
			continue
		if t <= 2 and U.hyp(sl.x - home_tw.x, sl.y - home_tw.y) > U.hyp(sl.x - foe_tw.x, sl.y - foe_tw.y):
			continue
		out.append([DB.camp_name(sl), sl.x, sl.y])
	return out

func pano_new(cur: Array, kind: String) -> Dictionary:
	var t: int = pano_tier()
	var lvf: float = 1.0 + .2 * (int(P.lv) - 1)
	var xpn: float = float(U.xp_need(int(P.lv)))
	if kind == "getir":
		var used := {}
		for q in cur:
			if String(q.k) == "getir":
				used[String(q.m)] = true
		var pool: Array = DB.TIER_MOBS[t].duplicate()
		if t >= 2:
			pool.append("ork")
		var free: Array = pool.filter(func(mb): return not used.has(String(DB.MOB_MAT.get(mb, ""))))
		if free.is_empty():
			free = pool
		var mob: String = U.pick(free)
		var m: String = DB.MOB_MAT[mob]
		var n: int = U.ri(3, 6)
		return {"k": "getir", "m": m, "mob": mob, "n": n, "g": int(round((n * float(DB.MATS[m][2]) * 1.6 + 20.0) * lvf)), "xp": int(round(xpn * (.05 + n * .01)))}
	var pl: Array = pano_places(t)
	if pl.is_empty():
		return pano_new(cur, "getir")
	var p: Array = U.pick(pl)
	var dm: float = U.hyp(float(p[1]) - P.x, float(p[2]) - P.y)
	return {"k": "devriye", "nm": String(p[0]), "x": float(p[1]), "y": float(p[2]), "ok": false,
		"g": int(round((40.0 + dm / 40.0) * lvf)), "xp": int(round(xpn * .09))}

func pano_wants(m: String) -> bool:
	var a = P.get("pano") if P != null else null
	if a is Array:
		for q in a:
			if String(q.k) == "getir" and String(q.m) == m:
				return true
	return false

func pano_done(q: Dictionary) -> bool:
	if String(q.k) == "getir":
		return int(P.mat.get(q.m, 0)) >= int(q.n)
	return bool(q.get("ok", false))

func pano_ready() -> int:
	var n := 0
	for q in pano_list():
		if pano_done(q):
			n += 1
	return n

func pano_turn_in(i: int) -> Dictionary:
	var a: Array = pano_list()
	if i < 0 or i >= a.size() or near_board() == null:
		return _bad("Panonun başında olmalısın")
	var q: Dictionary = a[i]
	if not pano_done(q):
		return _bad("İş daha bitmedi")
	if String(q.k) == "getir":
		P.mat[q.m] = int(P.mat.get(q.m, 0)) - int(q.n)
		if P.mat[q.m] <= 0:
			P.mat.erase(q.m)
	P.gold += int(q.g)
	gain_xp(float(q.xp))
	P["pano_n"] = int(P.get("pano_n", 0)) + 1
	a[i] = pano_new(a, String(q.k))
	beep(784, .25, "triangle", .06, 500)
	ev("save", {})
	return _ok("Pano işi teslim: +" + U.fmt(int(q.g)) + " altın, +" + U.fmt(int(q.xp)) + " TP")

func pano_cost() -> int:
	return 20 + int(P.lv) * 3

func pano_reroll(i: int) -> Dictionary:
	var a: Array = pano_list()
	if i < 0 or i >= a.size():
		return _bad("İş bulunamadı")
	if P.gold < pano_cost():
		return _bad("Altın yetmiyor")
	P.gold -= pano_cost()
	var k: String = String(a[i].k)
	var rest: Array = a.duplicate()
	rest.remove_at(i)
	a[i] = pano_new(rest, k)
	return _ok("Yeni iş asıldı")

## Tamamlanmamış devriyeler: hedefe varınca işaretlenir
var _pano_t := 0.0
func upd_pano(dt: float) -> void:
	_pano_t -= dt
	if _pano_t > 0 or dg != null or P.dead > 0:
		return
	_pano_t = .5
	var a = P.get("pano")
	if not (a is Array):
		return
	for q in a:
		if String(q.k) == "devriye" and not bool(q.get("ok", false)) and U.hyp(float(q.x) - P.x, float(q.y) - P.y) < 190:
			q["ok"] = true
			toast("Devriye tamam: " + String(q.nm) + " · panoya dön", "#e8d39a")
			beep(700, .2, "triangle", .05, 400)

## Görevler kutusundaki satır
func pano_line(q: Dictionary) -> String:
	if String(q.k) == "getir":
		var have: int = mini(int(P.mat.get(q.m, 0)), int(q.n))
		return "Pano: " + DB.MATS[q.m][0] + " " + str(have) + "/" + str(q.n)
	return "Pano: " + String(q.nm) + (" ✓" if bool(q.get("ok", false)) else " devriyesi")
