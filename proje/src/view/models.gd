class_name Models
## 3D model fabrikası: karakterler, animasyonlar, sahne objeleri ve basit modeller.

const K := 1.0 / 26.0   # mantık birimi (piksel) -> 3D metre

static var ready = false
static var chars = {}
static var lib: AnimationLibrary
static var props = {}          # ad -> Node3D şablon
static var fox_scene: PackedScene
static var _keep: Array = []
static var _mat_cache = {}
static var fox_shader: Shader
static var glow_shader: Shader

const OPT := {
	"knight": ["1H_Sword", "Badge_Shield", "Round_Shield", "Knight_Helmet"],
	"barbarian": ["2H_Axe", "Mug", "Barbarian_Hat"],
	"mage": ["1H_Wand", "2H_Staff", "Spellbook_open", "Mage_Hat"],
	"rogueh": ["Knife", "Knife_Offhand", "2H_Crossbow"],
}
const CAPE := {"knight": "Knight_Cape", "barbarian": "Barbarian_Cape", "mage": "Mage_Cape", "rogueh": "Rogue_Cape"}

## Karakter ve canavar görünümleri.
const GM := {
	"akinci": {"m": "knight", "show": ["1H_Sword", "Round_Shield"], "atk": "1H_Melee_Attack_Slice_Diagonal"},
	"yayci": {"m": "rogueh", "show": ["2H_Crossbow"], "atk": "2H_Ranged_Shoot"},
	"simya": {"m": "mage", "show": ["1H_Wand", "Mage_Hat"], "atk": "Spellcast_Shoot"},
	"haydut": {"m": "rogueh", "show": ["Knife", "Knife_Offhand"], "tint": "#e0a090", "atk": "Dualwield_Melee_Attack_Slice"},
	"cadi": {"m": "mage", "show": ["2H_Staff", "Mage_Hat"], "tint": "#a88cc8", "atk": "Spellcast_Shoot"},
	"karabas": {"m": "barbarian", "show": ["2H_Axe", "Barbarian_Hat"], "tint": "#a08888", "cape": "#8a1f1f", "s": 1.8, "atk": "2H_Melee_Attack_Chop"},
	"golem": {"m": "skeleton_warrior", "w": ["Skeleton_Axe", "Skeleton_Shield_Large_A"], "atk": "1H_Melee_Attack_Chop"},
	"golge": {"m": "skeleton_rogue", "w": ["Skeleton_Blade"], "tint": "#c0a8ff", "atk": "1H_Melee_Attack_Slice_Diagonal"},
	"ayi": {"m": "skeleton_minion", "w": ["Skeleton_Axe"], "s": 1.55, "atk": "2H_Melee_Attack_Chop"},
	"kertenkele": {"m": "skeleton_minion", "w": ["Skeleton_Blade"], "tint": "#ffa080", "atk": "1H_Melee_Attack_Slice_Diagonal"},
	"kordev": {"m": "skeleton_warrior", "w": ["Skeleton_Blade", "Skeleton_Shield_Small_A"], "tint": "#ffb880", "em": "#ff4a10", "s": 1.45, "atk": "1H_Melee_Attack_Chop"},
	"golgekam": {"m": "skeleton_mage", "w": ["Skeleton_Staff"], "tint": "#c4a0ff", "em": "#5020a0", "s": 2.0, "atk": "Spellcast_Shoot"},
	"kuleb": {"m": "skeleton_warrior", "w": ["Skeleton_Axe", "Skeleton_Shield_Large_A"], "tint": "#d0b8ff", "em": "#3a1a6a", "s": 2.3, "atk": "2H_Melee_Attack_Chop"},
	"npc_demirci": {"m": "barbarian", "show": ["Mug"]},
	"npc_aktar": {"m": "mage", "show": ["Spellbook_open", "Mage_Hat"]},
	"npc_pazar": {"m": "rogueh", "show": []},
	"npc_aga": {"m": "barbarian", "show": ["2H_Axe", "Barbarian_Hat"], "tint": "#e8d8c8"},
	"npc_kule": {"m": "knight", "show": ["1H_Sword", "Badge_Shield", "Knight_Helmet"], "tint": "#d8d8ee"},
	"kurt": {"fox": true, "gray": true, "col": "#9a9ea8", "len": 50},
	"domuz": {"fox": true, "col": "#a07850", "len": 40},
	"akboru": {"fox": true, "gray": true, "col": "#ffffff", "len": 115},
	"fox": {"fox": true, "len": 26},
	"mount": {"fox": true, "gray": true, "col": "#8a7a6a", "len": 70},
}

static func load_all() -> void:
	if ready:
		return
	for n in ["knight", "barbarian", "mage", "rogueh", "skeleton_minion", "skeleton_warrior", "skeleton_rogue", "skeleton_mage"]:
		chars[n] = load("res://assets/models/%s.glb" % n)
	var a: Node = load("res://assets/models/anims.glb").instantiate()
	var ap: AnimationPlayer = a.find_child("AnimationPlayer", true, false)
	lib = ap.get_animation_library("").duplicate(true)
	for nm in ["Idle", "Walking_A", "Running_A", "Sit_Chair_Idle"]:
		if lib.has_animation(nm):
			lib.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
	a.free()
	for b in ["town", "nature", "dark", "dungeon", "skweapons", "village"]:
		var root: Node3D = load("res://assets/models/%s.glb" % b).instantiate()
		_keep.append(root)
		for c in root.get_children():
			var key = String(c.name).trim_suffix("2")
			c.transform = Transform3D.IDENTITY
			props[key] = c
	fox_scene = load("res://assets/models/fox.glb")
	fox_shader = load("res://src/view/shaders/fox.gdshader")
	glow_shader = load("res://src/view/shaders/glow.gdshader")
	ready = true

# ---------- malzeme ----------
static func tinted(m: Material, tint: String, em: String) -> Material:
	if m == null or (tint == "" and em == ""):
		return m
	var key = str(m.get_instance_id()) + tint + em
	if _mat_cache.has(key):
		return _mat_cache[key]
	var n: StandardMaterial3D = m.duplicate()
	if tint != "":
		n.albedo_color = Color(tint)
	if em != "":
		n.emission_enabled = true
		n.emission = Color(em)
		n.emission_energy_multiplier = .6
	_mat_cache[key] = n
	return n

static func paint(node: Node, tint: String, em := "") -> void:
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, tinted(mesh.surface_get_material(i), tint, em))

static func flat(col: Color, em := 0.0, unshaded := false) -> StandardMaterial3D:
	var key = "flat" + col.to_html() + str(em) + str(unshaded)
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	if col.a < 1:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if em > 0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = em
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_cache[key] = m
	return m

# ---------- karakterler ----------
## Animasyonlu karakter: dönen düğümün "anim" meta'sı AnimationPlayer'dır.
static func make_char(kind: String, o := {}) -> Node3D:
	var d: Dictionary = GM.get(kind, GM.golem)
	if d.get("fox", false):
		return make_fox(d)
	var holder = Node3D.new()
	var inst: Node3D = chars[d.m].instantiate()
	holder.add_child(inst)
	inst.scale = Vector3.ONE * d.get("s", 1.0) * o.get("s", 1.0)
	inst.rotation.y = 0.0
	var show: Array = o.get("show", d.get("show", []))
	for n in OPT.get(d.m, []):
		var x = inst.find_child(n, true, false)
		if x:
			x.visible = n in show
	paint(inst, o.get("tint", d.get("tint", "")), d.get("em", ""))
	var cape_col: String = o.get("cape", d.get("cape", ""))
	if cape_col != "" and CAPE.has(d.m):
		var cp = inst.find_child(CAPE[d.m], true, false)
		if cp:
			paint(cp, cape_col, "")
	if o.has("armor"):
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var nm = String(mi.name)
			if nm.ends_with("Body") or nm.ends_with("ArmLeft") or nm.ends_with("ArmRight"):
				paint(mi, o.armor, "")
	if o.has("wglow"):
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var nm = String(mi.name)
			if "Sword" in nm or "Crossbow" in nm or "Wand" in nm or "Axe" in nm or "Staff" in nm:
				paint(mi, "", o.wglow)
	for w in d.get("w", []):
		var slot = inst.find_child("handslot_l" if "Shield" in w else "handslot_r", true, false)
		if slot and props.has(w):
			var c: Node3D = props[w].duplicate()
			slot.add_child(c)
			if d.has("tint") or d.has("em"):
				paint(c, d.get("tint", ""), d.get("em", ""))
	var ap = AnimationPlayer.new()
	inst.add_child(ap)
	ap.root_node = NodePath("..")
	ap.add_animation_library("", lib)
	ap.play("Idle")
	ap.seek(randf() * 1.5, true)
	holder.set_meta("anim", ap)
	holder.set_meta("atk", d.get("atk", "1H_Melee_Attack_Slice_Diagonal"))
	holder.set_meta("inner", inst)
	return holder

static func make_fox(d: Dictionary) -> Node3D:
	var holder = Node3D.new()
	var inst: Node3D = fox_scene.instantiate()
	holder.add_child(inst)
	var mi: MeshInstance3D = inst.find_child("fox", true, false)
	var aabb = mi.get_aabb()
	var ln = maxf(aabb.size.x, aabb.size.z)
	var s: float = d.get("len", 40) * K / ln
	inst.scale = Vector3.ONE * s
	var src: StandardMaterial3D = mi.mesh.surface_get_material(0)
	var key = "fox" + str(d.get("gray", false)) + d.get("col", "")
	var mat: ShaderMaterial = _mat_cache.get(key)
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = fox_shader
		mat.set_shader_parameter("tex", src.albedo_texture)
		mat.set_shader_parameter("sat", 0.0 if d.get("gray", false) else 1.0)
		mat.set_shader_parameter("tint", Color(d.get("col", "#ffffff")))
		_mat_cache[key] = mat
	mi.set_surface_override_material(0, mat)
	var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
	for nm in ap.get_animation_list():
		ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
	ap.play("Survey")
	holder.set_meta("anim", ap)
	holder.set_meta("fox", true)
	holder.set_meta("inner", inst)
	return holder

## Animasyon seçimi: anim = "idle" | "walk" | "run" | saldırı adı
static func play(holder: Node3D, name: String, speed := 1.0) -> void:
	var ap: AnimationPlayer = holder.get_meta("anim")
	if holder.has_meta("fox"):
		var fn = "Run" if name == "run" else ("Walk" if name == "walk" else ("Survey" if name == "idle" else "Run"))
		if ap.current_animation != fn:
			ap.play(fn, .15)
		ap.speed_scale = speed
		return
	var an = name
	if name == "idle":
		an = "Idle"
	elif name == "walk":
		an = "Walking_A"
	elif name == "run":
		an = "Running_A"
	if ap.current_animation != an:
		ap.play(an, .12)
	ap.speed_scale = speed

static func play_once(holder: Node3D, name: String, speed := 1.0) -> void:
	var ap: AnimationPlayer = holder.get_meta("anim")
	if holder.has_meta("fox") or not ap.has_animation(name):
		return
	ap.play(name, .08)
	ap.seek(0, true)
	ap.speed_scale = speed

# ---------- sahne objeleri ----------
static func prop(name: String) -> Node3D:
	if not props.has(name):
		return Node3D.new()
	return props[name].duplicate()

static func prop_mesh(name: String) -> Mesh:
	if not props.has(name):
		return null
	var mis: Array = props[name].find_children("*", "MeshInstance3D", true, false)
	if props[name] is MeshInstance3D:
		return props[name].mesh
	return mis[0].mesh if mis.size() > 0 else null

## Bir objenin bütün mesh'leri ve objeye göre konumları: [[mesh, transform], ...]
static func prop_meshes(name: String) -> Array:
	var out := []
	if not props.has(name):
		return out
	var root: Node3D = props[name]
	var list: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		list.append(root)
	for mi in list:
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != root:
			xf = n.transform * xf
			n = n.get_parent()
		out.append([mi.mesh, xf])
	return out

static func prop_aabb(name: String) -> AABB:
	var m = prop_mesh(name)
	return m.get_aabb() if m else AABB(Vector3.ZERO, Vector3.ONE)

# ---------- basit modeller ----------
static func mesh_node(mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	return mi

## Mühür taşı: mor çatlaklı kara dikili taş.
static func make_stone() -> Node3D:
	var n = Node3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = .32
	cyl.bottom_radius = .72
	cyl.height = 3.6
	cyl.radial_segments = 6
	cyl.rings = 3
	var sm = ShaderMaterial.new()
	sm.shader = load("res://src/view/shaders/stone.gdshader")
	var body = mesh_node(cyl, sm, Vector3(0, 1.8, 0))
	body.name = "body"
	n.add_child(body)
	var cap = CylinderMesh.new()
	cap.top_radius = 0.0
	cap.bottom_radius = .33
	cap.height = .7
	cap.radial_segments = 6
	n.add_child(mesh_node(cap, sm, Vector3(0, 3.95, 0)))
	for i in 5:
		var r = BoxMesh.new()
		r.size = Vector3(.5, .35, .7)
		var a = i * TAU / 5
		var rk = mesh_node(r, flat(Color("#3a3342")), Vector3(cos(a) * 1.0, .12, sin(a) * 1.0))
		rk.rotation = Vector3(randf() * .5, a, randf() * .4)
		n.add_child(rk)
	var ring = TorusMesh.new()
	ring.inner_radius = 1.25
	ring.outer_radius = 1.4
	ring.rings = 32
	var rg = mesh_node(ring, flat(Color("#d08bff"), 2.5, true), Vector3(0, .06, 0))
	rg.name = "ring"
	n.add_child(rg)
	return n

## Kül Ejderi: basit parçalardan kanatlı ejder.
static func make_dragon() -> Node3D:
	var n = Node3D.new()
	var body_m = flat(Color("#5a2f2a"))
	var belly = flat(Color("#c8783a"))
	var horn = flat(Color("#e8dcc8"))
	var glow = flat(Color("#ff7a2a"), 3.0, true)
	var root = Node3D.new()
	root.name = "root"
	n.add_child(root)
	var b = CapsuleMesh.new()
	b.radius = .9
	b.height = 3.6
	var body = mesh_node(b, body_m, Vector3(0, 1.8, 0))
	body.rotation.z = PI / 2
	root.add_child(body)
	var bl = CapsuleMesh.new()
	bl.radius = .7
	bl.height = 2.8
	var bel = mesh_node(bl, belly, Vector3(0, 1.45, 0))
	bel.rotation.z = PI / 2
	root.add_child(bel)
	var nk = CapsuleMesh.new()
	nk.radius = .42
	nk.height = 2.0
	var neck = mesh_node(nk, body_m, Vector3(1.9, 2.7, 0))
	neck.rotation.z = -.8
	root.add_child(neck)
	var hd = BoxMesh.new()
	hd.size = Vector3(1.3, .65, .75)
	var head = mesh_node(hd, body_m, Vector3(2.7, 3.45, 0))
	head.name = "head"
	root.add_child(head)
	for s in [-1, 1]:
		var e = SphereMesh.new()
		e.radius = .09
		e.height = .18
		head.add_child(mesh_node(e, glow, Vector3(.3, .18, s * .3)))
		var hm = CylinderMesh.new()
		hm.top_radius = 0
		hm.bottom_radius = .1
		hm.height = .7
		var h = mesh_node(hm, horn, Vector3(-.4, .5, s * .25))
		h.rotation.z = .9
		head.add_child(h)
		var wing = Node3D.new()
		wing.name = "wing" + ("L" if s < 0 else "R")
		wing.position = Vector3(.2, 2.5, s * .6)
		root.add_child(wing)
		var wm = PrismMesh.new()
		wm.size = Vector3(2.8, .08, 3.2)
		wm.left_to_right = 0.2
		var wmi = mesh_node(wm, flat(Color("#7a3a30")), Vector3(0, 0, s * 1.6))
		wmi.rotation.x = PI / 2 * s
		wing.add_child(wmi)
		for lg in [-1, 1]:
			var lm = CapsuleMesh.new()
			lm.radius = .25
			lm.height = 1.4
			root.add_child(mesh_node(lm, body_m, Vector3(lg * .9, .7, s * .55)))
	var tl = Node3D.new()
	tl.name = "tail"
	tl.position = Vector3(-1.9, 1.7, 0)
	root.add_child(tl)
	for i in 4:
		var c = CapsuleMesh.new()
		c.radius = .38 - i * .08
		c.height = 1.3
		var seg = mesh_node(c, body_m, Vector3(-i * .9 - .4, -i * .18, 0))
		seg.rotation.z = PI / 2 + .15
		tl.add_child(seg)
	n.scale = Vector3.ONE * 1.25
	return n

static func make_coin() -> MeshInstance3D:
	var c = CylinderMesh.new()
	c.top_radius = .2
	c.bottom_radius = .2
	c.height = .06
	c.radial_segments = 12
	var mi = mesh_node(c, flat(Color("#f2c94c"), .6))
	mi.rotation.x = PI / 2
	return mi

static func make_gem(col: Color, size := .25) -> MeshInstance3D:
	var p = CylinderMesh.new()
	p.top_radius = 0
	p.bottom_radius = size
	p.height = size * 2.4
	p.radial_segments = 4
	return mesh_node(p, flat(col, 1.2))

static func make_bottle(col: Color) -> Node3D:
	var n = Node3D.new()
	var s = SphereMesh.new()
	s.radius = .18
	s.height = .36
	n.add_child(mesh_node(s, flat(col, .8), Vector3(0, .18, 0)))
	var c = CylinderMesh.new()
	c.top_radius = .06
	c.bottom_radius = .06
	c.height = .18
	n.add_child(mesh_node(c, flat(Color("#e8dcc8")), Vector3(0, .42, 0)))
	return n

static func make_bag(col: Color) -> Node3D:
	var n = Node3D.new()
	var b = BoxMesh.new()
	b.size = Vector3(.45, .32, .35)
	n.add_child(mesh_node(b, flat(Color("#6a4a2a")), Vector3(0, .16, 0)))
	var g = CylinderMesh.new()
	g.top_radius = .06
	g.bottom_radius = .28
	g.height = 2.2
	g.cap_top = false
	g.cap_bottom = false
	var beam = mesh_node(g, flat(Color(col.r, col.g, col.b, .35), 2.0, true), Vector3(0, 1.1, 0))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(beam)
	var e = make_gem(col, .14)
	e.position = Vector3(0, .5, 0)
	n.add_child(e)
	return n
