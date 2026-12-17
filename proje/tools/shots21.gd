extends SceneTree
## 7.9: tam ekran harita
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/R_%s.png" % nm)
func _process(_dt: float) -> bool:
	f += 1
	if wait > 0:
		wait -= 1
		return false
	var sim: Sim = main.sim
	var mv = main.hud.map_v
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
			sim.P.lv = 8
			sim.P.x = DB.CX + 900
			sim.P.y = DB.CY - 400
			stage = 2
			wait = 30
		2:
			main.hud.open_map()
			stage = 3
			wait = 10
		3:
			snap("01_tum_harita")
			mv.center_me(3.0)
			stage = 4
			wait = 8
		4:
			snap("02_yakin")
			# yakındaki bir kampa dokun
			var sl = sim.world.slots_near(sim.P.x, sim.P.y, 1500)[0]
			mv._tap(mv.w2s(Vector2(sl.x, sl.y)))
			stage = 5
			wait = 8
		5:
			snap("03_kamp_secili")
			mv.zoom_at(mv.size / 2, 2.0)
			mv._tap(mv.size / 2 + Vector2(-60, 90))
			stage = 6
			wait = 8
		6:
			snap("04_en_yakin")
			var before := Vector2(sim.P.x, sim.P.y)
			main.hud.map_go.emit_signal("pressed")
			set_meta("b", before)
			stage = 7
			wait = 40
		7:
			print("haritadan git: kapandı ", not main.hud.map_scr.visible, " yürüyor ", sim.go != null, " pad görünür ", main.hud.pad.visible)
			quit()
	return false
