extends SceneTree
var g: Game
func _initialize() -> void:
	call_deferred("run")
func wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sec * 1000:
		await process_frame
func rep(n: String) -> void:
	await wait(.8)
	var V := RenderingServer
	print("PERF ", n, " draw=", V.get_rendering_info(V.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prim=", V.get_rendering_info(V.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " obj=", V.get_rendering_info(V.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), " texMB=", V.get_rendering_info(V.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, " bufMB=", V.get_rendering_info(V.RENDERING_INFO_BUFFER_MEM_USED) / 1048576, " proc_ms=", snapped(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, .1))
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(.5)
	g.delete_save()
	g.new_char(0, 0, "A")
	await rep("koy")
	var L := g.land
	g.pnode.position = L.pos3(L.camps[0].c + Vector2(0, -7))
	await rep("kamp kuzeye")
	g.rig.yaw = 0
	await rep("kamp guneye")
	g.pnode.position = L.pos3(Vector2(0, 10))
	await rep("orta")
	g.settings.shadow = false
	g.apply_settings()
	await rep("orta golgesiz")
	g.settings.shadow = true
	g.apply_settings()
	g.delete_save()
	quit()
