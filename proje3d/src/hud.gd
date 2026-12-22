class_name Hud
extends CanvasLayer
## Arayüz: oyun içi ekran (kendi çizimi, çoklu dokunma), giriş ve karakter ekranı, paneller.

var g: Game
var root: Control
var draw: HudDraw
var screen: Control         # giriş / karakter ekranı
var mode := "start"         # start, create, game
var panel := ""             # açık panelin adı
var phone := false
var safe := {"t": 0.0, "b": 0.0, "l": 0.0, "r": 0.0}
var toasts: Array = []
var banner := {}
var dead_t := 0.0
var map_tex: ImageTexture
var touches := {}
var joy := {"on": false, "c": Vector2.ZERO, "p": Vector2.ZERO, "id": -1}
var hits: Array = []        # [{id, c, r}]
var track_rect := Rect2()
var press_fx := {}          # id -> zaman (basma parıltısı)
var panels: UiP

static var _fonts := {}
static var _icons := {}
static var _wt: ImageTexture

static func font_r() -> Font:
	return _font("FiraSans-SemiBold")
static func font_b() -> Font:
	return _font("FiraSans-Bold")
static func font_t() -> Font:
	return _font("CrimsonText-Bold")
static func _font(n: String) -> Font:
	if not _fonts.has(n):
		var f = load("res://assets/fonts/" + n + ".ttf")
		_fonts[n] = f if f != null else ThemeDB.fallback_font
	return _fonts[n]

static func icon(n: String) -> Texture2D:
	if not _icons.has(n):
		var p := "res://assets/icons/" + n + ".png"
		_icons[n] = load(p) if ResourceLoader.exists(p) else null
	return _icons[n]

static func white_tex() -> ImageTexture:
	if _wt == null:
		var im := Image.create(64, 8, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_wt = ImageTexture.create_from_image(im)
	return _wt

static func art_suffix(race: int, ci: int) -> String:
	if race == 1:
		return "gm"
	return "bf" if ci == 1 else "bm"

static func hero_tex(race: int, ci: int) -> Texture2D:
	return _art("hero_" + D.cls(ci).art + "_" + art_suffix(race, ci))

static func face_tex(race: int, ci: int) -> Texture2D:
	return _art("face_" + D.cls(ci).art + "_" + art_suffix(race, ci))

## Çizim komutları dokuyu canlı tutmaz; önbellekte saklanmazsa beyaz görünür
static func _art(n: String) -> Texture2D:
	if not _icons.has(n):
		var p := "res://assets/ui/" + n + ".png"
		_icons[n] = load(p) if ResourceLoader.exists(p) else null
	return _icons[n]

# ================= kurulum =================
func _ready() -> void:
	layer = 5
	phone = DisplayServer.is_touchscreen_available() or OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile") or OS.get_environment("UCS_PHONE") == "1"
	_scale()
	get_viewport().size_changed.connect(_on_resize)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiP.make_theme()
	add_child(root)
	draw = HudDraw.new()
	draw.h = self
	draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.visible = false
	root.add_child(draw)
	layer_ = Control.new()
	layer_.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(layer_)
	panels = UiP.new()
	panels.h = self
	_read_safe()

var layer_: Control

func _scale() -> void:
	var ws := Vector2(DisplayServer.window_get_size())
	var b := 400 if phone and minf(ws.x, ws.y) < 1400 else 620
	var win := get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i(b, b)

func _on_resize() -> void:
	# ad yazarken klavye ekranı küçültür; o sırada ekran yeniden kurulmaz
	var fo := get_viewport().gui_get_focus_owner()
	if fo is LineEdit and mode == "create":
		return
	_scale()
	_read_safe()
	_release_all()
	if mode != "game" and screen != null and is_instance_valid(screen):
		# ekran yönü değişince giriş ekranını yeniden kur
		if mode == "start":
			show_start(g.has_save())
		elif mode == "create":
			panels.create_screen()
	elif panel != "":
		var p := panel
		close_panel()
		if p in ["bag", "skills", "quest", "map", "settings"]:
			open(p)

func vsize() -> Vector2:
	return get_viewport().get_visible_rect().size

## iPhone çentiği ve alt çubuğu için güvenli alan
func _read_safe() -> void:
	safe = {"t": 0.0, "b": 0.0, "l": 0.0, "r": 0.0}
	if OS.has_feature("web"):
		var js := "(function(){var d=document.createElement('div');d.style.cssText='position:fixed;left:0;top:0;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left);visibility:hidden';document.body.appendChild(d);var s=getComputedStyle(d);var r=[parseFloat(s.paddingTop),parseFloat(s.paddingRight),parseFloat(s.paddingBottom),parseFloat(s.paddingLeft),Math.min(innerWidth,innerHeight)];d.remove();return r.join(',');})()"
		var res = JavaScriptBridge.eval(js)
		if res is String:
			var a: PackedStringArray = res.split(",")
			if a.size() == 5:
				var k := minf(vsize().x, vsize().y) / maxf(1.0, float(a[4]))
				safe = {"t": float(a[0]) * k, "r": float(a[1]) * k, "b": float(a[2]) * k * .6, "l": float(a[3]) * k}
	if OS.get_environment("UCS_SAFE") != "":
		safe = {"t": 44.0, "b": 20.0, "l": 0.0, "r": 0.0}

# ================= ekranlar =================
func show_start(has_save: bool) -> void:
	mode = "start"
	draw.visible = false
	panels.start_screen(has_save)

func start_game() -> void:
	mode = "game"
	if screen:
		screen.queue_free()
		screen = null
	draw.visible = true
	if map_tex == null:
		map_tex = ImageTexture.create_from_image(g.land.map_image(160))

func set_screen(c: Control) -> void:
	if screen:
		screen.queue_free()
	screen = c
	root.add_child(c)
	root.move_child(c, root.get_child_count() - 1)

func open(name: String) -> void:
	if mode != "game":
		return
	close_panel()
	panel = name
	_release_all()
	g.ui_block = true
	match name:
		"bag": panels.bag()
		"skills": panels.skills()
		"quest": panels.quest()
		"map": panels.map()
		"settings": panels.settings()
		_: pass

func open_shop(kind: String, who: String) -> void:
	close_panel()
	panel = "shop"
	_release_all()
	g.ui_block = true
	panels.shop(kind, who)

func dialog(who: String, txt: String, _btns: Array) -> void:
	close_panel()
	panel = "dialog"
	_release_all()
	g.ui_block = true
	panels.dialog(who, txt)

func close_panel() -> void:
	for c in layer_.get_children():
		c.queue_free()
	panel = ""
	if g:
		g.ui_block = false
		g.save_game()

func refresh_panel() -> void:
	if panel in ["bag", "skills", "quest"]:
		var keep = panels.keep_state()
		# eski panel, yenisi yerleşene kadar ekranda kalır (titreme olmasın)
		panels.olds = layer_.get_children()
		match panel:
			"bag": panels.bag(keep)
			"skills": panels.skills()
			"quest": panels.quest()

func toast(t: String, col := Color.WHITE) -> void:
	for o in toasts:
		if o.t == t:
			o.life = 3.2
			return
	toasts.push_front({"t": t, "c": col, "life": 3.2})
	if toasts.size() > 4:
		toasts.resize(4)

func level_up(lv: int) -> void:
	banner = {"t": "SEVİYE " + str(lv), "s": "Can ve mana doldu · +1 beceri puanı", "life": 2.6}

func on_death() -> void:
	dead_t = 4.0
	_release_all()

func _release_all() -> void:
	touches.clear()
	joy.on = false
	joy.id = -1
	if g:
		g.set_move(Vector2.ZERO)

# ================= döngü ve girişler =================
func _process(dt: float) -> void:
	for t in toasts:
		t.life -= dt
	toasts = toasts.filter(func(t): return t.life > 0)
	if not banner.is_empty():
		banner.life -= dt
		if banner.life <= 0:
			banner = {}
	if dead_t > 0:
		dead_t -= dt
	if mode == "game":
		_keys()
		draw.queue_redraw()

func _keys() -> void:
	var k := Vector2.ZERO
	var fo := get_viewport().gui_get_focus_owner()
	if panel == "" and not (fo is LineEdit):
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): k.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): k.x += 1
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): k.y -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): k.y += 1
	g.key_in = k

func _unhandled_key_input(e: InputEvent) -> void:
	if mode != "game" or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var kc: int = e.keycode
	if kc == KEY_ESCAPE:
		if panel != "":
			close_panel()
		else:
			open("settings")
		return
	if panel != "":
		if (kc == KEY_B and panel == "bag") or (kc == KEY_K and panel == "skills") or (kc == KEY_J and panel == "quest") or (kc == KEY_M and panel == "map"):
			close_panel()
		return
	match kc:
		KEY_1: g.use_skill(0)
		KEY_2: g.use_skill(1)
		KEY_3: g.use_skill(2)
		KEY_4: g.use_skill(3)
		KEY_SPACE: g.press_attack()
		KEY_SHIFT: g.dodge()
		KEY_Q: g.use_pot(0)
		KEY_E: g.use_pot(1)
		KEY_B: open("bag")
		KEY_K: open("skills")
		KEY_J: open("quest")
		KEY_M: open("map")
		KEY_TAB:
			var i := g.nearest_mob(20.0, true)
			if i == g.P.tgt:
				# sıradaki hedef
				var best := -1
				var bd := 20.0
				for j in g.mobs.size():
					if j == g.P.tgt or g.mobs[j].dead or g.mobs[j].def.get("passive", false):
						continue
					var d: float = g.mobs[j].pos.distance_to(g.ppos())
					if d < bd:
						bd = d
						best = j
				i = best
			g.set_target(i)

func _input(e: InputEvent) -> void:
	if mode != "game" or panel != "":
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index, e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position, e.relative)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		g.rig.drag(e.relative)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			g.rig.zoom(.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			g.rig.zoom(1.1)

func _hit(p: Vector2) -> String:
	for h in hits:
		if p.distance_to(h.c) <= float(h.r) + 6.0:
			return h.id
	return ""

func _down(i: int, p: Vector2) -> void:
	if g.P.get("dead", false):
		if dead_t <= 0.0 and draw.revive_rect.has_point(p):
			g.revive_town()
		return
	var id := _hit(p)
	if id != "":
		touches[i] = {"k": "btn", "id": id, "p0": p, "t0": Time.get_ticks_msec()}
		press_fx[id] = .18
		_btn_down(id)
		return
	if track_rect.has_point(p):
		touches[i] = {"k": "track"}
		return
	var sz := vsize()
	if not joy.on and p.x < sz.x * .5 and p.y > sz.y * .42:
		joy.on = true
		joy.id = i
		joy.c = p
		joy.p = p
		touches[i] = {"k": "joy"}
		return
	touches[i] = {"k": "cam", "p0": p, "p": p, "t0": Time.get_ticks_msec(), "mv": 0.0}

func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	if not touches.has(i):
		return
	var t: Dictionary = touches[i]
	match t.k:
		"joy":
			var R := 52.0
			var d: Vector2 = p - joy.c
			if d.length() > R * 1.6:
				# başparmak çok kayarsa merkez de gelsin
				joy.c = p - d.normalized() * R * 1.6
				d = p - joy.c
			joy.p = joy.c + d.limit_length(R)
			g.set_move(d.limit_length(R) / R)
		"cam":
			t.mv += rel.length()
			var cams := touches.values().filter(func(x): return x.k == "cam")
			if cams.size() >= 2:
				# iki parmak: yakınlaştırma
				var a: Dictionary = cams[0]
				var b: Dictionary = cams[1]
				var d0: float = a.p.distance_to(b.p)
				t.p = p
				var d1: float = a.p.distance_to(b.p)
				if d0 > 10 and d1 > 10:
					g.rig.zoom(d0 / d1)
			else:
				t.p = p
				g.rig.drag(rel)

func _up(i: int, p: Vector2) -> void:
	if not touches.has(i):
		return
	var t: Dictionary = touches[i]
	touches.erase(i)
	match t.k:
		"joy":
			joy.on = false
			joy.id = -1
			g.set_move(Vector2.ZERO)
		"track":
			if track_rect.has_point(p):
				g.go_quest()
		"cam":
			if t.mv < 14.0 and Time.get_ticks_msec() - int(t.t0) < 400:
				g.tap_world(p)
		"btn":
			if _hit(p) == t.id:
				_btn_up(t.id)

func _btn_down(id: String) -> void:
	match id:
		"atk": g.press_attack()
		"s0": g.use_skill(0)
		"s1": g.use_skill(1)
		"s2": g.use_skill(2)
		"s3": g.use_skill(3)
		"dodge": g.dodge()
		"pot0": g.use_pot(0)
		"pot1": g.use_pot(1)

func _btn_up(id: String) -> void:
	match id:
		"m_bag": open("bag")
		"m_skills": open("skills")
		"m_quest": open("quest")
		"m_map", "minimap": open("map")
		"m_set": open("settings")
		"tgt_x": g.set_target(-1)
		"cam":
			g.settings.cam = "top" if g.settings.cam == "orbit" else "orbit"
			g.apply_settings()
			toast("Kamera: " + ("Üstten sabit" if g.settings.cam == "top" else "Arkadan döndürülebilir"), Color(.8, .9, 1))
