extends SceneTree
## Durum kartı, küçük harita ve harita sayfası
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/E_%s.png" % nm)
func _process(_dt: float) -> bool:
	f += 1
	if wait > 0:
		wait -= 1
		return false
	var sim: Sim = main.sim
	match stage:
		0:
			if f > 20:
				main.cfg["auto"] = true
				main._auto_q = true
				main.cfg["orient"] = 0
				main.hud.start_new.emit("Ilgın", 0, 1, 0, 1)
				stage = 1
				wait = 25
		1:
			main._on_ui("kanal:1")
			main._on_ui("close")
			var P = sim.P
			P.lv = 8
			P.xp = int(U.xp_need(8) * .42)
			P.gold = 12507
			P.st = sim.stats()
			P.x = DB.CX + 950
			P.y = DB.CY - 250
			sim.cam.x = P.x
			sim.cam.y = P.y
			P.hp = P.st.maxHp * .62
			for i in 5:
				sim.mk_mob(["haydut", "golem", "kurt", "kurt", "haydut"][i], P.x + 200 + i * 40, P.y - 150 + i * 60, 7 + i % 3)
			stage = 2
			wait = 40
		2:
			snap("01_hud")
			main._on_ui("open:harita")
			stage = 3
			wait = 10
		3:
			snap("02_map")
			main.hud.pscroll.scroll_vertical = 700
			stage = 4
			wait = 6
		4:
			snap("03_map_mobs")
			main.hud.pscroll.scroll_vertical = 1400
			stage = 5
			wait = 6
		5:
			snap("04_map_zones")
			print("DONE")
			quit()
	return false
