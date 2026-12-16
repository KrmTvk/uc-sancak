extends SceneTree
## Arena dengesi: farklı sıradaki rakiplere karşı oto av + oto beceri ile kazanma oranı
func _init() -> void:
	DB.ARENA_HP = float(OS.get_environment("AH")) if OS.get_environment("AH") != "" else DB.ARENA_HP
	DB.ARENA_ATK = float(OS.get_environment("AA")) if OS.get_environment("AA") != "" else DB.ARENA_ATK
	for gear_r in [1, 2]:
		for cls in 3:
			var res := []
			for target in [29, 24, 14, 4, 0]:
				var wins := 0
				for trial in 2:
					var sim := Sim.new()
					sim.start_game(sim.new_player("T", 0, cls, 0, 0))
					var P = sim.P
					P.lv = 20
					for sl in ["sil", "zir", "kas", "tak"]:
						var it = sim.mk_item_for(sl, 20, gear_r, cls, 0)
						it.p = 3
						P.eq[sl] = it
					P.hpPot = 10
					P.mpPot = 10
					P.st = sim.stats()
					P.hp = P.st.maxHp
					P.x = DB.CX + 1200
					P.y = DB.CY + 200
					sim.arena_init()
					var lad: Array = P.arena.lad
					var me = lad.pop_back()
					lad.insert(target + 1, me)
					var r = sim.arena_fight(target)
					sim.auto.av = true
					sim.auto.sk = true
					var won := false
					for i in 30 * 95:
						sim.update(1.0 / 30.0)
						for e in sim.events:
							if e[0] == "arena_res":
								won = e[1].win
						sim.events.clear()
						if sim.dg == null:
							break
					if won:
						wins += 1
				res.append("r%d:%d/2" % [target + 1, wins])
			print("gear", gear_r, " cls", cls, " ", " ".join(res))
	quit()
