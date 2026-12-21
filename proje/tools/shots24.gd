extends SceneTree
## 8.1: Görev Panosu, Depo, Savaş Orku kampı, Bozkır Örümceği kampı, Kızıl Oyuk
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	main.hud.tip_box.visible = false
	root.get_texture().get_image().save_png("/home/claude/shots/O_%s.png" % nm)
	print("snap ", nm)
func put(x: float, y: float) -> void:
	var P = main.sim.P
	P.x = x
	P.y = y
	main.sim.cam.x = x
	main.sim.cam.y = y
	main.view._cam_init = false
func camp_of(type: String) -> Dictionary:
	var w: World = main.sim.world
	var best = null
	for sl in w.slots:
		if sl.type == type and (best == null or absf(sl.x - DB.CX) < absf(best.x - DB.CX)):
			best = sl
	return best
func _process(_dt: float) -> bool:
	f += 1
	if wait > 0:
		wait -= 1
		return false
	var sim: Sim = main.sim
	var w: World = sim.world
	match stage:
		0:
			if f > 20:
				main.cfg["orient"] = 0
				main.cfg["tips"] = false
				main.hud.start_new.emit("Ilgın", 0, 1, 0, 1)
				stage = 1
				wait = 25
		1:
			main._on_ui("kanal:0")
			main._on_ui("close")
			main.hud._story_end()
			main.hud.story_q.clear()
			sim.P.lv = 14
			sim.P.ivt = 9999.0
			sim.P.gold = 5000
			sim.P.mat["m_kurt"] = 2
			put(w.boards[0].x, w.boards[0].y + 40)
			stage = 2
			wait = 20
		2:
			snap("01_pano_yaninda")
			main._open_npc("pano")
			stage = 3
			wait = 10
		3:
			snap("02_pano")
			main._close()
			for i in 5:
				sim.P.inv.append(sim.roll_item(14, i % 3))
			for i in 3:
				sim.act("dput:" + String(sim.P.inv[0].id))
			var dn = null
			for n in w.npcs:
				if String(n.id) == "depo" and int(n.r) == 0:
					dn = n
			put(dn.x, dn.y + 40)
			stage = 4
			wait = 14
		4:
			main._open_npc("depo")
			stage = 5
			wait = 10
		5:
			snap("03_depo")
			main._close()
			var oc := camp_of("ork")
			put(oc.x, oc.y + float(oc.r) + 90)
			sim.P.ivt = 9999.0
			stage = 6
			wait = 60
		6:
			snap("04_ork_kampi")
			var sc := camp_of("orumcek")
			put(sc.x, sc.y + float(sc.r) + 90)
			stage = 7
			wait = 60
		7:
			snap("05_orumcek_kampi")
			var kc := camp_of("kordul")
			put(kc.x, kc.y + float(kc.r) + 90)
			stage = 8
			wait = 60
		8:
			snap("06_kor_dulu")
			put(w.towns[1].x - 60, w.towns[1].y + 100)
			stage = 9
			wait = 40
		9:
			snap("07_kizil_oyuk")
			quit()
	return false
