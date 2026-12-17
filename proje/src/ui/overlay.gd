extends Control
## Dünyanın üstüne çizilen yazılar: isimler, can şeritleri, uçan sayılar, kenar okları.

var view: GameView
var sim: Sim
var texts: Array = []      # {p: Vector3, t, c, big, age, life, vx}
var font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	font = get_theme_default_font()

func add_text(d: Dictionary) -> void:
	var lift = 2.6
	if sim.P != null and absf(d.x - sim.P.x) < 1 and absf(d.y - sim.P.y) < 1:
		lift = 3.0
	texts.append({"p": view.p3(d.x, d.y, lift), "t": d.t, "c": Color(d.c), "big": d.big, "age": 0.0, "life": 1.3 if d.big else .9, "vx": randf_range(-20, 20), "self": lift > 2.9})
	if texts.size() > 60:
		texts.pop_front()

func step(dt: float) -> void:
	var keep = []
	for t in texts:
		t.age += dt
		if t.age < t.life:
			keep.append(t)
	texts = keep
	queue_redraw()

func _str(pos: Vector2, s: String, col: Color, size: int, outline := 4) -> void:
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p = pos - Vector2(w / 2.0, 0)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(.06, .03, .1, .85))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _draw() -> void:
	if view == null or sim == null:
		return
	var vp = get_viewport_rect().size
	for l in view.labels:
		if not view.visible_pt(l.p):
			continue
		var s = view.screen(l.p)
		if s.x < -100 or s.y < -50 or s.x > vp.x + 100 or s.y > vp.y + 50:
			continue
		var big: bool = l.get("boss", false)
		if l.get("camp", false):
			# yaratık kampının adı: yerde, ince ve yarı saydam; renk zorluğu gösterir
			var fs4 := 11
			var tw4: float = font.get_string_size(l.t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs4).x
			draw_string_outline(font, Vector2(s.x - tw4 / 2, s.y), l.t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs4, 3, Color(0, 0, 0, .55))
			draw_string(font, Vector2(s.x - tw4 / 2, s.y), l.t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs4, Color(l.c, .85))
			continue
		if l.get("sign", false):
			# tezgâh tabelası: ahşap levha
			var fs3 := 12
			var tw3: float = font.get_string_size(l.t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs3).x
			var br3 := Rect2(s.x - tw3 / 2 - 8, s.y - 15, tw3 + 16, 20)
			draw_line(Vector2(br3.position.x + 6, br3.end.y), Vector2(br3.position.x + 6, br3.end.y + 6), Color("#3a2410"), 2)
			draw_line(Vector2(br3.end.x - 6, br3.end.y), Vector2(br3.end.x - 6, br3.end.y + 6), Color("#3a2410"), 2)
			var sb3 := StyleBoxFlat.new()
			sb3.bg_color = Color("#7a5232") if not l.get("me", false) else Color("#8a6a2a")
			sb3.set_corner_radius_all(4)
			sb3.border_color = Color("#3a2410") if not l.get("me", false) else Color("#ffd34d")
			sb3.set_border_width_all(1)
			draw_style_box(sb3, br3)
			draw_string(font, Vector2(s.x - tw3 / 2, s.y), l.t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs3, Color(l.c))
			continue
		if l.get("say", false):
			var fs := 13
			var tw: float = font.get_string_size(l.t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var br := Rect2(s.x - tw / 2 - 8, s.y - 17, tw + 16, 22)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, .98, .92, .93)
			sb.set_corner_radius_all(9)
			sb.border_color = Color(.25, .18, .1, .6)
			sb.set_border_width_all(1)
			draw_style_box(sb, br)
			draw_colored_polygon(PackedVector2Array([Vector2(s.x - 5, s.y + 5), Vector2(s.x + 5, s.y + 5), Vector2(s.x, s.y + 11)]), Color(1, .98, .92, .93))
			draw_string(font, Vector2(s.x - tw / 2, s.y - 1), l.t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(l.c))
			continue
		if l.get("tag", false):
			var fs2 := 14
			var tw2: float = font.get_string_size(l.t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
			var sb2 := StyleBoxFlat.new()
			sb2.bg_color = Color(.08, .05, .1, .62)
			sb2.set_corner_radius_all(7)
			draw_style_box(sb2, Rect2(s.x - tw2 / 2 - 6, s.y - 15, tw2 + 12, 20))
		_str(s, l.t, Color(l.c), 15 if big else (13 if not l.get("npc", false) else 14))
		if l.has("hp"):
			var w = 64.0 if big else 46.0
			var r = Rect2(s.x - w / 2, s.y + 5, w, 6)
			draw_rect(r.grow(1), Color(0, 0, 0, .7))
			var col = Color("#ff4a3a") if not l.get("raid", false) else Color("#ffb35c")
			if l.t.begins_with("Mühür"):
				col = Color("#c07bff")
			draw_rect(Rect2(r.position, Vector2(w * clampf(l.hp, 0, 1), 6)), col)
	var fpv: bool = view.fp_on()
	for t in texts:
		var f: float = t.age / t.life
		var s: Vector2
		if fpv and t.self:
			s = Vector2(vp.x / 2, vp.y * .64) + Vector2(t.vx * f * 2, -46 * f)
		else:
			if not view.visible_pt(t.p):
				continue
			s = view.screen(t.p) + Vector2(t.vx * f, -46 * f - 10)
		var col: Color = t.c
		col.a = 1.0 - maxf(0, f - .6) / .4
		_str(s, t.t, col, 24 if t.big else 17, 5)
	_arrows(vp)
	if fpv and sim.P != null and sim.P.dead <= 0:
		var c: Vector2 = vp / 2
		draw_circle(c, 3, Color(1, 1, 1, .85))
		draw_arc(c, 9, 0, TAU, 24, Color(1, 1, 1, .35), 1.5, true)
		if sim.P.hurt > 0:
			var a: float = clampf(sim.P.hurt / .15, 0, 1) * .35
			for i in 6:
				var w: float = 18.0 + i * 10
				var col := Color(.8, 0, 0, a * (1.0 - i / 6.0))
				draw_rect(Rect2(0, 0, vp.x, w), col)
				draw_rect(Rect2(0, vp.y - w, vp.x, w), col)
				draw_rect(Rect2(0, 0, w, vp.y), col)
				draw_rect(Rect2(vp.x - w, 0, w, vp.y), col)
		var hpf: float = sim.P.hp / sim.P.st.maxHp
		if hpf < .3:
			var pulse: float = (.5 + .5 * sin(sim.t * 6)) * (.3 - hpf) * 1.2
			draw_rect(Rect2(Vector2.ZERO, vp), Color(.6, 0, 0, pulse * .35))

func _arrows(vp: Vector2) -> void:
	var P = sim.P
	if P == null or not sim.started or sim.dg != null:
		return
	var tg = []
	for s in sim.stones:
		if s.fall <= 0:
			tg.append([s, Color("#d6a6ff")])
	if sim.boss != null:
		tg.append([sim.boss, Color("#ff4a3a")])
	for c in sim.chests:
		tg.append([c, Color("#f2c94c")])
	for o in sim.ong:
		if o.raid != null:
			tg.append([o, Color("#ff4a3a")])
	if sim.war != null:
		tg.append([sim.world.warp, Color("#ffb35c")])
	if String(sim.wb.st) == "warn":
		tg.append([{"x": sim.wb.x, "y": sim.wb.y}, Color("#ffd34d")])
	var center = vp / 2
	var m = 34.0
	tg.sort_custom(func(a, b): return U.dist(a[0], P) < U.dist(b[0], P))
	tg = tg.slice(0, 3)
	if P.get("dfn") != null:
		tg.append([P.dfn, Color("#ffe27a")])
	for e in tg:
		var o: Dictionary = e[0]
		var d = U.dist(o, P)
		if d > 2600 or d < 200:
			continue
		var p3 = view.p3(o.x, o.y, 1.0)
		var s = view.screen(p3)
		var behind = not view.visible_pt(p3)
		if not behind and s.x > m and s.y > m and s.x < vp.x - m and s.y < vp.y - m:
			continue
		var dir = (s - center)
		if behind:
			dir = -dir
		if dir.length() < 1:
			continue
		dir = dir.normalized()
		var tx: float = (vp.x / 2 - m) / maxf(absf(dir.x), .001)
		var ty: float = (vp.y / 2 - m) / maxf(absf(dir.y), .001)
		var pos = center + dir * minf(tx, ty)
		var a = dir.angle()
		var pts = PackedVector2Array([pos + Vector2(14, 0).rotated(a), pos + Vector2(-9, -10).rotated(a), pos + Vector2(-9, 10).rotated(a)])
		draw_colored_polygon(pts, e[1])
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0, 0, 0, .6), 2)
		_str(pos - dir * 26 + Vector2(0, 5), str(int(d / 26)) + " m", Color.WHITE, 12, 3)
