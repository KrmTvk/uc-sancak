class_name Preview3D
extends SubViewportContainer
## Çantada dönen 3B kahraman (parmakla çevrilir)

var vp: SubViewport
var act: Actor
var key := ""
var spin := 0.0
var hold := 0.0

func _init() -> void:
	stretch = true
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.75, .78, .9)
	e.ambient_light_energy = .6
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = e
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_color = Color(1, .75, .4)
	rim.light_energy = .5
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 1.35, 5.4)
	vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 1.05, 0))
	var disk := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = .95
	cm.bottom_radius = 1.05
	cm.height = .12
	disk.mesh = cm
	disk.position.y = -.06
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(.35, .26, .17)
	m.roughness = 1.0
	disk.material_override = m
	vp.add_child(disk)

func show_hero(g) -> void:
	var k := "%d_%d" % [g.P.race, g.P.cls]
	if k != key:
		if act:
			act.queue_free()
		act = Actor.new()
		vp.add_child(act)
		g.dress(act, g.P.race, g.P.cls)
		key = k
	g.gear_glow(act)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		spin += e.relative.x * .012
		hold = 2.5
		accept_event()

func _process(dt: float) -> void:
	hold = maxf(0.0, hold - dt)
	if hold <= 0.0:
		spin += dt * .5
	if act:
		act.rotation.y = spin
