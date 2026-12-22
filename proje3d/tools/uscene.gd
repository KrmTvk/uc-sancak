extends SceneTree
func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g3 := Node3D.new()
	root.add_child(g3)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(.62, .76, .9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.7, .74, .82)
	e.ambient_light_energy = .5
	we.environment = e
	g3.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	g3.add_child(sun)
	var L := Land.new()
	var MZ := Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))
	var MX := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	var cam := Camera3D.new()
	cam.fov = 58
	g3.add_child(cam)
	var n := 0
	for line in FileAccess.get_file_as_string("/tmp/ucui/scene.jsonl").split("\n", false):
		var d: Dictionary = JSON.parse_string(line)
		var qa: Array = d.get("q", d.get("rot", [0, 0, 0, 1]))
		var b := Basis(Quaternion(qa[0], qa[1], qa[2], qa[3]).normalized())
		if d.has("cam"):
			var r: Vector3 = MZ * b.x
			var u: Vector3 = MZ * b.y
			var f: Vector3 = MZ * b.z
			cam.transform = Transform3D(Basis(r, u, -f), MZ * v3(d.cam))
			continue
		var a: String = d.a
		var nm := a.get_slice("/", 1)
		var path := ""
		for c in ["res://assets/chars/%s.glb", "res://assets/animals/%s.glb", "res://assets/buildings/blue/%s.gltf", "res://assets/buildings/green/%s.gltf", "res://assets/buildings/neutral/%s.gltf", "res://assets/nature/%s.gltf", "res://assets/props/%s.gltf"]:
			if ResourceLoader.exists(c % nm):
				path = c % nm
				break
		var m: Node3D = load(path).instantiate()
		g3.add_child(m)
		m.transform = Transform3D(MZ * (b * Basis.from_scale(v3(d.s))) * MX, MZ * v3(d.p))
		var ap = m.find_child("AnimationPlayer", true, false)
		if ap:
			ap.play("Idle")
		n += 1
	var gr := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(260, 260)
	gr.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(.5, .42, .28)
	gr.material_override = gm
	g3.add_child(gr)
	for i in 8: await process_frame
	root.get_texture().get_image().save_jpg("/home/claude/shots/3d/uscene.jpg", .88)
	print("nesne ", n)
	quit()
