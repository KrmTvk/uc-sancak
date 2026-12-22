class_name Actor
extends Node3D
## Animasyonlu model sarmalayıcı: yumuşak geçiş, tek seferlik animasyon, renk tonu, ölçek.

const LOOPS := ["Idle", "Idle_2", "Walking_A", "Running_A", "Walk", "Gallop", "Sit_Floor_Idle", "Block", "Eating"]
static var _cache := {}

var model: Node3D
var ap: AnimationPlayer
var cur := ""
var once_t := 0.0          # tek seferlik animasyon kalan süre
var base := "Idle"
var meshes: Array[MeshInstance3D] = []

static func load_scene(path: String) -> PackedScene:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]

func setup(path: String, sc: float) -> void:
	var ps := load_scene(path)
	model = ps.instantiate()
	model.scale = Vector3.ONE * sc
	add_child(model)
	ap = _find_ap(model)
	_collect(model)
	if ap:
		for a in ap.get_animation_list():
			var anim := ap.get_animation(a)
			anim.loop_mode = Animation.LOOP_LINEAR if a in LOOPS else Animation.LOOP_NONE
		play_base("Idle")

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r:
			return r
	return null

func _collect(n: Node) -> void:
	if n is MeshInstance3D:
		meshes.append(n)
	for c in n.get_children():
		_collect(c)

func has(a: String) -> bool:
	return ap != null and ap.has_animation(a)

## Sürekli animasyon (bekleme, yürüme, koşma)
func play_base(a: String, spd := 1.0) -> void:
	base = a
	if once_t > 0.0 or ap == null:
		return
	if cur != a and has(a):
		ap.play(a, .18, spd)
		cur = a
	elif cur == a:
		ap.speed_scale = spd

## Tek seferlik animasyon (saldırı, beceri, darbe alma)
func play_once(a: String, spd := 1.0, blend := .08) -> float:
	if not has(a):
		return 0.0
	ap.speed_scale = 1.0
	ap.play(a, blend, spd)
	ap.seek(0.0, true)
	cur = a
	var len := ap.get_animation(a).length / maxf(spd, .01)
	once_t = len * .92
	return len

func stop_once() -> void:
	once_t = 0.0
	cur = ""
	play_base(base)

func _process(dt: float) -> void:
	if once_t > 0.0:
		once_t -= dt
		if once_t <= 0.0:
			once_t = 0.0
			cur = ""
			play_base(base)

## Ölüm pozu: animasyon bitince son karede kalsın
func play_death(a: String) -> void:
	if not has(a):
		return
	ap.play(a, .1)
	cur = a
	once_t = 999.0

func revive() -> void:
	once_t = 0.0
	cur = ""
	play_base("Idle")

## Mesh adına göre renk tonu (Goblin teni, beyaz Ak Börü)
func tint(col: Color, name_part := "") -> void:
	for m in meshes:
		if name_part != "" and not String(m.name).contains(name_part):
			continue
		for s in m.mesh.get_surface_count():
			var mat := m.get_active_material(s)
			if mat is StandardMaterial3D:
				var mm: StandardMaterial3D = mat.duplicate()
				mm.albedo_color = mm.albedo_color * col
				m.set_surface_override_material(s, mm)

func hide_mesh(name_part: String) -> void:
	for m in meshes:
		if String(m.name).contains(name_part):
			m.visible = false

## Darbe alınca kısa beyaz parıltı
var _flash_mats := []
func flash() -> void:
	for m in meshes:
		if not m.visible:
			continue
		m.material_overlay = _flash_mat()
	get_tree().create_timer(.09).timeout.connect(func():
		for m in meshes:
			if is_instance_valid(m):
				m.material_overlay = null)

static var _fm: StandardMaterial3D
static func _flash_mat() -> StandardMaterial3D:
	if _fm == null:
		_fm = StandardMaterial3D.new()
		_fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fm.albedo_color = Color(1, 1, 1, .55)
		_fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _fm
