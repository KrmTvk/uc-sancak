class_name Actor
extends Node2D
## Atlas tabanlı canlandırılmış karakter: 4 yön (kuzey, batı, güney, doğu),
## yürüme, tek seferlik saldırı ve ölüm. Ayak noktası düğümün konumudur.

var sheet: Dictionary
var spr: Sprite2D
var mat: ShaderMaterial
var once := ""
var once_t := 0.0
var once_dur := .4
var hold := false
var fr := 0.0
var dir := 2
var sc := 1.0
var shadow_r := 13.0
var lift := 0.0          # çizimi yukarı kaldır (uçan ejder, binek üstü)
var stand := "walk"      # duruş animasyonu (binekte "sit")
var wolf := false
var height := 52.0

func setup(name: String, scale_ := 1.0) -> Actor:
	sheet = Sheets.chars[name]
	wolf = name == "wolf"
	spr = Sprite2D.new()
	spr.texture = sheet.tex
	spr.region_enabled = true
	spr.centered = false
	mat = ShaderMaterial.new()
	mat.shader = Sheets.char_shader
	spr.material = mat
	add_child(spr)
	sc = scale_
	spr.scale = Vector2(sc, sc)
	shadow_r = (17.0 if wolf else 12.0) * sc
	height = float(sheet.anims.walk.h) * sc * (.8 if wolf else 1.0)
	_show("walk", 0)
	queue_redraw()
	return self

func _draw() -> void:
	draw_set_transform(Vector2(0, 1), 0, Vector2(1, .42))
	draw_circle(Vector2.ZERO, shadow_r, Color(0, 0, 0, .28))
	draw_circle(Vector2.ZERO, shadow_r * .65, Color(0, 0, 0, .14))

func has_anim(an: String) -> bool:
	return sheet.anims.has(an)

func face(a: float) -> void:
	var c := cos(a)
	var s := sin(a)
	if absf(c) > absf(s) * 1.08:
		dir = 3 if c > 0 else 1
	else:
		dir = 2 if s > 0 else 0

func play_once(an: String, dur := .4, hold_last := false) -> void:
	if not sheet.anims.has(an):
		return
	once = an
	once_t = 0.0
	once_dur = dur
	hold = hold_last

func busy() -> bool:
	return once != ""

func step(dt: float, moving: bool, speed := 1.0) -> void:
	if once != "":
		once_t += dt
		var a: Dictionary = sheet.anims[once]
		var n: int = a.n
		var k := once_t / once_dur
		if k >= 1.0 and not hold:
			once = ""
		else:
			_show(once, mini(n - 1, int(k * n)))
			return
	if moving:
		fr += dt * 10.0 * speed
		if wolf:
			var base := 5 if speed > 1.15 else 0
			_show("walk", base + int(fr) % 5)
		elif stand == "walk":
			_show("walk", 1 + int(fr) % 8)
		else:
			_show(stand, 0)
	else:
		fr = 0.0
		_show(stand, 0)

func _show(an: String, idx: int) -> void:
	var a: Dictionary = sheet.anims[an]
	var row: int = dir if int(a.rows) == 4 else 0
	spr.region_rect = Rect2(a.x + idx * a.w, a.y + row * a.h, a.w, a.h)
	spr.offset = Vector2(-a.ax, -a.ay - lift / sc)
