extends SceneTree
## 2D yakın çekim testi: sınıflar, binek, ağaç saydamlığı, kül ve kor toprakları.
## xvfb-run godot --path . --script tools/shots2d.gd -- <önek>

var main
var f := 0
var stage := 0
var wait := 0
var prefix := "s2d"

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
			if f > 10:
				main.cfg["auto"] = true
				main._auto_q = true
				main.hud.start_new.emit("Bilge", 1, 1, 1)
				main.hud.close_panel()
				stage = 1
				wait = 20
		1:
			main.hud.tip_box.visible = false if "tip_box" in main.hud else true
			main.view.zoom = 1.6
			var P = sim.P
			P.lv = 20
			P.st = sim.stats()
			P.hp = P.st.maxHp
			P.ivt = 999.0
			put(DB.CX + 900, DB.CY - 900)
			for i in 3:
				sim.mk_mob(["kertenkele", "ayi", "cadi"][i], P.x + 110 + i * 50, P.y - 20 + i * 40, 20)
			sim.apply_cmd({"c": "atk", "on": true})
			stage = 2
			wait = 18
		2:
			snap("01_archer_ash")
			sim.apply_cmd({"c": "atk", "on": false})
			sim.mobs.clear()
			var P = sim.P
			# kor vadisi (lav) - haritanın köşesine yakın
			var best = sim.world.lava[0]
			put(best.x + best.r + 60, best.y)
			stage = 3
			wait = 25
		3:
			snap("02_lava")
			var P = sim.P
			P.horse = true
			put(DB.CX + 300, DB.CY + 520)
			sim.apply_cmd({"c": "mount"})
			sim.apply_cmd({"c": "move", "x": 1.0, "y": 0.3})
			stage = 4
			wait = 25
		4:
			snap("03_mount")
			sim.apply_cmd({"c": "move", "x": 0.0, "y": 0.0})
			sim.P.mount = false
			# ağacın arkası
			var tr = sim.world.trees[40]
			put(tr.x, tr.y - 40)
			stage = 5
			wait = 15
		5:
			snap("04_behind_tree")
			put(DB.CX, DB.CY + 60)
			main.view.zoom = 1.0
			stage = 6
			wait = 25
		6:
			snap("05_plaza")
			print("DONE")
			quit()
	return false
