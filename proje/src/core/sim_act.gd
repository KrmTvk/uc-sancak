extends "res://src/core/sim_base.gd"

var _gate_msg_t := -99.0
## Oyuncu eylemleri, canavar yapay zekâsı ve güncelleme döngüleri.

const COMBO_ANIM := {"akinci": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Jump_Chop"],
	"yayci": ["2H_Ranged_Shoot", "2H_Ranged_Shoot", "2H_Ranged_Shooting"], "simya": ["Spellcast_Shoot", "Spellcast_Shoot", "Spellcast_Long"]}
const SKILL_ANIM := {"akinci0": "1H_Melee_Attack_Chop", "akinci1": "2H_Melee_Attack_Spin", "akinci2": "Cheer", "yayci0": "2H_Ranged_Shoot",
	"yayci1": "2H_Ranged_Shoot", "yayci2": "Cheer", "simya0": "Throw", "simya1": "Spellcast_Shoot", "simya2": "Spellcast_Shoot",
	"akinci0b": "1H_Melee_Attack_Chop", "akinci1b": "Cheer", "akinci2b": "Cheer", "yayci0b": "2H_Ranged_Shoot", "yayci1b": "2H_Ranged_Shoot",
	"yayci2b": "Cheer", "simya0b": "Spellcast_Shoot", "simya1b": "Spellcast_Shoot", "simya2b": "Spellcast_Shoot"}
const DEF_SK := ["akinci2", "simya2", "simya2b"]

## Yuvadaki etkin becerinin çeşidi: 0 ana, 1 ikinci (seviyesi yetiyorsa)
func skv(i: int) -> int:
	if P == null:
		return 0
	var sets = P.get("sk_pick", [[0, 0, 0], [0, 0, 0]])
	var v: int = int(sets[clampi(int(P.get("sk_set", 0)), 0, 1)][i])
	if v == 1 and P.lv < int(DB.SK_ALT[P.cls][i].lv):
		return 0
	return v

## Yuvadaki etkin becerinin bilgisi (ad, mana, bekleme, seviye, kimlik, simge)
func skd(i: int) -> Dictionary:
	var c: Dictionary = DB.CLASSES[P.cls]
	if skv(i) == 1:
		return DB.SK_ALT[P.cls][i]
	var b: Dictionary = c.sk[i].duplicate()
	b["id"] = c.id + str(i)
	b["el"] = DB.SK_EL[P.cls][i]
	return b

# ---------- oyuncu eylemleri ----------
func shoot(a: float, mult: float, pierce: int, el := "") -> void:
	proj.append({"id": uid(), "k": "arrow", "x": P.x + cos(a) * 18, "y": P.y + sin(a) * 18, "vx": cos(a) * 760, "vy": sin(a) * 760, "life": .5,
		"mult": mult, "pierce": pierce, "hit": {}, "enemy": false, "aoe": 0.0, "dead": false, "el": el})

func orb(a: float, mult := 1.0, aoe_r := 45.0) -> void:
	proj.append({"id": uid(), "k": "orb", "x": P.x + cos(a) * 18, "y": P.y + sin(a) * 18, "vx": cos(a) * 460, "vy": sin(a) * 460, "life": .62,
		"mult": 1.1 * mult, "pierce": 0, "hit": {}, "enemy": false, "aoe": aoe_r, "dead": false, "big": aoe_r > 50})

func lob(tx: float, ty: float, pw := 1.0) -> void:
	var d = U.hyp(tx - P.x, ty - P.y)
	proj.append({"id": uid(), "k": "flask", "x": P.x, "y": P.y, "sx": P.x, "sy": P.y, "tx": tx, "ty": ty, "T": clampf(d / 420.0, .35, .7), "age": 0.0,
		"mult": 2.0 * pw, "h": 20.0, "enemy": false, "dead": false})

func attack() -> void:
	if P.atkT > 0 or P.dead > 0 or P.dash != null:
		return
	var c: Dictionary = DB.CLASSES[P.cls]
	# 3'lü kombo: süre içinde art arda vuruşlar güçlenir
	var cb: int = (P.combo % 3) + 1 if P.comboT > 0 else 1
	P.combo = cb
	var cm: float = [1.0, 1.15, 1.75][cb - 1]
	P.atkT = P.st.cd * (1.25 if cb == 3 else 1.0)
	P.comboT = P.atkT + .75
	P.swing = .25
	P.fa = COMBO_ANIM[c.id][cb - 1]
	P.faS = t
	var tg = aim_target(c.range + (60 if c.id == "akinci" else 40))
	var aim: float = P.face
	if tg != null:
		aim = atan2(tg.y - P.y, tg.x - P.x)
		if not inp.get("fp", false):
			P.face = aim
	if cb == 3:
		txt(P.x, P.y, "KOMBO x3", "#ffd34d", true)
	if c.id == "akinci":
		var rng: float = c.range * (1.3 if cb == 3 else 1.0)
		fx("slash", P.x, P.y, {"a": aim, "life": .22 if cb < 3 else .3, "R": rng, "big": cb == 3})
		for e in foes():
			var d = U.hyp(e.x - P.x, e.y - P.y)
			if d > rng + e.r:
				continue
			if U.ang_diff(atan2(e.y - P.y, e.x - P.x), aim) < (1.25 if cb < 3 else 1.6) or d < e.r + 12:
				var fl: bool = float(P.buffs.get("flame", 0.0)) > 0
				hurt(e, cm * (1.25 if fl else 1.0), {"kb": 320 if cb == 3 else 120, "heavy": cb == 3, "el": "fire" if fl else ""})
		beep(0, .12, "noise", .022)
		beep(200, .06, "sawtooth", .025, -60)
		if cb == 3:
			fx("shock", P.x + cos(aim) * 55, P.y + sin(aim) * 55, {"life": .5, "R": 120})
			shake(.18)
	elif c.id == "yayci":
		shoot(aim, cm, 1 if cb == 3 else 0)
		if cb == 3:
			shoot(aim - .12, cm * .6, 0)
			shoot(aim + .12, cm * .6, 0)
		beep(700, .05, "triangle", .025, -300)
		beep(0, .05, "noise", .015)
	else:
		orb(aim, cm, 75.0 if cb == 3 else 45.0)
		beep(500, .08, "sine", .03, 200)

func use_skill(i: int) -> void:
	if P == null or P.dead > 0 or paused:
		return
	var c: Dictionary = DB.CLASSES[P.cls]
	var sk: Dictionary = skd(i)
	if P.lv < sk.lv:
		log_(sk.n + ", " + str(sk.lv) + ". seviyede açılır")
		return
	if P.skCd[i] > 0:
		return
	if P.mp < sk.mp:
		log_("Mana yetmiyor")
		beep(120, .1)
		return
	P.mp -= sk.mp
	var sl: int = P.sl[i]
	var pw: float = (1 + .12 * (sl - 1)) * P.st.skm
	var du = 1 + .05 * (sl - 1)
	P.skCd[i] = sk.cd * (1 - .03 * (mini(sl, 20) - 1))
	P.swing = .25
	if i == 0 and c.id == "akinci":
		P.mount = false
	ev("hitstop", {"t": .04})
	var tg = aim_target(360)
	var aim: float = P.face
	if tg != null:
		aim = atan2(tg.y - P.y, tg.x - P.x)
		if not inp.get("fp", false):
			P.face = aim
	var fxx = cos(aim)
	var fyy = sin(aim)
	var id: String = String(sk.id)
	P.fa = SKILL_ANIM.get(id, "Cheer")
	P.faS = t
	match id:
		"akinci0":
			P.dash = {"vx": fxx * 1100, "vy": fyy * 1100, "t": .2, "hit": {}, "pw": pw}
			P.ivt = .3
			beep(250, .15, "sawtooth", .04, 300)
		"akinci1":
			aoe(P.x, P.y, 140, 2.2 * pw, {"kb": 420, "el": "fire"})
			fx("spin", P.x, P.y, {"life": .45, "R": 140})
			shake(.15)
			beep(180, .3, "sawtooth", .05, 200)
		"akinci2":
			P.buffs["iron"] = 6 * du
			fx("ring", P.x, P.y, {"life": .5, "R": 70, "col": "#c9d3dc"})
			log_("Demir Deri: 6 sn yarı hasar")
			beep(330, .3, "triangle", .05, -100)
		"yayci0":
			for da in [-.2, 0.0, .2]:
				shoot(aim + da, 1.3 * pw, 1, "poison")
			beep(760, .1, "triangle", .03, -300)
		"yayci1":
			var tx: float = P.x + fxx * 220
			var ty: float = P.y + fyy * 220
			if tg != null and U.dist(tg, P) < 420:
				tx = tg.x
				ty = tg.y
			zones.append({"x": tx, "y": ty, "R": 125.0, "age": 0.0, "life": 1.6, "tick": 0.0, "pw": pw, "el": "ice"})
			fx("rain", tx, ty, {"life": 1.6, "R": 125})
			beep(900, .4, "triangle", .03, -500)
		"yayci2":
			P.buffs["wind"] = 6 * du
			fx("ring", P.x, P.y, {"life": .5, "R": 70, "col": "#bdf5d9"})
			log_("Rüzgâr Adımı: hız ve kritik")
			beep(600, .3, "sine", .04, 500)
		"simya0":
			var tx: float = P.x + fxx * 240
			var ty: float = P.y + fyy * 240
			if tg != null and U.dist(tg, P) < 380:
				tx = tg.x
				ty = tg.y
			lob(tx, ty, pw)
		"simya1":
			aoe(P.x, P.y, 170, 1.4 * pw, {"slow": 3.0, "el": "ice"})
			fx("ice", P.x, P.y, {"life": .6, "R": 170})
			beep(900, .3, "sine", .04, -600)
		"simya2":
			P.buffs["heal"] = 4.0
			P.healPw = pw
			fx("ring", P.x, P.y, {"life": .6, "R": 80, "col": "#7dffb0"})
			beep(520, .4, "sine", .04, 300)
		# ---------- ikinci beceriler ----------
		"akinci0b":
			for e in foes():
				var d = U.hyp(e.x - P.x, e.y - P.y)
				if d < 175 + e.r and (U.ang_diff(atan2(e.y - P.y, e.x - P.x), aim) < .95 or d < e.r + 20):
					hurt(e, 1.9 * pw, {"kb": 160, "slow": 2.0, "el": "ice", "heavy": true})
			fx("shock", P.x + fxx * 80, P.y + fyy * 80, {"life": .5, "R": 150})
			shake(.25)
			beep(90, .35, "sawtooth", .06, -30)
		"akinci1b":
			P.buffs["flame"] = 8 * du
			fx("ring", P.x, P.y, {"life": .5, "R": 70, "col": "#ff8a3d"})
			log_("Alev Kılıcı: saldırıların yakıyor")
			beep(300, .3, "sawtooth", .04, 300)
		"akinci2b":
			P.buffs["rage"] = 10 * du
			fx("ring", P.x, P.y, {"life": .6, "R": 110, "col": "#ff6b4a"})
			log_("Savaş Narası: saldırı ve can çalma arttı")
			beep(160, .4, "sawtooth", .06, 120)
			shake(.12)
		"yayci0b":
			shoot(aim, 2.6 * pw, 99, "shock")
			beep(980, .12, "triangle", .04, -500)
		"yayci1b":
			var tx: float = P.x + fxx * 220
			var ty: float = P.y + fyy * 220
			if tg != null and U.dist(tg, P) < 420:
				tx = tg.x
				ty = tg.y
			zones.append({"x": tx, "y": ty, "R": 120.0, "age": 0.0, "life": 1.6, "tick": 0.0, "pw": pw, "el": "fire"})
			fx("rain", tx, ty, {"life": 1.6, "R": 120})
			fx("boom", tx, ty, {"life": .4, "R": 90})
			beep(700, .4, "sawtooth", .03, -400)
		"yayci2b":
			zones.append({"x": P.x, "y": P.y, "R": 95.0, "age": 0.0, "life": 6.0, "tick": 0.0, "pw": pw * .4, "el": "ice", "trap": true})
			fx("ice", P.x, P.y, {"life": .7, "R": 95})
			beep(1200, .2, "sine", .04, -700)
		"simya0b":
			var t2 = tg if tg != null and U.dist(tg, P) < 380 else nearest(P.x, P.y, 380)
			if t2 != null:
				hurt(t2, 2.4 * pw, {"el": "shock", "heavy": true})
				fx("spark", t2.x, t2.y, {"life": .35, "R": 60, "col": "#ffe066"})
				fx("shock", t2.x, t2.y, {"life": .4, "R": 80})
			else:
				aoe(P.x + fxx * 200, P.y + fyy * 200, 70, 1.6 * pw, {"el": "shock"})
				fx("shock", P.x + fxx * 200, P.y + fyy * 200, {"life": .4, "R": 80})
			beep(1400, .25, "square", .04, -900)
		"simya1b":
			zones.append({"x": P.x, "y": P.y, "R": 145.0, "age": 0.0, "life": 4.0, "tick": 0.0, "pw": pw * .6, "el": "poison"})
			fx("ring", P.x, P.y, {"life": .8, "R": 145, "col": "#8ee06a"})
			beep(220, .5, "sine", .04, -60)
		"simya2b":
			P.buffs["mshield"] = 10 * du
			fx("ring", P.x, P.y, {"life": .6, "R": 80, "col": "#7db8ff"})
			log_("Mana Kalkanı: hasarın yarısını manan karşılıyor")
			beep(640, .4, "sine", .04, 200)

func use_pot(k: String) -> void:
	if P == null or P.dead > 0 or paused:
		return
	var st: Dictionary = P.st
	if k == "hp":
		if P.hpPot < 1 or P.hp >= st.maxHp:
			return
		P.hpPot -= 1
		var h = int(round(st.maxHp * .4))
		P.hp = minf(st.maxHp, P.hp + h)
		txt(P.x, P.y, "+" + str(h), "#7dffb0")
	else:
		if P.mpPot < 1 or P.mp >= st.maxMp:
			return
		P.mpPot -= 1
		P.mp = minf(st.maxMp, P.mp + st.maxMp * .5)
		txt(P.x, P.y, "+mana", "#8ab8ff")
	beep(600, .12, "sine", .04, 300)

## Hedef seçimi: üstten görünümde en yakın düşman; birinci şahısta yalnızca baktığın yöndeki koni.
func aim_target(rng: float):
	if not inp.get("fp", false):
		return nearest(P.x, P.y, rng)
	var best = null
	var bd := rng
	for e in foes():
		var d: float = U.hyp(e.x - P.x, e.y - P.y) - e.r
		if d < bd and U.ang_diff(atan2(e.y - P.y, e.x - P.x), P.face) < .6:
			bd = d
			best = e
	return best

func near_npc():
	if P == null:
		return null
	var best = null
	var bd := 95.0
	for n in world.npcs:
		var q: float = U.dist(n, P)
		if q < bd:
			bd = q
			best = n
	return best

## Köylüler evlerinin çevresinde (en fazla 55 px) dolaşır, köyden çıkmaz; oyuncu
## yanına gelince durup ona döner ve selam verir. Ara ara kendi kendine konuşur.
var _talk_t := 6.0
func upd_npcs(dt: float) -> void:
	_talk_t -= dt
	for n in world.npcs:
		if n.has("say_t"):
			n.say_t -= dt
			if n.say_t <= 0:
				n.erase("say_t")
				n.erase("say")
		var near: bool = P != null and U.dist(n, P) < 80
		n["moving"] = 0
		if near:
			n["face"] = atan2(P.y - n.y, P.x - n.x)
			if not n.get("greet", false):
				n["greet"] = true
				npc_say(n, ("Hoş geldin, " + P.name + "!") if not n.get("amb", false) else U.pick(DB.TALK.amb))
			continue
		if P != null and U.dist(n, P) > 160:
			n["greet"] = false
		n["wt"] = n.get("wt", U.rnd(1, 4)) - dt
		if n.wt <= 0:
			n.wt = U.rnd(3, 7)
			for k in 8:
				var a := U.rnd(0, TAU)
				var r := U.rnd(0, 55.0 if not n.get("amb", false) else 120.0)
				var tx: float = n.hx + cos(a) * r
				var ty: float = n.hy + sin(a) * r * .7
				if k == 7:
					tx = n.hx
					ty = n.hy
				if world.place_ok(tx, ty, 14) and seg_free(n.x, n.y, tx, ty, 10):
					n["tx"] = tx
					n["ty"] = ty
					break
		if n.has("tx"):
			var dx: float = n.tx - n.x
			var dy: float = n.ty - n.y
			var q: float = U.hyp(dx, dy)
			if q > 3:
				var sp := minf(32.0, q * 3)
				var mv := steer(n.x, n.y, dx / q, dy / q, sp * dt, 10.0)
				if mv == Vector2.ZERO:
					n.erase("tx")
				else:
					n.x += mv.x
					n.y += mv.y
					n["face"] = atan2(mv.y, mv.x)
					n.moving = 1
	if _talk_t <= 0 and P != null:
		_talk_t = U.rnd(6, 11)
		var c := []
		for n in world.npcs:
			if U.dist(n, P) < 520 and not n.has("say_t"):
				c.append(n)
		if c.size() > 0:
			var n = U.pick(c)
			npc_say(n, U.pick(DB.TALK.get("amb" if n.get("amb", false) else n.id, DB.TALK.amb)))

func npc_say(n: Dictionary, t: String) -> void:
	n["say"] = t
	n["say_t"] = 4.0

func toggle_mount() -> void:
	if P == null or not started or P.dead > 0:
		return
	if not P.horse:
		log_("Binek kurdu köyündeki pazarcı satıyor")
		return
	P.mount = not P.mount
	burst(P.x, P.y, "#b89a70", 10, 120, 3)
	beep(440 if P.mount else 300, .15, "triangle", .04, 200 if P.mount else -100)

# ---------- güncellemeler ----------
func respawn() -> void:
	if dg != null:
		dg = null
		mobs = mobs.filter(func(m): return not m.dg)
		boss = null
		ev("dungeon", {"on": false})
	var st: Dictionary = P.st
	var hm: Dictionary = world.home(P.race)
	P.x = hm.x
	P.y = hm.y
	P.hp = st.maxHp
	P.mp = st.maxMp
	P.dead = 0.0
	P.ivt = 2.0
	P.buffs = {}
	toast(world.towns[P.race].name + "'ta dirildin")
	if pet != null:
		pet.x = P.x - 30
		pet.y = P.y

## İki nokta arasındaki düz yol katı bir şeye çarpıyor mu (köy içi)
func seg_free(x0: float, y0: float, x1: float, y1: float, m: float) -> bool:
	var L := U.hyp(x1 - x0, y1 - y0)
	var n := maxi(1, int(L / 14.0))
	for i in range(1, n + 1):
		var f := float(i) / n
		if world.blocked(x0 + (x1 - x0) * f, y0 + (y1 - y0) * f, m):
			return false
	return true

## Köy içinde yürürken önündeki süsün ya da evin çevresinden dolan; yol yoksa (0, 0)
func steer(x: float, y: float, ux: float, uy: float, step: float, m: float) -> Vector2:
	if world.town_at(x, y, 80) < 0 and not world.near_warp(x, y, 320):
		return Vector2(ux, uy) * step
	var dir := Vector2(ux, uy)
	var look := maxf(step, 12.0)
	for a in [0.0, .55, -.55, 1.1, -1.1, 1.6, -1.6]:
		var d2 := dir.rotated(a)
		var nx: float = x + d2.x * look
		var ny: float = y + d2.y * look
		if not world.blocked(nx, ny, m) and not world.fence_cross(x, y, nx, ny):
			return d2 * step
	# zaten bir şeyin dibindeyse: içine girmeden sıyrıl
	if world.blocked(x, y, m):
		for a in [0.0, .55, -.55, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2, PI]:
			var d3 := dir.rotated(a)
			if not world.blocked(x + d3.x * step, y + d3.y * step, 0.0) and not world.fence_cross(x, y, x + d3.x * step, y + d3.y * step):
				return d3 * step
	return Vector2.ZERO

## 8.0 Nehirden kıyıya it (sığ geçitlerde yol suyu keser)
func _river_push(o: Dictionary, pad: float) -> void:
	var rx: float = world.river_x(o.y)
	var rw: float = world.river_w(o.y) - pad
	var dx: float = o.x - rx
	if absf(dx) < rw and not world.near_road(o.x, o.y, 50):
		o.x = rx + (rw if dx >= 0 else -rw)

func collide_p() -> void:
	# köy süsleri: çeşme, kuyu, fıçılar, fenerler...
	if world.town_at(P.x, P.y, 80) >= 0 or world.near_warp(P.x, P.y, 320):
		for pr in world.props:
			if pr.r <= 0:
				continue
			var qx: float = P.x - pr.x
			var qy: float = P.y - (pr.y + pr.oy)
			if absf(qx) > 70 or absf(qy) > 70:
				continue
			var qd := U.hyp(qx, qy)
			var qr: float = pr.r + 8
			if qd < qr and qd > 0:
				P.x = pr.x + qx / qd * qr
				P.y = pr.y + pr.oy + qy / qd * qr
	for an in world.anit:
		var ax: float = P.x - an.x
		var ay: float = P.y - an.y
		var ad = U.hyp(ax, ay)
		if ad < 30 and ad > 0:
			P.x = an.x + ax / ad * 30
			P.y = an.y + ay / ad * 30
	var gx := int(P.x / 100)
	var gy := int(P.y / 100)
	var near_t := []
	for i in range(gx - 1, gx + 2):
		for j in range(gy - 1, gy + 2):
			near_t.append_array(world.tgrid.get(Vector2i(i, j), []))
	for tr in near_t:
		var dx: float = P.x - tr.x
		var dy: float = P.y - tr.y
		if dx > 32 or dx < -32 or dy > 32 or dy < -32:
			continue
		var d = U.hyp(dx, dy)
		var R: float = 10 * tr.s + 10
		if d < R and d > 0:
			P.x = tr.x + dx / d * R
			P.y = tr.y + dy / d * R
	for h in world.houses:
		var hx: float = P.x - h.x
		var hy: float = P.y - h.y
		if absf(hx) > 260 or absf(hy) > 260:
			continue
		var c: float = cos(h.fa)
		var s: float = sin(h.fa)
		var u: float = hx * c + hy * s
		var v: float = -hx * s + hy * c
		var hd: float = h.hd + 12
		var hw: float = h.hw + 12
		if absf(u) < hd and absf(v) < hw:
			if hd - absf(u) < hw - absf(v):
				u = signf(u) * hd
			else:
				v = signf(v) * hw
			P.x = h.x + u * c - v * s
			P.y = h.y + u * s + v * c
	for ti in world.towns.size():
		var tw: Dictionary = world.towns[ti]
		var dx: float = P.x - tw.x
		var dy: float = P.y - tw.y
		var r = U.hyp(dx, dy)
		var TR: float = tw.r
		if r > 0 and absf(r - TR) < 14 and dg == null:
			var mine: bool = int(tw.race) == int(P.race) or int(tw.race) < 0
			if not mine or not world.is_gate_angle(atan2(dy, dx)):
				var R = TR - 14 if r < TR else TR + 14
				P.x = tw.x + dx / r * R
				P.y = tw.y + dy / r * R
				if not mine and r > TR and t - _gate_msg_t > 6.0:
					_gate_msg_t = t
					toast(tw.name + " " + DB.RACES[tw.race].pl + "ın köyü; kapılar sana kapalı", DB.RACES[tw.race].col)
	_river_push(P, 14.0)
	for l in world.lakes:
		var ddx: float = P.x - l.x
		var ddy: float = P.y - l.y
		var d = U.hyp(ddx, ddy)
		var R: float = l.r - 22
		if d < R and d > 0:
			P.x = l.x + ddx / d * R
			P.y = l.y + ddy / d * R
	if dg != null:
		dg_clamp(P)
	else:
		P.x = clampf(P.x, 40, W - 40)
		P.y = clampf(P.y, 40, W - 40)

func upd_player(dt: float) -> void:
	var st: Dictionary = P.st
	if P.dead > 0:
		P.dead -= dt
		if P.dead <= 0:
			respawn()
		return
	var town = in_town()
	P.hp = minf(st.maxHp, P.hp + st.maxHp * dt * ((.06 if town else .004) + (.03 if P.buffs.get("iron", 0.0) > 0 else 0.0) + (.1125 * P.healPw if P.buffs.get("heal", 0.0) > 0 else 0.0)))
	P.mp = minf(st.maxMp, P.mp + st.maxMp * (.08 if town else .015) * dt)
	for k in P.buffs:
		P.buffs[k] -= dt
	for i in 3:
		P.skCd[i] = maxf(0, P.skCd[i] - dt)
	P.atkT -= dt
	P.comboT -= dt
	P.ivt -= dt
	P.swing -= dt
	P.hurt -= dt
	var mx: float = inp.x
	var my: float = inp.y
	var m = U.hyp(mx, my)
	if m > 1:
		mx /= m
		my /= m
	if P.dash != null:
		var d: Dictionary = P.dash
		P.x += d.vx * dt
		P.y += d.vy * dt
		d.t -= dt
		for e in foes():
			if not d.hit.has(e.id) and U.hyp(e.x - P.x, e.y - P.y) < e.r + 32:
				d.hit[e.id] = 1
				hurt(e, 1.6 * d.pw, {"kb": 300, "el": "shock"})
		burst(P.x, P.y, DB.BANNERS[P.ban].col, 2, 60, 3)
		if d.t <= 0:
			P.dash = null
	elif m > .12:
		var sp: float = st.spd * (mount_mul() if P.mount else 1.0)
		var dx: float = mx
		var dy: float = my
		if inp.get("fp", false):
			# birinci şahıs: çubuk yukarı = ileri, sağ = sağa kay
			var f: float = P.face
			var fwd: float = -my
			var rt: float = mx
			dx = cos(f) * fwd - sin(f) * rt
			dy = sin(f) * fwd + cos(f) * rt
		elif inp.get("tp", false):
			# arkadan kamera: çubuk yukarı = kameranın baktığı yön
			var cy: float = inp.get("cy", 0.0)
			var fwd2: float = -my
			var rt2: float = mx
			dx = cos(cy) * fwd2 - sin(cy) * rt2
			dy = sin(cy) * fwd2 + cos(cy) * rt2
		P.x += dx * sp * dt
		P.y += dy * sp * dt
		if P.swing <= 0 and not inp.get("fp", false):
			P.face = atan2(dy, dx)
		P.walk += dt * 11 * minf(1, m * 1.4)
	P["moving"] = 1 if m > .12 and P.dash == null else 0
	collide_p()
	P.lavaT -= dt
	if P.lavaT <= 0 and P.dash == null and world.in_lava(P.x, P.y):
		P.lavaT = .5
		hurt_p(st.maxHp * .06)
		burst(P.x, P.y, "#ff8a3d", 6, 120, 3)
	var zn = -2 if dg != null else (-1 if town else world.tier_at(P.x, P.y))
	if zn == -2:
		P.zone = -2
	elif zn != P.zone:
		P.zt += dt
		if P.zone == -9 or zn < 0 or P.zt > .8:
			var first: bool = P.zone == -9
			P.zone = zn
			P.zt = 0.0
			if not first:
				toast(town_name() if zn < 0 else DB.TIER_NAMES[zn], "#ffffff" if zn < 0 else DB.TIER_COL[zn])
				if zn >= 0 and P.lv < DB.TIER_LV[zn][0] - 2:
					log_("Dikkat: buradaki canavarlar Lv." + str(DB.TIER_LV[zn][0]) + "+")
	else:
		P.zt = 0.0
	if inp.atk:
		attack()

func _eshot(m: Dictionary, k: String, a: float, v: float, dmg: float, r: float, h: float, col := "") -> void:
	proj.append({"id": uid(), "k": k, "enemy": true, "x": m.x + cos(a) * m.r, "y": m.y + sin(a) * m.r * .7, "vx": cos(a) * v, "vy": sin(a) * v,
		"life": 2.2, "dmg": dmg, "r": r, "h": h, "col": col, "dead": false})

func boss_ai(m: Dictionary, dt: float, d: float) -> void:
	var T: String = DB.BOSS_AI.get(m.type, m.type)
	if m.charge != null:
		var c: Dictionary = m.charge
		c.t -= dt
		if c.pre > 0:
			c.pre -= dt
			if c.pre <= 0:
				var a = atan2(P.y - m.y, P.x - m.x)
				var v: float = c.get("spd", 640)
				c.vx = cos(a) * v
				c.vy = sin(a) * v
				m.face = a
				beep(110, .4, "sawtooth", .05, -50)
		else:
			m.x += c.vx * dt
			m.y += c.vy * dt
			m.moving = 1
			if not c.hit and d < m.r + 22:
				c.hit = true
				hurt_p(m.atk * 1.3)
			burst(m.x, m.y, "#dfe8f0" if T == "akboru" else "#ff7a3d", 2, 80, 4)
		if c.t <= 0:
			m.charge = null
		for tw in world.towns:
			var dx: float = m.x - tw.x
			var dy: float = m.y - tw.y
			var r = U.hyp(dx, dy)
			var R: float = tw.r + 100
			if r < R and r > 0 and dg == null:
				m.x = tw.x + dx / r * R
				m.y = tw.y + dy / r * R
				m.charge = null
		if m.dg:
			dg_clamp(m)
		else:
			m.x = clampf(m.x, 60, W - 60)
			m.y = clampf(m.y, 60, W - 60)
		return
	if m.blink != null:
		var b: Dictionary = m.blink
		b.t -= dt
		if b.t <= 0:
			m.x = b.x
			m.y = b.y
			m.blink = null
			fx("ring", m.x, m.y, {"life": .5, "R": 140, "col": "#b48cff"})
			burst(m.x, m.y, "#8a5cff", 24, 260, 4)
			if U.dist(m, P) < 140:
				hurt_p(m.atk * 1.1)
			beep(90, .4, "sine", .06, -40)
		return
	m.fb -= dt
	m.ch -= dt
	m.sp -= dt
	if m.swv != null:
		m.swv.t -= dt
		if m.swv.t <= 0:
			fx("ring", m.x, m.y, {"life": .5, "R": 200, "col": "#c07bff"})
			burst(m.x, m.y, "#8a5cff", 20, 260, 4)
			shake(.3)
			if U.dist(m, P) < 195:
				hurt_p(m.atk * 1.2)
			m.swv = null
	var a0 = atan2(P.y - m.y, P.x - m.x)
	match T:
		"ejder":
			if m.fb <= 0 and d < 620:
				m.fb = 3.2
				for i in range(-3, 4):
					_eshot(m, "fire", a0 + i * .16, 330, m.atk * .5, 14, 60)
				beep(160, .3, "sawtooth", .04, -80)
			if m.ch <= 0 and d < 520:
				m.ch = 8.0
				m.charge = {"pre": .8, "t": 1.45, "hit": false, "spd": 640.0, "vx": 0.0, "vy": 0.0}
		"akboru":
			if m.ch <= 0 and d < 480:
				m.ch = 6.0
				m.charge = {"pre": .6, "t": 1.1, "hit": false, "spd": 720.0, "vx": 0.0, "vy": 0.0}
			if m.sp <= 0:
				m.sp = 12.0
				for i in 3:
					var a = U.rnd(0, TAU)
					mk_mob("kurt", m.x + cos(a) * 70, m.y + sin(a) * 50, maxi(1, m.lv - 2), {"state": "chase"})
				fx("ring", m.x, m.y, {"life": .6, "R": 180, "col": "#e9edf2"})
				log_("Ak Börü uludu, sürü geliyor!")
				beep(300, .6, "sine", .05, -150)
		"karabas":
			if m.fb <= 0 and d < 520:
				m.fb = 3.4
				m.swing = .25
				for i in range(-2, 3):
					_eshot(m, "earrow", a0 + i * .22, 480, m.atk * .6, 8, 30, "#d0d6de")
				beep(700, .1, "triangle", .04, -300)
			if m.sp <= 0:
				m.sp = 14.0
				for i in 2:
					var a = U.rnd(0, TAU)
					mk_mob("haydut", m.x + cos(a) * 70, m.y + sin(a) * 50, maxi(1, m.lv - 2), {"state": "chase"})
				log_("Karabaş adamlarını çağırdı!")
		"kuleb":
			if m.fb <= 0 and d < 420 and m.swv == null:
				m.fb = 6.0
				m.swv = {"t": .9}
				beep(140, .4, "sawtooth", .05, -60)
			if m.sp <= 0:
				m.sp = 11.0
				for i in 3:
					var a = U.rnd(0, TAU)
					mk_mob("kertenkele", m.x + cos(a) * 90, m.y + sin(a) * 70, maxi(1, m.lv - 3), {"dg": 1, "state": "chase"})
				log_("Kule Efendisi uşaklarını çağırdı!")
		"golgekam":
			if m.fb <= 0 and d < 640:
				m.fb = 5.0
				for i in 12:
					_eshot(m, "shade", i / 12.0 * TAU + t, 200, m.atk * .6, 12, 40)
				beep(220, .5, "sine", .05, -120)
			if m.ch <= 0 and d < 700:
				m.ch = 7.0
				var a = U.rnd(0, TAU)
				m.blink = {"t": .8, "x": clampf(P.x + cos(a) * 80, 80, W - 80), "y": clampf(P.y + sin(a) * 80, 80, W - 80)}

func upd_mob(m: Dictionary, dt: float) -> void:
	if m.hit > 0:
		m.hit -= dt
	if m.slow > 0:
		m.slow -= dt
	if el_tick(m, dt):
		return
	if float(m.get("frz", 0.0)) > 0:
		# donmuş: yerinden kıpırdayamaz, saldıramaz
		m.moving = 0
		m.vx *= .8
		m.vy *= .8
		return
	m.acd -= dt
	if m.swing > 0:
		m.swing -= dt
	var alive: bool = started and P != null and P.dead <= 0
	var d: float = U.dist(m, P) if alive else 1e9
	var town: bool = alive and in_town()
	# kamp canavarı kampından 600 pikselden fazla uzaklaşmaz (Metin2 usulü kısa tasma)
	var leash: bool = not m.boss and not m.raid and (U.hyp(m.x - m.sx, m.y - m.sy) > 600 if m.has("slot") else U.hyp(m.x - m.hx, m.y - m.hy) > 900)
	var ag = 950.0 if m.boss or m.raid else (560.0 if m.state == "chase" else 250.0)
	if alive and not town and not leash and d < ag:
		m.state = "chase"
	elif m.state == "chase":
		m.state = "return"
	if m.state != "chase":
		m.charge = null
		m.blink = null
	var mx = 0.0
	var my = 0.0
	var sp: float = m.spd * (.45 if m.slow > 0 else 1.0)
	if m.boss and m.state == "chase":
		boss_ai(m, dt, d)
		if (m.charge != null and m.charge.pre <= 0) or m.blink != null:
			return
	if m.state == "chase":
		m.face = atan2(P.y - m.y, P.x - m.x)
		var rng: float = 300.0 if m.ranged else DB.MOBS[m.type].range + 14.0
		if d > rng:
			mx = cos(m.face)
			my = sin(m.face)
		elif m.acd <= 0 and m.charge == null:
			m.acd = DB.MOBS[m.type].acd * (1.4 if m.ranged else 1.0)
			m.swing = .25
			if m.ranged:
				if m.type == "cadi":
					proj.append({"id": uid(), "k": "fire", "enemy": true, "x": m.x, "y": m.y, "vx": cos(m.face) * 380, "vy": sin(m.face) * 380, "life": 1.0, "dmg": m.atk * .8, "r": 10.0, "h": 34.0, "col": "", "dead": false})
				else:
					proj.append({"id": uid(), "k": "earrow", "enemy": true, "x": m.x, "y": m.y, "vx": cos(m.face) * 520, "vy": sin(m.face) * 520, "life": .8, "dmg": m.atk * .8, "col": DB.BANNERS[m.ban].col, "r": 8.0, "h": 30.0, "dead": false})
			else:
				hurt_p(m.atk * (1.0 - .03 * int(m.get("psn_n", 0)) if float(m.get("psn_t", 0.0)) > 0 else 1.0))
	elif m.state == "return":
		var dx: float = m.hx - m.x
		var dy: float = m.hy - m.y
		var q = U.hyp(dx, dy)
		if q < 30 or m.raid:
			m.state = "idle"
			if not m.has("slot"):
				m.hx = m.x
				m.hy = m.y
		else:
			mx = dx / q
			my = dy / q
			m.face = atan2(dy, dx)
			m.hp = minf(m.maxHp, m.hp + m.maxHp * .25 * dt)
	else:
		m.wt -= dt
		if m.wt <= 0:
			m.wt = U.rnd(1.5, 4)
			m.wa = null if randf() < .5 else U.rnd(0, TAU)
			# kampın dışına dolaşma: merkeze dön
			if m.has("slot") and U.hyp(m.x - m.sx, m.y - m.sy) > float(m.sr):
				m.wa = atan2(m.sy - m.y, m.sx - m.x)
		if m.wa != null:
			mx = cos(m.wa) * .35
			my = sin(m.wa) * .35
			m.face = m.wa
	if m.charge != null:
		mx = 0
		my = 0
	var k = pow(.002, dt)
	m.x += (mx * sp + m.vx) * dt
	m.y += (my * sp + m.vy) * dt
	m.vx *= k
	m.vy *= k
	m.moving = 1 if (mx != 0 or my != 0) else 0
	if m.dg:
		dg_clamp(m)
	else:
		for tw in world.towns:
			var dx: float = m.x - tw.x
			var dy: float = m.y - tw.y
			var r = U.hyp(dx, dy)
			var R: float = tw.r + 40 + m.r
			if r < R and r > 0:
				m.x = tw.x + dx / r * R
				m.y = tw.y + dy / r * R
				if m.state == "chase":
					m.state = "return"
		_river_push(m, 6.0)
		for l in world.lakes:
			var lx: float = m.x - l.x
			var ly: float = m.y - l.y
			var ld = U.hyp(lx, ly)
			var LR: float = l.r - 10
			if ld < LR and ld > 0:
				m.x = l.x + lx / ld * LR
				m.y = l.y + ly / ld * LR
		m.x = clampf(m.x, 30, W - 30)
		m.y = clampf(m.y, 30, W - 30)

func separate() -> void:
	var a = mobs
	var n = a.size()
	for i in n:
		var m: Dictionary = a[i]
		for j in range(i + 1, n):
			var o: Dictionary = a[j]
			var dx: float = o.x - m.x
			var dy: float = o.y - m.y
			if dx > 90 or dx < -90 or dy > 90 or dy < -90:
				continue
			var d = U.hyp(dx, dy)
			if d == 0:
				d = 1
			var R: float = (m.r + o.r) * .85
			if d < R:
				var p = (R - d) / 2
				var ux = dx / d
				var uy = dy / d
				if not m.boss:
					m.x -= ux * p
					m.y -= uy * p
				if not o.boss:
					o.x += ux * p
					o.y += uy * p

func upd_stones(dt: float) -> void:
	for s in stones:
		if s.hit > 0:
			s.hit -= dt
		if s.fall > 0:
			s.fall -= dt
			if s.fall <= 0:
				shake(.45)
				burst(s.x, s.y, "#8a7a9a", 24, 260, 4)
				fx("ring", s.x, s.y, {"life": .5, "R": 160, "col": "#c07bff"})
				beep(60, .5, "sawtooth", .06, -20)
				if P != null and started and U.hyp(P.x - s.x, P.y - s.y) < 120:
					hurt_p(P.st.maxHp * .12)
			continue
		var near: bool = P != null and started and P.dead <= 0 and U.hyp(P.x - s.x, P.y - s.y) < 300
		if P != null and started and not P.tips.has("stone") and U.hyp(P.x - s.x, P.y - s.y) < 450:
			tip("stone")
		if near and s.hp < s.maxHp:
			s.pulse -= dt
			if s.pulse <= 0:
				s.pulse = 6.0
				fx("ring", s.x, s.y, {"life": .5, "R": 150, "col": "#e07bff"})
				burst(s.x, s.y, "#e07bff", 12, 200, 3)
				if U.hyp(P.x - s.x, P.y - s.y) < 150:
					hurt_p(P.st.maxHp * .09)
				beep(70, .3, "sine", .06, -20)
		else:
			s.pulse = maxf(s.pulse, 1.5)
	stones = stones.filter(func(s): return not s.dead)

func upd_proj(dt: float) -> void:
	var fl = foes()
	for p in proj:
		if p.k == "flask":
			p.age += dt
			var tt = minf(1, p.age / p.T)
			p.x = p.sx + (p.tx - p.sx) * tt
			p.y = p.sy + (p.ty - p.sy) * tt
			p.h = 20 + sin(tt * PI) * 90
			if tt >= 1:
				p.dead = true
				aoe(p.tx, p.ty, 95, p.mult, {"kb": 200, "el": "fire"})
				fx("boom", p.tx, p.ty, {"life": .45, "R": 95})
				burst(p.tx, p.ty, "#ff9a3d", 18, 260, 4)
				shake(.2)
				beep(110, .3, "sawtooth", .05, -60)
			continue
		p.x += p.vx * dt
		p.y += p.vy * dt
		p.life -= dt
		if p.life <= 0:
			p.dead = true
		if p.enemy:
			if P != null and started and P.dead <= 0 and U.hyp(p.x - P.x, p.y - P.y) < p.get("r", 8.0) + 14:
				p.dead = true
				hurt_p(p.dmg)
			continue
		for e in fl:
			if e.hp <= 0 or p.hit.has(e.id):
				continue
			if U.hyp(e.x - p.x, e.y - p.y) < e.r + 8:
				p.hit[e.id] = 1
				if p.aoe > 0:
					aoe(p.x, p.y, p.aoe, p.mult, {"kb": 60})
					fx("boom", p.x, p.y, {"life": .3, "R": p.aoe, "col": "#9fd0ff"})
					p.dead = true
					break
				hurt(e, p.mult, {"kb": 60, "el": String(p.get("el", ""))})
				p.pierce -= 1
				if p.pierce < 0:
					p.dead = true
					break
	proj = proj.filter(func(p): return not p.dead)

func upd_drops(dt: float) -> void:
	for d in drops:
		d.age += dt
		if d.z > 0 or d.vz > 0:
			d.vz -= 700 * dt
			d.z += d.vz * dt
			d.x += d.vx * dt
			d.y += d.vy * dt
			if d.z <= 0:
				d.z = 0.0
				d.vz = -d.vz * .35 if d.vz < -120 else 0.0
				d.vx *= .5
				d.vy *= .5
		if P != null and started and P.dead <= 0 and d.age > .4:
			var q = U.hyp(d.x - P.x, d.y - P.y)
			if q < 26:
				pickup(d)
			elif q < 110:
				d.x += (P.x - d.x) / q * 380 * dt
				d.y += (P.y - d.y) / q * 380 * dt
		if d.age > 90:
			d.dead = true
	drops = drops.filter(func(d): return not d.dead)

## Oto toplama süzgecine göre bu ganimet toplanır mı?
static func pick_ok(ap: Dictionary, d: Dictionary) -> bool:
	var f: Dictionary = ap.get("f", {})
	match d.type:
		"gold":
			return f.get("gold", true)
		"hp", "mp":
			return f.get("pot", true)
		"item":
			return f.get(str(int(d.v.r)), true)
	return f.get("mat", true)

func upd_pet(dt: float) -> void:
	var p = pet
	if p == null or P == null:
		return
	var tx: float = P.x - 34
	var ty: float = P.y + 16
	var tgt = null
	var bd = 340.0
	var ap = active_pet()
	var can: bool = ap != null and int(ap.food) >= DB.FEED_AUTO
	for d in drops:
		if not can or not pick_ok(ap, d):
			continue
		if d.type == "item" and P.inv.size() >= DB.BAG:
			continue
		var q = U.hyp(d.x - P.x, d.y - P.y)
		if q < bd and d.age > .5:
			bd = q
			tgt = d
	if tgt != null:
		tx = tgt.x
		ty = tgt.y
	var dx: float = tx - p.x
	var dy: float = ty - p.y
	var d = U.hyp(dx, dy)
	p.moving = 0
	if d > 700:
		p.x = P.x - 30
		p.y = P.y + 10
	elif d > 6:
		var sp = minf(d * 5, 340)
		p.x += dx / d * sp * dt
		p.y += dy / d * sp * dt
		p.face = atan2(dy, dx)
		p.walk += dt * 14
		p.moving = 1
	if tgt != null and d < 18 and P.dead <= 0:
		pickup(tgt)
	p.bite -= dt
	if p.bite <= 0 and P.dead <= 0:
		var alive = mobs.filter(func(m): return m.hp > 0 and not m.dead)
		var e = nearest(p.x, p.y, 36, alive)
		if e != null:
			p.bite = 1.2
			hurt(e, .35, {})

func upd_zones(dt: float) -> void:
	for z in zones:
		z.age += dt
		z.tick -= dt
		if z.tick <= 0 and z.age > .3:
			z.tick = .35
			aoe(z.x, z.y, z.R, .9 * z.pw, {"el": String(z.get("el", ""))})
			if z.get("trap", false) and fmod(z.age, 1.4) < .36:
				fx("ice", z.x, z.y, {"life": .5, "R": z.R})
	zones = zones.filter(func(z): return z.age < z.life)

# Alt sınıfta:
func dg_clamp(_o: Dictionary) -> void: pass
