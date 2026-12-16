extends SceneTree
## 6.0 ekranları: arena, arena savaşı, unvanlar, takım
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/X7_%s.png" % nm)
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
				main.hud.start_new.emit("Tomris", 2, 1, 0, 1)
				stage = 1
				wait = 20
		1:
			main._on_ui("close")
			var P = sim.P
			P.lv = 22
			P.kills = 1200
			P.stones = 25
			for sl in ["sil", "zir", "kas", "tak"]:
				var it = sim.mk_item_for(sl, 22, 2, P.cls, P.race)
				Sim.set_item(it, P.race, "kurt")
				it.p = 4
				P.eq[sl] = it
			P.st = sim.stats()
			P.hp = P.st.maxHp
			sim.title_check()
			P.title = "Kasap"
			sim.arena_init()
			var lad: Array = P.arena.lad
			var me = lad.pop_back()
			lad.insert(12, me)
			P.arena.ap = 180
			main._open_npc("arena")
			stage = 2
			wait = 8
		2:
			snap("01_arena")
			main._on_ui("arena:9")
			sim.auto.av = true
			sim.auto.sk = true
			stage = 3
			wait = 80
		3:
			snap("02_fight")
			sim.arena_end(true)
			stage = 30
			wait = 4
		30:
			main._on_ui("close")
			main._on_ui("open:menu")
			main._on_ui("mt:basarim")
			stage = 4
			wait = 8
		4:
			snap("03_titles")
			main._on_ui("close")
			var it = sim.mk_item_for("kas", 22, 3, sim.P.cls, sim.P.race)
			Sim.set_item(it, sim.P.race, "kurt")
			sim.P.inv.append(it)
			main._on_ui("open:bag")
			main._on_ui("sel:" + it.id)
			stage = 5
			wait = 8
		5:
			snap("04_set")
			print("DONE")
			quit()
	return false
