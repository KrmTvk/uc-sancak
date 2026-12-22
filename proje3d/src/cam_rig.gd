class_name CamRig
extends Node3D
## İki kamera kipi:
##  "orbit": karakterin arkasından, parmakla sürükleyerek döndürülür (varsayılan)
##  "top":   üstten eğik ve sabit (ayarlardan seçilir)

var cam: Camera3D
var mode := "orbit"
var yaw := PI            # kameranın karakterin hangi yanında durduğu (PI: güneyden kuzeye bakar)
var pitch := deg_to_rad(24.0)
var dist := 9.5
var top_dist := 19.0
var top_yaw := PI
var target := Vector3.ZERO
var land: Land
var shake := 0.0
var dragged := 0.0
var occ := 1.0

func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 58.0
	cam.near = .2
	cam.far = 420.0
	add_child(cam)
	cam.current = true

func set_mode(m: String) -> void:
	mode = m

## Sürükleme: yatay = dönüş, dikey = eğim (yalnız orbit kipinde)
func drag(rel: Vector2) -> void:
	if mode != "orbit":
		return
	dragged += rel.length()
	yaw -= rel.x * .0085
	pitch = clampf(pitch + rel.y * .006, deg_to_rad(6.0), deg_to_rad(62.0))

func zoom(f: float) -> void:
	if mode == "orbit":
		dist = clampf(dist * f, 5.0, 16.0)
	else:
		top_dist = clampf(top_dist * f, 12.0, 30.0)

## Hareket yönü için kameranın yatay ileri yönü (dünya XZ)
func fwd2() -> Vector2:
	var y := yaw if mode == "orbit" else top_yaw
	return Vector2(-sin(y), -cos(y))

func right2() -> Vector2:
	var f := fwd2()
	return Vector2(-f.y, f.x)

func update(dt: float, tgt: Vector3) -> void:
	target = target.lerp(tgt, clampf(dt * 10.0, 0, 1)) if target.distance_to(tgt) < 20 else tgt
	var y: float
	var p: float
	var d: float
	if mode == "orbit":
		y = yaw
		p = pitch
		d = dist
	else:
		y = top_yaw
		p = deg_to_rad(52.0)
		d = top_dist
	var look := target + Vector3(0, 1.4, 0)
	var off := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * d
	var pos := look + off
	# bina araya girerse kamera öne gelir (yumuşak)
	if land:
		var want := land.cam_clear(look, off)
		occ = lerpf(occ, want, clampf(dt * (14.0 if want < occ else 4.0), 0, 1))
		off *= occ
		pos = look + off
	# arazinin içine girmesin
	if land:
		var steps := 6
		for i in steps:
			var t := float(i + 1) / steps
			var q := look + off * t
			var gh := land.h(q.x, q.z) + .7
			if q.y < gh:
				pos.y += gh - q.y
	if shake > 0.0:
		shake = maxf(0.0, shake - dt * 2.5)
		pos += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * .25
	cam.global_position = pos
	cam.look_at(look, Vector3.UP)
