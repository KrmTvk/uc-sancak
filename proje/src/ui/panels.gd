class_name Panels
## Menü içeriklerini "parça listesi" olarak üretir. Arayüz bu listeyi çizer.
## Parça türleri: h, h3, p, row, acts, tabs, grid, eqrow, irow, bar, map, edit

static func c(col: String, s) -> String:
	return "[color=%s]%s[/color]" % [col, str(s)]

static func b(s) -> String:
	return "[b]%s[/b]" % str(s)

static func esc(s) -> String:
	return str(s).replace("[", "[lb]")

static func btn(lbl: String, a: String, en := true, prim := false) -> Array:
	return [lbl, a, en, prim]

static func msg_part(m: Dictionary) -> Array:
	if not m.has("msg"):
		return []
	return [{"p": c("#7dffb0" if m.get("ok", false) else "#ff8a8a", b(esc(m.msg)))}]

# ---------- eşya ----------
static func item_line(sim: Sim, it: Dictionary) -> String:
	return c(DB.RAR[it.r].c, b(esc(Sim.iname(it)))) + "\n[font_size=13]" + Sim.slot_name(it.slot) + " Lv." + str(it.il) + " · " + ", ".join(Sim.istats(it)) + "[/font_size]"

static func detail(sim: Sim, it: Dictionary) -> Array:
	var P = sim.P
	var R: Dictionary = DB.RAR[it.r]
	var cur = P.eq.get(it.slot)
	var worn: bool = cur != null and cur.id == it.id
	var ok: bool = P.lv >= Sim.ireq(it)
	var out = []
	var s = c(R.c, b(esc(Sim.iname(it)))) + "\n" + Sim.slot_name(it.slot) + " · Lv." + str(it.il) + " · " + R.n + (" · takılı" if worn else "") + ("" if ok else " · " + c("#ff8a8a", "Lv." + str(Sim.ireq(it)) + " gerekir"))
	if it.slot == "sil" and int(it.get("cls", P.cls)) != P.cls:
		s += " · " + c("#ff8a8a", DB.CLASSES[int(it.cls)].name + " silahı")
	s += "\n" + "\n".join(Sim.istats(it))
	if String(it.get("set", "")) != "" and DB.SETS.has(it.set):
		var S: Dictionary = DB.SETS[it.set]
		var n := 0
		for k in P.eq:
			if P.eq[k] != null and String(P.eq[k].get("set", "")) == it.set:
				n += 1
		s += "\n" + c(S.c, b(S.n + " (" + str(n) + "/4 giyili)"))
		for e in S.b:
			s += "\n" + (c("#7dffb0", "✓ ") if n >= e[0] else "· ") + str(e[0]) + " parça: " + Sim.bon_text(e[1])
	if not worn and (it.slot != "sil" or int(it.get("cls", P.cls)) == P.cls):
		var dp: int = sim.power_with(it) - sim.power()
		s += "\n" + b("Güç: ") + (c("#7dffb0", "▲ +" + U.fmt(dp)) if dp > 0 else (c("#ff8a8a", "▼ " + U.fmt(dp)) if dp < 0 else "değişmez"))
	if not worn and cur != null:
		var a = Sim.imap(it)
		var bb = Sim.imap(cur)
		var keys = a.keys()
		for k in bb.keys():
			if not k in keys:
				keys.append(k)
		var parts = []
		for k in keys:
			var d: int = int(a.get(k, 0)) - int(bb.get(k, 0))
			if d != 0:
				parts.append(c("#7dffb0" if d > 0 else "#ff8a8a", Sim.fstat(k, d)))
		s += "\nTaktığına göre: " + (" · ".join(parts) if parts.size() > 0 else "aynı değerler")
	if it.r >= 1:
		var sk = []
		for cr in sim.socks(it):
			if cr == null:
				sk.append("boş")
			else:
				sk.append(c(DB.MATS[cr][1], DB.MATS[cr][0] + " (+%" + str(DB.CRY[cr][1]) + " " + DB.CRY[cr][2] + ")"))
		s += "\nKristal yuvaları: " + " · ".join(sk)
	out.append({"p": s, "box": R.c})
	if it.r >= 1 and sim.socks(it).has(null):
		var bs = []
		for k in DB.CRY:
			if P.mat.get(k, 0) > 0:
				bs.append(btn(DB.MATS[k][0] + " tak (" + str(P.mat[k]) + ")", "sock:" + it.id + ":" + k))
		if bs.size() > 0:
			out.append({"acts": bs})
		else:
			out.append({"p": "[font_size=13]Kristalin yok: taş kır, maden kaz.[/font_size]"})
	var acts = []
	if it.r >= 1:
		acts.append(btn("Efsunla (" + str(P.mat.get("efsun", 0)) + " taş)", "efsun:" + it.id, P.mat.get("efsun", 0) > 0))
	if worn:
		acts.append(btn("Çıkar", "uneq:" + it.slot, P.inv.size() < DB.BAG))
	else:
		acts.append(btn("Giy", "eq:" + it.id, ok, true))
		acts.append(btn("Sat: " + U.fmt(Sim.ival(it) * .3) + " altın", "sell:" + it.id))
	out.append({"acts": acts})
	return out

static func bag(sim: Sim, sel: String, m := {}) -> Array:
	var P = sim.P
	var out: Array = [{"h": "Çanta"}, {"p": "%d/%d eşya · %s altın" % [P.inv.size(), DB.BAG, U.fmt(P.gold)]}]
	var eq = []
	for s in DB.SLOTS:
		var it = P.eq.get(s.k)
		var up: int = int(it.get("p", 0)) if it != null else 0
		eq.append({"lbl": s.n + (" +" + str(up) if up > 0 else ""), "it": it, "a": "sel:" + it.id if it != null else "", "sel": it != null and it.id == sel, "slot": s.k})
	out.append({"eqrow": eq})
	var g = []
	for i in DB.BAG:
		var it = P.inv[i] if i < P.inv.size() else null
		g.append({"it": it, "a": "sel:" + it.id if it != null else "", "sel": it != null and it.id == sel})
	out.append({"grid": g})
	var si = sim.find_item(sel) if sel != "" else null
	if si != null:
		out.append_array(detail(sim, si))
	else:
		out.append({"p": "Bir eşyaya dokun: karşılaştır, giy ya da sat."})
	out.append_array(msg_part(m))
	out.append({"acts": [btn("Sıradanları sat", "bulk:0"), btn("Nadire kadar sat", "bulk:1")]})
	out.append({"h3": "Malzemeler"})
	var any = false
	for k in DB.MATS:
		if P.mat.get(k, 0) > 0:
			any = true
			out.append({"row": [c(DB.MATS[k][1], DB.MATS[k][0]), b(P.mat[k])]})
	if not any:
		out.append({"p": "Henüz malzemen yok. Balık tut, maden kaz, taş kır."})
	var tot = 0
	for k in DB.SELLM:
		tot += P.mat.get(k, 0) * DB.MATS[k][2]
	if tot > 0:
		out.append({"acts": [btn("Balık ve cevherleri sat (" + U.fmt(tot) + " altın)", "sellmat:1")]})
	return out

# ---------- köylüler ----------
static func npc_name(sim: Sim, id: String) -> String:
	for n in sim.world.npcs:
		if n.id == id and int(n.get("r", 0)) == int(sim.P.race):
			return n.name
	return id.capitalize()

static func _enh_row(sim: Sim, it: Dictionary) -> Dictionary:
	var P = sim.P
	var n: int = int(it.get("p", 0))
	var nm: String = c(DB.RAR[it.r].c, b(esc(Sim.iname(it))))
	if n >= DB.MAX_PLUS:
		return {"row": [nm + "\n[font_size=13]En üst seviye[/font_size]", ""]}
	var cst = Sim.enh_cost(it)
	var ok: bool = P.gold >= cst.g and P.shards >= cst.s
	var risk: String = c("#7dffb0", "yanmaz") if int(it.r) == 0 else c("#ff6b6b", "başarısızsa YANAR")
	return {"row": [nm + "\n[font_size=13]+" + str(n) + " → +" + str(n + 1) + " · %" + str(DB.ENH_RATE[n]) + " · " + U.fmt(cst.g) + " altın" + (" · " + str(cst.s) + " parça" if cst.s > 0 else "") + " · " + risk + "[/font_size]", ""],
		"btns": [btn("Bas", "enh:" + it.id, ok, true)]}

static func smith(sim: Sim, m := {}) -> Array:
	var P = sim.P
	var out: Array = [{"h": npc_name(sim, "demirci")}, {"p": "Her + eşyanın gücünü artırır. Normal eşya yanmaz; Nadir, Destansı ve Efsanevi eşya başarısız olursa yanar ve çantadan silinir. Koruma Muskası bir kez yanmayı önler."}]
	out.append_array(msg_part(m))
	var mk: int = int(P.mat.get("musk", 0))
	out.append({"row": [c("#ffe08a", b("Koruma Muskası")) + "\n[font_size=13]elinde " + str(mk) + " · " + U.fmt(sim.musk_price()) + " altın[/font_size]", ""], "btns": [btn("Al", "buymusk", P.gold >= sim.musk_price())]})
	out.append({"h3": "Takılı"})
	for s in DB.SLOTS:
		var it = P.eq.get(s.k)
		if it != null:
			out.append(_enh_row(sim, it))
	var bag_items: Array = P.inv.duplicate()
	bag_items.sort_custom(func(x, y): return Sim.ival(x) > Sim.ival(y))
	if bag_items.size() > 0:
		out.append({"h3": "Çantada"})
		for it in bag_items:
			out.append(_enh_row(sim, it))
	out.append({"p": "Altın: " + b(U.fmt(P.gold)) + " · Mühür parçası: " + b(P.shards)})
	return out

static func shop(sim: Sim) -> Array:
	var P = sim.P
	var out: Array = [{"h": npc_name(sim, "aktar")}, {"p": "Kırmızı iksir canının %40'ını, mavi iksir mananın %50'sini doldurur. Köyde can ve mana kendiliğinden hızla dolar."}]
	for e in [["hp", "Kırmızı iksir", 30, P.hpPot], ["mp", "Mavi iksir", 25, P.mpPot]]:
		out.append({"row": [b(e[1]) + "\n[font_size=13]" + str(e[2]) + " altın · elinde " + str(e[3]) + "[/font_size]", ""], "btns": [btn("1 al", "pot:" + e[0] + ":1", P.gold >= e[2]), btn("5 al", "pot:" + e[0] + ":5", P.gold >= e[2] * 5, true)]})
	var ny: int = int(P.mat.get("yem", 0))
	out.append({"row": [c("#e8c890", b("Pet Yemi")) + "\n[font_size=13]40 altın · elinde " + str(ny) + " · " + str(DB.FEED_AUTO) + " yem yiyen pet ganimeti toplar[/font_size]", ""],
		"btns": [btn("1 al", "buyyem:1", P.gold >= 40), btn("10 al", "buyyem:10", P.gold >= 400, true)]})
	out.append({"p": "Altın: " + b(U.fmt(P.gold))})
	return out

# ---------- petler ----------
static func pet_line(pp: Dictionary) -> String:
	var d: Array = Sim.pet_def(pp)
	var R: Dictionary = DB.PET_R[int(pp.r)]
	return c(R.c, b(Sim.pet_name(pp))) + "\n[font_size=13]+%" + str(Sim.pet_bonus(pp)) + " " + DB.PET_BON[d[2]] + " · Lv." + str(pp.lv) + "[/font_size]"

static func pets(sim: Sim, m := {}) -> Array:
	var P = sim.P
	var out: Array = [{"h": "Petler"}, {"p": "%d/%d pet · Yem: %d. Pet yaratıklardan, taşlardan ve onguntan düşer ya da Pazarcıdan alınır. %d yem yiyen pet yerdeki ganimeti kendisi toplar." % [P.pets.size(), DB.MAX_PETS, int(P.mat.get("yem", 0)), DB.FEED_AUTO]}]
	out.append_array(msg_part(m))
	if P.pets.is_empty():
		out.append({"p": b("Henüz petin yok.") + " 4. seviyede ilk petin gelir."})
	for pp in P.pets:
		var on: bool = pp.id == P.pet_on
		var fd: int = int(pp.food)
		var auto: bool = fd >= DB.FEED_AUTO
		var st: String = c("#7dffb0", "Oto toplama açık") if auto else ("Oto toplamaya " + str(DB.FEED_AUTO - fd) + " yem")
		out.append({"row": [pet_line(pp) + "\n[font_size=13]" + ("Yanında · " if on else "") + st + "[/font_size]", ""],
			"btns": [btn("Gönder" if on else "Çağır", "pon:" + pp.id, true, not on), btn("Besle", "feed:" + pp.id)]})
		var acts = []
		if auto:
			acts.append(btn("Toplama ayarı", "pick:" + pp.id))
		acts.append(btn("Sal (" + U.fmt(DB.PET_R[int(pp.r)].price / 4) + ")", "prel:" + pp.id))
		out.append({"acts": acts})
	return out

## Oto toplama penceresi: nadirliğe göre neyin toplanacağını seçtirir.
static func pickf(sim: Sim, id: String) -> Array:
	var pp = sim.pet_by(id)
	if pp == null:
		return [{"h": "Oto Toplama"}, {"p": "Pet bulunamadı."}]
	var out: Array = [{"h": "Oto Toplama"}, {"p": Sim.pet_name(pp) + " yerden neleri toplasın? İşaretli olanları toplar, gerisini sen yürüyerek alırsın."}]
	for e in DB.PICK_F:
		var on: bool = pp.f.get(e[0], true)
		var col: String = DB.RAR[int(e[0])].c if e[0].is_valid_int() else "#f2c94c"
		out.append({"row": [c(col, b(e[1])), ""], "btns": [btn("✓ Topla" if on else "Toplama", "pf:" + id + ":" + e[0], true, on)]})
	out.append({"acts": [btn("Tamam", "pets", true, true)]})
	return out

static func market(sim: Sim, tab: int, m := {}, net = null) -> Array:
	var P = sim.P
	var open = 0
	for l in sim.mk:
		if not l.sold:
			open += 1
	var on: bool = net != null and net.online()
	var out: Array = [{"h": npc_name(sim, "pazar")}, {"tabs": [["Satın al", "mtab:0", tab == 0], ["Oyuncu Pazarı", "mtab:2", tab == 2], ["Tezgâhım" + (" (" + U.fmt(sim.cash) + ")" if sim.cash > 0 else ""), "mtab:1", tab == 1]]}]
	if tab == 2:
		if not on:
			out.append({"p": "%d ilan · %s altın. Oyuncuların tezgâhları; 8 dakikada bir yenilenir." % [sim.bmk.size(), U.fmt(P.gold)]})
			out.append_array(msg_part(m))
			for i in sim.bmk.size():
				var l: Dictionary = sim.bmk[i]
				out.append({"irow": l.it, "l": item_line(sim, l.it) + "\n[font_size=12]" + esc(String(l.seller)) + "[/font_size]",
					"btns": [btn(U.fmt(int(l.price)), "bmk:" + str(i), P.gold >= int(l.price) and P.inv.size() < DB.BAG, true)]})
		else:
			var ls: Array = net.listings.values()
			ls.sort_custom(func(x, y): return int(x.r) > int(y.r) or (int(x.r) == int(y.r) and int(x.price) < int(y.price)))
			out.append({"p": "%d ilan · %s altın. Diğer oyuncuların tezgâhları; aldığın eşya hemen çantana gelir." % [ls.size(), U.fmt(P.gold)]})
			out.append_array(msg_part(m))
			if ls.is_empty():
				out.append({"p": b("Şu an kimse bir şey satmıyor.") + " Tezgâhına ilk sen eşya koy!"})
			for l in ls:
				var mine: bool = String(l.seller) == P.name and int(l.race) == int(P.race)
				var it: Dictionary = l.it
				out.append({"irow": it, "l": item_line(sim, it) + "\n[font_size=12]" + esc(String(l.seller)) + " · " + DB.RACES[int(l.race)].name + "[/font_size]",
					"btns": [btn("Senin" if mine else U.fmt(int(l.price)), "mkbuy:" + str(l.lid), not mine and P.gold >= int(l.price) and P.inv.size() < DB.BAG, true)]})
		return out
	if tab == 1 and on:
		var mine := []
		for l in net.listings.values():
			if String(l.seller) == P.name and int(l.race) == int(P.race):
				mine.append(l)
		out.append({"p": "Tezgâhın çevrimiçi pazarda: koyduğun eşyayı diğer oyuncular alır, para sen oyunda olmasan da gelir. En fazla 6 eşya."})
		out.append_array(msg_part(m))
		if mine.is_empty():
			out.append({"p": b("Tezgâhın boş.")})
		for l in mine:
			out.append({"irow": l.it, "l": item_line(sim, l.it) + "\n[font_size=13]" + U.fmt(int(l.price)) + " altın · alıcı bekliyor[/font_size]", "btns": [btn("Geri al", "mkdel:" + str(l.lid), P.inv.size() < DB.BAG)]})
		out.append({"h3": "Çantandan ekle"})
		if P.inv.is_empty():
			out.append({"p": "Çantan boş."})
		for it in P.inv:
			var bs = []
			for j in DB.MULT.size():
				bs.append(btn(DB.MULT[j][1] + " " + U.fmt(Sim.ival(it) * DB.MULT[j][0]), "mkadd:" + it.id + ":" + str(j), mine.size() < 6))
			out.append({"irow": it, "l": item_line(sim, it), "btns": bs})
		return out
	if tab == 0:
		out.append({"p": "Mallar %d dakika içinde yenilenir. Çanta: %d/%d · %s altın" % [ceili(sim.mk_t / 60.0), P.inv.size(), DB.BAG, U.fmt(P.gold)]})
		for i in sim.stock.items.size():
			var s: Dictionary = sim.stock.items[i]
			out.append({"irow": s.it, "l": item_line(sim, s.it), "btns": [btn(U.fmt(s.price), "buy:" + str(i), P.gold >= s.price and P.inv.size() < DB.BAG, true)]})
		var sp: int = sim.shard_price()
		out.append({"row": [c("#d6a6ff", b("Mühür parçası")) + "\n[font_size=13]Elde " + str(sim.stock.sh) + " tane kaldı[/font_size]", ""], "btns": [btn(U.fmt(sp), "buyshard", sim.stock.sh > 0 and P.gold >= sp, true)]})
		out.append({"row": [c("#7dffb0", b("Efsun Taşı")) + "\n[font_size=13]Eşyanın bonuslarını yeniden belirler · elde " + str(sim.stock.ef) + "[/font_size]", ""], "btns": [btn("900", "buyefsun", sim.stock.ef > 0 and P.gold >= 900, true)]})
		out.append({"row": [c("#f2c94c", b("Beceri Kitabı")) + "\n[font_size=13]Beceriyi 10. seviyenin üstüne taşır · elde " + str(sim.stock.kt) + "[/font_size]", ""], "btns": [btn("1.600", "buykitap", sim.stock.kt > 0 and P.gold >= 1600, true)]})
		if sim.stock.has("pets") and sim.stock.pets.size() > 0:
			out.append({"h3": "Petler"})
			for i in sim.stock.pets.size():
				var pp: Dictionary = sim.stock.pets[i]
				var pr: int = DB.PET_R[int(pp.r)].price
				out.append({"row": [pet_line(pp), ""], "btns": [btn(U.fmt(pr), "buypet:" + str(i), P.gold >= pr and P.pets.size() < DB.MAX_PETS, true)]})
		if not P.horse:
			out.append({"row": [b("Binek kurt") + "\n[font_size=13]Sırtında %50 daha hızlı gidersin. Saldırınca inersin.[/font_size]", ""], "btns": [btn(U.fmt(DB.HORSE), "buyhorse", P.gold >= DB.HORSE, true)]})
	else:
		out.append({"p": "Eşyanı tezgâha koy, sen avlanırken alıcılar gelsin. Ucuz fiyat hızlı, pahalı fiyat yavaş satar. Aynı anda en fazla 6 eşya."})
		if sim.cash > 0:
			out.append({"acts": [btn("Kasayı topla: " + U.fmt(sim.cash) + " altın", "cash", true, true)]})
		if sim.mk.is_empty():
			out.append({"p": b("Tezgâhın boş.")})
		for i in sim.mk.size():
			var l: Dictionary = sim.mk[i]
			out.append({"irow": l.it, "l": c(DB.RAR[l.it.r].c, b(esc(l.it.name))) + "\n[font_size=13]" + U.fmt(l.price) + " altın · " + ("Satıldı" if l.sold else "Alıcı bekliyor") + "[/font_size]",
				"btns": [] if l.sold else [btn("Geri al", "unl:" + str(i), P.inv.size() < DB.BAG)]})
		out.append({"h3": "Çantandan ekle"})
		if P.inv.is_empty():
			out.append({"p": "Çantan boş."})
		for it in P.inv:
			var bs = []
			for j in DB.MULT.size():
				bs.append(btn(DB.MULT[j][1] + " " + U.fmt(Sim.ival(it) * DB.MULT[j][0]), "list:" + it.id + ":" + str(j), open < 6))
			out.append({"irow": it, "l": item_line(sim, it), "btns": bs})
	out.append_array(msg_part(m))
	return out

static func merc(sim: Sim, m := {}) -> Array:
	var P = sim.P
	var out: Array = [{"h": "Ağa Bora"}, {"p": "Paralı askerlerim 10 dakika boyunca seninle savaşır. Aynı anda en fazla 2 asker. Ücret: " + b(U.fmt(sim.merc_cost()) + " altın") + " · Altının: " + b(U.fmt(P.gold))}]
	for d in DB.MERC:
		var ac = null
		for x in sim.mercs:
			if x.k == d.k:
				ac = x
		out.append({"row": [b(d.n) + "\n[font_size=13]" + d.d + (" · kalan " + str(ceili(ac.t / 60.0)) + " dk" if ac != null else "") + "[/font_size]", ""], "btns": [btn("Uzat" if ac != null else "Tut", "merc:" + d.k, true, true)]})
	out.append_array(msg_part(m))
	return out

static func dungeon(sim: Sim, m := {}) -> Array:
	var P = sim.P
	var out: Array = [{"h": "Mühür Kulesi"}, {"p": "Kulenin 5 katında dalga dalga canavar bekliyor. Her katı temizleyince kapı açılır, 5. katta Kule Efendisi var. Sonunda altın sandık seni bekler: Destansı eşyalar, Beceri Kitabı, Efsun Taşı."},
		{"row": ["Gereken seviye", b(10)]}, {"row": ["Giriş ücreti", b(U.fmt(sim.dg_cost()) + " altın")]}, {"row": ["Fethettiğin kule", b(P.dgWin)]},
		{"p": "Kulede ölürsen köyde dirilirsin, ilerleme kaybolur. Paralı askerlerin seninle gelir."},
		{"acts": [btn("Kuleye gir", "dg:1", P.lv >= 10 and P.gold >= sim.dg_cost(), true)]}]
	out.append_array(msg_part(m))
	return out

# ---------- karakter menüsü ----------
static func menu(sim: Sim, tab: String, m := {}, conf := false) -> Array:
	var P = sim.P
	var tabs = []
	for e in DB.MT:
		var dot: bool = (e[0] == "durum" and P.sp > 0) or (e[0] == "beceri" and P.kp > 0)
		tabs.append([e[1] + (" •" if dot else ""), "mt:" + e[0], tab == e[0]])
	var out: Array = [{"h": ((P.title + " ") if P.title != "" else "") + P.name}, {"tabs": tabs}]
	out.append_array(msg_part(m))
	match tab:
		"durum": out.append_array(_stats(sim))
		"beceri": out.append_array(_skills(sim))
		"gunluk":
			out.append_array(_login(sim))
			out.append_array(_daily(sim))
		"basarim":
			out.append_array(_titles(sim))
			out.append_array(_ach(sim))
		"harita": out.append_array([{"map": true}, {"p": "Mor: mühür taşları · Kırmızı: boss · Sarı: sandık · Turuncu: savaş meydanı · Beyaz ok: sen."}])
		"klan": out.append_array(_clan(sim, m))
		_: out.append_array(_settings(sim, conf))
	return out

## Unvanlar: kazanılan unvanı tak; takılı olanın bonusu işler ve adının üstünde görünür.
static func _titles(sim: Sim) -> Array:
	var P = sim.P
	var out: Array = [{"h3": "Unvanlar"}]
	for u in DB.UNVAN:
		var have: bool = u[0] in P.get("titles", [])
		var on: bool = String(P.get("title", "")) == u[0]
		var t: String = (c("#ffd34d", b("«" + u[0] + "»")) if have else c("#8a8098", b(u[0]))) + "\n[font_size=13]" + u[1] + " · " + c("#7dffb0", Sim.bon_text(u[4])) + "[/font_size]"
		if on:
			out.append({"row": [t, ""], "btns": [btn("Çıkar", "tit:", true)]})
		elif have:
			out.append({"row": [t, ""], "btns": [btn("Tak", "tit:" + u[0], true, true)]})
		else:
			var v: int = mini(sim._title_val(u[2]), int(u[3]))
			out.append({"row": [t + ("\n[font_size=12]" + U.fmt(v) + " / " + U.fmt(int(u[3])) + "[/font_size]" if int(u[3]) > 1 else ""), ""]})
	return out

## Arena: sıralama, meydan okuma ve arena mağazası
static func arena(sim: Sim, m := {}) -> Array:
	var P = sim.P
	sim.arena_daily()
	var me: int = sim.arena_rank()
	var A: Dictionary = P.arena
	var out: Array = [{"h": npc_name(sim, "arena")}]
	out.append({"p": "Sıran: " + b(str(me) + " / " + str(DB.ARENA_N + 1)) + " · Bugünkü hak: " + b(str(A.t) + "/" + str(DB.ARENA_TICKETS)) +
		" · Arena puanı: " + c("#ffb35c", b(str(A.get("ap", 0)))) + "\n[font_size=13]Üstündeki 5 rakipten birini yen, sıranı al. Arenada ölmezsin, kaybedince ceza yok. 1. sıra: «Arena Şampiyonu» unvanı.[/font_size]"})
	out.append_array(msg_part(m))
	out.append({"h3": "Meydan oku"})
	if me == 1:
		out.append({"p": c("#ffd34d", b("Arenanın şampiyonu sensin!"))})
	for i in range(maxi(0, me - 6), me - 1):
		var rv: Dictionary = sim.arena_rival(i)
		var e: Dictionary = rv.e
		var tag: String = DB.title(int(e.race), int(e.cls), int(e.gen)) + " · " + DB.RACES[int(e.race)].name + " · Lv." + str(rv.lv)
		var pw: int = int(rv.pw * .4)
		var mine: int = sim.power()
		var pc: String = "#7dffb0" if pw < mine * .9 else ("#ff8a8a" if pw > mine * 1.15 else "#ffe08a")
		out.append({"row": [b(str(i + 1) + ". " + esc(String(e.name))) + "\n[font_size=13]" + tag + " · " + c(pc, "Güç " + U.fmt(pw)) + "[/font_size]", ""],
			"btns": [btn("Savaş", "arena:" + str(i), int(A.t) > 0, true)]})
	out.append({"h3": "İlk 3"})
	var top := []
	for i in 3:
		var e: Dictionary = A.lad[i]
		top.append(str(i + 1) + ". " + (b(esc(P.name) + " (sen)") if e.get("me", false) else esc(String(e.name))))
	out.append({"p": "  ".join(top)})
	out.append({"h3": "Arena mağazası"})
	for i in DB.ARENA_SHOP.size():
		var s: Array = DB.ARENA_SHOP[i]
		out.append({"row": [b(s[0]) + "\n[font_size=13]" + str(s[1]) + " arena puanı[/font_size]", ""], "btns": [btn("Al", "ashop:" + str(i), int(A.get("ap", 0)) >= int(s[1]))]})
	return out

## Hoş geldin penceresi: çevrimdışı kazanç ve günlük giriş takvimi
static func hello(sim: Sim, m := {}) -> Array:
	var out: Array = [{"h": "Hoş geldin, " + esc(sim.P.name) + "!"}]
	out.append_array(msg_part(m))
	if not sim.offline.is_empty():
		var o: Dictionary = sim.offline
		var hh: int = int(o.sec) / 3600
		var mm: int = (int(o.sec) % 3600) / 60
		var yok: String = (str(hh) + " saat " if hh > 0 else "") + str(mm) + " dakika"
		out.append({"h3": "Sen yokken"})
		out.append({"row": ["Karakterin " + yok + " boyunca avlandı" + (" (en fazla 8 saat sayılır)" if float(o.h) >= DB.OFF_MAX_H else "") + ":\n" +
			c("#f2c94c", b("+" + U.fmt(int(o.g)) + " altın")) + "  " + c("#7dd3ff", b("+" + U.fmt(int(o.xp)) + " XP")) + ("  +" + str(o.yem) + " Pet Yemi" if int(o.yem) > 0 else "") +
			"\n[font_size=13]~" + str(o.k) + " canavar[/font_size]", ""], "btns": [btn("Topla", "offc", true, true)]})
	out.append_array(_login(sim))
	out.append({"acts": [btn("Oyuna dön", "close", true, sim.offline.is_empty() and not sim.login_can())]})
	return out

static func _login(sim: Sim) -> Array:
	var P = sim.P
	var out: Array = [{"h3": "Günlük giriş ödülü"}, {"p": "Her gün gir, ödül büyüsün. Bir gün kaçırırsan 1. güne dönülür. Bugün: " + b(str(P.login_s) + ". gün")}]
	for i in 7:
		var day: int = i + 1
		var done: bool = day < int(P.login_s) or (day == int(P.login_s) and bool(P.login_c))
		var now: bool = day == int(P.login_s) and not bool(P.login_c)
		var t: String = (c("#7dffb0", "✓ ") if done else "") + b(str(day) + ". gün") + "\n[font_size=13]" + Sim.login_text(DB.LOGIN_R[i], P.lv) + "[/font_size]"
		if now:
			out.append({"row": [c("#ffd34d", t), ""], "btns": [btn("Al", "login", true, true)]})
		else:
			out.append({"row": [t if not done else "[color=#9a8fb0]" + t + "[/color]", ""]})
	return out

static func _clan(sim: Sim, m: Dictionary) -> Array:
	var P = sim.P
	var net = sim.get_meta("net", null)
	var on: bool = net != null and net.online()
	var out: Array = []
	var cl: String = String(P.get("clan", ""))
	if cl != "":
		out.append({"h3": "Klan: " + esc(cl)})
		var mem := []
		if on:
			for o in net.others.values():
				if String(o.get("clan", "")) == cl:
					mem.append(esc(o.name) + " Lv." + str(o.lv))
		out.append({"p": "Çevrimiçi üyeler: " + (", ".join(mem) if mem.size() > 0 else "yalnız sen") + "\nSohbet penceresindeki Klan sekmesi yalnız klanına gider."})
		out.append({"acts": [btn("Klandan ayrıl", "clan:leave")]})
		return out
	out.append({"p": "Bir klan kur ya da var olana katıl. Klan sohbeti yalnız klan üyelerine gider. Klanlar ırka özeldir. Kurmak " + U.fmt(DB.CLAN_COST) + " altın."})
	out.append({"edit": "clan", "text": "", "ph": "Klan adı"})
	out.append({"acts": [btn("Klan kur (" + U.fmt(DB.CLAN_COST) + ")", "clan:create", P.gold >= DB.CLAN_COST, true)]})
	if not on:
		out.append({"h3": "Klanlar"})
		for kn in DB.BOT_CLANS[int(P.race)]:
			var n := 0
			for bt in sim.bots:
				if String(bt.clan) == kn:
					n += 1
			out.append({"row": [b(kn) + "\n[font_size=13]" + str(n) + " üye · çevrimiçi[/font_size]", ""], "btns": [btn("Katıl", "clan:join:" + kn, true, true)]})
		return out
	out.append({"h3": "Klanlar"})
	var any := false
	for k in net.clans:
		if int(k.race) != int(P.race):
			continue
		any = true
		out.append({"row": [b(esc(String(k.name))) + "\n[font_size=13]" + str(k.n) + " üye · " + str(k.on) + " çevrimiçi · lider " + esc(String(k.leader)) + "[/font_size]", ""], "btns": [btn("Katıl", "clan:join:" + String(k.name), true, true)]})
	if not any:
		out.append({"p": "Irkında henüz klan yok, ilkini sen kur."})
	return out

static func _stats(sim: Sim) -> Array:
	var P = sim.P
	var st: Dictionary = P.st
	var cl: Dictionary = DB.CLASSES[P.cls]
	var bn: Dictionary = DB.BANNERS[P.ban]
	var out: Array = [{"h3": "Durum puanı: " + str(P.sp)}]
	for a in DB.ATS:
		out.append({"row": [b(a[1] + " " + str(P.at[a[0]])) + "\n[font_size=13]Puan başına " + a[2] + "[/font_size]", ""], "btns": [btn("+1", "st:" + a[0] + ":1", P.sp > 0), btn("+5", "st:" + a[0] + ":5", P.sp >= 5)]})
	out.append({"acts": [btn("Puanları sıfırla (" + U.fmt(150 * P.lv) + " altın)", "st:reset:0", sim.spent() > 0)]})
	out.append({"h3": "Bilgiler"})
	var rows = [["Seviye", str(P.lv) + (" (ustalık)" if P.lv >= 40 else "") + " · " + U.fmt(P.xp) + " / " + U.fmt(U.xp_need(P.lv)) + " XP"], ["Irk", DB.RACES[P.race].name + " · " + DB.RACES[P.race].town], ["Sancak", bn.name + ", " + bn.bonus], ["Sınıf", cl.name],
		["Ongunlar", str(sim.og_count()) + " / " + str(sim.ong.size()) + " ırkının (+%" + str(int(round(sim.og_count() * DB.ONGUN_B * 100))) + " XP ve altın) · ele geçirdiğin " + str(int(P.get("ogc", 0)))],
		["Can", st.maxHp], ["Mana", st.maxMp], ["Saldırı", int(round(st.atk))], ["Hasar azaltma", "%" + str(int(round((1 - st.dr) * 100)))], ["Kritik", "%" + str(int(round(st.crit * 100)))],
		["Saldırı hızı", "+%" + str(int(round((cl.cd / st.cd - 1) * 100)))], ["Beceri gücü", "+%" + str(int(round((st.skm - 1) * 100)))], ["Can çalma", "%" + str(int(st.g.ls))],
		["XP / altın bonusu", "+%" + str(int(st.g.xp)) + " / +%" + str(int(st.g.gold))], ["Irk / unvan", DB.RACES[P.race].name + " · " + DB.title(P.race, P.cls, P.gen) + " (" + DB.CLASSES[P.cls].name + ")"], ["Kırılan taş", P.stones],
		["Yenilen canavar / boss", U.fmt(P.kills) + " / " + str(P.bosses)], ["Unvan", P.title if P.title != "" else "Henüz yok"], ["Ana hikâye", str(mini(sim.mq.i, DB.MQ.size())) + " / " + str(DB.MQ.size())],
		["Bölge hakimiyeti", "%" + str(int(sim.control))]]
	for r in rows:
		out.append({"row": [r[0], b(esc(r[1]))]})
	out.append({"bar": sim.control / 100.0, "c": bn.col})
	out.append({"p": "Bölgeler: Yeşil Ovalar Lv.1-4 · Kurak Bozkır Lv.5-11 · Kül Toprakları Lv.12-22 · Kor Vadisi Lv.22-34. Boss'lar: Ak Börü Lv.6 · Karabaş Lv.13 · Gölge Kam Lv.23 · Kül Ejderi Lv.36. Bir bölgede 4 mühür taşı kırınca o bölgenin boss'u uyanır."})
	out.append({"p": "Canavar adının rengi seviye farkını gösterir: gri kolay, beyaz denk, turuncu zor, kırmızı tehlikeli. Gece canavarlar %30 güçlü ama %50 fazla XP ve altın verir. Kor Vadisi lav gölleriyle dolu; lavın üstünde durma."})
	out.append({"p": "[font_size=13]Klavye: WASD yürü · fareyle bak (oyuna tıkla), sol tık ya da Boşluk saldırı · ← → dön · 1-2-3 beceri · Q kırmızı, E mavi iksir · F etkileşim · I çanta · R binek · M harita · C bu ekran · Esc fareyi bırak / kapat. Arkadan görünümde sağ tıkla sürükleyerek kamerayı çevir, tekerlekle yakınlaştır. Telefonda sol yarıda yürü, sağ yarıda kaydırarak kamerayı çevir, iki parmakla yakınlaştır. Saldırıya art arda basınca 3'lü kombo yaparsın.[/font_size]"})
	return out

static func _skills(sim: Sim) -> Array:
	var P = sim.P
	var cl: Dictionary = DB.CLASSES[P.cls]
	var out: Array = [{"p": "Beceri puanı: " + b(P.kp) + ". Her geliştirme beceriyi %12 güçlendirir, bekleme süresini %3 kısaltır, etki süresini %5 uzatır."},
		{"p": "10. seviyeden sonra her geliştirme 1 Beceri Kitabı da ister: 11-15 Usta, 16-20 Büyük Usta. Kitabın: " + b(P.mat.get("kitap", 0))}]
	for i in 3:
		var s: Dictionary = cl.sk[i]
		var l: int = P.sl[i]
		var lock: bool = P.lv < s.lv
		var tier = "Sv." + str(l) if l <= 10 else ("Usta " + str(l - 10) if l <= 15 else "Büyük Usta " + str(l - 15))
		var need = l >= 10
		var ok: bool = not lock and P.kp > 0 and l < 20 and (not need or P.mat.get("kitap", 0) > 0)
		var cd: float = s.cd * (1 - .03 * (mini(l, 20) - 1))
		out.append({"row": [b(s.n + " · " + ("Lv." + str(s.lv) + " gerekir" if lock else tier)) + "\n[font_size=13]" + DB.SKD[cl.id][i] + " · " + str(s.mp) + " mana · " + ("%.1f" % cd) + " sn[/font_size]", ""],
			"btns": [btn("Zirve" if l >= 20 else ("Kitapla geliştir" if need else "Geliştir"), "sk:" + str(i), ok, true)]})
	out.append({"p": "[font_size=13]Klavye: 1, 2, 3 tuşları. Telefonda sağ alttaki beceri düğmeleri.[/font_size]"})
	return out

static func _daily(sim: Sim) -> Array:
	var P = sim.P
	sim.daily_check()
	var D: Dictionary = P.daily
	var out: Array = [{"p": "Her gün 4 yeni görev gelir. Her biri " + U.fmt(200 + P.lv * 20) + " altın ve bir kristal verir; hepsini bitirince Efsun Taşı ve Beceri Kitabı kazanırsın."}]
	var left = 0
	for q in D.q:
		if not q.c:
			left += 1
		out.append({"row": [b(("✓ " if q.c else "") + q.t) + "\n[font_size=13]" + str(q.p) + " / " + str(q.n) + "[/font_size]", ""], "dim": q.c})
	out.append({"p": b("Bugünün bütün görevleri bitti.") if D.all else "Kalan: " + str(left)})
	out.append({"h3": "Etkinlikler"})
	out.append({"p": "Sancak Savaşı birkaç dakikada bir Savaş Meydanı'nda başlar (Lv.5+). Hazine sandıkları rastgele belirir; altın ok yerini gösterir. Mühür Kulesi'ne köyün güneybatısındaki kulenin yanındaki bekçiden girilir (Lv.10+). Göl kıyısında balık tutabilir, parlayan kayalarda cevher kazabilirsin."})
	return out

static func _ach(sim: Sim) -> Array:
	var P = sim.P
	var n = 0
	for a in DB.ACH:
		if P.ach.has(a[0]):
			n += 1
	var out: Array = [{"p": str(n) + " / " + str(DB.ACH.size()) + " başarım tamamlandı."}]
	for a in DB.ACH:
		var r: Dictionary = a[5]
		var done: bool = P.ach.has(a[0])
		out.append({"row": [b(("✓ " if done else "") + a[1]) + "\n[font_size=13]" + a[2] + "[/font_size]", "[font_size=13]" + U.fmt(r.g) + " altın" + ("\n" + str(r.sh) + " parça" if r.has("sh") else "") + "[/font_size]"], "dim": not done})
	return out

static func _settings(sim: Sim, conf: bool) -> Array:
	var cfg: Dictionary = sim.get_meta("cfg", {})
	var out: Array = []
	for e in [["music", "Müzik"], ["sfx", "Ses efektleri"]]:
		out.append({"row": [e[1], ""], "btns": [btn("Açık" if cfg.get(e[0], true) else "Kapalı", "cfg:" + e[0], true, cfg.get(e[0], true))]})
	var z: float = float(cfg.get("zoom", 1.0))
	var vn: String = "Yakın" if z > 1.1 else ("Uzak" if z < .9 else "Orta")
	out.append({"row": ["Yakınlık\n[font_size=13]Haritayı ne kadar yakından göreceğini seçer. Dokundukça değişir; iki parmakla da yakınlaştırabilirsin.[/font_size]", ""], "btns": [btn(vn, "cfg:view", true, true)]})
	out.append({"row": ["Grafik kalitesi\n[font_size=13]Telefonda takılma olursa Düşük seç[/font_size]", ""], "btns": [btn("Düşük" if cfg.get("q", "high") == "low" else "Yüksek", "cfg:q", true, true)]})
	out.append({"h3": "Çok oyunculu"})
	out.append({"p": "Sunucu adresini yazıp Bağlan'a bas. Bağlanınca diğer oyuncuları görür, sohbet edersin. Canavarlar ve ganimet şimdilik herkesin kendi dünyasında. Durum: " + b(sim.get_meta("net_status", "Kapalı"))})
	out.append({"edit": "srv", "text": cfg.get("server", "")})
	out.append({"acts": [btn("Bağlan", "net:on", true, true), btn("Bağlantıyı kes", "net:off")]})
	out.append({"h3": "Kayıt"})
	out.append({"p": "Oyun bu cihazda otomatik kaydedilir. Başka cihaza taşımak için kodu kopyala, orada bu alana yapıştırıp yükle."})
	out.append({"acts": [btn("Kayıt kodunu kopyala", "exp:1")]})
	out.append({"edit": "imp", "text": sim.get_meta("code", "")})
	out.append({"acts": [btn("Kodu yükle", "imp:1")]})
	out.append({"h3": "Oyun"})
	if conf:
		out.append({"p": c("#ff8a8a", "Karakterin ve tüm ilerlemen silinecek. Emin misin?")})
		out.append({"acts": [btn("Karakter seçimine dön", "home:1"), btn("Evet, karakteri sil", "cfg:reset2", true, true)]})
	else:
		out.append({"acts": [btn("Karakter seçimine dön", "home:1"), btn("Karakteri sil", "cfg:reset")]})
	out.append({"p": "Üç Sancak · Sürüm " + DB.VERSION})
	out.append({"p": "[font_size=12]Oyun motoru: Godot Engine (MIT). Çizimler Liberated Pixel Cup (LPC) topluluğundan; ayrıntılı liste oyun klasöründeki CREDITS_2D.txt dosyasında. Karakterler: Universal LPC Spritesheet Character Generator (CC-BY-SA 3.0, GPL 3.0, OGA-BY 3.0) - Stephen Challener (Redshrike), Johannes Sjölund (wulax), bluecarrot16, Benjamin K. Smith (BenCreating), ElizaWy, JaidynReiman, Matthew Krohn ve diğerleri. Zemin, ağaç, kaya, ev ve eşyalar: LPC Revised, Eliza Wyatt, Lanea Zimmerman (Sharm), Hyptosis ve diğerleri (OGA-BY 3.0). Su, lav ve çadır: Source of Tales (CC-BY-SA 3.0). Kurt: Stephen Challener ve William Thompson (CC-BY 3.0).[/font_size]"})
	return out

static func ending(sim: Sim) -> Array:
	var P = sim.P
	var tm: int = int(round(P.time / 60.0))
	var tt = (str(tm / 60) + " sa " + str(tm % 60) + " dk") if tm >= 60 else str(tm) + " dk"
	return [{"h": "Destan tamamlandı"}, {"p": "Kül Ejderi düştü ve gökten taş yağması durdu. Mühürleri sen kırdığın için üç sancak yeniden barış içinde. Adın artık her obada " + b("Ejderavcı") + " diye anılıyor."},
		{"row": ["Oynama süresi", b(tt)]}, {"row": ["Seviye", b(P.lv)]}, {"row": ["Yenilen canavar", b(U.fmt(P.kills))]}, {"row": ["Kırılan taş", b(P.stones)]}, {"row": ["Yenilen boss", b(P.bosses)]},
		{"p": "Macera bitmiyor: taşlar düşmeye, boss'lar uyanmaya devam ediyor. Seviye 40'tan sonra dolan her XP çubuğu bir ustalık puanı verir."},
		{"acts": [btn("Maceraya devam et", "close", true, true)]}]
