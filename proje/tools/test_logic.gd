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
		check("moved", P.y > DB.CY + 300, P.y)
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
	# birinci şahıs: ileri yürüme bakılan yöne gider
	var P0 = sim.P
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
	check("fp strafe right = south", P0.y - y0 > 100 and absf(P0.x - x0) < 5, [P0.x - x0, P0.y - y0])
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
	r = sim.act("upw")
	check("smith", r.has("msg"), r)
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
	# uzun çalışma
	sim.P.ivt = 0
	var t1 := Time.get_ticks_msec()
	sim.apply_cmd({"c": "move", "x": 1.0, "y": 0.3})
	sim.apply_cmd({"c": "atk", "on": true})
	run(60)
	print("60 sn sim: %d ms, mobs=%d" % [Time.get_ticks_msec() - t1, sim.mobs.size()])
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
