class_name Sheets
## 2D çizim atlaslarını yükler: karakterler (LPC), nesneler ve zemin.

static var chars := {}          # ad -> {tex, anims}
static var props := {}          # ad -> [x, y, w, h, çapa_x, çapa_y]
static var props_tex: Texture2D
static var char_shader: Shader
static var _done := false

static func load_all() -> void:
	if _done:
		return
	_done = true
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/2d/chars/chars.json"))
	for n in j:
		chars[n] = {"tex": load("res://assets/2d/chars/%s.png" % n), "anims": j[n].anims}
	props = JSON.parse_string(FileAccess.get_file_as_string("res://assets/2d/props.json"))
	props_tex = load("res://assets/2d/props.png")
	char_shader = load("res://src/view/shaders/char.gdshader")

## Nesne çizimi: çapası (genelde alt orta) düğüm konumuna denk gelir.
static func prop(name: String, sc := 1.0) -> Sprite2D:
	var r: Array = props[name]
	var s := Sprite2D.new()
	s.texture = props_tex
	s.region_enabled = true
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.centered = false
	s.offset = Vector2(-r[4], -r[5])
	if sc != 1.0:
		s.scale = Vector2(sc, sc)
	return s

static func prop_size(name: String) -> Vector2:
	var r: Array = props[name]
	return Vector2(r[2], r[3])

## Nesneyi bir tuvale doğrudan çizer (yerdeki süsler için).
static func draw_prop(ci: CanvasItem, name: String, p: Vector2, sc := 1.0, col := Color.WHITE) -> void:
	var r: Array = props[name]
	var dst := Rect2(p - Vector2(r[4], r[5]) * sc, Vector2(r[2], r[3]) * sc)
	ci.draw_texture_rect_region(props_tex, dst, Rect2(r[0], r[1], r[2], r[3]), col)

static func key_mat(col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = char_shader
	m.set_shader_parameter("key_col", col)
	return m
