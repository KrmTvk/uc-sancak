extends SceneTree
## 8.0 yeni dünya: tam harita, Tarafsız Han, nehir geçidi, Savaş Meydanı, Kızıl Oyuk
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	main.hud.tip_box.visible = false
	root.get_texture().get_image().save_png("/home/claude/shots/N_%s.png" % nm)
	print("snap ", nm)
func put(x: float, y: float) -> void:
	var P = main.sim.P
	P.x = x
	P.y = y
	main.sim.cam.x = x
	main.sim.cam.y = y
	main.view._cam_init = false
	main.sim.mobs.clear()
func _process(_dt: float) -> bool:
	f += 1
	if wait > 0:
		wait -= 1
		return false
	var sim: Sim = main.sim
	var w: World = sim.world
	match stage:
		0:
			if f > 20:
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
			sim.P.lv = 20
			sim.P.ivt = 9999.0
			main.hud.open_map()
			stage = 2
			wait = 12
		2:
			snap("01_dunya")
			main.hud.close_map()
			put(w.towns[2].x - 20, w.towns[2].y + 150)
			stage = 3
			wait = 40
		3:
			snap("02_han")
			# orta batı yolunun nehri kestiği geçit
			var fy := DB.CY
			for dy in range(-150, 151, 5):
				if w.near_road(w.river_x(DB.CY + dy), DB.CY + dy, 10):
					fy = DB.CY + dy
					break
			put(w.river_x(fy) + 150, fy - 10)
			stage = 4
			wait = 40
		4:
			snap("03_nehir_gecidi")
			put(w.warp.x + 40, w.warp.y + 160)
			stage = 5
			wait = 40
		5:
			snap("04_savas_meydani")
			put(w.towns[1].x, w.towns[1].y - w.towns[1].r - 120)
			stage = 6
			wait = 40
		6:
			snap("05_yesil_oba_kapisi")
			quit()
	return false
