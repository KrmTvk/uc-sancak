extends SceneTree
var g: Game
var out := "/home/claude/shots/3d/"
func _initialize() -> void:
	call_deferred("run")
func snap(n: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_jpg(out + n + ".jpg", .85)
	print("shot ", n)
func wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sec * 1000:
		await process_frame
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(.5)
	g.delete_save()
	g.new_char(0, 0, "Alpay")
	await wait(2.0)
	await snap("B1")
	g.pnode.position = g.land.pos3(Vector2(2, -72))
	g.rig.yaw = .6
	g.rig.pitch = deg_to_rad(20)
	await wait(1.0)
	await snap("B2")
	g.pnode.position = g.land.pos3(Vector2(0, -52))
	g.rig.yaw = PI + .25
	await wait(1.0)
	await snap("B3")
	g.pnode.position = g.land.pos3(g.land.camps[8].c + Vector2(9, 0))
	g.rig.yaw = PI / 2
	g.P.lv = 6
	g.P.skl = [2, 2, 2, 2]
	g.calc()
	g.P.hp = g.S.hp
	g.press_attack()
	await wait(3.0)
	await snap("B4")
	g.delete_save()
	g.new_char(1, 1, "Kıtır")
	await wait(1.5)
	g.rig.yaw = PI + .5
	g.pnode.position = g.land.pos3(Vector2(-1, 76))
	await wait(1.0)
	await snap("B5")
	g.rig.yaw = -.5
	await wait(.6)
	await snap("B6")
	g.pnode.position = g.land.pos3(g.land.camps[12].c + Vector2(-10, 0))
	g.P.lv = 6
	g.P.skl = [2, 2, 2, 2]
	g.calc()
	g.P.hp = g.S.hp
	g.rig.yaw = -PI / 2
	g.press_attack()
	await wait(2.4)
	await snap("B7")
	g.use_skill(3)
	await wait(1.0)
	await snap("B8")
	g.delete_save()
	quit()
