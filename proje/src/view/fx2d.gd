class_name Fx2D
extends RefCounted
## 2D efektler: parçacıklar, yerde halkalar, kılıç savuruşları, patlamalar.
## İki tuvale çizer: "under" (karakterlerin altında, yerde) ve "over" (üstünde, havada).

const MAXP := 360

var under: Node2D
var over: Node2D
var parts: Array = []      # {x, y, z, vx, vy, vz, life, age, col, sz}
var effects: Array = []    # {kind, x, y, R, col, life, age, a, arc, inner, layer}
var low := false

func setup(u: Node2D, o: Node2D) -> void:
	under = u
	over = o

func _p(x: float, y: float, z: float, vx: float, vy: float, vz: float, life: float, col: Color, sz: float) -> void:
	if parts.size() >= MAXP:
		parts.pop_front()
	parts.append({"x": x, "y": y, "z": z, "vx": vx, "vy": vy, "vz": vz, "life": life, "age": 0.0, "col": col, "sz": sz})

func burst(d: Dictionary) -> void:
	var n: int = d.n
	if low:
		n = maxi(1, n / 3)
	var col := Color(d.c)
	for i in n:
		var a := randf() * TAU
		var v: float = randf_range(.3, 1.0) * d.sp
		_p(d.x, d.y, randf_range(6, 34), cos(a) * v, sin(a) * v * .8, randf_range(40, 170), randf_range(.35, .8), col, randf_range(.6, 1.3) * d.sz * .9)

func _fx(kind: String, x: float, y: float, R: float, col: Color, life: float, o := {}) -> void:
	var e := {"kind": kind, "x": x, "y": y, "R": R, "col": col, "life": life, "age": 0.0,
		"a": o.get("a", 0.0), "arc": o.get("arc", TAU), "inner": o.get("inner", .8), "layer": o.get("layer", "under")}
	effects.append(e)

## Mantıktan gelen efekt olayı.
func spawn(d: Dictionary) -> void:
	var x: float = d.x
	var y: float = d.y
	var life: float = d.get("life", .35)
	match d.type:
		"ring":
			_fx("grow", x, y, d.get("R", 100), Color(d.get("col", "#c07bff")), life)
		"slash":
			var big: bool = d.get("big", false)
			_fx("slash", x, y - 22, d.get("R", 80) + 6, Color("#fff6e0") if not big else Color("#ffe9b8"), life, {"a": d.a, "arc": 3.2 if big else 2.4, "layer": "over"})
			if big:
				_fx("grow", x, y, d.get("R", 80) + 30, Color("#ffb35c"), life, {"inner": .82})
		"spark":
			var col := Color(d.get("col", "#fff4e0"))
			for i in (3 if low else 7):
				var a := randf() * TAU
				var v := randf_range(120, 300)
				_p(x, y, 26, cos(a) * v, sin(a) * v, randf_range(30, 160), randf_range(.12, .25), col, randf_range(1.2, 2.2))
			_fx("star", x, y - 26, d.get("R", 26), col, life, {"layer": "over"})
		"shock":
			_fx("disk", x, y, d.get("R", 120), Color("#3a2a1a"), life)
			_fx("grow", x, y, d.get("R", 120) * 1.15, Color("#ffd8a0"), life, {"inner": .82})
			burst({"x": x, "y": y, "c": "#b89a70", "n": 18, "sp": 260, "sz": 3})
		"spin":
			_fx("spin", x, y - 20, d.get("R", 140), Color("#fff2d6"), life, {"layer": "over"})
			_fx("grow", x, y, d.get("R", 140) * 1.1, Color("#b89a70"), life * 1.2, {"inner": .86})
			burst({"x": x, "y": y, "c": "#d8c8a8", "n": 24, "sp": 320, "sz": 2.5})
		"ice":
			_fx("disk", x, y, d.get("R", 170), Color("#9fe0ff"), life)
			_fx("grow", x, y, d.get("R", 170), Color("#e8f8ff"), life, {"inner": .9})
			for i in 3:
				burst({"x": x, "y": y, "c": "#d8f4ff", "n": 10, "sp": 260, "sz": 2.5})
		"boom":
			_fx("disk", x, y, d.get("R", 95), Color(d.get("col", "#ff9a3d")), life)
			_fx("grow", x, y, d.get("R", 95) * 1.1, Color("#ffd36a"), life, {"inner": .85})
			_fx("flare", x, y - 20, d.get("R", 95) * .7, Color(d.get("col", "#ff9a3d")), life * .7, {"layer": "over"})
			burst({"x": x, "y": y, "c": d.get("col", "#ff9a3d"), "n": 16, "sp": 240, "sz": 3})
			burst({"x": x, "y": y, "c": "#ffe08a", "n": 10, "sp": 140, "sz": 2})
		"rain":
			_fx("rain", x, y, d.get("R", 125), Color("#bdf5d9"), life, {"inner": .9})
		"lvl":
			_fx("beam", x, y, 40, Color("#f2c94c"), life, {"layer": "over"})
			_fx("grow", x, y, 120, Color("#f2c94c"), life)

func process(dt: float) -> void:
	var keep := []
	for p in parts:
		p.age += dt
		if p.age >= p.life:
			continue
		p.vz -= 520 * dt
		p.vx *= pow(.06, dt)
		p.vy *= pow(.06, dt)
		p.x += p.vx * dt
		p.y += p.vy * dt
		p.z += p.vz * dt
		if p.z < 0:
			p.z = 0
			p.vz = 0
		keep.append(p)
	parts = keep
	var ek := []
	for e in effects:
		e.age += dt
		if e.age >= e.life:
			continue
		if e.kind == "rain" and randf() < (.35 if low else .8):
			var a := randf() * TAU
			var r: float = sqrt(randf()) * e.R
			_p(e.x + cos(a) * r, e.y + sin(a) * r, 120, 0, 0, -900, .16, Color("#e8f6ff"), 1.4)
		ek.append(e)
	effects = ek

func draw_under() -> void:
	var ci := under
	for e in effects:
		if e.layer != "under":
			continue
		var f: float = e.age / e.life
		var col: Color = e.col
		match e.kind:
			"grow", "rain":
				var r: float = e.R * (.5 + .5 * f) if e.kind == "grow" else e.R
				col.a = (1.0 - f) * .9
				var w: float = maxf(2.0, e.R * (1.0 - e.inner) * .5)
				ci.draw_arc(Vector2(e.x, e.y), r, 0, TAU, 56, col, w, false)
			"disk":
				col.a = (1.0 - f) * .38
				ci.draw_circle(Vector2(e.x, e.y), e.R * (.75 + .25 * f), col)
				col.a = (1.0 - f) * .7
				ci.draw_arc(Vector2(e.x, e.y), e.R * (.75 + .25 * f), 0, TAU, 56, col, 3, false)

func draw_over() -> void:
	var ci := over
	for e in effects:
		if e.layer != "over":
			continue
		var f: float = e.age / e.life
		var col: Color = e.col
		var c := Vector2(e.x, e.y)
		match e.kind:
			"slash":
				# önde parlak, arkada sönen kılıç izi
				var span: float = e.arc
				var a0: float = e.a - span / 2
				var prog := minf(1.0, f * 2.2)
				var segs := 14
				for i in segs:
					var u0 := float(i) / segs
					if u0 > prog:
						break
					var u1 := float(i + 1) / segs
					var al := (1.0 - f) * (.25 + .75 * u0)
					var cc := col
					cc.a = al
					ci.draw_arc(c, e.R * (.78 + .12 * u0), a0 + span * u0, a0 + span * u1, 4, cc, 5.0 + 9.0 * u0, false)
			"spin":
				for k in 3:
					var a: float = f * 14.0 + k * TAU / 3
					col.a = (1.0 - f) * .8
					ci.draw_arc(c, e.R * (.7 + .1 * k), a, a + 1.6, 12, col, 7, false)
			"star":
				col.a = 1.0 - f
				var r: float = e.R * (.4 + .6 * f)
				for k in 4:
					var a := k * PI / 4 + .3
					ci.draw_line(c - Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a), sin(a)) * r, col, 2.0)
			"flare":
				col.a = (1.0 - f) * .55
				ci.draw_circle(c, e.R * (.5 + .5 * f), col)
			"beam":
				for k in 6:
					var w: float = (40.0 - k * 6) * (1.0 + f)
					col.a = (1.0 - f) * .12
					ci.draw_rect(Rect2(e.x - w / 2, e.y - 260, w, 260), col)
	for p in parts:
		var a: float = 1.0 - p.age / p.life * .7
		var col: Color = p.col
		col.a = a
		var s: float = p.sz * (1.0 - p.age / p.life * .5)
		ci.draw_rect(Rect2(p.x - s, p.y - p.z - s, s * 2, s * 2), col)
