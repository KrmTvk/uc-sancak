extends SceneTree
var g: Game
func _initialize() -> void:
	call_deferred("run")
func wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sec * 1000:
		await process_frame
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(.6)
	g.delete_save()
	g.new_char(0, 0, "A")
	var L := g.land
	g.pnode.position = L.pos3(L.camps[0].c + Vector2(0, -7))
	g.rig.yaw = PI + .5
	g.hud.draw.visible = false
	await wait(.6)
	var e: Environment = g.wenv.environment
	var gm: StandardMaterial3D = g.world.get_node("Ground").material_override
	gm.vertex_color_is_srgb = true
	var vars := [
		["j", func():
			g.sun.light_energy = 1.0
			e.ambient_light_energy = .45
			e.fog_density = .0025
			e.tonemap_exposure = 1.0
			e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED],
		["k", func():
			gm.metallic_specular = 0.0
			e.ambient_light_energy = .6],
		["l", func():
			g.sun.light_energy = 1.2
			e.ambient_light_energy = .5],
	]
	for v in vars:
		v[1].call()
		await wait(.4)
		root.get_viewport().get_texture().get_image().save_jpg("/home/claude/shots/3d/L_" + v[0] + ".jpg", .8)
		print(v[0])
	quit()
