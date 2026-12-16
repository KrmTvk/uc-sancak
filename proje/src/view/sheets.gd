class_name Sheets
## 2D çizim atlaslarını yükler: karakterler (LPC), nesneler ve zemin.

static var chars := {}          # ad -> {tex, anims}
static var props := {}          # ad -> [x, y, w, h, çapa_x, çapa_y]
static var props_tex: Texture2D
static var char_shader: Shader
static var _done := false

static var wpn_idx := {}
static var _wtex := {}

## Silah katmanı (gövdenin arkası "_b", önü "_f"); doku ilk istendiğinde yüklenir.
static func wpn(vis: String):
	if not wpn_idx.has(vis):
		return null
	if not _wtex.has(vis):
		_wtex[vis] = {"tex": load("res://assets/2d/wpn/%s.png" % vis), "anims": wpn_idx[vis].anims}
	return _wtex[vis]

static var _icons: Texture2D
static var _icache := {}

## Silahın çanta simgesi (silah görünümünden üretilmiş).
static func wicon(vis: String):
	if not wpn_idx.has(vis) or not wpn_idx[vis].has("icon"):
		return null
	if not _icache.has(vis):
		if _icons == null:
			_icons = load("res://assets/2d/wpn/icons.png")
		var r: Array = wpn_idx[vis].icon
		var at := AtlasTexture.new()
		at.atlas = _icons
		at.region = Rect2(r[0], r[1], r[2], r[3])
		_icache[vis] = at
	return _icache[vis]

static func load_all() -> void:
	if _done:
		return
	_done = true
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/2d/chars/chars.json"))
	for n in j:
		chars[n] = {"tex": load("res://assets/2d/chars/%s.png" % n), "anims": j[n].anims, "q": j[n].get("q", false)}
	wpn_idx = JSON.parse_string(FileAccess.get_file_as_string("res://assets/2d/wpn/wpn.json"))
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
