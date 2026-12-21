extends Control
## Dokunmatik kontroller: sol yarıda sürüklenen yön çubuğu, sağ altta saldırı,
## beceri, iksir ve bağlam düğmeleri. Çoklu dokunuşu kendisi yönetir.

signal cmd(c: Dictionary)
signal look(d: Vector2)
signal zoom(f: float)

var sim: Sim
var view: GameView               # köylünün adının yerine çıkan "… ile konuş" için
var font: Font
var buttons: Array = []
var joy_id = -1
var joy_o = Vector2.ZERO
var joy_v = Vector2.ZERO
var held = {}
var mouse_joy := false
var fp := false
var look_id := -1
var look_last := Vector2.ZERO
var pinch_id := -1
var pinch_pos := Vector2.ZERO
var pinch_d := 0.0
var accent = Color("#ff7a3d")
var bar_rect := Rect2()          # alt menü çubuğu: dokunuşlar ona kalır
var bar_h := 0.0                 # dikeyde savaş tuşları bu kadar yukarı kayar
var block_rects: Array = []      # sohbet ve görev kutusu: dokunuşlar onlara kalır
var ic := {}
var lefty := false               # solak düzen: savaş tuşları solda, yön çubuğu sağda
var joy_fixed := false           # yön çubuğu hep aynı yerde
var joy_k := 1.0                 # yön çubuğu boyu
var chat_big := false            # sohbet büyük açık (dikey): saldırı ve beceri tuşları gizli
const ATK_IC := {"akinci": "i_sword", "yayci": "i_bow", "simya": "i_staff"}
const SK_IC := {"akinci": ["i_charge", "i_whirl", "i_shield"], "yayci": ["i_triple", "i_rain", "i_wind"], "simya": ["i_fire", "i_frost", "i_heal"]}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	font = get_theme_default_font()
	for k in ["i_sword", "i_bow", "i_staff", "i_charge", "i_whirl", "i_shield", "i_triple", "i_rain", "i_wind", "i_fire", "i_frost", "i_heal", "i_potion", "i_auto",
			"i_quake", "i_flameblade", "i_shout", "i_pierce", "i_firerain", "i_trap", "i_bolt", "i_poison", "i_manashield"]:
		ic[k] = load("res://assets/ui/%s.svg" % k)

func _layout() -> void:
	var s = get_viewport_rect().size
	var ax = s.x - 74.0
	var ay = s.y - 86.0 - bar_h
	buttons = [{"id": "atk", "c": Vector2(ax, ay), "r": 48.0}]
	var ang = [PI, PI * 1.25, PI * 1.5]
	for i in 3:
		buttons.append({"id": "s" + str(i), "c": Vector2(ax, ay) + Vector2(cos(ang[i]), sin(ang[i])) * 104, "r": 31.0})
	var portrait: bool = s.x < s.y * 1.05
	if portrait:
		buttons.append({"id": "hp", "c": Vector2(s.x - 30, ay - 170), "r": 24.0})
		buttons.append({"id": "mp", "c": Vector2(s.x - 30, ay - 226), "r": 24.0})
	else:
		buttons.append({"id": "hp", "c": Vector2(ax - 178, ay - 44), "r": 25.0})
		buttons.append({"id": "mp", "c": Vector2(ax - 178, ay - 106), "r": 25.0})
	# oto av (becerileri de kullanır): saldırı kümesinin sol üstünde
	var oy: float = ay - (168 if portrait else 150)
	var ox: float = ax - (126 if portrait else 252)
	buttons.append({"id": "aav", "c": Vector2(ox, oy), "r": 25.0})
	var ca = sim.cur_action() if sim != null else null
	if ca != null:
		var w = clampf(font.get_string_size(ca.l, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 30, 96, 200)
		var cy: float = ay - (290 if portrait else 164)
		var c := Vector2(s.x - w / 2 - (70 if portrait else 16), cy)
		var a := String(ca.a)
		var fl := false
		if view != null and view.act_p != null and (a.begins_with("talk:") or a.begins_with("stall:") or a == "anit" or a == "pano"):
			var sp: Vector2 = view.screen(view.act_p) + Vector2(0, -5)
			if sp.x > w / 2 and sp.x < s.x - w / 2 and sp.y > 20 and sp.y < s.y - 20:
				c = sp
				fl = true
		buttons.append({"id": "act", "c": c, "r": 24.0, "w": w, "l": ca.l, "hot": ca.hot, "fl": fl})
	if lefty:
		for b in buttons:
			if not b.get("fl", false):
				b.c = Vector2(s.x - b.c.x, b.c.y)
	if chat_big:
		# yalnız köylünün başındaki "… ile konuş" kalır; yön çubuğu çalışmaya devam eder
		buttons = buttons.filter(func(b): return b.get("fl", false))

func joy_home() -> Vector2:
	var s = get_viewport_rect().size
	var x: float = 96.0 * joy_k
	return Vector2(s.x - x if lefty else x, s.y - bar_h - 120.0 * joy_k)

func _in_joy_zone(p: Vector2, split: float) -> bool:
	var s = get_viewport_rect().size
	return (p.x > s.x * (1.0 - split)) if lefty else (p.x < s.x * split)

func _hit(p: Vector2):
	for b in buttons:
		if b.has("w"):
			if Rect2(b.c - Vector2(b.w / 2 + 6, 22), Vector2(b.w + 12, 44)).has_point(p):
				return b.id
		elif p.distance_to(b.c) < b.r + 8:
			return b.id
	return null

func _press(id: String) -> void:
	match id:
		"atk":
			cmd.emit({"c": "atk", "on": true})
		"s0", "s1", "s2":
			cmd.emit({"c": "skill", "i": int(id.substr(1))})
		"hp":
			cmd.emit({"c": "pot", "k": "hp"})
		"mp":
			cmd.emit({"c": "pot", "k": "mp"})
		"act":
			cmd.emit({"c": "action"})
		"aav":
			cmd.emit({"c": "auto", "k": "av"})


func _release(id: String) -> void:
	if id == "atk":
		cmd.emit({"c": "atk", "on": false})

func reset() -> void:
	joy_id = -1
	joy_v = Vector2.ZERO
	mouse_joy = false
	look_id = -1
	pinch_id = -1
	for k in held:
		_release(held[k])
	held.clear()

## Dönüş: olay tüketildiyse true.
func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	_layout()
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		if bar_rect.has_point(e.position):
			return false
		for r in block_rects:
			if r.has_point(e.position):
				return false
	if e is InputEventScreenTouch:
		if e.pressed:
			var id = _hit(e.position)
			if id != null:
				held[e.index] = id
				_press(id)
				return true
			var split: float = .45 if fp else .55
			if _in_joy_zone(e.position, split) and joy_id == -1:
				joy_id = e.index
				joy_o = joy_home() if joy_fixed else e.position
				joy_v = (e.position - joy_o).limit_length(50 * joy_k) / (50.0 * joy_k) if joy_fixed else Vector2.ZERO
				return true
			if fp and look_id == -1:
				look_id = e.index
				look_last = e.position
				return true
			if fp and look_id != -1 and pinch_id == -1:
				pinch_id = e.index
				pinch_pos = e.position
				pinch_d = maxf(10.0, (pinch_pos - look_last).length())
				return true
		else:
			if e.index == pinch_id:
				pinch_id = -1
				return true
			if e.index == look_id:
				look_id = -1
				pinch_id = -1
				return true
			if e.index == joy_id:
				joy_id = -1
				joy_v = Vector2.ZERO
				return true
			if held.has(e.index):
				_release(held[e.index])
				held.erase(e.index)
				return true
	elif e is InputEventScreenDrag:
		if e.index == joy_id:
			var d: Vector2 = e.position - joy_o
			joy_v = d.limit_length(50 * joy_k) / (50.0 * joy_k)
			return true
		if e.index == look_id or e.index == pinch_id:
			if pinch_id != -1:
				if e.index == look_id:
					look_last = e.position
				else:
					pinch_pos = e.position
				var nd: float = maxf(10.0, (pinch_pos - look_last).length())
				zoom.emit(pinch_d / nd)
				pinch_d = nd
				return true
			look.emit(e.position - look_last)
			look_last = e.position
			return true
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var id = _hit(e.position)
			if id != null:
				held[-1] = id
				_press(id)
				return true
			if fp:
				return false
			if _in_joy_zone(e.position, .55):
				mouse_joy = true
				joy_o = joy_home() if joy_fixed else e.position
				joy_v = Vector2.ZERO
				return true
		else:
			if mouse_joy:
				mouse_joy = false
				joy_v = Vector2.ZERO
				return true
			if held.has(-1):
				_release(held[-1])
				held.erase(-1)
				return true
	elif e is InputEventMouseMotion and mouse_joy and e.device != InputEvent.DEVICE_ID_EMULATION:
		joy_v = (e.position - joy_o).limit_length(50 * joy_k) / (50.0 * joy_k)
		return true
	return false

func joy_active() -> bool:
	return joy_id != -1 or mouse_joy

func _icon(k: String, c: Vector2, sz: float, col: Color) -> void:
	var t = ic.get(k)
	if t != null:
		draw_texture_rect(t, Rect2(c - Vector2(sz, sz) / 2, Vector2(sz, sz)), false, col)

func _circle(c: Vector2, r: float, fill: Color, line: Color, w := 2.0) -> void:
	draw_circle(c, r, fill)
	draw_arc(c, r, 0, TAU, 48, line, w, true)

func _label(c: Vector2, s: String, size: int, col := Color.WHITE) -> void:
	var lines = s.split("\n")
	var y0 = c.y - (lines.size() - 1) * size * .55 + size * .35
	for i in lines.size():
		var w = font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var p = Vector2(c.x - w / 2, y0 + i * size * 1.1)
		draw_string_outline(font, p, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0, 0, 0, .6))
		draw_string(font, p, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	if sim == null or sim.P == null:
		return
	_layout()
	var P = sim.P
	var cl: Dictionary = DB.CLASSES[P.cls]
	if joy_active():
		_circle(joy_o, 56 * joy_k, Color(1, 1, 1, .08), Color(1, 1, 1, .35))
		_circle(joy_o + joy_v * 50 * joy_k, 24 * joy_k, Color(1, 1, 1, .35), Color(1, 1, 1, .6))
	elif joy_fixed:
		var jh := joy_home()
		_circle(jh, 56 * joy_k, Color(1, 1, 1, .05), Color(1, 1, 1, .22))
		_circle(jh, 24 * joy_k, Color(1, 1, 1, .14), Color(1, 1, 1, .3))
	for b in buttons:
		var pressed = b.id in held.values()
		match b.id:
			"atk":
				# gölge, dolgu, iç parıltı ve sınıfın silah simgesi
				draw_circle(b.c + Vector2(0, 3), b.r, Color(0, 0, 0, .28))
				draw_circle(b.c, b.r, accent.darkened(.15 if pressed else 0.0))
				draw_circle(b.c - Vector2(0, b.r * .18), b.r * .78, Color(1, 1, 1, .12))
				draw_arc(b.c, b.r - 1.5, 0, TAU, 48, Color(1, 1, 1, .55), 3, true)
				_icon(ATK_IC.get(cl.id, "i_sword"), b.c, b.r * 1.05, Color.WHITE)
			"s0", "s1", "s2":
				var i = int(String(b.id).substr(1))
				var sk: Dictionary = sim.skd(i)
				var lock: bool = P.lv < sk.lv
				var lowmp: bool = not lock and P.mp < sk.mp
				var cdl: float = P.skCd[i]
				var cd: float = cdl / sk.cd if sk.cd > 0 else 0.0
				var ready: bool = not lock and not lowmp and cdl <= 0
				draw_circle(b.c + Vector2(0, 2), b.r, Color(0, 0, 0, .25))
				draw_circle(b.c, b.r, Color(.09, .07, .13, .86))
				draw_arc(b.c, b.r - 1.5, 0, TAU, 40, Color(accent, .9) if ready else Color(1, 1, 1, .22), 2.5, true)
				var col = Color(1, 1, 1, .35) if lock else (Color("#8ab8ff") if lowmp else Color.WHITE)
				_icon(String(sk.get("ic", SK_IC.get(cl.id, ["i_charge", "i_whirl", "i_shield"])[i])), b.c, b.r * 1.05, col)
				if cd > 0:
					draw_arc(b.c, b.r * .5, -PI / 2, -PI / 2 + TAU * cd, 32, Color(0, 0, 0, .6), b.r)
					_label(b.c, str(ceili(cdl)), 15)
				if lock:
					_label(b.c + Vector2(0, b.r * .62), "Lv." + str(sk.lv), 11, Color(1, 1, 1, .8))
			"aav":
				var on: bool = sim.auto.get("av", false)
				var pulse: float = .5 + .5 * sin(sim.t * 5.0) if on else 0.0
				draw_circle(b.c + Vector2(0, 2), b.r, Color(0, 0, 0, .25))
				draw_circle(b.c, b.r, Color("#1f8a52") if on else Color(.09, .07, .13, .86))
				draw_arc(b.c, b.r - 1.5, 0, TAU, 40, Color(.6, 1, .75, .55 + .45 * pulse) if on else Color(1, 1, 1, .3), 2.5, true)
				_icon("i_auto", b.c - Vector2(0, 4), b.r * .95, Color.WHITE)
				_label(b.c + Vector2(0, b.r * .55), "OTO", 10, Color.WHITE)
			"hp", "mp":
				var hp: bool = b.id == "hp"
				var n: int = P.hpPot if hp else P.mpPot
				draw_circle(b.c, b.r, Color(.09, .07, .13, .86))
				draw_arc(b.c, b.r - 1.5, 0, TAU, 40, Color("#ff6b6b") if hp else Color("#6b9bff"), 2, true)
				_icon("i_potion", b.c, b.r * 1.1, Color("#ff8a8a") if hp else Color("#8ab0ff"))
				var bc: Vector2 = b.c + Vector2(b.r * .72, b.r * .62)
				draw_circle(bc, 9, Color("#e0453a") if hp else Color("#3a6ae0"))
				_label(bc, str(n), 11)
			"act":
				# sade, küçük hap: koyu yarı saydam zemin, ince altın kenar
				var r = Rect2(b.c - Vector2(b.w / 2, 15), Vector2(b.w, 30))
				var hot: bool = b.hot and fmod(sim.t, 1.0) < .5
				var sb = StyleBoxFlat.new()
				sb.bg_color = Color(.08, .06, .1, .78)
				sb.set_corner_radius_all(15)
				sb.border_color = Color("#ffd34d") if hot else Color(.95, .78, .45, .85)
				sb.set_border_width_all(1)
				draw_style_box(sb, r)
				_label(b.c, b.l, 13, Color("#ffe7b8"))
