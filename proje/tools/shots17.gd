extends SceneTree
## Sohbet: kapalı önizleme, büyük açık hâl, vurulunca küçülme
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/L_%s.png" % nm)
func _process(_dt: float) -> bool:
	f += 1
	if wait > 0:
		wait -= 1
		return false
	var sim: Sim = main.sim
	match stage:
		0:
			if f > 20:
				main.cfg["auto"] = true
				main._auto_q = true
				main.cfg["orient"] = 0
				main.hud.start_new.emit("Ilgın", 0, 1, 0, 1)
				stage = 1
				wait = 25
		1:
			main._on_ui("kanal:0")
			main._on_ui("close")
			sim.day = 30.0
			main.hud.add_chat("g", "Kayra", Color("#7dd3ff"), "Kor Vadisi'nde boss çıktı, gelen var mı?")
			main.hud.add_chat("r", "Akbike", Color("#ffb35c"), "Ongun taşına baskın var, toplanalım!")
			stage = 2
			wait = 20
		2:
			snap("01_kapali")
			main.hud.chat_open = true
			main.hud._chat_show()
			stage = 3
			wait = 20
		3:
			print("büyük: ", main.hud.pad.chat_big, " tuş: ", main.hud.pad.buttons.size())
			snap("02_acik")
			sim.P.hp -= 10
			stage = 4
			wait = 10
		4:
			print("vurulunca açık mı: ", main.hud.chat_open, " büyük: ", main.hud.pad.chat_big)
			snap("03_vuruldu")
			quit()
	return false
