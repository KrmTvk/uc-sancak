class_name FxLayer
extends Node3D
## Parçacıklar ve kısa süreli yer efektleri (halka, kesik, patlama, ok yağmuru, seviye ışığı).

const K := Models.K
const MAXP := 420

var world: World
var mm: MultiMesh
var parts: Array = []      # {p: Vector3, v: Vector3, life, age, col, sz}
var effects: Array = []    # {node, mat, age, life, kind, R}
var ring_shader: Shader

func setup(w: World) -> void:
	world = w
	ring_shader = load("res://src/view/shaders/ring.gdshader")
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box = BoxMesh.new()
	box.size = Vector3.ONE * .12
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = mat
	mm.mesh = box
	mm.instance_count = MAXP
	mm.visible_instance_count = 0
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1e4, -1e3, -1e4), Vector3(2e4, 2e3, 2e4))
	add_child(mi)

func gh(x: float, y: float) -> float:
	return world.h_at(x, y) * K

func burst(d: Dictionary, low := false) -> void:
	var n: int = d.n
	if low:
		n = maxi(1, n / 3)
	var base = Vector3(d.x * K, gh(d.x, d.y) + .6, d.y * K)
	var col = Color(d.c)
	for i in n:
		if parts.size() >= MAXP:
			parts.pop_front()
		var a = randf() * TAU
		var v: float = randf_range(.3, 1.0) * d.sp * K
		parts.append({"p": base + Vector3(0, randf_range(.2, 1.4), 0), "v": Vector3(cos(a) * v, randf_range(1.5, 6.5), sin(a) * v),
			"life": randf_range(.35, .8), "age": 0.0, "col": col, "sz": randf_range(.6, 1.3) * d.sz / 3.0})

func _ring(x: float, y: float, R: float, col: Color, life: float, kind: String, o := {}) -> void:
	var mi = MeshInstance3D.new()
	var q = PlaneMesh.new()
	q.size = Vector2(2, 2)
	mi.mesh = q
	var mat = ShaderMaterial.new()
	mat.shader = ring_shader
	mat.set_shader_parameter("col", col)
	mat.set_shader_parameter("inner", o.get("inner", .8))
	mat.set_shader_parameter("arc", o.get("arc", 7.0))
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(x * K, gh(x, y) + o.get("lift", .08), y * K)
	mi.rotation.y = o.get("rot", 0.0)
	var s = R * K
	mi.scale = Vector3(s, 1, s)
	add_child(mi)
	effects.append({"node": mi, "mat": mat, "age": 0.0, "life": life, "kind": kind, "R": s})

## Mantıktan gelen efekt olayı.
func spawn(d: Dictionary) -> void:
	var x: float = d.x
	var y: float = d.y
	var life: float = d.get("life", .35)
	match d.type:
		"ring":
			_ring(x, y, d.get("R", 100), Color(d.get("col", "#c07bff")), life, "grow")
		"slash":
			var big: bool = d.get("big", false)
			_ring(x, y, d.get("R", 80) + 10, Color("#ffe9b8") if big else Color("#fff2d6"), life, "fade", {"inner": .45 if big else .55, "arc": 3.4 if big else 2.6, "rot": -d.a, "lift": .9})
			if big:
				_ring(x, y, d.get("R", 80) + 30, Color("#ffb35c"), life, "grow", {"inner": .8, "arc": 3.4, "rot": -d.a, "lift": 1.0})
		"spark":
			var col := Color(d.get("col", "#fff4e0"))
			var base := Vector3(x * K, gh(x, y) + 1.2, y * K)
			for i in 7:
				if parts.size() >= MAXP:
					parts.pop_front()
				var a := randf() * TAU
				var v := randf_range(3, 8)
				parts.append({"p": base, "v": Vector3(cos(a) * v, randf_range(1, 6), sin(a) * v), "life": randf_range(.12, .25), "age": 0.0, "col": col, "sz": randf_range(.5, 1.0)})
			_ring(x, y, d.get("R", 26), col, life, "grow", {"inner": .55, "lift": 1.2})
		"shock":
			_ring(x, y, d.get("R", 120), Color("#3a2a1a"), life, "fade", {"inner": 0.0})
			_ring(x, y, d.get("R", 120) * 1.15, Color("#ffd8a0"), life, "grow", {"inner": .82})
			burst({"x": x, "y": y, "c": "#b89a70", "n": 18, "sp": 260, "sz": 4})
		"spin":
			_ring(x, y, d.get("R", 140), Color("#fff2d6"), life, "spin", {"inner": .6, "lift": .6})
			_ring(x, y, d.get("R", 140) * .8, Color("#ffd8a0"), life, "spin", {"inner": .7, "lift": 1.2})
			_ring(x, y, d.get("R", 140) * 1.1, Color("#b89a70"), life * 1.2, "grow", {"inner": .86})
			burst({"x": x, "y": y, "c": "#d8c8a8", "n": 24, "sp": 320, "sz": 3})
		"ice":
			_ring(x, y, d.get("R", 170), Color("#9fe0ff"), life, "fade", {"inner": 0.0})
			for i in 3:
				burst({"x": x, "y": y, "c": "#d8f4ff", "n": 10, "sp": 260, "sz": 3})
		"boom":
			_ring(x, y, d.get("R", 95), Color(d.get("col", "#ff9a3d")), life, "fade", {"inner": 0.0})
			_ring(x, y, d.get("R", 95) * 1.1, Color("#ffd36a"), life, "grow", {"inner": .85})
			burst({"x": x, "y": y, "c": d.get("col", "#ff9a3d"), "n": 16, "sp": 240, "sz": 3.5})
			burst({"x": x, "y": y, "c": "#ffe08a", "n": 10, "sp": 140, "sz": 2.5})
		"rain":
			_ring(x, y, d.get("R", 125), Color("#bdf5d9"), life, "rain", {"inner": .9})
		"lvl":
			var c = CylinderMesh.new()
			c.top_radius = .9
			c.bottom_radius = .9
			c.height = 6
			c.cap_top = false
			c.cap_bottom = false
			var mi = MeshInstance3D.new()
			mi.mesh = c
			var mat = ShaderMaterial.new()
			mat.shader = load("res://src/view/shaders/glow.gdshader")
			mat.set_shader_parameter("col", Color("#f2c94c"))
			mi.material_override = mat
			mi.position = Vector3(x * K, gh(x, y) + 3, y * K)
			add_child(mi)
			effects.append({"node": mi, "mat": mat, "age": 0.0, "life": life, "kind": "beam", "R": 1.0})
			_ring(x, y, 120, Color("#f2c94c"), life, "grow")

func process(dt: float, follow: Vector3) -> void:
	# parçacıklar
	var n = 0
	var g = Vector3(0, -16, 0)
	var keep = []
	for p in parts:
		p.age += dt
		if p.age >= p.life:
			continue
		p.v += g * dt
		p.v.x *= pow(.05, dt)
		p.v.z *= pow(.05, dt)
		p.p += p.v * dt
		var floor_y = gh(p.p.x / K, p.p.z / K) + .05
		if p.p.y < floor_y:
			p.p.y = floor_y
			p.v.y = 0
		var s: float = p.sz * (1.0 - p.age / p.life * .6)
		mm.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * s), p.p))
		mm.set_instance_color(n, p.col)
		n += 1
		keep.append(p)
	parts = keep
	mm.visible_instance_count = n
	# yer efektleri
	var ek = []
	for e in effects:
		e.age += dt
		var f: float = e.age / e.life
		if f >= 1:
			e.node.queue_free()
			continue
		match e.kind:
			"grow":
				var s: float = e.R * (.5 + .5 * f)
				e.node.scale = Vector3(s, 1, s)
				e.mat.set_shader_parameter("alpha", 1.0 - f)
			"spin":
				e.node.rotation.y += dt * 14
				e.mat.set_shader_parameter("alpha", (1.0 - f) * .9)
			"rain":
				e.mat.set_shader_parameter("alpha", .8 * (1.0 - f * f))
				if randf() < .6:
					var a = randf() * TAU
					var r = randf() * e.R
					var pos: Vector3 = e.node.position + Vector3(cos(a) * r, 5, sin(a) * r)
					parts.append({"p": pos, "v": Vector3(0, -30, 0), "life": .25, "age": 0.0, "col": Color("#e8f6ff"), "sz": 1.4})
			"beam":
				e.mat.set_shader_parameter("alpha", .6 * (1.0 - f))
				e.node.scale = Vector3(1 + f, 1, 1 + f)
			_:
				e.mat.set_shader_parameter("alpha", 1.0 - f)
		ek.append(e)
	effects = ek
