extends SceneTree
## Ekran görüntüsü testi: xvfb-run godot --path . --script tools/shots.gd -- <önek>

var main
var f := 0
var stage := 0
var wait := 0
var prefix := "shot"
var errs := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	call_deferred("_hq")
	if args.size() > 0:
		prefix = args[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _hq() -> void:
	main.cfg["auto"] = true
	main._auto_q = true
	main.cfg.q = "high"
	main.view.set_quality(false)

func snap(nm: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png("/home/claude/shots/%s_%s.png" % [prefix, nm])
	print("snap ", nm, " fps=", Engine.get_frames_per_second())

func _process(_dt: float) -> bool:
	f += 1
	if wait > 0:
		wait -= 1
		return false
	var sim: Sim = main.sim
	match stage:
		0:
			if f > 20:
				snap("01_start")
				main.hud.start_new.emit("Doğan", 0, int(OS.get_environment("CLS") if OS.get_environment("CLS") != "" else "0"), int(OS.get_environment("RACE") if OS.get_environment("RACE") != "" else "0"), int(OS.get_environment("GEN") if OS.get_environment("GEN") != "" else "0"))
				stage = 1
				wait = 40
		1:
			snap("02_town")
			var P = sim.P
			P.lv = 14
			P.gold = 50000
			P.horse = true
			P.st = sim.stats()
			P.hp = P.st.maxHp
			P.x = DB.CX + 700
			P.y = DB.CY + 200
			P.face = 0.2
			main.view.cam_yaw = 0.2
			sim.cam.x = P.x
			sim.cam.y = P.y
			var s = sim.spawn_stone(false)
			s.x = P.x + 160
			s.y = P.y - 60
			for i in 4:
				sim.mk_mob(["kurt", "haydut", "golem", "domuz"][i], P.x + 120 + i * 40, P.y + 80, 5)
			sim.apply_cmd({"c": "atk", "on": true})
			stage = 2
			wait = 50
		2:
			snap("03_fight")
			sim.apply_cmd({"c": "atk", "on": false})
			main._on_ui("open:bag")
			stage = 3
			wait = 6
		3:
			snap("04_bag")
			main._on_ui("close")
			main._on_ui("open:durum")
			stage = 4
			wait = 6
		4:
			snap("05_menu")
			main._on_ui("mt:harita")
			stage = 5
			wait = 6
		5:
			snap("06_map")
			main._on_ui("close")
			var P = sim.P
			P.x = sim.world.warp.x + 60
			P.y = sim.world.warp.y + 320
			P.face = -PI / 2
			main.view.cam_yaw = -PI / 2
			sim.cam.x = P.x
			sim.cam.y = P.y
			sim.start_war()
			sim.hire_merc("okcu")
			sim.hire_merc("kalkan")
			stage = 6
			wait = 50
		6:
			snap("07_war")
			sim.war = null
			sim.mobs.clear()
			var P = sim.P
			P.x = DB.CX + 900
			P.y = DB.CY + 900
			P.face = 0.0
			main.view.cam_yaw = 0.0
			sim.cam.x = P.x
			sim.cam.y = P.y
			sim.spawn_boss(3, P.x + 200, P.y)
			sim.boss.x = P.x + 220
			sim.boss.y = P.y - 40
			stage = 7
			wait = 40
		7:
			snap("08_dragon")
			sim.mobs.clear()
			sim.boss = null
			sim.P.x = DB.CX + 30
			sim.P.y = DB.CY + 160
			sim.P.face = -PI / 2
			main.view.cam_yaw = -PI / 2
			sim.day = 190
			stage = 8
			wait = 40
		8:
			snap("09_night")
			sim.day = 60
			main._on_ui("act:noop")
			var P = sim.P
			P.lv = 15
			P.st = sim.stats()
			P.hp = P.st.maxHp
			P.ivt = 999.0
			sim.act("dg:1")
			sim.P.face = -PI / 2
			main.view.cam_yaw = -PI / 2
			stage = 9
			wait = 90
		9:
			snap("10_dungeon")
			sim.leave_dungeon()
			var lk: Dictionary = sim.world.lakes[0]
			sim.P.x = lk.x + lk.r + 20
			sim.P.y = lk.y
			sim.cam.x = sim.P.x
			sim.cam.y = sim.P.y
			sim.apply_cmd({"c": "mount"})
			stage = 10
			wait = 50
		10:
			snap("11_lake")
			sim.P.mount = false
			sim.P.x = DB.CX - 130
			sim.P.y = DB.CY + 110
			sim.P.face = -PI / 2
			main.view.cam_yaw = -PI / 2
			sim.cam.x = sim.P.x
			sim.cam.y = sim.P.y
			stage = 11
			wait = 40
		11:
			snap("12_npc")
			main._on_cmd({"c": "action"})
			stage = 12
			wait = 6
		12:
			snap("13_smith")
			main._on_ui("close")
			print("DONE")
			quit()
	return false
