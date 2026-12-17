extends SceneTree
## 7.4.1: köy yerleşimi düzeltmeleri
var main
var f := 0
var stage := 0
var wait := 0
var t0 := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/H_%s.png" % nm)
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
			stage = 2
			wait = 6
		2:
			snap("01_ilk_acilis")
			put(DB.CX + 60, DB.CY + 230)
			stage = 3
			wait = 30
		3:
			snap("02_cesme")
			put(DB.CX + 180, DB.CY - 90)
			stage = 4
			wait = 30
		4:
			snap("03_kuyu")
			var tw: Dictionary = sim.world.towns[1]
			sim.P.race = 1
			put(tw.x - 60, tw.y + 150)
			stage = 5
			wait = 40
		5:
			snap("04_oba")
			put(sim.world.towns[1].x + 20, sim.world.towns[1].y - 110)
			stage = 9
			wait = 30
		9:
			snap("05_oba_kuzey")
			stage = 10
			wait = 0
		10:
			sim.P.race = 0
			put(DB.CX, DB.CY)
			main._on_ui("open:harita")
			stage = 6
			wait = 25
		6:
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
				pass
				quit()
	return false
