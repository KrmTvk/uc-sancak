class_name Hud
extends CanvasLayer
const Art = preload("res://src/ui/art.gd")
## Bütün ekran arayüzü: göstergeler, küçük harita, dokunmatik kontroller,
## mesajlar, menü pencereleri ve başlangıç ekranı.

signal cmd(c: Dictionary)
signal ui_act(a: String)
signal start_new(nm: String, ban: int, cls: int, race: int, gen: int)
signal start_continue
signal slot_play(i: int)
signal slot_del(i: int)
signal slot_new
signal chat_send(text: String, ch: String)

const OverlayScript := preload("res://src/ui/overlay.gd")
const PadScript := preload("res://src/ui/pad.gd")
const MiniScript := preload("res://src/ui/minimap.gd")
const WeatherScript := preload("res://src/ui/weather.gd")

var sim: Sim
var view: GameView
var th: Theme
var accent = Color("#ff7a3d")
var root: Control
var overlay
var pad
var mini
var bigmap
var status: Control
var quest_box: PanelContainer
var quest_lbl: RichTextLabel
var zone_lbl: Label
var top_btns: BoxContainer
var bar: PanelContainer
var quest_open := true
var quest_head: Button
var b_bag: Button
var b_pet: Button
var b_menu: Button
var b_horse: Button
var b_exit: Button
var b_snd: Button
var b_char: Button
var b_skill: Button
var b_quest: Button
var b_gear: Button
var weather: Control
# 7.7 hikâye kutusu
var story_box: PanelContainer
var story_pic: TextureRect
var story_name: Label
var story_txt: RichTextLabel
var story_q: Array = []
var story_lines: Array = []
var story_i := 0
var story_on := false
# 7.9 tam ekran harita
var map_scr: Control
var map_v
var map_info: PanelContainer
var map_lbl: RichTextLabel
var map_go: Button
var map_tgt := ""
# 7.7 daha güçlü eşya kartı
var better_box: PanelContainer
var better_lbl: RichTextLabel
var better_ic: TextureRect
var better_id := ""
var better_t := 0.0
var boss_box: VBoxContainer
var boss_lbl: Label
var boss_bar: ProgressBar
var toast_lbl: Label
var toast_t = 0.0
var log_box: VBoxContainer
var logs: Array = []
var hist: Array = []   # sohbet ve olay geçmişi (sohbet penceresinde görünür)
var tip_box: PanelContainer
var tip_lbl: Label
var tip_t = 0.0
var dim: ColorRect
var pbox: PanelContainer
var pscroll: ScrollContainer
var pvbox: VBoxContainer
var start_screen: Control
var start_v: VBoxContainer
var name_in: LineEdit
var ban_row: HBoxContainer
var race_row: HBoxContainer
var cls_row: HBoxContainer
var go_btn: Button
var cont_btn: Button
var sel_ban = 0
var sel_race = 0
var sel_gen = 0
var gen_row: HBoxContainer
var title_lbl: Label
var pv: Control
var pv_t := 0.0
var hero_box: Control
var pv_big := false
var sel_cls = 0
var confirm_new = false
var sel_screen: Control
var sel_list: VBoxContainer
var sel_new_btn: Button
var sel_v: VBoxContainer
var lore_lbl: Label
var icons = {}
var edit_nodes = {}
var bag_new := false
var net: Net
var b_chat: Button
var chat_bar: PanelContainer
var chat_ch := "g"
var chat_open := false
var chat_prev: RichTextLabel     # kapalıyken son 2 mesaj
var chat_recent: Array = []
var _chat_hp := -1.0
var chat_head: Button
var chat_body: Array = []
var chat_rt: RichTextLabel
var chat_tabs: HBoxContainer
var chat_log := {"g": [], "r": [], "k": [], "s": []}
var chat_unread := {"g": 0, "r": 0, "k": 0, "s": 0}
var show_dmg := true
var tips_on := true
var chat_enabled := true
var ui_alpha := 1.0
var chat_in: LineEdit

func build(s: Sim, v: GameView) -> void:
	sim = s
	view = v
	for k in ["sil", "zir", "kas", "tak", "eld", "ciz", "yuz", "kup", "i_mount", "bag", "menu", "snd", "mute", "akinci", "yayci", "simya", "i_paw", "i_chat", "i_horse", "i_door",
			"ui_bag", "ui_char", "ui_skill", "ui_quest", "ui_pet", "ui_menu", "ui_gear"]:
		icons[k] = load("res://assets/ui/%s.svg" % k)
	_theme()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = th
	add_child(root)
	overlay = OverlayScript.new()
	overlay.view = v
	overlay.sim = s
	# hava, dünyanın üstünde ama ad yazılarının ve arayüzün altında
	weather = WeatherScript.new()
	weather.sim = s
	weather.view = v
	root.add_child(weather)
	root.add_child(overlay)
	_build_hud()
	pad = PadScript.new()
	pad.sim = s
	pad.view = v
	root.add_child(pad)
	pad.cmd.connect(func(c): cmd.emit(c))
	_build_story()
	_build_better()
	_build_map_screen()
	_build_panel()
	_build_start()
	_build_select()

# ---------- tema ----------
func _sb(bg: Color, border := Color(0, 0, 0, 0), r := 10, bw := 0, pad_ := 10) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(r)
	s.content_margin_left = pad_
	s.content_margin_right = pad_
	s.content_margin_top = pad_ * .6
	s.content_margin_bottom = pad_ * .6
	s.anti_aliasing = true
	return s

func _theme() -> void:
	th = Theme.new()
	th.default_font_size = 16
	th.set_color("font_color", "Label", Color("#f3eee6"))
	th.set_color("default_color", "RichTextLabel", Color("#f3eee6"))
	th.set_constant("outline_size", "Label", 0)
	th.set_stylebox("normal", "Button", _sb(Color("#2a2233e8"), Color("#4a3f58"), 10, 1))
	th.set_stylebox("hover", "Button", _sb(Color("#362c44f0"), Color("#6a5a80"), 10, 1))
	th.set_stylebox("pressed", "Button", _sb(Color("#1d1726"), Color("#6a5a80"), 10, 1))
	th.set_stylebox("disabled", "Button", _sb(Color("#221c2a99"), Color("#3a3046"), 10, 1))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color("#f3eee6"))
	th.set_color("font_disabled_color", "Button", Color("#8a8296"))
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", Color.WHITE)
	th.set_stylebox("panel", "PanelContainer", _sb(Color("#17121edb"), Color("#3a2f48"), 14, 1, 14))
	th.set_stylebox("normal", "LineEdit", _sb(Color("#0f0b14"), Color("#4a3f58"), 8, 1))
	th.set_stylebox("focus", "LineEdit", _sb(Color("#0f0b14"), Color("#8a7aa0"), 8, 1))
	th.set_stylebox("normal", "TextEdit", _sb(Color("#0f0b14"), Color("#4a3f58"), 8, 1))
	th.set_stylebox("background", "ProgressBar", _sb(Color("#0008"), Color(0, 0, 0, 0), 4, 0, 0))
	th.set_stylebox("fill", "ProgressBar", _sb(Color("#ff4a3a"), Color(0, 0, 0, 0), 4, 0, 0))
	th.set_constant("separation", "VBoxContainer", 8)
	th.set_constant("separation", "HBoxContainer", 8)

func set_accent(c: Color) -> void:
	accent = c
	if pad:
		pad.accent = c
	var p = _sb(c, Color(1, 1, 1, .4), 10, 1)
	th.set_stylebox("normal", "BtnP", p)
	th.set_stylebox("hover", "BtnP", _sb(c.lightened(.12), Color(1, 1, 1, .6), 10, 1))
	th.set_stylebox("pressed", "BtnP", _sb(c.darkened(.15), Color(1, 1, 1, .6), 10, 1))
	th.set_stylebox("disabled", "BtnP", _sb(Color(c, .35), Color(1, 1, 1, .15), 10, 1))
	th.set_type_variation("BtnP", "Button")
	th.set_color("font_color", "BtnP", Color("#1a0f08"))
	th.set_color("font_hover_color", "BtnP", Color("#1a0f08"))
	th.set_color("font_pressed_color", "BtnP", Color("#1a0f08"))
	th.set_color("font_disabled_color", "BtnP", Color("#3a2a2a"))

# ---------- oyun göstergeleri ----------
class Status extends Control:
	## Sol üst durum kartı: sınıf simgeli portre, XP halkası, seviye rozeti,
	## can ve mana çubukları, altında güç, altın ve mühür parçası.
	var sim: Sim
	var accent = Color("#ff7a3d")
	var cls_ic := {}
	var _pw_last := 0
	var _pw_diff := 0
	var _pw_t := 0.0
	var _hp_ghost := 1.0
	const ArtS = preload("res://src/ui/art.gd")
	func _process(_d):
		if _pw_t > 0:
			_pw_t -= _d
		queue_redraw()
	func _box(c: Color, r := 6, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
		var s = StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(r)
		if bw > 0:
			s.border_color = border
			s.set_border_width_all(bw)
		s.anti_aliasing = true
		return s
	func _text(font: Font, p: Vector2, t: String, sz: int, col: Color, out := 3) -> void:
		draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, out, Color(0, 0, 0, .75))
		draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
	## Parlak çubuk: koyu oluk, iki tonlu dolgu, üstte ışık şeridi, ortada değer
	func _bar(r: Rect2, f: float, col: Color, txt: String, font: Font, ghost := -1.0) -> void:
		f = clampf(f, 0, 1)
		var rad: int = int(r.size.y / 2)
		draw_style_box(_box(Color(0, 0, 0, .62), rad, Color(1, 1, 1, .1), 1), r)
		if ghost > f:
			draw_style_box(_box(Color(1, 1, 1, .35), rad), Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * ghost), r.size.y)))
		if f > 0:
			var fr := Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * f), r.size.y))
			draw_style_box(_box(col.darkened(.25), rad), fr)
			draw_style_box(_box(col, rad), Rect2(fr.position, Vector2(fr.size.x, fr.size.y * .62)))
			draw_style_box(_box(Color(1, 1, 1, .22), rad), Rect2(fr.position + Vector2(2, 1.5), Vector2(maxf(0, fr.size.x - 4), maxf(1.5, fr.size.y * .22))))
		if txt != "":
			var fs: int = 12 if r.size.y >= 14 else 10
			var w = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			_text(font, r.position + Vector2((r.size.x - w) / 2, r.size.y / 2 + fs * .36), txt, fs, Color.WHITE)
	## Küçük bilgi kutucuğu: simge + yazı. Dönüş: genişlik
	func _chip(font: Font, x: float, y: float, ic: String, icol: Color, t: String, tcol: Color) -> float:
		var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 30
		draw_style_box(_box(Color(.05, .03, .08, .72), 9, Color(1, 1, 1, .12), 1), Rect2(x, y, w, 20))
		_text(font, Vector2(x + 7, y + 15), ic, 12, icol, 2)
		_text(font, Vector2(x + 22, y + 15), t, 12, tcol, 2)
		return w
	func _draw() -> void:
		if sim == null or sim.P == null:
			return
		var P = sim.P
		var st: Dictionary = P.st
		var font = get_theme_default_font()
		var W: float = size.x
		# kart
		draw_style_box(_box(Color(.06, .04, .09, .74), 14, Color(accent, .45), 1), Rect2(26, 6, W - 26, 58))
		# portre ve XP halkası
		var c := Vector2(34, 36)
		var xf: float = clampf(float(P.xp) / U.xp_need(P.lv), 0, 1)
		draw_circle(c, 33, Color(.05, .03, .08, .92))
		draw_arc(c, 30, 0, TAU, 48, Color(1, 1, 1, .12), 4, true)
		if xf > 0:
			draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * xf, 48, Color("#f2c94c"), 4, true)
		var fc: Texture2D = ArtS.face(P.cls, P.race, P.gen)
		if fc != null:
			ArtS.draw_face(self, fc, c, 26, accent, 2.0)
		else:
			draw_circle(c, 26, accent.darkened(.55))
			draw_circle(c + Vector2(0, -6), 20, Color(accent.lightened(.2), .18))
			draw_arc(c, 26, 0, TAU, 48, accent, 2, true)
			var it = cls_ic.get(DB.CLASSES[P.cls].id)
			if it != null:
				draw_texture_rect(it, Rect2(c - Vector2(15, 17), Vector2(30, 30)), false, Color(1, 1, 1, .95))
		# seviye rozeti
		var ls: String = str(P.lv)
		var lw: float = font.get_string_size(ls, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14
		var lr := Rect2(c.x - lw / 2, c.y + 18, lw, 17)
		draw_style_box(_box(Color("#2a1c0c"), 8, Color("#f2c94c"), 1), lr)
		_text(font, Vector2(lr.position.x + 7, lr.position.y + 13), ls, 13, Color("#ffe9a8"), 2)
		# ad, unvan, XP
		var x0 := 72.0
		var nm: String = P.name
		_text(font, Vector2(x0, 23), nm, 14, Color.WHITE)
		var nw: float = font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		_text(font, Vector2(x0 + nw + 6, 23), DB.title(P.race, P.cls, P.gen), 11, Color(DB.RACES[P.race].col).lightened(.15), 2)
		var xs: String = "%" + ("%.1f" % (xf * 100))
		var xw: float = font.get_string_size(xs, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		_text(font, Vector2(W - xw - 8, 22), xs, 10, Color("#f2c94c"), 2)
		# can ve mana
		var bw: float = W - x0 - 8
		var hf: float = P.hp / float(st.maxHp)
		_hp_ghost = maxf(hf, _hp_ghost - get_process_delta_time() * .35)
		var hcol := Color("#e8463a")
		if hf < .3:
			hcol = hcol.lerp(Color("#ff9a8a"), .5 + .5 * sin(sim.t * 8.0))
		_bar(Rect2(x0, 29, bw, 15), hf, hcol, str(ceili(P.hp)) + " / " + str(st.maxHp), font, _hp_ghost)
		_bar(Rect2(x0, 47, bw, 11), P.mp / float(st.maxMp), Color("#4a86f0"), str(int(P.mp)) + " / " + str(st.maxMp), font)
		# güç, altın, parça
		var pw: int = Sim.power_of(st)
		if pw != _pw_last:
			if _pw_last > 0 and absi(pw - _pw_last) >= 1:
				_pw_diff = pw - _pw_last
				_pw_t = 2.5
			_pw_last = pw
		var ps: String = U.fmt(pw) + ((" ▲" + U.fmt(_pw_diff) if _pw_diff > 0 else " ▼" + U.fmt(-_pw_diff)) if _pw_t > 0 else "")
		var pcol: Color = Color("#ffe0a8") if _pw_t <= 0 else (Color("#7dffb0") if _pw_diff > 0 else Color("#ff8a8a"))
		var cx := 4.0
		cx += _chip(font, cx, 72, "⚔", Color("#ffb35c"), ps, pcol) + 5
		cx += _chip(font, cx, 72, "●", Color("#f2c94c"), U.fmt(P.gold), Color("#ffe9a8")) + 5
		_chip(font, cx, 72, "◆", Color("#c07bff"), str(P.shards), Color("#e2c8ff"))

## Alt çubuk düğmesi: üstte simge, altında küçük yazı
func _bar_btn(icon: String, text: String) -> Button:
	var b = Button.new()
	b.icon = icons[icon]
	b.expand_icon = true
	b.text = text
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 30)
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_color_override("font_color", Color(1, 1, 1, .95))
	b.add_theme_color_override("font_pressed_color", Color("#ffd34d"))
	b.add_theme_constant_override("outline_size", 4)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8))
	b.custom_minimum_size = Vector2(50, 54)
	# köşede kırmızı rozet (dağıtılacak puan, yeni eşya…)
	var bd := Label.new()
	bd.name = "rozet"
	bd.add_theme_font_size_override("font_size", 10)
	bd.add_theme_color_override("font_color", Color.WHITE)
	bd.add_theme_stylebox_override("normal", _sb(Color("#e0453a"), Color(1, 1, 1, .85), 8, 1, 1))
	bd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bd.custom_minimum_size = Vector2(16, 16)
	bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bd.visible = false
	bd.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bd.position = Vector2(8, 0)
	b.add_child(bd)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	var n := StyleBoxEmpty.new()
	var pr := _sb(Color(1, 1, 1, .08), Color(0, 0, 0, 0), 12, 0, 2)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("focus", n)
	b.add_theme_stylebox_override("pressed", pr)
	return b

# ---------- 7.9: tam ekran harita ----------
func _map_btn(t: String, w := 44.0) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(w, 44)
	b.add_theme_font_size_override("font_size", 18 if t.length() <= 2 else 13)
	var sbn := _sb(Color(.08, .06, .11, .86), Color("#d9b45a"), 12, 2, 4)
	b.add_theme_stylebox_override("normal", sbn)
	b.add_theme_stylebox_override("hover", sbn)
	b.add_theme_stylebox_override("focus", sbn)
	b.add_theme_stylebox_override("pressed", _sb(Color(.25, .2, .1, .9), Color("#ffd34d"), 12, 2, 4))
	return b

func _build_map_screen() -> void:
	map_scr = Control.new()
	map_scr.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_scr.mouse_filter = Control.MOUSE_FILTER_STOP
	map_scr.visible = false
	map_v = MiniScript.new()
	map_v.sim = sim
	map_v.big = true
	map_v.interactive = true
	map_v.clip_contents = true
	map_v.mouse_filter = Control.MOUSE_FILTER_STOP
	map_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_v.tapped.connect(_map_tapped)
	map_scr.add_child(map_v)
	# üst şerit: başlık, liste ve kapat
	var top := HBoxContainer.new()
	top.name = "ust"
	top.add_theme_constant_override("separation", 8)
	map_scr.add_child(top)
	var tl := Label.new()
	tl.text = "Dünya Haritası"
	tl.add_theme_font_size_override("font_size", 18)
	tl.add_theme_color_override("font_color", Color("#ffd34d"))
	tl.add_theme_constant_override("outline_size", 5)
	tl.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85))
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tl)
	var bl := _map_btn("Liste", 64)
	bl.pressed.connect(func():
		close_map()
		ui_act.emit("open:harita"))
	top.add_child(bl)
	var bx := _map_btn("✕")
	bx.pressed.connect(close_map)
	top.add_child(bx)
	# sağ sütun: yakınlaştır, uzaklaştır, beni bul, bütün harita
	var side := VBoxContainer.new()
	side.name = "yan"
	side.add_theme_constant_override("separation", 8)
	map_scr.add_child(side)
	var bp := _map_btn("+")
	bp.pressed.connect(func(): map_v.zoom_at(map_v.size / 2, 1.6))
	side.add_child(bp)
	var bm := _map_btn("−")
	bm.pressed.connect(func(): map_v.zoom_at(map_v.size / 2, 1 / 1.6))
	side.add_child(bm)
	var bme := _map_btn("Ben", 52)
	bme.pressed.connect(func(): map_v.center_me())
	side.add_child(bme)
	var ball := _map_btn("Tümü", 52)
	ball.pressed.connect(func():
		map_v.show_all()
		map_v.sel = null
		map_info.visible = false)
	side.add_child(ball)
	# alt: seçilen kamp ya da yer, "Git"
	map_info = PanelContainer.new()
	map_info.add_theme_stylebox_override("panel", _sb(Color(.08, .06, .11, .92), Color("#7dffb0"), 12, 2, 10))
	map_info.visible = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	map_info.add_child(h)
	map_lbl = RichTextLabel.new()
	map_lbl.bbcode_enabled = true
	map_lbl.fit_content = true
	map_lbl.scroll_active = false
	map_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_lbl.add_theme_font_size_override("normal_font_size", 13)
	map_lbl.add_theme_font_size_override("bold_font_size", 14)
	h.add_child(map_lbl)
	map_go = Button.new()
	map_go.text = "Git"
	map_go.theme_type_variation = "BtnP"
	map_go.focus_mode = Control.FOCUS_NONE
	map_go.custom_minimum_size = Vector2(64, 40)
	map_go.pressed.connect(func():
		if map_tgt != "":
			ui_act.emit(map_tgt)
		close_map())
	h.add_child(map_go)
	map_scr.add_child(map_info)
	var hint := Label.new()
	hint.name = "ipucu"
	hint.text = "Sürükle: kaydır · İki parmak ya da +/−: yakınlaştır · Dokun: seç"
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, .7))
	hint.add_theme_constant_override("outline_size", 4)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8))
	map_scr.add_child(hint)
	root.add_child(map_scr)

func _map_layout() -> void:
	var s: Vector2 = root.get_viewport_rect().size
	map_scr.size = s
	map_v.size = s
	var top: Control = map_scr.get_node("ust")
	top.position = Vector2(10, 8)
	top.size = Vector2(s.x - 20, 44)
	var side: Control = map_scr.get_node("yan")
	side.reset_size()
	side.position = Vector2(s.x - side.size.x - 10, 64)
	var hint: Control = map_scr.get_node("ipucu")
	hint.reset_size()
	hint.position = Vector2(10, s.y - hint.size.y - 8)
	var iw: float = minf(s.x - 20, 460)
	map_info.custom_minimum_size.x = iw
	map_info.size = Vector2(iw, 0)
	map_info.reset_size()
	map_info.position = Vector2((s.x - iw) / 2, s.y - map_info.size.y - 30)

## Küçük haritaya dokununca: bütün harita ekrana sığar; yakınlaştırılıp kaydırılabilir
func open_map() -> void:
	if map_scr.visible:
		close_map()
		return
	map_v.net = mini.net
	map_v.sel = null
	map_info.visible = false
	map_scr.visible = true
	_map_layout()
	map_v.show_all()
	pad.reset()
	pad.visible = false

func close_map() -> void:
	map_scr.visible = false
	map_v.sel = null
	pad.visible = bar.visible

func _map_tapped(sel: Dictionary) -> void:
	var P = sim.P
	var dm: int = int(U.hyp(sel.x - P.x, sel.y - P.y) / 10)
	var w: World = sim.world
	var bad: bool = w.in_lake(sel.x, sel.y, 10) or w.in_lava(sel.x, sel.y, 5) or sim.dg != null
	if sel.k == "camp":
		var sl: Dictionary = sel.s
		var st: Dictionary = sim.slot_state(sl)
		var nm: String = DB.camp_name(sl)
		map_lbl.text = "[b][color=" + DB.camp_col(int(sl.lv), int(P.lv)).to_html(false) + "]" + nm + " · Lv." + str(sl.lv) + "[/color][/b]\n" + String(DB.MOBS[sl.type].name) + " · " + str(st.alive) + "/" + str(sl.n) + " canavar · " + str(dm) + " m · " + DB.TIER_NAMES[int(sl.t)]
		map_tgt = "goto:" + nm + ":" + str(int(sl.x)) + ":" + str(int(sl.y))
	else:
		var ti: int = w.town_at(sel.x, sel.y)
		var place: String = w.towns[ti].name if ti >= 0 else DB.TIER_NAMES[w.tier_at(sel.x, sel.y)]
		map_lbl.text = "[b]" + place + "[/b]\n" + ("Göl ya da lav: oraya yürünmez" if bad else str(dm) + " m uzakta")
		map_tgt = "" if bad else "goto:" + place + ":" + str(int(sel.x)) + ":" + str(int(sel.y))
	map_go.disabled = map_tgt == "" or dm < 3
	map_info.visible = true
	_map_layout()

# ---------- 7.7: hikâye kutusu ----------
func _build_story() -> void:
	story_box = PanelContainer.new()
	story_box.add_theme_stylebox_override("panel", _sb(Color(.08, .06, .11, .93), Color("#d9b45a"), 14, 2, 10))
	story_box.visible = false
	story_box.gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			_story_next())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_box.add_child(h)
	var fr := PanelContainer.new()
	fr.add_theme_stylebox_override("panel", _sb(Color(.18, .14, .1, 1), Color("#8a6a3a"), 10, 2, 2))
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.custom_minimum_size = Vector2(78, 78)
	fr.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(fr)
	story_pic = TextureRect.new()
	story_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	story_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	story_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	story_pic.custom_minimum_size = Vector2(74, 74)
	story_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.add_child(story_pic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	story_name = Label.new()
	story_name.add_theme_font_size_override("font_size", 15)
	story_name.add_theme_color_override("font_color", Color("#ffd34d"))
	v.add_child(story_name)
	story_txt = RichTextLabel.new()
	story_txt.bbcode_enabled = true
	story_txt.fit_content = true
	story_txt.scroll_active = false
	story_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_txt.add_theme_font_size_override("normal_font_size", 14)
	story_txt.custom_minimum_size = Vector2(0, 60)
	v.add_child(story_txt)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(row)
	var skip := _btn(["Geç", "storyskip", true, false])
	skip.custom_minimum_size = Vector2(64, 32)
	skip.pressed.connect(func(): _story_end())
	row.add_child(skip)
	var nx := _btn(["Devam ▸", "storynext", true, true])
	nx.custom_minimum_size = Vector2(92, 32)
	nx.pressed.connect(func(): _story_next())
	row.add_child(nx)
	root.add_child(story_box)

## Bir sahneyi sıraya koy (oyun içinde bir pencere açık değilken gösterilir)
func story_play(i: int) -> void:
	story_q.append(i)

func _story_try() -> void:
	if story_on or story_q.is_empty() or dim.visible or sim.P == null:
		return
	var i: int = story_q.pop_front()
	story_lines = sim.story_at(i)
	if story_lines.is_empty():
		return
	story_i = -1
	story_on = true
	story_box.visible = true
	chat_open = false
	_chat_show()
	sim.toast("Bölüm: " + String(DB.STORY_T.get(i, "")), "#ffd34d")
	_story_next()

func _story_next() -> void:
	if not story_on:
		return
	# yazı daha akıyorsa önce tamamla
	if story_i >= 0 and story_txt.visible_ratio < 1.0:
		story_txt.visible_ratio = 1.0
		return
	story_i += 1
	if story_i >= story_lines.size():
		_story_end()
		return
	var ln: Array = story_lines[story_i]
	var me: bool = ln[0] == "p"
	var sheet: String = DB.sheet(int(sim.P.cls), int(sim.P.race), int(sim.P.gen)) if me else ("aga" if int(sim.P.race) == 0 else "aga_g")
	story_pic.texture = _portrait(sheet)
	story_pic.flip_h = me
	story_name.text = sim.P.name if me else ("Ağa Bora" if int(sim.P.race) == 0 else "Gob Beyi Hırlak")
	story_name.add_theme_color_override("font_color", Color("#7dd3ff") if me else Color("#ffd34d"))
	story_txt.text = String(ln[1]).replace("{ad}", "[b]" + sim.P.name + "[/b]")
	story_txt.visible_ratio = 0.0
	sim.beep(440 if me else 330, .05, "triangle", .02, 0)
	_layout()

func _story_end() -> void:
	story_on = false
	story_box.visible = false
	_layout()

## Karakter çiziminden yüz ve gövde (aşağı bakan ilk kare)
func _portrait(sheet: String) -> Texture2D:
	if not Sheets.chars.has(sheet):
		return null
	var sh: Dictionary = Sheets.chars[sheet]
	var a: Dictionary = sh.anims.walk
	var row: int = 2 if int(a.rows) == 4 else 0
	var at := AtlasTexture.new()
	at.atlas = sh.tex
	at.region = Rect2(a.x, a.y + row * a.h + 4, a.w, a.h * .62)
	return at

# ---------- 7.7: daha güçlü eşya kartı ----------
func _build_better() -> void:
	better_box = PanelContainer.new()
	better_box.add_theme_stylebox_override("panel", _sb(Color(.08, .06, .11, .9), Color("#7dffb0"), 12, 2, 8))
	better_box.visible = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	better_box.add_child(h)
	better_ic = TextureRect.new()
	better_ic.custom_minimum_size = Vector2(36, 36)
	better_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	better_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(better_ic)
	better_lbl = RichTextLabel.new()
	better_lbl.bbcode_enabled = true
	better_lbl.fit_content = true
	better_lbl.scroll_active = false
	better_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	better_lbl.custom_minimum_size = Vector2(150, 0)
	better_lbl.add_theme_font_size_override("normal_font_size", 12)
	better_lbl.add_theme_font_size_override("bold_font_size", 13)
	better_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(better_lbl)
	var b := Button.new()
	b.text = "Giy"
	b.theme_type_variation = "BtnP"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(58, 36)
	b.pressed.connect(func():
		if better_id != "":
			ui_act.emit("eq:" + better_id)
		better_box.visible = false)
	h.add_child(b)
	var x := Button.new()
	x.text = "×"
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.custom_minimum_size = Vector2(28, 36)
	x.pressed.connect(func(): better_box.visible = false)
	h.add_child(x)
	root.add_child(better_box)

func _better_show(id: String, gain: int) -> void:
	var it = null
	for e in sim.P.inv:
		if String(e.id) == id:
			it = e
	if it == null:
		return
	better_id = id
	better_t = 9.0
	var wi = Sheets.wicon(String(it.get("vis", ""))) if it.slot == "sil" else null
	better_ic.texture = wi if wi != null else icons.get(it.slot)
	better_lbl.text = "[color=#7dffb0]Daha güçlü eşya[/color]\n[b][color=" + String(DB.RAR[int(it.r)].c) + "]" + String(it.name) + "[/color][/b]  [color=#7dffb0]+" + U.fmt(gain) + " Güç ▲[/color]"
	better_box.visible = true
	better_box.reset_size()
	_layout()

func _badge(b: Button, t: String) -> void:
	var bd: Label = b.get_node_or_null("rozet")
	if bd == null:
		return
	bd.visible = t != ""
	bd.text = t
	bd.reset_size()
	bd.position = Vector2(b.size.x / 2 + 4, 0)

func _icon_btn(icon: String, text := "") -> Button:
	var b = Button.new()
	if icon != "":
		b.icon = icons[icon]
		b.expand_icon = true
	b.text = text
	b.custom_minimum_size = Vector2(48, 48)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_constant_override("icon_max_width", 26)
	return b

func _build_hud() -> void:
	status = Status.new()
	status.sim = sim
	status.position = Vector2(6, 6)
	status.size = Vector2(238, 94)
	for k in ["akinci", "yayci", "simya"]:
		status.cls_ic[k] = icons.get(k)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(status)
	quest_box = PanelContainer.new()
	quest_box.add_theme_stylebox_override("panel", _sb(Color("#0f0b1690"), Color(0, 0, 0, 0), 8, 0, 6))
	quest_box.position = Vector2(8, 104)
	quest_box.mouse_filter = Control.MOUSE_FILTER_STOP
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 2)
	quest_box.add_child(qv)
	quest_head = Button.new()
	quest_head.flat = true
	quest_head.focus_mode = Control.FOCUS_NONE
	quest_head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	quest_head.add_theme_font_size_override("font_size", 12)
	quest_head.add_theme_color_override("font_color", Color("#f2c94c"))
	quest_head.custom_minimum_size.y = 22
	quest_head.text = "▾ Görevler"
	quest_head.pressed.connect(func():
		quest_open = not quest_open
		quest_lbl.visible = quest_open
		quest_head.text = ("▾ " if quest_open else "▸ ") + "Görevler"
		quest_box.reset_size())
	qv.add_child(quest_head)
	quest_lbl = RichTextLabel.new()
	quest_lbl.bbcode_enabled = true
	quest_lbl.fit_content = true
	quest_lbl.scroll_active = false
	quest_lbl.custom_minimum_size = Vector2(250, 0)
	quest_lbl.add_theme_font_size_override("normal_font_size", 12)
	quest_lbl.add_theme_font_size_override("bold_font_size", 12)
	quest_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	quest_lbl.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			cmd.emit({"c": "autoq"}))
	qv.add_child(quest_lbl)
	root.add_child(quest_box)
	mini = MiniScript.new()
	mini.sim = sim
	mini.size = Vector2(116, 116)
	mini.mouse_filter = Control.MOUSE_FILTER_STOP
	mini.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			open_map())
	root.add_child(mini)
	b_gear = Button.new()
	b_gear.icon = icons["ui_gear"]
	b_gear.expand_icon = true
	b_gear.focus_mode = Control.FOCUS_NONE
	b_gear.tooltip_text = "Ayarlar"
	b_gear.custom_minimum_size = Vector2(36, 36)
	b_gear.add_theme_constant_override("icon_max_width", 26)
	var gsb := _sb(Color(.07, .05, .1, .72), Color("#d9b45a"), 18, 2, 3)
	b_gear.add_theme_stylebox_override("normal", gsb)
	b_gear.add_theme_stylebox_override("hover", gsb)
	b_gear.add_theme_stylebox_override("focus", gsb)
	b_gear.add_theme_stylebox_override("pressed", _sb(Color(.25, .2, .1, .85), Color("#ffd34d"), 18, 2, 3))
	b_gear.pressed.connect(func(): ui_act.emit("mt:ayar"))
	root.add_child(b_gear)
	zone_lbl = Label.new()
	zone_lbl.add_theme_font_size_override("font_size", 12)
	zone_lbl.add_theme_stylebox_override("normal", _sb(Color(.06, .04, .09, .78), Color(1, 1, 1, .15), 9, 1, 3))
	zone_lbl.add_theme_constant_override("outline_size", 4)
	zone_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8))
	zone_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(zone_lbl)
	bar = PanelContainer.new()
	# yarı saydam: arkadaki dünya görünür
	bar.add_theme_stylebox_override("panel", _sb(Color(.07, .05, .1, .5), Color(1, 1, 1, .14), 18, 1, 4))
	root.add_child(bar)
	top_btns = BoxContainer.new()
	top_btns.vertical = false
	top_btns.add_theme_constant_override("separation", 2)
	bar.add_child(top_btns)
	b_bag = _bar_btn("ui_bag", "Çanta")
	b_bag.pressed.connect(func(): ui_act.emit("open:bag"))
	b_char = _bar_btn("ui_char", "Karakter")
	b_char.pressed.connect(func(): ui_act.emit("mt:durum"))
	b_skill = _bar_btn("ui_skill", "Beceri")
	b_skill.pressed.connect(func(): ui_act.emit("mt:beceri"))
	b_quest = _bar_btn("ui_quest", "Görevler")
	b_quest.pressed.connect(func(): ui_act.emit("mt:gunluk"))
	b_pet = _bar_btn("ui_pet", "Pet")
	b_pet.pressed.connect(func(): ui_act.emit("open:pets"))
	b_chat = _bar_btn("i_chat", "Sohbet")
	b_chat.pressed.connect(toggle_chat)
	b_horse = _bar_btn("i_horse", "Bin")
	b_horse.pressed.connect(func(): cmd.emit({"c": "mount"}))
	b_exit = _bar_btn("i_door", "Çık")
	b_exit.pressed.connect(func(): cmd.emit({"c": "leave_dg"}))
	b_menu = _bar_btn("ui_menu", "Menü")
	b_menu.pressed.connect(func(): ui_act.emit("open:menu"))
	b_snd = _bar_btn("snd", "Ses")
	b_snd.pressed.connect(func(): ui_act.emit("snd"))
	for b in [b_bag, b_char, b_skill, b_quest, b_pet, b_chat, b_horse, b_exit, b_snd, b_menu]:
		top_btns.add_child(b)
	b_snd.visible = false   # ses ayarları sağ üstteki dişlide (Ayarlar)
	# sol altta açılıp kapanan sohbet kutusu (Genel / Irk / Klan)
	chat_bar = PanelContainer.new()
	chat_bar.add_theme_stylebox_override("panel", _sb(Color("#0f0b16c8"), Color(1, 1, 1, .08), 10, 1, 6))
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 3)
	chat_head = Button.new()
	chat_head.flat = true
	chat_head.focus_mode = Control.FOCUS_NONE
	chat_head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	chat_head.add_theme_font_size_override("font_size", 12)
	chat_head.add_theme_color_override("font_color", Color("#9fd8ff"))
	chat_head.custom_minimum_size.y = 22
	chat_head.pressed.connect(func():
		chat_open = not chat_open
		_chat_show())
	cv.add_child(chat_head)
	chat_prev = RichTextLabel.new()
	chat_prev.bbcode_enabled = true
	# yazı genişliği kutuyu büyütmesin: sabit 2 satır, sığmayan kısım kırpılır
	chat_prev.fit_content = false
	chat_prev.custom_minimum_size = Vector2(0, 32)
	chat_prev.scroll_active = false
	chat_prev.autowrap_mode = TextServer.AUTOWRAP_OFF
	chat_prev.clip_contents = true
	chat_prev.add_theme_font_size_override("normal_font_size", 11)
	chat_prev.add_theme_font_size_override("bold_font_size", 11)
	chat_prev.gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			chat_open = true
			_chat_show())
	cv.add_child(chat_prev)
	chat_tabs = HBoxContainer.new()
	chat_tabs.add_theme_constant_override("separation", 3)
	cv.add_child(chat_tabs)
	chat_rt = RichTextLabel.new()
	chat_rt.bbcode_enabled = true
	chat_rt.scroll_following = true
	chat_rt.custom_minimum_size = Vector2(0, 150)
	chat_rt.add_theme_font_size_override("normal_font_size", 12)
	chat_rt.add_theme_font_size_override("bold_font_size", 12)
	cv.add_child(chat_rt)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 4)
	chat_in = LineEdit.new()
	chat_in.placeholder_text = "Mesaj yaz…"
	chat_in.max_length = 120
	chat_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_in.custom_minimum_size.y = 32
	chat_in.add_theme_font_size_override("font_size", 13)
	chat_in.text_submitted.connect(func(t):
		_send_chat())
	var sb := Button.new()
	sb.text = "Yaz"
	sb.focus_mode = Control.FOCUS_NONE
	sb.custom_minimum_size = Vector2(44, 32)
	sb.add_theme_font_size_override("font_size", 12)
	sb.pressed.connect(_send_chat)
	ch.add_child(chat_in)
	ch.add_child(sb)
	cv.add_child(ch)
	chat_body = [chat_tabs, chat_rt, ch]
	chat_bar.add_child(cv)
	chat_bar.visible = false
	root.add_child(chat_bar)
	boss_box = VBoxContainer.new()
	boss_box.add_theme_constant_override("separation", 2)
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_lbl = Label.new()
	boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_lbl.add_theme_font_size_override("font_size", 15)
	boss_lbl.add_theme_constant_override("outline_size", 5)
	boss_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85))
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.custom_minimum_size = Vector2(0, 10)
	boss_box.add_child(boss_lbl)
	boss_box.add_child(boss_bar)
	root.add_child(boss_box)
	toast_lbl = Label.new()
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.add_theme_font_size_override("font_size", 26)
	toast_lbl.add_theme_constant_override("outline_size", 8)
	toast_lbl.add_theme_color_override("font_outline_color", Color(.05, .02, .08, .9))
	toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(toast_lbl)
	log_box = VBoxContainer.new()
	log_box.add_theme_constant_override("separation", 1)
	log_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(log_box)
	tip_box = PanelContainer.new()
	tip_box.add_theme_stylebox_override("panel", _sb(Color("#241a30f0"), Color("#8a6ab0"), 12, 1, 12))
	var th_ = HBoxContainer.new()
	tip_lbl = Label.new()
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip_lbl.add_theme_font_size_override("font_size", 12)
	var tx = Button.new()
	tx.text = "×"
	tx.focus_mode = Control.FOCUS_NONE
	tx.custom_minimum_size = Vector2(36, 36)
	tx.pressed.connect(func(): tip_box.visible = false)
	th_.add_child(tip_lbl)
	th_.add_child(tx)
	tip_box.add_child(th_)
	tip_box.visible = false
	root.add_child(tip_box)
	set_accent(accent)

func toggle_chat() -> void:
	chat_open = true
	_chat_show()
	chat_in.grab_focus()

## Kutuyu aç/kapat. Kapalıyken: başlık, okunmamış sayısı ve son 2 mesaj.
## Açıkken (dikey ekranda): ekran boyu geniş, uzun bir kutu; saldırı ve beceri tuşları gizlenir.
func _chat_show() -> void:
	for n in chat_body:
		n.visible = chat_open
	chat_prev.visible = not chat_open and not chat_recent.is_empty()
	if chat_open:
		chat_unread[chat_ch] = 0
		_chat_tabs()
		_chat_fill()
		pad.reset()
		if sim != null and sim.P != null:
			_chat_hp = float(sim.P.hp)
	else:
		chat_in.release_focus()
		_chat_prev_fill()
	_chat_head()
	_layout()

func _chat_prev_fill() -> void:
	chat_prev.clear()
	chat_prev.append_text("\n".join(chat_recent))

func _chat_head() -> void:
	var un: int = chat_unread.g + chat_unread.r + chat_unread.k
	chat_head.text = ("▾ Sohbet   ✕ kapat" if chat_open else "▸ Sohbet") + (" (" + str(un) + ")" if un > 0 and not chat_open else "")

func chat_focused() -> bool:
	return chat_bar.visible and chat_in.has_focus()

func _send_chat() -> void:
	var t := chat_in.text.strip_edges()
	chat_in.text = ""
	if t != "":
		chat_send.emit(t, "g" if chat_ch == "s" else chat_ch)
	chat_in.release_focus()

## Sohbet kanalları: Genel (herkes), Irk (yalnız kendi ırkın), Klan (yalnız klanın)
func _chat_tabs() -> void:
	for c in chat_tabs.get_children():
		c.queue_free()
	var rn: String = DB.RACES[int(sim.P.race)].name if sim.P != null else "Irk"
	for e in [["g", "Genel"], ["r", rn], ["k", "Klan"], ["s", "Kayıt"]]:
		var b := Button.new()
		var n: int = chat_unread[e[0]] if e[0] != "s" else 0
		b.text = e[1] + (" (" + str(n) + ")" if n > 0 and e[0] != chat_ch else "")
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 24)
		b.add_theme_font_size_override("font_size", 11)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if e[0] == chat_ch:
			b.theme_type_variation = "BtnP"
		chat_tabs.add_child(b)
		# dar ekranda sohbet kutusu beceri tuşlarına taşmasın: ince kenar, sığmayan yazı kırpılır
		b.clip_text = true
		for stn in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sbx = b.get_theme_stylebox(stn, b.theme_type_variation if b.theme_type_variation != "" else "Button")
			if sbx != null:
				var sb2: StyleBox = sbx.duplicate()
				sb2.content_margin_left = 3
				sb2.content_margin_right = 3
				b.add_theme_stylebox_override(stn, sb2)
		var k: String = e[0]
		b.pressed.connect(func():
			chat_ch = k
			chat_unread[k] = 0
			_chat_tabs()
			_chat_fill())

func _chat_fill() -> void:
	chat_rt.clear()
	var L: Array = chat_log[chat_ch]
	if L.is_empty():
		var hint := {"s": "Oyun olayları burada yazılır.", "g": "Herkese açık sohbet.", "r": "Yalnız ırkın görür.", "k": "Klana katıl: Menü > Klan." if sim.P == null or String(sim.P.get("clan", "")) == "" else "Klan sohbeti."}
		chat_rt.append_text("[color=#9a8fb0]" + hint[chat_ch] + "[/color]")
		return
	chat_rt.append_text("\n".join(L))

func add_chat(ch: String, nm: String, col: Color, msg: String) -> void:
	if not chat_log.has(ch):
		ch = "g"
	var safe: String = msg.replace("[", "(").replace("]", ")")
	var line: String = ("[b][color=" + col.to_html() + "]" + nm.replace("[", "(") + ":[/color][/b] " if nm != "" else "[color=" + col.to_html() + "]") + safe + ("" if nm != "" else "[/color]")
	chat_log[ch].append(line)
	if chat_log[ch].size() > 60:
		chat_log[ch].pop_front()
	if ch != "s":
		chat_recent.append(line)
		while chat_recent.size() > 2:
			chat_recent.pop_front()
		if not chat_open:
			_chat_prev_fill()
			if not chat_prev.visible:
				chat_prev.visible = true
				_layout()
	if chat_open and ch == chat_ch:
		chat_rt.append_text(("\n" if chat_log[ch].size() > 1 else "") + line)
	else:
		chat_unread[ch] += 1
		if chat_open:
			_chat_tabs()
		_chat_head()

func _layout() -> void:
	var s: Vector2 = root.get_viewport_rect().size
	var portrait = s.x < s.y * 1.05
	# sohbet kutusu sol altta: dikeyde beceri tuşlarının soluna sığar
	# beceri kümesinin sol kenarı: s.x - 209 (sol beceri tuşu); arada 7 px boşluk bırak
	var cw: float = clampf(s.x - 224, 140, 330) if portrait else clampf((s.x - minf(480, s.x * .5)) / 2 - 18, 150, 330)
	# dikeyde açık sohbet büyük: ekran boyu geniş, uzun; tuşlar gizli
	var big: bool = portrait and chat_open and chat_bar.visible
	pad.chat_big = big or story_on
	if story_on:
		chat_bar.visible = false
	elif chat_enabled and bar.visible and not chat_bar.visible:
		chat_bar.visible = true
	if big:
		cw = s.x - 16
		chat_rt.custom_minimum_size.y = clampf(s.y * .3, 150, 300)
	else:
		chat_rt.custom_minimum_size.y = 120.0 if not portrait else 110.0
	chat_bar.custom_minimum_size.x = cw
	chat_bar.size = Vector2(cw, 0)
	chat_bar.reset_size()
	# içerik kutuyu genişletmesin (sekmeler dar ekranda kısalır)
	if chat_bar.size.x > cw + 1:
		chat_bar.size.x = cw
	chat_bar.position = Vector2((s.x - cw - 8) if pad.lefty else 8.0, s.y - pad.bar_h - 8 - chat_bar.size.y)
	mini.position = Vector2(s.x - 127, 12)
	# hikâye kutusu: altta, çubuğun hemen üstünde; kart: çubuğun üstünde ortada
	var bar_top: float = s.y - (bar.size.y + 10 if portrait else bar.size.y + 8)
	if story_box != null:
		var sw: float = minf(s.x - 16, 640)
		story_box.custom_minimum_size.x = sw
		story_box.size = Vector2(sw, 0)
		story_box.reset_size()
		story_box.position = Vector2((s.x - sw) / 2, bar_top - story_box.size.y - 8)
	if better_box != null and better_box.visible:
		better_box.reset_size()
		better_box.position = Vector2((s.x - better_box.size.x) / 2, bar_top - better_box.size.y - (8 if not portrait else 236))
	b_gear.size = Vector2(36, 36)
	b_gear.position = Vector2(s.x - 40, 4)
	zone_lbl.reset_size()
	zone_lbl.position = Vector2(s.x - 69 - zone_lbl.size.x / 2, 136)
	# alt menü çubuğu: dikeyde ekran boyu, yatayda ortada
	var barw: float = (s.x - 12) if portrait else minf(480, s.x * .5)
	bar.custom_minimum_size.x = barw
	bar.size = Vector2(barw, 0)
	bar.position = Vector2((s.x - barw) / 2, s.y - bar.size.y - 6)
	pad.bar_rect = Rect2(bar.position, bar.size)
	pad.block_rects = [Rect2(chat_bar.position, chat_bar.size), Rect2(quest_box.position, quest_box.size)]
	if story_on:
		pad.block_rects.append(Rect2(story_box.position, story_box.size))
	if better_box.visible:
		pad.block_rects.append(Rect2(better_box.position, better_box.size))
	pad.bar_h = (bar.size.y + 8) if portrait else 0.0
	var qw = minf(250, s.x - 150)
	quest_lbl.custom_minimum_size.x = qw
	quest_box.size.x = qw + 12
	var bw = minf(380, s.x - 140) if portrait else minf(420, s.x - 640)
	if pad.lefty and not portrait:
		# solak yatay: savaş tuşları solda, görev kutusu sağ üstte haritanın yanına geçer
		quest_box.position = Vector2(s.x - 134 - quest_box.size.x, (12.0 + boss_box.size.y + 6) if boss_box.visible else 8.0)
	else:
		quest_box.position = Vector2(8, 104)
	var by = quest_box.position.y + quest_box.size.y + 6
	boss_box.position = Vector2((s.x - bw) / 2 - (30 if portrait else 0), by if portrait else 12.0)
	boss_box.size.x = bw
	toast_lbl.position = Vector2(20, s.y * .24)
	toast_lbl.size = Vector2(s.x - 40, 40)
	log_box.position = Vector2(10, s.y - (330 if portrait else 250) - pad.bar_h)
	log_box.size = Vector2(minf(300, s.x * .62), 80)
	var tw = (qw + 40) if portrait else minf(400, s.x - 90)
	tip_box.position = Vector2(8, by + (44 if boss_box.visible and portrait else 0))
	tip_lbl.custom_minimum_size.x = tw - 60
	tip_box.custom_minimum_size.x = tw
	tip_box.size = Vector2(tw, 0)
	if map_scr != null and map_scr.visible:
		_map_layout()

func set_playing(on: bool) -> void:
	log_box.visible = false
	for n in [status, quest_box, mini, zone_lbl, bar, chat_bar, pad, b_gear]:
		n.visible = on
	if not on:
		boss_box.visible = false
		tip_box.visible = false
		toast_lbl.text = ""
	start_screen.visible = not on
	chat_bar.visible = on and chat_enabled
	if on:
		sel_screen.visible = false
		_chat_show()

func set_ui_alpha(a: float) -> void:
	ui_alpha = clampf(a, .3, 1.0)
	for n in [status, quest_box, mini, zone_lbl, bar, chat_bar, b_gear]:
		n.modulate.a = ui_alpha

func set_chat_enabled(on: bool) -> void:
	chat_enabled = on
	chat_bar.visible = on and sim != null and sim.P != null and sim.started

func update_hud() -> void:
	if sim.P == null:
		return
	_layout()
	var P = sim.P
	# büyük sohbet açıkken vurulursan sohbet küçülür, savaş tuşları geri gelir
	if pad.chat_big and _chat_hp >= 0 and float(P.hp) < _chat_hp - .5:
		chat_open = false
		_chat_show()
		sim.toast("Saldırı altındasın!", "#ff8a8a")
	_chat_hp = float(P.hp)
	var zn: String = ("Arena" if sim.dg.get("arena", false) else "Mühür Kulesi") if sim.dg != null else (DB.TIER_NAMES[P.zone] if P.zone >= 0 else sim.town_name())
	zone_lbl.text = ("☾ " if sim.is_night() else "☀ ") + zn + (" · Bereket " + str(ceili(sim.bless_t)) + " sn" if sim.bless_t > 0 else "")
	if net != null and net.online():
		zone_lbl.text += "\nÇevrimiçi: " + str(net.others.size() + 1)
	b_chat.visible = false
	var un: int = chat_unread.g + chat_unread.r + chat_unread.k
	b_chat.text = "Sohbet" + (" (" + str(un) + ")" if un > 0 and not chat_bar.visible else "")
	zone_lbl.add_theme_color_override("font_color", Color(DB.TIER_COL[P.zone]) if P.zone >= 0 else Color.WHITE)
	b_horse.visible = P.horse and sim.dg == null
	b_horse.text = "İn" if P.mount else "Bin"
	b_exit.visible = sim.dg != null
	# rozetler: dağıtılacak puanlar, yeni eşya, alınacak ödül
	_badge(b_char, str(P.sp) if P.sp > 0 else "")
	_badge(b_skill, str(P.kp) if P.kp > 0 else "")
	_badge(b_bag, "!" if bag_new else ("dolu" if P.inv.size() >= DB.BAG else ""))
	_badge(b_quest, "")
	var sdn: int = sim.sefer_done_n()
	_badge(b_pet, str(sdn) if sdn > 0 else "")
	_story_try()
	if story_on and story_txt.visible_ratio < 1.0:
		story_txt.visible_ratio = minf(1.0, story_txt.visible_ratio + get_process_delta_time() * 40.0 / maxf(10.0, story_txt.get_total_character_count()))
	if better_box.visible:
		better_t -= get_process_delta_time()
		var still := false
		for e in P.inv:
			if String(e.id) == better_id:
				still = true
		if better_t <= 0 or not still or dim.visible:
			better_box.visible = false
	if weather.wname != "" and weather.amt > .3:
		zone_lbl.text += " · " + weather.wname
	_badge(b_menu, "!" if (sim.login_can() or sim.evt.k != "") else "")
	# boss / savaş / zindan şeridi
	var fill: StyleBoxFlat = boss_bar.get_theme_stylebox("fill").duplicate()
	if sim.boss != null:
		boss_box.visible = true
		boss_lbl.text = String(sim.boss.get("name", DB.MOBS[sim.boss.type].name)) + " Lv." + str(sim.boss.lv)
		if sim.dg != null and sim.dg.get("arena", false):
			var at: int = int(ceil(sim.dg.t))
			boss_lbl.text = "Arena · " + boss_lbl.text + " · %d:%02d" % [at / 60, at % 60]
		boss_bar.value = 100.0 * sim.boss.hp / sim.boss.maxHp
		fill.bg_color = Color("#ff4a3a")
	elif sim.war != null:
		boss_box.visible = true
		var tt = maxi(0, ceili(sim.war.t))
		boss_lbl.text = "Sancak Savaşı · %d:%02d · bayrak %%%d" % [tt / 60, tt % 60, int(sim.war.cap)]
		boss_bar.value = sim.war.cap
		fill.bg_color = accent
	elif sim.dg != null:
		boss_box.visible = true
		boss_lbl.text = "Mühür Kulesi · Kat " + str(sim.dg.f) + "/5" + (" · kapı açık" if sim.dg.st == "portal" else "")
		boss_bar.value = 100.0 * (sim.dg.f - 1 + (sim.dg.w / 3.0 if sim.dg.st == "fight" else 1.0)) / 5.0
		fill.bg_color = Color("#b48cff")
	else:
		boss_box.visible = false
	boss_bar.add_theme_stylebox_override("fill", fill)
	# görev kutusu
	var q = sim.quest
	var txt = ""
	if sim.mq.i < DB.MQ.size():
		txt += "[color=#f2c94c]★ " + Panels.esc(sim.mq_text()) + "[/color]"
	if q != null:
		txt += ("\n" if txt != "" else "") + "[b]" + sim.quest_text(q) + " " + str(q.p) + "/" + str(q.n) + "[/b]"
	# 8.1 Görev Panosu işleri
	var pa = sim.P.get("pano")
	if pa is Array:
		for pq in pa:
			var pd: bool = sim.pano_done(pq)
			txt += ("\n" if txt != "" else "") + "[color=" + ("#ffe27a" if pd else "#e8d39a") + "][font_size=12]" + Panels.esc(sim.pano_line(pq)) + (" · teslim et" if pd else "") + "[/font_size][/color]"
	var ws: String = String(sim.wb.st)
	if ws == "warn" or ws == "live":
		var tt: int = int(ceil(sim.wb.t if ws == "warn" else sim.wb.life))
		txt += "\n[color=#ffb35c][b]Dünya Boss'u " + ("geliyor " if ws == "warn" else "savaşta ") + "%d:%02d" % [tt / 60, tt % 60] + "[/b] · " + sim.wb_place() + "[/color]"
	elif txt != "" and not sim.auto.av:
		txt += "\n[color=#9a8fb0][font_size=11]Dokun: oto görev[/font_size][/color]"
	var ed = sim.evt_def()
	if sim.evt.k != "" and ed != null:
		var et: int = int(ceil(sim.evt.t))
		txt += "\n[color=" + String(ed.c) + "][b]" + String(ed.n) + "[/b] %d:%02d[/color]" % [et / 60, et % 60]
	if sim.auto.av:
		txt += "\n[color=#5dff8a][font_size=12]Oto Av · " + (sim.auto_st if sim.auto_st != "" else "açık") + " · " + str(int(sim.auto_ss.k)) + " kesim[/font_size][/color]"
	if sim.go != null:
		txt += "\n[color=#a8e88a][font_size=12]Yürüyor: " + String(sim.go.n) + "[/font_size][/color]"
	var D = sim.P.get("dfn")
	if D != null:
		txt += "\n[color=#ffe27a][font_size=12]Define: altın oku izle · " + str(int(U.hyp(float(D.x) - sim.P.x, float(D.y) - sim.P.y) / 10)) + " m[/font_size][/color]"
	var tt: String = sim.tut_text()
	if tt != "":
		txt += "\n[color=#7dd3ff][font_size=11]" + Panels.esc(tt) + "[/font_size][/color]"
	if quest_lbl.text != txt:
		quest_lbl.text = txt
		quest_box.reset_size()

func step(dt: float) -> void:
	overlay.step(dt)
	if start_screen.visible and pv != null:
		pv_t += dt
		pv.queue_redraw()
	# eski satırlar 6 saniyede söner
	var now := Time.get_ticks_msec()
	var kids := log_box.get_children()
	for i in mini(kids.size(), logs.size()):
		var age: float = (now - int(logs[i][2])) / 1000.0
		kids[i].modulate.a = clampf(1.0 - (age - 5.0), 0.0, 1.0)
	if toast_t > 0:
		toast_t -= dt
		toast_lbl.modulate.a = clampf(toast_t / .5, 0, 1)
	if tip_t > 0:
		tip_t -= dt
		if tip_t <= 0:
			tip_box.visible = false

func on_event(kind: String, d: Dictionary) -> void:
	match kind:
		"story":
			story_play(int(d.i))
		"better":
			_better_show(String(d.id), int(d.g))
		"toast":
			toast_lbl.text = d.t
			toast_lbl.add_theme_color_override("font_color", Color(d.c))
			toast_lbl.modulate.a = 1
			toast_t = 2.6
		"log", "chat":
			if kind == "log":
				add_chat("s", "", Color(d.get("c", "#cfc8d8")).lerp(Color("#cfc8d8"), .3), String(d.t))
				if d.get("ann", false):
					add_chat("g", "", Color(d.get("c", "#ffe08a")), String(d.t))
				return
			logs.append([d.t, Color(d.get("c", "#ffffff")), Time.get_ticks_msec()])
			hist.append([d.t, d.get("c", "#ffffff"), kind])
			if hist.size() > 60:
				hist.pop_front()
			if logs.size() > 3:
				logs.pop_front()
			for c in log_box.get_children():
				c.queue_free()
			for i in logs.size():
				var l = Label.new()
				l.text = logs[i][0]
				l.add_theme_color_override("font_color", logs[i][1])
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.add_theme_font_size_override("font_size", 12)
				l.add_theme_constant_override("outline_size", 4)
				l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85))
				l.modulate.a = .55 + .45 * float(i + 1) / logs.size()
				l.custom_minimum_size.x = log_box.size.x
				log_box.add_child(l)
		"txt":
			if show_dmg or not String(d.t).is_valid_int():
				overlay.add_text(d)
		"tip":
			if not tips_on:
				return
			var k: String = d.k
			if k == "start":
				k = "start_touch" if DisplayServer.is_touchscreen_available() else "start_key"
			if DB.TIPS.has(k):
				tip_lbl.text = DB.TIPS[k]
				tip_box.visible = true
				tip_t = 5.0
		"bag_new":
			bag_new = true

# ---------- pencereler ----------
func _build_panel() -> void:
	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, .28)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			ui_act.emit("close"))
	root.add_child(dim)
	pbox = PanelContainer.new()
	dim.add_child(pbox)
	var v = VBoxContainer.new()
	pbox.add_child(v)
	var hdr = HBoxContainer.new()
	hdr.alignment = BoxContainer.ALIGNMENT_END
	var x = Button.new()
	x.text = "×"
	x.focus_mode = Control.FOCUS_NONE
	x.custom_minimum_size = Vector2(44, 44)
	x.add_theme_font_size_override("font_size", 24)
	x.pressed.connect(func(): ui_act.emit("close"))
	hdr.add_child(x)
	v.add_child(hdr)
	pscroll = ScrollContainer.new()
	pscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(pscroll)
	pvbox = VBoxContainer.new()
	pvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pscroll.add_child(pvbox)

func panel_open() -> bool:
	return dim.visible

func close_panel() -> void:
	dim.visible = false

static func b_(s) -> String:
	return "[b]" + str(s) + "[/b]"

func relayout() -> void:
	_fit_start()
	if sel_v != null:
		sel_v.custom_minimum_size.x = minf(520, root.get_viewport_rect().size.x - 30)
	if sim != null and sim.P != null:
		_layout()
	pad._layout()

func _rich(s: String, size := 15) -> RichTextLabel:
	var r = RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = s
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	return r

func _btn(e: Array) -> Button:
	var b = Button.new()
	b.text = e[0]
	b.disabled = not e[2]
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	if e[3]:
		b.theme_type_variation = "BtnP"
	var a: String = e[1]
	b.pressed.connect(func(): ui_act.emit(a))
	return b

func _tile(it, a: String, sel: bool, slot := "") -> Button:
	var b = Button.new()
	b.custom_minimum_size = Vector2(50, 50)
	b.focus_mode = Control.FOCUS_NONE
	var col = Color(DB.RAR[it.r].c) if it != null else Color("#3a3046")
	var s = _sb(Color("#1d1726") if it != null else Color("#15101b"), Color.WHITE if sel else col, 8, 3 if sel else 2, 4)
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, s)
	if it != null:
		var wi = Sheets.wicon(String(it.get("vis", ""))) if it.slot == "sil" else null
		b.icon = wi if wi != null else icons[it.slot]
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var ic: Color = Color.WHITE if wi != null else col
		b.add_theme_color_override("icon_normal_color", ic)
		b.add_theme_color_override("icon_hover_color", ic.lightened(.2))
		b.add_theme_color_override("icon_pressed_color", ic)
		if a.begins_with("sel:") and sim.P != null and sim.P.eq.get(it.slot) != it and (it.slot != "sil" or int(it.get("cls", sim.P.cls)) == sim.P.cls) and sim.P.lv >= Sim.ireq(it):
			if sim.power_with(it) > sim.power():
				var up = Label.new()
				up.text = "▲"
				up.add_theme_font_size_override("font_size", 13)
				up.add_theme_constant_override("outline_size", 4)
				up.add_theme_color_override("font_outline_color", Color.BLACK)
				up.add_theme_color_override("font_color", Color("#5dff8a"))
				up.position = Vector2(34, 0)
				b.add_child(up)
		if int(it.get("p", 0)) > 0:
			var pl = Label.new()
			pl.text = "+" + str(it.p)
			pl.add_theme_font_size_override("font_size", 12)
			pl.add_theme_constant_override("outline_size", 4)
			pl.add_theme_color_override("font_outline_color", Color.BLACK)
			pl.add_theme_color_override("font_color", Color("#ffd34d"))
			pl.position = Vector2(4, 0)
			b.add_child(pl)
		var l = Label.new()
		l.text = str(it.il)
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_constant_override("outline_size", 3)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.position = Vector2(30, 32)
		b.add_child(l)
		b.pressed.connect(func(): ui_act.emit(a))
	elif slot != "":
		b.icon = icons[slot]
		b.expand_icon = true
		b.modulate = Color(1, 1, 1, .25)
		b.disabled = true
	else:
		b.disabled = true
	return b

func open_panel(parts: Array, keep_scroll := false) -> void:
	var sc = pscroll.scroll_vertical
	for c in pvbox.get_children():
		c.queue_free()
	edit_nodes.clear()
	var s: Vector2 = root.get_viewport_rect().size
	var w = minf(580 if s.x < s.y * 1.05 else 760, s.x - 16)
	pbox.position = Vector2((s.x - w) / 2, 10)
	pbox.size = Vector2(w, s.y - 20)
	for p in parts:
		pvbox.add_child(_part(p, w - 40))
	dim.visible = true
	if keep_scroll:
		await get_tree().process_frame
		pscroll.scroll_vertical = sc
	else:
		pscroll.scroll_vertical = 0

func _part(p: Dictionary, w: float) -> Control:
	if p.has("hero"):
		return _hero_card(w)
	if p.has("back"):
		var h = HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var bb = _btn(["← Menü", "mt:hub", true, false])
		bb.custom_minimum_size = Vector2(92, 40)
		h.add_child(bb)
		var l = Label.new()
		l.text = p.back
		l.add_theme_font_size_override("font_size", 22)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		h.add_child(l)
		return h
	if p.has("hub"):
		var g = GridContainer.new()
		var cols: int = clampi(int((w + 8) / 92), 3, 6)
		g.columns = cols
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		var bw: float = (w - 8 * (cols - 1)) / cols
		for e in p.hub:
			var b = Button.new()
			b.text = e[0]
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(bw, 62)
			b.add_theme_font_size_override("font_size", 13)
			b.clip_text = false
			var col := Color(e[2])
			b.add_theme_stylebox_override("normal", _sb(col.darkened(.78), col.darkened(.15), 12, 2, 6))
			b.add_theme_stylebox_override("hover", _sb(col.darkened(.7), col, 12, 2, 6))
			b.add_theme_stylebox_override("pressed", _sb(col.darkened(.6), Color.WHITE, 12, 2, 6))
			b.add_theme_color_override("font_color", col.lightened(.35))
			var a: String = e[1]
			b.pressed.connect(func(): ui_act.emit(a))
			if int(e[3]) > 0:
				var dot = Label.new()
				dot.text = " " + str(e[3]) + " "
				dot.add_theme_font_size_override("font_size", 11)
				var ds := _sb(Color("#e0453a"), Color(0, 0, 0, 0), 9, 0, 1)
				dot.add_theme_stylebox_override("normal", ds)
				dot.position = Vector2(bw - 26, 3)
				b.add_child(dot)
			g.add_child(b)
		return g
	if p.has("opt"):
		var v = VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		v.add_child(_rich(b_(p.opt) + ("\n[font_size=12][color=#b8aec8]" + p.d + "[/color][/font_size]" if String(p.get("d", "")) != "" else ""), 15))
		var f = HFlowContainer.new()
		f.add_theme_constant_override("h_separation", 6)
		f.add_theme_constant_override("v_separation", 6)
		for e in p.btns:
			var bt = _btn(e)
			bt.custom_minimum_size = Vector2(84, 38)
			f.add_child(bt)
		v.add_child(f)
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _sb(Color("#ffffff08"), Color(0, 0, 0, 0), 8, 0, 8))
		pc.add_child(v)
		return pc
	if p.has("slider"):
		var v = VBoxContainer.new()
		var lab = _rich(b_(p.slider) + "  [color=#7dd3ff]%" + str(p.v) + "[/color]" + ("\n[font_size=12][color=#b8aec8]" + p.d + "[/color][/font_size]" if String(p.get("d", "")) != "" else ""), 15)
		v.add_child(lab)
		var sl = HSlider.new()
		sl.min_value = float(p.get("min", 0))
		sl.max_value = 100
		sl.step = 5
		sl.value = float(p.v)
		sl.custom_minimum_size = Vector2(0, 30)
		sl.focus_mode = Control.FOCUS_NONE
		var k: String = p.k
		var txt0: String = b_(p.slider)
		var dsc: String = ("\n[font_size=12][color=#b8aec8]" + p.d + "[/color][/font_size]" if String(p.get("d", "")) != "" else "")
		sl.value_changed.connect(func(val):
			lab.text = txt0 + "  [color=#7dd3ff]%" + str(int(val)) + "[/color]" + dsc
			ui_act.emit("setv:" + k + ":" + str(int(val))))
		v.add_child(sl)
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _sb(Color("#ffffff08"), Color(0, 0, 0, 0), 8, 0, 8))
		pc.add_child(v)
		return pc
	if p.has("book"):
		var g = GridContainer.new()
		g.columns = maxi(4, int((w + 6) / 62))
		g.add_theme_constant_override("h_separation", 6)
		g.add_theme_constant_override("v_separation", 6)
		for e in p.book:
			var st: int = int(e.st)
			var b = Button.new()
			b.custom_minimum_size = Vector2(56, 62)
			b.focus_mode = Control.FOCUS_NONE
			var col := Color(["#3a3046", "#d6d2dc", "#d6d2dc", "#4fa3ff", "#c07bff", "#ff9a3d", "#ffd34d"][clampi(st, 0, 6)])
			var s = _sb(Color("#1d1726") if st > 0 else Color("#120d18"), col, 8, 2, 3)
			for kk in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(kk, s)
			var wi = Sheets.wicon(String(e.vis)) if e.slot == "sil" and String(e.vis) != "" else null
			b.icon = wi if wi != null else icons.get(e.slot)
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			var ic: Color = (Color.WHITE if wi != null else col) if st > 0 else Color(1, 1, 1, .18)
			b.add_theme_color_override("icon_normal_color", ic)
			b.add_theme_color_override("icon_hover_color", ic)
			b.add_theme_color_override("icon_pressed_color", ic)
			var l = Label.new()
			l.text = ("★" + str(st)) if st > 0 else "—"
			l.add_theme_font_size_override("font_size", 11)
			l.add_theme_color_override("font_color", col.lightened(.2) if st > 0 else Color("#6a6078"))
			l.add_theme_constant_override("outline_size", 3)
			l.add_theme_color_override("font_outline_color", Color.BLACK)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.position = Vector2(0, 46)
			l.size = Vector2(56, 14)
			b.add_child(l)
			b.tooltip_text = e.n
			var a: String = e.a
			b.pressed.connect(func(): ui_act.emit(a))
			g.add_child(b)
		return g
	if p.has("cal"):
		var g = GridContainer.new()
		var cols: int = 7 if w < 640 else 8
		g.columns = cols
		g.add_theme_constant_override("h_separation", 4)
		g.add_theme_constant_override("v_separation", 4)
		var cw: float = (w - 4 * (cols - 1)) / cols
		for e in p.cal:
			var st: int = int(e.st)
			var pc = PanelContainer.new()
			pc.custom_minimum_size = Vector2(cw, 54)
			var bc := Color("#ffd34d") if st == 1 else (Color("#3fae6a") if st == 2 else (Color("#ff9a3d") if e.big else Color("#3a3046")))
			pc.add_theme_stylebox_override("panel", _sb(Color("#1b2a20") if st == 2 else (Color("#2a2210") if st == 1 else Color("#18121f")), bc, 8, 2 if st == 1 or e.big else 1, 3))
			var l = _rich("[center][font_size=12]" + ("✓" if st == 2 else "") + "[b]" + str(e.d) + "[/b]" + (" [color=#ffd34d]★[/color]" if e.big else "") + "[/font_size]\n[font_size=11][color=#f2c94c]" + String(e.g) + "[/color]" + ("\n[color=#c07bff]" + String(e.ex) + "[/color]" if String(e.ex) != "" else "") + "[/font_size][/center]", 11)
			pc.add_child(l)
			if st == 2:
				pc.modulate.a = .6
			g.add_child(pc)
		return g
	if p.has("h"):
		var l = Label.new()
		l.text = p.h
		l.add_theme_font_size_override("font_size", 24)
		return l
	if p.has("h3"):
		var l = Label.new()
		l.text = p.h3
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", Color("#e8d8b8"))
		return l
	if p.has("p"):
		var r = _rich(p.p, 14)
		if p.has("box"):
			var pc = PanelContainer.new()
			pc.add_theme_stylebox_override("panel", _sb(Color("#0f0b14"), Color(p.box), 10, 2, 12))
			pc.add_child(r)
			return pc
		return r
	if p.has("row") or p.has("irow"):
		var h = HBoxContainer.new()
		if p.has("irow"):
			h.add_child(_tile(p.irow, "", false))
			h.add_child(_rich(p.l, 14))
		else:
			h.add_child(_rich(p.row[0], 15))
			if p.row[1] != "":
				var r = _rich(p.row[1], 15)
				r.size_flags_horizontal = Control.SIZE_SHRINK_END
				r.custom_minimum_size.x = 140
				r.text = "[right]" + p.row[1] + "[/right]"
				h.add_child(r)
		for e in p.get("btns", []):
			var b = _btn(e)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(b)
		if p.get("dim", false):
			h.modulate.a = .55
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _sb(Color("#ffffff08"), Color(0, 0, 0, 0), 8, 0, 8))
		pc.add_child(h)
		return pc
	if p.has("acts") or p.has("tabs"):
		var f = HFlowContainer.new()
		f.add_theme_constant_override("h_separation", 6)
		f.add_theme_constant_override("v_separation", 6)
		if p.has("acts"):
			for e in p.acts:
				f.add_child(_btn(e))
		else:
			for e in p.tabs:
				f.add_child(_btn([e[0], e[1], true, e[2]]))
		return f
	if p.has("grid"):
		var g = GridContainer.new()
		g.columns = maxi(4, int((w + 6) / 56))
		g.add_theme_constant_override("h_separation", 6)
		g.add_theme_constant_override("v_separation", 6)
		for e in p.grid:
			g.add_child(_tile(e.it, e.a, e.sel))
		return g
	if p.has("eqrow"):
		var h = GridContainer.new()
		h.columns = clampi(int((w + 4) / 64), 4, 8)
		h.add_theme_constant_override("h_separation", 8)
		h.add_theme_constant_override("v_separation", 4)
		for e in p.eqrow:
			var v = VBoxContainer.new()
			v.add_theme_constant_override("separation", 2)
			var l = Label.new()
			l.text = e.lbl
			l.add_theme_font_size_override("font_size", 12)
			v.add_child(l)
			v.add_child(_tile(e.it, e.a, e.sel, e.slot))
			h.add_child(v)
		return h
	if p.has("bar"):
		var pb = ProgressBar.new()
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 10)
		pb.value = p.bar * 100
		var fs = _sb(Color(p.c), Color(0, 0, 0, 0), 4, 0, 0)
		pb.add_theme_stylebox_override("fill", fs)
		return pb
	if p.has("map"):
		bigmap = MiniScript.new()
		bigmap.sim = sim
		bigmap.big = true
		bigmap.custom_minimum_size = Vector2(w, w)
		return bigmap
	if p.has("edit"):
		if p.has("ph"):
			var le = LineEdit.new()
			le.custom_minimum_size = Vector2(0, 44)
			le.placeholder_text = p.ph
			le.max_length = 16
			le.text = p.text
			edit_nodes[p.edit] = le
			return le
		var t = TextEdit.new()
		t.custom_minimum_size = Vector2(0, 70)
		t.placeholder_text = "Kayıt kodunu buraya yapıştır"
		t.text = p.text
		t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		edit_nodes[p.edit] = t
		return t
	return Control.new()

func edit_text(id: String) -> String:
	return edit_nodes[id].text if edit_nodes.has(id) else ""

# ---------- başlangıç ekranı ----------
func _build_start() -> void:
	start_screen = Control.new()
	start_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(start_screen)
	var bg = ColorRect.new()
	bg.color = Color(.05, .03, .08, .55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	start_screen.add_child(bg)
	var sc = ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	start_screen.add_child(sc)
	var cc = CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(cc)
	var card = PanelContainer.new()
	cc.add_child(card)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.custom_minimum_size.x = 520
	start_v = v
	card.add_child(v)
	root.get_viewport().size_changed.connect(_fit_start)
	v.add_child(_logo_rect(120))
	# üst: seçilen kahramanın vitrini; çizimi varsa çizim + köşede oyundaki hali, yoksa büyük piksel karakter
	hero_box = Control.new()
	hero_box.custom_minimum_size = Vector2(0, 262)
	hero_box.clip_contents = true
	hero_box.draw.connect(_draw_hero_box)
	hero_box.resized.connect(_hero_layout)
	v.add_child(hero_box)
	pv = Control.new()
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.draw.connect(_draw_preview)
	hero_box.add_child(pv)
	var tv = VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 4)
	v.add_child(tv)
	name_in = LineEdit.new()
	name_in.max_length = 12
	name_in.text = DB.NAMES.pick_random()
	name_in.placeholder_text = "Adın"
	name_in.custom_minimum_size.y = 42
	tv.add_child(name_in)
	gen_row = HBoxContainer.new()
	tv.add_child(gen_row)
	title_lbl = Label.new()
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.modulate = Color(1, 1, 1, .75)
	tv.add_child(title_lbl)
	for e in [["Irk", "race"], ["Sınıf", "cls"], ["Sancak", "ban"]]:
		var hl = Label.new()
		hl.text = e[0]
		hl.add_theme_font_size_override("font_size", 12)
		hl.add_theme_color_override("font_color", Color("#b9a8d0"))
		v.add_child(hl)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		if e[1] == "race":
			race_row = row
			lore_lbl = Label.new()
			lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lore_lbl.add_theme_font_size_override("font_size", 12)
			lore_lbl.modulate = Color(1, 1, 1, .78)
			v.add_child(lore_lbl)
		elif e[1] == "cls":
			cls_row = row
		else:
			ban_row = row
	cont_btn = Button.new()
	cont_btn.custom_minimum_size.y = 50
	cont_btn.theme_type_variation = "BtnP"
	cont_btn.pressed.connect(func(): start_continue.emit())
	v.add_child(cont_btn)
	go_btn = Button.new()
	go_btn.custom_minimum_size.y = 50
	go_btn.pressed.connect(_on_go)
	v.add_child(go_btn)
	v.move_child(go_btn, cont_btn.get_index())
	var f = Label.new()
	f.text = "Sürüm " + DB.VERSION + " · Godot Engine · Kahraman çizimleri: Üç Sancak · LPC çizimleri (CC-BY-SA, OGA-BY)"
	f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.add_theme_font_size_override("font_size", 12)
	f.modulate.a = .7
	v.add_child(f)
	_render_opts()

## 7.10 Karakter sayfasının başındaki kart: solda çizim (yoksa piksel karakter), sağda ad, unvan, seviye
func _hero_card(w: float) -> Control:
	var P = sim.P
	var rc := Color(DB.RACES[P.race].col)
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _sb(Color(rc.r * .14, rc.g * .1, rc.b * .16 + .04, .9), Color(rc, .55), 14, 1, 8))
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	pc.add_child(hb)
	var tex: Texture2D = Art.hero(P.cls, P.race, P.gen)
	var ph: float = clampf(w * .5, 170, 230)
	if tex != null:
		var tr = TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(ph * tex.get_width() / tex.get_height(), ph)
		hb.add_child(tr)
	else:
		var pp = Control.new()
		pp.custom_minimum_size = Vector2(96, ph * .7)
		pp.material = Sheets.key_mat(Color(DB.BANNERS[P.ban].col))
		var vis: String = DB.def_wpn(P.cls, P.race)
		var cl: int = P.cls
		var ra: int = P.race
		var ge: int = P.gen
		pp.draw.connect(func(): draw_char(pp, cl, ra, ge, vis, 0, 2, 2.6))
		hb.add_child(pp)
	var tv = VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 4)
	hb.add_child(tv)
	var nl = Label.new()
	nl.text = String(P.name)
	nl.add_theme_font_size_override("font_size", 22)
	nl.add_theme_color_override("font_color", Color("#fff1dc"))
	nl.clip_text = true
	tv.add_child(nl)
	var tl = Label.new()
	tl.text = DB.title(P.race, P.cls, P.gen)
	tl.add_theme_font_size_override("font_size", 15)
	tl.add_theme_color_override("font_color", rc.lightened(.2))
	tv.add_child(tl)
	var il = Label.new()
	il.text = "Lv." + str(P.lv) + " · " + DB.RACES[P.race].name + " " + DB.CLASSES[P.cls].name + "\n" + DB.BANNERS[P.ban].name
	il.add_theme_font_size_override("font_size", 13)
	il.add_theme_color_override("font_color", Color(1, 1, 1, .72))
	il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(il)
	return pc

## Oyunun logosu (çizim yoksa yazı)
func _logo_rect(h: float) -> Control:
	var lg: Texture2D = Art.logo()
	if lg == null:
		var t = Label.new()
		t.text = "Üç Sancak"
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_theme_font_size_override("font_size", 34)
		t.add_theme_color_override("font_color", Color("#ffd8a8"))
		return t
	var tr = TextureRect.new()
	tr.texture = lg
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(0, h)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

func _opt(title: String, sub: String, on: bool, col: Color, icon: String) -> Button:
	var b = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 76 if icon != "" else 54)
	var bg: Color = Color(col.r, col.g, col.b, .16) if on else Color("#18121f")
	var s = _sb(bg, col if on else Color("#3a3046"), 12, 2 if on else 1, 6)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, s)
	var v = VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 4
	v.offset_right = -4
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon != "":
		var tr = TextureRect.new()
		tr.texture = icons[icon]
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(0, 24)
		tr.modulate = col if on else Color(1, 1, 1, .7)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tr)
	var tl = Label.new()
	tl.text = ("● " if icon == "" else "") + title
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_font_size_override("font_size", 15)
	tl.add_theme_color_override("font_color", Color.WHITE if on else Color(1, 1, 1, .85))
	tl.clip_text = true
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon == "":
		tl.text = title
		tl.clip_text = false
		var hb = HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 6)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dot = ColorRect.new()
		dot.color = col
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(dot)
		hb.add_child(tl)
		v.add_child(hb)
	else:
		v.add_child(tl)
	var sl = Label.new()
	sl.text = sub
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.add_theme_font_size_override("font_size", 11)
	sl.add_theme_color_override("font_color", Color(1, 1, 1, .62))
	sl.clip_text = true
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sl)
	b.add_child(v)
	return b

func _render_opts() -> void:
	for c in race_row.get_children():
		c.queue_free()
	for i in 2:
		var rc: Dictionary = DB.RACES[i]
		var rb = _opt(rc.name, rc.desc, i == sel_race, Color(rc.col), "")
		rb.pressed.connect(func():
			sel_race = i
			_render_opts())
		race_row.add_child(rb)
	for c in gen_row.get_children():
		c.queue_free()
	var rcg: Dictionary = DB.RACES[sel_race]
	for i in 2:
		var gb = _opt(DB.title(sel_race, sel_cls, i), "Erkek" if i == 0 else "Kız", i == sel_gen, Color(rcg.col), "")
		gb.pressed.connect(func():
			sel_gen = i
			_render_opts())
		gen_row.add_child(gb)
	var tt: Array = DB.TITLES[sel_race][sel_cls][sel_gen]
	title_lbl.text = tt[0] + ": " + tt[1]
	if lore_lbl != null:
		lore_lbl.text = String(DB.RACES[sel_race].get("lore", ""))
	_hero_layout()
	for c in ban_row.get_children():
		c.queue_free()
	for c in cls_row.get_children():
		c.queue_free()
	var acc = Color(DB.BANNERS[sel_ban].col)
	set_accent(acc)
	if pv != null:
		pv.material = Sheets.key_mat(acc)
	for i in 3:
		var bn: Dictionary = DB.BANNERS[i]
		var b = _opt(bn.name.split(" ")[0], bn.bonus, i == sel_ban, Color(bn.col), "")
		b.pressed.connect(func():
			sel_ban = i
			_render_opts())
		ban_row.add_child(b)
	for i in 3:
		var c: Dictionary = DB.CLASSES[i]
		var b = _opt(c.name, c.desc, i == sel_cls, acc if i == sel_cls else Color("#cfc8d8"), c.id)
		b.pressed.connect(func():
			sel_cls = i
			_render_opts())
		cls_row.add_child(b)

## Seçilen ırk, cinsiyet ve sınıfın yürüyen önizlemesi (silahıyla birlikte).
func _draw_preview() -> void:
	draw_char(pv, sel_cls, sel_race, sel_gen, DB.def_wpn(sel_cls, sel_race), 1 + int(pv_t * 9.0) % 8, [2, 3, 0, 1][int(pv_t / 2.6) % 4], 3.4 if pv_big else 1.45)

## 7.10 Vitrin: ırk renginde hale, ortada çizilmiş kahraman; çizim yoksa piksel karakter büyük yürür
func _hero_layout() -> void:
	if hero_box == null or pv == null:
		return
	var s: Vector2 = hero_box.size
	pv_big = Art.hero(sel_cls, sel_race, sel_gen) == null
	if pv_big:
		pv.position = Vector2.ZERO
		pv.size = s
	else:
		pv.size = Vector2(84, 104)
		pv.position = Vector2(s.x - pv.size.x - 4, s.y - pv.size.y - 4)
	hero_box.queue_redraw()
	pv.queue_redraw()

func _draw_hero_box() -> void:
	var s: Vector2 = hero_box.size
	var rc := Color(DB.RACES[sel_race].col)
	hero_box.draw_style_box(_sb(Color("#120c1a"), Color(rc, .5), 14, 1, 0), Rect2(Vector2.ZERO, s))
	for i in 22:
		hero_box.draw_circle(Vector2(s.x * .5, s.y * .5), s.y * (.68 - i * .028), Color(rc, .016))
	hero_box.draw_set_transform(Vector2(s.x * .5, s.y - 16), 0, Vector2(1, .2))
	hero_box.draw_circle(Vector2.ZERO, 78, Color(0, 0, 0, .5))
	hero_box.draw_set_transform(Vector2.ZERO)
	var font := hero_box.get_theme_default_font()
	var tex: Texture2D = Art.hero(sel_cls, sel_race, sel_gen)
	if tex != null:
		var h: float = s.y - 14
		var w: float = h * tex.get_width() / tex.get_height()
		hero_box.draw_texture_rect(tex, Rect2(s.x * .5 - w / 2, s.y - 8 - h, w, h), false)
		# köşede oyundaki hali
		var ip := pv.position
		hero_box.draw_style_box(_sb(Color(.05, .03, .08, .72), Color(1, 1, 1, .14), 10, 1, 0), Rect2(ip - Vector2(0, 16), pv.size + Vector2(0, 16)))
		var cap := "Oyunda"
		var cw := font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		hero_box.draw_string(font, ip + Vector2((pv.size.x - cw) / 2, -3), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, .7))
	# sol üstte ırk ve sınıf
	var tt: String = DB.RACES[sel_race].name + " · " + DB.CLASSES[sel_cls].name
	hero_box.draw_string_outline(font, Vector2(12, 24), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, .8))
	hero_box.draw_string(font, Vector2(12, 24), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, rc.lightened(.25))

## Bir kontrolün içine karakteri (silahıyla) çizer; seçim ve oluşturma ekranında kullanılır.
static func draw_char(ctl: Control, cls: int, race: int, gen: int, vis: String, fr: int, d: int, sc: float) -> void:
	var nm: String = sheet_name(cls, race, gen)
	if not Sheets.chars.has(nm):
		return
	var base := Vector2(ctl.size.x / 2, ctl.size.y - 8)
	ctl.draw_set_transform(base + Vector2(0, 2), 0, Vector2(1, .4))
	ctl.draw_circle(Vector2.ZERO, 11 * sc, Color(0, 0, 0, .3))
	ctl.draw_set_transform(Vector2.ZERO)
	var ws = Sheets.wpn(vis)
	var layers := []
	if ws != null and ws.anims.has("walk_b"):
		layers.append([ws.tex, ws.anims.walk_b])
	layers.append([Sheets.chars[nm].tex, Sheets.chars[nm].anims.walk])
	if ws != null and ws.anims.has("walk_f"):
		layers.append([ws.tex, ws.anims.walk_f])
	for L in layers:
		var a: Dictionary = L[1]
		var src := Rect2(a.x + mini(fr, int(a.n) - 1) * a.w, a.y + d * a.h, a.w, a.h)
		var dst := Rect2(base - Vector2(a.ax, a.ay) * sc, Vector2(a.w, a.h) * sc)
		ctl.draw_texture_rect_region(L[0], dst, src, Color(1, 1, 1), false)
	# pelerin (anahtar rengi) yerine sancak rengi: önizlemede gölge olarak kalır

# ---------- karakter seçim ekranı ----------
func _build_select() -> void:
	sel_screen = Control.new()
	sel_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	sel_screen.visible = false
	root.add_child(sel_screen)
	var bg = ColorRect.new()
	bg.color = Color(.05, .03, .08, .55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	sel_screen.add_child(bg)
	var sc = ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sel_screen.add_child(sc)
	var cc = CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(cc)
	var card = PanelContainer.new()
	cc.add_child(card)
	sel_v = VBoxContainer.new()
	sel_v.add_theme_constant_override("separation", 10)
	sel_v.custom_minimum_size.x = 520
	card.add_child(sel_v)
	sel_v.add_child(_logo_rect(150))
	var st = Label.new()
	st.text = "Karakterini seç"
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_theme_font_size_override("font_size", 16)
	st.modulate = Color(1, 1, 1, .8)
	sel_v.add_child(st)
	sel_list = VBoxContainer.new()
	sel_list.add_theme_constant_override("separation", 8)
	sel_v.add_child(sel_list)
	sel_new_btn = Button.new()
	sel_new_btn.custom_minimum_size.y = 50
	sel_new_btn.pressed.connect(func(): slot_new.emit())
	sel_v.add_child(sel_new_btn)
	root.get_viewport().size_changed.connect(func():
		if sel_v != null:
			sel_v.custom_minimum_size.x = minf(520, root.get_viewport_rect().size.x - 30))

## entries: [{"slot", "name", "lv", "race", "cls", "gen", "ban", "vis"}]
func show_select(entries: Array, max_slots: int) -> void:
	start_screen.visible = false
	sel_screen.visible = true
	sel_v.custom_minimum_size.x = minf(520, root.get_viewport_rect().size.x - 30)
	for c in sel_list.get_children():
		c.queue_free()
	for e in entries:
		var row = PanelContainer.new()
		row.add_theme_stylebox_override("panel", _sb(Color("#1d1428"), Color(DB.RACES[int(e.race)].col).darkened(.2), 12, 2, 8))
		var hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		row.add_child(hb)
		var p = Control.new()
		p.custom_minimum_size = Vector2(70, 84)
		var ec: Dictionary = e
		var fc: Texture2D = Art.face(int(ec.cls), int(ec.race), int(ec.gen))
		if fc != null:
			var rcol := Color(DB.RACES[int(ec.race)].col)
			p.draw.connect(func(): Art.draw_face(p, fc, p.size / 2, 32, rcol, 2.5))
		else:
			p.material = Sheets.key_mat(Color(DB.BANNERS[int(ec.ban)].col))
			p.draw.connect(func(): draw_char(p, int(ec.cls), int(ec.race), int(ec.gen), String(ec.vis), 0, 2, 1.4))
		hb.add_child(p)
		var tv = VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_child(tv)
		var nl = Label.new()
		nl.text = String(e.name)
		nl.add_theme_font_size_override("font_size", 19)
		nl.add_theme_color_override("font_color", Color("#fff1dc"))
		tv.add_child(nl)
		var il = Label.new()
		il.text = "Lv.%d %s · %s" % [int(e.lv), DB.title(int(e.race), int(e.cls), int(e.gen)), DB.RACES[int(e.race)].name]
		il.add_theme_font_size_override("font_size", 13)
		il.add_theme_color_override("font_color", Color(DB.RACES[int(e.race)].col).lightened(.2))
		il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tv.add_child(il)
		var bv = VBoxContainer.new()
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_child(bv)
		var pb = Button.new()
		pb.text = "Oyna"
		pb.theme_type_variation = "BtnP"
		pb.custom_minimum_size = Vector2(92, 44)
		var si: int = int(e.slot)
		pb.pressed.connect(func(): slot_play.emit(si))
		bv.add_child(pb)
		var db = Button.new()
		db.text = "Sil"
		db.custom_minimum_size = Vector2(92, 32)
		db.add_theme_font_size_override("font_size", 13)
		db.pressed.connect(func():
			if db.text == "Sil":
				db.text = "Emin misin?"
				db.add_theme_color_override("font_color", Color("#ff8a8a"))
			else:
				slot_del.emit(si))
		bv.add_child(db)
		sel_list.add_child(row)
	var full: bool = entries.size() >= max_slots
	sel_new_btn.disabled = full
	sel_new_btn.text = ("En fazla %d karakter: yeni açmak için birini sil" % max_slots) if full else "+ Yeni karakter oluştur"

static func sheet_name(cls: int, race: int, gen: int) -> String:
	return DB.CLASSES[cls].id + "_" + DB.RACES[race].sk + ("f" if gen == 1 else "m")

func _fit_start() -> void:
	if start_v == null:
		return
	var s: Vector2 = root.get_viewport_rect().size
	start_v.custom_minimum_size.x = minf(520, s.x - 30)

func setup_start(save_info: String, loading := false) -> void:
	_fit_start()
	confirm_new = false
	sel_screen.visible = false
	start_screen.visible = true
	cont_btn.visible = save_info != "" and not loading
	cont_btn.text = "← Karakterlerim"
	cont_btn.theme_type_variation = ""
	go_btn.disabled = loading
	go_btn.text = "Modeller yükleniyor…" if loading else "Oyuna başla"
	go_btn.theme_type_variation = "BtnP"
	name_in.text = DB.NAMES.pick_random()
	_render_opts()

func _on_go() -> void:
	var nm = name_in.text.strip_edges().substr(0, 12)
	if nm == "":
		nm = DB.NAMES.pick_random()
	start_new.emit(nm, sel_ban, sel_cls, sel_race, sel_gen)
