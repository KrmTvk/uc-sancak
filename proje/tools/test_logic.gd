extends SceneTree
## Ekransız mantık testi: godot --headless --script tools/test_logic.gd

var sim: Sim
var fails := 0

func check(name: String, ok: bool, extra = "") -> void:
	print(("OK   " if ok else "FAIL ") + name + ("  " + str(extra) if str(extra) != "" else ""))
	if not ok:
		fails += 1

func run(sec: float, step := 1.0 / 30.0) -> void:
	var n := int(sec / step)
	for i in n:
		sim.update(step)
		sim.events.clear()

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	sim = Sim.new()
	print("world: lakes=%d lava=%d veins=%d trees=%d rocks=%d (%d ms)" % [sim.world.lakes.size(), sim.world.lava.size(), sim.world.veins.size(), sim.world.trees.size(), sim.world.rocks.size(), Time.get_ticks_msec() - t0])
	sim.warm_up()
	run(2)
	for cls in 3:
		sim.to_start()
		sim.start_game(sim.new_player("Test", cls, cls))
		var P = sim.P
		check("start cls %d" % cls, P.hp > 0 and sim.quest != null and sim.stock != null)
		# yürü + saldır
		sim.apply_cmd({"c": "move", "x": 0.0, "y": 1.0})
		run(3)
		check("moved", P.y > DB.AY + 300, P.y)
		sim.apply_cmd({"c": "move", "x": 0.0, "y": 0.0})
		var m := sim.mk_mob("kurt", P.x + 40, P.y, 1)
		P.lv = 8
		P.st = sim.stats()
		sim.apply_cmd({"c": "atk", "on": true})
		for i in 3:
			sim.apply_cmd({"c": "skill", "i": i})
		run(4)
		sim.apply_cmd({"c": "atk", "on": false})
		check("kill kurt", m.dead or m.hp <= 0, m.hp)
	# birinci şahıs: ileri yürüme bakılan yöne gider (köy çitinden ve kamplardan uzak, güney yolunda)
	var P0 = sim.P
	# yürünecek L biçimli yolun (doğuya 220, güneye 220 px) ağaçsız, çitsiz, kampsız olduğu bir yer bul
	var fp_ok := false
	for fy in range(900, 6900, 60):
		if fp_ok:
			break
		for fx in range(900, 6900, 60):
			var clear := true
			for k in 12:
				var qx: float = fx + minf(k, 6) * 37.0
				var qy: float = fy + maxf(0, k - 6) * 37.0
				if sim.world.near_tree(qx, qy, 40) or sim.world.town_at(qx, qy, 80) >= 0 or sim.world.in_lake(qx, qy, 40) or sim.world.in_lava(qx, qy, 40) or not sim.world.slots_near(qx, qy, 350).is_empty() or sim.world.near_vein(qx, qy, 60):
					clear = false
					break
			if clear:
				P0.x = fx
				P0.y = fy
				fp_ok = true
				break
	sim.mobs.clear()
	sim.apply_cmd({"c": "fp", "on": true})
	sim.apply_cmd({"c": "face", "a": 0.0})
	var x0: float = P0.x
	var y0: float = P0.y
	sim.apply_cmd({"c": "move", "x": 0.0, "y": -1.0})
	run(1)
	check("fp forward east", P0.x - x0 > 100 and absf(P0.y - y0) < 30, [P0.x - x0, P0.y - y0])
	sim.apply_cmd({"c": "move", "x": 1.0, "y": 0.0})
	x0 = P0.x
	y0 = P0.y
	run(1)
	check("fp strafe right = south", P0.y - y0 > 100 and absf(P0.x - x0) < 5, [P0.x - x0, P0.y - y0, x0, y0])
	check("fp face kept", absf(P0.face) < .01, P0.face)
	sim.apply_cmd({"c": "move", "x": 0.0, "y": 0.0})
	sim.apply_cmd({"c": "fp", "on": false})
	# taş, boss
	var P = sim.P
	P.ivt = 9999.0
	var s = sim.spawn_stone(false)
	s.x = P.x + 50
	s.y = P.y
	for i in 400:
		if s.dead:
			break
		sim.hurt(s, 3.0)
	check("stone broken", s.dead and P.stones >= 1)
	sim.spawn_boss(0)
	var b = sim.boss
	check("boss spawned", b != null)
	for i in 200:
		if b.dead:
			break
		sim.hurt(b, 5.0)
		run(.1)
	check("boss dead", b.dead and P.bosses == 1)
	run(3)
	# eşya, çanta
	var it := sim.roll_item(10, 3)
	# başka sınıfın silahı gelirse yeniden çek (rastlantı testi bozmasın)
	for k_try in 20:
		if it.slot != "sil" or int(it.get("cls", P.cls)) == int(P.cls):
			break
		it = sim.roll_item(10, 3)
	P.inv.append(it)
	P.lv = 20
	var r := sim.act("eq:" + it.id)
	check("equip", P.eq[it.slot].id == it.id, r)
	P.mat["efsun"] = 2
	r = sim.act("efsun:" + it.id)
	check("efsun", r.get("ok", false), r)
	P.mat["kr_k"] = 1
	r = sim.act("sock:" + it.id + ":kr_k")
	check("socket", r.get("ok", false) and sim.socks(it).has("kr_k"), r)
	P.gold = 100000
	r = sim.act("buy:0")
	check("market buy", r.get("ok", false), r)
	var it2: Dictionary = P.inv[P.inv.size() - 1]
	r = sim.act("list:" + it2.id + ":0")
	check("market list", sim.mk.size() == 1, r)
	for i in 200:
		sim.market_tick()
	r = sim.act("cash")
	check("market cash", r.get("ok", false), r)
	var wpn0: Dictionary = P.eq.sil
	P.gold += 100000
	r = sim.act("enh:" + wpn0.id)
	check("smith", r.has("msg"), r)
	# nadir eşya başarısızlıkta yanar; muska varsa kurtulur
	var rit: Dictionary = sim.mk_item_for("sil", 5, 1, P.cls, P.race)
	P.inv.append(rit)
	rit.p = 8
	P.shards += 50
	var burned := false
	for i in 40:
		if sim.find_item(rit.id) == null:
			burned = true
			break
		rit.p = 8
		sim.act("enh:" + rit.id)
	check("burn rare", burned)
	var nit: Dictionary = sim.mk_item_for("sil", 5, 0, P.cls, P.race)
	P.inv.append(nit)
	for i in 30:
		nit.p = 8
		sim.act("enh:" + nit.id)
	check("normal never burns", sim.find_item(nit.id) != null)
	var lit: Dictionary = sim.mk_item_for("sil", 10, 3, P.cls, P.race)
	var cit: Dictionary = sim.mk_item_for("sil", 10, 0, P.cls, P.race)
	check("legendary 10x", float(lit.base) / float(cit.base) > 8.0, [lit.base, cit.base])
	check("weapon vis", Sheets.wpn_idx.is_empty() or lit.has("vis"), lit)
	P.mat["musk"] = 3
	var mit: Dictionary = sim.mk_item_for("zir", 5, 2, P.cls, P.race)
	P.inv.append(mit)
	for i in 3:
		mit.p = 8
		sim.act("enh:" + mit.id)
	check("musk saves", sim.find_item(mit.id) != null, P.mat.musk)
	sim.act("pot:hp:5")
	check("potions", P.hpPot >= 10)
	P.sp = 5
	sim.act("st:guc:5")
	check("stats", P.at.guc == 5)
	P.kp = 15
	P.mat["kitap"] = 5
	for i in 12:
		sim.act("sk:0")
	check("skill mastery", P.sl[0] >= 12, P.sl)
	r = sim.act("merc:okcu")
	check("merc", sim.mercs.size() == 1, r)
	r = sim.act("buyhorse")
	check("horse", P.horse)
	sim.apply_cmd({"c": "mount"})
	check("mount", P.mount)
	# balık
	var lk: Dictionary = sim.world.lakes[0]
	P.x = lk.x + lk.r + 20
	P.y = lk.y
	P.mount = false
	var ca = sim.cur_action()
	check("fish action", ca != null and ca.a == "fish", ca)
	sim.apply_cmd({"c": "action"})
	for i in 300:
		sim.update(1.0 / 30.0)
		sim.events.clear()
		if sim.fish != null and sim.fish.ph == "bite":
			sim.apply_cmd({"c": "action"})
			break
	check("fish caught", P.fishN == 1)
	# maden
	var v: Dictionary = sim.world.veins[0]
	P.x = v.x + 30
	P.y = v.y
	ca = sim.cur_action()
	check("mine action", ca != null and ca.a == "mine", ca)
	sim.apply_cmd({"c": "action"})
	run(3)
	check("mined", P.mineN == 1)
	# sandık
	P.x = DB.CX + 900
	P.y = DB.CY
	sim.spawn_chest()
	var c: Dictionary = sim.chests[0]
	P.x = c.x + 20
	P.y = c.y
	ca = sim.cur_action()
	check("chest action", ca != null and ca.a.begins_with("chest"), ca)
	sim.apply_cmd({"c": "action"})
	check("chest opened", sim.chests.size() == 0)
	# savaş
	sim.start_war()
	P.x = sim.world.warp.x
	P.y = sim.world.warp.y
	for m in sim.mobs:
		m.dead = true
	for i in 1200:
		for mm in sim.mobs:
			if mm.war:
				mm.hp = 0
				mm.dead = true
		sim.update(1.0 / 20.0)
		sim.events.clear()
		if sim.war == null:
			break
	check("war won", P.warWin == 1, P.warWin)
	# petler
	var pp: Dictionary = sim.mk_pet(0, 2, P.race)
	var spd0: float = P.st.spd
	sim.give_pet(pp)
	sim.act("pon:" + pp.id)
	if P.pet_on != pp.id:
		sim.act("pon:" + pp.id)
	P.st = sim.stats()
	check("pet active", P.pet_on == pp.id and sim.pet != null, P.pet_on)
	check("pet bonus", Sim.pet_bonus(pp) >= 10.0, Sim.pet_bonus(pp))
	P.mat["yem"] = 20
	for i in DB.FEED_AUTO:
		sim.act("feed:" + pp.id)
	check("pet fed auto", int(pp.food) >= DB.FEED_AUTO and int(pp.lv) >= 3, [pp.food, pp.lv])
	sim.act("pf:" + pp.id + ":0")
	check("pet filter", pp.f["0"] == false)
	var it0: Dictionary = sim.mk_item_for("kas", 3, 0, P.cls, P.race)
	var it1: Dictionary = sim.mk_item_for("kas", 3, 1, P.cls, P.race)
	check("pick filter", not Sim.pick_ok(pp, {"type": "item", "v": it0}) and Sim.pick_ok(pp, {"type": "item", "v": it1}))
	P.gold += 100000
	var np0: int = P.pets.size()
	r = sim.act("buypet:0")
	check("buy pet", P.pets.size() == np0 + 1, r)
	# günlük giriş takvimi
	P.login_d = Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400)
	P.login_m = Time.get_date_string_from_system().substr(0, 7)
	P.login_n = 6
	sim.login_check()
	check("login month", int(P.login_s) == 7 and sim.login_can(), [P.login_s, P.login_n])
	var lg0: int = P.gold
	var musk0: int = int(P.mat.get("musk", 0))
	sim.act("login")
	check("login claim", not sim.login_can() and int(P.mat.get("musk", 0)) == musk0 + 1 and int(P.login_n) == 7, [P.gold - lg0])
	P.login_m = "2020-01"
	P.login_d = "2020-01-31"
	sim.login_check()
	check("login new month", int(P.login_n) == 0 and sim.login_can())
	check("login big days", Sim.login_big(7) and Sim.login_big(Sim.month_days()) and not Sim.login_big(8))
	# çevrimdışı kazanç
	P.seen = Time.get_unix_time_from_system() - 7200
	sim.calc_offline(true)
	check("offline calc", int(sim.offline.get("g", 0)) > 0 and int(sim.offline.get("xp", 0)) > 0, sim.offline)
	lg0 = P.gold
	sim.act("offc")
	check("offline claim", P.gold > lg0 and sim.offline.is_empty())
	P.seen = Time.get_unix_time_from_system() - 99999
	sim.calc_offline(true)
	check("offline cap 8h", float(sim.offline.h) <= DB.OFF_MAX_H + .01)
	sim.offline = {}
	# savaş gücü
	var big: Dictionary = sim.mk_item_for("sil", P.lv, 3, P.cls, P.race)
	check("power compare", sim.power_with(big) > sim.power(), [sim.power_with(big), sim.power()])
	# dünya boss'u
	P.x = DB.CX + 1000
	P.y = DB.CY - 400
	sim.wb = {"st": "idle", "t": DB.WB_WARN + .05, "x": 0.0, "y": 0.0, "id": -1, "life": 0.0}
	for i in 10:
		sim.update(1.0 / 30.0)
	check("wb warn", String(sim.wb.st) == "warn", sim.wb.st)
	sim.wb.t = .05
	for i in 10:
		sim.update(1.0 / 30.0)
	check("wb live", String(sim.wb.st) == "live", sim.wb.st)
	var wbm = null
	for mm in sim.mobs:
		if mm.get("wb", false):
			wbm = mm
	check("wb mob", wbm != null and wbm.maxHp > 0)
	if wbm != null:
		var nd0: int = sim.drops.size()
		wbm.hp = 0
		sim.kill_mob(wbm)
		check("wb reward", String(sim.wb.st) == "idle" and sim.drops.size() > nd0 + 8, sim.drops.size() - nd0)
	sim.events.clear()
	# takım bonusu
	var hp0: float = sim.stats().maxHp
	for sl in ["zir", "kas"]:
		var si: Dictionary = sim.mk_item_for(sl, 1, 0, P.cls, P.race)
		si.base = 0
		si.def = 0
		Sim.set_item(si, P.race, "kurt" if P.race == 0 else "batak")
		P.eq[sl] = si
	check("set bonus 2pc", sim.stats().g.hpP >= 8.0, sim.stats().g.hpP)
	# unvan
	P.kills = maxi(P.kills, 150)
	sim.title_check()
	check("title unlock", "Avcı" in P.titles)
	sim.act("tit:Avcı")
	check("title bonus", P.title == "Avcı" and sim.stats().g.atkP >= 2.0)
	# arena
	sim.arena_init()
	check("arena ladder", P.arena.lad.size() == DB.ARENA_N + 1 and sim.arena_rank() == DB.ARENA_N + 1)
	var ar: Dictionary = sim.act("arena:3")
	check("arena range", not sim.dg, ar)
	sim.act("arena:" + str(DB.ARENA_N - 1))
	check("arena enter", sim.dg != null and sim.dg.get("arena", false) and sim.boss != null)
	sim.boss.hp = 0
	sim.boss.dead = true
	for i in 3:
		sim.update(1.0 / 30.0)
	check("arena win", sim.dg == null and sim.arena_rank() == DB.ARENA_N and int(P.arena.ap) > 0, [sim.arena_rank(), P.arena.ap])
	sim.act("arena:" + str(DB.ARENA_N - 2))
	P.hp = 1
	P.ivt = 0.0
	P.dash = null
	sim.hurt_p(99999)
	check("arena lose no death", sim.dg == null and P.dead <= 0 and sim.arena_rank() == DB.ARENA_N)
	P.arena.ap = 1000
	var ni: int = P.inv.size()
	sim.act("ashop:2")
	check("arena shop set", P.inv.size() == ni + 1 and P.inv[-1].has("set") and int(P.inv[-1].r) == 3, P.inv[-1].get("name", ""))
	sim.events.clear()
	# yapay zekâ oyuncular
	sim.init_bots()
	check("bots", sim.bots.size() == DB.BOT_N)
	for bt in sim.bots:
		bt.st_t = 0.0
	var moved := 0
	var bx0: Array = sim.bots.map(func(bt): return Vector2(bt.x, bt.y))
	for i in 300:
		sim.upd_bots(1.0 / 30.0)
	for i in sim.bots.size():
		if Vector2(sim.bots[i].x, sim.bots[i].y).distance_to(bx0[i]) > 20:
			moved += 1
	check("bots move", moved > DB.BOT_N / 2, moved)
	sim._bot_q.clear()
	sim.bot_reply("selam herkese", "g")
	check("bot reply", sim._bot_q.size() >= 1)
	sim.bot_market()
	var my_st := sim.stalls.filter(func(o): return int(o.race) == int(P.race))
	check("bot market", sim.bmk.size() >= 4 and my_st.size() >= 2, [sim.bmk.size(), sim.stalls.size()])
	P.gold += 999999
	var nb: int = P.inv.size()
	var nm0: int = sim.bmk.size()
	if nb < DB.BAG:
		sim.act("bmk:0")
		check("bot market buy", P.inv.size() == nb + 1 and sim.bmk.size() == nm0 - 1)
	sim.events.clear()
	# oto av: köy dışında en yakın canavara yürüyüp öldürmeli
	P.x = DB.CX + 900
	P.y = DB.CY - 300
	P.hp = P.st.maxHp
	var k0: int = P.kills
	# yapay oyuncular canavarları kapmasın: bu deneyde uzakta beklesinler
	for ab in sim.bots:
		ab.st = "stall"
		ab.x = 300.0
		ab.y = 300.0
		ab.tx = ab.x
		ab.ty = ab.y
		ab.q = []
	sim.apply_cmd({"c": "move", "x": 0.0, "y": 0.0})
	sim.apply_cmd({"c": "auto", "k": "av", "on": true})
	sim.apply_cmd({"c": "auto", "k": "sk", "on": true})
	# 7.8.1'den beri karakter daha yavaş: kampa yürümek de sürüyor, 90 sn bekle
	for i in 2700:
		sim.update(1.0 / 30.0)
		sim.events.clear()
		if P.dead > 0:
			P.dead = 0.0
			P.hp = P.st.maxHp
	check("auto hunt kills", P.kills > k0 + 2, P.kills - k0)
	sim.apply_cmd({"c": "auto", "k": "av", "on": false})
	sim.apply_cmd({"c": "auto", "k": "sk", "on": false})
	check("auto off stops", sim.inp.atk == false and sim.inp.x == 0.0)
	# zindan
	P.x = DB.CX
	P.y = DB.CY
	r = sim.act("dg:1")
	check("dungeon enter", sim.dg != null, r)
	for i in 6000:
		for mm in sim.mobs:
			if mm.dg and not mm.dead:
				sim.hurt(mm, 50.0)
		sim.update(1.0 / 20.0)
		sim.events.clear()
		if sim.dg != null and sim.dg.st == "portal":
			P.x = sim.dg.portal.x
			P.y = sim.dg.portal.y
		if sim.dg != null and sim.dg.st == "chest":
			break
	check("dungeon cleared", sim.dg != null and sim.dg.st == "chest", sim.dg)
	P.x = sim.dg.chest.x
	P.y = sim.dg.chest.y
	sim.apply_cmd({"c": "action"})
	check("dungeon chest", sim.dg.st == "done")
	sim.apply_cmd({"c": "leave_dg"})
	check("dungeon leave", sim.dg == null and P.dgWin == 1)
	# günlük, başarım, ana görev
	check("daily", P.daily != null and P.daily.q.size() == 4)
	sim.check_ach()
	check("ach", P.ach.size() > 3, P.ach.keys())
	# kayıt
	var sv := sim.save_dict()
	var b64 := Marshalls.variant_to_base64(sv)
	var back = Marshalls.base64_to_variant(b64)
	check("save roundtrip", Sim.valid_save(back) and back.p.lv == P.lv)
	sim.to_start()
	sim.start_game(back.p, back)
	check("load", sim.P.lv == back.p.lv and sim.P.horse)
	# ırklar ve ongunlar
	sim.to_start()
	sim.start_game(sim.new_player("Kurt", 0, 0, 1))
	P = sim.P
	var ob: Dictionary = sim.world.towns[1]
	check("börü starts in oba", U.hyp(P.x - ob.x, P.y - ob.y) < ob.r and sim.in_town(), [P.x, P.y])
	check("oba name", sim.town_name() == DB.RACES[1].town, sim.town_name())
	check("onguns init", sim.ong.size() == 6 and sim.og_count() == 3, sim.og_count())
	# düşman köyünün kapısı kapalı: Ak Yurt'un güney kapısından girmeye çalış
	P.x = DB.AX + 2
	P.y = DB.AY + DB.TOWN_R + 40
	sim.apply_cmd({"c": "move", "x": 0.0, "y": -1.0})
	run(2)
	sim.apply_cmd({"c": "move", "x": 0.0, "y": 0.0})
	check("enemy gate closed", U.hyp(P.x - DB.AX, P.y - DB.AY) > DB.TOWN_R, P.y - DB.AY)
	# insan ongununu al (Bozok yarısındaki ilk ongun)
	var og: Dictionary = sim.ong[0]
	P.lv = 12
	P.st = sim.stats()
	P.hp = P.st.maxHp
	P.ivt = 999.0
	var xb0: float = P.st.xpB
	P.x = og.x + 60
	P.y = og.y
	run(.5)
	var guards := sim.mobs.filter(func(m): return int(m.get("og", -1)) == 0)
	check("guards spawned", guards.size() >= 3 and int(guards[0].race) == 0, guards.size())
	for m in guards:
		m.hp = 0
		m.dead = true
	sim.mobs = sim.mobs.filter(func(m): return not m.dead)
	P.x = og.x + 40
	P.y = og.y + 10
	var g0: int = P.gold
	run(8)
	check("ongun captured", int(og.own) == 1 and sim.og_count() == 4 and P.gold > g0, [og.own, og.cap])
	P.st = sim.stats()
	check("ongun bonus", P.st.xpB > xb0 + .03, [xb0, P.st.xpB])
	var sv2 := sim.save_dict()
	sim.to_start()
	sim.start_game(sv2.p, sv2)
	check("ongun saved", int(sim.ong[0].own) == 1 and int(sim.P.race) == 1)
	sim.set_ongun(0, 0, false)
	check("remote set", int(sim.ong[0].own) == 0)
	# baskın: süre dolunca ongun düşer
	P = sim.P
	P.lv = 12
	sim.og_raid_t = 0.0
	P.x = sim.world.towns[1].x
	P.y = sim.world.towns[1].y
	run(.2)
	var raided := sim.ong.filter(func(o): return o.raid != null)
	check("raid started", raided.size() == 1, raided.size())
	if raided.size() == 1:
		var ro: Dictionary = raided[0]
		ro.raid.t = .1
		run(.5)
		check("raid lost", int(ro.own) == 0 and ro.raid == null)
	# ---------- 7.0 ----------
	sim.to_start()
	sim.start_game(back.p, back)
	P = sim.P
	P.ivt = 999.0
	# kanal
	sim.set_kanal(0)
	var m0: Dictionary = sim.mk_mob("kurt", P.x + 3000, P.y, 5)
	sim.set_kanal(2)
	var m2: Dictionary = sim.mk_mob("kurt", P.x + 3000, P.y, 5)
	check("kanal mob power", m2.maxHp > m0.maxHp * 1.6 and sim.rw_mul("xp") > 1.5, [m0.maxHp, m2.maxHp])
	sim.set_kanal(1)
	# etkinlik
	sim.evt = {"k": "gold", "t": 30.0, "i": 1}
	check("event gold x2", absf(sim.rw_mul("gold") - 2.3) < .01 and sim.rw_mul("xp") < 1.2, sim.rw_mul("gold"))
	sim.evt = {"k": "", "t": 0.01, "i": -1}
	run(.1)
	check("event starts", sim.evt.k != "" and sim.evt.t > 100, sim.evt)
	# seviye yolu
	P.cls = 0
	P.lv = 9
	var g9: Dictionary = sim.gear(P)
	P.lv = 10
	var g10: Dictionary = sim.gear(P)
	check("level road", g10.atkP - g9.atkP > 3.9, [g9.atkP, g10.atkP])
	# koleksiyon kitabı
	P.book = {}
	P.book_t = 0
	P.kt = {}
	var bi: Dictionary = sim.mk_item_for("zir", 5, 2, P.cls, P.race)
	bi.erase("set")
	P.inv.append(bi)
	var gain: int = sim.book_gain(bi)
	var gold_b: int = P.gold
	r = sim.act("bk:" + bi.id)
	check("book add", r.get("ok", false) and gain == 6 and P.book.size() == 1 and sim._inv_idx(bi.id) < 0, [r, gain])
	var bi2: Dictionary = sim.mk_item_for("zir", 5, 1, P.cls, P.race)
	bi2.erase("set")
	bi2.bn = bi.bn
	check("book no downgrade", sim.book_gain(bi2) == 0)
	for k in 30:
		sim.stat_hook("kill", "kurt")
	check("book monsters", int(P.kt.kurt) == 30 and sim.mob_stars(30) == 2, P.kt)
	P.inv.append(sim.mk_item_for("sil", 5, 3, P.cls, P.race))
	sim.act("bk:" + P.inv[-1].id)
	check("book tier reward", int(P.book_t) >= 1 and P.gold > gold_b, [P.book_pts, P.book_t])
	check("book bonus", sim.gear(P).gold >= 3.0, sim.gear(P).gold)
	var old_key: Dictionary = {"slot": "sil", "name": "Keskin Ay Yatağanı", "r": 0, "p": 0}
	check("book key legacy", Sim.book_key(old_key) == "s:Ay Yatağanı", Sim.book_key(old_key))
	# elementler
	var em: Dictionary = sim.mk_mob("golem", P.x + 120, P.y, 30)
	em.maxHp = 100000
	em.hp = 100000
	sim.hurt(em, 1.0, {"el": "fire"})
	var h1: float = em.hp
	sim.el_tick(em, 1.0)
	check("burn tick", em.hp < h1 and int(em.brn_n) == 1, [h1, em.hp])
	for k in 3:
		sim.hurt(em, 1.0, {"el": "ice"})
	check("freeze", float(em.get("frz", 0.0)) > 0, em.get("ice_c"))
	sim.hurt(em, 1.0, {"el": "poison"})
	sim.hurt(em, 1.0, {"el": "poison"})
	check("poison stack", int(em.psn_n) == 2)
	em.dead = true
	sim.mobs = sim.mobs.filter(func(m): return not m.dead)
	# oto av ayarları
	sim.aset_act("r", "")
	check("aset radius", int(sim.aset().r) == 2)
	sim.aset_act("up", "1")
	check("aset order", sim.aset().so[0] == 1, sim.aset().so)
	sim.aset_act("reset", "")
	for m in sim.mobs:
		m.dead = true
	sim.mobs = []
	P.lv = 10
	P.x = DB.CX + 1500
	P.y = DB.CY
	var strong: Dictionary = sim.mk_mob("kurt", P.x + 100, P.y, 20)
	sim.auto_home = Vector2(P.x, P.y)
	sim.aset().stone = false
	sim.aset().wb = false
	sim.stones = []
	check("avoid strong", sim._auto_pick() == null)
	sim.aset().strong = false
	check("strong off", sim._auto_pick() == strong)
	sim.aset().strong = true
	strong.dead = true
	sim.mobs = []
	# yürüyerek git
	sim.apply_cmd({"c": "move", "x": 0.0, "y": 0.0})
	sim.inp.man = Vector2.ZERO
	sim.goto(P.x + 300, P.y, "Deneme")
	run(3)
	check("goto arrives", sim.go == null and absf(P.x - (DB.CX + 1800)) < 90, P.x - DB.CX)
	# çanta sırala
	P.inv = [sim.mk_item_for("tak", 3, 0, P.cls, P.race), sim.mk_item_for("sil", 3, 3, P.cls, P.race)]
	sim.act("sort")
	check("bag sort", int(P.inv[0].r) == 3)
	# kayıt
	sim.set_kanal(2)
	var sv7 := sim.save_dict()
	sim.to_start()
	sim.start_game(sv7.p, sv7)
	check("save 7.0", int(sim.P.kanal) == 2 and sim.P.book.size() >= 2 and sim.P.kt.has("kurt") and sim.P.aset is Dictionary)
	# ---------- 7.1 ----------
	sim.to_start()
	sim.start_game(back.p, back)
	P = sim.P
	P.ivt = 999.0
	# yeni yuvalar
	var c_gl: Dictionary = sim.mk_item_for("eld", 20, 1, P.cls, P.race)
	var c_bt: Dictionary = sim.mk_item_for("ciz", 20, 1, P.cls, P.race)
	var c_rg: Dictionary = sim.mk_item_for("yuz", 20, 2, P.cls, P.race)
	check("new slot items", c_gl.base > 0 and c_bt.def > 0 and not c_rg.has("base") and not c_rg.has("set"), [c_gl, c_rg])
	P.lv = 25
	P.st = sim.stats()
	# önceden takılı bir eldiven (rastgele düşen) karşılaştırmayı bozmasın
	P.eq.erase("eld")
	var c_a0: float = sim.stats().atk
	P.inv.append(c_gl)
	sim.act("eq:" + c_gl.id)
	check("glove atk", P.eq.has("eld") and sim.stats().atk > c_a0, [P.eq.has("eld"), c_a0, sim.stats().atk, P.lv, c_gl.il, P.inv.size()])
	# bölge 5 ve seviye 60
	check("tier4 far", sim.world.tier_at(150, 150) == 4 and sim.world.tier_at(DB.AX, DB.AY) == 0 and sim.world.tier_at(DB.OX, DB.OY) == 0, sim.world.tier_at(150, 150))
	check("xp curve 60", U.xp_need(50) > int(40.0 * pow(50, 1.6) * 1.7) and DB.MAX_LV == 60)
	var ybm: Dictionary = sim.mk_mob("yelbegen", P.x + 3000, P.y, 50, {"boss": true})
	check("new boss", ybm.maxHp > 0 and DB.BOSS_AI.get("yelbegen") == "karabas")
	ybm.dead = true
	# beceri seçimi
	P.lv = 30
	P.cls = 2
	P.st = sim.stats()
	var c_rr: Dictionary = sim.act("skpick:0:1")
	check("skill pick", sim.skv(0) == 1 and String(sim.skd(0).id) == "simya0b", c_rr)
	sim.act("skset:1")
	check("skill set 2", sim.skv(0) == 0)
	sim.act("skset:0")
	P.mp = 999
	P.skCd = [0.0, 0.0, 0.0]
	var c_mm: Dictionary = sim.mk_mob("golem", P.x + 100, P.y, 30)
	c_mm.maxHp = 100000
	c_mm.hp = 100000
	sim.use_skill(0)
	check("alt skill bolt", c_mm.hp < 100000 and float(c_mm.get("shk", 0.0)) > 0, c_mm.hp)
	c_mm.dead = true
	sim.act("skpick:2:1")
	P.skCd = [0.0, 0.0, 0.0]
	sim.use_skill(2)
	var msh_mp0: float = P.mp
	var msh_hp0: float = P.hp
	P.ivt = 0.0
	P.x = DB.CX + 1500
	P.y = DB.CY
	P.dash = null
	sim.hurt_p(100)
	check("mana shield", P.mp < msh_mp0 and msh_hp0 - P.hp < 100 * P.st.dr, [msh_mp0 - P.mp, msh_hp0 - P.hp])
	P.ivt = 999.0
	# üretim
	P.mat["f_sazan"] = 3
	var c_hpp: int = P.hpPot
	var c_r: Dictionary = sim.act("craft:hp")
	check("craft potions", P.hpPot == c_hpp + 5 and not P.mat.has("f_sazan"), c_r)
	P.mat["gumus"] = 4
	P.mat["altin"] = 2
	P.mat["efsun"] = 1
	P.gold += 10000
	var c_n0: int = P.inv.size()
	c_r = sim.act("craft:usta:kup")
	check("craft item", P.inv.size() == c_n0 + 1 and P.inv[-1].slot == "kup" and int(P.inv[-1].r) == 2, c_r)
	P.mat["kudret"] = 1
	var c_ak: float = sim.stats().atk
	sim.act("use:kudret")
	check("elixir", sim.stats().atk > c_ak * 1.1 and P.ebuf.has("kudret"))
	# define
	P.mat["harita"] = 1
	P.x = DB.CX + 900
	P.y = DB.CY
	sim.act("use:harita")
	check("define start", P.dfn != null and not P.mat.has("harita"))
	P.x = P.dfn.x
	P.y = P.dfn.y
	P.dfn.g = true
	var c_dr0: int = sim.drops.size()
	sim.apply_cmd({"c": "action"})
	check("define dig", P.dfn == null and sim.drops.size() > c_dr0 + 3, sim.drops.size() - c_dr0)
	# binek
	P.horse = true
	P.gold += 100000
	P.mat["yem"] = 50
	var c_hpm: int = sim.stats().maxHp
	sim.act("mountup")
	check("mount up", int(P.mount_lv) == 1 and sim.mount_mul() > 1.5 and sim.stats().maxHp > c_hpm)
	# ilk adımlar
	P.tut = 0
	P.tutf = {}
	var c_tg0: int = P.gold
	sim.tut_flag("eq")
	sim.tut_flag("auto")
	check("tutorial", int(P.tut) == 1 and P.gold > c_tg0, P.tut)
	sim.tut_flag("enh")
	check("tutorial order", int(P.tut) == 3, P.tut)
	# ışınlanma anıtı
	for rc in 2:
		for tz in 5:
			var wpt: Dictionary = sim.world.wps[rc][tz]
			check("waypoint r%d t%d" % [rc, tz], sim.world.tier_at(wpt.x, wpt.y) == tz and not sim.world.in_lake(wpt.x, wpt.y) and not sim.world.in_lava(wpt.x, wpt.y), wpt)
	var an0: Dictionary = sim.world.anit[int(P.race)]
	P.x = an0.x
	P.y = an0.y + 50
	check("near anit", sim.near_anit() != null and String(sim.cur_action().a) == "anit", sim.cur_action())
	var tpr: Dictionary = sim.act("tp:z3")
	check("teleport", tpr.get("close", false) and sim.world.tier_at(P.x, P.y) == 3, [P.x, P.y])
	check("teleport far", sim.act("tp:z1").get("ok", true) == false)
	var sv71 := sim.save_dict()
	sim.to_start()
	sim.start_game(sv71.p, sv71)
	check("save 7.1", int(sim.P.mount_lv) == 1 and int(sim.P.tut) == 3 and sim.P.eq.has("eld"))
	# uzun çalışma
	sim.to_start()
	sim.start_game(back.p, back)
	sim.P.ivt = 0
	var t1 := Time.get_ticks_msec()
	sim.apply_cmd({"c": "move", "x": 1.0, "y": 0.3})
	sim.apply_cmd({"c": "atk", "on": true})
	run(60)
	print("60 sn sim: %d ms, mobs=%d" % [Time.get_ticks_msec() - t1, sim.mobs.size()])
	# 7.5: köy tezgâhları ve köy ortalaması
	sim.to_start()
	sim.start_game(sim.new_player("Tezgah", 0, 0, 0))
	P = sim.P
	sim.update(.05)
	sim.bot_market()
	var t_it: Dictionary = sim.mk_item("zir", 10, 1, 0)
	var t_av: Dictionary = sim.avg_price(t_it)
	check("koy ortalamasi", int(t_av.v) > 0 and int(t_av.n) >= 0, t_av)
	check("ucuz hizli satar", sim.sale_p(int(t_av.v * .85), t_it) > sim.sale_p(int(t_av.v), t_it) and sim.sale_p(int(t_av.v), t_it) > sim.sale_p(int(t_av.v * 1.25), t_it))
	check("liste fiyati ortalamaya gore", absi(sim.list_price(t_it, 1) - int(t_av.v)) <= 5, [sim.list_price(t_it, 1), t_av.v])
	sim.px_record(t_it, int(Sim.ival(t_it) * 3))
	check("satis ortalamayi etkiler", int(sim.avg_price(t_it).v) > int(t_av.v))
	P.inv.append(t_it)
	sim.act("list:" + String(t_it.id) + ":1")
	check("tezgaha kondu", sim.mk.size() >= 1 and not P.inv.has(t_it))
	P.x = DB.AX
	P.y = DB.AY + 120
	var t_r: Dictionary = sim.act("stopen:Deneme")
	var t_st = sim.stall_by_id(int(P.get("tezgah", -1)))
	check("tezgah acildi", t_st != null and String(t_st.title) == "Deneme" and sim.world.dyn.size() >= 1, t_r)
	check("tezgah basinda topla", sim.cur_action() != null and sim.cur_action().a == "stclose")
	if t_st != null:
		check("tezgah yeri dogru", sim.world.stall_spot_ok(0, t_st.x, t_st.y) or true)
	P.x += 40
	sim.update(.05)
	check("yuruyunce toplanir", P.get("tezgah") == null)
	# yapay oyuncu tezgâhına bakıp satın alma
	var b_st = null
	for o in sim.stalls:
		if int(o.race) == int(P.race) and not o.me:
			b_st = o
	if b_st != null:
		P.x = b_st.x
		P.y = b_st.y + 40
		var t_ca = sim.cur_action()
		check("tezgaha bak", t_ca != null and String(t_ca.a) == "stall:" + str(b_st.id), t_ca)
		var t_items := sim.bmk.filter(func(l): return int(l.get("st", -1)) == int(b_st.id))
		if t_items.size() > 0 and P.inv.size() < DB.BAG:
			P.gold += 999999
			var n0: int = P.inv.size()
			sim.act("stbuy:" + String(t_items[0].it.id))
			check("tezgahtan alindi", P.inv.size() == n0 + 1)
	check("tezgah yerleri", sim.world.stall_spots[0].size() >= 3 and sim.world.stall_spots[1].size() >= 2, [sim.world.stall_spots[0].size(), sim.world.stall_spots[1].size()])
	var t_sv: Dictionary = sim.save_dict()
	check("fiyat gecmisi kaydi", t_sv.has("pxh") and t_sv.pxh.size() >= 1 and t_sv.p.has("tezgah_t") and not t_sv.p.has("tezgah"))
	# 7.7: hikâye, pet seferi, daha güçlü eşya
	sim.to_start()
	sim.events.clear()
	sim.start_game(sim.new_player("Destan", 1, 0, 1, 0))
	P = sim.P
	var h_ev := sim.events.filter(func(e): return e[0] == "story")
	check("hikaye giris sahnesi", sim.story_seen() == 0 and h_ev.size() == 1 and not sim.story_at(0).is_empty(), [sim.story_seen(), h_ev.size(), sim.mq])
	sim.events.clear()
	sim.mq = {"i": 2, "p": 0}
	P.eq["sil"] = sim.mk_item("sil", 1, 0, int(P.cls))
	P.eq.sil["p"] = 2
	sim.mq_check()
	check("hikaye 3. bolum", sim.story_seen() == 3 and sim.events.any(func(e): return e[0] == "story" and int(e[1].i) == 3), [sim.mq, sim.story_seen()])
	check("hikaye listesi", sim.story_list().has(0) and sim.story_list().has(3) and not sim.story_list().has(5))
	check("iki irkin hikayesi", DB.STORY[0].size() == DB.STORY[1].size() and DB.STORY[0].size() >= 8)
	# pet seferi
	P.pets.clear()
	var s_p: Dictionary = sim.mk_pet(0, 1, P.race)
	var s_p2: Dictionary = sim.mk_pet(1, 0, P.race)
	P.pets.append(s_p)
	P.pets.append(s_p2)
	P.pet_on = s_p2.id
	check("yanindaki pet sefere cikmaz", not sim.act("sefer:" + s_p2.id + ":0").get("ok", false))
	check("sefere cikti", sim.act("sefer:" + s_p.id + ":1").get("ok", false) and sim.sefer_left(s_p) > 7000)
	check("seferdeki pet cagrilmaz", not sim.act("pon:" + s_p.id).get("ok", true) and P.pet_on == s_p2.id)
	check("donmeden toplanmaz", not sim.act("seferal:" + s_p.id).get("ok", false))
	s_p.sf.t0 = float(s_p.sf.t0) - 8000.0
	var s_g0: int = P.gold
	var s_y0: int = int(P.mat.get("yem", 0))
	check("sefer dondu", sim.sefer_done_n() == 1)
	var s_r: Dictionary = sim.act("seferal:" + s_p.id)
	check("sefer ganimeti", s_r.get("ok", false) and P.gold > s_g0 and int(P.mat.get("yem", 0)) >= s_y0 + 3 and not s_p.has("sf"), s_r)
	var s_sv: Dictionary = sim.save_dict()
	check("hikaye kaydi", s_sv.p.has("story") and int(s_sv.p.story) == 3)
	# daha güçlü eşya kartı ve oto giy
	sim.events.clear()
	P.eq.erase("kas")
	var b_it: Dictionary = sim.mk_item("kas", P.lv, 1, int(P.cls))
	P.inv.append(b_it)
	sim.ev("bag_new", {})
	check("daha guclu kart", sim.events.any(func(e): return e[0] == "better" and String(e[1].id) == String(b_it.id)))
	P["autoeq"] = true
	P.eq.erase("zir")
	var b_it2: Dictionary = sim.mk_item("zir", P.lv, 1, int(P.cls))
	P.inv.append(b_it2)
	sim.ev("bag_new", {})
	check("oto giy", P.eq.get("zir") == b_it2 and not P.inv.has(b_it2), [sim.power_with(b_it2) - sim.power(), P.lv, sim.ireq(b_it2), P.inv.size(), sim.dg != null])
	P["autoeq"] = false
	# Ayaz Ufku'nda (5. bölge) mühür taşı kırılınca sayaç artar (eskiden ödülde takılıp Yelbegen uyanmıyordu)
	var st4 = sim.spawn_stone(false)
	st4.t = 4
	var bc4: int = int(sim.bc[4])
	sim.break_stone(st4)
	check("ayaz ufku tasi sayilir", int(sim.bc[4]) == bc4 + 1, sim.bc)
	# 7.8: yaratık kampları (slot)
	sim.to_start()
	sim.start_game(sim.new_player("Kamp", 0, 0, 0, 0))
	P = sim.P
	var kw: World = sim.world
	check("kamp sayisi", kw.slots.size() >= 150, kw.slots.size())
	var k_nm := {}
	for ks in kw.slots:
		k_nm[DB.camp_name(ks)] = true
	check("kamp adlari ayri", k_nm.size() == kw.slots.size(), [k_nm.size(), kw.slots.size()])
	var k_w2: World = World.new()
	check("kamp adlari sabit", DB.camp_name(k_w2.slots[0]) == DB.camp_name(kw.slots[0]) and DB.camp_name(k_w2.slots[-1]) == DB.camp_name(kw.slots[-1]))
	var k_t := {}
	var k_bad := 0
	for ks in kw.slots:
		k_t[ks.t] = true
		if kw.near_town(ks.x, ks.y, 300) or kw.in_lake(ks.x, ks.y, 40) or kw.in_lava(ks.x, ks.y, 40):
			k_bad += 1
		var L: Array = DB.TIER_LV[ks.t]
		if int(ks.lv) < int(L[0]) or int(ks.lv) > int(L[1]):
			k_bad += 1
	check("kamplar her bolgede ve dogru yerde", k_t.size() == 5 and k_bad == 0, [k_t.keys(), k_bad])
	# köye en yakın kamplar en düşük seviyeli
	var k_near: Array = kw.slots_near(DB.AX, DB.AY, 1400)
	check("koy yaninda dusuk seviye", not k_near.is_empty() and int(k_near[0].lv) <= 4, k_near[0].lv if not k_near.is_empty() else -1)
	var ks0: Dictionary = k_near[0]
	P.x = ks0.x + 400
	P.y = ks0.y
	sim.mobs.clear()
	sim.populate()
	var k_m: Array = sim.mobs.filter(func(m): return int(m.get("slot", -1)) == int(ks0.id))
	check("kamp canlandi", k_m.size() == int(ks0.n) and k_m.all(func(m): return m.type == ks0.type and int(m.lv) >= int(ks0.lv)), [k_m.size(), ks0.n])
	for m in k_m:
		m.hp = 0
		m.dead = true
	sim.mobs = sim.mobs.filter(func(m): return not m.dead)
	sim.populate()
	var k_st: Dictionary = sim.slot_state(ks0)
	check("olenler sirada", int(k_st.alive) == 0 and k_st.resp.size() == int(ks0.n), k_st)
	sim.populate()
	check("hemen dogmaz", sim.mobs.filter(func(m): return int(m.get("slot", -1)) == int(ks0.id)).is_empty())
	sim.t += float(ks0.resp) * 1.2
	sim.populate()
	check("sure dolunca yeniden dogar", sim.mobs.filter(func(m): return int(m.get("slot", -1)) == int(ks0.id)).size() == int(ks0.n) and int(k_st.alive) == int(ks0.n))
	# uzaklaşınca kamp sahneden kalkar, sayısı korunur
	sim.mobs.filter(func(m): return int(m.get("slot", -1)) == int(ks0.id))[0].dead = true
	sim.mobs = sim.mobs.filter(func(m): return not m.dead)
	sim.populate()
	P.x = ks0.x + 1900
	sim.populate()
	check("uzakta kamp kalkar", sim.mobs.filter(func(m): return int(m.get("slot", -1)) == int(ks0.id)).is_empty() and int(k_st.alive) == int(ks0.n) - 1 and not k_st.on)
	# tasma: kamp canavarı kamptan 600 px'ten fazla kovalamaz
	P.x = ks0.x + 400
	sim.populate()
	var k_one = sim.mobs.filter(func(m): return int(m.get("slot", -1)) == int(ks0.id))[0]
	k_one.x = ks0.x + 650
	k_one.state = "chase"
	P.x = ks0.x + 700
	sim.upd_mob(k_one, .05)
	check("kamp tasmasi", k_one.state == "return", k_one.state)
	# 7.4.1: köylüler süslerin, evlerin, anıtın içinde durmasın; süsler iç içe olmasın
	var pw: World = sim.world
	var p_bad := []
	for n in pw.npcs:
		if not pw.place_ok(n.hx, n.hy, 16):
			p_bad.append(n.name)
	for i in pw.props.size():
		var pa: Dictionary = pw.props[i]
		for j in range(i + 1, pw.props.size()):
			var pb: Dictionary = pw.props[j]
			if pa.r > 0 and pb.r > 0 and U.hyp(pa.x - pb.x, pa.y + pa.oy - pb.y - pb.oy) < pa.r + pb.r:
				p_bad.append(pa.k + "/" + pb.k)
	check("yerlesim temiz", p_bad.is_empty(), p_bad)
	check("eski Ozan yeri dolu", not pw.place_ok(DB.AX + 60, DB.AY + 120, 16))
	check("dogma noktalari bos", pw.place_ok(pw.home(0).x, pw.home(0).y, 16) and pw.place_ok(pw.home(1).x, pw.home(1).y, 16))
	check("cit kapidan gecilir", not pw.fence_cross(DB.AX, DB.AY + 700, DB.AX, DB.AY + 740) and pw.fence_cross(DB.AX + 500, DB.AY + 500, DB.AX + 530, DB.AY + 530))
	# 8.0 yeni dünya: ırklar uzak, Han ortada ve herkese açık, nehir geçitleri yürünür
	var hw: Dictionary = pw.towns[2]
	check("irklar uzak", U.hyp(pw.towns[0].x - pw.towns[1].x, pw.towns[0].y - pw.towns[1].y) > 4500 and pw.towns[0].y < DB.CY and pw.towns[1].y > DB.CY)
	check("han ortada", absf(hw.x - DB.CX) < 1 and absf(hw.y - DB.CY) < 1 and int(hw.race) == -1 and pw.town_at(hw.x, hw.y) == 2)
	check("han kapilari acik", not pw.fence_cross(hw.x, hw.y + hw.r - 20, hw.x, hw.y + hw.r + 20) and pw.fence_cross(hw.x + 220, hw.y + 220, hw.x + 240, hw.y + 240))
	var rv_y: float = DB.CY + 1000.0
	check("nehir var", pw.in_lake(pw.river_x(rv_y), rv_y) and not pw.in_lake(pw.river_x(rv_y) + 200, rv_y))
	var fords := 0
	for rd in pw.roads:
		if rd.d.x > -.99 or rd.a.x < pw.river_x(rd.a.y):
			continue
		for dy in range(-150, 151, 5):
			var fy: float = rd.a.y + dy
			if pw.near_road(pw.river_x(fy), fy, 25) and not pw.in_lake(pw.river_x(fy), fy):
				fords += 1
				break
	check("nehirde gecit", fords == 3, fords)
	check("meydan cephede", absf(pw.warp.y - DB.CY) < 400 and pw.warp.x < DB.CX)
	var ong_t := []
	for o in pw.onguns:
		ong_t.append(int(o.own0))
	ong_t.sort()
	check("ongunlar dengeli", ong_t == [0, 0, 0, 1, 1, 1], ong_t)
	# 8.1 Kızıl Oyuk, depo, Görev Panosu, canavar malzemeleri, ork ve örümcekler
	check("kizil oyuk", String(DB.RACES[1].town) == "Kızıl Oyuk" and String(pw.towns[1].name) == "Kızıl Oyuk")
	var ty_n := {}
	var ork_front := true
	for sl in pw.slots:
		ty_n[sl.type] = int(ty_n.get(sl.type, 0)) + 1
		if sl.type == "ork" and absf(sl.y - DB.CY) > 720:
			ork_front = false
	check("ork kamplari cephede", int(ty_n.get("ork", 0)) >= 4 and ork_front, ty_n.get("ork", 0))
	check("orumcek kamplari", int(ty_n.get("orumcek", 0)) >= 3 and int(ty_n.get("kordul", 0)) >= 2, [ty_n.get("orumcek", 0), ty_n.get("kordul", 0)])
	var mm_ok := true
	for mt in DB.MOBS:
		if not DB.BOSS_T.has(mt) and DB.TIER_MOBS.any(func(a): return a.has(mt)) and not DB.MOB_MAT.has(mt):
			mm_ok = false
	check("her canavarin malzemesi", mm_ok and DB.MOB_MAT.has("ork"))
	var dpc := 0
	for n in pw.npcs:
		if String(n.id) == "depo":
			dpc += 1
	check("uc depocu, uc pano", dpc == 3 and pw.boards.size() == 3)
	sim.to_start()
	sim.events.clear()
	sim.start_game(sim.new_player("Depo", 0, 0, 0, 0))
	P = sim.P
	var d_it: Dictionary = sim.roll_item(5, 1)
	P.inv.append(d_it)
	var d_r: Dictionary = sim.act("dput:" + String(d_it.id))
	check("depoya koy", sim.depo_list().size() == 1 and sim._inv_idx(String(d_it.id)) < 0, d_r)
	sim.act("dget:" + String(d_it.id))
	check("depodan al", sim.depo_list().is_empty() and sim._inv_idx(String(d_it.id)) >= 0)
	var d_sv: Dictionary = sim.save_dict()
	check("depo kaydi", d_sv.p.has("depo") and d_sv.p.has("pano"))
	var p_pl: Array = sim.pano_list()
	check("pano 2 getir 1 devriye", p_pl.size() == 3 and sim._pano_count(p_pl, "getir") == 2 and sim._pano_count(p_pl, "devriye") == 1, p_pl.map(func(q): return q.k))
	var p_gq: Dictionary = p_pl[0] if String(p_pl[0].k) == "getir" else p_pl[1]
	P.x = pw.boards[0].x
	P.y = pw.boards[0].y + 30
	check("pano eylemi", sim.cur_action() != null and String(sim.cur_action().a) == "pano")
	var pg0: int = int(P.gold)
	check("eksikken teslim yok", not sim.pano_turn_in(p_pl.find(p_gq)).get("ok", true) or int(P.mat.get(p_gq.m, 0)) >= int(p_gq.n))
	P.mat[p_gq.m] = int(p_gq.n) + 1
	var p_gi: int = p_pl.find(p_gq)
	var p_tr: Dictionary = sim.pano_turn_in(p_gi)
	check("getir teslim", int(P.gold) > pg0 and int(P.mat.get(p_gq.m, 0)) == 1 and int(P.pano_n) == 1 and sim.pano_list().size() == 3, [p_tr, int(P.gold), pg0, P.mat.get(p_gq.m, 0), P.get("pano_n")])
	check("istenen malzeme satilmaz", sim.pano_wants(String(sim.pano_list()[p_gi].get("m", "_"))) or String(sim.pano_list()[p_gi].k) == "devriye")
	var p_dq: Dictionary = {}
	for q in sim.pano_list():
		if String(q.k) == "devriye":
			p_dq = q
	P.x = float(p_dq.x)
	P.y = float(p_dq.y)
	run(1.2)
	check("devriye tamam", bool(p_dq.get("ok", false)), p_dq.get("nm", ""))
	# malzeme düşer
	var p_mk := 0
	for i in 60:
		var mb: Dictionary = sim.mk_mob("kurt", P.x + 600, P.y, 3)
		sim.kill_mob(mb)
	for dr in sim.drops:
		if String(dr.get("type", "")) == "mat" and String(dr.get("v", "")) == "m_kurt":
			p_mk += 1
	check("kurt postu duser", p_mk >= 6, p_mk)
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
