extends SceneTree
## Irk savaşı ekran testi: ırk seçimi, Kara Oba, ongun bekçileri, ele geçirme, harita.
## xvfb-run godot --path . --script tools/shots_race.gd -- <önek>

var main
var f := 0
var stage := 0
var wait := 0
var prefix := "race"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		prefix = args[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func snap(nm: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png("/home/claude/shots/%s_%s.png" % [prefix, nm])
	print("snap ", nm, " fps=", Engine.get_frames_per_second())

func put(x: float, y: float) -> void:
	var P = main.sim.P
	P.x = x
	P.y = y
	main.sim.cam.x = x
	main.sim.cam.y = y
	main.view._cam_init = false

func _process(_dt: float) -> bool:
	f += 1
	if wait > 0:
		wait -= 1
		return false
	var sim: Sim = main.sim
	match stage:
		0:
			if f > 15:
				main.hud.sel_race = 1
				main.hud._render_opts()
				stage = 1
				wait = 4
		1:
			snap("00_start")
			main.cfg["auto"] = true
			main._auto_q = true
			main.hud.start_new.emit("Bilge", 1, 1, 1)
			stage = 2
			wait = 30
		2:
			main.hud.tip_box.visible = false
			snap("01_oba")
			var P = sim.P
			P.lv = 14
			P.st = sim.stats()
			P.hp = P.st.maxHp
			P.ivt = 999.0
			var og: Dictionary = sim.ong[2]
			put(og.x + 230, og.y + 120)
			stage = 3
			wait = 40
		3:
			main.hud.tip_box.visible = false
			snap("02_ongun_guards")
			var og: Dictionary = sim.ong[2]
			for m in sim.mobs:
				if int(m.get("og", -1)) == 2:
					m.dead = true
			put(og.x + 40, og.y + 30)
			stage = 4
			wait = 120
		4:
			main.hud.tip_box.visible = false
			snap("03_capture")
			stage = 5
			wait = 150
		5:
			snap("04_captured")
			main._on_ui("open:harita")
			stage = 6
			wait = 8
		6:
			snap("05_map")
			main._on_ui("close")
			main._on_ui("open:durum")
			stage = 7
			wait = 8
		7:
			snap("06_status")
			print("DONE")
			quit()
	return false
