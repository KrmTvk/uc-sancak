extends SceneTree
func _walk(n: Node, out: Array, root: Node) -> void:
	if n is AnimationPlayer:
		out.append("AP " + str(root.get_path_to(n)) + " : " + ", ".join(n.get_animation_list()))
	if n is MeshInstance3D:
		out.append("MESH " + str(root.get_path_to(n)))
	for c in n.get_children():
		_walk(c, out, root)
func _init():
	for p in ["res://assets/chars/Knight.glb", "res://assets/chars/Rogue.glb", "res://assets/chars/Mage.glb", "res://assets/chars/Barbarian.glb", "res://assets/chars/Rogue_Hooded.glb", "res://assets/animals/Wolf.glb", "res://assets/animals/Stag.glb"]:
		var n: Node = load(p).instantiate()
		var out := []
		_walk(n, out, n)
		print("== ", p)
		for l in out: print(l.substr(0, 900))
		n.free()
	quit()
