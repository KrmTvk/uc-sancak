extends SceneTree
## Yapay zekâ oyuncular ve sohbet kutusu
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/B_%s.png" % nm)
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
				main.hud.start_new.emit("Mete", 0, 0, 0, 0)
				stage = 1
				wait = 20
		1:
			main._on_ui("close")
			sim.P.lv = 9
			sim.init_bots()
			# birkaç oyuncu köyde, oyuncunun yanında dolaşsın
			for i in 6:
				var b = sim.bots[i]
				b.x = sim.P.x + randf_range(-160, 160)
				b.y = sim.P.y + randf_range(-200, 120)
				b.st = "town"
				b.st_t = 60.0
			sim.bot_chatter()
			stage = 2
			wait = 30
		2:
			main.hud.chat_send.emit("selam herkese", "g")
			stage = 3
			wait = 200
		3:
			snap("01_town_chat")
			var P = sim.P
			P.x = DB.CX + 900
			P.y = DB.CY - 300
			sim.cam.x = P.x
			sim.cam.y = P.y
			for i in 4:
				sim.mk_mob(["kurt", "domuz", "kurt", "haydut"][i], P.x + 160 + i * 60, P.y - 120 + i * 50, 7)
			for i in range(6, 10):
				var b = sim.bots[i]
				b.x = P.x + 220 + randf_range(-60, 60)
				b.y = P.y - 60 + randf_range(-80, 80)
				b.st = "hunt"
				b.st_t = 200.0
				b["sx"] = b.x
				b["sy"] = b.y
				b.lv = 9
			stage = 4
			wait = 80
		4:
			main.hud.chat_head.pressed.emit()
			stage = 5
			wait = 6
		5:
			snap("02_field_collapsed")
			print("DONE")
			quit()
	return false
