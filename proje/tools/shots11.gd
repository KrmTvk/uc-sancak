extends SceneTree
## 7.1: yeni yuvalar, beceri seçimi, üretim, binek, Ayaz Ufku, define
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/D_%s.png" % nm)
func ui(a: String) -> void:
	main._on_ui(a)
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
				main.hud.start_new.emit("Aybars", 0, 2, 0, 0)
				stage = 1
				wait = 25
		1:
			ui("kanal:1")
			ui("close")
			var P = sim.P
			P.lv = 48
			P.gold = 900000
			P.horse = true
			for k in ["f_sazan", "f_alabalik", "gumus", "altin", "efsun", "demir", "yem", "harita"]:
				P.mat[k] = 12
			for s in ["eld", "ciz", "yuz", "kup"]:
				var it = sim.mk_item_for(s, 46, 2, P.cls, P.race)
				P.inv.append(it)
				sim.act("eq:" + it.id)
			P.st = sim.stats()
			ui("open:bag")
			stage = 2
			wait = 8
		2:
			snap("01_bag")
			ui("mt:beceri")
			stage = 3
			wait = 8
		3:
			snap("02_skills")
			ui("skpick:0:1")
			ui("mt:uretim")
			stage = 4
			wait = 8
		4:
			snap("03_craft")
			ui("mt:binek")
			stage = 5
			wait = 8
		5:
			ui("mountup")
			stage = 6
			wait = 8
		6:
			snap("04_mount")
			ui("close")
			var P = sim.P
			P.x = 260
			P.y = 300
			sim.cam.x = P.x
			sim.cam.y = P.y
			P.ivt = 999.0
			for i in 4:
				sim.mk_mob(["karakurt", "ayazdev", "ayazkam", "buzgolem"][i], P.x + 120 + i * 60, P.y + 60 + i * 40, 46)
			P.mat["harita"] = 2
			sim.act("use:harita")
			stage = 7
			wait = 60
		7:
			snap("05_ayaz_ufku")
			var P = sim.P
			sim.mk_mob("yelbegen", P.x + 200, P.y - 80, 50, {"boss": true, "state": "chase"})
			stage = 8
			wait = 40
		8:
			snap("06_yelbegen")
			ui("open:menu")
			stage = 9
			wait = 8
		9:
			snap("07_hub")
			print("DONE")
			quit()
	return false
