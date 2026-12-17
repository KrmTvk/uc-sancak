extends Control
## Bölgeye göre hava ve ortam (7.7): yağmur ve şimşek, toz fırtınası, kül, kıvılcım, kar ve tipi;
## gündüz kelebekler, gece ateş böcekleri. Yalnız görünüştür, oyunu etkilemez.
## Dünya ile kayar (kamera oynayınca tanecikler de yerinde kalır), HUD'un altında çizilir.

var sim: Sim
var view: GameView
var on := true
var low := false
var kind := ""            # şu anki hava: rain, dust, ash, ember, snow, blizzard ya da ""
var wname := ""           # bölge şeridinde yazan ad
var amt := 0.0            # 0..1 geçiş
var _want := ""
var _want_name := ""
var parts: Array = []     # [x, y, vx, vy, boy, faz]
var bugs: Array = []      # kelebek / ateş böceği
var _o := Vector2.ZERO
var _has_o := false
var _flash := 0.0
var _bolt_t := 9.0
var _t := 0.0
var force := []           # sınama için: ["rain", "Yağmur"]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

## Bu bölgede şu an hangi hava var: 7 dakikalık döngülerle değişir (herkeste aynı saat aynı hava)
func pick() -> Array:
	if not force.is_empty():
		return force
	if sim == null or sim.P == null or not sim.started or sim.dg != null:
		return ["", ""]
	var z: int = int(sim.P.zone)
	if z < 0:
		z = 0
	var cyc := int(Time.get_unix_time_from_system() / 420.0)
	var r := float(hash(cyc * 131 + z * 7) % 1000) / 1000.0
	var acc := 0.0
	for w in DB.WEATHER[clampi(z, 0, DB.WEATHER.size() - 1)]:
		acc += float(w[2])
		if r < acc:
			return [String(w[1]), String(w[0])]
	return ["", ""]

func _count(k: String) -> int:
	var n: int = {"rain": 150, "snow": 110, "blizzard": 230, "ash": 70, "ember": 55, "dust": 130}.get(k, 0)
	return int(n * (.45 if low else 1.0))

func _spawn(k: String, s: Vector2, anywhere: bool) -> Array:
	var x := randf() * s.x
	var y := randf() * s.y if anywhere else -20.0
	match k:
		"rain":
			return [x + randf() * 80, y, -120.0, randf_range(820, 980), randf_range(16, 28), 0.0]
		"snow":
			return [x, y, randf_range(-15, 15), randf_range(35, 80), randf_range(1.4, 3.0), randf() * TAU]
		"blizzard":
			return [x + randf() * 200, y, randf_range(-260, -180), randf_range(160, 240), randf_range(1.2, 2.6), randf() * TAU]
		"ash":
			return [x, y, randf_range(-12, 12), randf_range(18, 42), randf_range(1.2, 2.4), randf() * TAU]
		"ember":
			return [x, s.y + 10 if not anywhere else randf() * s.y, randf_range(-14, 14), -randf_range(28, 70), randf_range(1.3, 2.8), randf() * TAU]
		"dust":
			return [s.x + 20 if not anywhere else randf() * s.x, randf() * s.y, -randf_range(420, 620), randf_range(-20, 30), randf_range(18, 46), 0.0]
	return [x, y, 0.0, 0.0, 1.0, 0.0]

func _process(dt: float) -> void:
	_t += dt
	var s: Vector2 = get_viewport_rect().size
	var w: Array = pick() if on else ["", ""]
	_want = w[0]
	_want_name = w[1]
	# geçiş: eski hava söner, yenisi doğar
	if _want != kind:
		amt = maxf(0.0, amt - dt / 3.0)
		if amt <= 0.0:
			kind = _want
			wname = _want_name
			parts.clear()
	else:
		amt = minf(1.0, amt + dt / 4.0)
	visible = on and sim != null and sim.started
	if not visible:
		return
	# kamera kayınca tanecikler dünyada yerinde kalsın
	var o: Vector2 = view.screen(Vector2.ZERO) if view != null else Vector2.ZERO
	var d := Vector2.ZERO
	if _has_o:
		d = o - _o
		if d.length() > 300:
			d = Vector2.ZERO
	_o = o
	_has_o = true
	var want_n: int = int(_count(kind) * amt)
	var scatter: bool = amt < .35
	while parts.size() < want_n:
		parts.append(_spawn(kind, s, scatter))
	while parts.size() > want_n:
		parts.pop_back()
	for p in parts:
		p[0] += p[2] * dt + d.x
		p[1] += p[3] * dt + d.y
		p[5] += dt * 2.0
		if kind in ["snow", "ash"]:
			p[0] += sin(p[5]) * 18.0 * dt
		var out: bool = p[1] > s.y + 30 or p[0] < -60 or p[0] > s.x + 260 or p[1] < -60
		if kind == "ember":
			out = p[1] < -20 or p[0] < -40 or p[0] > s.x + 40
		if kind == "dust":
			out = p[0] < -80
		if out:
			var np := _spawn(kind, s, false)
			for i in 6:
				p[i] = np[i]
	# şimşek
	if kind == "rain" and amt > .8:
		_bolt_t -= dt
		if _bolt_t <= 0:
			_bolt_t = randf_range(9, 22)
			_flash = .38
	_flash = maxf(0.0, _flash - dt * 1.6)
	# kelebek (gündüz) ve ateş böceği (gece): yeşil yerlerde, köylerde
	var green: bool = sim.P != null and int(sim.P.zone) <= 0 and sim.dg == null
	var night: bool = sim.is_night()
	var want_b: int = 0 if not green or kind == "rain" else ((22 if not low else 10) if night else (7 if not low else 4))
	while bugs.size() < want_b:
		bugs.append({"p": Vector2(randf() * s.x, randf() * s.y * .8 + s.y * .1), "v": Vector2.from_angle(randf() * TAU) * 20, "f": randf() * TAU,
			"c": Color.from_hsv(randf(), .55, 1.0) if not night else Color("#dfff7a"), "n": night})
	while bugs.size() > want_b:
		bugs.pop_back()
	for bg in bugs:
		if bool(bg.n) != night:
			bg.n = night
			bg.c = Color.from_hsv(randf(), .55, 1.0) if not night else Color("#dfff7a")
		bg.f += dt * (9.0 if not night else 2.0)
		bg.v = (bg.v + Vector2(randf_range(-40, 40), randf_range(-40, 40)) * dt).limit_length(34 if not night else 16)
		bg.p += bg.v * dt + d
		bg.p.x = fposmod(bg.p.x, s.x)
		bg.p.y = fposmod(bg.p.y, s.y)
	queue_redraw()

func _draw() -> void:
	var s: Vector2 = get_viewport_rect().size
	# renk perdesi
	var tint: Color = {"rain": Color(.05, .08, .14, .2), "dust": Color(.62, .48, .26, .2), "ash": Color(.35, .33, .32, .1),
		"ember": Color(.6, .2, .05, .07), "snow": Color(.9, .95, 1.0, .06), "blizzard": Color(.92, .96, 1.0, .22)}.get(kind, Color(0, 0, 0, 0))
	if tint.a > 0:
		draw_rect(Rect2(Vector2.ZERO, s), Color(tint, tint.a * amt))
	match kind:
		"rain":
			for p in parts:
				var a := Vector2(p[0], p[1])
				draw_line(a, a - Vector2(p[2], p[3]).normalized() * float(p[4]), Color(.78, .87, 1.0, .58), 1.5)
		"snow", "blizzard":
			for p in parts:
				draw_circle(Vector2(p[0], p[1]), float(p[4]), Color(1, 1, 1, .85))
		"ash":
			for p in parts:
				var c := Color(.55, .52, .5, .75) if int(p[4] * 10) % 2 == 0 else Color(.25, .23, .22, .7)
				draw_rect(Rect2(p[0], p[1], p[4] * 1.4, p[4]), c)
		"ember":
			for p in parts:
				var fl: float = .6 + .4 * sin(p[5] * 3.0)
				draw_circle(Vector2(p[0], p[1]), float(p[4]) * 2.6, Color(1, .45, .1, .12 * fl))
				draw_circle(Vector2(p[0], p[1]), float(p[4]), Color(1, .75, .3, .9 * fl))
		"dust":
			for p in parts:
				var a2 := Vector2(p[0], p[1])
				draw_line(a2, a2 + Vector2(float(p[4]), 0), Color(.85, .7, .45, .35), 2.0)
	for bg in bugs:
		if bg.n:
			var gl: float = .5 + .5 * sin(bg.f)
			draw_circle(bg.p, 6.0, Color(bg.c, .14 * gl))
			draw_circle(bg.p, 1.8, Color(bg.c, .55 + .45 * gl))
		else:
			var wv: float = absf(sin(bg.f))
			var c2: Color = bg.c
			draw_colored_polygon(PackedVector2Array([bg.p, bg.p + Vector2(-7, -6 * wv - 1), bg.p + Vector2(-6, 3)]), c2)
			draw_colored_polygon(PackedVector2Array([bg.p, bg.p + Vector2(7, -6 * wv - 1), bg.p + Vector2(6, 3)]), c2.darkened(.15))
			draw_line(bg.p + Vector2(0, -3), bg.p + Vector2(0, 3), Color(.15, .1, .1, .85), 1.2)
	if _flash > 0:
		draw_rect(Rect2(Vector2.ZERO, s), Color(.9, .95, 1.0, _flash * amt))
