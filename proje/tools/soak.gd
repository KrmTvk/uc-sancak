extends SceneTree
## Dayanıklılık testi: görüntülü olarak rastgele oynar, hata arar.

var main
var f := 0
var cls := 0

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_dt: float) -> bool:
	f += 1
	var sim: Sim = main.sim
	if f == 10:
		main.hud.start_new.emit("Test", cls % 3, cls % 3, cls % 2)
	if sim.P == null:
		return false
	if f == 20:
		main._on_ui("kanal:0")
		main._on_ui("close")
	var P = sim.P
	P.ivt = 999.0
	if f % 40 == 0:
		var a := randf() * TAU
		sim.apply_cmd({"c": "move", "x": cos(a), "y": sin(a)})
		sim.apply_cmd({"c": "atk", "on": randf() < .7})
		sim.apply_cmd({"c": "skill", "i": randi() % 3})
	if f % 200 == 0:
		var tier := (f / 200) % 4
		var r: float = [900.0, 1650.0, 2475.0, 3375.0][tier]
		P.lv = [3, 10, 18, 30][tier]
		P.x = DB.CX + r
		P.y = DB.CY
		sim.cam.x = P.x
		sim.cam.y = P.y
		if sim.boss == null:
			sim.spawn_boss(tier)
		sim.spawn_raid()
		sim.spawn_chest()
		if tier == 2:
			sim.start_war()
	if f == 900:
		P.lv = 20
		P.gold = 99999
		sim.act("dg:1")
	if f > 900 and sim.dg != null:
		for m in sim.mobs:
			if m.dg and not m.dead and randf() < .1:
				sim.hurt(m, 8.0)
		if sim.dg.st == "portal":
			P.x = sim.dg.portal.x
			P.y = sim.dg.portal.y
		if sim.dg.st == "chest":
			P.x = sim.dg.chest.x
			P.y = sim.dg.chest.y
			main._on_cmd({"c": "action"})
		if sim.dg != null and sim.dg.st == "done":
			sim.apply_cmd({"c": "leave_dg"})
	if f == 1500:
		print("SOAK cls=", cls, " lv=", P.lv, " kills=", P.kills, " dgWin=", P.dgWin, " mobs=", sim.mobs.size(), " nodes=", main.view.nodes.size(), " fps=", Engine.get_frames_per_second())
		cls += 1
		if cls >= 2:
			print("SOAK DONE")
			quit()
			return false
		main._to_start()
		f = 0
	return false
