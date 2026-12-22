extends SceneTree
## Dengeleme: her sınıf 1. seviyede ilk kampı, 6'da Ak Börü'yü nasıl geçiyor?
var g: Game
func _initialize() -> void:
	call_deferred("run")
func fight(mx: float, sk: bool) -> Dictionary:
	var t := 0.0
	var low := 1.0
	while t < mx and not g.P.dead:
		if int(t * 20) % 8 == 0: g.press_attack()
		if sk and int(t * 20) % 11 == 0: g.use_skill(int(t * 20 / 11) % 4)
		g._process(.05)
		t += .05
		low = minf(low, g.P.hp / g.S.hp)
		if g.nearest_mob(14.0, true) < 0 and g.pend.is_empty(): break
	return {"t": snapped(t, .1), "low": snapped(low, .01), "hp": snapped(g.P.hp / g.S.hp, .01), "dead": g.P.dead}
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	for ci in 3:
		for m in g.mobs: g._reset_mob(m, true)
		g.new_char(0, ci, "B")
		g.pnode.position = g.land.pos3(g.land.camps[0].c + Vector2(0, -11))
		print("LV1 kamp ", D.CLASSES[ci].name, " ", fight(60, true), " tp=", g.P.xp, " lv=", g.P.lv)
		g.new_char(0, ci, "B")
		g.P.lv = 4
		for s in ["silah", "zirh", "kask"]: g.P.eq[s] = g.make_item(s, 3, 1)
		g.calc(); g._unlock_skills(false); g.P.hp = g.S.hp; g.P.mp = g.S.mp
		g.pnode.position = g.land.pos3(g.land.camps[10].c + Vector2(0, -11))
		print("LV4 kurt ini ", D.CLASSES[ci].name, " ", fight(90, true))
		g.new_char(0, ci, "B")
		g.P.lv = 6
		for s in D.SLOTS: g.P.eq[s.k] = g.make_item(s.k, 5, 1)
		g.calc(); g._unlock_skills(false); g.P.hp = g.S.hp; g.P.mp = g.S.mp
		g.pnode.position = g.land.pos3(g.land.camps[12].c + Vector2(-11, 0))
		print("LV6 Ak Boru ", D.CLASSES[ci].name, " ", fight(120, true), " atk=", g.S.atk, " def=", g.S.def, " hp=", g.S.hp)
	g.delete_save()
	quit()
