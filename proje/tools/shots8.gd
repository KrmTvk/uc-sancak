extends SceneTree
## Arayüz: başlangıç, köy, savaş (beceri bekleme), görev kutusu kapalı
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/Z_%s.png" % nm)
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
				main.hud.slot_new.emit()
				stage = 1
				wait = 6
		1:
			snap("01_start")
			main.cfg["auto"] = true
			main._auto_q = true
			main.hud.start_new.emit("Mete", 0, env("CLS", 1), env("RACE", 0), 0)
			stage = 2
			wait = 20
		2:
			main._on_ui("close")
			var P = sim.P
			P.lv = 8
			P.st = sim.stats()
			P.hp = P.st.maxHp
			stage = 3
			wait = 30
		3:
			snap("02_town")
			var P = sim.P
			P.x = DB.CX + 900
			P.y = DB.CY - 300
			sim.cam.x = P.x
			sim.cam.y = P.y
			for i in 3:
				sim.mk_mob("kurt", P.x + 90 + i * 30, P.y + 40, 6)
			sim.apply_cmd({"c": "auto", "k": "av", "on": true})
			stage = 4
			wait = 70
		4:
			snap("03_fight")
			main.hud.quest_head.pressed.emit()
			stage = 5
			wait = 6
		5:
			snap("04_questclosed")
			print("DONE")
			quit()
	return false
