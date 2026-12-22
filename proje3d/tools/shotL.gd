extends SceneTree
var g: Game
var out := "/home/claude/shots/3d/"
var k := ""
func _initialize() -> void:
	call_deferred("run")
func snap(n: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_jpg(out + k + n + ".jpg", .85)
func wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sec * 1000:
		await process_frame
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(.5)
	k = "L" if root.size.x > root.size.y else "P"
	g.delete_save()
	await snap("0")
	g.hud.panels.create_screen()
	await wait(.4)
	await snap("1")
	g.new_char(0, 2, "Alpay")
	g.P.tut = 9
	await wait(1.5)
	await snap("2")
	for n in g.npcs:
		if n.d.role == "bey" and n.d.race == 0:
			g.talk(n)
	await wait(.4)
	await snap("3")
	g.hud.close_panel()
	g.P.gold = 200
	g.hud.open_shop("demirci", "Demirci Gürbüz")
	await wait(.4)
	await snap("4")
	g.hud.open_shop("aktar", "Aktar Selvi")
	await wait(.4)
	await snap("5")
	g.P.bag.append(g.make_item("kask", 1, 1))
	g.P.bag.append(g.make_item("silah", 1, 2))
	g.hud.open("bag")
	g.hud.panels.sel = 1
	g.hud.refresh_panel()
	await wait(.5)
	await snap("6")
	g.hud.open("quest")
	await wait(.4)
	await snap("7")
	g.hud.open("skills")
	await wait(.4)
	await snap("8")
	g.hud.close_panel()
	g.pnode.position = g.land.pos3(g.land.camps[0].c + Vector2(0, -8))
	g.rig.yaw = PI
	g.P.lv = 6
	g.P.skl = [2, 2, 2, 2]
	g.calc()
	g.P.hp = g.S.hp
	g.P.mp = g.S.mp
	g.press_attack()
	await wait(1.2)
	g.use_skill(2)
	await wait(.55)
	await snap("9")
	g.delete_save()
	quit()
