class_name Net
extends Node
## Çok oyunculu bağlantı: sunucuya konumunu yollar, diğer oyuncuları ve sohbeti alır.
## Canavarlar ve ganimet şimdilik her oyuncunun kendi dünyasında; sunucu yalnızca oyuncuları ve sohbeti paylaştırır.

signal chat(name: String, ban: int, msg: String, ch: String)
signal market_changed
signal clan_changed(msg: String)
signal sys(msg: String)
signal status_changed

var sim: Sim
var ws: WebSocketPeer
var url := ""
var state := "off"        # off | connecting | on | error
var my_id := -1
var others := {}          # id -> oyuncu sözlüğü
var _st_t := 0.0
var _retry := 0.0
var _clock := 0.0
var listings := {}        # oyuncu pazarı: ilan no -> ilan
var clans := []           # sunucudaki klanlar

static func normalize(u: String) -> String:
	u = u.strip_edges()
	if u == "":
		return ""
	if u.begins_with("https://"):
		u = "wss://" + u.substr(8)
	elif u.begins_with("http://"):
		u = "ws://" + u.substr(7)
	elif not (u.begins_with("ws://") or u.begins_with("wss://")):
		u = "wss://" + u
	return u.trim_suffix("/")

func connect_to(u: String) -> void:
	disconnect_net()
	url = normalize(u)
	if url == "":
		return
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 18
	var err := ws.connect_to_url(url)
	state = "connecting" if err == OK else "error"
	status_changed.emit()

func disconnect_net() -> void:
	if ws:
		ws.close()
	ws = null
	state = "off"
	my_id = -1
	if sim != null:
		sim.set_meta("online", false)
	others.clear()
	status_changed.emit()

func online() -> bool:
	return state == "on"

func status_text() -> String:
	match state:
		"on":
			return "Bağlı · çevrimiçi " + str(others.size() + 1)
		"connecting":
			return "Bağlanıyor…"
		"error":
			return "Bağlantı kurulamadı, tekrar deneniyor"
	return "Kapalı"

func _send(m: Dictionary) -> void:
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(m))

func look_sig() -> String:
	var P = sim.P
	if P == null:
		return ""
	var e: Dictionary = P.eq
	var w = e.get("sil")
	return "%d|%d|%d|%d|%d|%s" % [1 if e.get("kas") != null else 0, e.zir.r if e.get("zir") != null else -1,
		int(w.get("p", 0)) if w != null else 0, P.cls, int(P.gen), String(w.get("vis", "")) if w != null else ""]

func _hello() -> void:
	var P = sim.P
	if P == null:
		return
	_send({"t": "hello", "name": P.name, "race": int(P.race), "ban": P.ban, "cls": P.cls, "look": look_sig(), "lv": P.lv, "x": P.x, "y": P.y, "f": P.face, "clan": String(P.get("clan", ""))})

## Ongun ele geçirme haberini sunucuya yollar (ırk savaşı herkes için ortak).
func send_og(i: int, r: int) -> void:
	if online():
		_send({"t": "og", "i": i, "r": r})

func send_act(a: String) -> void:
	_send({"t": "act", "a": a})

func send_chat(m: String, ch := "g") -> void:
	m = m.strip_edges()
	if m != "":
		_send({"t": "chat", "msg": m.substr(0, 120), "ch": ch})

## Tezgâhtaki eşyaların bir kopyası kayıtta tutulur. Sunucu yeniden başlayıp ilan
## kaybolursa (satılmadıysa) eşya çantaya geri döner, böylece hiçbir eşya kaybolmaz.
func _stall_drop(lid: int) -> void:
	if sim.P == null:
		return
	for e in sim.P.stall:
		if int(e.lid) == lid:
			sim.P.stall.erase(e)
			sim.events.append(["save", {}])
			return

func _stall_check() -> void:
	if sim.P == null or sim.P.stall.is_empty():
		return
	var ids := {}
	for l in listings.values():
		if String(l.seller) == sim.P.name and int(l.race) == int(sim.P.race) and l.it is Dictionary:
			ids[String(l.it.get("id", ""))] = true
	var back := 0
	for e in sim.P.stall.duplicate():
		if not ids.has(String(e.it.get("id", ""))):
			sim.P.stall.erase(e)
			sim.P.inv.append(e.it)
			back += 1
	if back > 0:
		sim.events.append(["save", {}])
		sys.emit("Sunucu yenilendi: tezgâhındaki " + str(back) + " eşya çantana geri döndü")

func clan_cmd(a: String, nm := "") -> void:
	_send({"t": "clan", "a": a, "name": nm})

func mk_list() -> void:
	_send({"t": "mk_list"})

func mk_add(it: Dictionary, price: int) -> void:
	_send({"t": "mk_add", "it": it, "price": price})

func mk_del(lid: int) -> void:
	_send({"t": "mk_del", "lid": lid})

func mk_buy(lid: int) -> void:
	_send({"t": "mk_buy", "lid": lid})

func _send_state() -> void:
	var P = sim.P
	if P == null:
		return
	_send({"t": "st", "x": snappedf(P.x, .1), "y": snappedf(P.y, .1), "f": snappedf(P.face, .01), "mv": P.get("moving", 0), "hp": int(P.hp), "mhp": int(P.st.maxHp),
		"lv": P.lv, "mnt": P.mount, "dg": sim.dg != null, "look": look_sig()})

func _add(p: Dictionary) -> void:
	var id := int(p.id)
	if id == my_id:
		return
	others[id] = {"id": id, "name": str(p.name), "race": clampi(int(p.get("race", 0)), 0, 1), "ban": clampi(int(p.ban), 0, 2), "cls": clampi(int(p.cls), 0, 2), "look": str(p.get("look", "")), "lv": int(p.get("lv", 1)), "clan": str(p.get("clan", "")),
		"x": float(p.x), "y": float(p.y), "f": float(p.f), "tx": float(p.x), "ty": float(p.y), "tf": float(p.f), "mv": 0, "hp": 1.0, "mhp": 1.0, "mnt": 0, "dg": 0, "act": "", "actT": -9.0}

func _handle(m) -> void:
	if not (m is Dictionary) or not m.has("t"):
		return
	match m.t:
		"welcome":
			my_id = int(m.id)
			others.clear()
			for p in m.players:
				_add(p)
			sys.emit("Sunucuya bağlandın. Çevrimiçi: " + str(others.size() + 1))
			sim.set_meta("online", true)
			if sim.P != null and m.has("clan"):
				sim.P["clan"] = str(m.clan)
			listings.clear()
			mk_list()
			var og = m.get("og")
			if og is Array and sim.P != null:
				for i in og.size():
					sim.set_ongun(i, clampi(int(og[i]), 0, 1), false)
			status_changed.emit()
		"join":
			_add(m.p)
			status_changed.emit()
		"leave":
			others.erase(int(m.id))
			status_changed.emit()
		"look":
			if others.has(int(m.id)):
				others[int(m.id)].look = str(m.look)
		"act":
			if others.has(int(m.id)):
				others[int(m.id)].act = str(m.a)
				others[int(m.id)].actT = _clock
		"snap":
			for e in m.p:
				var id := int(e[0])
				if not others.has(id):
					continue
				var o: Dictionary = others[id]
				o.tx = float(e[1])
				o.ty = float(e[2])
				o.tf = float(e[3])
				o.mv = int(e[4])
				o.hp = float(e[5])
				o.mhp = maxf(1.0, float(e[6]))
				o.lv = int(e[7])
				o.mnt = int(e[8])
				o.dg = int(e[9])
		"og":
			if sim.P != null:
				var i := int(m.i)
				var r := clampi(int(m.r), 0, 1)
				if i >= 0 and i < sim.ong.size() and int(sim.ong[i].own) != r:
					sim.set_ongun(i, r, false)
					sys.emit(str(m.get("name", "Biri")) + ", " + str(sim.ong[i].name) + " ongununu " + DB.RACES[r].pl + "a kazandırdı")
		"chat":
			chat.emit(str(m.name), clampi(int(m.ban), 0, 2), str(m.msg), str(m.get("ch", "g")))
		"pclan":
			if others.has(int(m.id)):
				others[int(m.id)].clan = str(m.clan)
		"clans":
			clans = m.list if m.list is Array else []
			clan_changed.emit("")
		"clan_ok":
			if sim.P != null:
				sim.P["clan"] = str(m.name)
				sim.events.append(["save", {}])
			clan_changed.emit(("Klan: " + str(m.name)) if str(m.name) != "" else "Klandan ayrıldın")
			clan_cmd("list")
		"clan_err":
			clan_changed.emit(str(m.msg))
		"mk_all":
			listings.clear()
			for l in m.list:
				listings[int(l.lid)] = l
			_stall_check()
			market_changed.emit()
		"mk_new", "mk_ok":
			listings[int(m.l.lid)] = m.l
			if m.t == "mk_ok" and sim.P != null:
				sim.P.stall.append({"lid": int(m.l.lid), "it": m.l.it})
				sim.events.append(["save", {}])
			market_changed.emit()
		"mk_gone":
			listings.erase(int(m.lid))
			market_changed.emit()
		"mk_back":
			listings.erase(int(m.lid))
			_stall_drop(int(m.lid))
			if sim.P != null and m.it is Dictionary:
				sim.P.inv.append(m.it)
				sim.events.append(["save", {}])
			market_changed.emit()
		"mk_err":
			if sim.P != null and m.get("it") is Dictionary:
				sim.P.inv.append(m.it)
			sys.emit(str(m.msg))
			market_changed.emit()
		"mk_got":
			listings.erase(int(m.lid))
			if sim.P != null and m.it is Dictionary:
				sim.P.gold -= int(m.price)
				sim.P.inv.append(m.it)
				sim.events.append(["save", {}])
				sys.emit(str(m.it.get("name", "Eşya")) + " alındı (" + str(m.seller) + ", " + U.fmt(int(m.price)) + " altın)")
			market_changed.emit()
		"mk_sold":
			listings.erase(int(m.lid))
			_stall_drop(int(m.lid))
			if sim.P != null:
				sim.P.gold += int(m.price)
				sim.events.append(["save", {}])
				sys.emit("Tezgâhında satıldı: " + str(m.name) + " → " + str(m.buyer) + " (+" + U.fmt(int(m.price)) + " altın)")
			market_changed.emit()
		"mk_paid":
			if sim.P != null:
				sim.P.gold += int(m.gold)
				sim.events.append(["save", {}])
				sys.emit("Sen yokken tezgâhında satılanlar: +" + U.fmt(int(m.gold)) + " altın")
				for nm in m.get("names", []):
					for e in sim.P.stall:
						if String(e.it.get("name", "")) == String(nm):
							sim.P.stall.erase(e)
							break
		"sys":
			sys.emit(str(m.msg))
		"full":
			sys.emit("Sunucu dolu, sonra tekrar dene.")

func _process(dt: float) -> void:
	_clock += dt
	for id in others:
		var o: Dictionary = others[id]
		var k := minf(1.0, dt * 10.0)
		if absf(o.tx - o.x) > 600 or absf(o.ty - o.y) > 600:
			o.x = o.tx
			o.y = o.ty
		o.x += (o.tx - o.x) * k
		o.y += (o.ty - o.y) * k
		o.f = lerp_angle(o.f, o.tf, k)
	if ws == null:
		if url != "" and state == "error":
			_retry -= dt
			if _retry <= 0:
				connect_to(url)
		return
	ws.poll()
	var rs := ws.get_ready_state()
	if rs == WebSocketPeer.STATE_OPEN:
		if state != "on":
			state = "on"
			_hello()
			status_changed.emit()
		while ws.get_available_packet_count() > 0:
			_handle(JSON.parse_string(ws.get_packet().get_string_from_utf8()))
		_st_t -= dt
		if _st_t <= 0:
			_st_t = .1
			_send_state()
	elif rs == WebSocketPeer.STATE_CLOSED:
		ws = null
		others.clear()
		my_id = -1
		state = "error"
		sim.set_meta("online", false)
		_retry = 6.0
		status_changed.emit()

func act_recent(o: Dictionary) -> bool:
	return _clock - float(o.actT) < .05

func clock() -> float:
	return _clock
