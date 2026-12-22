class_name HudDraw
extends Control
## Oyun içi ekranın tamamı tek bir çizim katmanında: karakter çerçevesi, hedef, küçük harita,
## görev izleyici, joystick, saldırı/beceri tuşları, bildirimler. Dokunma alanları h.hits'e yazılır.

var h: Hud
var mini: MiniMap
var revive_rect := Rect2()
var land_mode := false
var _sb := {}

const GOLD := Color(.91, .78, .47)
const DARK := Color(.06, .05, .05, .72)

func _ready() -> void:
	mini = MiniMap.new()
	mini.h = h
	mini.clip_contents = true
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mini)

func sb(key: String, bg: Color, rad: int, bw := 0, bc := GOLD) -> StyleBoxFlat:
	if not _sb.has(key):
		var s := StyleBoxFlat.new()
		_sb[key] = s
	var s: StyleBoxFlat = _sb[key]
	s.bg_color = bg
	s.set_corner_radius_all(rad)
	s.set_border_width_all(bw)
	s.border_color = bc
	s.anti_aliasing = true
	return s

func txt(p: Vector2, s: String, size: int, col: Color, font: Font = null, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, shadow := true) -> void:
	var f := font if font else Hud.font_b()
	if shadow:
		draw_string_outline(f, p, s, align, w, size, 4, Color(0, 0, 0, .75))
	draw_string(f, p, s, align, w, size, col)

func bar(r: Rect2, frac: float, c1: Color, c2: Color, label := "") -> void:
	draw_style_box(sb("barbg", Color(0, 0, 0, .6), int(r.size.y / 2), 1, Color(0, 0, 0, .8)), r.grow(1))
	var f := clampf(frac, 0, 1)
	if f > 0.0:
		var fr := Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * f), r.size.y))
		var s := sb("bar_" + str(c1.to_rgba32()), c1, int(r.size.y / 2))
		draw_style_box(s, fr)
		# üst parlaklık
		draw_rect(Rect2(fr.position + Vector2(r.size.y * .3, 1), Vector2(maxf(0, fr.size.x - r.size.y * .6), r.size.y * .28)), Color(1, 1, 1, .22))
	if label != "":
		txt(r.position + Vector2(0, r.size.y * .5 + 4), label, int(maxf(10, r.size.y - 2)), Color.WHITE, Hud.font_b(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

func circle_tex(c: Vector2, rad: float, tex: Texture2D, mod := Color.WHITE) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var n := 28
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		pts.append(c + d * rad)
		uvs.append(Vector2(.5, .42) + d * Vector2(.5, .5) * .86)
	draw_colored_polygon(pts, mod, uvs, tex)

func pie(c: Vector2, rad: float, frac: float, col: Color) -> void:
	if frac <= 0.0:
		return
	var pts := PackedVector2Array([c])
	var n := int(36 * frac) + 2
	for i in n + 1:
		var a := -PI / 2 + TAU * frac * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, col)

func _hit(id: String, c: Vector2, r: float) -> void:
	h.hits.append({"id": id, "c": c, "r": r})

# ================= çizim =================
func _draw() -> void:
	var g := h.g
	if g == null or not g.started:
		return
	h.hits.clear()
	var sz := size
	land_mode = sz.x > sz.y * 1.1
	var t: float = h.safe.t + 8
	var l: float = h.safe.l + 8
	var r: float = sz.x - h.safe.r - 8
	var b: float = sz.y - h.safe.b - 8
	var P := g.P
	var S := g.S
	_world_labels(sz)
	_player_frame(l, t, P, S)
	_target(l, t + 92)
	_minimap_and_menu(l, t, r, b)
	_tracker(l, t + (140 if g.mob_alive(P.tgt) else 96))
	_joystick(l, b)
	_actions(r, b, sz)
	_toasts(sz)
	_hint(l, r, b)
	if not h.banner.is_empty():
		var a := clampf(h.banner.life / .5, 0, 1)
		var y := sz.y * .22
		draw_rect(Rect2(0, y - 46, sz.x, 74), Color(0, 0, 0, .45 * a))
		txt(Vector2(0, y), h.banner.t, 40, Color(1, .86, .4, a), Hud.font_t(), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		txt(Vector2(0, y + 22), h.banner.s, 14, Color(1, 1, 1, a), Hud.font_r(), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	if P.dead:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(.15, 0, 0, .55))
		txt(Vector2(0, sz.y * .4), "Yenildin", 46, Color(1, .55, .45), Hud.font_t(), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		var bw := 200.0
		revive_rect = Rect2(sz.x / 2 - bw / 2, sz.y * .4 + 30, bw, 52)
		if h.dead_t > 0:
			txt(Vector2(0, sz.y * .4 + 62), "Köyde dirilmek için %d" % ceili(h.dead_t), 18, Color(1, 1, 1, .85), Hud.font_r(), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		else:
			draw_style_box(sb("rev", Color(.35, .12, .08, .95), 12, 2), revive_rect)
			txt(Vector2(revive_rect.position.x, revive_rect.position.y + 33), "Köyde Diril", 20, GOLD, Hud.font_b(), HORIZONTAL_ALIGNMENT_CENTER, bw)

## Dünya üstü yazılar: canavar adları, can çubukları, köylüler, hasar sayıları.
## Sabit boyda çizilir ve üst üste binmez.
func _world_labels(sz: Vector2) -> void:
	var g := h.g
	var cam := g.rig.cam
	var pp := g.ppos()
	var used: Array[Rect2] = []
	var f := Hud.font_b()
	var list := []
	for i in g.mobs.size():
		var m: Dictionary = g.mobs[i]
		if m.dead:
			continue
		var d: float = m.pos.distance_to(pp)
		if d < 24.0 or i == g.P.tgt or (m.def.get("boss", false) and d < 45.0):
			list.append([d if i != g.P.tgt else -1.0, m, i])
	list.sort_custom(func(a, b): return a[0] < b[0])
	for e in list:
		var m: Dictionary = e[1]
		var p3: Vector3 = g.m_pos3(m) + Vector3(0, .75 + float(m.def.sc) * 1.7, 0)
		if cam.is_position_behind(p3):
			continue
		var p := cam.unproject_position(p3)
		if p.x < -40 or p.x > sz.x + 40 or p.y < 0 or p.y > sz.y:
			continue
		var is_t: bool = e[2] == g.P.tgt
		var fs := 13 if is_t or m.def.get("boss", false) else 11
		var s: String = m.def.name + "  " + str(m.lv)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var r := Rect2(p.x - w / 2, p.y - 12, w, 20)
		var fits := false
		for k in 3:
			var clash := false
			for u in used:
				if u.intersects(r):
					clash = true
					break
			if not clash:
				fits = true
				break
			r.position.y -= 19
		if not fits:
			continue
		used.append(r)
		var a := clampf((25.0 - float(e[0])) / 6.0, .35, 1.0) if not is_t else 1.0
		var c := g.mob_col(m)
		c.a = a
		draw_string_outline(f, Vector2(r.position.x, r.position.y + 11), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, .7 * a))
		draw_string(f, Vector2(r.position.x, r.position.y + 11), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
		if m.hp < m.mx or is_t:
			var bw := 46.0 if not m.def.get("boss", false) else 90.0
			var br := Rect2(p.x - bw / 2, r.position.y + 15, bw, 5)
			draw_rect(br.grow(1), Color(0, 0, 0, .7))
			draw_rect(Rect2(br.position, Vector2(bw * clampf(float(m.hp) / m.mx, 0, 1), 5)), Color(.92, .24, .18))
	for n in g.npcs:
		var d: float = n.p.distance_to(pp)
		if d > 26.0:
			continue
		var p3: Vector3 = n.node.position + Vector3(0, 2.5, 0)
		if cam.is_position_behind(p3):
			continue
		var p := cam.unproject_position(p3)
		if p.x < -40 or p.x > sz.x + 40 or p.y < 0 or p.y > sz.y:
			continue
		var a := clampf((27.0 - d) / 6.0, .3, 1.0)
		txt(Vector2(p.x - 80, p.y), n.d.name, 13, Color(1, .88, .5, a), f, HORIZONTAL_ALIGNMENT_CENTER, 160)
		var mk := g.npc_mark(n)
		if mk != "":
			var yy := p.y - 24 + sin(g.t_now * 3.5) * 3.0
			draw_circle(Vector2(p.x, yy), 12, Color(.1, .07, .04, .9))
			draw_arc(Vector2(p.x, yy), 12, 0, TAU, 24, GOLD, 2.0, true)
			txt(Vector2(p.x - 12, yy + 7), mk, 20, Color(1, .85, .2) if mk == "!" else Color(.5, 1, .4), f, HORIZONTAL_ALIGNMENT_CENTER, 24, false)
	for e in g.floats:
		var t: float = e.t / .95
		var p3: Vector3 = e.p + Vector3(0, 1.2 * (1.0 - pow(1.0 - t, 3.0)), 0)
		if cam.is_position_behind(p3):
			continue
		var p := cam.unproject_position(p3)
		var pop := 1.0 + .5 * maxf(0.0, 1.0 - e.t / .12)
		var fs := int(20.0 * float(e.k) * pop)
		var a := clampf((1.0 - t) / .35, 0, 1)
		var c: Color = e.c
		c.a = a
		draw_string_outline(f, p - Vector2(80, 0), e.s, HORIZONTAL_ALIGNMENT_CENTER, 160, fs, 6, Color(0, 0, 0, .8 * a))
		draw_string(f, p - Vector2(80, 0), e.s, HORIZONTAL_ALIGNMENT_CENTER, 160, fs, c)

func _player_frame(l: float, t: float, P: Dictionary, S: Dictionary) -> void:
	var c := Vector2(l + 34, t + 34)
	draw_circle(c, 35, Color(0, 0, 0, .55))
	var ft := Hud.face_tex(P.race, P.cls)
	if ft:
		circle_tex(c, 31, ft)
	draw_arc(c, 32, 0, TAU, 40, GOLD, 3.0, true)
	# seviye rozeti
	var bc := c + Vector2(-23, 23)
	draw_circle(bc, 13, Color(.14, .1, .08))
	draw_arc(bc, 13, 0, TAU, 24, GOLD, 2.0, true)
	txt(bc + Vector2(-13, 5), str(P.lv), 14, Color.WHITE, Hud.font_b(), HORIZONTAL_ALIGNMENT_CENTER, 26, false)
	var x := l + 74
	var w := 156.0
	txt(Vector2(x, t + 14), P.name, 15, Color(1, .95, .85))
	var rc := Color(D.RACES[P.race].col)
	txt(Vector2(x, t + 14), D.cls(P.cls).name, 11, rc, Hud.font_r(), HORIZONTAL_ALIGNMENT_RIGHT, w)
	bar(Rect2(x, t + 20, w, 15), float(P.hp) / maxf(1, S.hp), Color(.86, .2, .17), Color(.5, .05, .05), "%d / %d" % [int(P.hp), int(S.hp)])
	bar(Rect2(x, t + 39, w, 11), float(P.mp) / maxf(1, S.mp), Color(.25, .5, .95), Color(.1, .2, .5), "%d / %d" % [int(P.mp), int(S.mp)])
	var need := D.xp_need(P.lv)
	bar(Rect2(x, t + 54, w, 5), float(P.xp) / need, Color(.95, .78, .3), Color(.5, .4, .1))
	var ci := Hud.icon("ui_coin")
	if ci:
		draw_texture_rect(ci, Rect2(x - 1, t + 62, 15, 15), false)
	txt(Vector2(x + 17, t + 75), str(P.gold), 13, Color(1, .88, .45))
	txt(Vector2(x, t + 75), "%d%% TP" % int(100.0 * P.xp / need), 11, Color(.85, .85, .8), Hud.font_r(), HORIZONTAL_ALIGNMENT_RIGHT, w)
	# etkiler
	var bx := l + 2
	var by := t + 72
	for e in [["buff_t", "sk_nara"], ["shield_t", "sk_sifa"]]:
		if P.get(e[0], 0.0) > 0.0:
			var tex := Hud.icon(e[1])
			if tex:
				draw_texture_rect(tex, Rect2(bx, by, 20, 20), false)
			txt(Vector2(bx, by + 30), str(ceili(P[e[0]])), 10, Color.WHITE, Hud.font_b(), HORIZONTAL_ALIGNMENT_CENTER, 20)
			bx += 24

func _target(l: float, t: float) -> void:
	var g := h.g
	if not g.mob_alive(g.P.tgt):
		return
	var m: Dictionary = g.mobs[g.P.tgt]
	var w := 230.0
	var rr := Rect2(l, t, w, 42)
	draw_style_box(sb("tgt", DARK, 9, 1, Color(.9, .35, .3, .7)), rr)
	var col: Color = g.mob_col(m)
	txt(Vector2(l + 10, t + 17), m.def.name, 14, col)
	txt(Vector2(l + 10, t + 17), "Lv." + str(m.lv), 12, Color(1, 1, 1, .85), Hud.font_r(), HORIZONTAL_ALIGNMENT_RIGHT, w - 40)
	bar(Rect2(l + 10, t + 24, w - 44, 11), float(m.hp) / m.mx, Color(.8, .18, .15), Color(.4, .05, .05), "%d / %d" % [int(maxf(0, m.hp)), int(m.mx)])
	var xc := Vector2(l + w - 16, t + 21)
	draw_circle(xc, 11, Color(0, 0, 0, .5))
	draw_line(xc + Vector2(-5, -5), xc + Vector2(5, 5), Color(1, 1, 1, .8), 2.0, true)
	draw_line(xc + Vector2(5, -5), xc + Vector2(-5, 5), Color(1, 1, 1, .8), 2.0, true)
	_hit("tgt_x", xc, 14)

func _minimap_and_menu(l: float, t: float, r: float, b: float) -> void:
	var ms := 104.0 if land_mode else 116.0
	var mr := Rect2(r - ms, t, ms, ms)
	mini.position = mr.position
	mini.size = mr.size
	mini.queue_redraw()
	_hit("minimap", mr.get_center(), ms * .45)
	var zone := h.g.zone_name()
	txt(Vector2(mr.position.x - 40, t + ms + 15), zone, 12, Color(1, .95, .8), Hud.font_b(), HORIZONTAL_ALIGNMENT_RIGHT, ms + 40)
	var items := [["m_bag", "ui_bag"], ["m_skills", "ui_skills"], ["m_quest", "ui_quest"], ["m_map", "ui_map"], ["cam", "cam"], ["m_set", "ui_gear"]]
	var rad := 19.0
	for i in items.size():
		var c: Vector2
		if land_mode:
			c = Vector2(mr.position.x - 26 - (items.size() - 1 - i) * 44, t + 22)
		else:
			c = Vector2(mr.position.x + ms / 6.0 + (i % 3) * ms / 3.0, t + ms + 42 + floorf(i / 3.0) * 44)
		var id: String = items[i][0]
		var pf: float = h.press_fx.get(id, 0.0)
		draw_circle(c, rad + 1, Color(0, 0, 0, .55))
		draw_arc(c, rad, 0, TAU, 28, Color(GOLD, .75), 1.5, true)
		if id == "cam":
			_cam_icon(c, rad)
		else:
			var tex := Hud.icon(items[i][1])
			if tex:
				draw_texture_rect(tex, Rect2(c - Vector2(rad, rad) * .78, Vector2(rad, rad) * 1.56), false)
		if id == "m_skills" and h.g.P.sp > 0:
			draw_circle(c + Vector2(13, -13), 7, Color(.9, .2, .2))
			txt(c + Vector2(6, -9), str(h.g.P.sp), 10, Color.WHITE, Hud.font_b(), HORIZONTAL_ALIGNMENT_CENTER, 14, false)
		if id == "m_quest" and h.g.quest_ready():
			draw_circle(c + Vector2(13, -13), 7, Color(.3, .75, .3))
			txt(c + Vector2(6, -9), "!", 10, Color.WHITE, Hud.font_b(), HORIZONTAL_ALIGNMENT_CENTER, 14, false)
		if pf > 0:
			draw_circle(c, rad, Color(1, 1, 1, pf))
		_hit(id, c, rad + 2)

func _cam_icon(c: Vector2, rad: float) -> void:
	var col := Color(.95, .95, .95)
	var body := Rect2(c + Vector2(-10, -6), Vector2(16, 12))
	draw_rect(body, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(6, -3), c + Vector2(12, -7), c + Vector2(12, 7), c + Vector2(6, 3)]), col)
	var lab := "A" if h.g.settings.cam == "orbit" else "Ü"
	txt(c + Vector2(-10, 4), lab, 11, Color(.1, .1, .1), Hud.font_b(), HORIZONTAL_ALIGNMENT_CENTER, 16, false)

func _tracker(l: float, t: float) -> void:
	h.track_rect = Rect2()
	var g := h.g
	var P := g.P
	if P.q >= D.QUESTS.size():
		return
	var q: Dictionary = D.QUESTS[P.q]
	var w := 196.0
	var ready := g.quest_ready()
	var lines := []
	var title: String = q.t
	if ready and q.k != "talk":
		title = "Tamamlandı: " + D.RACES[P.race].dat + " dön"
	elif q.k == "talk" or int(P.qa) == 0:
		title = D.RACES[P.race].lord + " ile konuş"
	var f := Hud.font_r()
	var y := t
	var words := title.split(" ")
	var cur := ""
	for wd in words:
		var tryl := (cur + " " + wd).strip_edges()
		if f.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > w - 16 and cur != "":
			lines.append(cur)
			cur = wd
		else:
			cur = tryl
	if cur != "":
		lines.append(cur)
	var hh := 22.0 + lines.size() * 15.0 + 17.0
	var rr := Rect2(l, y - 2, w, hh)
	draw_style_box(sb("trk", Color(0, 0, 0, .42), 8, 1, Color(GOLD, .35 if g.auto_path.is_empty() else 1.0)), rr)
	txt(Vector2(l + 8, y + 13), "Görev", 11, GOLD, Hud.font_b())
	if q.k != "talk" and not ready and int(P.qa) == 1:
		txt(Vector2(l + 8, y + 13), "%d / %d" % [g.quest_count(), int(q.n)], 12, Color(1, .9, .5), Hud.font_b(), HORIZONTAL_ALIGNMENT_RIGHT, w - 16)
	for i in lines.size():
		txt(Vector2(l + 8, y + 28 + i * 15), lines[i], 12, Color(.6, 1, .55) if ready else Color(1, 1, 1, .92), f)
	var goal = g.quest_goal()
	if goal != null:
		var dist := int(g.ppos().distance_to(goal))
		var msg := "Buradasın" if dist < 9 else ("Dokun: oraya yürü · %d m" % dist if g.auto_path.is_empty() else "Yürüyor… %d m (dokun: dur)" % dist)
		txt(Vector2(l + 8, y + 28 + lines.size() * 15), msg, 11, Color(.6, .85, 1), f)
	h.track_rect = rr

func _joystick(l: float, b: float) -> void:
	var j := h.joy
	var c: Vector2 = j.c if j.on else Vector2(l + 78, b - 96)
	var p: Vector2 = j.p if j.on else c
	var a := 1.0 if j.on else .45
	draw_circle(c, 58, Color(0, 0, 0, .25 * a))
	draw_arc(c, 58, 0, TAU, 48, Color(1, 1, 1, .35 * a), 2.0, true)
	for k in 4:
		var ang := k * PI / 2
		var tip := c + Vector2(cos(ang), sin(ang)) * 50
		var sd := Vector2(-sin(ang), cos(ang)) * 5
		var back := c + Vector2(cos(ang), sin(ang)) * 43
		draw_colored_polygon(PackedVector2Array([tip, back + sd, back - sd]), Color(1, 1, 1, .35 * a))
	draw_circle(p, 25, Color(1, 1, 1, .22 + .2 * a))
	draw_arc(p, 25, 0, TAU, 32, Color(1, 1, 1, .5 * a), 2.0, true)

func _btn(id: String, c: Vector2, rad: float, tex: Texture2D, cd := 0.0, cdmax := 1.0, dim := false, locked := false, label := "", badge := "") -> void:
	var pf: float = h.press_fx.get(id, 0.0)
	var cc := c
	var rr := rad * (1.0 - pf * .35)
	draw_circle(cc, rr + 3, Color(0, 0, 0, .5))
	draw_circle(cc, rr, Color(.12, .1, .09, .8))
	if tex:
		var k := rr * (1.62 if id.begins_with("s") else 1.45)
		draw_texture_rect(tex, Rect2(cc - Vector2(k, k) / 2, Vector2(k, k)), false, Color(.45, .45, .45) if (dim or locked) else Color.WHITE)
	draw_arc(cc, rr, 0, TAU, 40, GOLD if not locked else Color(.5, .5, .5), 2.5, true)
	if cd > 0.0:
		pie(cc, rr - 1, cd / maxf(.01, cdmax), Color(0, 0, 0, .62))
		if id != "atk":
			txt(cc + Vector2(-rr, 6), str(ceili(cd)) if cd >= 1.0 else "%.1f" % cd, int(rr * .62), Color.WHITE, Hud.font_b(), HORIZONTAL_ALIGNMENT_CENTER, rr * 2)
	if locked:
		var lt := Hud.icon("ui_lock")
		if lt:
			draw_texture_rect(lt, Rect2(cc - Vector2(11, 11), Vector2(22, 22)), false)
	if label != "":
		txt(cc + Vector2(-60, rr + 15), label, 11, Color(1, .95, .8), Hud.font_b(), HORIZONTAL_ALIGNMENT_CENTER, 120)
	if badge != "":
		var bp := cc + Vector2(rr * .72, rr * .72)
		draw_circle(bp, 9, Color(.1, .08, .06))
		draw_arc(bp, 9, 0, TAU, 20, GOLD, 1.5, true)
		txt(bp + Vector2(-9, 4), badge, 11, Color.WHITE, Hud.font_b(), HORIZONTAL_ALIGNMENT_CENTER, 18, false)
	if pf > 0:
		draw_circle(cc, rr, Color(1, 1, 1, pf * 1.6))
	_hit(id, c, rad)

func _actions(r: float, b: float, sz: Vector2) -> void:
	var g := h.g
	var P := g.P
	for k in h.press_fx.keys():
		h.press_fx[k] = maxf(0.0, h.press_fx[k] - get_process_delta_time())
	var A := Vector2(r - 50, b - 56)
	var cls := D.cls(P.cls)
	var atk_tex := Hud.icon("ui_attack" if cls.id == "savasci" else ("ui_attack_bow" if cls.id == "okcu" else "ui_attack_staff"))
	var talk := g.near_npc != null and not g.mob_alive(P.tgt)
	if talk:
		_btn("atk", A, 44, Hud.icon("ui_talk"), 0, 1, false, false, "Konuş: " + String(g.near_npc.d.name))
	else:
		_btn("atk", A, 44, atk_tex, g.atk_cd if g.auto_atk else 0.0, 1.0 / cls.aspd)
		if g.auto_atk:
			draw_arc(A, 49, -PI / 2 + g.t_now * 4.0, -PI / 2 + g.t_now * 4.0 + PI * 1.3, 24, Color(1, .8, .3, .8), 3.0, true)
	var sks := D.skills_of(P.cls)
	var R := 97.0
	var angs := [180.0, 215.0, 250.0, 285.0]
	for i in 4:
		var a := deg_to_rad(angs[i])
		var c := A + Vector2(cos(a), sin(a)) * R
		var sk: Dictionary = sks[i]
		var lv: int = P.skl[i]
		_btn("s" + str(i), c, 27, Hud.icon("sk_" + sk.id), P.cds[i], D.sk_cd(sk, maxi(1, lv)), P.mp < sk.mp, lv <= 0, "", str(lv) if lv > 0 else "")
		if g.queued == i:
			draw_arc(c, 31, 0, TAU, 32, Color(1, 1, 1, .8), 2.0, true)
	# kaçış ve iksirler
	var cpos: Array
	if land_mode:
		var y := b - 30
		cpos = [Vector2(A.x - R - 70, y), Vector2(A.x - R - 122, y), Vector2(A.x - R - 174, y)]
	else:
		var x := r - 26
		cpos = [Vector2(x, A.y - 160), Vector2(x, A.y - 212), Vector2(x, A.y - 262)]
	_btn("dodge", cpos[0], 24, Hud.icon("ui_dodge"), P.dodge_cd, 3.5)
	_btn("pot0", cpos[1], 22, Hud.icon("ui_pot_hp"), P.pot_cd, 1.0, P.pots[0] <= 0, false, "", str(P.pots[0]))
	_btn("pot1", cpos[2], 22, Hud.icon("ui_pot_mp"), P.pot_cd, 1.0, P.pots[1] <= 0, false, "", str(P.pots[1]))

## İlk adım ipucu: oyuncunun altında, tuşların arasında
func _hint(l: float, r: float, b: float) -> void:
	var g := h.g
	var s := g.tut_text()
	if s == "" or g.P.dead or (int(g.P.tut) == 4 and g.P.bag.is_empty()):
		return
	var f := Hud.font_r()
	var w := 218.0
	var lines := []
	var cur := ""
	for wd in s.split(" "):
		var tr := (cur + " " + wd).strip_edges()
		if cur != "" and f.get_string_size(tr, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > w - 24:
			lines.append(cur)
			cur = wd
		else:
			cur = tr
	lines.append(cur)
	var hh := 14.0 + lines.size() * 17.0
	var x := l + 8 if not land_mode else (l + r) / 2.0 - w / 2.0
	var y := b - 176 - hh if not land_mode else b - 76 - hh
	var pul := .55 + .35 * sin(g.t_now * 4.0)
	draw_style_box(sb("hint", Color(.07, .06, .1, .82), 10, 2, Color(GOLD, pul)), Rect2(x, y, w, hh))
	for i in lines.size():
		txt(Vector2(x, y + 20 + i * 17), lines[i], 13, Color(1, .97, .86), f, HORIZONTAL_ALIGNMENT_CENTER, w)

func _toasts(sz: Vector2) -> void:
	var y := sz.y * (.36 if not land_mode else .3)
	for i in h.toasts.size():
		var t: Dictionary = h.toasts[i]
		var a := clampf(t.life / .6, 0, 1)
		var f := Hud.font_b()
		var w := minf(sz.x - 30, f.get_string_size(t.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 26)
		var rr := Rect2(sz.x / 2 - w / 2, y + i * 28 - 17, w, 24)
		draw_style_box(sb("toast", Color(0, 0, 0, .5 * a), 12), rr)
		var c: Color = t.c
		c.a = a
		txt(Vector2(rr.position.x, y + i * 28), t.t, 14, c, f, HORIZONTAL_ALIGNMENT_CENTER, w)
