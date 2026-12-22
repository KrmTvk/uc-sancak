class_name Game
extends Node3D
## Üç Sancak 3D: oyun döngüsü (dünya, oyuncu, canavarlar, dövüş, beceriler, ganimet, görev, kayıt)

signal changed   # arayüz yenilensin

const SAVE := "save3d"
const SETS := "settings3d"
const PR := .45   # oyuncu çarpışma yarıçapı

var land: Land
var rig: CamRig
var hud: Hud
var world: Node3D
var sun: DirectionalLight3D
var wenv: WorldEnvironment
var headless := false
var snd: Snd
var step_t := 0.0

var P := {}
var S := {}                 # hesaplanmış değerler
var pact: Actor
var pnode: Node3D
var mobs: Array = []
var npcs: Array = []
var projs: Array = []
var zones: Array = []
var pend: Array = []        # zamanlanmış darbeler
var floats: Array = []      # uçan yazılar (HUD çizer)
var settings := {"cam": "orbit", "shadow": true, "quality": 1, "dmgnum": true, "sfx": true, "music": true}
var started := false
var ui_block := false       # panel açıkken dünya durmaz, sadece girişler kapanır

var move_in := Vector2.ZERO
var key_in := Vector2.ZERO
var auto_atk := false
var chase := false
var queued := -1
var lock_t := 0.0           # animasyon kilidi (saldırı/beceri sırasında yürümez)
var atk_cd := 0.0
var combo := 0
var dash := {}              # hücum/sıçrama hareketi
var t_now := 0.0
var last_hurt := -99.0
var save_t := 0.0
var tree_t := 0.0
var tgt_ring: MeshInstance3D
var auto_path := PackedVector2Array()   # göreve otomatik yürüme
var near_npc = null
var shop := []
var rng := RandomNumberGenerator.new()

# ================= kurulum =================
func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	rng.randomize()
	_load_settings()
	snd = Snd.new()
	add_child(snd)
	land = Land.new()
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	_env()
	if not headless:
		land.build(world, settings.shadow)
	rig = CamRig.new()
	rig.land = land
	add_child(rig)
	_ring()
	_spawn_npcs()
	for c in land.camps:
		for i in int(c.n):
			mobs.append(_spawn_mob(c))
	hud = Hud.new()
	hud.g = self
	add_child(hud)
	apply_settings()
	if has_save():
		hud.show_start(true)
	else:
		hud.show_start(false)

func _env() -> void:
	wenv = WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(.32, .52, .82)
	sm.sky_horizon_color = Color(.78, .82, .84)
	sm.ground_horizon_color = Color(.62, .66, .6)
	sm.ground_bottom_color = Color(.3, .34, .3)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.72, .78, .9)
	e.ambient_light_energy = .55
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.fog_enabled = true
	e.fog_light_color = Color(.74, .8, .86)
	e.fog_density = .0028
	e.fog_sky_affect = .25
	wenv.environment = e
	add_child(wenv)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 1.1
	sun.light_color = Color(1, .96, .88)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 48.0
	sun.shadow_bias = .06
	sun.shadow_normal_bias = 1.2
	add_child(sun)

func _ring() -> void:
	tgt_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = .78
	tm.outer_radius = .95
	tm.rings = 32
	tm.ring_segments = 6
	tgt_ring.mesh = tm
	tgt_ring.scale = Vector3(1, .08, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, .25, .2, .85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tgt_ring.material_override = m
	tgt_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tgt_ring.visible = false
	add_child(tgt_ring)

func apply_settings() -> void:
	rig.set_mode(settings.cam)
	snd.sfx_on = settings.sfx
	if not headless:
		snd.set_music(settings.music)
	var gr := world.get_node_or_null("Grass0")
	if gr:
		gr.multimesh.visible_instance_count = [1400, 3200, -1][clampi(int(settings.quality), 0, 2)]
	sun.shadow_enabled = settings.shadow
	var q: int = settings.quality
	var vp := get_viewport()
	vp.scaling_3d_scale = [.55, .75, 1.0][clampi(q, 0, 2)]
	vp.msaa_3d = Viewport.MSAA_2X if q >= 2 else Viewport.MSAA_DISABLED
	sun.directional_shadow_max_distance = [30.0, 44.0, 60.0][clampi(q, 0, 2)]
	_save_settings()

func _load_settings() -> void:
	if Store.has(SETS):
		var d = JSON.parse_string(Store.read(SETS))
		if d is Dictionary:
			for k in d:
				settings[k] = d[k]
	settings.quality = int(settings.quality)

func _save_settings() -> void:
	Store.write(SETS, JSON.stringify(settings))

# ================= karakter =================
func has_save() -> bool:
	return Store.has(SAVE)

func new_char(race: int, ci: int, nm: String) -> void:
	P = {"race": race, "cls": ci, "name": nm, "lv": 1, "xp": 0, "gold": 40, "x": land.spawn[race].x, "z": land.spawn[race].y,
		"yaw": PI if race == 0 else 0.0, "skl": [1, 0, 0, 0], "sp": 0, "eq": {}, "bag": [], "pots": [D.START_POT, 3], "mats": {}, "q": 0, "qn": 0, "kills": 0, "tut": 0, "qa": 0}
	P.eq["silah"] = make_item("silah", 1, 0)
	P.eq["zirh"] = make_item("zirh", 1, 0)
	_begin()
	hud.toast("Hoş geldin, " + nm + "! " + D.RACES[race].lord + " seni bekliyor.", Color(1, .85, .4))

func load_game() -> bool:
	var d = JSON.parse_string(Store.read(SAVE))
	if not (d is Dictionary) or not d.has("cls"):
		return false
	P = d
	for k in ["race", "cls", "lv", "xp", "gold", "sp", "q", "qn", "kills"]:
		P[k] = int(P.get(k, 0))
	P["tut"] = int(P.get("tut", 9))
	P["qa"] = int(P.get("qa", 1))
	var sk: Array = P.get("skl", [1, 0, 0, 0])
	P.skl = sk.map(func(v): return int(v))
	P.pots = (P.get("pots", [3, 2]) as Array).map(func(v): return int(v))
	for it in P.bag:
		_fix_item(it)
	for k in P.eq:
		_fix_item(P.eq[k])
	_begin()
	return true

func _fix_item(it: Dictionary) -> void:
	for k in ["lv", "rar", "atk", "def", "hp", "mp", "spd", "price"]:
		if it.has(k):
			it[k] = int(it[k])

func save_game() -> void:
	if not started:
		return
	P.x = pnode.position.x
	P.z = pnode.position.z
	P.yaw = pnode.rotation.y
	Store.write(SAVE, JSON.stringify(P))

func delete_save() -> void:
	if has_save():
		Store.remove(SAVE)

func _begin() -> void:
	var c := D.cls(P.cls)
	if pnode:
		pnode.queue_free()
	pnode = Node3D.new()
	pnode.name = "Player"
	world.add_child(pnode)
	pact = Actor.new()
	pnode.add_child(pact)
	dress(pact, P.race, P.cls)
	var p := land.resolve(Vector2(float(P.x), float(P.z)), PR)
	pnode.position = land.pos3(p)
	pnode.rotation.y = float(P.yaw)
	rig.yaw = float(P.yaw) + PI
	rig.top_yaw = PI if P.race == 0 else 0.0
	rig.target = pnode.position
	# önceki karakterden kalanları temizle
	queued = -1
	auto_path.clear()
	chase = false
	auto_atk = false
	lock_t = 0.0
	atk_cd = 0.0
	dash = {}
	pend.clear()
	zones.clear()
	floats.clear()
	for pj in projs:
		if is_instance_valid(pj.n):
			pj.n.queue_free()
	projs.clear()
	for m in mobs:
		if m.state == "chase":
			m.state = "return"
	P["dead"] = false
	P["cds"] = [0.0, 0.0, 0.0, 0.0]
	P["dodge_cd"] = 0.0
	P["pot_cd"] = 0.0
	P["buff_t"] = 0.0
	P["shield_t"] = 0.0
	P["inv_t"] = 0.0
	P["tgt"] = -1
	_unlock_skills(false)
	calc()
	P["hp"] = S.hp
	P["mp"] = S.mp
	_restock()
	started = true
	hud.start_game()
	changed.emit()

## Karakter modelini giydir (oyunda ve çanta önizlemesinde aynı)
func dress(a: Actor, race: int, ci: int) -> void:
	var c := D.cls(ci)
	a.setup("res://assets/chars/" + c.model + ".glb", .78 if race == 0 else .7)
	if c.model == "Rogue":
		a.hide_mesh("Knife_Offhand")
	if race == 1:
		a.tint(Color(.55, 1.05, .5), "Head")
		a.tint(Color(.62, 1.0, .58), "Arm")

## Nadir ve üstü silahlar kalite renginde parlar
func gear_glow(a: Actor) -> void:
	var w = P.eq.get("silah")
	var r: int = w.rar if w != null else 0
	for m in a.meshes:
		var nm := String(m.name)
		if not (nm.contains("Sword") or nm.contains("Crossbow") or nm.contains("Staff")):
			continue
		m.visible = w != null
		var mat := m.get_active_material(0)
		if mat is StandardMaterial3D:
			var mm: StandardMaterial3D = mat.duplicate()
			mm.emission_enabled = r >= 2
			mm.emission = D.rar_col(r)
			mm.emission_energy_multiplier = .12 * r
			m.set_surface_override_material(0, mm)

func calc() -> void:
	var c := D.cls(P.cls)
	var lv: int = P.lv
	S = {"hp": c.hp + c.hp_lv * (lv - 1), "mp": c.mp + c.mp_lv * (lv - 1), "atk": c.atk + c.atk_lv * (lv - 1), "def": c.def + c.def_lv * (lv - 1), "spd": 6.2, "crit": .1}
	if P.race == 1:
		S.spd *= 1.05
		S.crit += .03
	else:
		S.hp *= 1.06
	var spdp := 0.0
	for k in P.eq:
		var it: Dictionary = P.eq[k]
		S.atk += it.get("atk", 0)
		S.def += it.get("def", 0)
		S.hp += it.get("hp", 0)
		S.mp += it.get("mp", 0)
		spdp += it.get("spd", 0)
	S.spd *= 1.0 + spdp / 100.0
	if float(P.get("buff_t", 0)) > 0.0:
		S.atk *= 1.3 + .05 * (P.skl[3] - 1)
	S.hp = int(round(S.hp))
	S.mp = int(round(S.mp))
	S.atk = int(round(S.atk))
	S.def = int(round(S.def))
	if pact and not headless:
		gear_glow(pact)
	if P.has("hp"):
		P.hp = minf(P.hp, S.hp)
		P.mp = minf(P.mp, S.mp)

func power_of(it: Dictionary) -> float:
	return it.get("atk", 0) * 2.0 + it.get("def", 0) * 1.6 + it.get("hp", 0) * .18 + it.get("mp", 0) * .12 + it.get("spd", 0) * 1.5

# ================= eşyalar =================
const PREF := ["", "Sağlam ", "Usta İşi ", "Kahraman ", "Efsanevi "]
func make_item(slot: String, lv: int, rar: int) -> Dictionary:
	var m: float = D.RAR[rar].m
	var it := {"slot": slot, "lv": lv, "rar": rar}
	var tier := clampi((lv - 1) / 3, 0, 2)
	match slot:
		"silah":
			it.atk = int(round((4 + lv * 2.2) * m))
			it.name = PREF[rar] + D.WNAMES[D.cls(P.cls).id][tier]
		"zirh":
			it.def = int(round((3 + lv * 1.4) * m))
			it.hp = int(round((10 + lv * 6) * m))
			it.name = PREF[rar] + D.ANAMES.zirh[tier]
		"kask":
			it.def = int(round((2 + lv * 1.0) * m))
			it.hp = int(round((4 + lv * 3) * m))
			it.name = PREF[rar] + D.ANAMES.kask[tier]
		"cizme":
			it.def = int(round((1 + lv * .7) * m))
			it.spd = 3 + rar * 2
			it.name = PREF[rar] + D.ANAMES.cizme[tier]
		"kolye":
			it.hp = int(round((8 + lv * 5) * m))
			it.mp = int(round((6 + lv * 4) * m))
			it.atk = int(round(lv * .6 * m))
			it.name = PREF[rar] + D.ANAMES.kolye[tier]
	it.price = int(round((6 + lv * 4) * m * m))
	return it

func roll_rar(boss := false) -> int:
	var r := rng.randf()
	if boss:
		return 4 if r < .12 else (3 if r < .5 else 2)
	if r < .006: return 4
	if r < .03: return 3
	if r < .12: return 2
	if r < .4: return 1
	return 0

func add_item(it: Dictionary) -> bool:
	if P.bag.size() >= D.BAG:
		P.gold += it.price
		hud.toast("Çanta dolu! " + it.name + " satıldı (+" + str(it.price) + " altın)", Color(1, .6, .4))
		return false
	P.bag.append(it)
	snd.play("loot", -4.0)
	hud.toast("Eşya: " + it.name, D.rar_col(it.rar))
	changed.emit()
	return true

func equip(i: int) -> void:
	if i < 0 or i >= P.bag.size():
		return
	var it: Dictionary = P.bag[i]
	if it.lv > P.lv:
		hud.toast("Bu eşya için seviyen yetmiyor (Lv." + str(it.lv) + ")", Color(1, .5, .4))
		return
	var old = P.eq.get(it.slot)
	P.eq[it.slot] = it
	if int(P.get("tut", 9)) == 4:
		P.tut = 9
	P.bag.remove_at(i)
	if old != null:
		P.bag.insert(i, old)
	calc()
	pact.play_once("Interact", 1.6)
	snd.play("equip", -3.0)
	changed.emit()
	save_game()

func unequip(slot: String) -> void:
	if not P.eq.has(slot) or P.bag.size() >= D.BAG:
		return
	P.bag.append(P.eq[slot])
	P.eq.erase(slot)
	calc()
	changed.emit()

func sell(i: int) -> void:
	if i < 0 or i >= P.bag.size():
		return
	var it: Dictionary = P.bag[i]
	P.gold += it.price
	P.bag.remove_at(i)
	snd.play("coin", -4.0)
	hud.toast(it.name + " satıldı +" + str(it.price) + " altın", Color(1, .85, .4))
	changed.emit()

func sell_junk() -> int:
	var tot := 0
	for i in range(P.bag.size() - 1, -1, -1):
		var it: Dictionary = P.bag[i]
		var cur = P.eq.get(it.slot)
		if it.rar == 0 or (cur != null and power_of(it) < power_of(cur) * .8 and it.rar <= 1):
			tot += int(it.price)
			P.bag.remove_at(i)
	P.gold += tot
	if tot > 0:
		snd.play("coin", -4.0)
	changed.emit()
	return tot

func _restock() -> void:
	shop.clear()
	var lv: int = P.lv
	for s in ["silah", "zirh", "kask", "cizme", "kolye"]:
		var it := make_item(s, lv, 1)
		it.price = int(it.price * 4)
		shop.append(it)

func buy(i: int) -> void:
	if i < 0 or i >= shop.size():
		return
	var it: Dictionary = shop[i]
	if P.gold < it.price:
		hud.toast("Altının yetmiyor", Color(1, .5, .4))
		return
	if P.bag.size() >= D.BAG:
		hud.toast("Çanta dolu", Color(1, .5, .4))
		return
	P.gold -= it.price
	var cp := it.duplicate()
	cp.price = int(it.price / 4)
	P.bag.append(cp)
	shop.remove_at(i)
	snd.play("coin", -4.0)
	hud.toast("Satın alındı: " + it.name, D.rar_col(it.rar))
	changed.emit()

func buy_pot(k: int, n: int) -> void:
	var cost := D.POT_PRICE * n * (1 if k == 0 else 1)
	if P.gold < cost:
		hud.toast("Altının yetmiyor", Color(1, .5, .4))
		return
	P.gold -= cost
	P.pots[k] += n
	snd.play("coin", -4.0)
	changed.emit()

# ================= NPC =================
func _spawn_npcs() -> void:
	for d in land.npcs:
		var n := Node3D.new()
		world.add_child(n)
		n.position = land.pos3(d.p)
		n.rotation.y = d.ry
		var a := Actor.new()
		n.add_child(a)
		if not headless:
			a.setup("res://assets/chars/" + d.model + ".glb", .8 if d.race == 0 else .72)
			if d.role == "bey":
				a.hide_mesh("Mug")
			elif d.role == "demirci":
				a.hide_mesh("Hat")
				a.hide_mesh("Mug")
			if d.race == 1:
				a.tint(Color(.55, 1.05, .5), "Head")
				a.tint(Color(.62, 1.0, .58), "Arm")
			if d.model == "Rogue":
				a.hide_mesh("Knife_Offhand")
			a.play_base(d.base)
		npcs.append({"d": d, "node": n, "actor": a, "p": d.p})

func npc_mark(n: Dictionary) -> String:
	if not started or int(n.d.race) != int(P.race) or n.d.role != "bey":
		return ""
	if P.q >= D.QUESTS.size():
		return ""
	return "?" if quest_ready() else ("!" if int(P.qa) == 0 else "")

func talk(n: Dictionary) -> void:
	var d: Dictionary = n.d
	if d.role != "koylu":
		n.actor.play_once("Interact")
	var face := pnode.position.direction_to(n.node.position)
	pnode.rotation.y = atan2(face.x, face.z)
	if int(d.race) != int(P.race):
		hud.dialog(d.name, "Yabancı! Bu ocakta sana ekmek de su da yok. Yoluna git.", [])
		return
	match d.role:
		"bey":
			_talk_bey(d)
		"koylu":
			hud.dialog(d.name, D.CHAT[int(d.race)][int(d.say) % D.CHAT[int(d.race)].size()], [])
		"aktar":
			hud.open_shop("aktar", d.name)
		"demirci":
			hud.open_shop("demirci", d.name)

func _talk_bey(d: Dictionary) -> void:
	if int(P.get("tut", 9)) <= 2:
		P.tut = 3
	if P.q >= D.QUESTS.size():
		hud.dialog(d.name, "Ovalar senin sayende güvende. Yakında yeni yollar açılacak.", [])
		return
	var q: Dictionary = D.QUESTS[P.q]
	if q.k == "talk" or quest_ready():
		var r := _quest_reward(q)
		var txt: String = q.say if q.k == "talk" else "Aferin! Sözünü tuttun."
		txt += "\n\n" + r
		if P.q < D.QUESTS.size() and D.QUESTS[P.q].k != "talk":
			txt += "\n\n" + D.QUESTS[P.q].say + "\n\nYeni görev: " + D.QUESTS[P.q].t
		hud.dialog(d.name, txt, [])
		return
	if int(P.qa) == 0:
		P.qa = 1
		changed.emit()
	var minlv := int(q.get("minlv", 0))
	var extra := ""
	if minlv > P.lv:
		extra = "\n\n(Bu görev Lv." + str(minlv) + " ve üstü canavarları sayar.)"
	hud.dialog(d.name, q.say + extra + "\n\nGörev: " + q.t + "  (" + str(quest_count()) + "/" + str(q.n) + ")", [])

func quest_count() -> int:
	if P.q >= D.QUESTS.size():
		return 0
	var q: Dictionary = D.QUESTS[P.q]
	if q.k == "mat":
		return mini(int(P.mats.get(q.m, 0)), int(q.n))
	return mini(int(P.qn), int(q.n))

func quest_ready() -> bool:
	if P.q >= D.QUESTS.size():
		return false
	var q: Dictionary = D.QUESTS[P.q]
	if int(P.qa) == 0:
		return false
	if q.k == "talk":
		return true
	return quest_count() >= int(q.n)

## İlk adımlar: sırayla tek satırlık ipucu; yapılınca sonrakine geçer
var tut_mv := 0.0
func tut_text() -> String:
	match int(P.get("tut", 9)):
		0: return "Sol alttaki çubukla yürü"
		1: return "Ekranın boş yerinde parmağını kaydır: kamera döner"
		2: return D.RACES[P.race].lord + " ile konuş (görev kutusuna dokunursan kendisi yürür)"
		3: return "Köyden çık, bir kurda yaklaş ve Saldır'a bas; hedefe kendisi koşar"
		4: return "Yeni eşyan var: çantayı aç, eşyaya dokun ve Kuşan'a bas"
	return ""

func _upd_tut() -> void:
	match int(P.get("tut", 9)):
		0:
			if tut_mv > 5.0: _tut_next()
		1:
			if rig.mode != "orbit" or rig.dragged > 90.0: _tut_next()
		3:
			if int(P.kills) > 0: _tut_next()
		4:
			if P.bag.is_empty() and int(P.kills) > 12: _tut_next()

func _tut_next() -> void:
	P.tut += 1
	snd.play("ui")

## Görevin gidilecek yeri: köyün beyi ya da en yakın uygun kamp
func quest_goal():
	if P.q >= D.QUESTS.size():
		return null
	var q: Dictionary = D.QUESTS[P.q]
	if q.k == "talk" or int(P.qa) == 0 or quest_ready():
		for n in npcs:
			if n.d.role == "bey" and int(n.d.race) == int(P.race):
				return n.p
		return null
	var best = null
	var bd := 1e9
	for c in land.camps:
		var okc: bool = c.type == q.m if q.k == "kill" else D.MOBS[c.type].get("drop", "") == q.m
		if not okc or int(c.lv) + 1 < int(q.get("minlv", 0)):
			continue
		var d: float = c.c.distance_to(ppos())
		if d < bd:
			bd = d
			best = c.c
	return best

func go_quest() -> void:
	if P.dead:
		return
	if not auto_path.is_empty():
		auto_path.clear()
		return
	var to = quest_goal()
	if to == null:
		return
	auto_atk = false
	queued = -1
	auto_path = land.path(ppos(), to)
	if auto_path.is_empty():
		hud.toast("Yol bulunamadı", Color(1, .7, .5))

func _quest_reward(q: Dictionary) -> String:
	if q.k == "mat":
		P.mats[q.m] = int(P.mats.get(q.m, 0)) - int(q.n)
	P.gold += int(q.g)
	var txt := "Ödül: " + str(q.g) + " altın, " + str(q.xp) + " tecrübe"
	if int(q.item) > 0:
		var slots := ["silah", "zirh", "kask", "cizme", "kolye"]
		var it := make_item(slots[rng.randi() % slots.size()] if P.q != 0 else "kask", P.lv, int(q.item))
		add_item(it)
		txt += ", " + it.name
	P.q += 1
	P.qn = 0
	gain_xp(int(q.xp))
	changed.emit()
	save_game()
	return txt

# ================= canavarlar =================
func _spawn_mob(c: Dictionary) -> Dictionary:
	var def: Dictionary = D.MOBS[c.type]
	var m := {"type": c.type, "camp": c.id, "def": def, "node": null, "actor": null, "dead": false}
	if not headless:
		var n := Node3D.new()
		world.add_child(n)
		var a := Actor.new()
		n.add_child(a)
		a.setup("res://assets/animals/" + def.model + ".glb", def.sc)
		if def.has("tint"):
			a.tint(def.tint)
		m.node = n
		m.actor = a
	_reset_mob(m, true)
	return m

## Canavar adının rengi: bize göre güçlüyse kızıl, zayıfsa yeşilimsi
func mob_col(m: Dictionary) -> Color:
	if m.def.get("passive", false):
		return Color(.75, .9, 1)
	if m.def.get("boss", false):
		return Color(1, .65, .3)
	var df: int = int(m.lv) - int(P.get("lv", 1))
	return Color(1, .5, .42) if df > 2 else (Color(1, .97, .9) if df >= -2 else Color(.62, .85, .6))

func _reset_mob(m: Dictionary, first: bool) -> void:
	var c: Dictionary = land.camps[m.camp]
	var def: Dictionary = m.def
	var boss: bool = def.get("boss", false)
	var lv: int = int(c.lv) + (0 if boss else rng.randi_range(0, 1))
	var p: Vector2 = c.c
	for t in 12:
		var q: Vector2 = c.c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(c.r)
		if not land.blocked(q, def.r):
			p = q
			break
	m.lv = lv
	m.mx = int(def.hp * (1.0 + .38 * (lv - 1)))
	m.hp = m.mx
	m.atk = def.atk * (1.0 + .23 * (lv - 1))
	m.armor = def.def + lv * .8
	m.pos = p
	m.home = p
	m.state = "idle"
	m.t = rng.randf_range(.5, 4.0)
	m.acd = 0.0
	m.yaw = rng.randf() * TAU
	m.dead = false
	m.dead_t = 0.0
	m.stun = 0.0
	m.slow = 0.0
	m.slowv = 1.0
	m.wp = p
	m.flee = 0.0
	m.hurt_t = -99.0
	if m.node:
		m.node.visible = true
		m.node.position = land.pos3(p)
		m.node.rotation.y = m.yaw
		m.actor.revive()
		if not first:
			m.node.scale = Vector3.ONE * .01
			var tw := create_tween()
			tw.tween_property(m.node, "scale", Vector3.ONE, .45).set_trans(Tween.TRANS_BACK)

func mob_alive(i: int) -> bool:
	return i >= 0 and i < mobs.size() and not mobs[i].dead

func _upd_mob(i: int, dt: float) -> void:
	var m: Dictionary = mobs[i]
	var def: Dictionary = m.def
	if m.dead:
		m.dead_t -= dt
		if m.dead_t <= 0.0:
			var c: Dictionary = land.camps[m.camp]
			if ppos().distance_to(c.c) > 14.0 or m.dead_t < -20.0:
				_reset_mob(m, false)
		return
	m.acd = maxf(0.0, m.acd - dt)
	if m.slow > 0.0:
		m.slow -= dt
		if m.slow <= 0.0:
			m.slowv = 1.0
	if m.stun > 0.0:
		m.stun -= dt
		_mob_vis(m, 0.0)
		return
	var pp := ppos()
	var d: float = m.pos.distance_to(pp)
	var spd: float = def.spd * m.slowv
	var mv := 0.0
	var passive: bool = def.get("passive", false)
	match m.state:
		"idle":
			m.t -= dt
			if m.t <= 0.0:
				var c: Dictionary = land.camps[m.camp]
				m.wp = c.c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(c.r)
				m.state = "walk"
			if not passive and not P.dead and d < float(def.aggro) and _can_aggro(m):
				_aggro(m)
		"walk":
			mv = _mob_step(m, m.wp, spd * .32, dt)
			if m.pos.distance_to(m.wp) < .5:
				m.state = "idle"
				m.t = rng.randf_range(2.0, 5.0)
			if not passive and not P.dead and d < float(def.aggro) and _can_aggro(m):
				_aggro(m)
		"flee":
			m.flee -= dt
			var away: Vector2 = m.pos + (m.pos - pp).normalized() * 6.0
			mv = _mob_step(m, away, spd, dt)
			if m.flee <= 0.0:
				m.state = "return"
		"chase":
			if P.dead or m.pos.distance_to(m.home) > 30.0 or land.town_at(pp, 1.5) >= 0:
				m.state = "return"
			elif d > float(def.range) + PR + .1:
				mv = _mob_step(m, pp, spd, dt)
			else:
				var push := Vector2.ZERO
				for o in mobs:
					if o == m or o.dead or o.camp != m.camp:
						continue
					var od: Vector2 = m.pos - o.pos
					var need: float = (m.def.r + o.def.r) * 1.25
					if od.length() < need and od.length() > .01:
						push += od.normalized() * (need - od.length())
				if push.length() > .05:
					m.pos = land.resolve(m.pos + push * minf(1.0, dt * 4.0), m.def.r)
				m.yaw = lerp_angle(m.yaw, atan2(pp.x - m.pos.x, pp.y - m.pos.y), clampf(dt * 10.0, 0, 1))
				if m.acd <= 0.0:
					m.acd = def.acd
					if m.actor:
						m.actor.play_once("Attack", 1.25)
					var mi := i
					pend.append({"t": .38, "f": func(): _mob_hit(mi)})
		"return":
			mv = _mob_step(m, m.home, spd * 1.15, dt)
			m.hp = minf(m.mx, m.hp + m.mx * dt * .5)
			if m.pos.distance_to(m.home) < 1.0:
				m.state = "idle"
				m.hp = m.mx
				m.t = rng.randf_range(1.0, 3.0)
	_mob_vis(m, mv / maxf(dt, .0001))

func _can_aggro(m: Dictionary) -> bool:
	# yeşil (çok düşük seviye) canavarlar saldırmaz
	return int(m.lv) >= int(P.lv) - 3 or m.def.get("boss", false)

func _aggro(m: Dictionary) -> void:
	if m.dead or m.def.get("passive", false):
		return
	if m.state != "chase":
		m.state = "chase"
		snd.play("growl", -7.0, .75 if m.def.get("boss", false) else (1.25 if m.type == "cakal" else 1.0), m.pos.distance_to(ppos()))
		# aynı kamptakiler de gelsin
		for o in mobs:
			if not o.dead and o.camp == m.camp and o != m and o.state in ["idle", "walk"] and o.pos.distance_to(m.pos) < 5.0:
				o.state = "chase"

func _mob_step(m: Dictionary, to: Vector2, spd: float, dt: float) -> float:
	var dir: Vector2 = to - m.pos
	var l := dir.length()
	if l < .05:
		return 0.0
	var step := minf(l, spd * dt)
	var np: Vector2 = m.pos + dir / l * step
	# diğer canavarlardan ayrış
	for o in mobs:
		if o == m or o.dead:
			continue
		var dd: Vector2 = np - o.pos
		var rr: float = m.def.r + o.def.r
		var ll := dd.length()
		if ll < rr and ll > .001:
			np += dd / ll * (rr - ll) * .5
	np = land.resolve(np, m.def.r)
	if land.town_at(np, 1.0) >= 0:
		np = m.pos
		if m.state == "chase":
			m.state = "return"
	var moved: float = np.distance_to(m.pos)
	m.yaw = lerp_angle(m.yaw, atan2(dir.x, dir.y), clampf(dt * 9.0, 0, 1))
	m.pos = np
	return moved

func _mob_vis(m: Dictionary, speed: float) -> void:
	if m.node == null:
		return
	# uzaktaki canavar çizilmez ve animasyonu durur (telefon yükü)
	var far: bool = m.pos.distance_to(ppos()) > 62.0
	if m.node.visible == far:
		m.node.visible = not far
		m.node.process_mode = Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT
	if far:
		return
	var y := land.h(m.pos.x, m.pos.y)
	m.node.position = Vector3(m.pos.x, y, m.pos.y)
	m.node.rotation.y = m.yaw
	if speed > m.def.spd * .6:
		m.actor.play_base("Gallop", speed / m.def.spd * 1.1)
	elif speed > .3:
		m.actor.play_base("Walk", maxf(.6, speed / 2.0))
	else:
		m.actor.play_base("Idle")

func _mob_hit(i: int) -> void:
	var m: Dictionary = mobs[i]
	if m.dead or P.dead or m.stun > 0.0:
		return
	if m.pos.distance_to(ppos()) > float(m.def.range) + PR + 1.0:
		return
	hurt_player(m.atk, m)

func hurt_player(atk: float, src) -> void:
	if P.dead:
		return
	if P.inv_t > 0.0:
		float_text(pnode.position + Vector3(0, 2.2, 0), "Kaçtı", Color(.7, .9, 1))
		return
	# zırh oranla azaltır: her zaman biraz acıtır, iyi zırh yine fark eder
	var dmg := maxf(1.0, atk * rng.randf_range(.85, 1.15) * 100.0 / (100.0 + S.def * 2.4))
	if P.shield_t > 0.0:
		dmg *= .5
	dmg = round(dmg)
	P.hp -= dmg
	last_hurt = t_now
	snd.play("hit2", -9.0, .8)
	float_text(pnode.position + Vector3(0, 2.2, 0), "-" + str(int(dmg)), Color(1, .35, .3))
	if not headless:
		pact.flash()
		if lock_t <= 0.0 and dash.is_empty() and rng.randf() < .35:
			pact.play_once("Hit_A", 1.4)
	if P.hp <= 0:
		_die()
	# saldırgan canavar hedefimiz değilse ve hedefimiz yoksa: onu hedefle
	if src != null and not mob_alive(P.tgt):
		P.tgt = mobs.find(src)
	# boş dururken saldırıya uğrarsa karşılık verir (yürürken karışmaz)
	if src != null and not P.dead and not auto_atk and _move_dir().length() < .01 and auto_path.is_empty() and mob_alive(P.tgt):
		auto_atk = true
	changed.emit()

func _die() -> void:
	auto_path.clear()
	P.hp = 0
	P.dead = true
	auto_atk = false
	chase = false
	queued = -1
	if pact:
		pact.play_death("Death_A")
	snd.play("dead", -3.0)
	hud.on_death()

func revive_town() -> void:
	var sp: Vector2 = land.spawn[P.race]
	pnode.position = land.pos3(sp)
	P.dead = false
	P.hp = S.hp * .6
	P.mp = S.mp * .6
	P.tgt = -1
	pact.revive()
	rig.target = pnode.position
	for m in mobs:
		if m.state == "chase":
			m.state = "return"
	hud.toast("Köyünde dirildin", Color(.8, .9, 1))
	changed.emit()

func kill_mob(i: int) -> void:
	var m: Dictionary = mobs[i]
	if m.dead:
		return
	m.dead = true
	m.hp = 0
	m.dead_t = float(land.camps[m.camp].resp)
	snd.play("yelp", -8.0, .6 if m.def.get("boss", false) else (1.2 if m.type == "cakal" else .95), m.pos.distance_to(ppos()))
	if m.actor:
		m.actor.play_death("Death")
		var mm := m
		var tw := create_tween()
		tw.tween_interval(2.6)
		tw.tween_property(m.node, "scale", Vector3.ONE * .01, .35)
		tw.tween_callback(func():
			if mm.dead and mm.node:
				mm.node.visible = false)
	var def: Dictionary = m.def
	# tecrübe: seviye farkına göre
	var diff := int(P.lv) - int(m.lv)
	var xf := clampf(1.0 - diff * .15, .15, 1.35)
	var xp := int(round(def.xp * (1.0 + .22 * (m.lv - 1)) * xf))
	var g := rng.randi_range(def.gold[0], def.gold[1]) + int(m.lv)
	P.gold += g
	P.kills += 1
	float_text(m_pos3(m) + Vector3(0, 1.6, 0), "+" + str(g) + " altın", Color(1, .85, .3), 1.1)
	gain_xp(xp)
	# malzeme
	if def.has("drop") and rng.randf() < .6:
		P.mats[def.drop] = int(P.mats.get(def.drop, 0)) + 1
		hud.toast("+1 " + D.MATS[def.drop].n, Color(D.MATS[def.drop].c))
	# eşya
	var boss: bool = def.get("boss", false)
	var chance := 1.0 if boss else (.16 if not def.get("passive", false) else .04)
	if rng.randf() < chance:
		var slots := ["silah", "zirh", "kask", "cizme", "kolye"]
		add_item(make_item(slots[rng.randi() % slots.size()], maxi(1, int(m.lv) + rng.randi_range(-1, 0)), roll_rar(boss)))
		if boss:
			add_item(make_item(slots[rng.randi() % slots.size()], int(m.lv), roll_rar(true)))
	# görev
	if P.q < D.QUESTS.size():
		var q: Dictionary = D.QUESTS[P.q]
		if q.k == "kill" and q.m == m.type and int(P.qa) == 1 and int(m.lv) >= int(q.get("minlv", 0)) and P.qn < q.n:
			P.qn += 1
			if P.qn >= q.n:
				hud.toast("Görev tamam! " + D.RACES[P.race].dat + " dön.", Color(1, .85, .3))
	if P.tgt == i:
		P.tgt = -1
		if auto_atk:
			var nx := nearest_mob(9.0, true)
			if nx >= 0:
				P.tgt = nx
			else:
				auto_atk = false
	changed.emit()

func gain_xp(x: int) -> void:
	if x <= 0:
		return
	P.xp += x
	float_text(pnode.position + Vector3(0, 2.6, 0), "+" + str(x) + " TP", Color(.6, .85, 1), .9)
	while P.xp >= D.xp_need(P.lv):
		P.xp -= D.xp_need(P.lv)
		P.lv += 1
		P.sp += 1
		calc()
		P.hp = S.hp
		P.mp = S.mp
		_unlock_skills(true)
		_restock()
		hud.level_up(P.lv)
		snd.play("level", -3.0)
		fx_ring(pnode.position, 3.0, Color(1, .85, .3), .9)
		if not headless:
			pact.play_once("Cheer")
	changed.emit()

func _unlock_skills(announce: bool) -> void:
	var sks := D.skills_of(P.cls)
	for i in 4:
		if P.skl[i] == 0 and P.lv >= int(sks[i].lv):
			P.skl[i] = 1
			if announce:
				hud.toast("Yeni beceri açıldı: " + sks[i].name, Color(.75, .6, 1))

func up_skill(i: int) -> void:
	if P.sp <= 0 or P.skl[i] <= 0 or P.skl[i] >= D.SKILL_MAX:
		return
	P.skl[i] += 1
	P.sp -= 1
	changed.emit()
	save_game()

# ================= yardımcılar =================
func ppos() -> Vector2:
	return Vector2(pnode.position.x, pnode.position.z) if pnode else Vector2.ZERO

func m_pos3(m: Dictionary) -> Vector3:
	return land.pos3(m.pos)

func nearest_mob(r: float, hostile_only: bool) -> int:
	var best := -1
	var bd := r
	var pp := ppos()
	for i in mobs.size():
		var m: Dictionary = mobs[i]
		if m.dead:
			continue
		if hostile_only and m.def.get("passive", false):
			continue
		var d: float = m.pos.distance_to(pp)
		# bize saldıranlar öncelikli
		if m.state == "chase":
			d *= .6
		if d < bd:
			bd = d
			best = i
	return best

func set_target(i: int) -> void:
	P.tgt = i
	changed.emit()

func face(to: Vector2) -> void:
	var d := to - ppos()
	if d.length() > .01:
		pnode.rotation.y = atan2(d.x, d.y)

func calc_dmg(mult: float, m: Dictionary) -> Dictionary:
	var crit: bool = rng.randf() < S.crit
	var dmg: float = S.atk * mult * rng.randf_range(.9, 1.1) - m.armor * .5
	dmg = maxf(1.0, dmg)
	if crit:
		dmg *= 1.7
	return {"v": int(round(dmg)), "crit": crit}

func hit_mob(i: int, mult: float, extra := {}) -> void:
	if not mob_alive(i):
		return
	var m: Dictionary = mobs[i]
	var r := calc_dmg(mult, m)
	m.hp -= r.v
	snd.play("crit" if r.crit else ("hit" + str(1 + rng.randi() % 2)), -5.0 if r.crit else -7.0, 1.0, m.pos.distance_to(ppos()) * .5)
	m.hurt_t = t_now
	if m.actor:
		m.actor.flash()
		if m.hp > 0 and rng.randf() < .3 and m.actor.once_t <= 0.0:
			m.actor.play_once("Idle_HitReact1", 1.4)
	float_text(m_pos3(m) + Vector3(0, 1.2 + m.def.sc, 0), str(r.v), Color(1, .9, .25) if r.crit else Color(1, 1, 1), 1.35 if r.crit else 1.0)
	if extra.has("stun"):
		m.stun = float(extra.stun)
		float_text(m_pos3(m) + Vector3(0, 2.2, 0), "Sersem", Color(1, .8, .4), .8)
	if extra.has("slow"):
		m.slow = float(extra.get("dur", 3.0))
		m.slowv = 1.0 - float(extra.slow)
	if m.def.get("passive", false):
		m.state = "flee"
		m.flee = 3.0
	else:
		_aggro(m)
	if m.hp <= 0:
		kill_mob(i)

func mobs_in(c: Vector2, r: float) -> Array:
	var res := []
	for i in mobs.size():
		var m: Dictionary = mobs[i]
		if not m.dead and m.pos.distance_to(c) <= r + m.def.r:
			res.append(i)
	return res

func zone_name() -> String:
	var pp := ppos()
	var ti := land.town_at(pp, 2.0)
	if ti >= 0:
		return land.towns[ti].name
	for c in land.camps:
		if pp.distance_to(c.c) < float(c.r) + 7.0:
			return c.name + " · Lv." + str(c.lv)
	if maxf(absf(pp.x), absf(pp.y)) > Land.EDGE - 14:
		return "Sınır Dağları"
	return "Yeşil Ovalar"

func in_town() -> bool:
	return land.town_at(ppos(), -2.0) >= 0

# ================= girişler =================
func set_move(v: Vector2) -> void:
	move_in = v

func press_attack() -> void:
	if not started or P.dead:
		return
	auto_path.clear()
	if near_npc != null and not mob_alive(P.tgt):
		talk(near_npc)
		return
	if not mob_alive(P.tgt):
		var i := nearest_mob(16.0, true)
		if i < 0:
			i = nearest_mob(10.0, false)
		P.tgt = i
	if mob_alive(P.tgt):
		auto_atk = true
	else:
		# hedef yoksa boşa savur
		if lock_t <= 0.0 and atk_cd <= 0.0:
			_swing(-1)
	changed.emit()

func tap_world(screen: Vector2) -> void:
	if not started or headless:
		return
	var cam := rig.cam
	var best := -1
	var bd := 70.0
	for i in mobs.size():
		var m: Dictionary = mobs[i]
		if m.dead or cam.is_position_behind(m_pos3(m)):
			continue
		var sp := cam.unproject_position(m_pos3(m) + Vector3(0, .6, 0))
		var d := sp.distance_to(screen)
		if d < bd:
			bd = d
			best = i
	if best >= 0:
		set_target(best)
		return
	for n in npcs:
		var sp := cam.unproject_position(n.node.position + Vector3(0, 1.2, 0))
		if sp.distance_to(screen) < 60 and not cam.is_position_behind(n.node.position):
			if n.p.distance_to(ppos()) < 6.0:
				talk(n)
			else:
				hud.toast(n.d.name + ": yanıma gel", Color(1, .9, .6))
			return

func use_skill(i: int) -> void:
	if not started or P.dead or i < 0 or i > 3:
		return
	var sk: Dictionary = D.skills_of(P.cls)[i]
	var lv: int = P.skl[i]
	if lv <= 0:
		hud.toast(sk.name + " Lv." + str(sk.lv) + "'de açılır", Color(.8, .8, .8))
		return
	if P.cds[i] > 0.0:
		return
	if P.mp < sk.mp:
		hud.toast("Mana yetmiyor", Color(.5, .7, 1))
		return
	if lock_t > .15 or not dash.is_empty():
		queued = i
		return
	var need_t: bool = sk.kind in ["single", "dash", "chain", "proj_aoe"]
	var c := D.cls(P.cls)
	if need_t:
		if not mob_alive(P.tgt):
			P.tgt = nearest_mob(16.0, true)
		if not mob_alive(P.tgt):
			hud.toast("Hedef yok", Color(.9, .8, .7))
			return
		var m: Dictionary = mobs[P.tgt]
		var rng_need: float = (float(sk.get("range", 0)) if sk.kind == "dash" else (c.range if c.ranged else 2.6)) + m.def.r
		if sk.kind == "dash":
			rng_need = 12.0
		if m.pos.distance_to(ppos()) > rng_need:
			queued = i
			chase = true
			auto_atk = true
			return
	_cast(i, sk, lv)

const SKSND := {"firtina": "swing3", "kalkan": "swing1", "hucum": "dodge", "nara": "horn", "coklu": "arrow", "keskin": "arrow", "sicra": "dodge", "yagmur": "arrow", "ates": "magic", "buz": "ice", "simsek": "thunder", "sifa": "heal"}

func _cast(i: int, sk: Dictionary, lv: int) -> void:
	P.mp -= sk.mp
	P.cds[i] = D.sk_cd(sk, lv)
	queued = -1
	var mult := D.sk_mult(sk, lv)
	var tgt: int = P.tgt
	if mob_alive(tgt):
		face(mobs[tgt].pos)
	var alen := pact.play_once(sk.anim, 1.2) if pact else .8
	snd.play(SKSND.get(sk.id, "swing1"), -4.0)
	lock_t = minf(alen * .8, .9)
	var c := D.cls(P.cls)
	match sk.kind:
		"aoe_self":
			var r: float = sk.r
			var col := Color(.6, .85, 1) if sk.has("slow") else Color(1, .8, .4)
			pend.append({"t": .3, "f": func():
				fx_ring(pnode.position, r, col, .5)
				for j in mobs_in(ppos(), r):
					var ex := {}
					if sk.has("slow"):
						ex = {"slow": sk.slow, "dur": sk.dur}
					hit_mob(j, mult, ex)})
		"single":
			if c.ranged:
				pend.append({"t": c.hit_t, "f": func(): _shoot(tgt, mult, {}, true)})
			else:
				pend.append({"t": .35, "f": func():
					fx_burst(m_pos3(mobs[tgt]) + Vector3(0, .8, 0), Color(1, .85, .5))
					hit_mob(tgt, mult, {"stun": sk.get("stun", 0.0)} if sk.has("stun") else {})})
		"dash":
			var m: Dictionary = mobs[tgt]
			var to: Vector2 = m.pos + (ppos() - m.pos).normalized() * (m.def.r + .9)
			dash = {"from": ppos(), "to": to, "t": 0.0, "len": .28, "f": func():
				fx_ring(pnode.position, 2.2, Color(1, .7, .3), .35)
				hit_mob(tgt, mult, {"stun": .8})
				pact.play_once("1H_Melee_Attack_Chop", 1.3)}
			P.inv_t = .35
		"buff":
			P.buff_t = float(sk.dur) + lv
			calc()
			fx_ring(pnode.position, 2.5, Color(1, .4, .2), .6)
			hud.toast(sk.name + "!", Color(1, .6, .3))
		"cone":
			var fwd := Vector2(sin(pnode.rotation.y), cos(pnode.rotation.y))
			pend.append({"t": c.hit_t, "f": func():
				var hit := 0
				for j in mobs_in(ppos(), c.range + 1.0):
					var dv: Vector2 = mobs[j].pos - ppos()
					if dv.length() < .1:
						continue
					if absf(fwd.angle_to(dv)) < .62:
						_shoot(j, mult, {}, false)
						hit += 1
						if hit >= int(sk.n):
							break
				for k in maxi(0, 3 - hit):
					_shoot_dir(fwd.rotated((k - 1) * .3), c.range)})
		"leap_back":
			var back := -Vector2(sin(pnode.rotation.y), cos(pnode.rotation.y))
			for j in mobs_in(ppos(), sk.r):
				hit_mob(j, .4, {"slow": sk.slow, "dur": sk.dur})
			fx_ring(pnode.position, sk.r, Color(.6, 1, .6), .4)
			dash = {"from": ppos(), "to": land.resolve(ppos() + back * 6.5, PR), "t": 0.0, "len": .32, "f": Callable()}
			P.inv_t = .4
		"rain":
			var at: Vector2 = mobs[tgt].pos if mob_alive(tgt) else ppos() + Vector2(sin(pnode.rotation.y), cos(pnode.rotation.y)) * 7.0
			zones.append({"p": at, "r": sk.r, "n": int(sk.ticks), "t": .45, "mult": mult, "kind": "rain"})
			fx_ring(land.pos3(at), sk.r, Color(.9, .9, .6), 2.4)
		"proj_aoe":
			var boom := func(p3: Vector3):
				fx_ring(p3, sk.r, Color(1, .5, .15), .45)
				snd.play("fire", -4.0)
				fx_burst(p3 + Vector3(0, .5, 0), Color(1, .55, .2))
				for j in mobs_in(Vector2(p3.x, p3.z), sk.r):
					hit_mob(j, mult if j == tgt else mult * .7)
			pend.append({"t": c.hit_t, "f": func(): _bolt(tgt, Color(1, .45, .1), .45, boom)})
		"chain":
			pend.append({"t": c.hit_t, "f": func():
				var done := [tgt]
				var cur := tgt
				var prev := pnode.position + Vector3(0, 1.4, 0)
				for k in int(sk.n):
					if not mob_alive(cur):
						break
					var p3 := m_pos3(mobs[cur]) + Vector3(0, .7, 0)
					fx_bolt_line(prev, p3)
					hit_mob(cur, mult * pow(.8, k))
					prev = p3
					var nx := -1
					var bd := 7.0
					for j in mobs_in(Vector2(p3.x, p3.z), 7.0):
						if j in done or mobs[j].def.get("passive", false):
							continue
						var dd: float = mobs[j].pos.distance_to(Vector2(p3.x, p3.z))
						if dd < bd:
							bd = dd
							nx = j
					if nx < 0:
						break
					done.append(nx)
					cur = nx})
		"heal":
			var v: float = S.hp * (float(sk.val) + .05 * (lv - 1))
			P.hp = minf(S.hp, P.hp + v)
			P.shield_t = 4.0
			float_text(pnode.position + Vector3(0, 2.4, 0), "+" + str(int(v)), Color(.4, 1, .5), 1.2)
			fx_ring(pnode.position, 2.0, Color(.4, 1, .6), .7)
	changed.emit()

func dodge() -> void:
	if not started or P.dead or P.dodge_cd > 0.0 or not dash.is_empty():
		return
	var dir := _move_dir()
	var anim := "Dodge_Forward"
	if dir.length() < .1:
		dir = -Vector2(sin(pnode.rotation.y), cos(pnode.rotation.y))
		anim = "Dodge_Backward"
	else:
		pnode.rotation.y = atan2(dir.x, dir.y)
	P.dodge_cd = 3.5
	snd.play("dodge", -5.0)
	P.inv_t = .5
	lock_t = 0.0
	pact.play_once(anim, 1.5)
	dash = {"from": ppos(), "to": land.resolve(ppos() + dir.normalized() * 5.5, PR), "t": 0.0, "len": .36, "f": Callable()}
	changed.emit()

func use_pot(k: int) -> void:
	if not started or P.dead or P.pot_cd > 0.0:
		return
	if P.pots[k] <= 0:
		hud.toast("İksir kalmadı (Aktar'dan al)", Color(.9, .7, .6))
		return
	if k == 0 and P.hp >= S.hp:
		return
	if k == 1 and P.mp >= S.mp:
		return
	P.pots[k] -= 1
	snd.play("heal", -8.0, 1.2)
	P.pot_cd = 1.0
	if k == 0:
		var v: float = S.hp * .45
		P.hp = minf(S.hp, P.hp + v)
		float_text(pnode.position + Vector3(0, 2.4, 0), "+" + str(int(v)), Color(.4, 1, .5))
	else:
		var v: float = S.mp * .55
		P.mp = minf(S.mp, P.mp + v)
		float_text(pnode.position + Vector3(0, 2.4, 0), "+" + str(int(v)), Color(.45, .7, 1))
	changed.emit()

func _move_dir() -> Vector2:
	var v := move_in + key_in
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() < .12:
		return Vector2.ZERO
	return rig.right2() * v.x + rig.fwd2() * (-v.y)

# ================= saldırı =================
func _swing(i: int) -> void:
	var c := D.cls(P.cls)
	var anims: Array = c.anims
	var a: String = anims[combo % anims.size()]
	combo += 1
	var sp: float = c.aspd * 1.25
	var alen := pact.play_once(a, sp) if pact else .8
	lock_t = minf(alen * .7, .75)
	snd.play("arrow" if c.id == "okcu" else ("magic" if c.id == "buyucu" else "swing" + str(1 + combo % 3)), -9.0)
	atk_cd = 1.0 / c.aspd
	if i < 0:
		return
	var mi := i
	if c.ranged:
		pend.append({"t": c.hit_t / sp * 1.2, "f": func(): _shoot(mi, 1.0, {}, false)})
	else:
		pend.append({"t": c.hit_t / sp * 1.2, "f": func():
			if mob_alive(mi) and mobs[mi].pos.distance_to(ppos()) < c.range + mobs[mi].def.r + 1.2:
				hit_mob(mi, 1.0)})

func _shoot(i: int, mult: float, ex: Dictionary, big: bool) -> void:
	if not mob_alive(i):
		return
	if D.cls(P.cls).id == "buyucu":
		_bolt(i, Color(.55, .6, 1) if not big else Color(.8, .5, 1), .22 if not big else .35, func(_p): hit_mob(i, mult, ex))
	else:
		_arrow(i, big, func(): hit_mob(i, mult, ex))

func _proj_node(col: Color, size: float, arrow: bool) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	if arrow:
		var bm := BoxMesh.new()
		bm.size = Vector3(.06, .06, .9)
		n.mesh = bm
	else:
		var sm := SphereMesh.new()
		sm.radius = size
		sm.height = size * 2
		sm.radial_segments = 10
		sm.rings = 6
		n.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(n)
	return n

func _arrow(i: int, big: bool, on_hit: Callable) -> void:
	var start := pnode.position + Vector3(0, 1.35, 0)
	if headless:
		on_hit.call()
		return
	var n := _proj_node(Color(.95, .85, .6) if not big else Color(1, .95, .5), 0, true)
	n.position = start
	projs.append({"n": n, "i": i, "spd": 34.0, "f": on_hit, "arrow": true})

func _bolt(i: int, col: Color, size: float, on_hit: Callable) -> void:
	var start := pnode.position + Vector3(0, 1.5, 0) + Vector3(sin(pnode.rotation.y), 0, cos(pnode.rotation.y)) * .6
	if headless:
		on_hit.call(m_pos3(mobs[i]))
		return
	var n := _proj_node(col, size, false)
	n.position = start
	var tr := CPUParticles3D.new()
	tr.amount = 16
	tr.lifetime = .3
	tr.local_coords = false
	var qm := SphereMesh.new()
	qm.radius = size * .5
	qm.height = size
	qm.radial_segments = 6
	qm.rings = 3
	tr.mesh = qm
	tr.gravity = Vector3.ZERO
	tr.scale_amount_min = .3
	tr.scale_amount_max = .8
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = col.lightened(.3)
	tr.material_override = mm
	n.add_child(tr)
	projs.append({"n": n, "i": i, "spd": 22.0, "f": on_hit, "arrow": false})

func _shoot_dir(dir: Vector2, dist: float) -> void:
	if headless:
		return
	var n := _proj_node(Color(.95, .85, .6), 0, true)
	n.position = pnode.position + Vector3(0, 1.35, 0)
	var to := n.position + Vector3(dir.x, 0, dir.y) * dist
	n.look_at(to)
	var tw := create_tween()
	tw.tween_property(n, "position", to, dist / 34.0)
	tw.tween_callback(n.queue_free)

func _upd_projs(dt: float) -> void:
	for k in range(projs.size() - 1, -1, -1):
		var pj: Dictionary = projs[k]
		var n: MeshInstance3D = pj.n
		if not mob_alive(pj.i):
			n.queue_free()
			projs.remove_at(k)
			continue
		var to := m_pos3(mobs[pj.i]) + Vector3(0, .5 + mobs[pj.i].def.sc * .6, 0)
		var d := n.position.distance_to(to)
		var step: float = pj.spd * dt
		if d <= step + .3:
			n.queue_free()
			projs.remove_at(k)
			if pj.arrow:
				pj.f.call()
			else:
				pj.f.call(to)
			continue
		n.look_at(to)
		n.position += (to - n.position) / d * step

# ================= döngü =================
func _process(dt: float) -> void:
	if not started:
		if rig and pnode == null:
			# giriş ekranında ağır dönen kamera
			rig.yaw += dt * .05
			rig.update(dt, land.pos3(Vector2(0, -60)))
		return
	dt = minf(dt, .1)
	t_now += dt
	_upd_player(dt)
	for i in mobs.size():
		_upd_mob(i, dt)
	_upd_pend(dt)
	_upd_projs(dt)
	_upd_zones(dt)
	_upd_ring()
	_upd_tut()
	for k in range(floats.size() - 1, -1, -1):
		floats[k].t += dt
		if floats[k].t > .95:
			floats.remove_at(k)
	rig.update(dt, pnode.position)
	tree_t -= dt
	if tree_t <= 0.0 and not headless:
		tree_t = .1
		land.hide_trees(rig.cam.global_position, pnode.position)
	save_t += dt
	if save_t > 10.0:
		save_t = 0.0
		save_game()

func _upd_pend(dt: float) -> void:
	var i := 0
	while i < pend.size():
		pend[i].t -= dt
		if pend[i].t <= 0.0:
			var f: Callable = pend[i].f
			pend.remove_at(i)
			if not P.dead:
				f.call()
		else:
			i += 1

func _upd_zones(dt: float) -> void:
	for k in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[k]
		z.t -= dt
		if z.t <= 0.0:
			z.t = .45
			z.n -= 1
			if not headless:
				for a in 6:
					var o: Vector2 = z.p + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(z.r)
					var n := _proj_node(Color(.95, .9, .6), 0, true)
					var end := land.pos3(o, .1)
					n.position = end + Vector3(0, 9, 0)
					n.rotation.x = -PI / 2
					var tw := create_tween()
					tw.tween_property(n, "position", end, .25)
					tw.tween_callback(n.queue_free)
			for j in mobs_in(z.p, z.r):
				hit_mob(j, z.mult)
			if z.n <= 0:
				zones.remove_at(k)

func _upd_player(dt: float) -> void:
	for k in 4:
		P.cds[k] = maxf(0.0, P.cds[k] - dt)
	P.dodge_cd = maxf(0.0, P.dodge_cd - dt)
	P.pot_cd = maxf(0.0, P.pot_cd - dt)
	P.inv_t = maxf(0.0, P.inv_t - dt)
	P.shield_t = maxf(0.0, P.shield_t - dt)
	if P.buff_t > 0.0:
		P.buff_t -= dt
		if P.buff_t <= 0.0:
			calc()
	lock_t = maxf(0.0, lock_t - dt)
	atk_cd = maxf(0.0, atk_cd - dt)
	if P.dead:
		return
	# yenilenme
	var ooc := t_now - last_hurt > 5.0
	var rf := (.06 if in_town() else (.012 if ooc else .0))
	P.hp = minf(S.hp, P.hp + S.hp * rf * dt)
	P.mp = minf(S.mp, P.mp + S.mp * (.02 + rf) * dt)
	# atılma
	if not dash.is_empty():
		dash.t += dt
		var t: float = clampf(dash.t / dash.len, 0, 1)
		var p: Vector2 = dash.from.lerp(dash.to, 1.0 - pow(1.0 - t, 2.0))
		p = land.resolve(p, PR)
		pnode.position = land.pos3(p)
		if t >= 1.0:
			var f: Callable = dash.f
			dash = {}
			if f.is_valid():
				f.call()
		return
	var dir := _move_dir()
	var moving := dir.length() > .01
	if moving:
		auto_path.clear()
		chase = false
		queued = -1 if queued >= 0 and lock_t <= 0.0 else queued
		auto_atk = false
	var tgt_ok := mob_alive(P.tgt)
	# kuyruktaki beceri
	if queued >= 0 and lock_t <= .15 and tgt_ok:
		var sk: Dictionary = D.skills_of(P.cls)[queued]
		var c0 := D.cls(P.cls)
		var need: float = (12.0 if sk.kind == "dash" else (c0.range if c0.ranged else 2.6)) + mobs[P.tgt].def.r
		if mobs[P.tgt].pos.distance_to(ppos()) <= need:
			_cast(queued, sk, P.skl[queued])
	elif queued >= 0 and lock_t <= .15 and not tgt_ok and not (D.skills_of(P.cls)[queued].kind in ["single", "dash", "chain", "proj_aoe"]):
		var q := queued
		use_skill(q)
	var c := D.cls(P.cls)
	if not moving and auto_atk and tgt_ok:
		var m: Dictionary = mobs[P.tgt]
		var d: float = m.pos.distance_to(ppos())
		var rr: float = c.range + m.def.r
		if d > rr:
			# hedefe koş
			if lock_t <= 0.0:
				var to: Vector2 = (m.pos - ppos()).normalized()
				dir = to
				moving = true
		else:
			face(m.pos)
			if lock_t <= 0.0 and atk_cd <= 0.0:
				_swing(P.tgt)
	elif auto_atk and not tgt_ok:
		auto_atk = false
	elif not moving and not auto_path.is_empty():
		var goal: Vector2 = auto_path[auto_path.size() - 1]
		if ppos().distance_to(auto_path[0]) < 1.1:
			auto_path.remove_at(0)
		if auto_path.is_empty() or (ppos().distance_to(goal) < 2.2):
			auto_path.clear()
		else:
			dir = (auto_path[0] - ppos()).normalized()
			moving = true
			# kamera yürüyüş yönüne ağırca döner
			if rig.mode == "orbit":
				rig.yaw = lerp_angle(rig.yaw, atan2(dir.x, dir.y) + PI, clampf(dt * 1.2, 0, 1))
	if moving and lock_t <= 0.0:
		tut_mv += S.spd * dt
		var np: Vector2 = ppos() + dir * S.spd * dt
		np = land.resolve(np, PR)
		pnode.position = land.pos3(np)
		pnode.rotation.y = lerp_angle(pnode.rotation.y, atan2(dir.x, dir.y), clampf(dt * 14.0, 0, 1))
		pact.play_base("Running_A", S.spd / 6.2)
		step_t -= dt
		if step_t <= 0.0:
			step_t = .31
			snd.play("step" + str(1 + rng.randi() % 2), -14.0)
	elif moving and lock_t > 0.0 and lock_t < .3:
		# saldırı sonunu yürüyerek kes
		pact.stop_once()
		lock_t = 0.0
	else:
		pact.play_base("Idle")
	# yakındaki NPC
	near_npc = null
	var bd := 3.6
	for n in npcs:
		var nf: bool = n.p.distance_to(ppos()) > 60.0
		if n.node.visible == nf:
			n.node.visible = not nf
			n.node.process_mode = Node.PROCESS_MODE_DISABLED if nf else Node.PROCESS_MODE_INHERIT
		var dd: float = n.p.distance_to(ppos())
		if dd < bd:
			bd = dd
			near_npc = n

func _upd_ring() -> void:
	if mob_alive(P.tgt):
		var m: Dictionary = mobs[P.tgt]
		tgt_ring.visible = true
		tgt_ring.position = m_pos3(m) + Vector3(0, .08, 0)
		var s: float = m.def.r * 1.25
		tgt_ring.scale = Vector3(s, .08, s)
		tgt_ring.rotation.y = t_now * 1.5
		(tgt_ring.material_override as StandardMaterial3D).albedo_color = Color(.4, .8, 1, .8) if m.def.get("passive", false) else Color(1, .25, .2, .85)
	else:
		tgt_ring.visible = false

# ================= efektler =================
func float_text(p: Vector3, txt: String, col: Color, sc := 1.0) -> void:
	if headless or not settings.get("dmgnum", true):
		return
	floats.append({"p": p + Vector3(randf_range(-.35, .35), 0, randf_range(-.35, .35)), "s": txt, "c": col, "k": sc, "t": 0.0})
	if floats.size() > 28:
		floats.pop_front()

func fx_ring(p: Vector3, r: float, col: Color, life: float) -> void:
	if headless:
		return
	var n := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = .86
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 4
	n.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = p + Vector3(0, .15, 0)
	n.scale = Vector3(r * .2, .25, r * .2)
	world.add_child(n)
	var tw := create_tween().set_parallel()
	tw.tween_property(n, "scale", Vector3(r, .25, r), minf(.3, life * .6)).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, life).set_delay(minf(.2, life * .4))
	tw.chain().tween_callback(n.queue_free)

func fx_burst(p: Vector3, col: Color) -> void:
	if headless:
		return
	var ps := CPUParticles3D.new()
	ps.one_shot = true
	ps.emitting = true
	ps.amount = 18
	ps.lifetime = .45
	ps.explosiveness = 1.0
	ps.direction = Vector3.UP
	ps.spread = 180.0
	ps.initial_velocity_min = 2.5
	ps.initial_velocity_max = 5.5
	ps.gravity = Vector3(0, -6, 0)
	ps.scale_amount_min = .5
	ps.scale_amount_max = 1.0
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * .12
	ps.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	ps.material_override = m
	ps.position = p
	world.add_child(ps)
	get_tree().create_timer(1.0).timeout.connect(ps.queue_free)

func fx_bolt_line(a: Vector3, b: Vector3) -> void:
	if headless:
		return
	var im := ImmediateMesh.new()
	var n := MeshInstance3D.new()
	n.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(.75, .85, 1)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	n.material_override = m
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var segs := 8
	var side := (b - a).cross(Vector3.UP).normalized() * .09
	for k in segs + 1:
		var t := float(k) / segs
		var p := a.lerp(b, t)
		if k > 0 and k < segs:
			p += Vector3(randf_range(-.35, .35), randf_range(-.35, .35), randf_range(-.35, .35))
		im.surface_add_vertex(p - side)
		im.surface_add_vertex(p + side + Vector3(0, .12, 0))
	im.surface_end()
	world.add_child(n)
	var tw := create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, .3)
	tw.tween_callback(n.queue_free)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()
