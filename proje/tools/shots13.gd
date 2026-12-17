extends SceneTree
## Işınlanma anıtı ve girişte kanal sorusu
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/F_%s.png" % nm)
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
			snap("01_kanal_prompt")
			main._on_ui("kanal:0")
			main._on_ui("close")
			var P = sim.P
			var an: Dictionary = sim.world.anit[0]
			P.x = an.x + 10
			P.y = an.y + 70
			P.face = -PI / 2
			sim.cam.x = P.x
			sim.cam.y = P.y - 60
			sim.day = 30.0
			stage = 2
			wait = 40
		2:
			snap("02_anit")
			main._on_cmd({"c": "action"})
			stage = 3
			wait = 10
		3:
			snap("03_anit_panel")
			main._on_ui("tp:z2")
			stage = 4
			wait = 40
		4:
			snap("04_after_tp")
			var P = sim.P
			P.race = 1
			var an: Dictionary = sim.world.anit[1]
			P.x = an.x + 10
			P.y = an.y + 70
			sim.cam.x = P.x
			sim.cam.y = P.y - 60
			stage = 5
			wait = 40
		5:
			snap("05_anit_goblin")
			print("DONE")
			quit()
	return false
