extends SceneTree
func _init():
	var L := Land.new()
	var p := Node3D.new()
	root.add_child(p)
	var mi: MeshInstance3D = L._ground_mesh()
	var arr := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	print("verts ", v.size(), " first ", v[0], " n ", n[0], " len ", n[0].length(), " col ", c[0])
	var mid := v.size() / 2
	print("mid ", v[mid], " n ", n[mid], " col ", c[mid])
	print("col at camp ", L.ground_col(-24, -46))
	quit()
