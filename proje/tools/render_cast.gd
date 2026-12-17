extends SceneTree
## Açılış ekranı için 6 kahramanı (3 sınıf x 2 ırk) silahlarıyla, aşağı bakarken çizip PNG'ye yazar.
## Çıktı: build/cast.png (saydam zemin, 3 kat büyük)
var vp: SubViewport
var f := 0
func _initialize() -> void:
	Sheets.load_all()
	vp = SubViewport.new()
	vp.size = Vector2i(6 * 64, 84)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(vp)
	var order := [[0, 0, 0], [1, 0, 1], [2, 0, 0], [0, 1, 1], [1, 1, 0], [2, 1, 1]]
	for i in order.size():
		var e: Array = order[i]
		var ac := Actor.new().setup(DB.sheet(e[0], e[1], e[2]))
		ac.set_weapon(DB.def_wpn(e[0], e[1], 1))
		ac.dir = 2
		ac.position = Vector2(32 + i * 64, 74)
		vp.add_child(ac)
func _process(_dt: float) -> bool:
	f += 1
	if f == 6:
		var img: Image = vp.get_texture().get_image()
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		img.save_png("res://build/cast.png")
		print("cast ", img.get_size())
		quit()
	return false
