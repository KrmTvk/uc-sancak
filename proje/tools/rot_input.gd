extends SceneTree
## Döndürülmüş (yatay) ekranda dokunuşların doğru düğmeye gittiğini sınar.
var main
var f := 0
var stage := 0
var wait := 0
var phys := Vector2.ZERO
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func find_btn(n: Node, t: String):
	if n is Button and n.text == t and n.is_visible_in_tree():
		return n
	for c in n.get_children():
		var r = find_btn(c, t)
		if r != null:
			return r
	return null
func tap(p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = true
	Input.parse_input_event(e)
	var e2 := InputEventScreenTouch.new()
	e2.position = p
	e2.pressed = false
	Input.parse_input_event(e2)
func _process(_dt: float) -> bool:
	f += 1
	if wait > 0:
		wait -= 1
		return false
	match stage:
		0:
			if f > 20:
				main.cfg["auto"] = true
				main._auto_q = true
				main.cfg["orient"] = int(OS.get_environment("ORI"))
				main._apply_settings()
				main.hud.start_new.emit("Rot", 0, 0, 0, 0)
				stage = 1
				wait = 20
		1:
			main._on_ui("kanal:1")
			main._on_ui("open:menu")
			stage = 2
			wait = 10
		2:
			var b = find_btn(main.hud, "Beceriler")
			var c: Vector2 = b.get_global_rect().get_center()
			phys = root.get_final_transform() * c
			print("rot=", main.orient_rot, " vis=", root.get_visible_rect().size, " content=", c, " phys=", phys, " win=", DisplayServer.window_get_size())
			tap(phys)
			stage = 3
			wait = 10
		3:
			print("m_tab after tap: ", main.m_tab, " panel=", main.panel_k)
			print("RESULT ", "OK" if main.m_tab == "beceri" else "FAIL")
			quit()
	return false
