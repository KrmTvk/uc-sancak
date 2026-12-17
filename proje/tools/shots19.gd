extends SceneTree
## 7.7: hikâye sahnesi, hava, daha güçlü eşya kartı, pet seferi
var main
var f := 0
var stage := 0
var wait := 0
var wq := [["rain", "Yağmur", 0], ["dust", "Toz fırtınası", 1], ["ash", "Kül yağıyor", 2], ["ember", "Kıvılcımlar", 3], ["blizzard", "Tipi", 4]]
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/N_%s.png" % nm)
func put(x: float, y: float) -> void:
	var P = main.sim.P
	P.x = x
	P.y = y
	main.sim.cam.x = x
	main.sim.cam.y = y - 60
func spot(t: int) -> Vector2:
	var w = main.sim.world
	for k in 4000:
		var x := randf_range(300, DB.W - 300)
		var y := randf_range(300, DB.W - 300)
		if w.tier_at(x, y) == t and w.open_ground(x, y, 60) and not w.near_town(x, y, 300):
			return Vector2(x, y)
	return Vector2(DB.CX, DB.CY)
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
			stage = 2
			wait = 50
		2:
			main.hud.story_txt.visible_ratio = 1.0
			snap("01_hikaye")
			main.hud._story_next()
			main.hud._story_next()
			main.hud._story_next()
			stage = 3
			wait = 30
		3:
			main.hud.story_txt.visible_ratio = 1.0
			snap("02_hikaye_oyuncu")
			main.hud._story_end()
			stage = 10
		10:
			if wq.is_empty():
				stage = 20
				return false
			var e: Array = wq.pop_front()
			var p := spot(int(e[2]))
			put(p.x, p.y)
			sim.mobs.clear()
			main.hud.weather.force = [e[0], e[1]]
			main.hud.weather.kind = e[0]
			main.hud.weather.wname = e[1]
			main.hud.weather.amt = 1.0
			main.hud.weather.parts.clear()
			set_meta("cur", e[0])
			stage = 11
			wait = 70
		11:
			snap("10_" + String(get_meta("cur")))
			stage = 10
		20:
			main.hud.weather.force = ["", ""]
			main.hud.weather.kind = ""
			put(DB.CX + 300, DB.CY + 900)
			sim.day = 70.0
			stage = 21
			wait = 80
		21:
			snap("20_gece")
			sim.day = 30.0
			var it: Dictionary = sim.mk_item("zir", 1, 2, int(sim.P.cls))
			sim.P.eq.erase("zir")
			sim.P.inv.append(it)
			sim.ev("bag_new", {})
			stage = 22
			wait = 20
		22:
			snap("21_guclu_esya")
			sim.P.pets.clear()
			var a: Dictionary = sim.mk_pet(0, 1, 0)
			var b: Dictionary = sim.mk_pet(2, 0, 0)
			var c: Dictionary = sim.mk_pet(4, 2, 0)
			sim.P.pets.append_array([a, b, c])
			sim.P.pet_on = a.id
			sim.act("sefer:" + b.id + ":1")
			sim.act("sefer:" + c.id + ":0")
			c.sf.t0 = float(c.sf.t0) - 4000
			main._on_ui("pets")
			stage = 23
			wait = 15
		23:
			snap("22_pet_seferi")
			main._on_ui("close")
			main._on_ui("mt:hikaye")
			stage = 24
			wait = 15
		24:
			snap("23_hikaye_sayfasi")
			quit()
	return false
