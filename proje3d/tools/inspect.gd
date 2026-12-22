extends SceneTree
func _walk(n: Node, d: int, out: Array) -> void:
	if n is AnimationPlayer:
		out.append("ANIMPLAYER " + str(n.get_path()) + " anims=" + str(n.get_animation_list().size()))
		out.append("  " + ", ".join(n.get_animation_list()))
	if n is Skeleton3D:
		out.append("SKELETON bones=" + str(n.get_bone_count()) + " " + ", ".join(range(min(n.get_bone_count(), 40)).map(func(i): return n.get_bone_name(i))))
	if n is MeshInstance3D and d < 6:
		out.append("MESH " + n.name + " aabb=" + str(n.get_aabb()))
	for c in n.get_children():
		_walk(c, d + 1, out)
func _init():
	for p in ["res://assets/chars/Knight.glb", "res://assets/chars/Mage.glb", "res://assets/animals/Wolf.gltf", "res://assets/buildings/blue/building_tavern_blue.gltf", "res://assets/nature/tree_single_A.gltf"]:
		var ps = load(p)
		if ps == null:
			print("YOK ", p)
			continue
		var n: Node = ps.instantiate()
		var out := []
		_walk(n, 0, out)
		print("== ", p)
		for l in out:
			print(l.substr(0, 1400))
		n.free()
	quit()
