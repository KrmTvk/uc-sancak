extends SceneTree
## Ekran görüntüleri: giriş, karakter, köy, dövüş, paneller, kamera kipleri
var g: Game
var out := "/home/claude/shots/3d/"
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	call_deferred("run")
func snap(n: String) -> void:
	for i in 3:
		await process_frame
	var im := root.get_viewport().get_texture().get_image()
	im.save_jpg(out + n + ".jpg", .85)
	print("shot ", n)
func wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sec * 1000:
		await process_frame
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(1.0)
	var only := OS.get_environment("SHOT")
	g.delete_save()
	await snap("01_start")
	g.hud.panels.create_screen()
	await wait(.3)
	await snap("02_create")
	g.hud.panels.c_race = 1
	g.hud.panels.c_cls = 2
	g.hud.panels.create_screen()
	await wait(.3)
	await snap("03_create_gob")
	g.new_char(0, 0, "Alpay")
	await wait(1.5)
	await snap("04_town")
	# köyden çık, kampa git
	var L := g.land
	var c: Dictionary = L.camps[0]
	g.pnode.position = L.pos3(c.c + Vector2(0, -7))
	g.rig.yaw = g.pnode.rotation.y + PI
	g.P.lv = 6
	g.P.skl = [2, 1, 1, 1]
	g.calc()
	g.P.hp = g.S.hp
	g.P.mp = g.S.mp
	await wait(.5)
	g.press_attack()
	await wait(1.6)
	g.use_skill(0)
	await wait(.35)
	await snap("05_fight")
	await wait(2.0)
	g.use_skill(1)
	await wait(1.0)
	await snap("06_fight2")
	g.hud.open("bag")
	g.P.bag.append(g.make_item("kask", 6, 3))
	g.P.bag.append(g.make_item("silah", 6, 2))
	g.P.bag.append(g.make_item("cizme", 5, 1))
	g.P.bag.append(g.make_item("kolye", 6, 4))
	g.hud.panels.sel = 1
	g.hud.refresh_panel()
	await wait(.3)
	await snap("07_bag")
	g.hud.close_panel()
	g.hud.open("skills")
	await wait(.3)
	await snap("08_skills")
	g.hud.close_panel()
	g.hud.open("map")
	await wait(.3)
	await snap("09_map")
	g.hud.close_panel()
	g.settings.cam = "top"
	g.apply_settings()
	await wait(.8)
	await snap("10_top")
	g.settings.cam = "orbit"
	g.apply_settings()
	# büyücü goblin kızıl oyukta
	g.new_char(1, 2, "Zıpır")
	await wait(1.5)
	await snap("11_goblin_town")
	g.pnode.position = L.pos3(L.camps[3].c + Vector2(0, 7))
	g.P.lv = 6
	g.P.skl = [1, 1, 1, 1]
	g.calc()
	g.P.mp = g.S.mp
	await wait(.4)
	g.press_attack()
	await wait(1.2)
	g.use_skill(0)
	await wait(.5)
	await snap("12_mage")
	g.hud.open("settings")
	await wait(.3)
	await snap("13_settings")
	g.hud.close_panel()
	g.delete_save()
	quit()
