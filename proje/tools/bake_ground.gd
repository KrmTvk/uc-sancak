extends SceneTree
## Zemin köşe verisini önceden pişirir: assets/2d/ground_data.png
func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var w := World.new()
	var img := GroundData.build(w)
	img.save_png("res://assets/2d/ground_data.png")
	print("ground_data ", img.get_size(), " ", Time.get_ticks_msec() - t0, " ms")
	quit()
