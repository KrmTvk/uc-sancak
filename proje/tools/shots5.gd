extends SceneTree
## 5.0 ekranları: pet, çanta, oto toplama, demirci. xvfb-run godot --script tools/shots5.gd -- <önek>

var main
var f := 0
var stage := 0
var wait := 0
var prefix := "V"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		prefix = args[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/%s_%s.png" % [prefix, nm])
	print("snap ", nm)

func env(k: String, d: int) -> int:
	return int(OS.get_environment(k)) if OS.get_environment(k) != "" else d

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
				main.hud.start_new.emit("Alpay", env("BAN", 0), env("CLS", 0), env("RACE", 0), env("GEN", 0))
				stage = 1
				wait = 30
		1:
			var P = sim.P
			P.lv = 22
			P.gold = 250000
			P.shards = 30
			P.st = sim.stats()
			P.hp = P.st.maxHp
			P.x = DB.CX + 760
			P.y = DB.CY + 160
			sim.cam.x = P.x
			sim.cam.y = P.y
			for r in [3, 2, 1, 0, 1, 2]:
				var it = sim.roll_item(20, 3)
				it = sim.mk_item_for("sil" if r != 0 else "zir", 20, r, P.cls, P.race)
				it.p = [9, 7, 4, 0, 2, 5][P.inv.size() % 6]
				P.inv.append(it)
			P.eq.sil = sim.mk_item_for("sil", 22, 3, P.cls, P.race)
			P.eq.sil.p = 7
			var pp = sim.mk_pet(env("PET", 0), 2, P.race)
			pp.food = 12
			pp.lv = 3
			sim.give_pet(pp)
			P.pet_on = pp.id
			sim.spawn_pet()
			P.mat["yem"] = 8
			for i in 3:
				sim.mk_mob(["kurt", "haydut", "domuz"][i], P.x + 110 + i * 40, P.y + 60, 18)
			sim.apply_cmd({"c": "auto", "k": "av", "on": true})
			sim.apply_cmd({"c": "auto", "k": "sk", "on": true})
			stage = 2
			wait = 70
		2:
			snap("01_hunt")
			main._on_ui("open:bag")
			stage = 3
			wait = 6
		3:
			snap("02_bag")
			main._on_ui("close")
			main._on_ui("open:pets")
			stage = 4
			wait = 6
		4:
			snap("03_pets")
			main._on_ui("pick:" + sim.P.pet_on)
			stage = 5
			wait = 6
		5:
			snap("04_pick")
			main._on_ui("close")
			main._open_npc("demirci")
			stage = 6
			wait = 6
		6:
			snap("05_smith")
			main._on_ui("close")
			main._open_npc("pazar")
			stage = 7
			wait = 6
		7:
			snap("06_market")
			main._on_ui("close")
			main._on_ui("open:menu")
			main._on_ui("mt:klan")
			stage = 8
			wait = 6
		8:
			snap("07_clan")
			main._on_ui("close")
			main.hud.add_chat("g", "Kaya", Color("#ff9a6a"), "Kuzey Yel ongununa gelen var mı?")
			main.hud.add_chat("g", "Ilgın", Color("#7fd8f0"), "Efsanevi Kağan Yayı satıyorum, pazara bakın")
			main.hud.add_chat("r", "Tuna", Color("#c8a8ff"), "Bozoklar toplanın, Goblinler Batı Yarı'da!")
			main.hud.add_chat("k", "Doğan", Color("#ffe08a"), "Klan baskını akşam 9'da")
			main.hud.toggle_chat()
			stage = 9
			wait = 8
		9:
			snap("08_chat")
			print("DONE")
			quit()
	return false
