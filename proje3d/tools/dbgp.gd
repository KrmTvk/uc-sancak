extends SceneTree
func _init():
	var L := Land.new()
	print("bey ", L.npcs[0].p, " spawn ", L.spawn[0], " blocked ", L.blocked(L.spawn[0], .45))
	var p := L.path(L.spawn[0], L.npcs[0].p)
	print(p)
	var pos: Vector2 = L.spawn[0]
	var i := 0
	for k in 400:
		if i >= p.size(): break
		var d := (p[i] - pos).normalized()
		pos = L.resolve(pos + d * .31, .45)
		if pos.distance_to(p[i]) < 1.1: i += 1
	print("son ", pos, " i ", i)
	for r in 13:
		var s := ""
		for x in range(-14, 15):
			s += "#" if L.astar.is_point_solid(Vector2i(x, -60 + r)) else "."
		print(s)
	quit()
