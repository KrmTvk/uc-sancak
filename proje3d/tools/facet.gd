extends SceneTree
class T extends Control:
	func _draw() -> void:
		var t := Hud.face_tex(0, 0)
		print("tex ", t, " ", t.get_size())
		draw_texture_rect(t, Rect2(10, 10, 120, 120), false)
		for k in 3:
			var pts := PackedVector2Array()
			var uvs := PackedVector2Array()
			var n: int = [28, 40, 28][k]
			for i in n:
				var a := TAU * i / n
				var d := Vector2(cos(a), sin(a))
				pts.append(Vector2(200 , 70 + k * 130) + d * 55)
				uvs.append(Vector2(.5, [.42, .5, .5][k]) + d * .43)
			draw_colored_polygon(pts, Color.WHITE, uvs, t)
func _initialize() -> void:
	var c := T.new()
	c.set_anchors_preset(15)
	root.add_child(c)
	for i in 4: await process_frame
	root.get_texture().get_image().save_jpg("/home/claude/shots/3d/facet.jpg")
	quit()
