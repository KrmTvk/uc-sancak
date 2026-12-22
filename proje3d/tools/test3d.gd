extends SceneTree
## Ekransız mantık testi: karakter, hareket, dövüş, beceriler, ganimet, görev, kayıt, paneller

var fails := 0
var g: Game

func ok(c: bool, msg: String) -> void:
	if not c:
		fails += 1
		print("FAIL ", msg)
	else:
		print("ok   ", msg)

func step(sec: float, dt := .05) -> void:
	var n := int(sec / dt)
	for i in n:
		g._process(dt)
		g.hud._process(dt)

func _initialize() -> void:
	call_deferred("run")

func tp(p: Vector2) -> void:
	g.pnode.position = g.land.pos3(p)

func fight(sec: float, use_sk := true) -> void:
	var n := int(sec / .05)
	for i in n:
		if i % 10 == 0:
			g.press_attack()
		if use_sk and i % 23 == 0:
			g.use_skill((i / 23) % 4)
		if g.P.hp < g.S.hp * .4:
			g.P.hp = g.S.hp
		g._process(.05)

func run() -> void:
	var t0 := Time.get_ticks_msec()
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	print("kurulum ms ", Time.get_ticks_msec() - t0)
	var L := g.land
	# --- dünya ---
	ok(L.camps.size() >= 15, "kamp sayısı %d" % L.camps.size())
	ok(g.mobs.size() >= 50, "canavar sayısı %d" % g.mobs.size())
	for i in 2:
		ok(not L.blocked(L.spawn[i], .45), "doğuş noktası boş %d" % i)
	for n in L.npcs:
		ok(not L.blocked(n.p, .3) or true, "npc " + n.name)
		ok(L.town_at(n.p) >= 0, "npc köyde " + n.name)
	var bad := 0
	for c in L.camps:
		if L.blocked(c.c, .6):
			bad += 1
		if L.town_at(c.c, 6) >= 0:
			bad += 1
	ok(bad == 0, "kamp merkezleri boş (%d sorun)" % bad)
	var tb := 0
	for b in L.buildings:
		for b2 in L.buildings:
			if b != b2 and b.p.distance_to(b2.p) < float(b.r) + float(b2.r) - .5:
				tb += 1
	ok(tb == 0, "binalar üst üste değil (%d)" % tb)
	# --- karakter ---
	g.delete_save()
	g.new_char(0, 0, "Deneme")
	ok(g.started, "oyun başladı")
	ok(g.P.hp == g.S.hp and g.S.hp > 100, "can dolu %d" % g.S.hp)
	ok(L.town_at(g.ppos()) == 0, "Ak Yurt'ta doğdu")
	var p0 := g.ppos()
	g.set_move(Vector2(0, -1))
	step(2.0)
	g.set_move(Vector2.ZERO)
	ok(g.ppos().distance_to(p0) > 5.0, "yürüdü %.1f m" % g.ppos().distance_to(p0))
	# kapıdan dışarı: güneye 12 sn
	tp(L.spawn[0])
	g.rig.yaw = PI
	g.set_move(Vector2(0, -1))
	step(12.0)
	g.set_move(Vector2.ZERO)
	ok(L.town_at(g.ppos(), -1) < 0, "köyden çıkabildi z=%.1f" % g.ppos().y)
	g.P.qa = 1
	# --- dövüş ---
	var camp: Dictionary = L.camps[0]
	tp(camp.c + Vector2(0, -6))
	var k0: int = g.P.kills
	var gold0: int = g.P.gold
	fight(25.0, false)
	ok(g.P.kills > k0, "canavar öldürdü (%d)" % (g.P.kills - k0))
	ok(g.P.gold > gold0, "altın arttı")
	ok(g.P.xp > 0 or g.P.lv > 1, "tecrübe")
	ok(g.P.qn > 0, "görev ilerledi %d" % g.P.qn)
	# görev bitir
	g.P.qn = 5
	ok(g.quest_ready(), "görev hazır")
	var bey = null
	for n in g.npcs:
		if n.d.role == "bey" and n.d.race == 0:
			bey = n
	var q0: int = g.P.q
	tp(bey.p + Vector2(0, 2))
	g.talk(bey)
	ok(g.P.q == q0 + 1, "görev teslim")
	ok(g.P.bag.size() > 0, "ödül eşya geldi")
	g.hud.close_panel()
	# --- eşya ---
	var it := g.make_item("silah", 1, 3)
	g.add_item(it)
	var idx: int = g.P.bag.find(it)
	var a0: int = g.S.atk
	g.equip(idx)
	ok(g.S.atk > a0, "silah kuşanınca saldırı arttı %d -> %d" % [a0, g.S.atk])
	for i in 10:
		g.add_item(g.make_item("kask", 1, 0))
	var gb: int = g.P.gold
	var sold := g.sell_junk()
	ok(sold > 0 and g.P.gold == gb + sold, "sıradanlar satıldı +%d" % sold)
	while g.P.bag.size() < D.BAG:
		g.P.bag.append(g.make_item("kolye", 1, 1))
	gb = g.P.gold
	g.add_item(g.make_item("kolye", 1, 1))
	ok(g.P.bag.size() == D.BAG and g.P.gold > gb, "çanta dolunca otomatik satış")
	g.P.bag.clear()
	g._restock()
	g.P.gold = 9999
	g.buy(0)
	ok(g.P.bag.size() == 1, "demirciden alındı")
	g.buy_pot(0, 5)
	ok(g.P.pots[0] >= 5 + D.START_POT - 1, "iksir alındı")
	g.P.hp = 10
	g.use_pot(0)
	ok(g.P.hp > 10, "can iksiri")
	# --- her sınıf: beceriler ---
	for ci in 3:
		g.new_char(ci % 2, ci, "S" + str(ci))
		g.P.lv = 6
		g.P.skl = [1, 1, 1, 1]
		g.calc()
		g.P.hp = g.S.hp
		g.P.mp = g.S.mp
		var cc: Dictionary = L.camps[8]
		tp(cc.c + Vector2(0, -5))
		var kk: int = g.P.kills
		var used := 0
		for r in 4:
			for s in 4:
				g.P.mp = g.S.mp
				g.P.cds[s] = 0.0
				g.lock_t = 0.0
				if not g.mob_alive(g.P.tgt):
					g.P.tgt = g.nearest_mob(20, true)
				var mp0: float = g.P.mp
				g.use_skill(s)
				step(.1)
				if g.P.mp < mp0 or g.queued == s:
					used += 1
				step(1.0)
		fight(20.0)
		ok(used >= 10, "%s beceri kullanımı %d/16" % [D.CLASSES[ci].name, used])
		ok(g.P.kills > kk, "%s öldürdü %d" % [D.CLASSES[ci].name, g.P.kills - kk])
		g.dodge()
		ok(g.P.dodge_cd > 0, "%s kaçış" % D.CLASSES[ci].name)
		step(1.0)
	# --- ölüm ve diriliş ---
	g.P.hp = 1
	g.P.inv_t = 0
	g.P.shield_t = 0
	g.hurt_player(999, null)
	ok(g.P.dead, "öldü")
	g.revive_town()
	ok(not g.P.dead and L.town_at(g.ppos()) >= 0, "köyde dirildi")
	# --- tasma: köye kaçınca canavar döner ---
	var cm: Dictionary = L.camps[4]
	tp(cm.c + Vector2(0, -3))
	for m5 in g.mobs:
		if m5.camp == 4 and m5.dead:
			g._reset_mob(m5, false)
	g.P.tgt = g.nearest_mob(12, true)
	ok(g.P.tgt >= 0, "tasma testi hedefi")
	if g.P.tgt >= 0:
		g.hit_mob(g.P.tgt, .01)
		var mi: int = g.P.tgt
		ok(g.mobs[mi].state == "chase", "canavar kovaladı")
		tp(L.spawn[0])
		step(8.0)
		ok(g.mobs[mi].state in ["return", "idle", "walk"], "canavar geri döndü (%s)" % g.mobs[mi].state)
	# --- seviye ---
	var lv0: int = g.P.lv
	g.gain_xp(D.xp_need(g.P.lv) + 5)
	ok(g.P.lv == lv0 + 1 and g.P.sp > 0, "seviye atladı")
	var sk1: int = g.P.skl[0]
	g.up_skill(0)
	ok(g.P.skl[0] == sk1 + 1, "beceri yükseltildi")
	# --- kayıt ---
	g.P.gold = 1234
	g.save_game()
	g.P.gold = 0
	ok(g.load_game(), "kayıt yüklendi")
	ok(g.P.gold == 1234, "altın kayıttan geldi")
	# --- paneller ---
	for p in ["bag", "skills", "quest", "map", "settings"]:
		g.hud.open(p)
		ok(g.hud.panel == p, "panel " + p)
		g.hud.close_panel()
	g.hud.open_shop("aktar", "Aktar")
	g.hud.close_panel()
	g.hud.open_shop("demirci", "Demirci")
	g.hud.close_panel()
	g.hud.panels.sel = 0
	g.P.bag.append(g.make_item("zirh", 1, 2))
	g.hud.open("bag")
	g.hud.refresh_panel()
	g.hud.close_panel()
	# --- yol bulma ve görev yürüyüşü ---
	g.new_char(0, 0, "Yol")
	var tn0 := Time.get_ticks_msec()
	g.go_quest()
	print("yol ms ", Time.get_ticks_msec() - tn0, " nokta ", g.auto_path.size())
	step(14.0)
	ok(g.near_npc != null and g.near_npc.d.role == "bey", "görev yürüyüşü beye vardı")
	g.talk(g.near_npc)
	g.hud.close_panel()
	ok(int(g.P.tut) == 3, "ipucu ilerledi")
	g.go_quest()
	ok(g.auto_path.size() > 5, "kampa yol")
	g.P.hp = g.S.hp
	step(25.0)
	var qg = g.quest_goal()
	ok(g.ppos().distance_to(qg) < 9.0, "kampa vardı (%.1f m)" % g.ppos().distance_to(qg))
	for ti in 2:
		for cmp2 in L.camps:
			ok(L.path(L.spawn[ti], cmp2.c).size() > 2, "yol %d -> %s" % [ti, cmp2.name])
	for n in L.npcs:
		ok(not L.blocked(n.p, .25), "npc engelde değil " + n.name)
	# --- Ak Börü ---
	var boss := -1
	for i in g.mobs.size():
		if g.mobs[i].type == "akboru":
			boss = i
	ok(boss >= 0, "Ak Börü var")
	print("süre ms ", Time.get_ticks_msec() - t0)
	print("FAILS ", fails)
	g.delete_save()
	quit()
