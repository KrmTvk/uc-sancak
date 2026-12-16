extends SceneTree
## 5.1 ekranları: hoş geldin, dünya boss'u, çanta gücü
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/X6_%s.png" % nm)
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
				main.hud.start_new.emit("Alpay", 1, 1, 0, 0)
				stage = 1
				wait = 20
		1:
			var P = sim.P
			P.lv = 14
			P.gold = 5000
			P.st = sim.stats()
			sim.offline = {"sec": 11520, "h": 3.2, "xp": 5200, "g": 4100, "k": 224, "yem": 3}
			P.login_s = 4
			P.login_c = false
			main.panel_k = "hello"
			main._render({}, false)
			stage = 2
			wait = 8
		2:
			snap("01_hello")
			main._on_ui("close")
			var P = sim.P
			P.x = DB.CX + 900
			P.y = DB.CY - 250
			for r in [3, 1, 0, 2]:
				P.inv.append(sim.mk_item_for(["sil", "zir", "kas", "sil"][P.inv.size() % 4], 14, r, P.cls, P.race))
			sim.wb = {"st": "idle", "t": DB.WB_WARN + .05, "x": 0.0, "y": 0.0, "id": -1, "life": 0.0}
			stage = 3
			wait = 40
		3:
			snap("02_wb_warn")
			main._on_ui("open:bag")
			stage = 4
			wait = 6
		4:
			snap("03_bag")
			main._on_ui("close")
			sim.wb.t = .1
			sim.P.x = sim.wb.x - 160
			sim.P.y = sim.wb.y + 60
			sim.cam.x = sim.P.x
			sim.cam.y = sim.P.y
			stage = 5
			wait = 50
		5:
			snap("04_wb_live")
			print("DONE")
			quit()
	return false
