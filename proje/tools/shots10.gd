extends SceneTree
## 7.0: kanal, menü ızgarası, ayarlar, koleksiyon, oto av, sınıf, takvim, harita, elementler, yatay ekran
var main
var f := 0
var stage := 0
var wait := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func snap(nm: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/C_%s.png" % nm)
func ui(a: String) -> void:
	main._on_ui(a)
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
				snap("00_start")
				main.hud.start_new.emit("Mete", 0, 1, 0, 0)
				stage = 1
				wait = 25
		1:
			snap("01_kanal")
			ui("kanal:1")
			var P = sim.P
			P.lv = 22
			P.gold = 250000
			P.st = sim.stats()
			for i in 6:
				P.inv.append(sim.mk_item_for(["sil", "zir", "kas", "tak", "sil", "zir"][i], 20, [0, 1, 2, 1, 3, 0][i], P.cls, P.race))
			for k in 40:
				sim.stat_hook("kill", "kurt")
			for k in 120:
				sim.stat_hook("kill", "haydut")
			ui("open:menu")
			stage = 2
			wait = 6
		2:
			snap("02_hub")
			ui("mt:kitap")
			stage = 3
			wait = 6
		3:
			snap("03_kitap")
			ui("bk:low")
			ui("btab:sil")
			stage = 4
			wait = 6
		4:
			snap("04_kitap_sil")
			ui("mt:otoav")
			stage = 5
			wait = 6
		5:
			snap("05_otoav")
			ui("mt:sinif")
			stage = 6
			wait = 6
		6:
			snap("06_sinif")
			ui("mt:giris")
			stage = 7
			wait = 6
		7:
			snap("07_giris")
			ui("mt:ayar")
			ui("stab:ekran")
			stage = 8
			wait = 6
		8:
			snap("08_ayar_ekran")
			ui("stab:kontrol")
			stage = 9
			wait = 6
		9:
			snap("09_ayar_kontrol")
			ui("mt:harita")
			stage = 10
			wait = 6
		10:
			snap("10_harita")
			ui("close")
			var P = sim.P
			P.x = DB.CX + 900
			P.y = DB.CY - 300
			sim.cam.x = P.x
			sim.cam.y = P.y
			P.ivt = 999.0
			var ms := []
			for i in 4:
				ms.append(sim.mk_mob(["kurt", "domuz", "haydut", "golem"][i], P.x + 120 + i * 50, P.y - 100 + i * 50, 20))
			for m in ms:
				m.maxHp = 99999
				m.hp = 99999
			sim.hurt(ms[0], .5, {"el": "fire"})
			for k in 3:
				sim.hurt(ms[1], .5, {"el": "ice"})
			sim.hurt(ms[2], .5, {"el": "poison"})
			sim.hurt(ms[3], .5, {"el": "shock"})
			sim.evt = {"k": "xp", "t": 150.0, "i": 0}
			sim.apply_cmd({"c": "auto", "k": "av"})
			stage = 11
			wait = 40
		11:
			snap("11_field_elements")
			main.cfg["orient"] = 1
			main._apply_settings()
			stage = 12
			wait = 30
		12:
			snap("12_landscape_rot")
			ui("open:menu")
			stage = 13
			wait = 8
		13:
			snap("13_landscape_hub")
			ui("close")
			main.cfg["lefty"] = true
			main._apply_settings()
			stage = 14
			wait = 10
		14:
			snap("14_landscape_lefty")
			print("DONE")
			quit()
	return false
