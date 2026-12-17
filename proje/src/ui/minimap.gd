extends Control
## Küçük harita (oyuncunun çevresi) ve büyük harita (bütün dünya).

static var tex: Texture2D
var sim: Sim
var net: Net
var big := false
var font: Font
const N := 780
# 7.9 tam ekran harita: yakınlaştır (iki parmak, tekerlek, +/-), kaydır (sürükle), dokununca seç
signal tapped(info: Dictionary)
var interactive := false
var zoom := 1.0                  # 1 = bütün harita ekrana sığar
var cen := Vector2(DB.W / 2, DB.W / 2)   # ekranın ortasındaki dünya noktası
var sel = null                   # seçili kamp ya da nokta
var _touch := {}
var _moved := 0.0
var _down_t := 0.0
var _pinch_d := 0.0
const ZMAX := 7.0

func _ready() -> void:
	font = get_theme_default_font()
	if tex == null and sim != null:
		var t = load("res://assets/2d/minimap.png")
		if t != null:
			tex = t
		else:
			build_tex(sim.world)

static func build_tex(w: World) -> void:
	var img = Image.create(N, N, false, Image.FORMAT_RGB8)
	var k = DB.W / N
	var c0 = Color8(92, 140, 62)
	var c1 = Color8(164, 146, 86)
	var c2 = Color8(78, 70, 94)
	var c3 = Color8(78, 58, 62)
	for j in N:
		for i in N:
			var x = (i + .5) * k
			var y = (j + .5) * k
			var r = w.town_dist(x, y) + U.nz(x, y) * 165
			var col = c0.lerp(c1, U.sstep(1140, 1410, r)).lerp(c2, U.sstep(1890, 2160, r)).lerp(c3, U.sstep(2790, 3060, r))
			var e = maxf(absf(x - DB.CX), absf(y - DB.CY))
			col = col.lerp(Color(.32, .3, .34), U.sstep(DB.W / 2 - 160, DB.W / 2, e))
			if w.road_dist(x, y) < 30:
				col = Color8(176, 146, 98)
			var ti: int = w.town_at(x, y)
			if ti == 0:
				col = Color8(189, 177, 155)
			elif ti >= 1:
				col = Color8(150, 118, 92)
			if absf(x - w.river_x(y)) < w.river_w(y) and not w.near_road(x, y, 50):
				col = Color8(47, 111, 122)
			img.set_pixel(i, j, col)
	for l in w.lakes:
		_disc(img, l.x / k, l.y / k, l.r / k, Color8(47, 111, 122))
	for l in w.lava:
		_disc(img, l.x / k, l.y / k, l.r / k, Color8(255, 106, 31))
	tex = ImageTexture.create_from_image(img)

static func _disc(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	for j in range(int(cy - r) - 1, int(cy + r) + 2):
		for i in range(int(cx - r) - 1, int(cx + r) + 2):
			if i >= 0 and j >= 0 and i < N and j < N and Vector2(i + .5 - cx, j + .5 - cy).length() < r:
				img.set_pixel(i, j, col)

var _rt := 0.0
func _process(dt: float) -> void:
	_rt -= dt
	if visible and (_rt <= 0 or big):
		_rt = .15
		queue_redraw()

# ---------- tam ekran harita ----------
func fit_k() -> float:
	return minf(size.x, size.y) / DB.W

func cur_k() -> float:
	return fit_k() * zoom

func w2s(p: Vector2) -> Vector2:
	return size / 2 + (p - cen) * cur_k()

func s2w(p: Vector2) -> Vector2:
	return cen + (p - size / 2) / cur_k()

## Görünen alan haritanın dışına taşmasın; harita ekrandan küçükse ortada dursun
func clamp_view() -> void:
	zoom = clampf(zoom, 1.0, ZMAX)
	var half: Vector2 = size / 2 / cur_k()
	for i in 2:
		if half[i] * 2 >= DB.W:
			cen[i] = DB.W / 2
		else:
			cen[i] = clampf(cen[i], half[i], DB.W - half[i])

func zoom_at(p: Vector2, f: float) -> void:
	var wp := s2w(p)
	zoom = clampf(zoom * f, 1.0, ZMAX)
	cen = wp - (p - size / 2) / cur_k()
	clamp_view()
	queue_redraw()

func show_all() -> void:
	zoom = 1.0
	cen = Vector2(DB.W / 2, DB.W / 2)
	clamp_view()
	queue_redraw()

func center_me(z := 3.0) -> void:
	if sim != null and sim.P != null:
		zoom = maxf(zoom, z)
		cen = Vector2(sim.P.x, sim.P.y)
		clamp_view()
		queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if not interactive:
		return
	# dokunmadan türetilen fare olaylarını atla (iki kez işlenmesin)
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_touch[e.index] = e.position
			if _touch.size() == 1:
				_moved = 0.0
				_down_t = Time.get_ticks_msec() / 1000.0
			elif _touch.size() == 2:
				var ps: Array = _touch.values()
				_pinch_d = (ps[0] as Vector2).distance_to(ps[1])
				_moved = 99.0
		else:
			_touch.erase(e.index)
			if _touch.is_empty() and _moved < 10.0 and Time.get_ticks_msec() / 1000.0 - _down_t < .45:
				_tap(e.position)
		accept_event()
	elif e is InputEventScreenDrag:
		_touch[e.index] = e.position
		if _touch.size() >= 2:
			var ps: Array = _touch.values()
			var d: float = (ps[0] as Vector2).distance_to(ps[1])
			if _pinch_d > 10 and d > 10:
				zoom_at(((ps[0] as Vector2) + ps[1]) / 2, d / _pinch_d)
			_pinch_d = d
		else:
			_moved += e.relative.length()
			cen -= e.relative / cur_k()
			clamp_view()
			queue_redraw()
		accept_event()
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			zoom_at(e.position, 1.2)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			zoom_at(e.position, 1 / 1.2)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_moved = 0.0
				_down_t = Time.get_ticks_msec() / 1000.0
			elif _moved < 10.0:
				_tap(e.position)
		accept_event()
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_moved += e.relative.length()
		cen -= e.relative / cur_k()
		clamp_view()
		queue_redraw()
		accept_event()

## Dokunulan yer: yakında kamp varsa kamp, yoksa haritadaki nokta
func _tap(p: Vector2) -> void:
	var wp := s2w(p)
	if wp.x < 0 or wp.y < 0 or wp.x > DB.W or wp.y > DB.W:
		return
	var best = null
	var bd := 18.0
	for sl in sim.world.slots_near(wp.x, wp.y, 18.0 / cur_k() + 140):
		var d: float = w2s(Vector2(sl.x, sl.y)).distance_to(p)
		if d < bd:
			bd = d
			best = sl
	if best != null:
		sel = {"k": "camp", "s": best, "x": best.x, "y": best.y}
	else:
		sel = {"k": "pt", "x": wp.x, "y": wp.y}
	queue_redraw()
	tapped.emit(sel)

func _draw() -> void:
	if sim == null or tex == null:
		return
	var sz = size
	var P = sim.P
	if big:
		var s = minf(sz.x, sz.y)
		var o = Vector2((sz.x - s) / 2, 0)
		var k = s / DB.W
		var tp = func(x, y): return o + Vector2(x, y) * k
		if interactive:
			# tam ekran: koyu zemin, haritanın kendisi yakınlaştırılıp kaydırılabilir
			draw_rect(Rect2(Vector2.ZERO, sz), Color("#0d0a12"))
			k = cur_k()
			o = w2s(Vector2.ZERO)
			tp = func(x, y): return o + Vector2(x, y) * k
			draw_texture_rect(tex, Rect2(o, Vector2(DB.W, DB.W) * k), false)
			draw_rect(Rect2(o, Vector2(DB.W, DB.W) * k), Color("#d9b45a"), false, 2.0)
		else:
			draw_texture_rect(tex, Rect2(o, Vector2(s, s)), false)
		for tw in sim.world.towns:
			draw_arc(tp.call(tw.x, tw.y), tw.r * k, 0, TAU, 32, DB.town_col(tw), 2)
		var labs: Array = sim.world.tier_labels()
		for e in labs:
			_txt(tp.call(e[0], e[1]), DB.TIER_NAMES[e[2]] + " " + str(DB.TIER_LV[e[2]][0]) + "-" + str(DB.TIER_LV[e[2]][1]), Color(DB.TIER_COL[e[2]]), 13)
		for tw in sim.world.towns:
			_txt(tp.call(tw.x, tw.y) + Vector2(0, 5), tw.name, DB.town_col(tw).lightened(.3), 13)
		# 8.0 yer adları: Kanlı Geçit cephesi, madenler, dere
		for mk in sim.world.marks:
			var big: bool = mk.get("big", false)
			_txt(tp.call(mk.x, mk.y), String(mk.n), Color("#ff8a6a") if big else Color("#ead9b0"), 16 if big else 12)
		# 7.8 yaratık kampları: rengi zorluğu; yakındakilerin seviyesi yazılı
		var plv: int = int(P.lv) if P != null else 1
		var near_k: Array = sim.world.slots_near(P.x, P.y, 1500) if P != null else []
		for sl in sim.world.slots:
			var sp: Vector2 = tp.call(sl.x, sl.y)
			draw_arc(sp, 2.6, 0, TAU, 10, Color(DB.camp_col(int(sl.lv), plv), .85), 1.2, true)
		if interactive and zoom >= 2.0:
			# yakınlaşınca ekrandaki kampların adı yazar (seviyesi dokununca alttaki kartta).
			# Adlar üst üste binmesin: önce seçili kamp, sonra ekran ortasına yakın olanlar; sığmayan o yakınlıkta gizlenir.
			var fs: int = 10 if zoom < 3.5 else 12
			var vis := []
			for sl in sim.world.slots:
				var lp: Vector2 = tp.call(sl.x, sl.y)
				if lp.x < -80 or lp.y < -20 or lp.x > sz.x + 80 or lp.y > sz.y + 20:
					continue
				draw_arc(lp, maxf(4.0, float(sl.r) * k), 0, TAU, 18, Color(DB.camp_col(int(sl.lv), plv), .8), 1.6, true)
				var pri: float = lp.distance_to(sz / 2)
				if sel != null and sel.get("k") == "camp" and is_same(sel.s, sl):
					pri = -1.0
				vis.append([pri, sl, lp])
			vis.sort_custom(func(a, b): return a[0] < b[0])
			var taken: Array = _fixed_rects(tp, labs)
			for v in vis:
				var nm: String = DB.camp_name(v[1])
				var r := _lab_rect(v[2] + Vector2(0, -7), nm, fs)
				if _hits(taken, r):
					continue
				taken.append(r)
				_txt(v[2] + Vector2(0, -7), nm, DB.camp_col(int(v[1].lv), plv), fs)
		elif not interactive:
			var taken2: Array = []
			for sl in near_k.slice(0, 5):
				var nm2: String = DB.camp_name(sl)
				var p2: Vector2 = tp.call(sl.x, sl.y) + Vector2(0, -6)
				var r2 := _lab_rect(p2, nm2, 9)
				if _hits(taken2, r2):
					continue
				taken2.append(r2)
				_txt(p2, nm2, DB.camp_col(int(sl.lv), plv), 9)
		# seçili yer
		if interactive and sel != null:
			var spp: Vector2 = tp.call(sel.x, sel.y)
			var pul2: float = .5 + .5 * sin(sim.t * 5.0)
			draw_arc(spp, 10 + 4 * pul2, 0, TAU, 24, Color("#7dffb0"), 2.5, true)
			draw_line(spp + Vector2(0, -22), spp + Vector2(0, -8), Color("#7dffb0"), 2.5)
		for mo in sim.mobs:
			if mo.dead or mo.hp <= 0 or mo.boss:
				continue
			draw_circle(tp.call(mo.x, mo.y), 2.0, Color("#ff5a4a") if mo.type != "asker" else Color("#ffb35c"))
		_marks(tp, 6.0)
		if P != null:
			var pp: Vector2 = tp.call(P.x, P.y)
			var pul: float = .5 + .5 * sin(sim.t * 4.0)
			draw_arc(pp, 14 + 6 * pul, 0, TAU, 32, Color(1, 1, 1, .7 - .5 * pul), 2, true)
			draw_circle(pp, 12, Color(0, 0, 0, .35))
			_arrow(pp, P.face, 11)
			var lbl := Rect2(pp + Vector2(-20, -36), Vector2(40, 18))
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, 1, 1, .92)
			sb.set_corner_radius_all(9)
			draw_style_box(sb, lbl)
			draw_string(font, lbl.position + Vector2(9, 14), "Sen", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#1a1024"))
		return
	# küçük harita: oyuncu merkezli daire
	var R = minf(sz.x, sz.y) / 2
	var c = sz / 2
	var view = 1150.0
	var cx: float = sim.cam.x if P == null else P.x
	var cy: float = sim.cam.y if P == null else P.y
	if sim.dg != null:
		draw_circle(c, R, Color("#1a1424"))
		_txt(c + Vector2(0, 5), "Arena" if sim.dg.get("arena", false) else "Kule", Color("#d6a6ff"), 14)
		draw_arc(c, R, 0, TAU, 48, Color(1, 1, 1, .5), 2, true)
		return
	var k = (2 * R) / view
	var src = Rect2((cx - view / 2) / DB.W * N, (cy - view / 2) / DB.W * N, view / DB.W * N, view / DB.W * N)
	# çerçeve: koyu dış halka, bronz kuşak, altın iç çizgi
	draw_circle(c + Vector2(0, 2), R + 5, Color(0, 0, 0, .35))
	draw_circle(c, R + 5, Color("#16101e"))
	# dairesel kırpma: üçgen yelpazesi ile doku çiz
	var pts = PackedVector2Array()
	var uvs = PackedVector2Array()
	for i in 40:
		var a = i * TAU / 40
		var d = Vector2(cos(a), sin(a))
		pts.append(c + d * R)
		uvs.append((src.position + src.size / 2 + d * src.size / 2) / N)
	draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)
	var tp = func(x, y): return c + Vector2(x - cx, y - cy) * k
	# yakındaki kamplar: zorluk renginde ince halka
	for sl in sim.world.slots_near(cx, cy, view * .75):
		var cp: Vector2 = tp.call(sl.x, sl.y)
		if cp.distance_to(c) < R - 6:
			draw_arc(cp, maxf(4.0, float(sl.r) * k), 0, TAU, 16, Color(DB.camp_col(int(sl.lv), int(P.lv) if P != null else 1), .7), 1.4, true)
	# yakındaki canavarlar kırmızı nokta
	for mo in sim.mobs:
		if mo.dead or mo.hp <= 0 or mo.boss:
			continue
		var mp: Vector2 = tp.call(mo.x, mo.y)
		if mp.distance_to(c) < R - 3:
			draw_circle(mp, 2.2, Color("#ff5a4a") if not mo.get("raid", false) and mo.type != "asker" else Color("#ffb35c"))
	for tw in sim.world.towns:
		var twp: Vector2 = tp.call(tw.x, tw.y)
		if twp.distance_to(c) < R - 10:
			_txt(twp + Vector2(0, 4), tw.name, DB.town_col(tw).lightened(.35), 11)
	_marks(tp, 4.0, c, R)
	# kenar gölgesi
	for i in 4:
		draw_arc(c, R - 1.5 - i * 2, 0, TAU, 56, Color(0, 0, 0, .16 - i * .035), 2.2, true)
	if P != null:
		draw_circle(c, 9, Color(1, 1, 1, .1 + .06 * sin(sim.t * 3.0)))
		_arrow(c, P.face, 7)
	draw_arc(c, R + 3, 0, TAU, 64, Color("#7a5a32"), 4, true)
	draw_arc(c, R + 1, 0, TAU, 64, Color("#f2c94c", .75), 1.2, true)
	draw_arc(c, R + 5, 0, TAU, 64, Color(0, 0, 0, .6), 1, true)
	for i in 8:
		var a := i * TAU / 8 - PI / 2
		var l: float = 5.0 if i % 2 == 0 else 3.0
		draw_line(c + Vector2(cos(a), sin(a)) * (R + 1), c + Vector2(cos(a), sin(a)) * (R + 1 + l), Color("#f2c94c", .9), 1.5, true)
	# kuzey rozeti
	var kp: Vector2 = c + Vector2(0, -R - 3)
	draw_circle(kp, 8, Color("#16101e"))
	draw_arc(kp, 8, 0, TAU, 20, Color("#f2c94c"), 1.5, true)
	_txt(kp + Vector2(0, 4), "K", Color("#ffe9a8"), 11)

func _marks(tp: Callable, s: float, clip_c := Vector2.ZERO, clip_r := 0.0) -> void:
	var ok := func(p: Vector2): return clip_r == 0.0 or p.distance_to(clip_c) < clip_r - 3
	# yapay zekâ oyuncular: kendi ırkın mavi, öteki ırk kırmızı
	if sim != null and sim.dg == null:
		for b in sim.bots:
			var bp: Vector2 = tp.call(b.x, b.y)
			if ok.call(bp):
				draw_circle(bp, s * .55 + .5, Color("#8fd0ff") if int(b.race) == int(sim.P.race) else Color("#ff8a7a"))
	# dünya boss'u: yanıp sönen taç
	if sim != null and (String(sim.wb.st) == "warn" or String(sim.wb.st) == "live"):
		var wp: Vector2 = tp.call(sim.wb.x, sim.wb.y)
		if clip_r > 0.0 and wp.distance_to(clip_c) > clip_r - 7:
			wp = clip_c + (wp - clip_c).normalized() * (clip_r - 7)
		var pul: float = .5 + .5 * sin(sim.t * 6.0)
		var r0: float = s * 1.6 + 2
		draw_circle(wp, r0 + 3 * pul, Color(1, .6, .2, .35))
		var cr := PackedVector2Array([wp + Vector2(-r0, r0 * .6), wp + Vector2(-r0, -r0 * .4), wp + Vector2(-r0 * .5, r0 * .1), wp + Vector2(0, -r0 * .7),
			wp + Vector2(r0 * .5, r0 * .1), wp + Vector2(r0, -r0 * .4), wp + Vector2(r0, r0 * .6)])
		draw_colored_polygon(cr, Color("#ffd34d"))
		draw_polyline(cr + PackedVector2Array([cr[0]]), Color(0, 0, 0, .8), 1.2)
	if net != null:
		for o in net.others.values():
			if o.dg:
				continue
			var p: Vector2 = tp.call(o.x, o.y)
			if ok.call(p):
				draw_circle(p, s * .8 + 1, Color(DB.BANNERS[o.ban].col))
				draw_arc(p, s * .8 + 1, 0, TAU, 12, Color.WHITE, 1.0)
	for o in sim.ong:
		var p: Vector2 = tp.call(o.x, o.y)
		if ok.call(p):
			var oc := Color(DB.RACES[int(o.own)].col)
			draw_rect(Rect2(p - Vector2(s, s) * .9, Vector2(s, s) * 1.8), oc)
			draw_rect(Rect2(p - Vector2(s, s) * .9, Vector2(s, s) * 1.8), Color.WHITE if o.raid != null and fmod(sim.t, .6) < .3 else Color(0, 0, 0, .7), false, 1.0)
			if clip_r == 0.0:
				_txt(p + Vector2(0, -9), o.name, oc.lightened(.25), 11)
	for st in sim.stones:
		var p: Vector2 = tp.call(st.x, st.y)
		if ok.call(p):
			draw_circle(p, s, Color("#d6a6ff"))
	for c in sim.chests:
		var p: Vector2 = tp.call(c.x, c.y)
		if ok.call(p):
			draw_circle(p, s, Color("#f2c94c"))
	if sim.war != null:
		var p: Vector2 = tp.call(sim.world.warp.x, sim.world.warp.y)
		if ok.call(p):
			draw_circle(p, s + 1, Color("#ffb35c"))
	if sim.boss != null:
		var p: Vector2 = tp.call(sim.boss.x, sim.boss.y)
		if ok.call(p):
			draw_circle(p, s + 2, Color("#ff3b2f"))
			draw_arc(p, s + 2, 0, TAU, 16, Color.WHITE, 1.5)
	for an in sim.world.anit:
		var ap: Vector2 = tp.call(an.x, an.y)
		if ok.call(ap):
			var r0: float = s * .9 + 1.5
			var dm := PackedVector2Array([ap + Vector2(0, -r0 * 1.3), ap + Vector2(r0, 0), ap + Vector2(0, r0 * 1.3), ap + Vector2(-r0, 0)])
			draw_colored_polygon(dm, Color("#7dd3ff"))
			draw_polyline(dm + PackedVector2Array([dm[0]]), Color(0, 0, 0, .8), 1.0)
			if clip_r == 0.0 and int(an.race) == int(sim.P.race):
				_txt(ap + Vector2(0, -10), "Anıt", Color("#9fe0ff"), 11)
	for n in sim.world.npcs:
		if n.get("amb", false) or n.id == "kule":
			continue
		var np: Vector2 = tp.call(n.x, n.y)
		if ok.call(np):
			draw_circle(np, s * .7 + .5, Color("#ffe08a"))
			draw_arc(np, s * .7 + .5, 0, TAU, 10, Color(0, 0, 0, .7), 1.0)
	if clip_r == 0.0:
		for n in sim.world.npcs:
			if n.id == "kule":
				var p: Vector2 = tp.call(n.x, n.y)
				draw_circle(p, s, Color("#b48cff"))
				_txt(p + Vector2(0, -8), "Kule", Color("#d6a6ff"), 12)
		var w: Vector2 = tp.call(sim.world.warp.x, sim.world.warp.y)
		_txt(w + Vector2(0, -8), "Savaş Meydanı", Color("#ffb35c"), 12)

func _arrow(p: Vector2, a: float, s: float) -> void:
	var pts = PackedVector2Array([p + Vector2(s, 0).rotated(a), p + Vector2(-s * .7, -s * .7).rotated(a), p + Vector2(-s * .7, s * .7).rotated(a)])
	draw_colored_polygon(pts, Color.WHITE)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color.BLACK, 1.5)

## Yazının kapladığı alan (biraz paylı): adlar çakışmasın diye
func _lab_rect(p: Vector2, s: String, size: int) -> Rect2:
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return Rect2(p.x - w / 2 - 3, p.y - size - 2, w + 6, size + 6)

func _hits(rs: Array, r: Rect2) -> bool:
	for o in rs:
		if o.intersects(r):
			return true
	return false

## Bölge ve köy adlarının yeri: kamp adları bunların üstüne yazılmaz
func _fixed_rects(tp: Callable, labs: Array) -> Array:
	var out := []
	for e in labs:
		out.append(_lab_rect(tp.call(e[0], e[1]), DB.TIER_NAMES[e[2]] + " " + str(DB.TIER_LV[e[2]][0]) + "-" + str(DB.TIER_LV[e[2]][1]), 13))
	for tw in sim.world.towns:
		out.append(_lab_rect(tp.call(tw.x, tw.y) + Vector2(0, 5), tw.name, 13))
	for mk in sim.world.marks:
		out.append(_lab_rect(tp.call(mk.x, mk.y), String(mk.n), 16 if mk.get("big", false) else 12))
	return out

func _txt(p: Vector2, s: String, col: Color, size: int) -> void:
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string_outline(font, p - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, .8))
	draw_string(font, p - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
