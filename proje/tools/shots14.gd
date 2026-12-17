extends SceneTree
## 7.4: genişletilmiş köyler ve büyük harita
var main
var f := 0
var stage := 0
var wait := 0
var t0 := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/G_%s.png" % nm)
func put(x: float, y: float) -> void:
	var P = main.sim.P
	P.x = x
	P.y = y
	main.sim.cam.x = x
	main.sim.cam.y = y - 60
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
				main.cfg["zoom"] = 0.62
				main.hud.start_new.emit("Ilgın", 0, 1, 0, 1)
				stage = 1
				wait = 25
		1:
			main._on_ui("kanal:0")
			main._on_ui("close")
			sim.day = 30.0
			main._apply_settings()
			main._resize_world()
			put(DB.CX, DB.CY + 80)
			stage = 2
			wait = 40
		2:
			snap("01_akyurt")
			put(DB.CX + 420, DB.CY - 300)
			stage = 3
			wait = 30
		3:
			snap("02_akyurt_ne")
			var tw: Dictionary = sim.world.towns[1]
			sim.P.race = 1
			put(tw.x, tw.y + 60)
			stage = 4
			wait = 40
		4:
			snap("03_oba")
			put(sim.world.towns[1].x - 380, sim.world.towns[1].y + 260)
			stage = 5
			wait = 30
		5:
			snap("04_oba_sw")
			sim.P.race = 0
			put(DB.CX, DB.CY)
			main._on_ui("open:harita")
			stage = 6
			wait = 25
		6:
			snap("05_harita")
			main._on_ui("close")
			# performans: yoğun ormanda 120 kare
			put(DB.CX + 1500, DB.CY + 900)
			t0 = Time.get_ticks_msec()
			stage = 8
			f = 0
			wait = 0
		8:
			if f >= 120:
				var ms := Time.get_ticks_msec() - t0
				print("perf 120 frames: %d ms -> %.1f fps" % [ms, 120000.0 / ms])
				snap("07_forest")
				quit()
	return false
