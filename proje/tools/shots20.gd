extends SceneTree
## 7.8: yaratık kampları
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/Q_%s.png" % nm)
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
				main.cfg["tips"] = false
				main.hud.start_new.emit("Ilgın", 0, 1, 0, 1)
				stage = 1
				wait = 25
		1:
			main._on_ui("kanal:0")
			main._on_ui("close")
			main.hud._story_end()
			main.hud.story_q.clear()
			sim.day = 30.0
			sim.P.lv = 8
			main.hud.weather.force = ["", ""]
			var ks: Array = sim.world.slots.filter(func(s): return int(s.lv) == 8)
			var s0: Dictionary = ks[0] if not ks.is_empty() else sim.world.slots[20]
			set_meta("s0", s0)
			put(s0.x, s0.y + float(s0.r) + 120)
			sim.P.hp = 99999
			stage = 2
			wait = 60
		2:
			var s0: Dictionary = get_meta("s0")
			put(s0.x, s0.y + float(s0.r) + 120)
			sim.P.hp = sim.P.st.maxHp if sim.P.has("st") else sim.P.hp
			for m in sim.mobs:
				m.state = "idle"
			snap("01_kamp")
			main._on_ui("mt:harita")
			stage = 3
			wait = 15
		3:
			snap("02_harita")
			main.hud.panel_scroll(900) if main.hud.has_method("panel_scroll") else null
			stage = 4
			wait = 10
		4:
			snap("03_harita_alt")
			quit()
	return false
