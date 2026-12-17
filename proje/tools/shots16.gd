extends SceneTree
## 7.5: köy pazarı, köy ortalaması, sohbet kutusunun beceri tuşlarıyla çakışmaması
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/J_%s.png" % nm)
func put(x: float, y: float) -> void:
	var P = main.sim.P
	P.x = x
	P.y = y
	main.sim.cam.x = x
	main.sim.cam.y = y - 60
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
			sim.P.gold = 50000
			for i in 4:
				sim.P.inv.append(sim.mk_item(["zir", "kas", "sil", "tak"][i], 6, i % 3, 0))
			sim.update(.05)
			sim.bot_market()
			var s: Vector2 = main.hud.root.get_viewport_rect().size
			print("UI boyu ", s)
			put(DB.CX - 40, DB.CY + 330)
			stage = 2
			wait = 60
		2:
			snap("01_pazar_yeri")
			# en yakın yapay oyuncu tezgâhına git ve bak
			var best = null
			for st in sim.stalls:
				if int(st.race) == 0 and not st.me:
					best = st
					break
			if best != null:
				put(best.x, best.y + 44)
			stage = 3
			wait = 20
		3:
			snap("02_tezgah_yaninda")
			main._on_cmd({"c": "action"})
			stage = 4
			wait = 12
		4:
			snap("03_tezgah_paneli")
			main._on_ui("close")
			main._open_npc("pazar")
			main._on_ui("mtab:1")
			stage = 5
			wait = 12
		5:
			snap("04_tezgahim")
			var it: Dictionary = sim.P.inv[0]
			main._on_ui("list:" + String(it.id) + ":1")
			main._on_ui("list:" + String(sim.P.inv[0].id) + ":0")
			stage = 6
			wait = 8
		6:
			put(DB.CX - 40, DB.CY + 300)
			main.hud.edit_nodes["stallt"].text = "Ucuz zırhlar" if main.hud.edit_nodes.has("stallt") else ""
			main._on_ui("stopen")
			stage = 7
			wait = 50
		7:
			snap("05_tezgahim_acik")
			main._on_ui("close")
			stage = 8
			wait = 10
		8:
			quit()
	return false
