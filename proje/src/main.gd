extends Node
## Ana düğüm: mantığı (Sim), 2D görüntüyü (GameView), arayüzü (Hud) ve sesi (Synth) bağlar.
## Klavye ve dokunmatik girdiyi komutlara çevirir; kayıt ve ayarları saklar.

const SAVE_PATH := "user://ucsancak.save"   # eski tek kayıt (ilk açılışta 0. yuvaya taşınır)
const SLOT_PATH := "user://ucsancak_%d.save"
const MAX_SLOTS := 4
const CFG_PATH := "user://ucsancak.cfg"

var sim: Sim
var view: GameView
var hud: Hud
var audio: Synth
var cfg := {"music": true, "sfx": true, "q": "high", "snd": true, "zoom": 1.0}
var hitstop := 0.0
var net: Net
var _last_faS := -1.0
var _rdrag := false
var panel_k = ""
var npc_k = ""
var sel_id = ""
var mk_tab = 0
var pick_id := ""
var m_tab = "durum"
var hud_t = 0.0
var _last_move = Vector2(99, 99)
var _fps_n = 0
var _fps_t = 0.0
var _auto_q = false
var world_layer: CanvasLayer
var world_vp: SubViewport
var world_rect: TextureRect
var world_mat: ShaderMaterial
var _autosave_t := 0.0
var cur_slot := 0

## Telefonda arayüz daha büyük olsun: kısa kenar 400 birim (bilgisayarda 640).
func _ui_scale() -> void:
	var ws := Vector2(DisplayServer.window_get_size())
	var phone := (DisplayServer.is_touchscreen_available() or _is_mobile() or OS.get_environment("UCS_PHONE") == "1") and minf(ws.x, ws.y) < 1400
	var b := 400 if phone else 640
	if get_window().content_scale_size.x != b:
		get_window().content_scale_size = Vector2i(b, b)

## Alt görüntünün boyunu ekrana ve yakınlığa göre ayarlar: kısa kenarda yaklaşık 470/yakınlık dünya pikseli görünür.
func _resize_world() -> void:
	_ui_scale()
	var ws := Vector2(DisplayServer.window_get_size())
	if ws.x < 2 or ws.y < 2:
		ws = get_viewport().get_visible_rect().size
	var z: float = snappedf(view.zoom, .05)
	var want := (380.0 if ws.x < ws.y else 470.0) / z
	if not sim.started:
		want /= .8
	var k := maxf(1.0, minf(ws.x, ws.y) / want)
	var sz := Vector2i(int(ceil(ws.x / k)), int(ceil(ws.y / k)))
	if sz != world_vp.size:
		world_vp.size = sz
	world_mat.set_shader_parameter("scale", k)
	view.out_scale = get_viewport().get_visible_rect().size / Vector2(sz)

func _ready() -> void:
	_load_cfg()
	if _is_mobile() and not cfg.get("q_set", false):
		cfg.q = "low"
	sim = Sim.new()
	sim.set_meta("cfg", cfg)
	# Dünya kendi piksel çözünürlüğünde bir alt görüntüye çizilir, sonra yumuşatılarak ekrana büyütülür.
	world_layer = CanvasLayer.new()
	world_layer.layer = -1
	add_child(world_layer)
	world_vp = SubViewport.new()
	world_vp.disable_3d = true
	world_vp.handle_input_locally = false
	world_vp.gui_disable_input = true
	world_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	world_vp.size = Vector2i(480, 480)
	add_child(world_vp)
	view = GameView.new()
	world_vp.add_child(view)
	view.setup(sim)
	world_rect = TextureRect.new()
	world_rect.texture = world_vp.get_texture()
	world_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	world_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	world_rect.stretch_mode = TextureRect.STRETCH_SCALE
	world_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_mat = ShaderMaterial.new()
	world_mat.shader = load("res://src/view/shaders/xbr.gdshader")
	world_rect.material = world_mat
	world_layer.add_child(world_rect)
	_resize_world()
	hud = Hud.new()
	add_child(hud)
	hud.build(sim, view)
	audio = Synth.new()
	add_child(audio)
	net = Net.new()
	net.sim = sim
	add_child(net)
	view.net = net
	hud.net = net
	hud.mini.net = net
	net.chat.connect(func(nm, ban, msg, ch): hud.add_chat(ch, nm, Color(DB.BANNERS[ban].col).lightened(.35), msg))
	net.sys.connect(func(msg): hud.add_chat("g", "", Color("#bfe6ff"), msg))
	net.market_changed.connect(func():
		if hud.panel_open() and panel_k == "npc" and npc_k == "pazar":
			_render())
	net.clan_changed.connect(func(msg):
		if hud.panel_open() and panel_k == "menu" and m_tab == "klan":
			_render({"msg": msg, "ok": not msg.begins_with("Bu") and not msg.begins_with("Klan b") and not msg.begins_with("Klan adı")} if msg != "" else {}))
	sim.set_meta("net", net)
	net.status_changed.connect(func():
		sim.set_meta("net_status", net.status_text())
		if hud.panel_open() and panel_k == "menu" and m_tab == "ayar":
			_render())
	hud.chat_send.connect(func(t, ch):
		if net.online():
			net.send_chat(t, ch)
		else:
			hud.add_chat(ch, sim.P.name if sim.P != null else "Sen", Color("#ffe9a8"), t)
			if sim.P != null:
				sim.bot_reply(t, ch))
	hud.cmd.connect(_on_cmd)
	hud.ui_act.connect(_on_ui)
	hud.start_new.connect(_on_start_new)
	hud.start_continue.connect(_on_continue)
	hud.pad.look.connect(_on_look)
	hud.pad.zoom.connect(_on_zoom)
	view.set_quality(cfg.q == "low")
	_apply_sound()
	sim.warm_up()
	hud.set_playing(false)
	if OS.has_feature("web"):
		# ana ekran uygulaması eski sürümü hafızada tutmasın: yeni sürüm varsa hemen yükle
		JavaScriptBridge.pwa_update_available.connect(_pwa_update)
		if JavaScriptBridge.pwa_needs_update():
			_pwa_update()
		# tarayıcıdan kalıcı depolama iste (iOS'ta ana ekran uygulamasının kaydı silinmesin)
		JavaScriptBridge.eval("try{navigator.storage&&navigator.storage.persist&&navigator.storage.persist()}catch(e){}")
	hud.slot_play.connect(_on_slot_play)
	hud.slot_del.connect(_on_slot_del)
	hud.slot_new.connect(func(): hud.setup_start("1"))
	_migrate_old_save()
	cur_slot = clampi(int(cfg.get("slot", 0)), 0, MAX_SLOTS - 1)
	# tek karakter varsa doğrudan oyuna gir; birden çoksa seçim ekranı; hiç yoksa oluşturma
	var sl := _slots()
	if sl.size() == 1:
		_on_slot_play(int(sl[0].slot))
	else:
		_show_menu()

# ---------- kayıt ----------
## Kayıt iki yerde tutulur: oyun dosyası ve (tarayıcıda) localStorage yedeği.
## localStorage hemen yazılır; uygulama aniden kapansa bile son kayıt kaybolmaz.
## Açılışta ikisinden daha yeni olanı kullanılır.
func _read(path: String, key: String):
	var s = null
	if FileAccess.file_exists(path):
		var f = FileAccess.open(path, FileAccess.READ)
		if f != null:
			s = f.get_var()
	if not Sim.valid_save(s):
		s = null
	if OS.has_feature("web"):
		var b64 = JavaScriptBridge.eval("(function(){try{return localStorage.getItem('" + key + "')||''}catch(e){return ''}})()", true)
		if b64 is String and b64 != "":
			var w = Marshalls.base64_to_variant(b64)
			if Sim.valid_save(w) and (s == null or float(w.get("ts", 0)) > float(s.get("ts", 0))):
				s = w
	return s

func _load_slot(i: int):
	return _read(SLOT_PATH % i, "ucs_save_%d" % i)

func _load_save():
	return _load_slot(cur_slot)

func _write_slot(i: int, d: Dictionary) -> void:
	d["ts"] = Time.get_unix_time_from_system()
	var f = FileAccess.open(SLOT_PATH % i, FileAccess.WRITE)
	if f:
		f.store_var(d)
		f.close()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('ucs_save_%d','" % i + Marshalls.variant_to_base64(d) + "')}catch(e){}")

func _write_save(d: Dictionary) -> void:
	_write_slot(cur_slot, d)

func _wipe_slot(i: int) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT_PATH % i))
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.removeItem('ucs_save_%d')}catch(e){}" % i)

func _wipe_save() -> void:
	_wipe_slot(cur_slot)

## Eski tek kaydı (ve tarayıcı yedeğini) ilk boş yuvaya taşır.
func _migrate_old_save() -> void:
	var old = _read(SAVE_PATH, "ucs_save")
	if old == null:
		return
	var i := _free_slot()
	if i < 0:
		i = 0
	_write_slot(i, old)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.removeItem('ucs_save')}catch(e){}")
	cfg["slot"] = i
	_save_cfg()

## Kayıtlı karakterler: [{"slot", "name", "lv", ...}]
func _slots() -> Array:
	var out := []
	for i in MAX_SLOTS:
		var s = _load_slot(i)
		if s == null:
			continue
		var p: Dictionary = s.p
		var w = p.get("eq", {}).get("sil")
		out.append({"slot": i, "name": p.name, "lv": int(p.lv), "race": int(p.get("race", 0)), "cls": int(p.cls), "gen": int(p.get("gen", 0)),
			"ban": int(p.ban), "vis": String(w.get("vis", "")) if w is Dictionary and w.get("vis", "") != "" else DB.def_wpn(int(p.cls), int(p.get("race", 0)))})
	return out

func _free_slot() -> int:
	for i in MAX_SLOTS:
		if _load_slot(i) == null:
			return i
	return -1

## Ana menü: karakter varsa seçim ekranı, yoksa oluşturma ekranı.
func _show_menu() -> void:
	var sl := _slots()
	if sl.is_empty():
		hud.setup_start("")
	else:
		hud.show_select(sl, MAX_SLOTS)

func _on_slot_play(i: int) -> void:
	var s = _load_slot(i)
	if s == null:
		_show_menu()
		return
	cur_slot = i
	cfg["slot"] = i
	_save_cfg()
	sim.start_game(s.p, s)
	_begin()

func _on_slot_del(i: int) -> void:
	_wipe_slot(i)
	_show_menu()

func save() -> void:
	if sim.P == null:
		return
	_autosave_t = 0.0
	_write_save(sim.save_dict())

func _pwa_update() -> void:
	if sim != null and sim.started and sim.P != null:
		save()
	hud.toast_lbl.text = "Yeni sürüm yükleniyor…"
	JavaScriptBridge.pwa_update()

func _notification(what: int) -> void:
	# uygulama arka plana atılınca ya da kapanınca kaydet
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if sim != null and sim.started and sim.P != null:
			save()

func _save_info() -> String:
	var s = _load_save()
	if s == null:
		return ""
	return "Devam et: %s, Lv.%d %s" % [s.p.name, int(s.p.lv), DB.title(int(s.p.get("race", 0)), int(s.p.cls), int(s.p.get("gen", 0)))]

func _load_cfg() -> void:
	if FileAccess.file_exists(CFG_PATH):
		var f = FileAccess.open(CFG_PATH, FileAccess.READ)
		var c = f.get_var() if f else null
		if c is Dictionary:
			cfg.merge(c, true)

func _save_cfg() -> void:
	var f = FileAccess.open(CFG_PATH, FileAccess.WRITE)
	if f:
		f.store_var(cfg)

func _apply_sound() -> void:
	audio.sfx_on = cfg.sfx and cfg.snd
	audio.music_on = cfg.music and cfg.snd
	hud.b_snd.icon = hud.icons["snd" if cfg.snd else "mute"]

# ---------- başlat ----------
func _on_start_new(nm: String, ban: int, cls: int, race := 0, gen := 0) -> void:
	var fs := _free_slot()
	if fs >= 0:
		cur_slot = fs
	cfg["slot"] = cur_slot
	_save_cfg()
	sim.start_game(sim.new_player(nm, ban, cls, race, gen))
	_begin()

func _on_continue() -> void:
	_show_menu()

func _is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")

func _mode() -> String:
	return "top"

func _fp() -> bool:
	return _mode() == "fp"

func _apply_view() -> void:
	view.mode = _mode()
	view.fp = false
	view.zoom = float(cfg.get("zoom", 1.0))
	hud.pad.fp = true
	if sim.P != null:
		sim.apply_cmd({"c": "view", "m": _mode()})
		sim.apply_cmd({"c": "cam", "a": view.cam_yaw})
	if not _fp():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_zoom(f: float) -> void:
	view.zoom = clampf(view.zoom / f, .6, 1.9)
	cfg["zoom"] = view.zoom

## Sağ yarıda parmak kaydırma ya da fare: etrafa bak.
func _on_look(d: Vector2, k := .0065) -> void:
	if sim.P == null or hud.panel_open():
		return
	if _mode() == "tp":
		view.cam_yaw = fposmod(view.cam_yaw + d.x * k, TAU)
		view.cam_pitch = clampf(view.cam_pitch + d.y * k, .06, 1.25)
		sim.apply_cmd({"c": "cam", "a": view.cam_yaw})
		return
	if not _fp():
		return
	sim.apply_cmd({"c": "face", "a": sim.P.face + d.x * k})
	view.pitch = clampf(view.pitch - d.y * k, -1.0, .7)

func _begin() -> void:
	view.cam_yaw = sim.P.face
	view._tp_init = false
	_apply_view()
	hud.set_playing(true)
	hud.set_accent(Color(DB.BANNERS[sim.P.ban].col))
	hud.pad.reset()
	panel_k = ""
	save()
	if not sim.offline.is_empty() or sim.login_can():
		panel_k = "hello"
		_render({}, false)
	if cfg.get("server", "") != "":
		net.connect_to(cfg.server)

func _to_start() -> void:
	save()
	net.disconnect_net()
	hud.close_panel()
	sim.to_start()
	hud.set_playing(false)
	_show_menu()

# ---------- döngü ----------
func _process(delta: float) -> void:
	var dt = minf(.05, delta)
	_resize_world()
	if sim.started and sim.P != null:
		_autosave_t += delta
		if _autosave_t > 15.0:
			save()
		var mv = Vector2.ZERO
		if not hud.panel_open() and not hud.chat_focused():
			var fpm := _mode() != "top"
			if Input.is_key_pressed(KEY_A) or (Input.is_key_pressed(KEY_LEFT) and not fpm):
				mv.x -= 1
			if Input.is_key_pressed(KEY_D) or (Input.is_key_pressed(KEY_RIGHT) and not fpm):
				mv.x += 1
			if fpm and sim.P.dead <= 0:
				var turn := 0.0
				if Input.is_key_pressed(KEY_LEFT):
					turn -= 1
				if Input.is_key_pressed(KEY_RIGHT):
					turn += 1
				if turn != 0:
					if _fp():
						sim.apply_cmd({"c": "face", "a": sim.P.face + turn * 2.4 * dt})
					else:
						_on_look(Vector2(turn * 2.4 * dt / .0065, 0))
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
				mv.y -= 1
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
				mv.y += 1
			mv += hud.pad.joy_v
		if mv != _last_move:
			_last_move = mv
			sim.apply_cmd({"c": "move", "x": mv.x, "y": mv.y})
		_auto_quality(dt)
	sim.paused = hud.panel_open()
	if hitstop > 0:
		hitstop -= dt
	elif not sim.paused:
		sim.update(dt)
	if sim.P != null and sim.P.fa != "" and sim.P.faS != _last_faS:
		_last_faS = sim.P.faS
		net.send_act(sim.P.fa)
	_drain()
	view.sync(dt)
	view.clear_tele()
	hud.step(dt)
	hud_t -= dt
	if hud_t <= 0 and sim.P != null:
		hud_t = .1
		hud.update_hud()
	audio.music_active = sim.started
	audio.night = sim.is_night()

func _auto_quality(dt: float) -> void:
	if _auto_q or cfg.get("auto", false) or hud.panel_open():
		return
	_fps_n += 1
	_fps_t += dt
	if _fps_t > 6:
		_auto_q = true
		cfg["auto"] = true
		if _fps_n / _fps_t < 30 and cfg.q != "low":
			cfg.q = "low"
			view.set_quality(true)
			hud.on_event("log", {"t": "Oyun akıcı olsun diye grafik kalitesi Düşük yapıldı (Menü > Ayar)."})
		_save_cfg()

func _drain() -> void:
	var evs = sim.events
	sim.events = []
	for e in evs:
		var kind: String = e[0]
		var d: Dictionary = e[1]
		match kind:
			"snd":
				audio.beep(d)
			"save":
				save()
			"hitstop":
				hitstop = minf(.09, maxf(hitstop, d.t))
			"ongun":
				net.send_og(int(d.i), int(d.r))
			"botchat":
				hud.add_chat(String(d.ch), String(d.n), Color(d.c), String(d.m))
			"arena_res":
				panel_k = "npc"
				npc_k = "arena"
				var am: String = ("Zafer! Yeni sıran: " + str(d.rank) + " · +" + U.fmt(int(d.gold)) + " altın · +" + str(d.ap) + " arena puanı") if d.win else ((String(d.msg) if String(d.msg) != "" else "Yenildin") + " · +3 arena puanı")
				_render({"msg": am, "ok": bool(d.win)}, false)
			"pet_auto":
				panel_k = "pickf"
				pick_id = String(d.id)
				_render({}, false)
			"ending":
				panel_k = "ending"
				hud.open_panel(Panels.ending(sim))
			"started":
				pass
			_:
				view.on_event(kind, d)
				hud.on_event(kind, d)

# ---------- girdi ----------
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_on_look(e.relative, .0032)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and _rdrag:
		_on_look(e.relative, .006)
		get_viewport().set_input_as_handled()
		return
	if sim.started and not hud.panel_open() and (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion):
		if hud.pad.handle(e):
			get_viewport().set_input_as_handled()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and sim.started and not hud.panel_open():
		if e.button_index == MOUSE_BUTTON_LEFT:
			_on_cmd({"c": "atk", "on": e.pressed})
			return
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_on_zoom(.9)
			return
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_on_zoom(1.1)
			return
	if not (e is InputEventKey) or not sim.started:
		return
	var k: int = e.keycode
	if e.echo:
		return
	if not e.pressed:
		if k == KEY_SPACE or k == KEY_J:
			_on_cmd({"c": "atk", "on": false})
		return
	if (k == KEY_ENTER or k == KEY_KP_ENTER) and net.online() and not hud.panel_open():
		hud.toggle_chat()
		return
	if k == KEY_ESCAPE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if hud.panel_open():
		if k == KEY_ESCAPE or k in [KEY_C, KEY_I, KEY_B, KEY_M]:
			_close()
		return
	match k:
		KEY_SPACE, KEY_J:
			_on_cmd({"c": "atk", "on": true})
		KEY_1:
			_on_cmd({"c": "skill", "i": 0})
		KEY_2:
			_on_cmd({"c": "skill", "i": 1})
		KEY_3:
			_on_cmd({"c": "skill", "i": 2})
		KEY_Q:
			_on_cmd({"c": "pot", "k": "hp"})
		KEY_E:
			_on_cmd({"c": "pot", "k": "mp"})
		KEY_F:
			_on_cmd({"c": "action"})
		KEY_I, KEY_B:
			_on_ui("open:bag")
		KEY_R:
			_on_cmd({"c": "mount"})
		KEY_O:
			_on_cmd({"c": "auto", "k": "av"})
		KEY_P:
			_on_cmd({"c": "auto", "k": "sk"})
		KEY_M:
			_on_ui("open:harita")
		KEY_C:
			_on_ui("open:durum")

# ---------- komutlar ----------
func _on_cmd(c: Dictionary) -> void:
	if sim.P == null:
		return
	var r = sim.apply_cmd(c)
	if r.has("open"):
		_open_npc(r.open)

func _open_npc(id: String) -> void:
	panel_k = "npc"
	npc_k = id
	_render()

func _render(m := {}, keep := true) -> void:
	var parts: Array
	match panel_k:
		"bag":
			parts = Panels.bag(sim, sel_id, m)
		"hello":
			parts = Panels.hello(sim, m)
		"pets":
			parts = Panels.pets(sim, m)
		"pickf":
			parts = Panels.pickf(sim, pick_id)
		"menu":
			parts = Panels.menu(sim, m_tab, m, m.get("conf", false))
		"npc":
			match npc_k:
				"demirci": parts = Panels.smith(sim, m)
				"aktar": parts = Panels.shop(sim)
				"pazar": parts = Panels.market(sim, mk_tab, m, net)
				"arena": parts = Panels.arena(sim, m)
				"aga": parts = Panels.merc(sim, m)
				"kule": parts = Panels.dungeon(sim, m)
		"ending":
			parts = Panels.ending(sim)
		_:
			return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.pad.reset()
	sim.apply_cmd({"c": "atk", "on": false})
	hud.open_panel(parts, keep)

func _close() -> void:
	_save_cfg()
	hud.close_panel()
	panel_k = ""
	sim.set_meta("code", "")
	save()

func _on_ui(a: String) -> void:
	if not sim.started or sim.P == null:
		return
	var p = a.split(":")
	match p[0]:
		"close":
			_close()
			return
		"snd":
			cfg.snd = not cfg.snd
			_apply_sound()
			_save_cfg()
			return
		"open":
			if sim.P.dead > 0:
				return
			var tgt: String = p[1]
			if hud.panel_open() and ((tgt == "bag" and panel_k == "bag") or (tgt == "pets" and panel_k == "pets") or (tgt == "menu" and panel_k == "menu")):
				_close()
				return
			if tgt == "bag":
				panel_k = "bag"
				sel_id = ""
				hud.bag_new = false
			elif tgt == "pets":
				panel_k = "pets"
			else:
				panel_k = "menu"
				if tgt != "menu":
					m_tab = tgt
			_render({}, false)
			return
		"sel":
			sel_id = p[1]
			_render()
			return
		"pick":
			panel_k = "pickf"
			pick_id = p[1]
			_render({}, false)
			return
		"pets":
			panel_k = "pets"
			_render({}, false)
			return
		"mkbuy":
			var l = net.listings.get(int(p[1]))
			if l != null and sim.P.gold >= int(l.price) and sim.P.inv.size() < DB.BAG:
				net.mk_buy(int(p[1]))
			return
		"mkdel":
			net.mk_del(int(p[1]))
			return
		"mkadd":
			var i: int = sim._inv_idx(p[1])
			if i >= 0 and net.online():
				var it: Dictionary = sim.P.inv[i]
				sim.P.inv.remove_at(i)
				net.mk_add(it, int(round(Sim.ival(it) * DB.MULT[int(p[2])][0])))
				save()
			return
		"clan":
			var ca: String = p[1]
			if ca == "create":
				var nm: String = hud.edit_text("clan").strip_edges().substr(0, 16)
				if nm.length() < 2:
					_render({"msg": "Klan adı en az 2 harf olmalı", "ok": false})
					return
				if sim.P.gold < DB.CLAN_COST:
					return
				sim.P.gold -= DB.CLAN_COST
				if net.online():
					net.clan_cmd("create", nm)
				else:
					sim.P["clan"] = nm
					_render({"msg": "Klan kuruldu: " + nm, "ok": true})
			elif ca == "join":
				if net.online():
					net.clan_cmd("join", p[2])
				else:
					sim.P["clan"] = p[2]
					hud.add_chat("k", "Klan", Color("#ffe08a"), sim.P.name + " klana katıldı. Hoş geldin!")
					_render({"msg": "Klana katıldın: " + p[2], "ok": true})
			elif ca == "leave":
				if net.online():
					net.clan_cmd("leave")
				else:
					sim.P["clan"] = ""
					_render({"msg": "Klandan ayrıldın", "ok": true})
			return
		"mtab":
			mk_tab = int(p[1])
			if mk_tab == 2 and net.online():
				net.mk_list()
			_render({}, false)
			return
		"mt":
			m_tab = p[1]
			if m_tab == "klan" and net.online():
				net.clan_cmd("list")
			_render({}, false)
			return
		"cfg":
			var conf = false
			match p[1]:
				"q":
					cfg.q = "high" if cfg.q == "low" else "low"
					cfg["q_set"] = true
					view.set_quality(cfg.q == "low")
				"view":
					var z: float = float(cfg.get("zoom", 1.0))
					cfg["zoom"] = .8 if z > 1.1 else (1.0 if z < .9 else 1.3)
					_apply_view()
				"reset":
					conf = true
				"reset2":
					_wipe_save()
					sim.P = null
					hud.close_panel()
					sim.to_start()
					hud.set_playing(false)
					_show_menu()
					return
				_:
					cfg[p[1]] = not cfg.get(p[1], true)
					_apply_sound()
			_save_cfg()
			_render({"conf": conf})
			return
		"net":
			if p[1] == "on":
				cfg["server"] = hud.edit_text("srv").strip_edges()
				net.connect_to(cfg.server)
			else:
				cfg["server"] = ""
				net.disconnect_net()
			_save_cfg()
			sim.set_meta("net_status", net.status_text())
			_render({"msg": "Bağlanılıyor: " + Net.normalize(cfg.server) if cfg.server != "" else "Çok oyunculu kapatıldı", "ok": true})
			return
		"exp":
			save()
			var code = Marshalls.variant_to_base64(sim.save_dict())
			DisplayServer.clipboard_set(code)
			sim.set_meta("code", code)
			_render({"msg": "Kod kopyalandı. Kopyalanmadıysa aşağıdaki kutudan elle kopyala.", "ok": true})
			return
		"imp":
			var txt = hud.edit_text("imp").strip_edges()
			var s = Marshalls.base64_to_variant(txt) if txt != "" else null
			if Sim.valid_save(s):
				var fs := _free_slot()
				if fs < 0:
					_render({"msg": "Karakter yuvaları dolu (en fazla %d). Önce birini sil." % MAX_SLOTS, "ok": false})
					return
				save()
				_write_slot(fs, s)
				net.disconnect_net()
				hud.close_panel()
				sim.to_start()
				hud.set_playing(false)
				_show_menu()
				return
			_render({"msg": "Kod geçersiz", "ok": false})
			return
		"home":
			_to_start()
			return
	var r = sim.apply_cmd({"c": "act", "a": a})
	if r.get("close", false):
		_close()
		return
	_render(r)
