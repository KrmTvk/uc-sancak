class_name GroundData
## Zemin köşe verisi: her 32 piksellik karonun köşesinde hangi zemin türleri var.
## R kanalı bit alanı: 1 çimen, 2 kavruk toprak, 4 meydan taşı, 8 su, 16 lav, 32 zindan, 64 boşluk
## G kanalı: bölge (0..3) yumuşak geçişli, B kanalı: süs gürültüsü.
## Dünya sabit tohumla üretildiği için bu veri önceden pişirilip PNG olarak saklanır.

const T := 32
const NX := 290
const NY := 246
const PATH := "res://assets/2d/ground_data.png"

static func tierf(w: World, x: float, y: float) -> float:
	var d := w.town_dist(x, y) + U.nz(x, y) * 165.0
	return U.sstep(1230, 1320, d) + U.sstep(1980, 2070, d) + U.sstep(2880, 2970, d)

static func h(x: float, y: float) -> float:
	var v := sin(x * 12.9898 + y * 78.233) * 43758.5453
	return v - floor(v)

static func build(w: World) -> Image:
	var img := Image.create(NX, NY, false, Image.FORMAT_RGBA8)
	var W := DB.W
	var G: Dictionary = w.dg
	var gh: float = G.h
	for j in NY:
		for i in NX:
			var x := float(i * T)
			var y := float(j * T)
			var bits := 0
			var tf := 0.0
			if x > W + 200:
				if absf(x - G.x) <= gh + 2 and absf(y - G.y) <= gh + 2:
					bits = 32
				else:
					bits = 64
			elif x > W + 40 or y > W + 40:
				bits = 64
			else:
				tf = tierf(w, x, y)
				var r := U.hyp(x - DB.CX, y - DB.CY)
				var road := w.near_road(x, y, 40 + 8 * U.nz(x * 3.1, y * 2.7))
				var n := U.nz(x * 4.3 + 911, y * 3.9 - 377) * .5 + .5
				var ti := w.town_at(x, y, -6)
				if ti == 0 and absf(x - DB.CX) <= 300 and absf(y - DB.CY + 16) <= 256:
					bits = 4
				elif ti >= 0:
					var tw: Dictionary = w.towns[ti]
					var rc := U.hyp(x - tw.x, y - tw.y)
					if not road and n > .32 and not (ti == 1 and rc < 135):
						bits = 1
				else:
					var grass := false
					if not road:
						if tf < 0.7:
							grass = n > .1
						elif tf < 1.6:
							grass = n > .34
						elif tf < 2.5:
							grass = n > .5
						else:
							grass = n > .86
					if grass:
						bits |= 1
					if tf > 2.45 and not road and n < .78:
						bits |= 2
					if tf > 2.0 and w.in_lava(x, y, 70):
						bits |= 2
						bits &= ~1
					if w.in_lake(x, y, -6):
						bits |= 8
					if tf > 2.0 and w.in_lava(x, y, -10):
						bits |= 16
			# A kanalı: 255 normal, 0'a indikçe buzlu (Ayaz Ufku)
			var ice := 0.0
			if x <= W + 40 and y <= W + 40:
				ice = U.sstep(3540, 3660, w.town_dist(x, y) + U.nz(x, y) * 165.0)
			img.set_pixel(i, j, Color8(bits, int(clampf(tf / 3.0, 0, 1) * 255), int(h(x, y) * 255), int(255 - ice * 255)))
	return img

static func texture(w: World) -> Texture2D:
	if ResourceLoader.exists(PATH):
		return load(PATH)
	return ImageTexture.create_from_image(build(w))
