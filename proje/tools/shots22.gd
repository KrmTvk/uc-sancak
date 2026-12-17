extends SceneTree
## 7.10 çizilmiş kahramanlar: oluşturma vitrini, yedek piksel görünüm, karakter listesi, sol üst portre, Karakter sayfası

var main
var f := 0
var stage := 0
var wait := 0

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func snap(nm: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png("/home/claude/shots/S_%s.png" % nm)
	print("snap ", nm)

func pick(r: int, c: int, g: int) -> void:
	var h = main.hud
	h.sel_race = r
	h.sel_cls = c
	h.sel_gen = g
	h._render_opts()

func _process(_dt: float) -> bool:
	f += 1
	if wait > 0:
		wait -= 1
		return false
	match stage:
		0:
			if f > 15:
				main.hud.setup_start("", false)
				pick(0, 0, 0)
				stage = 1
				wait = 8
		1:
			snap("01_bozok_savasci")
			pick(0, 0, 1)
			stage = 2
			wait = 8
		2:
			snap("02_kiz_yedek")
			pick(1, 2, 0)
			stage = 3
			wait = 8
		3:
			snap("03_goblin_buyucu")
			main.hud.show_select([
				{"slot": 0, "name": "Kerem", "lv": 45, "race": 0, "cls": 0, "gen": 0, "ban": 0, "vis": ""},
				{"slot": 1, "name": "Ayla", "lv": 12, "race": 0, "cls": 1, "gen": 1, "ban": 1, "vis": ""},
				{"slot": 2, "name": "Hırlık", "lv": 7, "race": 1, "cls": 1, "gen": 0, "ban": 2, "vis": ""},
				{"slot": 3, "name": "Zıpzıp", "lv": 3, "race": 1, "cls": 0, "gen": 1, "ban": 0, "vis": ""}], 4)
			stage = 4
			wait = 8
		4:
			snap("04_secim")
			main.hud.start_new.emit("Kerem", 0, 0, 0, 0)
			stage = 5
			wait = 45
		5:
			main.hud.close_panel()
			stage = 50
			wait = 8
		50:
			main.hud.tip_box.visible = false
			snap("05_hud")
			main._on_ui("mt:durum")
			stage = 6
			wait = 12
		6:
			snap("06_karakter")
			quit()
	return false
