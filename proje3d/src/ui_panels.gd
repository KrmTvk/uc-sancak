class_name UiP
extends RefCounted
## Paneller ve ekranlar: giriş, karakter oluşturma, çanta, beceriler, görev, harita, ayarlar, dükkân, konuşma.

var h: Hud
var sel := -1                 # çantada seçili eşya
var sel_eq := ""              # seçili kuşanılmış yuva
var c_race := 0
var c_cls := 0
var c_name := ""
var olds: Array = []          # yenilenirken bekleyen eski panel
var prev: Preview3D

const GOLD := Color(.91, .78, .47)
const TXT := Color(.96, .93, .86)
const SUB := Color(.75, .7, .62)
const STATN := {"atk": "Saldırı", "def": "Savunma", "hp": "Can", "mp": "Mana", "spd": "Hız %"}
const NAMES := [["Alpay", "Tuğrul", "Börte", "Ayaz", "Kaya", "Çağrı", "Aybars", "Sancar", "Ilgaz", "Toygar", "Bilge", "Almıla"], ["Gırtlak", "Zırzop", "Kıtır", "Hırbo", "Pıtpıt", "Gürük", "Zıpır", "Fırtık", "Çıtır", "Kıvrık"]]

static func sbox(bg: Color, bc: Color, bw: int, rad: int, m := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bc
	s.set_border_width_all(bw)
	s.set_corner_radius_all(rad)
	s.content_margin_left = m
	s.content_margin_right = m
	s.content_margin_top = m * .6
	s.content_margin_bottom = m * .6
	s.anti_aliasing = true
	return s

static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = Hud.font_r()
	t.default_font_size = 15
	t.set_color("font_color", "Label", TXT)
	t.set_stylebox("normal", "Button", sbox(Color(.21, .15, .11, .96), Color(.72, .58, .34), 2, 10))
	t.set_stylebox("hover", "Button", sbox(Color(.27, .2, .14, .98), Color(.88, .74, .45), 2, 10))
	t.set_stylebox("pressed", "Button", sbox(Color(.14, .1, .07, 1), Color(1, .86, .5), 2, 10))
	t.set_stylebox("disabled", "Button", sbox(Color(.15, .14, .13, .8), Color(.35, .33, .3), 2, 10))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(1, .94, .8))
	t.set_color("font_hover_color", "Button", Color(1, 1, .9))
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(.5, .48, .45))
	t.set_font("font", "Button", Hud.font_b())
	t.set_font_size("font_size", "Button", 15)
	t.set_stylebox("panel", "PanelContainer", sbox(Color(.08, .065, .055, .95), GOLD, 2, 16, 14))
	t.set_stylebox("normal", "LineEdit", sbox(Color(.05, .04, .04, .9), Color(.72, .58, .34), 2, 10))
	t.set_stylebox("focus", "LineEdit", sbox(Color(.05, .04, .04, .95), Color(1, .86, .5), 2, 10))
	t.set_color("font_color", "LineEdit", Color(1, .95, .85))
	t.set_font_size("font_size", "LineEdit", 18)
	var sg := StyleBoxFlat.new()
	sg.bg_color = Color(.91, .78, .47, .5)
	sg.set_corner_radius_all(3)
	t.set_stylebox("grabber", "VScrollBar", sg)
	t.set_stylebox("grabber_highlight", "VScrollBar", sg)
	t.set_stylebox("grabber_pressed", "VScrollBar", sg)
	var sc := StyleBoxFlat.new()
	sc.bg_color = Color(0, 0, 0, .25)
	sc.content_margin_left = 3
	sc.content_margin_right = 3
	t.set_stylebox("scroll", "VScrollBar", sc)
	return t

# ---------- yardımcılar ----------
func lbl(s: String, size := 15, col := TXT, font: Font = null, wrap := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if font:
		l.add_theme_font_override("font", font)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func btn(s: String, f: Callable, size := 15, minw := 0.0, minh := 42.0) -> Button:
	var b := Button.new()
	b.text = s
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(minw, minh)
	b.pressed.connect(func(): h.g.snd.play("ui", -6.0))
	b.pressed.connect(f)
	b.focus_mode = Control.FOCUS_NONE
	return b

func toggle(s: String, on: bool, f: Callable) -> Button:
	var b := btn(s, f, 14, 0, 38)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on:
		b.add_theme_stylebox_override("normal", sbox(Color(.42, .3, .12, 1), Color(1, .86, .5), 2, 10))
		b.add_theme_color_override("font_color", Color(1, .95, .75))
	return b

func hbox(sep := 8) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b

func vbox(sep := 8) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b

func sep() -> Control:
	var c := ColorRect.new()
	c.color = Color(.91, .78, .47, .25)
	c.custom_minimum_size = Vector2(0, 1)
	return c

func icon_rect(tex: Texture2D, s: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(s, s)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func item_icon(it: Dictionary) -> Texture2D:
	if it.slot == "silah":
		var cid: String = D.cls(h.g.P.cls).id
		return Hud.icon("it_silah" if cid == "savasci" else ("it_silah_okcu" if cid == "okcu" else "it_silah_buyucu"))
	return Hud.icon("it_" + it.slot)

## Ortada kart: başlık, kapat, kaydırılabilir içerik
func modal(title: String, maxw := 380.0, close_on_bg := false) -> VBoxContainer:
	var vs := h.vsize()
	var full := Control.new()
	full.set_anchors_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_STOP
	h.layer_.add_child(full)
	full.modulate.a = 0.0
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, .55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	full.add_child(dim)
	if close_on_bg:
		dim.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed:
				h.close_panel())
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.add_child(cc)
	var pc := PanelContainer.new()
	var w := minf(maxw, vs.x - 16 - h.safe.l - h.safe.r)
	pc.custom_minimum_size.x = w
	cc.add_child(pc)
	var outer := vbox(10)
	pc.add_child(outer)
	var head := hbox()
	outer.add_child(head)
	var tl := lbl(title, 26, GOLD, Hud.font_t())
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tl)
	var x := btn("×", func(): h.close_panel(), 26, 44, 40)
	head.add_child(x)
	outer.add_child(sep())
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(sc)
	var content := vbox(10)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(content)
	content.set_meta("sc", sc)
	content.set_meta("full", full)
	content.set_meta("maxh", vs.y - h.safe.t - h.safe.b - 110)
	content.set_meta("w", w - 32)
	return content

## Yazılar yerleştikten sonra kartı içeriğe göre boylandır, sonra göster
func fit(content: VBoxContainer) -> void:
	var sc: ScrollContainer = content.get_meta("sc")
	var full: Control = content.get_meta("full")
	var ol := olds
	olds = []
	var scroll := 0
	for o in ol:
		if is_instance_valid(o) and o.has_meta("sc"):
			scroll = o.get_meta("sc").scroll_vertical
	full.set_meta("sc", sc)
	sc.custom_minimum_size.y = content.get_meta("maxh")
	for i in 2:
		await h.get_tree().process_frame
		if not is_instance_valid(content):
			return
	sc.custom_minimum_size.y = minf(content.get_combined_minimum_size().y + 2, content.get_meta("maxh"))
	await h.get_tree().process_frame
	if not is_instance_valid(content):
		return
	sc.scroll_vertical = scroll
	full.modulate.a = 1.0
	for o in ol:
		if is_instance_valid(o):
			o.queue_free()

func _wide() -> bool:
	var vs := h.vsize()
	return vs.x > vs.y * 1.1 and vs.x - h.safe.l - h.safe.r > 640.0

func keep_state() -> Dictionary:
	return {"sel": sel, "sel_eq": sel_eq}

# ================= giriş ekranı =================
func start_screen(has_save: bool) -> void:
	var vs := h.vsize()
	var s := Control.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.set_screen(s)
	var grad := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(.04, .03, .06, .15))
	gr.set_color(1, Color(.04, .03, .06, .92))
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	grad.texture = gt
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(grad)
	var col := vbox(14)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_top = h.safe.t + 24
	col.offset_bottom = -h.safe.b - 20
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	s.add_child(col)
	var logo := icon_rect(load("res://assets/ui/logo.png"), 0)
	logo.custom_minimum_size = Vector2(minf(330, vs.x - 40), minf(150, vs.y * .24))
	col.add_child(logo)
	var sub := lbl("3D Deneme Sürümü", 20, GOLD, Hud.font_t())
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var sp := Control.new()
	sp.custom_minimum_size.y = vs.y * (.18 if vs.y > vs.x else .04)
	col.add_child(sp)
	var bw := minf(300, vs.x - 60)
	var bx := vbox(12)
	bx.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bx.custom_minimum_size.x = bw
	col.add_child(bx)
	if has_save:
		var info := ""
		var d = JSON.parse_string(Store.read(Game.SAVE))
		if d is Dictionary:
			info = "  ·  " + str(d.get("name", "")) + " Lv." + str(int(d.get("lv", 1)))
		var b1 := btn("Devam Et" + info, func():
			if not h.g.load_game():
				h.toast("Kayıt okunamadı", Color(1, .5, .4))
				create_screen(), 18, bw, 56)
		bx.add_child(b1)
	bx.add_child(btn("Yeni Karakter", func(): create_screen(), 17, bw, 50))
	var b2 := btn("2D Oyuna Geç", func(): go_2d(), 14, bw, 40)
	b2.modulate = Color(1, 1, 1, .8)
	bx.add_child(b2)
	var foot := lbl("Kayıt bu cihazda saklanır. 2D oyun ayrıca devam eder.", 12, SUB)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(foot)

func go_2d() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("location.href='../'")
	else:
		h.toast("2D oyun ayrı bir uygulama", Color(.9, .9, .9))

# ================= karakter oluşturma =================
func create_screen() -> void:
	h.mode = "create"
	var vs := h.vsize()
	var land := vs.x > vs.y * 1.1
	if c_name == "":
		c_name = NAMES[c_race][randi() % NAMES[c_race].size()]
	var s := Control.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.set_screen(s)
	var bg := ColorRect.new()
	bg.color = Color(.05, .04, .06, .8)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(bg)
	var mg := MarginContainer.new()
	mg.set_anchors_preset(Control.PRESET_FULL_RECT)
	mg.add_theme_constant_override("margin_left", int(h.safe.l + 14))
	mg.add_theme_constant_override("margin_right", int(h.safe.r + 14))
	mg.add_theme_constant_override("margin_top", int(h.safe.t + 10))
	mg.add_theme_constant_override("margin_bottom", int(h.safe.b + 12))
	s.add_child(mg)
	var main: BoxContainer = HBoxContainer.new() if land else VBoxContainer.new()
	main.add_theme_constant_override("separation", 12)
	mg.add_child(main)
	var art := TextureRect.new()
	art.texture = Hud.hero_tex(c_race, c_cls)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.custom_minimum_size = Vector2(0, 160)
	var ctl := vbox(10)
	ctl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if land:
		main.add_child(art)
		var cs := ScrollContainer.new()
		cs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		cs.add_child(ctl)
		main.add_child(cs)
	else:
		var tl := lbl("Karakterini Seç", 28, GOLD, Hud.font_t())
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		main.add_child(tl)
		main.add_child(art)
		main.add_child(ctl)
	if land:
		ctl.add_child(lbl("Karakterini Seç", 26, GOLD, Hud.font_t()))
	var rr := hbox()
	for i in 2:
		var R: Dictionary = D.RACES[i]
		var ri := i
		rr.add_child(toggle(R.name + " · " + R.town, c_race == i, func():
			if c_race != ri:
				c_race = ri
				c_name = NAMES[ri][randi() % NAMES[ri].size()]
			create_screen()))
	ctl.add_child(rr)
	var rd := lbl(D.RACES[c_race].desc, 13, Color(D.RACES[c_race].col), null, true)
	ctl.add_child(rd)
	var cr := hbox()
	var ics := ["it_silah", "it_silah_okcu", "it_silah_buyucu"]
	for i in 3:
		var ci := i
		var b := toggle(D.CLASSES[i].name, c_cls == i, func():
			c_cls = ci
			create_screen())
		b.icon = Hud.icon(ics[i])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 26)
		b.custom_minimum_size.y = 46
		cr.add_child(b)
	ctl.add_child(cr)
	var C: Dictionary = D.CLASSES[c_cls]
	ctl.add_child(lbl(C.desc, 14, TXT, null, true))
	var st := hbox(14)
	for e in [["Can", C.hp / 30.0], ["Saldırı", C.atk / 3.0], ["Menzil", 1.0 if not C.ranged else 4.5], ["Zırh", C.def / 2.0]]:
		var v := vbox(2)
		v.add_child(lbl(e[0], 11, SUB))
		var pp := Pips.new()
		pp.n = clampi(int(round(e[1])), 1, 5)
		pp.custom_minimum_size = Vector2(62, 12)
		v.add_child(pp)
		st.add_child(v)
	ctl.add_child(st)
	var nr := hbox()
	var le := LineEdit.new()
	le.text = c_name
	le.max_length = 14
	le.placeholder_text = "Adın"
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.custom_minimum_size.y = 46
	le.text_changed.connect(func(t): c_name = t)
	nr.add_child(le)
	nr.add_child(btn("Rastgele", func():
		c_name = NAMES[c_race][randi() % NAMES[c_race].size()]
		le.text = c_name, 13, 90, 46))
	ctl.add_child(nr)
	if h.g.has_save():
		ctl.add_child(lbl("Yeni karakter mevcut 3D karakterinin yerine geçer.", 12, Color(1, .65, .5), null, true))
	var go := btn("Oyuna Başla", func():
		var nm := c_name.strip_edges()
		if nm.length() < 2:
			h.toast("Ad en az 2 harf olmalı", Color(1, .5, .4))
			return
		h.g.delete_save()
		h.g.new_char(c_race, c_cls, nm)
		h.g.save_game(), 19, 0, 54)
	go.add_theme_stylebox_override("normal", sbox(Color(.5, .3, .08, 1), Color(1, .86, .5), 2, 12))
	ctl.add_child(go)
	ctl.add_child(btn("Geri", func(): h.show_start(h.g.has_save()), 14, 0, 38))

## Beş noktalı değer göstergesi (yazı tipinden bağımsız)
class Pips extends Control:
	var n := 3
	func _draw() -> void:
		for i in 5:
			var c := Vector2(6 + i * 12, 6)
			if i < n:
				draw_circle(c, 4.0, Color(.91, .78, .47))
			else:
				draw_arc(c, 3.6, 0, TAU, 16, Color(.6, .54, .42), 1.4, true)

# ================= çanta =================
class SlotBtn extends Button:
	var it = null
	var tex: Texture2D
	var hint := ""
	var on := false
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var col := Color(.35, .3, .25)
		if it != null:
			col = D.rar_col(it.rar)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(.04, .035, .03, .9) if it == null else Color(col.r * .22, col.g * .22, col.b * .22, .95)
		s.border_color = col if not on else Color(1, 1, 1)
		s.set_border_width_all(2 if not on else 3)
		s.set_corner_radius_all(8)
		draw_style_box(s, r)
		if tex:
			draw_texture_rect(tex, r.grow(-size.x * .14), false, Color(1, 1, 1, 1 if it != null else .22))
		if it != null:
			draw_string(Hud.font_b(), Vector2(4, size.y - 5), str(it.lv), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, .9))
		elif hint != "":
			draw_string(Hud.font_r(), Vector2(0, size.y - 5), hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(1, 1, 1, .45))

func bag(keep := {}) -> void:
	var g := h.g
	sel = int(keep.get("sel", -1))
	sel_eq = String(keep.get("sel_eq", ""))
	# yatayda iki sütun: solda kahraman ve ayrıntı, sağda çanta
	var wide := _wide()
	var c := modal("Çanta", 720.0 if wide else 380.0)
	var W: float = c.get_meta("w")
	var left: VBoxContainer = c
	var right: VBoxContainer = c
	var GW := W
	if wide:
		var body := hbox(14)
		c.add_child(body)
		left = vbox(8)
		right = vbox(8)
		body.add_child(left)
		body.add_child(right)
		GW = floorf(W * .52)
		W = W - GW - 14.0
		left.custom_minimum_size.x = W
		right.custom_minimum_size.x = GW
	# kuşanılmış eşyalar + kahraman resmi
	var top := hbox(6)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(top)
	# yatayda yükseklik az: eşya seçilince kahramanın yerini ayrıntı kutusu alır
	top.visible = not (wide and ((sel >= 0 and sel < g.P.bag.size()) or (sel_eq != "" and g.P.eq.has(sel_eq))))
	var ss := clampf(W / 6.2, 46 if wide else 50, 62)
	var lc := vbox(6)
	var rc := vbox(6)
	for k in ["silah", "zirh", "cizme"]:
		lc.add_child(_eq_slot(k, ss))
	for k in ["kask", "kolye"]:
		rc.add_child(_eq_slot(k, ss))
	top.add_child(lc)
	if prev == null or not is_instance_valid(prev):
		prev = Preview3D.new()
	prev.custom_minimum_size = Vector2(W - ss * 2 - 24, ss * 3 + 12)
	if prev.get_parent():
		prev.get_parent().remove_child(prev)
	top.add_child(prev)
	prev.show_hero(g)
	var stv := rc
	var S := g.S
	var stat := vbox(1)
	for e in [["Saldırı", S.atk], ["Savunma", S.def], ["Can", S.hp], ["Mana", S.mp]]:
		var l := lbl(e[0] + " " + str(e[1]), 11, TXT)
		stat.add_child(l)
	stv.add_child(stat)
	top.add_child(rc)
	var gl := hbox()
	gl.add_child(lbl("Çanta  %d / %d" % [g.P.bag.size(), D.BAG], 14, SUB))
	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gl.add_child(spc)
	gl.add_child(icon_rect(Hud.icon("ui_coin"), 18))
	gl.add_child(lbl(str(g.P.gold), 15, Color(1, .88, .45), Hud.font_b()))
	right.add_child(gl)
	# ayrıntı kutusu (seçiliyse)
	if sel >= 0 and sel < g.P.bag.size():
		left.add_child(_detail(g.P.bag[sel], false))
	elif sel_eq != "" and g.P.eq.has(sel_eq):
		left.add_child(_detail(g.P.eq[sel_eq], true))
	elif wide:
		left.add_child(lbl("Bir eşyaya dokun: özellikleri ve kuşandığınla farkı burada görünür.", 12, SUB, null, true))
	var grid := GridContainer.new()
	var gc := 8 if wide else 6
	grid.columns = gc
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	var cs := floorf((GW - 5.0 * (gc - 1)) / gc)
	for i in D.BAG:
		var b := SlotBtn.new()
		b.custom_minimum_size = Vector2(cs, cs)
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		if i < g.P.bag.size():
			var it: Dictionary = g.P.bag[i]
			b.it = it
			b.tex = item_icon(it)
			b.on = i == sel
			var ii := i
			b.pressed.connect(func():
				sel = -1 if sel == ii else ii
				sel_eq = ""
				h.refresh_panel())
		grid.add_child(b)
	right.add_child(grid)
	var mats := ""
	for k in g.P.mats:
		if int(g.P.mats[k]) > 0:
			mats += ("  ·  " if mats != "" else "") + D.MATS[k].n + " ×" + str(int(g.P.mats[k]))
	if mats != "":
		right.add_child(lbl("Malzeme: " + mats, 12, SUB, null, true))
	var junk := 0
	for it in g.P.bag:
		if it.rar == 0:
			junk += int(it.price)
	if junk > 0:
		right.add_child(btn("Sıradan eşyaları sat (+%d altın)" % junk, func():
			var n := g.sell_junk()
			h.toast("+%d altın" % n, Color(1, .88, .4))
			sel = -1
			h.refresh_panel(), 14, 0, 40))
	fit(c)

func _eq_slot(k: String, s: float) -> Control:
	var g := h.g
	var b := SlotBtn.new()
	b.custom_minimum_size = Vector2(s, s)
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	var it = g.P.eq.get(k)
	b.it = it
	b.hint = D.slot_name(k)
	b.tex = item_icon({"slot": k}) if it == null else item_icon(it)
	b.on = sel_eq == k
	b.pressed.connect(func():
		if it == null:
			return
		sel_eq = "" if sel_eq == k else k
		sel = -1
		h.refresh_panel())
	return b

func stat_lines(it: Dictionary, cmp) -> String:
	var out := []
	for k in ["atk", "def", "hp", "mp", "spd"]:
		var v := int(it.get(k, 0))
		var o := int(cmp.get(k, 0)) if cmp != null else 0
		if v == 0 and o == 0:
			continue
		var s: String = STATN[k] + ": " + str(v)
		if cmp != null and v != o:
			var d := v - o
			s += "  [color=%s]%s%d[/color]" % ["#6be06b" if d > 0 else "#ff6b5a", "↑" if d > 0 else "↓", absi(d)]
		out.append(s)
	return "\n".join(out)

func _detail(it: Dictionary, equipped: bool) -> Control:
	var g := h.g
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", sbox(Color(.13, .1, .08, .98), D.rar_col(it.rar), 2, 12, 12))
	var v := vbox(6)
	pc.add_child(v)
	var hb := hbox(10)
	v.add_child(hb)
	hb.add_child(icon_rect(item_icon(it), 46))
	var nv := vbox(0)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nv.add_child(lbl(it.name, 17, D.rar_col(it.rar), Hud.font_b(), true))
	nv.add_child(lbl("%s · %s · Lv.%d" % [D.RAR[it.rar].n, D.slot_name(it.slot), it.lv], 12, SUB))
	hb.add_child(nv)
	var cur = null if equipped else g.P.eq.get(it.slot)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.add_theme_font_size_override("normal_font_size", 14)
	rt.add_theme_font_override("normal_font", Hud.font_r())
	rt.add_theme_color_override("default_color", TXT)
	rt.text = stat_lines(it, cur)
	rt.custom_minimum_size.x = 200
	v.add_child(rt)
	if cur != null:
		v.add_child(lbl("Kuşandığın: " + cur.name, 12, SUB, null, true))
	var bb := hbox()
	v.add_child(bb)
	if equipped:
		var b := btn("Çıkar", func():
			g.unequip(it.slot)
			sel_eq = ""
			h.refresh_panel(), 15, 0, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.add_child(b)
	else:
		var b1 := btn("Kuşan", func():
			g.equip(sel)
			sel = -1
			h.refresh_panel(), 16, 0, 44)
		b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if it.lv > g.P.lv:
			b1.disabled = true
			b1.text = "Lv.%d gerekir" % it.lv
		else:
			b1.add_theme_stylebox_override("normal", sbox(Color(.2, .38, .16, 1), Color(.6, 1, .5), 2, 10))
		bb.add_child(b1)
		var b2 := btn("Sat +%d" % it.price, func():
			g.sell(sel)
			sel = -1
			h.refresh_panel(), 15, 0, 44)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.add_child(b2)
	return pc

# ================= beceriler =================
func skills() -> void:
	var g := h.g
	var wide := _wide()
	var c := modal("Beceriler", 760.0 if wide else 380.0)
	var W: float = c.get_meta("w")
	var sp := lbl("Beceri puanı: %d" % g.P.sp, 16, GOLD if g.P.sp > 0 else SUB, Hud.font_b())
	c.add_child(sp)
	c.add_child(lbl("Her seviyede 1 puan kazanırsın. Beceriler en çok %d. düzeye çıkar." % D.SKILL_MAX, 12, SUB, null, true))
	var gr := GridContainer.new()
	gr.columns = 2 if wide else 1
	gr.add_theme_constant_override("h_separation", 10)
	gr.add_theme_constant_override("v_separation", 10)
	c.add_child(gr)
	var sks := D.skills_of(g.P.cls)
	for i in 4:
		var sk: Dictionary = sks[i]
		var lv: int = g.P.skl[i]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", sbox(Color(.12, .09, .07, .95), Color(.6, .5, .3, .7) if lv > 0 else Color(.3, .28, .25), 1, 12, 10))
		var hb := hbox(10)
		pc.add_child(hb)
		var ic := icon_rect(Hud.icon("sk_" + sk.id), 58)
		if lv <= 0:
			ic.modulate = Color(.4, .4, .4)
		hb.add_child(ic)
		var v := vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nl := hbox(6)
		nl.add_child(lbl(sk.name, 16, Color(1, .95, .8) if lv > 0 else SUB, Hud.font_b()))
		nl.add_child(lbl(("Düzey %d/%d" % [lv, D.SKILL_MAX]) if lv > 0 else ("Lv.%d'de açılır" % sk.lv), 12, GOLD if lv > 0 else Color(1, .6, .5)))
		v.add_child(nl)
		v.add_child(lbl(sk.desc, 13, TXT, null, true))
		var info := "Bekleme %.1f sn · Mana %d" % [D.sk_cd(sk, maxi(1, lv)), sk.mp]
		if sk.has("mult"):
			info += " · Güç %%%d" % int(round(D.sk_mult(sk, maxi(1, lv)) * 100))
		v.add_child(lbl(info, 12, SUB))
		if lv > 0 and lv < D.SKILL_MAX:
			var nxt := "Sonraki düzey: bekleme %.1f sn" % D.sk_cd(sk, lv + 1)
			if sk.has("mult"):
				nxt += ", güç %%%d" % int(round(D.sk_mult(sk, lv + 1) * 100))
			v.add_child(lbl(nxt, 11, Color(.6, .9, .6)))
		hb.add_child(v)
		var ii := i
		var up := btn("+", func():
			g.up_skill(ii)
			h.refresh_panel(), 22, 46, 46)
		up.disabled = g.P.sp <= 0 or lv <= 0 or lv >= D.SKILL_MAX
		up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(up)
		pc.custom_minimum_size.x = (W - 10.0) / 2.0 if wide else W
		gr.add_child(pc)
	var dv := hbox(10)
	dv.add_child(icon_rect(Hud.icon("ui_dodge"), 40))
	dv.add_child(lbl("Kaçış: koştuğun yöne yuvarlanır, kısa süre hasar almazsın. Bekleme 3.5 sn.", 12, SUB, null, true))
	dv.get_child(1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(dv)
	fit(c)

# ================= görevler =================
func quest() -> void:
	var g := h.g
	var c := modal("Görevler")
	var P := g.P
	if P.q < D.QUESTS.size():
		var q: Dictionary = D.QUESTS[P.q]
		c.add_child(lbl("Şimdiki görev", 13, GOLD, Hud.font_b()))
		c.add_child(lbl(q.t, 17, Color(1, .96, .85), Hud.font_b(), true))
		c.add_child(lbl(q.say, 13, SUB, null, true))
		if q.k != "talk":
			c.add_child(lbl("İlerleme: %d / %d" % [g.quest_count(), int(q.n)], 15, Color(.6, 1, .55) if g.quest_ready() else Color(1, .9, .5), Hud.font_b()))
		var rw := "Ödül: %d altın · %d TP" % [int(q.g), int(q.xp)]
		if int(q.item) > 0:
			rw += " · " + D.RAR[int(q.item)].n + " eşya"
		c.add_child(lbl(rw, 13, TXT))
		c.add_child(lbl("Görevi " + D.RACES[P.race].lord + " verir; köyünün meydanında bulursun.", 12, SUB, null, true))
	else:
		c.add_child(lbl("Bütün görevleri tamamladın!", 17, Color(.6, 1, .55), Hud.font_b()))
	c.add_child(sep())
	for i in D.QUESTS.size():
		var q: Dictionary = D.QUESTS[i]
		var st := "Bitti:" if i < P.q else ("Şimdi:" if i == P.q else "Sırada:")
		var col := Color(.55, .85, .5) if i < P.q else (Color(1, .9, .6) if i == P.q else Color(.5, .48, .45))
		var l := lbl(st + "  " + q.t, 13, col, null, true)
		l.add_theme_font_override("font", Hud.font_r())
		c.add_child(l)
	fit(c)

# ================= harita =================
class MapView extends Control:
	var h: Hud
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			h.close_panel()
	func _draw() -> void:
		var g := h.g
		var s := size
		var r := Rect2(Vector2.ZERO, s)
		draw_texture_rect(h.map_tex, r, false)
		var k := s.x / (Land.HALF * 2.0)
		var w2 := func(p: Vector2) -> Vector2: return (p + Vector2(Land.HALF, Land.HALF)) * k
		var f := Hud.font_b()
		var used: Array[Rect2] = []
		for tw in g.land.towns:
			var tp: Vector2 = w2.call(tw.c)
			used.append(Rect2(tp.x - 40, tp.y - 14, 80, 26))
		for cmp in g.land.camps:
			var cp: Vector2 = w2.call(cmp.c)
			used.append(Rect2(cp.x - 5, cp.y - 5, 10, 10))
		for cmp in g.land.camps:
			var p: Vector2 = w2.call(cmp.c)
			var def: Dictionary = D.MOBS[cmp.type]
			var col := Color(.95, .3, .25) if not def.get("passive", false) else Color(.5, .85, 1)
			if def.get("boss", false):
				col = Color(1, .6, .2)
			draw_circle(p, 5.0, Color(0, 0, 0, .6))
			draw_circle(p, 4.0, col)
			var s1: String = cmp.name + " " + str(cmp.lv)
			var tw := f.get_string_size(s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			for o in [Vector2(-tw / 2, -17), Vector2(-tw / 2, 7), Vector2(8, -6), Vector2(-tw - 8, -6)]:
				var lr := Rect2(p + o, Vector2(tw, 11))
				lr.position.x = clampf(lr.position.x, 3, s.x - tw - 3)
				var clash := false
				for u in used:
					if u.intersects(lr):
						clash = true
						break
				if clash:
					continue
				used.append(lr)
				draw_string_outline(f, lr.position + Vector2(0, 9), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color(0, 0, 0, .8))
				draw_string(f, lr.position + Vector2(0, 9), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, .95))
				break
		for tw in g.land.towns:
			var p: Vector2 = w2.call(tw.c)
			var col := Color(D.RACES[tw.race].col)
			draw_arc(p, float(tw.r) * k, 0, TAU, 40, col, 2.0, true)
			draw_string_outline(Hud.font_t(), p + Vector2(-80, 6), tw.name, HORIZONTAL_ALIGNMENT_CENTER, 160, 18, 5, Color(0, 0, 0, .85))
			draw_string(Hud.font_t(), p + Vector2(-80, 6), tw.name, HORIZONTAL_ALIGNMENT_CENTER, 160, 18, col.lightened(.3))
		var pp: Vector2 = w2.call(g.ppos())
		var py: float = g.pnode.rotation.y
		var d := Vector2(sin(py), cos(py))
		var sd := Vector2(-d.y, d.x)
		draw_circle(pp, 9, Color(0, 0, 0, .5))
		draw_colored_polygon(PackedVector2Array([pp + d * 9, pp - d * 5 + sd * 6, pp - d * 2, pp - d * 5 - sd * 6]), Color.WHITE)
		draw_rect(r, Color(.91, .78, .47), false, 2.0)

func map() -> void:
	var c := modal("Harita", 520, true)
	var W: float = c.get_meta("w")
	var maxh: float = c.get_meta("maxh") - 40
	var side := minf(W, maxh)
	var mv := MapView.new()
	mv.h = h
	mv.custom_minimum_size = Vector2(side, side)
	mv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.add_child(mv)
	c.add_child(lbl("Kırmızı: saldırgan canavar · Mavi: barışçıl · Turuncu: Ak Börü. Kapatmak için dokun.", 11, SUB, null, true))
	fit(c)

# ================= ayarlar =================
func settings() -> void:
	var g := h.g
	var c := modal("Ayarlar")
	var st := g.settings
	var row := func(title: String, opts: Array, key: String, vals: Array) -> void:
		c.add_child(lbl(title, 14, GOLD, Hud.font_b()))
		var hb := hbox(6)
		for i in opts.size():
			var v = vals[i]
			hb.add_child(toggle(opts[i], st[key] == v, func():
				st[key] = v
				g.apply_settings()
				h.close_panel()
				h.open("settings")))
		c.add_child(hb)
	row.call("Kamera", ["Arkadan (döndür)", "Üstten (sabit)"], "cam", ["orbit", "top"])
	c.add_child(lbl("Arkadan: ekranın boş yerinde parmağını kaydırarak kamerayı döndür, iki parmakla yakınlaştır.", 11, SUB, null, true))
	row.call("Gölgeler", ["Açık", "Kapalı"], "shadow", [true, false])
	row.call("Görüntü kalitesi", ["Düşük", "Orta", "Yüksek"], "quality", [0, 1, 2])
	row.call("Ses efektleri", ["Açık", "Kapalı"], "sfx", [true, false])
	row.call("Müzik", ["Açık", "Kapalı"], "music", [true, false])
	row.call("Hasar sayıları", ["Açık", "Kapalı"], "dmgnum", [true, false])
	c.add_child(sep())
	c.add_child(lbl("Bilgisayarda: WASD yürü · Boşluk saldır · 1-4 beceri · Shift kaçış · Q/E iksir · Tab hedef · sağ tık sürükle: kamera · B çanta · K beceri · J görev · M harita", 11, SUB, null, true))
	var bb := hbox()
	var b1 := btn("Ana Menü", func():
		g.save_game()
		h.close_panel()
		h.g.started = false
		h.show_start(true), 14, 0, 42)
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bb.add_child(b1)
	var b2 := btn("2D Oyuna Geç", func():
		g.save_game()
		go_2d(), 14, 0, 42)
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bb.add_child(b2)
	c.add_child(bb)
	c.add_child(lbl("Üç Sancak " + D.VERSION + " · Modeller: Kay Lousberg (KayKit), Quaternius · CC0", 10, Color(.55, .52, .48), null, true))
	fit(c)

# ================= dükkân =================
func shop(kind: String, who: String) -> void:
	var g := h.g
	var c := modal(who)
	if kind == "aktar":
		c.add_child(lbl("İksirlerim taze, fiyatım dürüst. Ne lazımsa al.", 13, SUB, null, true))
		for k in 2:
			var hb := hbox(8)
			hb.add_child(icon_rect(Hud.icon("ui_pot_hp" if k == 0 else "ui_pot_mp"), 44))
			var v := vbox(0)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_child(lbl("Can İksiri" if k == 0 else "Mana İksiri", 15, Color(1, .95, .85), Hud.font_b()))
			v.add_child(lbl(("Canının %45'ini doldurur" if k == 0 else "Mananın %55'ini doldurur") + " · Sende: " + str(g.P.pots[k]), 11, SUB, null, true))
			hb.add_child(v)
			var kk := k
			hb.add_child(btn("1 · %d" % D.POT_PRICE, func():
				g.buy_pot(kk, 1)
				h.close_panel()
				h.open_shop(kind, who), 13, 64, 42))
			hb.add_child(btn("5 · %d" % (D.POT_PRICE * 5), func():
				g.buy_pot(kk, 5)
				h.close_panel()
				h.open_shop(kind, who), 13, 70, 42))
			c.add_child(hb)
		c.add_child(sep())
		var junk := 0
		for it in g.P.bag:
			if it.rar == 0:
				junk += int(it.price)
		var bj := btn("Sıradan eşyaları sat (+%d altın)" % junk, func():
			g.sell_junk()
			h.close_panel()
			h.open_shop(kind, who), 14, 0, 42)
		bj.disabled = junk == 0
		c.add_child(bj)
		c.add_child(btn("Çantayı Aç (tek tek sat)", func(): h.open("bag"), 14, 0, 42))
	else:
		c.add_child(lbl("Örsümden çıkan her parça sağlamdır. Seviyen yükseldikçe yeni mallar getiririm.", 13, SUB, null, true))
		if g.shop.is_empty():
			c.add_child(lbl("Şimdilik elimde bir şey kalmadı. Bir seviye atla, yine gel.", 14, TXT, null, true))
		for i in g.shop.size():
			var it: Dictionary = g.shop[i]
			var pc := PanelContainer.new()
			pc.add_theme_stylebox_override("panel", sbox(Color(.12, .09, .07, .95), D.rar_col(it.rar), 1, 10, 8))
			var hb := hbox(8)
			pc.add_child(hb)
			hb.add_child(icon_rect(item_icon(it), 44))
			var v := vbox(0)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_child(lbl(it.name + "  Lv." + str(it.lv), 14, D.rar_col(it.rar), Hud.font_b()))
			var rt := RichTextLabel.new()
			rt.bbcode_enabled = true
			rt.fit_content = true
			rt.scroll_active = false
			rt.add_theme_font_size_override("normal_font_size", 12)
			rt.add_theme_font_override("normal_font", Hud.font_r())
			rt.add_theme_color_override("default_color", SUB)
			rt.text = stat_lines(it, g.P.eq.get(it.slot)).replace("\n", "  ·  ")
			v.add_child(rt)
			hb.add_child(v)
			var ii := i
			var b := btn(str(it.price), func():
				g.buy(ii)
				h.close_panel()
				h.open_shop(kind, who), 14, 70, 42)
			b.icon = Hud.icon("ui_coin")
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 16)
			b.disabled = g.P.gold < it.price
			hb.add_child(b)
			c.add_child(pc)
	c.add_child(lbl("Altın: %d" % g.P.gold, 14, Color(1, .88, .45), Hud.font_b()))
	fit(c)

# ================= konuşma =================
func dialog(who: String, txt: String) -> void:
	var c := modal(who, 380, false)
	c.add_child(lbl(txt, 15, TXT, null, true))
	c.add_child(btn("Tamam", func(): h.close_panel(), 16, 0, 46))
	fit(c)
