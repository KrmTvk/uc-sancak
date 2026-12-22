extends SceneTree
## Modeller, ölçekler ve animasyonlar: tek kare çekim
var t := 0
var cam: Camera3D
func _initialize() -> void:
	var root3 := Node3D.new()
	get_root().add_child(root3)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.7, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.8)
	e.ambient_light_energy = 0.6
	env.environment = e
	root3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	root3.add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.62, 0.3)
	g.material_override = gm
	root3.add_child(g)
	var items := [["res://assets/chars/Knight.glb", Vector3(-3, 0, 0), 0.78, "Running_A"], ["res://assets/chars/Rogue.glb", Vector3(-1.5, 0, 0), 0.78, "2H_Ranged_Shoot"],
		["res://assets/chars/Mage.glb", Vector3(0, 0, 0), 0.78, "Spellcast_Shoot"], ["res://assets/animals/Wolf.glb", Vector3(2, 0, 0), 0.35, "Walk"],
		["res://assets/animals/Fox.glb", Vector3(3.6, 0, 0), 0.35, "Idle"], ["res://assets/buildings/blue/building_tavern_blue.gltf", Vector3(0, 0, -7), 6.0, ""],
		["res://assets/buildings/blue/building_home_A_blue.gltf", Vector3(-7, 0, -6), 6.0, ""], ["res://assets/nature/tree_single_A.gltf", Vector3(6, 0, -5), 6.0, ""]]
	for it in items:
		var n: Node3D = load(it[0]).instantiate()
		n.position = it[1]
		n.scale = Vector3.ONE * it[2]
		root3.add_child(n)
		if it[3] != "":
			var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
			if ap:
				ap.play(it[3])
				ap.seek(0.35, true)
	cam = Camera3D.new()
	cam.position = Vector3(0, 4.5, 9)
	root3.add_child(cam)
	cam.look_at(Vector3(0, 1.2, -1))
func _process(_d: float) -> bool:
	t += 1
	if t == 20:
		get_root().get_texture().get_image().save_png("/home/claude/shots/T3_models.png")
		return true
	return false
