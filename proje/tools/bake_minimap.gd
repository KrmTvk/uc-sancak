extends SceneTree
## Ayrıntılı haritayı önceden çizer: assets/2d/minimap.png (520x520, 10 dünya pikseli = 1 harita pikseli)
const N := 780

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var w := World.new()
	var k := DB.W / N
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var tc := [Color8(86, 140, 62), Color8(168, 148, 88), Color8(104, 96, 116), Color8(88, 62, 60)]
	for j in N:
		for i in N:
			var x := (i + .5) * k
			var y := (j + .5) * k
			var r: float = w.town_dist(x, y) + U.nz(x, y) * 165
			var col: Color = tc[0].lerp(tc[1], U.sstep(1140, 1410, r)).lerp(tc[2], U.sstep(1890, 2160, r)).lerp(tc[3], U.sstep(2790, 3060, r)).lerp(Color8(178, 204, 226), U.sstep(3540, 3660, r))
			# hafif doku ve tepe gölgesi
			var h0: float = w.h_at(x, y)
			var hs: float = clampf((h0 - w.h_at(x + 14, y + 14)) * .02, -.05, .05)
			col = col.lightened(hs) if hs > 0 else col.darkened(-hs)
			col = col.darkened(.05 * U.nz(x * 3.1, y * 3.1))
			var ti: int = w.town_at(x, y)
			if ti == 0:
				col = Color8(132, 172, 96) if U.nz(x * 2, y * 2) > .3 else Color8(120, 162, 86)
				if absf(x - DB.AX) <= 300 and absf(y - DB.AY + 16) <= 256:
					col = Color8(196, 186, 168) if (int(x / 30) + int(y / 30)) % 2 == 0 else Color8(184, 174, 156)
			elif ti == 1:
				col = Color8(150, 128, 92)
			elif ti == 2:
				col = Color8(160, 140, 104) if U.hyp(x - w.towns[2].x, y - w.towns[2].y) < 230 else Color8(124, 156, 92)
			# nehir (yolun kestiği yer sığ geçit)
			var rv: float = absf(x - w.river_x(y))
			var rw: float = w.river_w(y)
			if rv < rw + 9 and not w.near_road(x, y, 50):
				col = Color8(196, 186, 140) if rv > rw else (Color8(70, 140, 156) if rv < rw * .45 else Color8(48, 112, 128))
			var rd: float = w.road_dist(x, y)
			if rd < 34:
				col = Color8(186, 156, 104) if rd < 26 else Color8(150, 124, 80)
			var e := maxf(absf(x - DB.CX), absf(y - DB.CY))
			col = col.lerp(Color(.18, .17, .2), U.sstep(DB.W / 2 - 160, DB.W / 2, e))
			img.set_pixel(i, j, col)
	for l in w.lakes:
		_disc(img, l.x / k, l.y / k, l.r / k + 1.5, Color8(196, 186, 140))
		_disc(img, l.x / k, l.y / k, l.r / k, Color8(48, 112, 128))
		_disc(img, l.x / k - l.r / k * .25, l.y / k - l.r / k * .25, l.r / k * .45, Color8(70, 140, 156))
	for l in w.lava:
		_disc(img, l.x / k, l.y / k, l.r / k + 1.5, Color8(60, 24, 18))
		_disc(img, l.x / k, l.y / k, l.r / k, Color8(240, 96, 30))
		_disc(img, l.x / k, l.y / k, l.r / k * .5, Color8(255, 180, 70))
	for t in w.rocks:
		_disc(img, t.x / k, t.y / k, 1.1, Color8(120, 116, 122))
	for t in w.trees:
		var dead: bool = int(t.t) >= 2
		var cs := 1.6 + float(t.s)
		_disc(img, t.x / k + .6, t.y / k + .8, cs, Color(0, 0, 0, .35))
		_disc(img, t.x / k, t.y / k, cs, Color8(70, 62, 66) if dead else Color8(38, 86, 40))
		_disc(img, t.x / k - .5, t.y / k - .6, cs * .55, Color8(104, 96, 98) if dead else Color8(72, 128, 56))
	for tw in w.towns:
		_ring(img, tw.x / k, tw.y / k, tw.r / k, Color8(92, 62, 36), 1.6)
	for hs in w.houses:
		var cx: float = hs.x / k
		var cy: float = hs.y / k
		if int(hs.v) == 3:
			_disc(img, cx, cy - 1, hs.hw / k + .8, Color8(60, 40, 30))
			_disc(img, cx, cy - 1, hs.hw / k, Color8(224, 208, 170))
			_disc(img, cx, cy - 1, 1.2, Color8(150, 60, 40))
		else:
			var hw: float = hs.hw / k
			var hd: float = hs.hd / k + 2
			_rect(img, cx - hw - 1, cy - hd - 1, hw * 2 + 2, hd * 2 + 2, Color8(50, 34, 28))
			_rect(img, cx - hw, cy - hd, hw * 2, hd * 2, Color8(176, 74, 52) if int(hs.v) % 2 == 0 else Color8(96, 104, 124))
			_rect(img, cx - hw, cy - 1, hw * 2, 1, Color8(110, 44, 32) if int(hs.v) % 2 == 0 else Color8(64, 70, 86))
	img.save_png("res://assets/2d/minimap.png")
	print("minimap ", N, " ", Time.get_ticks_msec() - t0, " ms")
	quit()

func _disc(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	for j in range(int(cy - r) - 1, int(cy + r) + 2):
		for i in range(int(cx - r) - 1, int(cx + r) + 2):
			if i >= 0 and j >= 0 and i < N and j < N:
				var d := Vector2(i + .5 - cx, j + .5 - cy).length()
				if d < r:
					var a := clampf(r - d, 0, 1) * col.a
					img.set_pixel(i, j, img.get_pixel(i, j).lerp(Color(col, 1), a))

func _ring(img: Image, cx: float, cy: float, r: float, col: Color, wd: float) -> void:
	for j in range(int(cy - r) - 3, int(cy + r) + 4):
		for i in range(int(cx - r) - 3, int(cx + r) + 4):
			if i >= 0 and j >= 0 and i < N and j < N:
				var d := absf(Vector2(i + .5 - cx, j + .5 - cy).length() - r)
				if d < wd:
					img.set_pixel(i, j, img.get_pixel(i, j).lerp(col, clampf(wd - d, 0, 1)))

func _rect(img: Image, x: float, y: float, w: float, h: float, col: Color) -> void:
	for j in range(int(y), int(y + h)):
		for i in range(int(x), int(x + w)):
			if i >= 0 and j >= 0 and i < N and j < N:
				img.set_pixel(i, j, col)
