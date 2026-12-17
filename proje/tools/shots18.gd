extends SceneTree
## 7.6: yeni alt çubuk, ayarlar dişlisi, yarı saydam pencereler
var main
var f := 0
var stage := 0
var wait := 0
var tag := "P"
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	tag = OS.get_environment("SHOT_TAG") if OS.get_environment("SHOT_TAG") != "" else "P"
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/M%s_%s.png" % [tag, nm])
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
				main.cfg["orient"] = 2 if tag == "L" else 0
				main.hud.start_new.emit("Ilgın", 0, 1, 0, 1)
				stage = 1
				wait = 25
		1:
			main._on_ui("kanal:0")
			main._on_ui("close")
			sim.day = 30.0
			sim.P.sp = 2
			sim.P.kp = 1
			sim.P.x = DB.CX + 60
			sim.P.y = DB.CY + 260
			stage = 2
			wait = 40
		2:
			snap("01_oyun")
			main._on_ui("open:bag")
			stage = 3
			wait = 15
		3:
			snap("02_canta")
			main._on_ui("close")
			main.hud.b_gear.emit_signal("pressed")
			stage = 4
			wait = 15
		4:
			snap("03_ayarlar")
			main._on_ui("close")
			main._on_ui("open:menu")
			stage = 5
			wait = 15
		5:
			snap("04_menu")
			main._on_ui("close")
			quit()
	return false
