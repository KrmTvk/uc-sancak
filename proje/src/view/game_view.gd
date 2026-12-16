class_name GameView
extends Node3D
## 3D dünya: arazi, köy, doğa, zindan ve mantıktaki varlıkların görüntüleri.
## Mantığı değiştirmez; her karede sim durumunu okuyup sahneyi eşitler.

const K := Models.K
const SKY_D := Color("#9cc9e4")
const SKY_N := Color("#141a30")

var sim: Sim
var net: Net
var world: World
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var fx: FxLayer
var ground_mat: ShaderMaterial
var scenery: Node3D
var dungeon: Node3D
var actors: Node3D
var nodes = {}            # varlık kimliği -> düğüm
var dying = []            # {node, t}
var npc_nodes = []
var torch_lights = []
var vein_nodes = {}
var player_node: Node3D
var player_sig = ""
var mount_node: Node3D
var pet_node: Node3D
var war_node: Node3D
var war_ring: ShaderMaterial
var portal_node: Node3D
var bobber: MeshInstance3D
var pole_cloth: MeshInstance3D
var tele = {}             # boss uyarı düğümleri
var cam_d = 20.0
var shake_t = 0.0
var low = false
var labels: Array = []     # HUD için: [{p: Vector3, t, c, hp, big}]
var flash_mat: StandardMaterial3D
var _cam_pos = Vector3.ZERO
var _last_dg = false
var fp := true                 # eski alan (uyumluluk)
var mode := "tp"               # "tp" arkadan, "fp" birinci şahıs, "top" üstten
var cam_yaw := -PI / 2
var cam_pitch := .42
var cam_dist := 7.5
var _tp_t := Vector3.ZERO
var _tp_init := false
var _hit_cd := {}
var _eff_dist := 7.5
var sky_mat: ProceduralSkyMaterial
var grass_mi: MultiMeshInstance3D
var _grass_c := Vector2(-1e9, -1e9)
var pitch := -0.06
var vm: Node3D                 # elde tutulan silah
var vm_cls := -1
var vm_t := 0.0
var vm_kind := ""
var _vm_sw := 0.0
var scenery_mm: Array = []
var far_vis := 95.0

func fp_on() -> bool:
	return mode == "fp" and sim.started and sim.P != null

func tp_on() -> bool:
	return mode == "tp" and sim.started and sim.P != null

func setup(s: Sim) -> void:
	sim = s
	world = s.world
	Models.load_all()
	flash_mat = StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.albedo_color = Color(1, 1, 1, .55)
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_build_env()
	_build_terrain()
	scenery = Node3D.new()
	add_child(scenery)
	_build_scenery()
	_build_town()
	_build_extras()
	actors = Node3D.new()
	add_child(actors)
	fx = FxLayer.new()
	add_child(fx)
	fx.setup(world)

func p3(x: float, y: float, lift := 0.0) -> Vector3:
	return Vector3(x * K, world.h_at(x, y) * K + lift, y * K)

func set_quality(lo: bool) -> void:
	low = lo
	sun.shadow_enabled = not lo
	env.glow_enabled = not lo
	far_vis = 60.0 if lo else 95.0
	get_viewport().scaling_3d_scale = .6 if lo else 1.0
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if lo else Viewport.MSAA_2X
	for l in torch_lights:
		l.shadow_enabled = false
		l.visible = not lo
	for mi in scenery_mm:
		mi.visibility_range_end = far_vis

# ---------- ortam ----------
func _build_env() -> void:
	var we = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.background_color = SKY_D
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#3d7cc9")
	sky_mat.sky_horizon_color = Color("#b9d8ec")
	sky_mat.ground_bottom_color = Color("#3a4a3a")
	sky_mat.ground_horizon_color = Color("#b9d8ec")
	sky_mat.sun_angle_max = 20
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.glow_enabled = true
	env.glow_intensity = .35
	env.glow_bloom = .02
	env.glow_hdr_threshold = 1.15
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c8d4e8")
	env.ambient_light_energy = .55
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = SKY_D
	env.fog_depth_begin = 30
	env.fog_depth_end = 90
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-38), 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_blur = 1.5
	add_child(sun)
	cam = Camera3D.new()
	cam.near = .5
	cam.far = 200
	add_child(cam)
	cam.current = true

func _build_terrain() -> void:
	var HG = World.HG
	var hs = World.HS
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts = PackedVector3Array()
	var norms = PackedVector3Array()
	verts.resize(HG * HG)
	norms.resize(HG * HG)
	for j in HG:
		for i in HG:
			var h: float = world.hgt[j * HG + i]
			verts[j * HG + i] = Vector3(i * hs * K, h * K, j * hs * K)
	for j in HG:
		for i in HG:
			var hl: float = world.hgt[j * HG + maxi(i - 1, 0)]
			var hr: float = world.hgt[j * HG + mini(i + 1, HG - 1)]
			var hu: float = world.hgt[maxi(j - 1, 0) * HG + i]
			var hd: float = world.hgt[mini(j + 1, HG - 1) * HG + i]
			norms[j * HG + i] = Vector3(hl - hr, 2.0 * hs, hu - hd).normalized()
	var idx = PackedInt32Array()
	for j in HG - 1:
		for i in HG - 1:
			var a = j * HG + i
			idx.append_array([a, a + 1, a + HG, a + 1, a + HG + 1, a + HG])
	var arr = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://src/view/shaders/ground.gdshader")
	var lk = PackedVector3Array()
	for l in world.lakes:
		lk.append(Vector3(l.x, l.y, l.r))
	while lk.size() < 7:
		lk.append(Vector3(-9999, -9999, 1))
	var lv = PackedVector3Array()
	for l in world.lava:
		lv.append(Vector3(l.x, l.y, l.r))
	while lv.size() < 32:
		lv.append(Vector3(-9999, -9999, 1))
	ground_mat.set_shader_parameter("lakes", lk)
	ground_mat.set_shader_parameter("town_r", DB.TOWN_R)
	ground_mat.set_shader_parameter("cobble", load("res://assets/textures/cobble.jpg"))
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = .02
	fn.fractal_octaves = 4
	nt.noise = fn
	ground_mat.set_shader_parameter("detail", nt)
	ground_mat.set_shader_parameter("lavas", lv)
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = ground_mat
	add_child(mi)
	# göller
	var wmat = ShaderMaterial.new()
	wmat.shader = load("res://src/view/shaders/water.gdshader")
	for l in world.lakes:
		var q = PlaneMesh.new()
		q.size = Vector2(2, 2)
		var w = Models.mesh_node(q, wmat, Vector3(l.x * K, world.h_at(l.x, l.y) * K + .18, l.y * K))
		var s: float = (l.r - 6) * K
		w.scale = Vector3(s, 1, s)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(w)

# ---------- doğa ----------
const TREE_SET := [
	[["tree_single_A", 3.0], ["tree_single_B", 3.0], ["tree_single_A", 3.4], ["trees_A_small", 2.3]],
	[["tree_single_B", 2.8], ["trees_B_small", 2.3], ["tree_pine_yellow_medium", .5]],
	[["tree_pine_orange_medium", .52], ["tree_pine_orange_large", .45], ["tree_dead_medium", .85]],
	[["tree_dead_large", .8], ["tree_dead_medium", .85], ["tree_dead_small", .95]],
]
const DECO_SET := [
	[["rock_single_D", 3.0], ["rock_single_B", 3.0]],
	[["rock_single_A", 3.5], ["rock_single_D", 3.0]],
	[["gravemarker_A", .55], ["skull", .3], ["bone_A", .6], ["gravestone", .45]],
	[["ribcage", .6], ["bone_A", .6], ["skull", .35]],
]

func _mm(name: String, xf: Array) -> void:
	if "|" in name:
		name = name.split("|")[0]
	var mesh = Models.prop_mesh(name)
	if mesh == null or xf.is_empty():
		return
	var m = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	m.instance_count = xf.size()
	for i in xf.size():
		m.set_instance_transform(i, xf[i])
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = m
	if not name.begins_with("mountain"):
		mi.visibility_range_end = far_vis
		mi.visibility_range_end_margin = 8
		scenery_mm.append(mi)
	scenery.add_child(mi)

func _xf(x: float, y: float, s: float, rot := -1.0, sink := 0.0) -> Transform3D:
	var r = randf() * TAU if rot < 0 else rot
	return Transform3D(Basis(Vector3.UP, r).scaled(Vector3.ONE * s), p3(x, y, -sink))

func _build_scenery() -> void:
	seed(4242)
	var groups = {}
	var ck = func(nm: String, x: float, y: float) -> String:
		return nm + "|" + str(int(x / 1040.0)) + "," + str(int(y / 1040.0))
	for tr in world.trees:
		var set_: Array = TREE_SET[tr.t]
		var e: Array = set_[int(tr.v * set_.size()) % set_.size()]
		var key: String = ck.call(e[0], tr.x, tr.y)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(_xf(tr.x, tr.y, e[1] * tr.s, -1, .1))
	for rk in world.rocks:
		var nm: String = ["rock_single_A", "rock_single_B", "rock_single_C", "rock_single_D", "rock_single_E"][int(rk.v * 5) % 5]
		var key: String = ck.call(nm, rk.x, rk.y)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(_xf(rk.x, rk.y, 4.5 * rk.s, -1, .05))
	var i = 0
	for d in world.deco:
		i += 1
		if i % 3 != 0:
			continue
		var set_: Array = DECO_SET[d.t]
		var e: Array = set_[int(d.v * set_.size()) % set_.size()]
		var key: String = ck.call(e[0], d.x, d.y)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(_xf(d.x, d.y, e[1] * (.7 + d.k * .6)))
	# kenar dağları
	var mts = ["mountain_A_grass_trees", "mountain_B_grass", "mountain_C"]
	var pos = 0.0
	while pos < DB.W:
		for side in 4:
			var off = randf_range(30, 180)
			var x: float = pos if side < 2 else (off if side == 2 else DB.W - off)
			var y: float = (off if side == 0 else DB.W - off) if side < 2 else pos
			var nm: String = mts[randi() % 3]
			if not groups.has(nm):
				groups[nm] = []
			groups[nm].append(_xf(x, y, randf_range(9, 14), -1, 1.0))
		pos += 260
	for nm in groups:
		_mm(nm, groups[nm])
	randomize()

func _place(name: String, x: float, y: float, s: float, rot := 0.0, parent: Node3D = null) -> Node3D:
	var n = Models.prop(name)
	n.position = p3(x, y)
	n.rotation.y = rot
	n.scale = Vector3.ONE * s
	(parent if parent else scenery).add_child(n)
	return n

func _build_town() -> void:
	var CX = DB.CX
	var CY = DB.CY
	var pieces := []
	for h in world.houses:
		pieces.append_array(_house_pieces(h))
	# taş sur
	for p in world.pali:
		var th: float = PI / 2 - p.a
		var o: Vector3 = p3(p.x, p.y, -.05)
		pieces.append(["Wall_UnevenBrick_Straight", Transform3D(Basis(Vector3.UP, th), o)])
	# kapı ayakları
	for g in World.ROADS:
		for sd in [-1, 1]:
			var a: float = g + sd * .19
			var o: Vector3 = p3(CX + cos(a) * DB.TOWN_R, CY + sin(a) * DB.TOWN_R)
			pieces.append(["Corner_Exterior_Brick", Transform3D(Basis(Vector3.UP, PI / 2 - a).scaled(Vector3(1.8, 1.35, 1.8)), o)])
	_merged(pieces, scenery)
	_place("building_well_blue", CX + 60, CY + 70, 3.0, 0)
	_place("building_market_red", CX - 30, CY + 258, 2.4, PI)
	_place("tent", CX + 95, CY + 220, 3.2, -0.6)
	_place("tent", CX - 140, CY + 205, 3.2, 0.5)
	_place("building_windmill_red", CX + 700, CY - 430, 4.2, 0.8)
	_place("Prop_Wagon", CX + 150, CY - 120, 1.0, 1.1)
	for p in [[-150, 70, "barrel"], [-160, 52, "barrel"], [-110, 70, "weaponrack"], [150, 70, "Prop_Crate"], [165, 52, "crate_A_small"], [110, 72, "sack"],
		[-60, 230, "crate_A_big"], [40, 240, "barrel"], [-90, -150, "weaponrack"], [-45, -150, "barrel"], [70, 115, "bucket_water"], [-20, 160, "wheelbarrow"]]:
		_place(p[2], CX + p[0], CY + p[1], 1.0 if String(p[2]).begins_with("Prop_") else 4.0, randf() * TAU)
	_place("anvil", CX - 165, CY + 20, 4.0, .3)
	for t in world.torches:
		_place("lantern_standing", t.x, t.y, .9, 0)
		var l = OmniLight3D.new()
		l.light_color = Color("#ffb85a")
		l.omni_range = 8
		l.light_energy = 0
		l.position = p3(t.x, t.y, 1.0)
		scenery.add_child(l)
		torch_lights.append(l)
	# sancak direği
	var pole = Node3D.new()
	pole.position = p3(world.pole.x, world.pole.y)
	scenery.add_child(pole)
	var c = CylinderMesh.new()
	c.top_radius = .07
	c.bottom_radius = .1
	c.height = 6
	pole.add_child(Models.mesh_node(c, Models.flat(Color("#6a4a2a")), Vector3(0, 3, 0)))
	var cl = PlaneMesh.new()
	cl.size = Vector2(2.2, 1.4)
	cl.subdivide_width = 8
	cl.orientation = PlaneMesh.FACE_Z
	pole_cloth = Models.mesh_node(cl, Models.flat(Color("#ff7a3d")), Vector3(1.15, 5.2, 0))
	var cm: StandardMaterial3D = pole_cloth.material_override.duplicate()
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pole_cloth.material_override = cm
	pole.add_child(pole_cloth)
	# köylüler
	for n in world.npcs:
		var ch = Models.make_char("npc_" + n.id)
		ch.position = p3(n.x, n.y)
		ch.rotation.y = 0
		actors_add_npc(ch, n)

## Bir evi modüler parçalardan kurar: [[parça adı, Transform3D], ...]
func _house_pieces(h: Dictionary) -> Array:
	var out := []
	var W: int = h.W
	var D: int = h.D
	var FL: int = h.fl
	var th: float = PI / 2 - h.fa
	var base: Transform3D = Transform3D(Basis(Vector3.UP, th), p3(h.x, h.y, -.05))
	var v: int = h.v
	var add := func(nm: String, x: float, y: float, z: float, r: float) -> void:
		out.append([nm, base * Transform3D(Basis(Vector3.UP, r), Vector3(x, y, z))])
	for f in FL:
		var y0: float = f * 3.0
		var ground: bool = f == 0
		var sides := [[0.0, W, D, true], [PI, W, D, false], [-PI / 2, D, W, false], [PI / 2, D, W, false]]
		for sd in sides:
			var rot: float = sd[0]
			var n: int = sd[1]
			var off: float = sd[2]
			var front: bool = sd[3]
			for i in n:
				var t: float = -n + 1 + 2 * i
				var nm: String
				var win := ""
				if ground:
					if front and i == n / 2:
						nm = "Wall_UnevenBrick_Door_Round"
					elif (i + v) % 2 == 0:
						nm = "Wall_UnevenBrick_Window_Wide_Round"
						win = "Window_Wide_Round1"
					else:
						nm = "Wall_UnevenBrick_Straight"
				else:
					if (i + v + f) % 3 == 0:
						nm = "Wall_Plaster_WoodGrid"
					elif (i + v) % 2 == 0:
						nm = "Wall_Plaster_Window_Wide_Flat"
						win = "Window_Wide_Flat1"
					else:
						nm = "Wall_Plaster_Window_Wide_Round"
						win = "Window_Wide_Round1"
				# yerel çerçevede kenar konumu
				var lx: float = t * cos(rot) + off * sin(rot)
				var lz: float = -t * sin(rot) + off * cos(rot)
				add.call(nm, lx, y0, lz, rot)
				if win != "":
					add.call(win, lx, y0, lz, rot)
					if (i + v) % 3 == 1:
						add.call("WindowShutters_Wide_Round_Open" if "Round" in win else "WindowShutters_Wide_Flat_Open", lx, y0, lz, rot)
				if nm.ends_with("Door_Round"):
					add.call("Door_1_Round", lx - .53 * cos(rot), y0, lz + .53 * sin(rot) - .1 * cos(rot), rot)
				if not ground:
					add.call("Wall_BottomCover", lx, y0, lz, rot)
		for cx in [-W, W]:
			for cz in [-D, D]:
				add.call("Corner_Exterior_Wood", cx, y0, cz, 0.0)
	var top: float = FL * 3.0
	add.call("Roof_RoundTiles_%dx%d" % [W * 2, D * 2], 0, top, 0, 0.0)
	add.call("Roof_Front_Brick%d" % (W * 2), 0, top, D, 0.0)
	add.call("Roof_Front_Brick%d" % (W * 2), 0, top, -D, PI)
	add.call("Prop_Chimney", W - 1.2, top + .6, -D + 1.4, 0.0)
	if v % 2 == 0:
		add.call("Prop_Vine2", -W + .8, top - .1, D + .12, 0.0)
	return out

## Parçaları malzemeye göre tek mesh'te birleştirir (az çizim çağrısı = hızlı).
func _merged(pieces: Array, parent: Node3D) -> MeshInstance3D:
	var sts := {}
	for e in pieces:
		for mm in Models.prop_meshes(e[0]):
			var mesh: Mesh = mm[0]
			if mesh == null:
				continue
			for si in mesh.get_surface_count():
				var mat: Material = mesh.surface_get_material(si)
				var key = mat.get_instance_id() if mat else 0
				if not sts.has(key):
					var st := SurfaceTool.new()
					st.set_material(mat)
					sts[key] = st
				sts[key].append_from(mesh, si, e[1] * mm[1])
	var am := ArrayMesh.new()
	for k in sts:
		sts[k].commit(am)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	parent.add_child(mi)
	return mi

func actors_add_npc(ch: Node3D, n: Dictionary) -> void:
	scenery.add_child(ch)
	npc_nodes.append({"node": ch, "n": n})

func _build_extras() -> void:
	# cevher damarları
	for v in world.veins:
		var n = Node3D.new()
		n.position = p3(v.x, v.y)
		scenery.add_child(n)
		var rk = Models.prop("rock_single_C")
		rk.scale = Vector3.ONE * 6.5
		rk.rotation.y = randf() * TAU
		n.add_child(rk)
		var col = Color("#9fb3c8") if v.k == "demir" else (Color("#eef4ff") if v.k == "gumus" else Color("#ffd34d"))
		var cr = Node3D.new()
		n.add_child(cr)
		for i in 4:
			var g = Models.make_gem(col, randf_range(.16, .26))
			g.position = Vector3(randf_range(-.6, .6), .9 + randf() * .3, randf_range(-.6, .6))
			g.rotation = Vector3(randf_range(-.5, .5), randf() * TAU, randf_range(-.5, .5))
			cr.add_child(g)
		vein_nodes[v.id] = cr
	# savaş meydanı
	war_node = Node3D.new()
	war_node.position = p3(world.warp.x, world.warp.y)
	scenery.add_child(war_node)
	var c = CylinderMesh.new()
	c.top_radius = .08
	c.bottom_radius = .12
	c.height = 7
	war_node.add_child(Models.mesh_node(c, Models.flat(Color("#5a3a22")), Vector3(0, 3.5, 0)))
	var fl = Models.prop("flag_red")
	fl.scale = Vector3.ONE * 9
	fl.position = Vector3(0, 4.2, 0)
	war_node.add_child(fl)
	for i in 18:
		var a = i * TAU / 18.0
		if i % 6 == 0:
			continue
		var f = Models.prop("fence_wood_straight")
		f.position = Vector3(cos(a) * 165 * K, 0, sin(a) * 165 * K)
		f.rotation.y = -a
		f.scale = Vector3(3, 2.6, 2.1)
		war_node.add_child(f)
	var q = PlaneMesh.new()
	q.size = Vector2(2, 2)
	war_ring = ShaderMaterial.new()
	war_ring.shader = load("res://src/view/shaders/ring.gdshader")
	war_ring.set_shader_parameter("col", Color("#ffb35c"))
	war_ring.set_shader_parameter("inner", .9)
	var rg = Models.mesh_node(q, war_ring, Vector3(0, .1, 0))
	rg.scale = Vector3.ONE * 140 * K
	rg.scale.y = 1
	war_node.add_child(rg)
	for p in [[-120, -60, "tent"], [130, 40, "tent"], [-80, 110, "target"], [90, -110, "crate_A_big"]]:
		var t = Models.prop(p[2])
		t.position = Vector3(p[0] * K, 0, p[1] * K)
		t.scale = Vector3.ONE * 3.5
		war_node.add_child(t)
	# olta şamandırası
	var b = SphereMesh.new()
	b.radius = .14
	b.height = .28
	bobber = Models.mesh_node(b, Models.flat(Color("#ff4a3a"), .4))
	bobber.visible = false
	add_child(bobber)
	# zindan kapısı
	portal_node = Node3D.new()
	var pc = CylinderMesh.new()
	pc.top_radius = 1.6
	pc.bottom_radius = 1.6
	pc.height = 4
	pc.cap_top = false
	pc.cap_bottom = false
	var pm = ShaderMaterial.new()
	pm.shader = load("res://src/view/shaders/glow.gdshader")
	pm.set_shader_parameter("col", Color("#b48cff"))
	pm.set_shader_parameter("alpha", .45)
	portal_node.add_child(Models.mesh_node(pc, pm, Vector3(0, 2, 0)))
	var pr = TorusMesh.new()
	pr.inner_radius = 1.5
	pr.outer_radius = 1.8
	portal_node.add_child(Models.mesh_node(pr, Models.flat(Color("#d6a6ff"), 3.0, true), Vector3(0, .1, 0)))
	portal_node.visible = false
	add_child(portal_node)

func _build_dungeon() -> void:
	if dungeon != null:
		dungeon.visible = true
		return
	dungeon = Node3D.new()
	add_child(dungeon)
	var G: Dictionary = world.dg
	var h: float = G.h
	var x0: float = G.x - h
	var y0: float = G.y - h
	var tile = 4.0 / K
	var n = int(ceil(2 * h / tile))
	for j in n:
		for i in n:
			var nm = "floor_tile_large_rocks" if (i * 7 + j * 3) % 11 == 0 else "floor_tile_large"
			_place(nm, x0 + (i + .5) * tile, y0 + (j + .5) * tile, 1.0, 0, dungeon)
	for i in n:
		for side in 4:
			var t: float = (i + .5) * tile
			var walls = ["wall", "wall", "wall_arched", "wall_cracked"]
			var nm: String = walls[(i + side) % 4]
			match side:
				0: _place(nm, x0 + t, y0, 1.0, 0, dungeon)
				1:
					if i % 3 == 1:
						_place("column", x0 + t, y0 + 2 * h + 20, 1.3, 0, dungeon)
				2: _place(nm, x0, y0 + t, 1.0, PI / 2, dungeon)
				3: _place(nm, x0 + 2 * h, y0 + t, 1.0, -PI / 2, dungeon)
	for c in [[0, 0], [1, 0]]:
		_place("wall_corner", x0 + c[0] * 2 * h, y0 + c[1] * 2 * h, 1.0, 0, dungeon)
	for p in [[-260, -260], [260, -260], [-260, 260], [260, 260]]:
		_place("pillar_decorated", G.x + p[0], G.y + p[1], 1.0, 0, dungeon)
	for i in 8:
		var a = i * TAU / 8.0 + .4
		var x: float = G.x + cos(a) * (h - 30)
		var y: float = G.y + sin(a) * (h - 30)
		var t = _place("torch_mounted", x, y, 1.0, PI / 2 - a + PI, dungeon)
		t.position.y = 2.2
		var l = OmniLight3D.new()
		l.light_color = Color("#ffa04a")
		l.omni_range = 11
		l.light_energy = 1.6
		l.position = p3(G.x + cos(a) * (h - 70), G.y + sin(a) * (h - 70), 2.6)
		l.position.y = 2.6
		dungeon.add_child(l)
	_place("banner_patternA_red", G.x - 90, y0 + 30, 1.0, 0, dungeon).position.y = 1.0
	_place("banner_patternB_white", G.x + 90, y0 + 30, 1.0, 0, dungeon).position.y = 1.0
	for p in [[-360, 300, "barrel_large", .8], [-330, 350, "box_stacked", .6], [350, 330, "rubble_large", .5], [360, -330, "coin_stack_large", .9],
		[-350, -340, "candle_triple", 1.2], [330, -360, "sword_shield", 1.0], [-200, 0, "column", 1.4], [200, 0, "column", 1.4]]:
		_place(p[2], G.x + p[0], G.y + p[1], p[3], randf() * TAU, dungeon)

# ---------- eşitleme ----------
func _node_for(id, make: Callable) -> Node3D:
	if nodes.has(id):
		return nodes[id].node
	var n: Node3D = make.call()
	actors.add_child(n)
	nodes[id] = {"node": n, "seen": true, "swing": 0.0, "kind": ""}
	return n

func _face(n: Node3D, a: float, dt: float, k := 14.0) -> void:
	var target = PI / 2 - a
	n.rotation.y = lerp_angle(n.rotation.y, target, minf(1, dt * k))

func _flash(n: Node3D, on: bool) -> void:
	if n.get_meta("flash", false) == on:
		return
	n.set_meta("flash", on)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = flash_mat if on else null

func _anim(n: Node3D, e: Dictionary, rec: Dictionary, run_sp := 200.0) -> void:
	var sw: float = e.get("swing", 0.0)
	if sw > rec.swing + .01 and sw > .2:
		if n.has_meta("fox"):
			n.get_meta("anim").play("Run", .05)
		else:
			Models.play_once(n, n.get_meta("atk", "1H_Melee_Attack_Slice_Diagonal"), 1.4)
	rec.swing = sw
	var ap: AnimationPlayer = n.get_meta("anim")
	var busy: bool = not n.has_meta("fox") and ap.is_playing() and not (ap.current_animation in ["Idle", "Walking_A", "Running_A", "Sit_Chair_Idle"]) and ap.current_animation_position < ap.current_animation_length - .05
	if busy:
		return
	if e.get("moving", 0):
		Models.play(n, "run" if run_sp > 160 else "walk", clampf(run_sp / 180.0, .7, 1.6))
	else:
		Models.play(n, "idle")

func on_event(kind: String, d: Dictionary) -> void:
	match kind:
		"burst":
			fx.burst(d, low)
		"fx":
			fx.spawn(d)
		"shake":
			shake_t = maxf(shake_t, d.v)
		"die":
			if nodes.has(d.id):
				var rec: Dictionary = nodes[d.id]
				nodes.erase(d.id)
				var n: Node3D = rec.node
				_flash(n, false)
				if n.has_meta("anim") and not n.has_meta("fox"):
					Models.play_once(n, "Death_A", 1.3)
				dying.append({"node": n, "t": 1.2})
		"hit":
			if nodes.has(d.id):
				var n: Node3D = nodes[d.id].node
				var now := Time.get_ticks_msec()
				if n.has_meta("anim") and not n.has_meta("fox") and now - int(_hit_cd.get(d.id, 0)) > 700:
					var ap: AnimationPlayer = n.get_meta("anim")
					if ap.current_animation in ["Idle", "Walking_A", "Running_A", ""]:
						_hit_cd[d.id] = now
						Models.play_once(n, "Hit_A", 1.4)
		"phit":
			if player_node and sim.P != null and not sim.P.mount and sim.P.swing <= 0:
				var ap: AnimationPlayer = player_node.get_meta("anim")
				if ap.current_animation in ["Idle", "Walking_A", "Running_A", ""]:
					Models.play_once(player_node, "Hit_A", 1.5)
		"stone_break":
			if nodes.has(d.id):
				nodes[d.id].node.queue_free()
				nodes.erase(d.id)
		"dungeon":
			if d.on:
				_build_dungeon()
			elif dungeon:
				dungeon.visible = false

func _char_for_mob(m: Dictionary) -> Node3D:
	if m.type == "ejder":
		var d = Models.make_dragon()
		return d
	if m.type == "asker":
		var cid: String = DB.CLASSES[m.cls].id
		return Models.make_char(cid, {"cape": DB.BANNERS[m.ban].col, "tint": "#d8d0c8"})
	return Models.make_char(m.type)

func _player_sig() -> String:
	var P = sim.P
	var e: Dictionary = P.eq
	return "%d|%d|%s|%s|%d" % [P.cls, P.ban, str(e.get("kas") != null), str(e.zir.r if e.get("zir") != null else -1), 1 if P.w >= 7 else 0]

func _make_remote(o: Dictionary) -> Node3D:
	var c: Dictionary = DB.CLASSES[o.cls]
	var b: Dictionary = DB.BANNERS[o.ban]
	var lk: PackedStringArray = str(o.look).split("|")
	var show: Array = Models.GM[c.id].show.duplicate()
	if c.id == "akinci" and lk.size() > 0 and lk[0] == "1":
		show.append("Knight_Helmet")
	var opt := {"show": show, "cape": b.col}
	if lk.size() > 1 and int(lk[1]) >= 2:
		opt["armor"] = ["#ffffff", "#bcd4ff", "#e0c8ff", "#ffd8a8"][clampi(int(lk[1]), 0, 3)]
	if lk.size() > 2 and lk[2] == "1":
		opt["wglow"] = b.col
	return Models.make_char(c.id, opt)

func _make_player() -> Node3D:
	var P = sim.P
	var c: Dictionary = DB.CLASSES[P.cls]
	var b: Dictionary = DB.BANNERS[P.ban]
	var e: Dictionary = P.eq
	var show: Array = Models.GM[c.id].show.duplicate()
	if c.id == "akinci" and e.get("kas") != null:
		show.append("Knight_Helmet")
	var o = {"show": show, "cape": b.col}
	if e.get("zir") != null and e.zir.r >= 2:
		o["armor"] = ["#ffffff", "#bcd4ff", "#e0c8ff", "#ffd8a8"][e.zir.r]
	if P.w >= 7:
		o["wglow"] = b.col
	return Models.make_char(c.id, o)

func sync(dt: float) -> void:
	labels.clear()
	for k in nodes:
		nodes[k].seen = false
	var P = sim.P
	var live: bool = sim.started and P != null
	var in_dg: bool = sim.dg != null
	if in_dg != _last_dg:
		_last_dg = in_dg
		scenery.visible = not in_dg
	# oyuncu
	if live:
		var sig = _player_sig()
		if sig != player_sig or player_node == null:
			if player_node:
				player_node.queue_free()
			player_node = _make_player()
			actors.add_child(player_node)
			player_sig = sig
		player_node.visible = true
		var pos = p3(P.x, P.y)
		var inner: Node3D = player_node.get_meta("inner")
		if P.mount:
			if mount_node == null:
				mount_node = Models.make_char("mount")
				actors.add_child(mount_node)
			mount_node.visible = true
			mount_node.position = pos
			_face(mount_node, P.face, dt)
			Models.play(mount_node, "run" if P.moving else "idle", 1.4)
			inner.position.y = .75
			var apm: AnimationPlayer = player_node.get_meta("anim")
			if P.fa != "" and sim.t - P.faS < .05:
				Models.play_once(player_node, P.fa, 1.3)
				P.fa = ""
			elif apm.current_animation == "" or apm.current_animation in ["Idle", "Walking_A", "Running_A", "Sit_Chair_Idle"] or not apm.is_playing():
				Models.play(player_node, "Sit_Chair_Idle")
		else:
			if mount_node:
				mount_node.visible = false
			inner.position.y = 0
		player_node.position = pos
		_face(player_node, P.face, dt, 18)
		if P.dead > 0:
			if player_node.get_meta("anim").current_animation != "Death_A":
				Models.play_once(player_node, "Death_A")
		elif not P.mount:
			var rec = {"swing": player_node.get_meta("sw", 0.0)}
			if P.fa != "" and sim.t - P.faS < .05:
				Models.play_once(player_node, P.fa, 1.3)
				P.fa = ""
				rec.swing = P.swing
			var spd: float = P.st.spd
			_anim(player_node, P, rec, spd)
			player_node.set_meta("sw", rec.swing)
		_flash(player_node, P.hurt > 0)
		player_node.get_meta("inner").visible = not (P.ivt > 0 and P.dead <= 0 and fmod(sim.t, .2) < .1 and P.ivt < 1.9)
		player_node.visible = not fp_on()
		if mount_node:
			mount_node.visible = P.mount and not fp_on()
	elif player_node:
		player_node.visible = false
		if mount_node:
			mount_node.visible = false
	# evcil tilki
	if sim.pet != null:
		if pet_node == null:
			pet_node = Models.make_char("fox")
			actors.add_child(pet_node)
		pet_node.visible = not (fp_on() and U.dist(sim.pet, sim.P) < 60)
		pet_node.position = p3(sim.pet.x, sim.pet.y)
		_face(pet_node, sim.pet.face, dt)
		Models.play(pet_node, "run" if sim.pet.moving else "idle")
	elif pet_node:
		pet_node.visible = false
	# canavarlar
	for m in sim.mobs:
		if m.dead:
			continue
		var n = _node_for(m.id, func(): return _char_for_mob(m))
		var rec: Dictionary = nodes[m.id]
		rec.seen = true
		n.position = p3(m.x, m.y)
		if P != null:
			n.visible = U.dist(m, P) < far_vis * 26.0 + 200
		_face(n, m.face, dt, 10)
		if m.type == "ejder":
			var root: Node3D = n.get_node("root")
			var fl = sin(sim.t * 6) * .5
			root.get_node("wingL").rotation.x = fl
			root.get_node("wingR").rotation.x = -fl
			root.get_node("tail").rotation.y = sin(sim.t * 2) * .3
			root.position.y = .3 + sin(sim.t * 3) * .15
			n.rotation.y = lerp_angle(n.rotation.y, -m.face, minf(1, dt * 8))
		else:
			_anim(n, m, rec, m.spd * (2.0 if m.charge != null else 1.0))
		_flash(n, m.hit > 0)
		if P != null and U.dist(m, P) < 900:
			var b: Dictionary = DB.MOBS[m.type]
			var col = _lv_col(m.lv)
			labels.append({"p": n.position + Vector3(0, (3.2 if not m.boss else 5.2) * (b.r / 18.0 if m.type in ["ayi", "kordev", "karabas", "golgekam", "kuleb"] else 1.0), 0),
				"t": m.name + " Lv." + str(m.lv), "c": col, "hp": float(m.hp) / m.maxHp, "boss": m.boss, "raid": m.raid})
		_telegraph(m)
	# taşlar
	for s in sim.stones:
		var n = _node_for(s.id, func(): return Models.make_stone())
		nodes[s.id].seen = true
		var lift: float = s.fall * 26.0 if s.fall > 0 else 0.0
		n.position = p3(s.x, s.y, lift)
		var body: MeshInstance3D = n.get_node("body")
		var sm: ShaderMaterial = body.material_override
		sm.set_shader_parameter("hit", .6 if s.hit > 0 else 0.0)
		var warn: float = 1.0 - clampf(s.pulse, 0, 1.5) / 1.5 if s.hp < s.maxHp else 0.0
		sm.set_shader_parameter("pulse", warn)
		n.get_node("ring").scale = Vector3.ONE * (1.0 + warn * .4 + sin(sim.t * 3) * .05)
		n.rotation.y += dt * .2
		if P != null and U.dist(s, P) < 900 and s.fall <= 0:
			labels.append({"p": n.position + Vector3(0, 5.2, 0), "t": "Mühür Taşı Lv." + str(s.lv), "c": "#d6a6ff", "hp": float(s.hp) / s.maxHp})
	# ganimet
	for d in sim.drops:
		var n = _node_for(d.id, func(): return _drop_node(d))
		nodes[d.id].seen = true
		n.position = p3(d.x, d.y, .25 + d.z * K)
		n.rotation.y += dt * 3
	# mermiler
	for p in sim.proj:
		var n = _node_for(p.id, func(): return _proj_node(p))
		nodes[p.id].seen = true
		var h: float = p.get("h", 30.0) * K
		if p.k == "flask":
			h = p.h * K
		n.position = p3(p.x, p.y, h)
		if p.k != "flask":
			n.rotation.y = PI / 2 - atan2(p.vy, p.vx)
		else:
			n.rotation.x += dt * 12
	# sandıklar
	for c in sim.chests:
		var n = _node_for(c.id, func():
			var ch = Models.prop("chest")
			ch.scale = Vector3.ONE * .9
			return ch)
		nodes[c.id].seen = true
		n.position = p3(c.x, c.y)
		if P != null and U.dist(c, P) < 900:
			labels.append({"p": n.position + Vector3(0, 2.0, 0), "t": "Hazine Sandığı", "c": "#f2c94c"})
	if sim.dg != null and sim.dg.chest != null:
		var n = _node_for("dgchest", func():
			var ch = Models.prop("chest_gold")
			ch.scale = Vector3.ONE * 1.2
			return ch)
		nodes["dgchest"].seen = true
		n.position = p3(sim.dg.chest.x, sim.dg.chest.y)
		labels.append({"p": n.position + Vector3(0, 2.4, 0), "t": "Altın Sandık", "c": "#f2c94c"})
	# paralı askerler
	for m in sim.mercs:
		var n = _node_for(m.id, func():
			var b: Dictionary = DB.BANNERS[P.ban]
			return Models.make_char(DB.CLASSES[m.d.cls].id, {"cape": b.col, "tint": "#f0e0c8"}))
		var rec: Dictionary = nodes[m.id]
		rec.seen = true
		n.position = p3(m.x, m.y)
		n.visible = not (fp_on() and U.dist(m, P) < 70)
		_face(n, m.face, dt)
		_anim(n, m, rec, 240)
		labels.append({"p": n.position + Vector3(0, 3.2, 0), "t": m.d.n + " · " + str(ceili(m.t / 60.0)) + " dk", "c": "#bfe6ff"})
	# diğer oyuncular (çok oyunculu)
	if net != null and live:
		for id in net.others:
			var o: Dictionary = net.others[id]
			var key: String = "net%d" % id
			var sig: String = "%d|%d|%s" % [o.cls, o.ban, o.look]
			if nodes.has(key) and nodes[key].get("sig", "") != sig:
				nodes[key].node.queue_free()
				nodes.erase(key)
			var n = _node_for(key, func(): return _make_remote(o))
			var rec: Dictionary = nodes[key]
			rec["sig"] = sig
			rec.seen = true
			var vis: bool = (o.dg == 1) == in_dg and (in_dg or U.dist(o, P) < far_vis * 26.0 + 200)
			n.visible = vis
			n.position = p3(o.x, o.y)
			n.rotation.y = PI / 2 - o.f
			var inner2: Node3D = n.get_meta("inner")
			if o.mnt:
				var mk: String = "netm%d" % id
				var mn = _node_for(mk, func(): return Models.make_char("mount"))
				nodes[mk].seen = true
				mn.visible = vis
				mn.position = n.position
				mn.rotation.y = n.rotation.y
				Models.play(mn, "run" if o.mv else "idle", 1.4)
				inner2.position.y = .75
			else:
				inner2.position.y = 0
			if net.act_recent(o) and o.act != "":
				Models.play_once(n, o.act, 1.3)
			else:
				var ap2: AnimationPlayer = n.get_meta("anim")
				var busy2: bool = ap2.is_playing() and not (ap2.current_animation in ["Idle", "Walking_A", "Running_A", "Sit_Chair_Idle"]) and ap2.current_animation_position < ap2.current_animation_length - .05
				if not busy2:
					if o.mnt:
						Models.play(n, "Sit_Chair_Idle")
					else:
						Models.play(n, "run" if o.mv else "idle")
			if vis:
				labels.append({"p": n.position + Vector3(0, 3.3 + (.75 if o.mnt else 0.0), 0), "t": o.name + " Lv." + str(o.lv), "c": DB.BANNERS[o.ban].col, "hp": o.hp / o.mhp, "npc": true})
	# temizlik
	var gone := []
	for k in nodes:
		if not nodes[k].seen:
			gone.append(k)
	for k in gone:
		nodes[k].node.queue_free()
		nodes.erase(k)
	var still = []
	for d in dying:
		d.t -= dt
		if d.t <= 0:
			d.node.queue_free()
		else:
			if d.node.has_meta("fox") or not d.node.has_meta("anim"):
				d.node.scale = Vector3.ONE * maxf(.01, d.t / 1.2)
			still.append(d)
	dying = still
	# köylüler
	for e in npc_nodes:
		var n: Node3D = e.node
		n.visible = not in_dg
		if live and U.dist(e.n, P) < 260:
			_face(n, atan2(P.y - e.n.y, P.x - e.n.x), dt, 4)
		if live and U.dist(e.n, P) < 700:
			labels.append({"p": n.position + Vector3(0, 3.3, 0), "t": e.n.name, "c": "#ffe9a8", "npc": true})
	# damarlar
	for v in world.veins:
		vein_nodes[v.id].visible = v.cd <= 0
		if live and v.cd <= 0 and U.dist(v, P) < 260:
			labels.append({"p": p3(v.x, v.y, 2.2), "t": DB.MATS[v.k][0], "c": DB.MATS[v.k][1]})
	# savaş meydanı
	if sim.war != null:
		war_ring.set_shader_parameter("col", Color(DB.BANNERS[P.ban].col) if sim.war.cap > 0 else Color("#ffb35c"))
		war_ring.set_shader_parameter("alpha", .5 + .5 * sin(sim.t * 4))
		if live and U.dist(world.warp, P) < 1200:
			labels.append({"p": war_node.position + Vector3(0, 8, 0), "t": "Savaş Meydanı · bayrak %" + str(int(sim.war.cap)), "c": "#ffb35c"})
	else:
		war_ring.set_shader_parameter("alpha", .25)
	# olta
	bobber.visible = sim.fish != null
	if sim.fish != null:
		bobber.position = p3(sim.fish.bx, sim.fish.by, .2 + (sin(sim.t * 18) * .08 if sim.fish.ph == "bite" else sin(sim.t * 2) * .03))
	# zindan kapısı
	var pt = null
	if sim.dg != null:
		pt = sim.dg.portal if sim.dg.portal != null else sim.dg.exit
	portal_node.visible = pt != null
	if pt != null:
		portal_node.position = p3(pt.x, pt.y)
		portal_node.rotation.y += dt * 2
		labels.append({"p": portal_node.position + Vector3(0, 4.4, 0), "t": "Kapı" if sim.dg.portal != null else "Çıkış", "c": "#d6a6ff"})
	# bayrak dalgası
	if live:
		var cm: StandardMaterial3D = pole_cloth.material_override
		cm.albedo_color = Color(DB.BANNERS[P.ban].col)
	pole_cloth.rotation.y = sin(sim.t * 2.2) * .25
	fx.process(dt, Vector3.ZERO)
	_update_grass()
	_update_light()
	_update_cam(dt)

func _lv_col(lv: int) -> String:
	if sim.P == null:
		return "#ffffff"
	var d: int = lv - sim.P.lv
	return "#9a96a0" if d <= -6 else ("#ffffff" if d <= 2 else ("#ffb35c" if d <= 5 else "#ff5a4a"))

func _telegraph(m: Dictionary) -> void:
	if not m.boss:
		return
	var key = m.id
	if not tele.has(key):
		var q = PlaneMesh.new()
		q.size = Vector2(1, 1)
		var strip = Models.mesh_node(q, Models.flat(Color(1, .2, .15, .45), 0.0, true))
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(strip)
		var rq = PlaneMesh.new()
		rq.size = Vector2(2, 2)
		var rm = ShaderMaterial.new()
		rm.shader = load("res://src/view/shaders/ring.gdshader")
		rm.set_shader_parameter("col", Color("#c07bff"))
		rm.set_shader_parameter("inner", .86)
		var ring = Models.mesh_node(rq, rm)
		add_child(ring)
		tele[key] = {"strip": strip, "ring": ring, "mat": rm}
	var tl: Dictionary = tele[key]
	var P = sim.P
	tl.strip.visible = m.charge != null and m.charge.pre > 0 and P != null
	if tl.strip.visible:
		var a = atan2(P.y - m.y, P.x - m.x)
		var L = 520.0
		var mid = p3(m.x + cos(a) * L / 2, m.y + sin(a) * L / 2, .15)
		tl.strip.position = mid
		tl.strip.rotation.y = -a
		tl.strip.scale = Vector3(L * K, 1, m.r * 2 * K)
	var ring_on: bool = m.swv != null or m.blink != null
	tl.ring.visible = ring_on
	if m.swv != null:
		tl.ring.position = p3(m.x, m.y, .12)
		var f: float = 1.0 - m.swv.t / .9
		tl.ring.scale = Vector3(195 * K * (.3 + .7 * f), 1, 195 * K * (.3 + .7 * f))
		tl.mat.set_shader_parameter("alpha", .5 + .5 * f)
	elif m.blink != null:
		tl.ring.position = p3(m.blink.x, m.blink.y, .12)
		tl.ring.scale = Vector3(140 * K, 1, 140 * K)
		tl.mat.set_shader_parameter("alpha", .8)

func clear_tele() -> void:
	for k in tele.keys():
		var alive = false
		for m in sim.mobs:
			if m.id == k:
				alive = true
		if not alive:
			tele[k].strip.queue_free()
			tele[k].ring.queue_free()
			tele.erase(k)

func _drop_node(d: Dictionary) -> Node3D:
	match d.type:
		"gold":
			var n = Node3D.new()
			n.add_child(Models.make_coin())
			return n
		"item":
			return Models.make_bag(Color(DB.RAR[d.v.r].c))
		"hp":
			return Models.make_bottle(Color("#ff4a4a"))
		"mp":
			return Models.make_bottle(Color("#4a7aff"))
		"mat":
			var n = Node3D.new()
			n.add_child(Models.make_gem(Color(DB.MATS[d.v][1]), .2))
			return n
	var n = Node3D.new()
	n.add_child(Models.make_gem(Color("#d6a6ff"), .26))
	return n

func _proj_node(p: Dictionary) -> Node3D:
	var n = Node3D.new()
	match p.k:
		"arrow", "earrow":
			var b = BoxMesh.new()
			b.size = Vector3(.05, .05, .9)
			var col = Color("#d8c8a8") if p.k == "arrow" else Color(p.get("col", "#d0d6de") if p.get("col", "") != "" else "#d0d6de")
			n.add_child(Models.mesh_node(b, Models.flat(col, .5)))
		"orb":
			var s := SphereMesh.new()
			s.radius = .34 if p.get("big", false) else .22
			s.height = s.radius * 2
			n.add_child(Models.mesh_node(s, Models.flat(Color("#9fd0ff"), 2.5, true)))
		"flask":
			n.add_child(Models.make_bottle(Color("#ff8a2a")))
		"fire":
			var s = SphereMesh.new()
			s.radius = .32
			s.height = .64
			n.add_child(Models.mesh_node(s, Models.flat(Color("#ff7a2a"), 3.0, true)))
		"shade":
			var s = SphereMesh.new()
			s.radius = .3
			s.height = .6
			n.add_child(Models.mesh_node(s, Models.flat(Color("#9a5cff"), 2.5, true)))
	return n

func _update_light() -> void:
	var L = sim.light()
	if sim.dg != null:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("#0e0b16")
		env.fog_light_color = env.background_color
		env.ambient_light_energy = .45
		sun.light_energy = .25
		for l in torch_lights:
			l.light_energy = 0
		return
	var sky := SKY_N.lerp(SKY_D, L)
	env.background_color = sky
	env.background_mode = Environment.BG_SKY
	sky_mat.sky_top_color = Color("#0a1028").lerp(Color("#3d7cc9"), L)
	sky_mat.sky_horizon_color = Color("#1c2440").lerp(Color("#b9d8ec"), L)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = Color("#0a0c14").lerp(Color("#3a4a3a"), L)
	env.fog_light_color = sky_mat.sky_horizon_color
	env.ambient_light_energy = .32 + .3 * L
	env.ambient_light_color = Color("#6a78b0").lerp(Color("#c8d4e8"), L)
	sun.light_energy = .25 + .8 * L
	sun.light_color = Color(.6 + .4 * L, .7 + .25 * L, 1.0 - .15 * L)
	for l in torch_lights:
		l.light_energy = (1.0 - L) * 2.2
	ground_mat.set_shader_parameter("night", 1.0 - L)

func _update_cam(dt: float) -> void:
	var vp = get_viewport().get_visible_rect().size
	var asp: float = vp.x / maxf(vp.y, 1)
	if fp_on():
		_fp_cam(dt, asp)
		return
	if tp_on():
		_tp_cam(dt, asp)
		return
	_tp_init = false
	cam.near = .5
	if vm:
		vm.visible = false
	cam.fov = 56.0 if asp < 1 else 42.0
	cam_d = (400.0 if asp < 1 else 540.0) / (2.0 * tan(deg_to_rad(cam.fov) / 2.0) * minf(asp, 1.15))
	var cx: float = sim.cam.x
	var cy: float = sim.cam.y
	var gh = world.h_at(cx, cy)
	var pit = .76
	var sh = 0.0
	if shake_t > 0:
		shake_t = maxf(0, shake_t - dt * 1.6)
		sh = shake_t * 14.0
	var pos = Vector3(cx + randf_range(-sh, sh), gh + cam_d * sin(pit), cy + cam_d * cos(pit) + randf_range(-sh, sh)) * K
	cam.position = pos
	cam.look_at(Vector3(cx, gh + 18, cy) * K)
	env.fog_depth_begin = cam_d * K * 1.2
	env.fog_depth_end = cam_d * K * 3.4
	cam.far = cam_d * K * 3.9
	sun.directional_shadow_max_distance = cam_d * K * 1.6
	var sp = Vector3(cx, gh, cy) * K
	sun.position = sp

# ---------- arkadan kamera (Metin2 tarzı) ----------
func _tp_cam(dt: float, asp: float) -> void:
	var P = sim.P
	var tgt: Vector3 = p3(P.x, P.y, 1.9 + (.75 if P.mount else 0.0))
	if not _tp_init:
		_tp_t = tgt
		_tp_init = true
	_tp_t = _tp_t.lerp(tgt, minf(1, dt * 12))
	var hd := Vector3(cos(cam_yaw), 0, sin(cam_yaw))
	var want: float = cam_dist * cos(cam_pitch) * 26.0
	var clear: float = _cam_clear(P.x, P.y, cam_yaw, want) if sim.dg == null else want
	var eff: float = clampf(clear / 26.0 / maxf(cos(cam_pitch), .2), 1.6, cam_dist)
	_eff_dist = eff if eff < _eff_dist else lerpf(_eff_dist, eff, minf(1, dt * 3))
	var pos: Vector3 = _tp_t - hd * _eff_dist * cos(cam_pitch) + Vector3.UP * _eff_dist * sin(cam_pitch)
	if sim.dg != null:
		var G: Dictionary = world.dg
		pos.x = clampf(pos.x, (G.x - G.h + 30) * K, (G.x + G.h - 30) * K)
		pos.z = clampf(pos.z, (G.y - G.h + 30) * K, (G.y + G.h + 200) * K)
	var gy: float = world.h_at(pos.x / K, pos.z / K) * K + .5
	if pos.y < gy:
		pos.y = gy
	if shake_t > 0:
		shake_t = maxf(0, shake_t - dt * 1.6)
		pos += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake_t * .5
	cam.fov = 72.0 if asp < 1 else 60.0
	cam.near = .2
	cam.position = pos
	cam.look_at(_tp_t)
	env.fog_depth_begin = far_vis * .35
	env.fog_depth_end = far_vis * .95
	cam.far = far_vis + 15
	sun.directional_shadow_max_distance = 40
	sun.position = _tp_t
	if vm:
		vm.visible = false

## Kameranın arkasında ev, ağaç ya da sur varsa kamerayı onların önüne çeker (mantık birimiyle).
func _cam_clear(px: float, py: float, yaw: float, want: float) -> float:
	var dx: float = -cos(yaw)
	var dy: float = -sin(yaw)
	var best: float = want
	for h in world.houses:
		var ox: float = px - h.x
		var oy: float = py - h.y
		if absf(ox) > want + 300 or absf(oy) > want + 300:
			continue
		var c: float = cos(h.fa)
		var s: float = sin(h.fa)
		var ou: float = ox * c + oy * s
		var ov: float = -ox * s + oy * c
		var du: float = dx * c + dy * s
		var dv: float = -dx * s + dy * c
		var hu: float = h.hd + 18
		var hv: float = h.hw + 18
		var t0: float = -1e9
		var t1: float = 1e9
		var ok := true
		for ax in [[ou, du, hu], [ov, dv, hv]]:
			if absf(ax[1]) < 1e-5:
				if absf(ax[0]) > ax[2]:
					ok = false
			else:
				var a: float = (-ax[2] - ax[0]) / ax[1]
				var b: float = (ax[2] - ax[0]) / ax[1]
				t0 = maxf(t0, minf(a, b))
				t1 = minf(t1, maxf(a, b))
		if ok and t0 <= t1 and t0 > 0:
			best = minf(best, t0 - 10)
	for tr in world.trees:
		var ox: float = tr.x - px
		var oy: float = tr.y - py
		if absf(ox) > want + 40 or absf(oy) > want + 40:
			continue
		var tt: float = ox * dx + oy * dy
		if tt < 30 or tt > best:
			continue
		var R: float = 22.0 * tr.s + 10
		var q: float = absf(ox * dy - oy * dx)
		if q < R:
			best = minf(best, tt - sqrt(R * R - q * q) - 6)
	var cx: float = px - DB.CX
	var cy: float = py - DB.CY
	var r0: float = U.hyp(cx, cy)
	if r0 < DB.TOWN_R - 10:
		var Rt: float = DB.TOWN_R - 28
		var b2: float = cx * dx + cy * dy
		var cc: float = r0 * r0 - Rt * Rt
		var disc: float = b2 * b2 - cc
		if disc > 0:
			best = minf(best, -b2 + sqrt(disc))
	return maxf(best, 40.0)

## Oyuncunun çevresinde rüzgârda sallanan çimen (yalnızca yüksek kalitede).
func _update_grass() -> void:
	if low or sim.P == null or sim.dg != null or mode == "top":
		if grass_mi:
			grass_mi.visible = false
		return
	var P = sim.P
	if grass_mi == null:
		_make_grass()
	grass_mi.visible = true
	if Vector2(P.x, P.y).distance_to(_grass_c) < 160:
		return
	_grass_c = Vector2(P.x, P.y)
	var mm: MultiMesh = grass_mi.multimesh
	var n := 0
	var R := 560.0
	var step := 20.0
	var cols := [Color(.36, .55, .24), Color(.62, .56, .32), Color(.42, .38, .48), Color(.28, .23, .23)]
	var gx: float = floor((P.x - R) / step) * step
	while gx < P.x + R and n < mm.instance_count:
		var gy: float = floor((P.y - R) / step) * step
		while gy < P.y + R and n < mm.instance_count:
			var hsh: float = fposmod(sin(gx * 12.9898 + gy * 78.233) * 43758.5453, 1.0)
			var x: float = gx + hsh * step
			var y: float = gy + fposmod(hsh * 91.7, 1.0) * step
			gy += step
			if (x - P.x) * (x - P.x) + (y - P.y) * (y - P.y) > R * R:
				continue
			if U.hyp(x - DB.CX, y - DB.CY) < DB.TOWN_R + 25 or world.road_dist(x, y) < 34 or world.in_lake(x, y, 8) or world.in_lava(x, y, 20):
				continue
			var t := world.tier_at(x, y)
			if t == 3 and hsh > .3:
				continue
			var s: float = (.7 + hsh * .6) * (1.2 if t == 0 else 1.0)
			mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, hsh * TAU).scaled(Vector3(s, s * (.8 + fposmod(hsh * 7.3, 1.0) * .6), s)), p3(x, y, -.02)))
			mm.set_instance_color(n, cols[t] * (.85 + fposmod(hsh * 3.1, 1.0) * .3))
			n += 1
		gx += step
	mm.visible_instance_count = n

func _make_grass() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a: float = k * TAU / 5.0 + .3
		var ox: float = cos(a * 1.7) * .12
		var oz: float = sin(a * 2.3) * .12
		var d := Vector3(cos(a), 0, sin(a)) * .05
		var h: float = .32 + .1 * sin(k * 2.1)
		var lean := Vector3(cos(a + 1.2), 0, sin(a + 1.2)) * .1
		var p0 := Vector3(ox, 0, oz) - d
		var p1 := Vector3(ox, 0, oz) + d
		var p2 := Vector3(ox, h, oz) + lean
		var n := (p1 - p0).cross(p2 - p0).normalized()
		for v in [[p0, 0.0], [p1, 0.0], [p2, 1.0]]:
			st.set_normal(Vector3.UP.lerp(n, .3).normalized())
			st.set_uv(Vector2(0, v[1]))
			st.set_color(Color(.5, .62, .42).lerp(Color(1.0, 1.05, .85), v[1]))
			st.add_vertex(v[0])
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/view/shaders/grass.gdshader")
	mesh.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = 3400
	mm.visible_instance_count = 0
	grass_mi = MultiMeshInstance3D.new()
	grass_mi.multimesh = mm
	grass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass_mi.custom_aabb = AABB(Vector3(-1e4, -1e3, -1e4), Vector3(2e4, 2e3, 2e4))
	add_child(grass_mi)

# ---------- birinci şahıs ----------
func _fp_cam(dt: float, asp: float) -> void:
	var P = sim.P
	var eye: float = 2.05 + (.75 if P.mount else 0.0)
	if P.dead > 0:
		eye = .55
	var pos: Vector3 = p3(P.x, P.y, eye)
	var f: float = P.face
	var pt: float = pitch if P.dead <= 0 else -0.5
	var dir = Vector3(cos(f) * cos(pt), sin(pt), sin(f) * cos(pt))
	var sh = Vector3.ZERO
	if shake_t > 0:
		shake_t = maxf(0, shake_t - dt * 1.6)
		sh = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake_t * .25
	if P.moving and P.dead <= 0:
		pos.y += absf(sin(sim.t * 9.0)) * .06
	cam.fov = 80.0 if asp < 1 else 70.0
	cam.near = .08
	cam.position = pos + sh
	cam.look_at(pos + sh + dir)
	if P.dead > 0:
		cam.rotate_object_local(Vector3(0, 0, 1), .5)
	env.fog_depth_begin = far_vis * .3
	env.fog_depth_end = far_vis * .9
	cam.far = far_vis + 10
	sun.directional_shadow_max_distance = 32
	sun.position = pos
	_update_vm(dt)

func _update_vm(dt: float) -> void:
	var P = sim.P
	if vm == null or vm_cls != P.cls:
		if vm:
			vm.queue_free()
		vm = Node3D.new()
		cam.add_child(vm)
		vm_cls = P.cls
		var cid: String = DB.CLASSES[P.cls].id
		vm_kind = cid
		var tmp = Models.make_char(cid)
		var parts: Array = {"akinci": [["1H_Sword", Vector3(.42, -.44, -.8), Vector3(-1.15, .2, -.25), .42], ["Round_Shield", Vector3(-.6, -.52, -.9), Vector3(0, 1.25, 0), .36]],
			"yayci": [["2H_Crossbow", Vector3(.26, -.36, -.72), Vector3(0, PI / 2, 0), .45]],
			"simya": [["1H_Wand", Vector3(.36, -.4, -.7), Vector3(-1.3, .1, -.15), .5]]}[cid]
		for e in parts:
			var src: MeshInstance3D = tmp.find_child(e[0], true, false)
			if src == null:
				continue
			var mi = MeshInstance3D.new()
			mi.mesh = src.mesh
			for k in src.mesh.get_surface_count():
				var mat = src.get_surface_override_material(k)
				mi.set_surface_override_material(k, mat if mat else src.mesh.surface_get_material(k))
			mi.position = e[1]
			mi.rotation = e[2]
			mi.scale = Vector3.ONE * e[3]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("base", mi.transform)
			vm.add_child(mi)
		tmp.free()
	vm.visible = P.dead <= 0
	if P.swing > _vm_sw + .01:
		vm_t = .28
	_vm_sw = P.swing
	vm_t = maxf(0, vm_t - dt)
	var k: float = sin((1.0 - vm_t / .28) * PI) if vm_t > 0 else 0.0
	var bob = Vector3(sin(sim.t * 9.0) * .012, -absf(cos(sim.t * 9.0)) * .018, 0) if P.moving else Vector3.ZERO
	vm.position = bob
	if vm.get_child_count() > 0:
		var w: MeshInstance3D = vm.get_child(0)
		var b: Transform3D = w.get_meta("base")
		match vm_kind:
			"akinci":
				w.transform = b.rotated_local(Vector3(1, 0, 0), -k * 1.4).translated(Vector3(-k * .18, k * .05, -k * .1))
			"yayci":
				w.transform = b.translated(Vector3(0, k * .03, k * .12))
			_:
				w.transform = b.rotated_local(Vector3(1, 0, 0), -k * .7).translated(Vector3(0, 0, -k * .12))

func screen(p: Vector3) -> Vector2:
	return cam.unproject_position(p)

func visible_pt(p: Vector3) -> bool:
	return not cam.is_position_behind(p)
