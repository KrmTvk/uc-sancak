class_name GameView
extends Node2D
## 2D dünya görünümü (yukarıdan, 3/4 bakış). Mantıktaki (Sim) durumu okur, hiçbir şeyi değiştirmez.
## Zemin bir gölgelendiriciyle çizilir; ağaç, ev, karakter gibi her şey y'ye göre sıralanır.

const ATK := {"akinci": "slash", "yayci": "shoot", "simya": "thrust"}
const ATK_T := {"slash": .34, "shoot": .5, "spellcast": .45, "thrust": .42}
const MOB := {
	"kurt": ["wolf", 1.0, {"sat": .2, "tint": Color(1.25, 1.25, 1.32)}],
	"domuz": ["wolf", .9, {"tint": Color(1.35, 1.1, .72)}],
	"haydut": ["haydut", 1.0, {}],
	"golem": ["golem", 1.08, {}],
	"golge": ["golge", 1.0, {"tint": Color(.78, .62, 1.05)}],
	"ayi": ["ayi", 1.4, {}],
	"kertenkele": ["kertenkele", 1.05, {"tint": Color(1.25, .82, .7)}],
	"kordev": ["kordev", 1.5, {"glow": Color(1, .45, .15, .55)}],
	# 8.1 LPC örümcekleri (Redshrike) ve Savaş Orku
	"orumcek": ["orumcek", 1.0, {}],
	"kordul": ["kordul", 1.25, {"glow": Color(1, .35, .15, .45)}],
	"ork": ["ork", 1.2, {}],
	"cadi": ["cadi", 1.0, {}],
	"akboru": ["wolf", 1.9, {"sat": 0.0, "tint": Color(2.3, 2.3, 2.45)}],
	"karabas": ["karabas", 1.6, {}],
	"golgekam": ["golgekam", 1.6, {"glow": Color(.65, .35, 1, .6)}],
	"kuleb": ["kuleb", 1.7, {"glow": Color(1, .8, .3, .5)}],
	"ejder": ["ejder", 2.6, {"glow": Color(1, .4, .1, .5)}],
	"karakurt": ["wolf", 1.15, {"sat": .3, "tint": Color(.55, .62, .9)}],
	"ayazdev": ["ayi", 1.5, {"sat": .4, "tint": Color(.9, 1.15, 1.5)}],
	"ayazkam": ["cadi", 1.0, {"tint": Color(.7, .95, 1.35), "glow": Color(.5, .85, 1, .45)}],
	"buzgolem": ["golem", 1.25, {"sat": .3, "tint": Color(1.1, 1.3, 1.6)}],
	"yelbegen": ["karabas", 2.1, {"tint": Color(.8, .95, 1.3), "glow": Color(.55, .85, 1, .6)}],
	"tepegoz": ["ayi", 2.5, {"tint": Color(1.25, .8, .7), "glow": Color(1, .35, .2, .55)}],
}
## Işınlanma anıtı: basamaklı taş kaide, rünlü dikilitaş, üstünde süzülen kristal
## Köy pazarındaki tezgâh: ahşap masa, satıcının başının üstünde çizgili tente, masada mallar
class Stall extends Node2D:
	var col := Color("#ff7a3d")
	var seed := 0
	func _draw() -> void:
		# gölge
		var sh := PackedVector2Array()
		for i in 20:
			var a := i * TAU / 20
			sh.append(Vector2(cos(a) * 42, 3 + sin(a) * 11))
		draw_colored_polygon(sh, Color(0, 0, 0, .28))
		# arka direkler (satıcının iki yanında)
		var wood := Color("#7a5232")
		var dark := Color("#4e321d")
		for sx in [-36, 32]:
			draw_rect(Rect2(sx, -98, 4, 72), dark)
			draw_rect(Rect2(sx, -98, 2, 72), wood)
		# tente: çizgili, kenarı dalgalı
		var cream := Color("#f3e6c8")
		var n := 8
		var w := 84.0 / n
		for i in n:
			var x0: float = -42 + i * w
			var cl: Color = col if i % 2 == 0 else cream
			draw_colored_polygon(PackedVector2Array([Vector2(x0 + 3, -106), Vector2(x0 + w + 3, -106), Vector2(x0 + w, -90), Vector2(x0, -90)]), cl)
			draw_colored_polygon(PackedVector2Array([Vector2(x0, -90), Vector2(x0 + w, -90), Vector2(x0 + w / 2, -84)]), cl.darkened(.12))
		draw_line(Vector2(-39, -106), Vector2(45, -106), col.darkened(.45), 2)
		# masa: üst tahta ve ön yüz
		draw_rect(Rect2(-34, -32, 68, 8), Color("#a87a4c"))
		draw_rect(Rect2(-34, -32, 68, 2), Color("#c79a68"))
		draw_rect(Rect2(-31, -24, 62, 24), wood)
		for px in [-31, -10, 11]:
			draw_line(Vector2(px + 20, -24), Vector2(px + 20, 0), dark, 1)
		draw_rect(Rect2(-31, -24, 62, 24), Color(0, 0, 0, .55), false, 1.2)
		# ön yüzde kumaş şerit (ırk/sancak rengi)
		draw_rect(Rect2(-31, -22, 62, 6), Color(col, .85))
		# masadaki mallar
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var kinds := [0, 1, 2, 3]
		for i in 3:
			var x: float = -22 + i * 22
			match kinds[rng.randi() % 4]:
				0:	# kılıç
					draw_line(Vector2(x - 7, -36), Vector2(x + 8, -44), Color("#d9dde6"), 2)
					draw_line(Vector2(x - 6, -40), Vector2(x - 2, -34), Color("#8a6a3a"), 2)
				1:	# kalkan
					draw_circle(Vector2(x, -40), 7, Color("#8d6b45"))
					draw_circle(Vector2(x, -40), 3, Color("#d7b46a"))
				2:	# iksir
					draw_circle(Vector2(x, -37), 5, Color("#d8534a") if rng.randf() < .5 else Color("#4a7ad8"))
					draw_rect(Rect2(x - 1.5, -46, 3, 5), Color("#e8e0d0"))
				3:	# kumaş top
					draw_rect(Rect2(x - 8, -41, 16, 8), Color.from_hsv(rng.randf(), .45, .85))
					draw_rect(Rect2(x - 8, -41, 16, 8), Color(0, 0, 0, .35), false, 1)

class Anit extends Node2D:
	var t := 0.0
	var col := Color("#7dd3ff")
	func _process(dt: float) -> void:
		t += dt
		if visible:
			queue_redraw()
	func _ell(c: Vector2, rx: float, ry: float, cl: Color) -> void:
		var pts := PackedVector2Array()
		for i in 24:
			var a := i * TAU / 24
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, cl)
	func _draw() -> void:
		var pul: float = .5 + .5 * sin(t * 2.2)
		_ell(Vector2(0, 4), 40, 13, Color(0, 0, 0, .32))
		_ell(Vector2(0, 2), 36 + 4 * pul, 11 + 1.5 * pul, Color(col, .12 + .1 * pul))
		# kaide
		draw_rect(Rect2(-32, -12, 64, 16), Color("#4c4658"))
		draw_rect(Rect2(-32, -12, 64, 3), Color("#6d6680"))
		draw_rect(Rect2(-24, -24, 48, 13), Color("#5a536a"))
		draw_rect(Rect2(-24, -24, 48, 3), Color("#7c7590"))
		# dikilitaş
		var body := PackedVector2Array([Vector2(-14, -24), Vector2(14, -24), Vector2(9, -96), Vector2(-9, -96)])
		draw_colored_polygon(body, Color("#615a74"))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -24), Vector2(14, -24), Vector2(9, -96), Vector2(0, -96)]), Color("#514a63"))
		draw_colored_polygon(PackedVector2Array([Vector2(-9, -96), Vector2(9, -96), Vector2(0, -110)]), Color("#7c7590"))
		draw_polyline(PackedVector2Array([Vector2(-14, -24), Vector2(-9, -96), Vector2(0, -110), Vector2(9, -96), Vector2(14, -24)]), Color(0, 0, 0, .55), 1.2)
		# parlayan rünler
		var rc := Color(col, .55 + .45 * pul)
		for i in 5:
			var y: float = -34 - i * 12
			var w: float = 5.0 - i * .5
			draw_line(Vector2(-w, y), Vector2(w, y - 5), rc, 1.6)
			draw_line(Vector2(0, y + 2), Vector2(0, y - 7), rc, 1.6)
		# süzülen kristal
		var cy: float = -128 + sin(t * 1.8) * 4
		draw_circle(Vector2(0, cy), 14 + 3 * pul, Color(col, .14))
		var cr := PackedVector2Array([Vector2(0, cy - 12), Vector2(7, cy), Vector2(0, cy + 12), Vector2(-7, cy)])
		draw_colored_polygon(cr, Color(col.lightened(.2), .95))
		draw_colored_polygon(PackedVector2Array([Vector2(0, cy - 12), Vector2(7, cy), Vector2(0, cy + 12)]), Color(col.darkened(.15), .95))
		draw_polyline(cr + PackedVector2Array([cr[0]]), Color(1, 1, 1, .85), 1.2)
		# yükselen kıvılcımlar
		for i in 6:
			var ph: float = fmod(t * .6 + i / 6.0, 1.0)
			var a: float = i * 1.7 + t * .8
			draw_circle(Vector2(cos(a) * 18, -20 - ph * 110), 1.6 * (1.0 - ph), Color(col.lightened(.4), 1.0 - ph))

const RAR_GLOW := [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color("#b88cff"), Color("#ffb35c")]

var sim: Sim
var net: Net
var world: World
var cam: Camera2D
var ground: ColorRect
var ground_mat: ShaderMaterial
var deco: Node2D
var ys: Node2D
var under: Node2D
var over: Node2D
var lights: Node2D
var light_layer: CanvasLayer
var cmod: CanvasModulate
var fx: Fx2D
var nodes := {}
var dying := []
var npc_nodes := []
var vein_nodes := {}
var labels: Array = []
var stall_nodes := {}
## Yaklaşılan köylü ya da anıtın ad yazısının yeri: etkileşim düğmesi adın yerine burada çıkar
var act_p = null
var player_node: Actor
var player_cls := -1
var og_nodes := []
var fires := []
var mount_node: Actor
var pet_node: Actor
var keyed_mats: Array = []
var trees: Array = []
var tree_grid := {}
var faded: Array = []
## Görüş dışındaki ağaç ve kayaları gizler (7.4: dünya büyüdü, çizilecek nesne çok)
const CULL := 400
var cull := {}
var cull_on := {}
var _cull_c := Vector2i(-99, -99)

func _cull_add(n: Node2D, x: float, y: float) -> void:
	var key := Vector2i(int(x / CULL), int(y / CULL))
	if not cull.has(key):
		cull[key] = []
	cull[key].append(n)
	n.visible = false

func _cull_update() -> void:
	if cam == null:
		return
	var cp: Vector2 = cam.get_screen_center_position()
	var half: Vector2 = get_viewport_rect().size / cam.zoom / 2.0 + Vector2(260, 360)
	var lo := Vector2i(int((cp.x - half.x) / CULL), int((cp.y - half.y) / CULL))
	var hi := Vector2i(int((cp.x + half.x) / CULL), int((cp.y + half.y) / CULL))
	var key := Vector2i(lo.x * 1000 + hi.x, lo.y * 1000 + hi.y)
	if key == _cull_c:
		return
	_cull_c = key
	var now := {}
	for i in range(lo.x, hi.x + 1):
		for j in range(lo.y, hi.y + 1):
			now[Vector2i(i, j)] = true
	for k in cull_on:
		if not now.has(k):
			for n in cull.get(k, []):
				n.visible = false
	for k in now:
		if not cull_on.has(k):
			for n in cull.get(k, []):
				n.visible = true
	cull_on = now
var flag: Polygon2D
var flags: Array = []
var war_node: Node2D
var dungeon: Node2D
var glow_tex: Texture2D
var static_lights: Array = []
var zoom := 1.0
var out_scale := Vector2.ONE   # alt görüntü pikseli -> ekran (arayüz) birimi
var shake_t := 0.0
var low := false
var t := 0.0
var _cam_p := Vector2.ZERO
var _cam_init := false
var _last_dg := false
var _hit_cd := {}
# eski 3D kamera alanları (main ile uyum için; 2D'de kullanılmaz)
var mode := "top"
var fp := false
var cam_yaw := -PI / 2
var cam_pitch := .42
var cam_dist := 7.5
var pitch := 0.0
var _tp_init := false

func fp_on() -> bool:
	return false

func setup(s: Sim) -> void:
	sim = s
	world = s.world
	Sheets.load_all()
	RenderingServer.set_default_clear_color(Color(.04, .035, .06))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx = Fx2D.new()
	_build_ground()
	deco = Node2D.new()
	add_child(deco)
	under = Node2D.new()
	add_child(under)
	ys = Node2D.new()
	ys.y_sort_enabled = true
	add_child(ys)
	over = Node2D.new()
	add_child(over)
	fx.setup(under, over)
	under.draw.connect(_draw_under)
	over.draw.connect(_draw_over)
	cmod = CanvasModulate.new()
	add_child(cmod)
	light_layer = CanvasLayer.new()
	light_layer.layer = 1
	light_layer.follow_viewport_enabled = true
	add_child(light_layer)
	lights = Node2D.new()
	var lm := CanvasItemMaterial.new()
	lm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lights.material = lm
	light_layer.add_child(lights)
	lights.draw.connect(_draw_lights)
	glow_tex = _make_glow()
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	cam.position = Vector2(DB.AX, DB.AY)
	_build_deco()
	_build_scenery()
	_build_town()
	_build_extras()

func p3(x: float, y: float, lift := 0.0) -> Vector2:
	return Vector2(x, y - lift * 21.0)

func screen(p) -> Vector2:
	return (get_viewport().get_canvas_transform() * Vector2(p.x, p.y)) * out_scale

func visible_pt(_p) -> bool:
	return true

func set_quality(lo: bool) -> void:
	low = lo
	fx.low = lo
	deco.visible = true

# ---------- kurulum ----------
func _make_glow() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(.35, Color(1, 1, 1, .45))
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(.5, .5)
	tx.fill_to = Vector2(1, .5)
	tx.width = 128
	tx.height = 128
	return tx

func _build_ground() -> void:
	ground = ColorRect.new()
	ground.position = Vector2.ZERO
	ground.size = Vector2((GroundData.NX - 1) * 32, (GroundData.NY - 1) * 32)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://src/view/shaders/ground.gdshader")
	ground_mat.set_shader_parameter("atlas", load("res://assets/2d/ground.png"))
	ground_mat.set_shader_parameter("data", GroundData.texture(world))
	ground.material = ground_mat
	add_child(ground)

class DecoChunk extends Node2D:
	var items: Array = []
	func _draw() -> void:
		for it in items:
			Sheets.draw_prop(self, it[0], Vector2(it[1], it[2]), it[3], it[4])

const TIER_TINT := [Color(1, 1, 1), Color(1.06, .97, .78), Color(.82, .8, .9), Color(.62, .48, .44)]
const ICE_TINT := Color(.86, .95, 1.18)

func _deco_name(d: Dictionary) -> String:
	var k: float = d.k
	var v: float = d.v
	var i := int(v * 9.0) % 9
	match int(d.t):
		0:
			if k < .42:
				return ("fls%d" if v < .55 else "flw%d") % i
			if k < .58:
				return "bush%d" % (i % 6)
			if k < .66:
				return "mush%d" % (i % 3)
			if k < .86:
				return "reed%d" % (2 + i % 3)
			return "rock_g_tiny" if v < .6 else "rock_g_small"
		1:
			if k < .38:
				return "reed%d" % (i % 5)
			if k < .58:
				return "rock_b_tiny" if v < .5 else "rock_b_small"
			if k < .72:
				return "bush%d" % (i % 6)
			if k < .82:
				return "flw%d" % [5, 6, 7][i % 3]
			return "rock_b_flat"
		2:
			if k < .38:
				return "rock_s_tiny" if v < .5 else "rock_s_small"
			if k < .52:
				return "mush%d" % (6 + i % 3)
			if k < .58:
				return "grave%d" % (i % 3)
			return "reed%d" % (i % 5)
	if k < .5:
		return "rock_g_tiny" if v < .5 else "rock_g_small"
	return "mush%d" % (6 + i % 3)

func _build_deco() -> void:
	var chunks := {}
	for d in world.deco:
		var key := Vector2i(int(d.x / 512), int(d.y / 512))
		if not chunks.has(key):
			var c := DecoChunk.new()
			deco.add_child(c)
			chunks[key] = c
		var nm := _deco_name(d)
		chunks[key].items.append([nm, d.x, d.y, 1.0, ICE_TINT if d.get("ice", false) else TIER_TINT[int(d.t)]])
	for c in chunks.values():
		c.items.sort_custom(func(a, b): return a[2] < b[2])
		c.queue_redraw()

func _tree_name(tr: Dictionary) -> String:
	var v: float = tr.v
	var i := int(v * 97.0)
	match int(tr.t):
		0:
			if v < .58:
				return "oak%d" % (i % 6)
			if v < .78:
				return "dark%d" % (i % 3)
			return "pine%d" % (i % 4)
		1:
			if v < .62:
				return "aut%d" % (i % 6)
			if v < .82:
				return "oak%d" % (i % 6)
			return "pine%d" % (i % 4)
		2:
			if v < .45:
				return "bare%d" % (i % 3)
			if v < .72:
				return "pine%d" % (i % 4)
			if v < .9:
				return "dead0"
			return "stump"
	if v < .55:
		return "wither"
	if v < .85:
		return "dead0"
	return "bare%d" % (i % 3)

func _add(n: Node2D, x: float, y: float, parent: Node = null) -> Node2D:
	n.position = Vector2(x, y)
	(parent if parent else ys).add_child(n)
	return n

func _build_scenery() -> void:
	for tr in world.trees:
		var nm := _tree_name(tr)
		var s := Sheets.prop(nm)
		var tn := int(tr.t)
		if tn >= 2 and not nm.begins_with("bare") and nm != "wither":
			s.modulate = TIER_TINT[tn]
		elif tn == 3:
			s.modulate = Color(.8, .66, .62)
		if tr.get("ice", false):
			s.modulate = ICE_TINT
		_add(s, tr.x, tr.y)
		_cull_add(s, tr.x, tr.y)
		var sz := Sheets.prop_size(nm)
		var rec := {"node": s, "x": tr.x, "y": tr.y, "w": sz.x, "h": sz.y}
		trees.append(rec)
		var key := Vector2i(int(tr.x / 200), int(tr.y / 200))
		if not tree_grid.has(key):
			tree_grid[key] = []
		tree_grid[key].append(rec)
	for r in world.rocks:
		var setk: String = ["g", "b", "s", "g"][int(r.t)]
		var s: float = r.s
		var kind := "small" if s < .85 else ("flat" if s < 1.0 else ("round" if s < 1.2 else ("tall" if s < 1.35 else "big")))
		var sp := Sheets.prop("rock_%s_%s" % [setk, kind])
		if int(r.t) == 3:
			sp.modulate = Color(.62, .52, .5)
		if r.get("ice", false):
			sp.modulate = ICE_TINT
		_add(sp, r.x, r.y)
		_cull_add(sp, r.x, r.y)
	for l in world.lava:
		static_lights.append({"p": Vector2(l.x, l.y), "r": l.r * 2.2, "c": Color(1, .45, .12), "k": "lava"})

func _build_town() -> void:
	var oba_mat := Sheets.key_mat(Color(DB.RACES[1].col))
	for h in world.houses:
		if int(h.v) == 3:
			var y := Sheets.prop("yurt")
			y.material = oba_mat
			_add(y, h.x, h.y + h.hd)
		else:
			_add(Sheets.prop("house%d" % h.v), h.x, h.y + h.hd)
	# ahşap çit (palisat) ve ırk renginde bayraklı kapı kuleleri
	for tw in world.towns:
		var C := Vector2(tw.x, tw.y)
		var R: float = tw.r
		var a := 0.0
		var step := 12.0 / R
		while a < TAU:
			if not world.is_gate_angle(a):
				var p := C + Vector2(cos(a), sin(a)) * R
				_add(Sheets.prop("palisade"), p.x, p.y + 4)
			a += step
		var mat := Sheets.key_mat(DB.town_col(tw))
		for g in World.ROADS:
			for sd in [-1, 1]:
				var b: float = g + sd * (.2 * DB.TOWN_R / R)
				var p := C + Vector2(cos(b), sin(b)) * R
				var gt := Sheets.prop("gatetower")
				gt.material = mat
				_add(gt, p.x, p.y + 6)
	# köy ve meydan süsleri (yerleri World.props'ta; çarpışma da oradan)
	for pr in world.props:
		var sp := Sheets.prop(pr.k, float(pr.get("sc", 1.0)))
		if pr.get("mat", "") == "oba":
			sp.material = oba_mat
		_add(sp, pr.x, pr.y)
		if pr.has("light"):
			static_lights.append({"p": Vector2(pr.x, pr.y - float(pr.ly)), "r": float(pr.light), "c": pr.lc, "k": "lamp"})
		if pr.get("fire", false):
			fires.append(sp)
		if pr.has("flag"):
			var fp := Polygon2D.new()
			fp.color = Color("#ff7a3d") if pr.flag == "main" else Color(DB.RACES[1].col)
			sp.add_child(fp)
			flags.append(fp)
			if pr.flag == "main":
				flag = fp
	# köylüler
	for n in world.npcs:
		var amb: bool = n.get("amb", false)
		var ac := Actor.new().setup(n.get("sheet", n.id + ("_g" if int(n.get("r", 0)) == 1 else "")), 1.0 if amb else 1.12)
		if amb:
			ac.mat.set_shader_parameter("key_col", Color(DB.RACES[int(n.get("r", 0))].col).darkened(.3))
		_add(ac, n.x, n.y)
		npc_nodes.append({"node": ac, "n": n})
	for an in world.anit:
		var anode := Anit.new()
		_add(anode, an.x, an.y)
		static_lights.append({"p": Vector2(an.x, an.y - 110), "r": 170.0, "c": Color(.5, .85, 1), "k": "lamp"})

func _build_extras() -> void:
	for o in world.onguns:
		var on := Sheets.prop("ongun")
		var om := Sheets.key_mat(Color(DB.RACES[o.own0].col))
		on.material = om
		_add(on, o.x, o.y)
		og_nodes.append({"spr": on, "mat": om})
		static_lights.append({"p": Vector2(o.x, o.y - 50), "r": 120.0, "c": Color(.8, .7, 1), "k": "og%d" % o.id})
	for v in world.veins:
		var s := Sheets.prop("ore_" + v.k, 1.7)
		_add(s, v.x, v.y)
		vein_nodes[v.id] = s
	# savaş meydanı
	war_node = Node2D.new()
	var wp := Vector2(world.warp.x, world.warp.y)
	var a := 0.0
	while a < TAU:
		var k := int(a / TAU * 6.0)
		var mid := fposmod(a, TAU / 6.0)
		if mid > .14:
			var p := wp + Vector2(cos(a), sin(a)) * 165
			_add(Sheets.prop("palisade"), p.x, p.y + 4)
		a += 12.0 / 165.0
	static_lights.append({"p": wp, "r": 220.0, "c": Color(1, .6, .3), "k": "lamp"})

func _build_dungeon() -> void:
	if dungeon != null:
		dungeon.visible = true
		return
	dungeon = Node2D.new()
	dungeon.y_sort_enabled = true
	ys.add_child(dungeon)
	var G: Dictionary = world.dg
	var h: float = G.h
	var x0: float = G.x - h
	var y0: float = G.y - h
	var x := x0 - 32
	while x < x0 + 2 * h + 32:
		var w := Sheets.prop("dwall")
		_add(w, x, y0 + 2, dungeon)
		x += 96
	for i in 6:
		var tx: float = x0 + 70 + i * (2 * h - 140) / 5.0
		_add(Sheets.prop("torch"), tx, y0 - 2, dungeon)
		static_lights.append({"p": Vector2(tx, y0 - 60), "r": 190.0, "c": Color(1, .6, .3), "k": "dg"})
	for p in [[-360, 300, "barrels"], [-320, 350, "crates"], [350, 330, "rock_s_round"], [360, -330, "grave1"],
		[-350, -330, "grave0"], [330, -350, "seal3"], [-200, 0, "rock_s_tall"], [200, 0, "rock_s_tall"], [0, -300, "seal1"]]:
		_add(Sheets.prop(p[2]), G.x + p[0], G.y + p[1], dungeon)
	for p in [[-260, -260], [260, -260], [-260, 260], [260, 260]]:
		static_lights.append({"p": Vector2(G.x + p[0], G.y + p[1]), "r": 160.0, "c": Color(.7, .5, 1), "k": "dg"})

# ---------- eşitleme ----------
func _node_for(id, make: Callable) -> Node2D:
	if nodes.has(id):
		return nodes[id].node
	var n: Node2D = make.call()
	ys.add_child(n)
	nodes[id] = {"node": n, "seen": true, "swing": 0.0}
	return n

func on_event(kind: String, d: Dictionary) -> void:
	match kind:
		"burst":
			fx.burst(d)
		"fx":
			fx.spawn(d)
		"shake":
			shake_t = maxf(shake_t, d.v)
		"die":
			if nodes.has(d.id):
				var rec: Dictionary = nodes[d.id]
				nodes.erase(d.id)
				var n: Node2D = rec.node
				if n is Actor:
					n.mat.set_shader_parameter("flash", 0.0)
					n.play_once("hurt", .55, true)
				dying.append({"node": n, "t": 1.1})
		"hit":
			if nodes.has(d.id):
				var n: Node2D = nodes[d.id].node
				var now := Time.get_ticks_msec()
				if n is Actor and now - int(_hit_cd.get(d.id, 0)) > 600:
					_hit_cd[d.id] = now
					var tw := create_tween()
					tw.tween_property(n.spr, "position", Vector2(0, -3), .05)
					tw.tween_property(n.spr, "position", Vector2.ZERO, .08)
		"stone_break":
			if nodes.has(d.id):
				nodes[d.id].node.queue_free()
				nodes.erase(d.id)
		"dungeon":
			if d.on:
				_build_dungeon()
			elif dungeon:
				dungeon.visible = false

func _atk_for(ac: Actor, name: String = "") -> String:
	if name != "":
		if "Ranged" in name and ac.has_anim("shoot"):
			return "shoot"
		if "Spellcast" in name and ac.has_anim("spellcast"):
			return "spellcast"
	for a in ["slash", "thrust", "spellcast", "shoot"]:
		if ac.has_anim(a):
			return a
	return ""

func _play_atk(ac: Actor, name := "") -> void:
	var a := _atk_for(ac, name)
	if a != "":
		ac.play_once(a, ATK_T.get(a, .4) * (1.25 if ac.wolf else 1.0))

func _style(ac: Actor, o: Dictionary) -> void:
	ac.mat.set_shader_parameter("sat", o.get("sat", 1.0))
	ac.mat.set_shader_parameter("tint", o.get("tint", Color(1, 1, 1)))
	ac.mat.set_shader_parameter("glow_col", o.get("glow", Color(0, 0, 0, 0)))

func _make_mob(m: Dictionary) -> Actor:
	if m.type == "asker":
		var rc: int = int(m.get("race", 1 - int(sim.P.race) if sim.P != null else 1))
		var mv: String = String(m.get("vis", ""))
		var ac := _class_actor(int(m.cls), int(m.ban), rc, int(m.get("gen", 0)), mv if mv != "" else DB.def_wpn(int(m.cls), rc, int(m.lv) / 8))
		_style(ac, {"tint": Color(.92, .9, .86)})
		return ac
	var spec: Array = MOB.get(m.type, ["haydut", 1.0, {}])
	var ac2 := Actor.new().setup(spec[0], spec[1])
	_style(ac2, spec[2])
	return ac2

func _class_actor(cls: int, ban: int, race := 0, gen := 0, vis := "") -> Actor:
	var ac := Actor.new().setup(DB.sheet(cls, race, gen))
	ac.mat.set_shader_parameter("key_col", Color(DB.BANNERS[ban].col))
	ac.set_weapon(vis if vis != "" else DB.def_wpn(cls, race))
	return ac

func _ride(ac: Actor, on: bool) -> void:
	ac.stand = "sit" if on and ac.has_anim("sit") else "walk"
	ac.lift = 17.0 if on else 0.0
	ac.shadow_r = 0.0 if on else 12.0 * ac.sc
	ac.queue_redraw()

func _mount_actor() -> Actor:
	var m := Actor.new().setup("wolf", 1.35)
	_style(m, {"tint": Color(.8, .74, .7)})
	return m

func sync(dt: float) -> void:
	_cull_update()
	t += dt
	labels.clear()
	act_p = null
	for k in nodes:
		nodes[k].seen = false
	var P = sim.P
	var live: bool = sim.started and P != null
	var act_a := ""
	if live and P.dead <= 0:
		var ca = sim.cur_action()
		if ca != null:
			act_a = String(ca.a)
	var in_dg: bool = sim.dg != null
	if in_dg != _last_dg:
		_last_dg = in_dg
		_cam_init = false
	var ref := Vector2(P.x, P.y) if live else cam.position
	# oyuncu
	if live:
		var pk: int = P.cls * 100 + int(P.race) * 10 + int(P.gen)
		if player_node == null or player_cls != pk:
			if player_node:
				player_node.queue_free()
			player_node = _class_actor(P.cls, P.ban, int(P.race), int(P.gen))
			player_cls = pk
			ys.add_child(player_node)
		var pn := player_node
		pn.visible = true
		pn.mat.set_shader_parameter("key_col", Color(DB.BANNERS[P.ban].col))
		var e: Dictionary = P.eq
		if e.get("sil") != null:
			pn.set_weapon(String(e.sil.get("vis", DB.def_wpn(P.cls, int(P.race)))))
		var gr: int = e.zir.r if e.get("zir") != null else 0
		if e.get("sil") != null:
			gr = maxi(gr, int(e.sil.r))
		var gc: Color = RAR_GLOW[clampi(gr, 0, 3)]
		if e.get("sil") != null and int(e.sil.get("p", 0)) >= 7:
			gc = Color(DB.BANNERS[P.ban].col)
			gc.a = .7
		gc.a *= .55 + .25 * sin(t * 4.0)
		pn.mat.set_shader_parameter("glow_col", gc)
		pn.position = Vector2(P.x, P.y)
		pn.face(P.face)
		if P.mount:
			if mount_node == null:
				mount_node = _mount_actor()
				ys.add_child(mount_node)
			mount_node.visible = true
			mount_node.position = pn.position - Vector2(0, 1)
			mount_node.face(P.face)
			mount_node.step(dt, P.moving == 1, 1.5)
			if pn.stand != "sit":
				_ride(pn, true)
		else:
			if mount_node:
				mount_node.visible = false
			if pn.stand == "sit":
				_ride(pn, false)
		if P.dead > 0:
			if pn.once != "hurt":
				pn.play_once("hurt", .55, true)
		else:
			if pn.once == "hurt":
				pn.once = ""
			if P.fa != "" and sim.t - P.faS < .05:
				_play_atk(pn, P.fa)
				P.fa = ""
		pn.step(dt, P.moving == 1 and P.dead <= 0, P.st.spd / 205.0)
		pn.mat.set_shader_parameter("flash", .55 if P.hurt > 0 else 0.0)
		var blink: bool = P.ivt > 0 and P.dead <= 0 and fmod(sim.t, .2) < .1 and P.ivt < 1.9
		pn.mat.set_shader_parameter("alpha", .35 if blink else 1.0)
		flag.color = Color(DB.BANNERS[P.ban].col)
		if String(P.get("title", "")) != "" and sim.dg == null:
			labels.append({"p": Vector2(P.x, P.y - pn.height - pn.lift - 4), "t": "«" + String(P.title) + "»", "c": "#ffd34d"})
	elif player_node:
		player_node.visible = false
		if mount_node:
			mount_node.visible = false
	_wave_flag()
	# evcil hayvan
	if sim.pet != null:
		var pdef: Array = DB.PETS[int(sim.pet.race)][int(sim.pet.k)]
		var pkey: String = str(sim.pet.id)
		if pet_node != null and pet_node.get_meta("pk", "") != pkey:
			pet_node.queue_free()
			pet_node = null
		if pet_node == null:
			pet_node = Actor.new().setup("pet_" + pdef[0], pdef[4])
			pet_node.set_meta("pk", pkey)
			if int(sim.pet.r) > 0:
				var gc: Color = Color(DB.PET_R[int(sim.pet.r)].c)
				gc.a = .45
				pet_node.mat.set_shader_parameter("glow_col", gc)
			ys.add_child(pet_node)
		pet_node.visible = true
		pet_node.position = Vector2(sim.pet.x, sim.pet.y)
		pet_node.face(sim.pet.face)
		pet_node.step(dt, sim.pet.moving == 1, 1.5)
	elif pet_node:
		pet_node.visible = false
	# canavarlar: ad yalnız boss, asker ve en yakındaki canavarda; diğerlerinde ince can çubuğu
	var near_id = null
	if live:
		var nb := 200.0 * 200.0
		for m in sim.mobs:
			if not m.dead and m.hp > 0:
				var q: float = (m.x - P.x) * (m.x - P.x) + (m.y - P.y) * (m.y - P.y)
				if q < nb:
					nb = q
					near_id = m.id
	for m in sim.mobs:
		if m.dead:
			continue
		var d2: float = (m.x - ref.x) * (m.x - ref.x) + (m.y - ref.y) * (m.y - ref.y)
		if d2 > 1600.0 * 1600.0 and not nodes.has(m.id):
			continue
		if d2 > 2000.0 * 2000.0:
			continue
		var ac: Actor = _node_for(m.id, func(): return _make_mob(m))
		var rec: Dictionary = nodes[m.id]
		rec.seen = true
		ac.position = Vector2(m.x, m.y)
		ac.face(m.face)
		if m.type == "ejder":
			ac.lift = 16.0 + sin(t * 3.0) * 6.0
		var sw: float = m.get("swing", 0.0)
		if sw > rec.swing + .01 and sw > .2:
			_play_atk(ac)
		rec.swing = sw
		var sp: float = m.spd / 140.0 * (2.0 if m.charge != null else 1.0)
		ac.step(dt, m.get("moving", 0) == 1, sp)
		ac.mat.set_shader_parameter("flash", .6 if m.hit > 0 else 0.0)
		# element durumları: donmuş mavi, zehirli yeşil, yanan turuncu, şoklu sarı parıltı
		var stc := ""
		if float(m.get("frz", 0.0)) > 0:
			stc = "frz"
		elif float(m.get("psn_t", 0.0)) > 0:
			stc = "psn"
		elif float(m.get("brn_t", 0.0)) > 0:
			stc = "brn"
		elif float(m.get("shk", 0.0)) > 0:
			stc = "shk"
		if not rec.has("glow0"):
			rec["glow0"] = ac.mat.get_shader_parameter("glow_col")
			rec["stc"] = ""
		if stc != "" or rec.stc != "":
			var gc = rec.glow0
			match stc:
				"frz": gc = Color(.55, .85, 1, .85)
				"psn": gc = Color(.55, .95, .4, .5 + .2 * sin(t * 6.0))
				"brn": gc = Color(1, .55, .2, .5 + .25 * sin(t * 9.0))
				"shk": gc = Color(1, .92, .35, .35 + .35 * float(fmod(t, .2) < .1))
			ac.mat.set_shader_parameter("glow_col", gc)
			rec.stc = stc
		var named: bool = m.boss or m.type == "asker" or m.id == near_id
		if live and d2 < 900.0 * 900.0 and (named or m.hp < m.maxHp):
			var lab := {"p": Vector2(m.x, m.y - ac.height - ac.lift - 6), "t": (m.name + " " + str(m.lv)) if named else "", "c": _lv_col(m.lv), "boss": m.boss, "raid": m.raid}
			if m.hp < m.maxHp or m.boss:
				lab["hp"] = float(m.hp) / m.maxHp
			labels.append(lab)
	# mühür taşları
	for s in sim.stones:
		var sn: Node2D = _node_for(s.id, func():
			var n := Node2D.new()
			var sp := Sheets.prop("seal%d" % (int(s.lv) % 4), 1.15)
			sp.material = Sheets.key_mat(Color.WHITE)
			n.add_child(sp)
			n.set_meta("spr", sp)
			return n)
		nodes[s.id].seen = true
		var lift: float = s.fall * 300.0 if s.fall > 0 else 0.0
		sn.position = Vector2(s.x, s.y)
		var spr: Sprite2D = sn.get_meta("spr")
		spr.position = Vector2(0, -lift)
		var warn: float = 1.0 - clampf(s.pulse, 0, 1.5) / 1.5 if s.hp < s.maxHp else 0.0
		var sm: ShaderMaterial = spr.material
		sm.set_shader_parameter("flash", .6 if s.hit > 0 else warn * .35)
		sm.set_shader_parameter("glow_col", Color(.75, .45, 1, .5 + .4 * sin(t * 3.0)))
		if live and Vector2(s.x, s.y).distance_to(ref) < 900 and s.fall <= 0:
			var sl := {"p": Vector2(s.x, s.y - 86), "t": "Mühür Taşı " + str(s.lv), "c": "#d6a6ff"}
			if s.hp < s.maxHp:
				sl["hp"] = float(s.hp) / s.maxHp
			labels.append(sl)
	# sandıklar
	for c in sim.chests:
		var cn: Node2D = _node_for(c.id, func(): return Sheets.prop("chest", 1.3))
		nodes[c.id].seen = true
		cn.position = Vector2(c.x, c.y)
		if live and Vector2(c.x, c.y).distance_to(ref) < 380:
			labels.append({"p": Vector2(c.x, c.y - 50), "t": "Hazine Sandığı", "c": "#f2c94c"})
	if sim.dg != null and sim.dg.chest != null:
		var gn: Node2D = _node_for("dgchest", func(): return Sheets.prop("chest_gold", 1.6))
		nodes["dgchest"].seen = true
		gn.position = Vector2(sim.dg.chest.x, sim.dg.chest.y)
		labels.append({"p": gn.position - Vector2(0, 60), "t": "Altın Sandık", "c": "#f2c94c"})
	# paralı askerler
	for m in sim.mercs:
		var mn: Actor = _node_for(m.id, func():
			var ac := _class_actor(m.d.cls, P.ban, int(P.race), randi() % 2)
			_style(ac, {"tint": Color(1, .95, .88)})
			return ac)
		var rec: Dictionary = nodes[m.id]
		rec.seen = true
		mn.position = Vector2(m.x, m.y)
		mn.face(m.face)
		var sw2: float = m.get("swing", 0.0)
		if sw2 > rec.swing + .01 and sw2 > .2:
			_play_atk(mn)
		rec.swing = sw2
		mn.step(dt, m.get("moving", 0) == 1, 1.2)
		labels.append({"p": Vector2(m.x, m.y - mn.height - 6), "t": m.d.n + " · " + str(ceili(m.t / 60.0)) + " dk", "c": "#bfe6ff"})
	# yapay zekâ oyuncular
	if live and not in_dg:
		for b in sim.bots:
			if absf(b.x - P.x) > 900 or absf(b.y - P.y) > 1100:
				continue
			var key: String = "bot%d" % int(b.id)
			var bn: Actor = _node_for(key, func(): return _class_actor(int(b.cls), int(b.ban), int(b.race), int(b.gen), String(b.vis)))
			var rec: Dictionary = nodes[key]
			rec.seen = true
			bn.position = Vector2(b.x, b.y)
			bn.face(b.face)
			if sim.t - float(b.faT) < .05 and not bn.busy():
				_play_atk(bn)
			bn.step(dt, int(b.moving) == 1, 1.0)
			var bd2: float = (b.x - P.x) * (b.x - P.x) + (b.y - P.y) * (b.y - P.y)
			if bd2 < 300.0 * 300.0:
				labels.append({"p": Vector2(b.x, b.y - bn.height - 6), "t": sim.bot_tag(b) + " Lv." + str(b.lv), "c": DB.BANNERS[int(b.ban)].col})
	# diğer oyuncular
	if net != null and live:
		for id in net.others:
			var o: Dictionary = net.others[id]
			var key: String = "net%d" % id
			var lk: PackedStringArray = str(o.look).split("|")
			var ogen: int = int(lk[4]) if lk.size() > 5 else 0
			var sig: String = "%d|%d|%d|%d" % [o.cls, o.ban, o.get("race", 0), ogen]
			if nodes.has(key) and nodes[key].get("sig", "") != sig:
				nodes[key].node.queue_free()
				nodes.erase(key)
			var on: Actor = _node_for(key, func(): return _class_actor(o.cls, o.ban, int(o.get("race", 0)), ogen))
			if lk.size() > 5 and lk[5] != "" and Sheets.wpn_idx.has(lk[5]):
				on.set_weapon(lk[5])
			var rec: Dictionary = nodes[key]
			rec["sig"] = sig
			rec.seen = true
			var vis: bool = (o.dg == 1) == in_dg
			on.visible = vis
			on.position = Vector2(o.x, o.y)
			on.face(o.f)
			var gcol := Color(0, 0, 0, 0)
			if lk.size() > 1:
				gcol = RAR_GLOW[clampi(int(lk[1]), 0, 3)]
			on.mat.set_shader_parameter("glow_col", gcol)
			if o.mnt:
				var mk: String = "netm%d" % id
				var mo: Actor = _node_for(mk, _mount_actor)
				nodes[mk].seen = true
				mo.visible = vis
				mo.position = on.position - Vector2(0, 1)
				mo.face(o.f)
				mo.step(dt, o.mv == 1, 1.5)
				if on.stand != "sit":
					_ride(on, true)
			elif on.stand == "sit":
				_ride(on, false)
			if net.act_recent(o) and o.act != "" and not on.busy():
				_play_atk(on, o.act)
			on.step(dt, o.mv == 1, 1.0)
			if vis:
				labels.append({"p": Vector2(o.x, o.y - on.height - on.lift - 6), "t": ("[" + String(o.get("clan", "")) + "] " if String(o.get("clan", "")) != "" else "") + o.name + " Lv." + str(o.lv), "c": DB.BANNERS[o.ban].col, "hp": o.hp / o.mhp, "npc": true})
	# temizlik
	var gone := []
	for k in nodes:
		if not nodes[k].seen:
			gone.append(k)
	for k in gone:
		nodes[k].node.queue_free()
		nodes.erase(k)
	var still := []
	for d in dying:
		d.t -= dt
		if d.t <= 0:
			d.node.queue_free()
		else:
			if d.node is Actor:
				d.node.step(dt, false)
			d.node.modulate.a = clampf(d.t / .5, 0, 1)
			still.append(d)
	dying = still
	# köylüler
	for e in npc_nodes:
		var n: Actor = e.node
		n.visible = not in_dg
		n.position = Vector2(e.n.x, e.n.y)
		if e.n.has("face"):
			n.face(e.n.face)
		n.step(dt, int(e.n.get("moving", 0)) == 1, .55)
		var nd: float = U.dist(e.n, P) if live else 9999.0
		if nd < 460:
			var shop: bool = not e.n.get("amb", false)
			var me: bool = act_a == "talk:" + String(e.n.id)
			if me:
				act_p = Vector2(e.n.x, e.n.y - n.height - 6)
			else:
				labels.append({"p": Vector2(e.n.x, e.n.y - n.height - 6), "t": e.n.name, "c": "#ffe9a8" if shop else "#d8e6c8", "npc": true, "tag": shop})
			if e.n.has("say"):
				labels.append({"p": Vector2(e.n.x, e.n.y - n.height - (36 if me else 26)), "t": e.n.say, "c": "#2a1e14", "say": true})
	# 7.8 yaratık kampları: yakındaki kampın adı ve seviyesi yerde yazar
	if live and not in_dg:
		for sl in world.slots_near(P.x, P.y, 560):
			labels.append({"p": Vector2(sl.x, sl.y + float(sl.r) * .8 + 26), "t": DB.camp_name(sl) + " · Lv." + str(sl.lv),
				"c": DB.camp_col(int(sl.lv), int(P.lv)), "camp": true})
	# köy pazarındaki tezgâhlar
	var seen_st := {}
	for st in sim.stalls:
		var sid: int = int(st.id)
		seen_st[sid] = true
		if not stall_nodes.has(sid):
			var sn := Stall.new()
			sn.col = Color(DB.BANNERS[clampi(int(st.ban), 0, DB.BANNERS.size() - 1)].col)
			sn.seed = sid
			_add(sn, st.x, st.y)
			stall_nodes[sid] = sn
		stall_nodes[sid].visible = not in_dg
		if live and not in_dg and U.hyp(st.x - P.x, st.y - P.y) < 560:
			var spp := Vector2(st.x, st.y - 112)
			if act_a == "stall:" + str(sid):
				act_p = spp
			else:
				labels.append({"p": spp, "t": String(st.title), "c": "#ffe9c2", "sign": true, "me": st.me})
	for sid in stall_nodes.keys():
		if not seen_st.has(sid):
			stall_nodes[sid].queue_free()
			stall_nodes.erase(sid)
	# ışınlanma anıtları
	if live:
		for an in world.anit:
			if act_a == "anit" and int(an.race) == int(P.race) and U.hyp(an.x - P.x, an.y - P.y) < 90:
				act_p = Vector2(an.x, an.y - 150)
			elif U.dist(an, P) < 460:
				labels.append({"p": Vector2(an.x, an.y - 150), "t": "Işınlanma Anıtı", "c": "#9fe0ff", "npc": true, "tag": int(an.race) == int(P.race)})
	# 8.1 Görev Panoları
	if live and not in_dg:
		for bd in world.boards:
			var bp := Vector2(bd.x, bd.y - 70)
			if act_a == "pano" and U.hyp(bd.x - P.x, bd.y - P.y) < 80:
				act_p = bp
			elif U.hyp(bd.x - P.x, bd.y - P.y) < 460:
				labels.append({"p": bp, "t": "Görev Panosu", "c": "#e8d39a", "npc": true, "tag": true})
	# cevher damarları
	for v in world.veins:
		vein_nodes[v.id].visible = v.cd <= 0
		if live and v.cd <= 0 and U.dist(v, P) < 170:
			labels.append({"p": Vector2(v.x, v.y - 50), "t": DB.MATS[v.k][0], "c": DB.MATS[v.k][1]})
	for o in sim.ong:
		var gn: Dictionary = og_nodes[int(o.id)]
		var oc := Color(DB.RACES[int(o.own)].col)
		gn.mat.set_shader_parameter("key_col", oc)
		gn.mat.set_shader_parameter("glow_col", Color(oc.r, oc.g, oc.b, .35 + .25 * sin(t * 3.0)) if o.raid != null or o.cap > 0 else Color(0, 0, 0, 0))
		if live and U.dist(o, P) < 520:
			var lab: String = o.name + " Ongunu · " + DB.RACES[int(o.own)].name
			if o.raid != null:
				lab += " · baskın " + str(int(o.raid.t)) + " sn"
			labels.append({"p": Vector2(o.x, o.y - 112), "t": lab, "c": oc.lightened(.25).to_html(), "npc": true})
	if fires.size() > 0:
		for f in fires:
			var r: Array = Sheets.props["fire%d" % (int(t * 8.0) % 4)]
			f.region_rect = Rect2(r[0], r[1], r[2], r[3])
	if sim.war != null and live and U.dist(world.warp, P) < 1200:
		labels.append({"p": Vector2(world.warp.x, world.warp.y - 130), "t": "Savaş Meydanı · bayrak %" + str(int(sim.war.cap)), "c": "#ffb35c"})
	if sim.dg != null:
		var pt = sim.dg.portal if sim.dg.portal != null else sim.dg.exit
		if pt != null:
			labels.append({"p": Vector2(pt.x, pt.y - 90), "t": "Kapı" if sim.dg.portal != null else "Çıkış", "c": "#d6a6ff"})
	if live:
		_fade_trees(P)
	fx.process(dt)
	under.queue_redraw()
	over.queue_redraw()
	lights.queue_redraw()
	ground_mat.set_shader_parameter("t", t)
	_update_light()
	_update_cam(dt)

func _lv_col(lv: int) -> String:
	if sim.P == null:
		return "#ffffff"
	var d: int = lv - sim.P.lv
	return "#9a96a0" if d <= -6 else ("#ffffff" if d <= 2 else ("#ffb35c" if d <= 5 else "#ff5a4a"))

## Oyuncu bir ağacın arkasındaysa ağacı saydamlaştır.
func _fade_trees(P) -> void:
	for f in faded:
		f.node.modulate.a = 1.0
	faded.clear()
	var gx := int(P.x / 200)
	var gy := int(P.y / 200)
	for i in range(gx - 1, gx + 2):
		for j in range(gy - 1, gy + 2):
			for tr in tree_grid.get(Vector2i(i, j), []):
				if P.y < tr.y - 4 and P.y > tr.y - tr.h + 10 and absf(P.x - tr.x) < tr.w * .45:
					tr.node.modulate.a = .45
					faded.append(tr)

func _wave_flag() -> void:
	for f in flags:
		_wave_one(f)

func _wave_one(fl: Polygon2D) -> void:
	var pts := PackedVector2Array()
	var top := -116.0
	var L := 40.0
	var Hh := 26.0
	var n := 8
	for i in n + 1:
		var u := float(i) / n
		pts.append(Vector2(6 + u * L, top + sin(t * 4.0 - u * 4.0) * 3.0 * u))
	for i in range(n, -1, -1):
		var u := float(i) / n
		pts.append(Vector2(6 + u * L, top + Hh + sin(t * 4.0 - u * 4.0) * 3.0 * u - u * 3))
	fl.polygon = pts

# ---------- ek çizimler ----------
func _draw_under() -> void:
	var ci := under
	fx.draw_under()
	var P = sim.P
	# ganimet
	for d in sim.drops:
		var p := Vector2(d.x, d.y)
		var bob: float = sin(t * 3.0 + d.x) * 2.0 - 4.0 - d.z * .5
		ci.draw_set_transform(p + Vector2(0, 1), 0, Vector2(1, .4))
		ci.draw_circle(Vector2.ZERO, 7, Color(0, 0, 0, .3))
		ci.draw_set_transform(Vector2.ZERO)
		var c := p + Vector2(0, bob - 6)
		match d.type:
			"gold":
				for k in 3:
					var q := c + Vector2(-4 + k * 4, 2 - k * 2)
					ci.draw_circle(q, 4.5, Color("#7a5a10"))
					ci.draw_circle(q, 3.6, Color("#ffd34d"))
					ci.draw_circle(q - Vector2(1, 1), 1.4, Color("#fff4b0"))
			"item":
				var rc := Color(DB.RAR[d.v.r].c)
				ci.draw_circle(c, 10, Color(rc.r, rc.g, rc.b, .25 + .1 * sin(t * 5)))
				ci.draw_rect(Rect2(c.x - 6, c.y - 6, 12, 11), Color("#4a3020"))
				ci.draw_rect(Rect2(c.x - 5, c.y - 5, 10, 9), Color("#8a6038"))
				ci.draw_rect(Rect2(c.x - 6, c.y - 8, 12, 3), rc)
			"hp", "mp":
				var bc := Color("#ff4a4a") if d.type == "hp" else Color("#4a7aff")
				ci.draw_rect(Rect2(c.x - 2, c.y - 9, 4, 4), Color("#d8d0c0"))
				ci.draw_circle(c, 5.5, Color("#2a1a1a"))
				ci.draw_circle(c, 4.5, bc)
				ci.draw_circle(c - Vector2(1.5, 1.5), 1.5, Color(1, 1, 1, .7))
			"mat":
				var mc := Color(DB.MATS[d.v][1])
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(6, 0), c + Vector2(0, 7), c + Vector2(-6, 0)]), mc)
				ci.draw_polyline(PackedVector2Array([c + Vector2(0, -7), c + Vector2(6, 0), c + Vector2(0, 7), c + Vector2(-6, 0), c + Vector2(0, -7)]), Color(0, 0, 0, .6), 1.0)
			_:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 0), c + Vector2(0, 8), c + Vector2(-6, 0)]), Color("#d6a6ff"))
	# boss uyarıları
	for m in sim.mobs:
		if not m.boss or m.dead:
			continue
		if m.charge != null and m.charge.pre > 0 and P != null:
			var a := atan2(P.y - m.y, P.x - m.x)
			var L := 520.0
			ci.draw_set_transform(Vector2(m.x, m.y), a, Vector2.ONE)
			ci.draw_rect(Rect2(0, -m.r, L, m.r * 2), Color(1, .2, .15, .3 + .15 * sin(t * 12)))
			ci.draw_set_transform(Vector2.ZERO)
		if m.swv != null:
			var f: float = 1.0 - m.swv.t / .9
			var r: float = 195.0 * (.3 + .7 * f)
			ci.draw_circle(Vector2(m.x, m.y), r, Color(.75, .48, 1, .14 + .14 * f))
			ci.draw_arc(Vector2(m.x, m.y), r, 0, TAU, 48, Color(.75, .48, 1, .5 + .5 * f), 3)
		elif m.blink != null:
			ci.draw_circle(Vector2(m.blink.x, m.blink.y), 140, Color(.75, .48, 1, .18))
			ci.draw_arc(Vector2(m.blink.x, m.blink.y), 140, 0, TAU, 48, Color(.75, .48, 1, .8), 3)
	# ongun ele geçirme ve baskın halkaları
	for o in sim.ong:
		var c0 := Vector2(o.x, o.y)
		if P != null and int(o.own) != int(P.race) and U.dist(o, P) < 400:
			ci.draw_arc(c0, 115, 0, TAU, 48, Color(1, 1, 1, .25), 2)
			if o.cap > 0:
				var pc := Color(DB.RACES[int(P.race)].col)
				ci.draw_arc(c0, 115, -PI / 2, -PI / 2 + TAU * o.cap / 100.0, 48, pc, 6)
		if o.raid != null:
			ci.draw_arc(c0, 130 + sin(t * 6.0) * 6.0, 0, TAU, 48, Color(1, .25, .2, .7), 4)
	# mühür taşı halkası
	for s in sim.stones:
		if s.fall <= 0:
			var r2: float = 46.0 + sin(t * 3.0) * 3.0
			ci.draw_arc(Vector2(s.x, s.y), r2, 0, TAU, 40, Color(.75, .5, 1, .45), 2.5)
	# savaş meydanı halkası
	var wp := Vector2(world.warp.x, world.warp.y)
	var wc := Color("#ffb35c")
	var wa := .25
	if sim.war != null and P != null:
		wc = Color(DB.BANNERS[P.ban].col) if sim.war.cap > 0 else Color("#ffb35c")
		wa = .5 + .4 * sin(t * 4)
	ci.draw_arc(wp, 140, 0, TAU, 64, Color(wc.r, wc.g, wc.b, wa), 5)
	# zindan kapısı
	if sim.dg != null:
		var pt = sim.dg.portal if sim.dg.portal != null else sim.dg.exit
		if pt != null:
			var c2 := Vector2(pt.x, pt.y)
			ci.draw_circle(c2, 44, Color(.55, .35, 1, .25))
			for k in 3:
				var a0 := t * (2.0 + k) + k * 2.1
				ci.draw_arc(c2, 30 + k * 7, a0, a0 + 3.6, 20, Color(.85, .65, 1, .8), 3)
		# zindan kenarları
		var G: Dictionary = world.dg
		var h: float = G.h
		ci.draw_rect(Rect2(G.x - h - 6, G.y - h, 2 * h + 12, 2 * h + 6), Color("#5a5466"), false, 6)
	# olta
	if sim.fish != null:
		var bp := Vector2(sim.fish.bx, sim.fish.by + (sin(t * 18) * 2.0 if sim.fish.ph == "bite" else sin(t * 2) * 1.0))
		if P != null:
			ci.draw_line(Vector2(P.x + 10, P.y - 40), bp, Color(1, 1, 1, .5), 1)
		ci.draw_arc(bp, 9 + sin(t * 3) * 2, 0, TAU, 20, Color(1, 1, 1, .4), 1.5)
		ci.draw_circle(bp, 4, Color("#ff4a3a"))
		ci.draw_circle(bp - Vector2(0, 2), 2, Color.WHITE)

func _draw_over() -> void:
	var ci := over
	fx.draw_over()
	for p in sim.proj:
		var h: float = p.get("h", 30.0) * .9
		var c := Vector2(p.x, p.y - h)
		match p.k:
			"arrow", "earrow":
				var dirv := Vector2(p.vx, p.vy).normalized()
				var col := Color("#e8dcc0") if p.k == "arrow" else Color(p.get("col", "#d0d6de") if p.get("col", "") != "" else "#d0d6de")
				ci.draw_line(c - dirv * 14, c + dirv * 8, Color("#5a3a22"), 2.0)
				ci.draw_line(c + dirv * 4, c + dirv * 10, col, 3.0)
				ci.draw_line(c - dirv * 14, c - dirv * 10, Color("#f4f4f4"), 3.0)
			"orb":
				var R: float = 9.0 if p.get("big", false) else 6.0
				ci.draw_circle(c, R * 2.2, Color(.6, .8, 1, .18))
				ci.draw_circle(c, R, Color("#9fd0ff"))
				ci.draw_circle(c, R * .5, Color(1, 1, 1, .9))
			"flask":
				var hh: float = p.h * .9
				var c3 := Vector2(p.x, p.y - hh)
				ci.draw_set_transform(c3, t * 12.0, Vector2.ONE)
				ci.draw_rect(Rect2(-4, -6, 8, 10), Color("#ff8a2a"))
				ci.draw_rect(Rect2(-2, -9, 4, 3), Color("#d8d0c0"))
				ci.draw_set_transform(Vector2.ZERO)
			"fire":
				ci.draw_circle(c, 16, Color(1, .5, .15, .25))
				ci.draw_circle(c, 9, Color("#ff7a2a"))
				ci.draw_circle(c, 4, Color("#ffe08a"))
			"shade":
				ci.draw_circle(c, 15, Color(.6, .36, 1, .25))
				ci.draw_circle(c, 8, Color("#9a5cff"))
				ci.draw_circle(c, 3, Color(1, 1, 1, .8))

func _draw_lights() -> void:
	var ci := lights
	var L: float = sim.light()
	var night := 1.0 - L
	if sim.dg != null:
		night = 1.0
	var vr := _view_rect().grow(300)
	for l in static_lights:
		if (sim.dg != null) != (l.k == "dg"):
			continue
		if not vr.has_point(l.p):
			continue
		var a: float = (.15 + .85 * night) if l.k == "lava" else night
		if a <= .02:
			continue
		var flick := 1.0 + sin(t * 9.0 + l.p.x) * .05
		var r: float = l.r * flick
		var c: Color = l.c
		c.a = a * (.55 if l.k == "lava" else .65)
		ci.draw_texture_rect(glow_tex, Rect2(l.p - Vector2(r, r), Vector2(r, r) * 2), false, c)
	var P = sim.P
	if P != null and sim.started and night > .05:
		var r2 := 150.0
		ci.draw_texture_rect(glow_tex, Rect2(Vector2(P.x, P.y - 24) - Vector2(r2, r2), Vector2(r2, r2) * 2), false, Color(1, .85, .6, night * .38))
	for p in sim.proj:
		if p.k in ["orb", "fire", "shade"]:
			var col := Color(.5, .75, 1) if p.k == "orb" else (Color(1, .5, .15) if p.k == "fire" else Color(.6, .35, 1))
			col.a = .35 + .4 * night
			ci.draw_texture_rect(glow_tex, Rect2(Vector2(p.x, p.y - 28) - Vector2(60, 60), Vector2(120, 120)), false, col)

func _view_rect() -> Rect2:
	var vs := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - vs / 2, vs)

func _update_light() -> void:
	var L: float = sim.light()
	if sim.dg != null:
		cmod.color = Color(.5, .46, .62)
		return
	var night := Color(.34, .38, .62)
	cmod.color = night.lerp(Color(1, 1, 1), L)

func _update_cam(dt: float) -> void:
	var P = sim.P
	var target := Vector2(DB.AX, DB.AY + 40)
	if sim.started and P != null:
		target = Vector2(P.x, P.y - 24)
	if not _cam_init:
		_cam_p = target
		_cam_init = true
	_cam_p = _cam_p.lerp(target, minf(1.0, dt * 9.0))
	cam.zoom = Vector2.ONE
	var off := Vector2.ZERO
	if shake_t > 0:
		shake_t -= dt
		off = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 6.0 * minf(1.0, shake_t * 5.0)
	cam.position = (_cam_p + off).round()
	if not sim.started:
		cam.position = Vector2(DB.AX + sin(t * .1) * 120, DB.AY + 60)

func clear_tele() -> void:
	pass
