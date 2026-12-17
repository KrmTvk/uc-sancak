extends SceneTree
func _initialize() -> void:
	for p in ["res://src/core/db.gd", "res://src/core/sim.gd", "res://src/ui/panels.gd", "res://src/ui/hud.gd", "res://src/ui/weather.gd", "res://src/main.gd"]:
		var s = load(p)
		print(p, " -> ", s != null)
	quit()
