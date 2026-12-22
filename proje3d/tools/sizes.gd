extends SceneTree
func _aabb(n: Node, acc: Array) -> void:
	if n is MeshInstance3D:
		var a: AABB = n.get_aabb()
		var t: Transform3D = n.global_transform if n.is_inside_tree() else n.transform
		acc.append(a)
	for c in n.get_children():
		_aabb(c, acc)
func _init():
	var dirs := ["res://assets/buildings/blue/", "res://assets/buildings/green/", "res://assets/buildings/neutral/", "res://assets/nature/", "res://assets/props/"]
	for d in dirs:
		var da := DirAccess.open(d)
		for f in da.get_files():
			if not f.ends_with(".gltf"):
				continue
			var ps = load(d + f)
			if ps == null:
				continue
			var n: Node = ps.instantiate()
			var acc := []
			_aabb(n, acc)
			var tot: AABB = acc[0] if acc.size() > 0 else AABB()
			for a in acc:
				tot = tot.merge(a)
			print(f.replace(".gltf", ""), " ", snapped(tot.size.x, .01), "x", snapped(tot.size.y, .01), "x", snapped(tot.size.z, .01), " pos ", snapped(tot.position.x, .01), ",", snapped(tot.position.z, .01))
			n.free()
	quit()
