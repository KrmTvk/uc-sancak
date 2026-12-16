extends SceneTree
## İki istemcili çok oyunculu test: godot --headless --script tools/test_net.gd -- <ad> <sunucu>

var main
var f := 0
var nm := "A"
var chats := []

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	nm = a[0] if a.size() > 0 else "A"
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.cfg["server"] = a[1] if a.size() > 1 else "ws://127.0.0.1:8080"

var t0 := 0
func _process(_dt: float) -> bool:
	f += 1
	if t0 == 0:
		t0 = Time.get_ticks_msec()
	var ms := Time.get_ticks_msec() - t0
	OS.delay_msec(15)
	if f == 5:
		main.net.chat.connect(func(n, b, m, ch): chats.append(ch + ":" + n + ":" + m))
		main.hud.start_new.emit(nm, 0 if nm != "B" else 1, 0 if nm != "B" else 1, 0 if nm != "B" else 1, 0)
	if f > 5 and main.sim.P != null:
		main.sim.P.ivt = 999.0
		var a: float = f * .03 + (0.0 if nm == "A" else PI)
		main.sim.apply_cmd({"c": "move", "x": cos(a), "y": sin(a)})
	if ms > 4000 and f > 0 and not get_meta("c1", false):
		set_meta("c1", true)
		main.net.send_chat("merhaba ben " + nm)
		main.net.send_chat("irk " + nm, "r")
		if nm == "A":
			main.net.clan_cmd("create", "Bozkurtlar")
			var it: Dictionary = main.sim.mk_item_for("sil", 5, 2, 0, 0)
			main.net.mk_add(it, 777)
	if ms > 6000 and nm == "C" and not get_meta("c3", false):
		set_meta("c3", true)
		main.net.clan_cmd("join", "Bozkurtlar")
		main.sim.P.gold = 5000
		for l in main.net.listings.values():
			main.net.mk_buy(int(l.lid))
	if ms > 7500 and not get_meta("c4", false):
		set_meta("c4", true)
		main.net.send_chat("klan " + nm, "k")
	if ms > 4500 and not get_meta("c2", false):
		set_meta("c2", true)
		main.sim.apply_cmd({"c": "atk", "on": true})
		# A (İnsan) Börülerin 0. ongununu alır; B bunu sunucudan duymalı
		if nm == "A":
			main.sim.og_capture(main.sim.ong[0])
	if ms > 9000:
		var o = main.net.others.values()
		var vis := 0
		for k in main.view.nodes:
			if str(k).begins_with("net"):
				vis += 1
		print("MK ", nm, " gold=", main.sim.P.gold, " clan=", main.sim.P.get("clan", ""), " inv=", main.sim.P.inv.size(), " listings=", main.net.listings.size())
		print("NET ", nm, " state=", main.net.state, " others=", o.size(), " firstpos=", ([int(o[0].x), int(o[0].y), o[0].name, o[0].lv] if o.size() > 0 else []), " nodes=", vis, " chats=", chats, " og0=", main.sim.ong[0].own, " race_other=", (o[0].race if o.size() > 0 else -1))
		quit()
	return false
