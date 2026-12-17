extends RefCounted
## 7.10 Çizilmiş kahraman görselleri (oyunun kendi çizim paketi).
## Her ırk + sınıf + cinsiyet için boy çizimi (hero_*) ve yüz portresi (face_*).
## Çizimi olmayan birleşim için null döner; o zaman piksel karakter gösterilir.

const DIR := "res://assets/art/"
static var _cache := {}

static func key(cls: int, race: int, gen: int) -> String:
	return DB.CLASSES[cls].id + "_" + DB.RACES[race].sk + ("f" if gen == 1 else "m")

static func _tex(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_cache[path] = t
	return t

## Boy çizimi (saydam zemin)
static func hero(cls: int, race: int, gen: int) -> Texture2D:
	return _tex(DIR + "hero_" + key(cls, race, gen) + ".png")

## Yüz portresi (kare)
static func face(cls: int, race: int, gen: int) -> Texture2D:
	return _tex(DIR + "face_" + key(cls, race, gen) + ".png")

static func logo() -> Texture2D:
	return _tex(DIR + "logo.png")

## Yuvarlak portre: dokuyu daireye kırparak çizer, çevresine halka koyar
static func draw_face(ci: CanvasItem, tex: Texture2D, c: Vector2, r: float, ring: Color, ring_w := 2.0) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var n := 40
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		pts.append(c + d * r)
		uvs.append(Vector2(.5, .5) + d * .5)
	ci.draw_circle(c, r, Color(.06, .04, .09))
	ci.draw_colored_polygon(pts, Color.WHITE, uvs, tex)
	if ring_w > 0:
		ci.draw_arc(c, r, 0, TAU, n, ring, ring_w, true)
