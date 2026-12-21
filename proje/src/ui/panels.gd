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
	var bk: String = Sim.book_key(it)
	var bgain: int = sim.book_gain(it)
	if bk != "":
		var have: int = int(P.get("book", {}).get(bk, 0))
		s += "\n" + c("#7dd3ff", b("Koleksiyon: ")) + (stars(have) + " kitapta" if have > 0 else "kitapta yok") + " · bu eşya " + stars(Sim.istar(it)) + (c("#7dffb0", " (+" + str(bgain) + " puan)") if bgain > 0 else "")
	s += "\n" + avg_line(sim, it)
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
		if bgain > 0:
			acts.append(btn("Kitaba ekle +" + str(bgain), "bk:" + it.id))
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
	var addable := 0
	for it in P.inv:
		if sim.book_gain(it) > 0:
			addable += 1
	out.append({"acts": [btn("Sırala", "sort", P.inv.size() > 1), btn("Sıradanları sat", "bulk:0"), btn("Nadire kadar sat", "bulk:1"), btn("Koleksiyon" + (" (" + str(addable) + ")" if addable > 0 else ""), "go:kitap", true, addable > 0)]})
	var ae: bool = (P.get("autoeq") == true)
	out.append({"row": ["Daha güçlü eşyayı otomatik giy\n[font_size=12]Kapalıyken ekranda 'Giy' kartı çıkar.[/font_size]", ""], "btns": [btn("Açık" if ae else "Kapalı", "autoeq", true, ae)]})
	out.append({"h3": "Malzemeler"})
	var any = false
	for k in DB.MATS:
		if P.mat.get(k, 0) > 0:
			any = true
			if k in ["harita", "kudret", "kalkan"]:
				var ub: String = "Defineye çık" if k == "harita" else "İç"
				out.append({"row": [c(DB.MATS[k][1], DB.MATS[k][0]), b(P.mat[k])], "btns": [btn(ub, "use:" + k, k != "harita" or P.get("dfn") == null, true)]})
			else:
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
## Köy ortalaması satırı: "Köy ortalaması: 1.240 altın · 7 ilan/satış"
static func avg_line(sim: Sim, it: Dictionary) -> String:
	var a: Dictionary = sim.avg_price(it)
	var note: String = (" · " + str(a.n) + " ilan/satış" + (" (benzer nadirlik)" if a.est else "")) if int(a.n) > 0 else " · tahmini, köyde benzeri yok"
	return c("#f2c94c", "Köy ortalaması: " + U.fmt(int(a.v)) + " altın") + c("#a89cc0", note)

## Fiyat ortalamaya göre: yeşil ucuz, kırmızı pahalı
static func px_cmp(sim: Sim, price: int, it: Dictionary) -> String:
	var a: float = float(sim.avg_price(it, String(it.id)).v)
	var d: float = (float(price) / maxf(1.0, a) - 1.0) * 100.0
	if d <= -3:
		return c("#7dffb0", "ortalamanın %%%d altında" % int(round(-d)))
	if d >= 3:
		return c("#ff8a8a", "ortalamanın %%%d üstünde" % int(round(d)))
	return c("#d8cfe8", "ortalama fiyat")

## Köydeki bir tezgâh
static func stall(sim: Sim, id: int, m := {}) -> Array:
	var P = sim.P
	var st = sim.stall_by_id(id)
	if st == null:
		return [{"h": "Tezgâh"}, {"p": "Bu tezgâh toplanmış."}]
	var out: Array = [{"h": esc(String(st.title))}, {"p": "Satıcı: " + b(esc(String(st.seller))) + " · Altının: " + b(U.fmt(P.gold)) + " · Çanta: %d/%d" % [P.inv.size(), DB.BAG]}]
	out.append_array(msg_part(m))
	var n := 0
	for l in sim.bmk:
		if int(l.get("st", -1)) != id:
			continue
		n += 1
		out.append({"irow": l.it, "l": item_line(sim, l.it) + "\n[font_size=12]" + U.fmt(int(l.price)) + " altın · " + px_cmp(sim, int(l.price), l.it) + "[/font_size]",
			"btns": [btn(U.fmt(int(l.price)), "stbuy:" + String(l.it.id), P.gold >= int(l.price) and P.inv.size() < DB.BAG, true)]})
	if n == 0:
		out.append({"p": "Tezgâhta mal kalmamış."})
	out.append({"p": "[font_size=12]Yeşil fiyat köy ortalamasının altında, kırmızı üstünde demek.[/font_size]"})
	return out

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

static func shop(sim: Sim, title := "") -> Array:
	var P = sim.P
	var out: Array = [{"h": npc_name(sim, "aktar") if title == "" else title}, {"p": "Kırmızı iksir canının %40'ını, mavi iksir mananın %50'sini doldurur. Köyde can ve mana kendiliğinden hızla dolar."}]
	if title != "":
		out.append({"p": "[i]Tarafsız Han'a hoş geldin yolcu. Burada kılıçlar kında kalır; Bozok da Goblin de aynı ateşte ısınır. Kanlı Geçit'e çıkmadan önce heybeni doldur.[/i]", "box": "#e8d39a"})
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
	out.append({"p": "[font_size=13]" + c("#f2c94c", b("Pet seferi: ")) + "yanında olmayan petleri sefere gönder; süre dolunca altın, yem, malzeme ve bazen parça ya da Hazine Haritası getirir. Oyun kapalıyken de sürer. Nadir ve yüksek seviyeli pet daha çok getirir.[/font_size]"})
	out.append_array(msg_part(m))
	if P.pets.is_empty():
		out.append({"p": b("Henüz petin yok.") + " 4. seviyede ilk petin gelir."})
	for pp in P.pets:
		var sl: float = sim.sefer_left(pp)
		if sl >= 0.0:
			# seferdeki pet
			var sd: Dictionary = DB.SEFER[int(pp.sf.d)]
			var left: String = (c("#7dffb0", b("Döndü! Ganimeti topla"))) if sl == 0.0 else (String(sd.n) + " · " + _dur2(sl) + " kaldı")
			out.append({"row": [pet_line(pp) + "\n[font_size=13]" + c("#f2c94c", "Seferde · ") + left + "[/font_size]", ""],
				"btns": [btn("Topla", "seferal:" + pp.id, sl == 0.0, sl == 0.0)], "dim": sl > 0.0})
			continue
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
		if not on:
			var sa := []
			for d in DB.SEFER.size():
				sa.append(btn("Sefer " + _dur2(float(DB.SEFER[d].t)), "sefer:" + pp.id + ":" + str(d)))
			out.append({"acts": sa})
	return out

## 5400 sn -> "1 sa 30 dk"
static func _dur2(sec: float) -> String:
	var s := int(ceil(sec))
	var h := s / 3600
	var mn := (s % 3600) / 60
	if h > 0:
		return str(h) + " sa" + (" " + str(mn) + " dk" if mn > 0 else "")
	if mn > 0:
		return str(mn) + " dk"
	return str(s) + " sn"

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
			out.append({"p": "%d ilan · %s altın. Köydeki tezgâhların malları; 8 dakikada bir yenilenir. Pazar yerinde tezgâhları gezerek de alabilirsin." % [sim.bmk.size(), U.fmt(P.gold)]})
			out.append_array(msg_part(m))
			for i in sim.bmk.size():
				var l: Dictionary = sim.bmk[i]
				out.append({"irow": l.it, "l": item_line(sim, l.it) + "\n[font_size=12]" + esc(String(l.seller)) + " · " + px_cmp(sim, int(l.price), l.it) + "[/font_size]",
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
			for j in DB.PRICE_K.size():
				bs.append(btn(DB.PRICE_K[j][1] + " " + U.fmt(sim.list_price(it, j)), "mkadd:" + it.id + ":" + str(j), mine.size() < 6))
			# fiyat düğmeleri ayrı satırda: dar ekranda eşya yazısı sıkışmasın
			out.append({"irow": it, "l": item_line(sim, it) + "\n[font_size=12]" + avg_line(sim, it) + "[/font_size]", "btns": []})
			out.append({"acts": bs})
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
		out.append({"p": "Eşyanı tezgâha koy; fiyat köy ortalamasına göre belirlenir. Ucuz hızlı, pahalı yavaş satar. Aynı anda en fazla 6 eşya. Köyün pazar yerinde tezgâh açarsan yanından geçenler %d kat sık alır." % int(DB.STALL_BOOST + .5)})
		if sim.cash > 0:
			out.append({"acts": [btn("Kasayı topla: " + U.fmt(sim.cash) + " altın", "cash", true, true)]})
		var my = sim.stall_by_id(int(P.get("tezgah", -1)))
		if my != null:
			out.append({"p": c("#7dffb0", b("Tezgâhın açık: ")) + esc(String(my.title)) + " · yürüyünce toplanır"})
			out.append({"acts": [btn("Tezgâhı topla", "stclose", true)]})
		else:
			out.append({"edit": "stallt", "ph": "Tabela yazısı (ör. Ucuz kılıçlar)", "text": String(P.get("tezgah_t", ""))})
			var has_open: bool = not sim.mk.filter(func(l): return not l.sold).is_empty()
			out.append({"acts": [btn("Pazar yerinde tezgâh aç", "stopen", has_open and sim.world.town_at(P.x, P.y, 40) == int(P.race), true)]})
		if sim.mk.is_empty():
			out.append({"p": b("Tezgâhın boş.")})
		for i in sim.mk.size():
			var l: Dictionary = sim.mk[i]
			out.append({"irow": l.it, "l": c(DB.RAR[l.it.r].c, b(esc(l.it.name))) + "\n[font_size=13]" + U.fmt(l.price) + " altın · " + ("Satıldı" if l.sold else "Alıcı bekliyor · " + px_cmp(sim, int(l.price), l.it)) + "[/font_size]",
				"btns": [] if l.sold else [btn("Geri al", "unl:" + str(i), P.inv.size() < DB.BAG)]})
		out.append({"h3": "Çantandan ekle"})
		if P.inv.is_empty():
			out.append({"p": "Çantan boş."})
		for it in P.inv:
			var bs = []
			for j in DB.PRICE_K.size():
				bs.append(btn(DB.PRICE_K[j][1] + " " + U.fmt(sim.list_price(it, j)), "list:" + it.id + ":" + str(j), open < 6))
			out.append({"irow": it, "l": item_line(sim, it) + "\n[font_size=12]" + avg_line(sim, it) + "[/font_size]", "btns": []})
			out.append({"acts": bs})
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
static func stars(n: int, mx := 6) -> String:
	if n <= 0:
		return c("#6a6078", "☆")
	var col: String = ["#d6d2dc", "#d6d2dc", "#4fa3ff", "#c07bff", "#ff9a3d", "#ff6b8a", "#ffd34d"][clampi(n, 0, 6)]
	return c(col, "★".repeat(n)) + ("" if mx <= 0 else "")

const PAGE_T := {"durum": "Durum", "beceri": "Beceriler", "gunluk": "Günlük Görevler", "basarim": "Unvanlar ve Başarımlar", "harita": "Dünya Haritası",
	"klan": "Klan", "ayar": "Ayarlar", "sinif": "Sınıf", "kitap": "Koleksiyon Kitabı", "otoav": "Oto Av", "kanal": "Kanal Seç", "etkinlik": "Etkinlikler", "giris": "Giriş Ödülleri",
	"uretim": "Üretim", "binek": "Binek", "hikaye": "Hikâye"}

static func menu(sim: Sim, tab: String, m := {}, conf := false) -> Array:
	var P = sim.P
	if tab == "hub" or not PAGE_T.has(tab):
		return hub(sim, m)
	var out: Array = [{"h": "Kanal Seç"}] if tab == "kanal" and bool(sim.get_meta("kprompt", false)) else [{"back": PAGE_T[tab]}]
	if tab == "ayar":
		# ayarlar haritanın köşesindeki dişliden açılır: menüye geri dönüş yok
		out = [{"h": "Ayarlar"}]
	out.append_array(msg_part(m))
	match tab:
		"durum": out.append_array(_stats(sim))
		"beceri": out.append_array(_skills(sim))
		"gunluk": out.append_array(_daily(sim))
		"basarim":
			out.append_array(_titles(sim))
			out.append_array(_ach(sim))
		"harita": out.append_array(_map(sim))
		"klan": out.append_array(_clan(sim, m))
		"sinif": out.append_array(_class(sim))
		"kitap": out.append_array(_book(sim))
		"otoav": out.append_array(_otoav(sim))
		"kanal": out.append_array(_kanal(sim))
		"etkinlik": out.append_array(_events(sim))
		"giris": out.append_array(_login(sim, true))
		"hikaye": out.append_array(_story_page(sim))
		"uretim": out.append_array(_craft(sim))
		"binek": out.append_array(_mount(sim))
		_: out.append_array(_settings(sim, conf))
	return out

## Menü ana sayfası: kategorili düğme ızgarası
static func hub(sim: Sim, m := {}) -> Array:
	var P = sim.P
	var K: Dictionary = sim.kanal()
	var out: Array = [{"h": ((P.title + " ") if P.title != "" else "") + P.name},
		{"p": "Lv." + str(P.lv) + " " + DB.title(P.race, P.cls, P.gen) + " · " + c("#ffd34d", b("Güç " + U.fmt(sim.power()))) + " · " + c(K.c, "Kanal " + str(int(P.get("kanal", 1)) + 1) + " " + K.n)}]
	out.append_array(msg_part(m))
	var addable := 0
	for it in P.inv:
		if sim.book_gain(it) > 0:
			addable += 1
	var badge := {"mt:durum": P.sp, "mt:beceri": P.kp, "mt:giris": 1 if sim.login_can() else 0, "mt:kitap": addable, "mt:etkinlik": 1 if sim.evt.k != "" else 0}
	for sec in DB.HUB:
		out.append({"h3": sec[0]})
		var items := []
		for e in sec[1]:
			var a: String = e[1]
			var lbl: String = e[0]
			if a == "mt:otoav":
				lbl += "\n" + ("Açık" if sim.auto.av else "Kapalı")
			elif a == "mt:kanal":
				lbl += "\n" + K.n
			elif a == "mt:kitap":
				lbl += "\nBasamak " + str(int(P.get("book_t", 0)))
			elif a == "mt:etkinlik" and sim.evt.k != "":
				var ed = sim.evt_def()
				lbl += "\n" + (String(ed.n) if ed != null else "")
			items.append([lbl, a, e[2], int(badge.get(a, 0))])
		out.append({"hub": items})
	out.append({"acts": [btn("Kapat", "close")]})
	return out

## Sınıf: rol, nasıl oynanır, seviye yolu ve elementler
static func _class(sim: Sim) -> Array:
	var P = sim.P
	var cl: Dictionary = DB.CLASSES[P.cls]
	var ci: Dictionary = DB.CINFO[P.cls]
	var out: Array = [{"p": c(DB.RACES[P.race].col, b(DB.title(P.race, P.cls, P.gen))) + " · " + DB.RACES[P.race].name + " " + cl.name + "\n" +
		"[font_size=13]" + DB.TITLES[P.race][P.cls][P.gen][1] + "[/font_size]", "box": DB.RACES[P.race].col}]
	var info := ""
	for r in [["Rol", ci.rol], ["Zorluk", ci.zor], ["Güçlü yanı", ci.guc], ["Dikkat", ci.dik]]:
		info += ("\n" if info != "" else "") + c("#b8aec8", r[0] + ": ") + b(r[1])
	out.append({"p": info})
	out.append({"h3": "Nasıl oynanır?"})
	var tips := ""
	for i in ci.nas.size():
		tips += ("\n" if i > 0 else "") + c("#7dd3ff", b(str(i + 1) + ".")) + " " + ci.nas[i]
	out.append({"p": tips})
	out.append({"h3": "Seviye Yolu"})
	var road: Array = DB.LVROAD[P.cls]
	var open := 0
	for e in road:
		if P.lv >= int(e[0]):
			open += 1
	out.append({"p": "Açık basamak: " + b(str(open) + " / " + str(road.size())) + ". Bu bonuslar kalıcıdır ve kendiliğinden işler."})
	out.append({"bar": float(open) / road.size(), "c": "#7dffb0"})
	for e in road:
		var ok: bool = P.lv >= int(e[0])
		out.append({"row": [(c("#7dffb0", "✓ ") if ok else "") + b("Lv." + str(e[0])) + " · " + Sim.bon_text(e[1]), "Açık" if ok else str(int(e[0]) - P.lv) + " seviye kaldı"], "dim": not ok})
	out.append({"h3": "Elementler"})
	out.append({"p": "Her saldırı becerisinin bir elementi var: vuruşun yanında o elementin etkisini de bırakır."})
	for i in 3:
		var sk: Dictionary = sim.skd(i)
		var el: String = String(sk.get("el", ""))
		if el == "":
			out.append({"row": [b(sk.n), "Destek"]})
		else:
			var E: Dictionary = DB.ELEM[el]
			out.append({"row": [b(sk.n) + "\n[font_size=13]" + E.d + "[/font_size]", c(E.c, b(E.n + " · " + E.e))]})
	return out

## Koleksiyon kitabı
static func _book(sim: Sim) -> Array:
	var P = sim.P
	var bt: String = sim.get_meta("btab", "ozet")
	var pts: int = int(P.get("book_pts", 0))
	var tier: int = int(P.get("book_t", 0))
	var out: Array = []
	var nx = DB.BOOK_T[tier] if tier < DB.BOOK_T.size() else null
	var prev: int = int(DB.BOOK_T[tier - 1][0]) if tier > 0 else 0
	var head: String = b("Basamak " + str(tier) + " / " + str(DB.BOOK_T.size())) + " · " + c("#7dd3ff", b(U.fmt(pts) + " puan"))
	if nx != null:
		head += "\nSonraki basamak: " + U.fmt(int(nx[0])) + " puan (" + str(int(nx[0]) - pts) + " kaldı)\n[font_size=13]Açacağı bonus: " + c("#7dffb0", Sim.bon_text(nx[1])) + " · " + U.fmt(int(nx[2])) + " altın" + (" · " + DB.MATS[nx[3]][0] if String(nx[3]) != "" else "") + "[/font_size]"
	else:
		head += "\nBütün basamaklar açık!"
	out.append({"p": head, "box": "#7dd3ff"})
	if nx != null:
		out.append({"bar": clampf(float(pts - prev) / maxf(1, int(nx[0]) - prev), 0, 1), "c": "#7dd3ff"})
	var tabs := []
	for e in [["ozet", "Özet"], ["sil", "Silahlar"], ["ekip", "Zırh ve takı"], ["set", "Takımlar"], ["canavar", "Canavarlar"]]:
		tabs.append([e[1], "btab:" + e[0], bt == e[0]])
	out.append({"tabs": tabs})
	var bk: Dictionary = P.get("book", {})
	match bt:
		"ozet":
			var tot := {}
			for i in tier:
				for k in DB.BOOK_T[i][1]:
					tot[k] = float(tot.get(k, 0)) + float(DB.BOOK_T[i][1][k])
			out.append({"h3": "Kalıcı bonusların"})
			out.append({"p": Sim.bon_text(tot) if not tot.is_empty() else "Henüz yok. İlk basamak 10 puanda."})
			out.append({"h3": "Çantandan ekle"})
			var any := false
			for it in P.inv:
				var gn: int = sim.book_gain(it)
				if gn > 0:
					any = true
					out.append({"irow": it, "l": c(DB.RAR[it.r].c, b(esc(Sim.iname(it)))) + "\n" + stars(Sim.istar(it)) + "  " + c("#7dffb0", "+" + str(gn) + " puan"), "btns": [btn("Ekle", "bk:" + it.id, true, true)]})
			if not any:
				out.append({"p": "Çantanda kitabı büyütecek eşya yok. Taktıkların eklenmez; çıkarıp ekleyebilirsin."})
			else:
				out.append({"acts": [btn("Normal ve Nadirlerin hepsini ekle", "bk:low")]})
			out.append({"h3": "Nasıl çalışır?"})
			out.append({"p": "[font_size=13]Çantandaki silah, zırh, kask ve takıyı kitaba ekle; eklenen eşya çantadan gider, kitapta yıldız olarak kalır. Nadirlik yıldızı belirler: Normal 1, Nadir 2, Destansı 3, Efsanevi 4; +5 ve üstü 1, +9 bir yıldız daha verir. Daha iyisini ekleyerek yıldızı büyütürsün. Bir takımın 4 parçasını da eklersen ek " + str(DB.BOOK_SET) + " puan. Avladığın canavarlar kitaba kendiliğinden yazılır. Puan biriktikçe basamaklar açılır: her basamak kalıcı bir bonus ve bir kerelik ödül verir.[/font_size]"})
		"sil", "ekip", "set":
			var E: Array = sim.book_entries(bt)
			var n := 0
			var tiles := []
			for e in E:
				var st: int = int(bk.get(e[0], 0))
				if st > 0:
					n += 1
				tiles.append({"slot": e[2], "vis": e[3], "st": st, "n": e[1], "a": "bsel:" + e[0]})
			out.append({"p": "Kayıtlı: " + b(str(n) + " / " + str(E.size()))})
			var sel: String = sim.get_meta("bsel", "")
			for e in E:
				if e[0] == sel:
					var st: int = int(bk.get(e[0], 0))
					var nxt := "Normal bir kopya ekle" if st == 0 else ("Nadir bir kopya ekle" if st == 1 else ("Destansı ya da +5'lik bir kopya ekle" if st == 2 else ("Daha yüksek nadirlik ya da + ekle" if st < 6 else "En üst yıldız")))
					out.append({"p": b(e[1]) + " · " + stars(st) + "\n[font_size=13]Sonraki yıldız için: " + nxt + "[/font_size]", "box": "#7dd3ff"})
			out.append({"book": tiles})
		"canavar":
			var kt: Dictionary = P.get("kt", {})
			var n := 0
			for k in DB.MOBS:
				if int(kt.get(k, 0)) > 0:
					n += 1
			out.append({"p": "Keşfedilen tür: " + b(str(n) + " / " + str(DB.MOBS.size())) + ". Yıldızlar: 1, 25, 100, 400 ve 1.500 kesim. Her yıldız " + str(DB.BOOK_MP) + " puan."})
			for k in DB.MOBS:
				var kc: int = int(kt.get(k, 0))
				var st: int = sim.mob_stars(kc)
				var nxt := ""
				for th in DB.BOOK_MK:
					if kc < th:
						nxt = " · sonraki " + U.fmt(th)
						break
				out.append({"row": [(b(DB.MOBS[k].name) if kc > 0 else c("#8a8098", "???")) + "\n[font_size=13]" + U.fmt(kc) + " kesim" + nxt + "[/font_size]", stars(st, 5) if st > 0 else c("#6a6078", "—")], "dim": kc == 0})
	return out

## Oto Av: başlat, ayarlar, beceri sırası, iksir, oturum istatistikleri
static func _otoav(sim: Sim) -> Array:
	var P = sim.P
	var A: Dictionary = sim.aset()
	var on: bool = sim.auto.av
	var out: Array = []
	var ss: Dictionary = sim.auto_ss
	var stt: String = (c("#7dffb0", b("Oto Av açık")) + " · " + (sim.auto_st if sim.auto_st != "" else "Hazır")) if on else c("#cfc8d8", b("Oto Av kapalı"))
	out.append({"row": [stt + "\n[font_size=13]Av alanı: " + DB.AV_R[int(A.r)][1] + " · " + str(int(DB.AV_R[int(A.r)][0]) / 100) + " birim[/font_size]", ""], "btns": [btn("Durdur" if on else "Başlat", "autoav", true, not on)]})
	var hrs: float = maxf(float(ss.t), 1.0) / 3600.0
	out.append({"h3": "Bu oturum"})
	out.append({"row": ["Süre", b(_dur(float(ss.t)))]})
	out.append({"row": ["Kesim", b(U.fmt(int(ss.k))) + ("  [font_size=12](" + U.fmt(int(ss.k / hrs)) + "/saat)[/font_size]" if float(ss.t) > 60 else "")]})
	out.append({"row": ["Tecrübe", b(U.fmt(int(ss.xp))) + ("  [font_size=12](" + U.fmt(int(ss.xp / hrs)) + "/saat)[/font_size]" if float(ss.t) > 60 else "")]})
	out.append({"row": ["Altın", b(U.fmt(int(ss.g))) + ("  [font_size=12](" + U.fmt(int(ss.g / hrs)) + "/saat)[/font_size]" if float(ss.t) > 60 else "")]})
	out.append({"h3": "Ayarlar"})
	out.append({"opt": "Av alanı", "d": "Başladığın yerin çevresinde avlanır, alanın dışına çıkmaz; hedef kalmayınca geri döner.", "btns": [btn(DB.AV_R[0][1], "as:r0", true, int(A.r) == 0), btn(DB.AV_R[1][1], "as:r1", true, int(A.r) == 1), btn(DB.AV_R[2][1], "as:r2", true, int(A.r) == 2)]})
	for e in [["q", "Görev odaklı", "Görevin istediği canavara ve taşa öncelik verir."], ["stone", "Mühür taşlarına saldır", ""], ["boss", "Bölge boss'larına saldır", "Yalnız çok yakındaysa."],
			["wb", "Dünya boss'una koş", "Dünya boss'u doğunca nerede olursa olsun gider."], ["strong", "Güçlü canavardan uzak dur", "Senden 5 seviye ve daha yüksek canavarlara saldırmaz."]]:
		out.append({"opt": e[1], "d": e[2], "btns": [btn("Açık", "as:" + e[0] + ":1", true, bool(A[e[0]])), btn("Kapalı", "as:" + e[0] + ":0", true, not bool(A[e[0]]))]})
	if DB.CLASSES[P.cls].range > 200:
		out.append({"opt": "Mesafe koru", "d": "Canavar dibine girince geri çekilerek vurur (okçu ve büyücü).", "btns": [btn("Açık", "as:kite:1", true, bool(A.kite)), btn("Kapalı", "as:kite:0", true, not bool(A.kite))]})
	out.append({"h3": "Beceri sırası"})
	out.append({"p": "[font_size=13]Sırada önde olan beceri hazırsa önce o kullanılır. Kapalı beceriyi Oto Av kullanmaz.[/font_size]"})
	var cl: Dictionary = DB.CLASSES[P.cls]
	for j in 3:
		var i: int = int(A.so[j])
		var sk: Dictionary = sim.skd(i)
		var lock: bool = P.lv < int(sk.lv)
		out.append({"row": [b(str(j + 1) + ". " + sk.n) + "\n[font_size=12]" + ("Lv." + str(sk.lv) + "'de açılır" if lock else ("Destek · can azalınca" if i == 2 and P.cls != 1 else "Saldırı")) + "[/font_size]", ""],
			"btns": [btn("Açık" if bool(A.sk[i]) else "Kapalı", "as:sk:" + str(i), true, bool(A.sk[i])), btn("▲", "as:up:" + str(i), j > 0), btn("▼", "as:dn:" + str(i), j < 2)]})
	out.append({"h3": "İksirler"})
	out.append({"row": ["Can iksiri\n[font_size=12]Canın bu oranın altına inince içer[/font_size]", b("%" + str(int(A.hp)))], "btns": [btn("−", "as:hp:-10", int(A.hp) > 10), btn("+", "as:hp:10", int(A.hp) < 80)]})
	out.append({"row": ["Mana iksiri\n[font_size=12]Manan bu oranın altına inince içer[/font_size]", b("%" + str(int(A.mp)))], "btns": [btn("−", "as:mp:-10", int(A.mp) > 0), btn("+", "as:mp:10", int(A.mp) < 60)]})
	out.append({"h3": "Nasıl çalışır?"})
	out.append({"p": "[font_size=13]Başladığın yerin çevresinde canavar keser, becerileri sıraya göre kullanır, canın azalınca iksir içer. Yön çubuğuna dokununca durur, bırakınca kaldığı yerden devam eder. Köyde avlanmaz. Yerdeki ganimeti petin toplar: alt çubukta Pet.[/font_size]"})
	out.append({"acts": [btn("Varsayılana döndür", "as:reset"), btn("Pet toplama ayarı", "pets:1")]})
	return out

static func _dur(s: float) -> String:
	var h: int = int(s) / 3600
	var m: int = (int(s) % 3600) / 60
	return (str(h) + " sa " if h > 0 else "") + str(m) + " dk " + ("" if h > 0 else str(int(s) % 60) + " sn")

## Kanal (dünya modu) seçimi
static func _kanal(sim: Sim) -> Array:
	var P = sim.P
	var cur: int = int(P.get("kanal", 1))
	var pr: bool = bool(sim.get_meta("kprompt", false))
	var out: Array = [{"p": ("Hoş geldin, " + b(esc(P.name)) + "! Hangi kanalda oynamak istersin?\n" if pr else "") + "Karakterin, eşyaların, petlerin ve klanın bütün kanallarda ortak. Kanal canavarların gücünü, ödülleri ve ölüm cezasını belirler. Oyun içinde Menü > Kanal'dan da değiştirebilirsin."}]
	for i in DB.KANAL.size():
		var K: Dictionary = DB.KANAL[i]
		var t: String = c(K.c, b("Kanal " + str(i + 1) + " · " + K.n)) + ("  " + c("#7dffb0", "(son kanalın)" if pr else "(buradasın)") if i == cur else "")
		for d in K.d:
			t += "\n[font_size=13]• " + d + "[/font_size]"
		out.append({"p": t, "box": K.c})
		out.append({"acts": [btn("Gir" if pr or i != cur else "Buradasın", "kanal:" + str(i), pr or i != cur or not bool(P.get("kanal_set", false)), true)]})
	if pr:
		out.append({"acts": [btn("Karakter seçimine dön", "home:1")]})
	return out

## Etkinlik saatleri, dünya boss'u ve diğer olaylar
static func _events(sim: Sim) -> Array:
	var out: Array = []
	var ed = sim.evt_def()
	if sim.evt.k != "" and ed != null:
		out.append({"p": c(ed.c, b(ed.n + " sürüyor")) + "\n" + ed.d + "\nKalan: " + b(_dur(float(sim.evt.t))), "box": ed.c})
	else:
		out.append({"p": "Şu an etkinlik yok. Sonraki etkinlik " + b(_dur(maxf(0, float(sim.evt.t)))) + " sonra başlıyor."})
	out.append({"h3": "Etkinlik saatleri"})
	out.append({"p": "[font_size=13]Her " + str(int(DB.EVT_EVERY / 60)) + " dakikada bir, " + str(int(DB.EVT_LIFE / 60)) + " dakika süren bir etkinlik başlar ve sohbette duyurulur.[/font_size]"})
	for e in DB.EVTS:
		out.append({"row": [c(e.c, b(e.n)) + "\n[font_size=13]" + e.d + "[/font_size]", ""]})
	out.append({"h3": "Dünya boss'u"})
	var st: String = String(sim.wb.st)
	var wt: String = "Doğdu: " + sim.wb_place() if st == "live" else ("1 dakika içinde " + sim.wb_place() + "'da" if st == "warn" else _dur(maxf(0, float(sim.wb.t))) + " sonra")
	out.append({"row": ["Dünya boss'u\n[font_size=13]Lv." + str(DB.WB_MIN_LV) + "+ · haritada taç işareti[/font_size]", b(wt)]})
	out.append({"h3": "Diğer"})
	out.append({"p": "[font_size=13]Sancak Savaşı birkaç dakikada bir Savaş Meydanı'nda başlar (Lv.5+). Hazine sandıkları rastgele belirir; altın ok yerini gösterir. Mühür Kulesi'ne köyündeki Kule Bekçisi'nden girilir (Lv.10+). Arenaya köyündeki Arena Ustası'ndan girilir.[/font_size]"})
	return out

## Canavar seviyesinin rengi: gri kolay, beyaz denk, turuncu zor, kırmızı tehlikeli
static func lvcol(lv: int, plv: int) -> String:
	var d: int = lv - plv
	return "#9a93a6" if d <= -6 else ("#ffffff" if d <= 2 else ("#ffb35c" if d <= 5 else "#ff6b5a"))

## Dünya haritası: neredesin, bölgedeki ve yakınındaki canavarlar, bölgeler ve yerler
static func _map(sim: Sim) -> Array:
	var P = sim.P
	var tr: int = sim.world.tier_at(P.x, P.y)
	var town: int = sim.world.town_at(P.x, P.y)
	var out: Array = []
	# neredesin
	var here: String
	var hcol: String
	if sim.dg != null:
		here = "Arena" if sim.dg.get("arena", false) else "Mühür Kulesi"
		hcol = "#d6a6ff"
	elif town >= 0:
		here = String(sim.world.towns[town].name) + (" (köy)" if int(sim.world.towns[town].race) >= 0 else " (iki ırka açık)")
		hcol = DB.town_col(sim.world.towns[town]).to_html(false)
	else:
		here = DB.TIER_NAMES[tr] + (" · Kanlı Geçit" if absf(P.y - DB.CY) < 900 else "")
		hcol = DB.TIER_COL[tr]
	var info: String = c("#b8aec8", "Buradasın: ") + c(hcol, b(here)) + "  " + c("#b8aec8", "(X " + str(int(P.x / 10)) + " · Y " + str(int(P.y / 10)) + ")")
	if town < 0 and sim.dg == null:
		info += "\n" + c("#b8aec8", "Canavar seviyesi: ") + b("Lv." + str(DB.TIER_LV[tr][0]) + "-" + str(DB.TIER_LV[tr][1])) + " · " + c("#b8aec8", "senin seviyen ") + b(str(P.lv))
	info += "\n" + ("☾ Gece: canavarlar %30 güçlü, %50 fazla ödül" if sim.is_night() else "☀ Gündüz") + " · Kanal " + str(int(P.get("kanal", 1)) + 1) + " " + sim.kanal().n
	out.append({"p": info, "box": hcol})
	out.append({"map": true})
	out.append({"p": "[font_size=12]Beyaz ok ve \"Sen\": konumun · Kırmızı nokta: canavar · Küçük renkli halka: yaratık kampı (rengi zorluğu) · Mor: mühür taşı · Kırmızı halka: boss · Taç: dünya boss'u · Sarı: köylü ve sandık · Kare: ongun taşı · Mavi/kırmızı küçük nokta: oyuncular[/font_size]"})
	# bu bölgenin canavarları
	var want: String = String(sim.quest.m) if sim.quest != null and sim.quest.k == "kill" else ""
	var kt: Dictionary = P.get("kt", {})
	if town < 0 and sim.dg == null:
		out.append({"h3": "Bu bölgede kesilecek canavarlar"})
		var L: Array = DB.TIER_LV[tr]
		for k in DB.TIER_MOBS[tr]:
			var mb: Dictionary = DB.MOBS[k]
			var lvm: int = (L[0] + L[1]) / 2
			var xp: int = int(round(mb.xp * (1 + .32 * (lvm - 1)) * sim.lv_mul(lvm)))
			var t: String = c(lvcol(lvm, P.lv), b(mb.name)) + ("  " + c("#ffd34d", "◆ görev " + str(sim.quest.p) + "/" + str(sim.quest.n)) if k == want else "")
			t += "\n[font_size=12]Lv." + str(L[0]) + "-" + str(L[1]) + " · ~" + U.fmt(xp) + " XP · " + str(mb.gold[0]) + "-" + str(mb.gold[1]) + "+ altın" + (" · uzaktan vurur" if mb.get("ranged", false) else "") + " · kesimin: " + U.fmt(int(kt.get(k, 0))) + "[/font_size]"
			out.append({"row": [t, ""], "btns": [btn("Oto Av", "autoav", not sim.auto.av, true)] if k == DB.TIER_MOBS[tr][0] else []})
		var bt: String = DB.BOSS_T[tr]
		out.append({"row": [c("#ff6b5a", b("Bölge boss'u: " + DB.MOBS[bt].name)) + "\n[font_size=12]Lv." + str(DB.BOSS_LV[tr]) + " · bu bölgede 4 mühür taşı kırılınca uyanır (" + str(int(sim.bc[tr])) + "/4)[/font_size]", ""]})
	# 7.8 yaratık kampları
	if sim.dg == null:
		var ks: Array = sim.world.slots_near(P.x, P.y, 2600)
		out.append({"h3": "Yakındaki kamplar"})
		out.append({"p": "[font_size=12]Canavarlar kamplarda küme küme durur; öldürülen canavar bir süre sonra aynı yerde yeniden doğar. Köyden uzaklaştıkça kampların seviyesi artar.[/font_size]"})
		for s in ks.slice(0, 6):
			out.append(_camp_row(sim, s))
		# seviyene göre: haritanın her yerinden en yakın 4 uygun kamp
		var fit: Array = sim.world.slots.filter(func(s): return absi(int(s.lv) - int(P.lv)) <= 2)
		fit.sort_custom(func(a, bb): return U.hyp(a.x - P.x, a.y - P.y) < U.hyp(bb.x - P.x, bb.y - P.y))
		if not fit.is_empty():
			out.append({"h3": "Seviyene uygun kamplar (Lv." + str(maxi(1, P.lv - 2)) + "-" + str(P.lv + 2) + ")"})
			for s in fit.slice(0, 4):
				out.append(_camp_row(sim, s))
	# yakınındakiler
	var near := {}
	for m in sim.mobs:
		if m.dead or m.hp <= 0 or U.hyp(m.x - P.x, m.y - P.y) > 1000:
			continue
		var key: String = String(m.get("name", DB.MOBS[m.type].name))
		if not near.has(key):
			near[key] = {"n": 0, "lo": 999, "hi": 0, "boss": m.boss, "d": 1e9}
		var e: Dictionary = near[key]
		e.n += 1
		e.lo = mini(e.lo, int(m.lv))
		e.hi = maxi(e.hi, int(m.lv))
		e.d = minf(e.d, U.hyp(m.x - P.x, m.y - P.y))
	out.append({"h3": "Yakınında şu an"})
	if near.is_empty():
		out.append({"p": "Yakında canavar yok." + (" Köyde canavar olmaz; dışarı çık." if town >= 0 else "")})
	else:
		var keys: Array = near.keys()
		keys.sort_custom(func(a, bb): return near[a].d < near[bb].d)
		for k in keys:
			var e: Dictionary = near[k]
			var lv_s: String = "Lv." + str(e.lo) + ("-" + str(e.hi) if e.hi != e.lo else "")
			out.append({"row": [c("#ff6b5a" if e.boss else lvcol(e.hi, P.lv), b(k + " ×" + str(e.n))) + "\n[font_size=12]" + lv_s + " · en yakını " + str(int(e.d / 10)) + " m[/font_size]", ""]})
	# bölgeler
	out.append({"h3": "Bölgeler"})
	for i in DB.TIER_NAMES.size():
		var names := []
		for k in DB.TIER_MOBS[i]:
			names.append(DB.MOBS[k].name)
		var me: bool = i == tr and town < 0 and sim.dg == null
		out.append({"row": [c(DB.TIER_COL[i], b(DB.TIER_NAMES[i])) + (c("#7dffb0", "  ● buradasın") if me else "") + "\n[font_size=12]Lv." + str(DB.TIER_LV[i][0]) + "-" + str(DB.TIER_LV[i][1]) + " · " + ", ".join(names) + " · boss: " + DB.MOBS[DB.BOSS_T[i]].name + " (Lv." + str(DB.BOSS_LV[i]) + ")[/font_size]", ""], "dim": P.lv + 3 < int(DB.TIER_LV[i][0])})
	out.append({"h3": "Yerler · dokun, oraya yürü"})
	var hm: Dictionary = sim.world.home(P.race)
	out.append({"row": [b(DB.RACES[P.race].town) + "\n[font_size=13]Köyün[/font_size]", ""], "btns": [btn("Git", "goto:" + DB.RACES[P.race].town + ":" + str(int(hm.x)) + ":" + str(int(hm.y + 60)), true, true)]})
	var an: Dictionary = sim.world.anit[clampi(int(P.race), 0, 1)]
	out.append({"row": [c("#9fe0ff", b("Işınlanma Anıtı")) + "\n[font_size=13]Köyünde · bölgelere ışınlar[/font_size]", ""], "btns": [btn("Git", "goto:Işınlanma Anıtı:" + str(int(an.x)) + ":" + str(int(an.y + 50)), true, true)]})
	var lbl := {"demirci": "Demirci", "aktar": "Aktar", "pazar": "Pazarcı", "aga": "Ağa", "kule": "Kule Bekçisi", "arena": "Arena"}
	for n in sim.world.npcs:
		if int(n.r) != int(P.race) or n.get("amb", false):
			continue
		out.append({"row": [b(n.name) + "\n[font_size=13]" + lbl.get(n.id, "") + "[/font_size]", ""], "btns": [btn("Git", "goto:" + n.name + ":" + str(int(n.x)) + ":" + str(int(n.y + 40)), true)]})
	var D = P.get("dfn")
	if D != null:
		out.append({"row": [c("#ffe27a", b("Define")) + "\n[font_size=13]" + DB.TIER_NAMES[clampi(int(D.t), 0, 4)] + "[/font_size]", ""], "btns": [btn("Git", "goto:Define:" + str(int(D.x)) + ":" + str(int(D.y)), true, true)]})
	if String(sim.wb.st) == "live" or String(sim.wb.st) == "warn":
		out.append({"row": [c("#ff9a3d", b("Dünya boss'u")) + "\n[font_size=13]" + sim.wb_place() + "[/font_size]", ""], "btns": [btn("Git", "goto:Dünya boss'u:" + str(int(sim.wb.x)) + ":" + str(int(sim.wb.y)), true, true)]})
	for o in sim.ong:
		var own: int = int(o.own)
		out.append({"row": [b(o.name) + "\n[font_size=13]Ongun taşı · " + (c("#7dffb0", "ırkının") if own == P.race else c("#ff8a8a", DB.RACES[clampi(own, 0, 1)].name + " elinde")) + "[/font_size]", ""], "btns": [btn("Git", "goto:" + String(o.name) + ":" + str(int(o.x)) + ":" + str(int(o.y + 70)), true)]})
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
	var sdn: int = sim.sefer_done_n()
	if sdn > 0:
		out.append({"row": [c("#f2c94c", b("Seferden dönen pet: " + str(sdn))) + "\n[font_size=13]Ganimetlerini Petler'den topla.[/font_size]", ""], "btns": [btn("Petler", "pets", true, true)]})
	out.append_array(_login(sim))
	out.append({"acts": [btn("Oyuna dön", "close", true, sim.offline.is_empty() and not sim.login_can())]})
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
	var out: Array = [{"hero": true}, {"h3": "Durum puanı: " + str(P.sp)}]
	for a in DB.ATS:
		out.append({"row": [b(a[1] + " " + str(P.at[a[0]])) + "\n[font_size=13]Puan başına " + a[2] + "[/font_size]", ""], "btns": [btn("+1", "st:" + a[0] + ":1", P.sp > 0), btn("+5", "st:" + a[0] + ":5", P.sp >= 5)]})
	out.append({"acts": [btn("Puanları sıfırla (" + U.fmt(150 * P.lv) + " altın)", "st:reset:0", sim.spent() > 0)]})
	out.append({"h3": "Bilgiler"})
	var rows = [["Seviye", str(P.lv) + (" (ustalık)" if P.lv >= DB.MAX_LV else "") + " · " + U.fmt(P.xp) + " / " + U.fmt(U.xp_need(P.lv)) + " XP"], ["Irk", DB.RACES[P.race].name + " · " + DB.RACES[P.race].town], ["Sancak", bn.name + ", " + bn.bonus], ["Sınıf", cl.name],
		["Ongunlar", str(sim.og_count()) + " / " + str(sim.ong.size()) + " ırkının (+%" + str(int(round(sim.og_count() * DB.ONGUN_B * 100))) + " XP ve altın) · ele geçirdiğin " + str(int(P.get("ogc", 0)))],
		["Can", st.maxHp], ["Mana", st.maxMp], ["Saldırı", int(round(st.atk))], ["Hasar azaltma", "%" + str(int(round((1 - st.dr) * 100)))], ["Kritik", "%" + str(int(round(st.crit * 100)))],
		["Saldırı hızı", "+%" + str(int(round((cl.cd / st.cd - 1) * 100)))], ["Beceri gücü", "+%" + str(int(round((st.skm - 1) * 100)))], ["Can çalma", "%" + str(int(st.g.ls))],
		["XP / altın bonusu", "+%" + str(int(st.g.xp)) + " / +%" + str(int(st.g.gold))], ["Irk / unvan", DB.RACES[P.race].name + " · " + DB.title(P.race, P.cls, P.gen) + " (" + DB.CLASSES[P.cls].name + ")"], ["Kırılan taş", P.stones],
		["Yenilen canavar / boss", U.fmt(P.kills) + " / " + str(P.bosses)], ["Unvan", P.title if P.title != "" else "Henüz yok"], ["Ana hikâye", str(mini(sim.mq.i, DB.MQ.size())) + " / " + str(DB.MQ.size())],
		["Bölge hakimiyeti", "%" + str(int(sim.control))]]
	for r in rows:
		out.append({"row": [r[0], b(esc(r[1]))]})
	out.append({"bar": sim.control / 100.0, "c": bn.col})
	out.append({"p": "Dünya: Bozok başkenti Ak Yurt kuzeyde, Goblin başkenti Kızıl Oyuk güneyde; ortada Kanlı Geçit cephesi, tam merkezinde iki ırka açık Tarafsız Han. Bölgeler her başkentten dışarı doğru zorlaşır: Yeşil Ovalar Lv.1-4 · Kurak Bozkır Lv.5-11 · Kül Toprakları Lv.12-22 (Kanlı Geçit) · Kor Vadisi Lv.22-34 · Ayaz Ufku Lv.34-56 (haritanın doğu ve batı uçları). Batıdaki nehri yolların kestiği sığ geçitlerden geçebilirsin. Boss'lar: Ak Börü Lv.6 · Karabaş Lv.13 · Gölge Kam Lv.23 · Kül Ejderi Lv.36 · Yelbegen Lv.50. Lv.45'ten sonra dünya boss'u Tepegöz olur. Bir bölgede 4 mühür taşı kırınca o bölgenin boss'u uyanır."})
	out.append({"p": "Canavar adının rengi seviye farkını gösterir: gri kolay, beyaz denk, turuncu zor, kırmızı tehlikeli. Gece canavarlar %30 güçlü ama %50 fazla XP ve altın verir. Kor Vadisi lav gölleriyle dolu; lavın üstünde durma."})
	out.append({"p": "[font_size=13]Klavye: WASD yürü · fareyle bak (oyuna tıkla), sol tık ya da Boşluk saldırı · ← → dön · 1-2-3 beceri · Q kırmızı, E mavi iksir · F etkileşim · I çanta · R binek · M harita · C bu ekran · Esc fareyi bırak / kapat. Arkadan görünümde sağ tıkla sürükleyerek kamerayı çevir, tekerlekle yakınlaştır. Telefonda sol yarıda yürü, sağ yarıda kaydırarak kamerayı çevir, iki parmakla yakınlaştır. Saldırıya art arda basınca 3'lü kombo yaparsın.[/font_size]"})
	return out

static func _skills(sim: Sim) -> Array:
	var P = sim.P
	var cl: Dictionary = DB.CLASSES[P.cls]
	var cs: int = int(P.get("sk_set", 0))
	var out: Array = [{"p": "Beceri puanı: " + b(P.kp) + ". Her geliştirme yuvadaki beceriyi %12 güçlendirir, bekleme süresini %3 kısaltır, etki süresini %5 uzatır. Bir yuvadaki iki beceri aynı seviyeyi paylaşır."},
		{"p": "10. seviyeden sonra her geliştirme 1 Beceri Kitabı da ister: 11-15 Usta, 16-20 Büyük Usta. Kitabın: " + b(P.mat.get("kitap", 0))}]
	out.append({"opt": "Beceri seti", "d": "Her yuvada hangi becerinin kullanılacağını iki ayrı sette saklayabilirsin; set değiştirince düğmeler hemen değişir.", "btns": [btn("Set 1", "skset:0", true, cs == 0), btn("Set 2", "skset:1", true, cs == 1)]})
	var names := ["Saldırı", "Alan", "Destek"]
	for i in 3:
		var s: Dictionary = cl.sk[i]
		var alt: Dictionary = DB.SK_ALT[P.cls][i]
		var l: int = P.sl[i]
		var lock: bool = P.lv < s.lv
		var tier = "Sv." + str(l) if l <= 10 else ("Usta " + str(l - 10) if l <= 15 else "Büyük Usta " + str(l - 15))
		var need = l >= 10
		var ok: bool = not lock and P.kp > 0 and l < 20 and (not need or P.mat.get("kitap", 0) > 0)
		var v: int = sim.skv(i)
		out.append({"h3": str(i + 1) + ". yuva · " + names[i] + " · " + ("Lv." + str(s.lv) + " gerekir" if lock else tier)})
		for k in 2:
			var d: Dictionary = s if k == 0 else alt
			var el: String = DB.SK_EL[P.cls][i] if k == 0 else String(alt.el)
			var cd: float = float(d.cd) * (1 - .03 * (mini(l, 20) - 1))
			var desc: String = DB.SKD[cl.id][i] if k == 0 else String(alt.d)
			var lk: bool = P.lv < int(d.lv)
			var et: String = (" · " + c(DB.ELEM[el].c, DB.ELEM[el].n)) if el != "" else ""
			var t: String = (c("#7dffb0", "● ") if v == k and not lk else "") + b(d.n) + "\n[font_size=13]" + desc + " · " + str(d.mp) + " mana · " + ("%.1f" % cd) + " sn" + et + "[/font_size]"
			var bl: String = "Seçili" if v == k else ("Lv." + str(d.lv) if lk else "Seç")
			out.append({"row": [t, ""], "btns": [btn(bl, "skpick:" + str(i) + ":" + str(k), not lk and v != k, false)], "dim": lk})
		out.append({"acts": [btn(("Zirve" if l >= 20 else ("Kitapla geliştir" if need else "Geliştir")) + " (yuva " + str(i + 1) + ")", "sk:" + str(i), ok, true)]})
	out.append({"p": "[font_size=13]Klavye: 1, 2, 3 tuşları. Telefonda sağ alttaki beceri düğmeleri.[/font_size]"})
	return out

## Kamp satırı: ad, seviye, canavarı, kaçı ayakta, uzaklık ve "Git"
static func _camp_row(sim: Sim, s: Dictionary) -> Dictionary:
	var P = sim.P
	var st: Dictionary = sim.slot_state(s)
	var mb: Dictionary = DB.MOBS[s.type]
	var dm: int = int(U.hyp(s.x - P.x, s.y - P.y) / 10)
	var nm: String = DB.camp_name(s)
	var t: String = c(lvcol(int(s.lv), P.lv), b(nm + " · Lv." + str(s.lv)))
	t += "\n[font_size=12]" + String(mb.name) + " · " + str(st.alive) + "/" + str(s.n) + " canavar · " + str(dm) + " m · " + DB.TIER_NAMES[int(s.t)] + "[/font_size]"
	return {"row": [t, ""], "btns": [btn("Git", "goto:" + nm + ":" + str(int(s.x)) + ":" + str(int(s.y)), dm > 25, true)]}

static func _story_page(sim: Sim) -> Array:
	var P = sim.P
	var out: Array = [{"p": "Çatlak mühürlerin ve üçüncü sancağın destanı. Ana görevlerde ilerledikçe yeni bölümler açılır; açılan bölümü yeniden okuyabilirsin."}]
	var open: Array = sim.story_list()
	for ch in DB.STORY[clampi(int(P.race), 0, 1)]:
		var i: int = int(ch[0])
		var on: bool = open.has(i)
		var t: String = String(DB.STORY_T.get(i, "Bölüm"))
		out.append({"row": [(b(t) if on else c("#8a7f9a", "??? · kilitli")) + "\n[font_size=12]" + (String(ch[1][0][1]).replace("{ad}", P.name).substr(0, 64) + "…" if on else "Ana görevde ilerleyince açılır.") + "[/font_size]", ""],
			"btns": [btn("Oku", "story:" + str(i), on, on)], "dim": not on})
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
	out.append({"acts": [btn("Etkinlikler ve dünya boss'u", "mt:etkinlik")]})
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

static func _login(sim: Sim, full := false) -> Array:
	var P = sim.P
	sim.login_check()
	var n: int = int(P.get("login_n", 0))
	var can: bool = sim.login_can()
	var md: int = Sim.month_days()
	var out: Array = [] if full else [{"h3": "Giriş ödülü"}]
	out.append({"p": "Bu ay " + b(str(n) + " / " + str(md)) + " günün ödülü alındı. Her gün gir, sıradaki günün ödülünü al; yıldızlı günlerde büyük ödül var."})
	if can:
		var r: Dictionary = Sim.login_r(n + 1)
		out.append({"row": [c("#ffd34d", b(str(n + 1) + ". gün" + (" ★" if Sim.login_big(n + 1) else ""))) + "\n[font_size=13]" + Sim.login_text(r, P.lv) + "[/font_size]", ""], "btns": [btn("Al", "login", true, true)]})
	else:
		out.append({"p": c("#7dffb0", "Bugünün ödülünü aldın. Yarın yine gel!")})
	if full:
		var tiles := []
		for d in range(1, md + 1):
			var r: Dictionary = Sim.login_r(d)
			var g: int = sim.login_gold(int(r.get("g", 0)))
			var ex := ""
			if r.has("pet"):
				ex = "Pet"
			elif r.has("it"):
				ex = "Eşya"
			elif r.has("musk"):
				ex = "Muska"
			elif r.has("yem"):
				ex = "Yem"
			elif r.has("hp"):
				ex = "İksir"
			tiles.append({"d": d, "st": 2 if d <= n else (1 if d == n + 1 and can else 0), "big": Sim.login_big(d), "g": U.fmt(g) if g < 10000 else str(snappedf(g / 1000.0, .1)) + "k", "ex": ex})
		out.append({"cal": tiles})
	else:
		out.append({"acts": [btn("Takvimi gör", "go:giris")]})
	return out

static func _settings(sim: Sim, conf: bool) -> Array:
	var cfg: Dictionary = sim.get_meta("cfg", {})
	var st: String = sim.get_meta("stab", "ses")
	var tabs := []
	for e in DB.SET_TABS:
		tabs.append([e[1], "stab:" + e[0], st == e[0]])
	var out: Array = [{"tabs": tabs}]
	match st:
		"ses":
			out.append({"slider": "Ana ses", "d": "Oyundaki bütün seslerin seviyesi.", "k": "vol", "v": int(cfg.get("vol", 80))})
			out.append(_onoff(cfg, "music", "Müzik", "Arka plan ezgileri."))
			out.append(_onoff(cfg, "sfx", "Ses efektleri", "Saldırı, beceri ve ganimet sesleri."))
		"goruntu":
			out.append({"opt": "Grafik kalitesi", "d": "Telefonda takılma olursa Düşük seç.", "btns": [btn("Düşük", "set:q:low", true, cfg.get("q", "high") == "low"), btn("Yüksek", "set:q:high", true, cfg.get("q", "high") != "low")]})
			out.append(_onoff(cfg, "smooth", "Görüntü yumuşatma", "Piksel kenarlarını yumuşatır. Kapalıyken klasik piksel görünüm."))
			out.append(_onoff(cfg, "weather", "Hava ve ortam", "Yağmur, kar, toz fırtınası, kül ve kıvılcım; gündüz kelebek, gece ateş böceği."))
			out.append({"opt": "FPS sınırı", "d": "Düşük değer pili ve ısınmayı azaltır.", "btns": [btn("30", "set:fps:30", true, int(cfg.get("fps", 60)) == 30), btn("60", "set:fps:60", true, int(cfg.get("fps", 60)) == 60)]})
			var z: float = float(cfg.get("zoom", 1.0))
			out.append({"opt": "Yakınlık", "d": "Haritayı ne kadar yakından göreceğin. İki parmakla da yakınlaştırabilirsin.", "btns": [btn("Uzak", "set:zoom:0.8", true, z < .9), btn("Orta", "set:zoom:1.0", true, z >= .9 and z <= 1.1), btn("Yakın", "set:zoom:1.3", true, z > 1.1)]})
		"ekran":
			var o: int = int(cfg.get("orient", 0))
			out.append({"opt": "Ekran yönü", "d": "Dikey: telefon dik. Yatay: telefonu sola yatır. Otomatik: telefonu nasıl tutarsan. Ekran döndürme kilidin açık olmasa da oyun döner.", "btns": [btn("Dikey", "set:orient:0", true, o == 0), btn("Yatay", "set:orient:1", true, o == 1), btn("Otomatik", "set:orient:2", true, o == 2)]})
			var u: int = int(cfg.get("ui", 1))
			out.append({"opt": "Arayüz boyutu", "d": "Düğmelerin, yazıların ve menülerin boyu.", "btns": [btn("Küçük", "set:ui:0", true, u == 0), btn("Normal", "set:ui:1", true, u == 1), btn("Büyük", "set:ui:2", true, u == 2)]})
			out.append(_onoff(cfg, "dmg", "Hasar sayıları", "Vuruş rakamları ekranda uçuşur."))
			out.append(_onoff(cfg, "chat", "Sohbet kutusu", "Sol alttaki açılır kapanır sohbet kutusu."))
			out.append({"slider": "Arayüz saydamlığı", "d": "Can çubuğu, görev kutusu, harita, alt menü ve sohbet. Tamamen kaybolmaz.", "k": "ua", "v": int(cfg.get("ua", 100)), "min": 40})
		"kontrol":
			out.append(_onoff(cfg, "lefty", "Solak düzen", "Savaş düğmeleri solda, yön çubuğu sağda.", false))
			out.append({"opt": "Yön çubuğu", "d": "Serbest: parmağının değdiği yerde çıkar. Sabit: hep aynı yerde durur.", "btns": [btn("Serbest", "set:joyfix:0", true, not bool(cfg.get("joyfix", false))), btn("Sabit", "set:joyfix:1", true, bool(cfg.get("joyfix", false)))]})
			var jk: float = float(cfg.get("joyk", 1.0))
			out.append({"opt": "Yön çubuğu boyu", "d": "", "btns": [btn("Küçük", "set:joyk:0.8", true, jk < .9), btn("Orta", "set:joyk:1.0", true, jk >= .9 and jk <= 1.1), btn("Büyük", "set:joyk:1.25", true, jk > 1.1)]})
			out.append({"slider": "Düğme saydamlığı", "d": "Savaş düğmelerinin saydamlığı. Tamamen kaybolmaz.", "k": "ba", "v": int(cfg.get("ba", 100)), "min": 35})
			out.append({"p": "[font_size=13]Klavye: WASD yürü · Boşluk ya da sol tık saldırı · 1-2-3 beceri · Q kırmızı, E mavi iksir · F etkileşim · I çanta · R binek · O oto av · M harita · C durum · Esc kapat.[/font_size]"})
		_:
			out.append(_onoff(cfg, "tips", "Kılavuz ipuçları", "Yeni başlayanlara ne yapacağını gösteren ipuçları."))
			out.append({"h3": "Çok oyunculu"})
			out.append({"p": "Sunucu adresini yazıp Bağlan'a bas. Bağlanınca diğer oyuncuları görür, sohbet edersin. Durum: " + b(sim.get_meta("net_status", "Kapalı"))})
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
				out.append({"acts": [btn("Karakter seçimine dön", "home:1", true, true), btn("Ayarları sıfırla", "set:reset:1"), btn("Karakteri sil", "cfg:reset")]})
			out.append({"p": "Üç Sancak · Sürüm " + DB.VERSION})
			out.append({"p": "[font_size=12]Oyun motoru: Godot Engine (MIT). Çizimler Liberated Pixel Cup (LPC) topluluğundan; ayrıntılı liste oyun klasöründeki CREDITS_2D.txt dosyasında. Karakterler: Universal LPC Spritesheet Character Generator (CC-BY-SA 3.0, GPL 3.0, OGA-BY 3.0) - Stephen Challener (Redshrike), Johannes Sjölund (wulax), bluecarrot16, Benjamin K. Smith (BenCreating), ElizaWy, JaidynReiman, Matthew Krohn ve diğerleri. Zemin, ağaç, kaya, ev ve eşyalar: LPC Revised, Eliza Wyatt, Lanea Zimmerman (Sharm), Hyptosis ve diğerleri (OGA-BY 3.0). Su, lav ve çadır: Source of Tales (CC-BY-SA 3.0). Kurt: Stephen Challener ve William Thompson (CC-BY 3.0).[/font_size]"})
	return out

static func _onoff(cfg: Dictionary, k: String, lbl: String, d: String, def := true) -> Dictionary:
	var on: bool = bool(cfg.get(k, def))
	return {"opt": lbl, "d": d, "btns": [btn("Açık", "set:" + k + ":1", true, on), btn("Kapalı", "set:" + k + ":0", true, not on)]}

static func ending(sim: Sim) -> Array:
	var P = sim.P
	var tm: int = int(round(P.time / 60.0))
	var tt = (str(tm / 60) + " sa " + str(tm % 60) + " dk") if tm >= 60 else str(tm) + " dk"
	return [{"h": "Destan tamamlandı"}, {"p": "Kül Ejderi düştü ve gökten taş yağması durdu. Mühürleri sen kırdığın için üç sancak yeniden barış içinde. Adın artık her obada " + b("Ejderavcı") + " diye anılıyor."},
		{"row": ["Oynama süresi", b(tt)]}, {"row": ["Seviye", b(P.lv)]}, {"row": ["Yenilen canavar", b(U.fmt(P.kills))]}, {"row": ["Kırılan taş", b(P.stones)]}, {"row": ["Yenilen boss", b(P.bosses)]},
		{"p": "Macera bitmiyor: taşlar düşmeye, boss'lar uyanmaya devam ediyor. Seviye 40'tan sonra dolan her XP çubuğu bir ustalık puanı verir."},
		{"acts": [btn("Maceraya devam et", "close", true, true)]}]

## Üretim: malzemelerden iksir, taş, harita ve eşya
static func _craft(sim: Sim) -> Array:
	var P = sim.P
	var out: Array = [{"p": "Balık tut, cevher kaz, taş kır: topladığın malzemelerden iksir, efsun taşı, hazine haritası ve eşya üret. Malzemelerin çantanın altında yazar."}]
	var eb = P.get("ebuf")
	if eb is Dictionary and not eb.is_empty():
		var t := ""
		for k in eb:
			t += ("  " if t != "" else "") + c(DB.MATS[k][1], DB.MATS[k][0]) + " " + _dur(float(eb[k]))
		out.append({"p": b("Etkin iksirler: ") + t})
	for r in DB.RECIPES:
		var need := ""
		for k in r[3]:
			var have: int = int(P.mat.get(k, 0))
			need += ("  " if need != "" else "") + c("#7dffb0" if have >= int(r[3][k]) else "#ff8a8a", DB.MATS[k][0] + " " + str(have) + "/" + str(r[3][k]))
		need += "  " + c("#f2c94c" if P.gold >= int(r[4]) else "#ff8a8a", U.fmt(int(r[4])) + " altın")
		var ok: bool = sim.can_craft(r)
		var t: String = b(r[1]) + "\n[font_size=12]" + String(r[2]) + "\n" + need + "[/font_size]"
		if r[5].has("it"):
			var bs := []
			for s in DB.SLOTS:
				bs.append(btn(s.n, "craft:" + r[0] + ":" + s.k, ok and P.inv.size() < DB.BAG))
			out.append({"opt": t, "d": "", "btns": bs})
		else:
			out.append({"row": [t, ""], "btns": [btn("Üret", "craft:" + r[0], ok, true)]})
	out.append({"p": "[font_size=13]Kudret ve Kalkan iksirini, hazine haritasını Çanta > Malzemeler'den kullanırsın. Hazine haritası altın bir okla defineyi gösterir; yanına gidip Kaz'a dokun. Bazen define bekçileri çıkar.[/font_size]"})
	return out

## Binek: satın al, geliştir
static func _mount(sim: Sim) -> Array:
	var P = sim.P
	var out: Array = []
	if not P.horse:
		out.append({"p": "Henüz binek kurdun yok. Binek kurt hızını %50 artırır; geliştirdikçe daha da hızlanır ve canını artırır."})
		out.append({"row": [b("Binek kurt"), U.fmt(DB.HORSE) + " altın"], "btns": [btn("Satın al", "buyhorse", P.gold >= DB.HORSE, true)]})
		return out
	var lv: int = int(P.get("mount_lv", 0))
	out.append({"p": b("Binek kurt · Seviye " + str(lv) + " / " + str(DB.MOUNT_MAX)) + "\nBinince hız: " + c("#7dffb0", "+%" + str(int(round((sim.mount_mul() - 1.0) * 100)))) + " · Kalıcı can: " + c("#7dffb0", "+%" + str(snappedf(DB.MOUNT_HP * lv, .1))), "box": "#c9a27a"})
	out.append({"bar": float(lv) / DB.MOUNT_MAX, "c": "#c9a27a"})
	if lv < DB.MOUNT_MAX:
		var cst: Array = DB.mount_cost(lv + 1)
		var ok: bool = P.gold >= int(cst[0]) and int(P.mat.get("yem", 0)) >= int(cst[1])
		out.append({"row": ["Sonraki seviye\n[font_size=12]Hız +%" + str(int(round(DB.MOUNT_SPD * 100))) + ", can +%" + str(DB.MOUNT_HP) + "[/font_size]", c("#f2c94c" if P.gold >= int(cst[0]) else "#ff8a8a", U.fmt(int(cst[0])) + " altın") + "\n" + c("#7dffb0" if int(P.mat.get("yem", 0)) >= int(cst[1]) else "#ff8a8a", str(cst[1]) + " Pet Yemi")], "btns": [btn("Geliştir", "mountup", ok, true)]})
	else:
		out.append({"p": c("#ffd34d", "Binek en üst seviyede!")})
	out.append({"p": "[font_size=13]Binmek için alttaki Bin düğmesine ya da R tuşuna bas. Savaşa girince inersin. Pet Yemi Aktar'da satılır, üretimle de yapılır.[/font_size]"})
	return out

## Işınlanma anıtı: bölgelere, savaş meydanına, ongun taşlarına ışınlan
static func anit(sim: Sim, m := {}) -> Array:
	var P = sim.P
	var out: Array = [{"h": "Işınlanma Anıtı"}, {"p": "Atalardan kalma mühür taşı. Dokunduğun yere seni bir anda götürür. Işınlanma ücretsizdir; dönüşte köyüne yürüyerek ya da haritadaki Git ile gelirsin."}]
	out.append_array(msg_part(m))
	out.append({"h3": "Bölgeler"})
	for e in sim.tp_list():
		var id: String = e[0]
		if id.begins_with("z"):
			var t: int = int(id.substr(1))
			var low: bool = P.lv + 3 < int(DB.TIER_LV[t][0])
			var tt: String = c(e[4], b(e[1])) + (c("#ff8a8a", "  · senin için tehlikeli") if low else "") + "\n[font_size=12]" + e[5] + "[/font_size]"
			out.append({"row": [tt, ""], "btns": [btn("Işınlan", "tp:" + id, true, not low)]})
	out.append({"h3": "Diğer yerler"})
	for e in sim.tp_list():
		var id: String = e[0]
		if not id.begins_with("z"):
			out.append({"row": [c(e[4], b(e[1])) + "\n[font_size=12]" + e[5] + "[/font_size]", ""], "btns": [btn("Işınlan", "tp:" + id, true)]})
	out.append({"p": "[font_size=13]Kanal değiştirmek anıtla olmaz: oyuna her girişte kanal sorulur, oyun içinde de Menü > Kanal'dan değişir.[/font_size]"})
	out.append({"acts": [btn("Kapat", "close")]})
	return out


## 8.1 Depo: dokunulan eşya çantadan depoya, depodan çantaya geçer
static func depo(sim: Sim, m := {}) -> Array:
	var P = sim.P
	var d: Array = sim.depo_list()
	var n = sim.near_npc()
	var out: Array = [{"h": String(n.name) if n != null and String(n.id) == "depo" else "Depo"},
		{"p": "Eşyaya dokun: çantadan depoya, depodan çantaya geçer. Ak Yurt'taki, " + DB.RACES[1].town + "'taki ve Tarafsız Han'daki depocular aynı depoyu açar."}]
	out.append({"h3": "Depo · %d/%d" % [d.size(), DB.DEPO_N]})
	var g := []
	for i in DB.DEPO_N:
		var it = d[i] if i < d.size() else null
		g.append({"it": it, "a": "dget:" + String(it.id) if it != null else "", "sel": false})
	out.append({"grid": g})
	out.append({"h3": "Çanta · %d/%d" % [P.inv.size(), DB.BAG]})
	var g2 := []
	for i in DB.BAG:
		var it = P.inv[i] if i < P.inv.size() else null
		g2.append({"it": it, "a": "dput:" + String(it.id) if it != null else "", "sel": false})
	out.append({"grid": g2})
	out.append_array(msg_part(m))
	return out

## 8.1 Görev Panosu: 2 getir işi + 1 devriye; teslim edilen iş yenisiyle değişir
static func pano(sim: Sim, m := {}) -> Array:
	var P = sim.P
	var a: Array = sim.pano_list()
	var out: Array = [{"h": "Görev Panosu"}, {"p": "Köyün işleri: istenen malzemeyi getir ya da adı geçen yere devriyeye çık. Teslim edince yerine yenisi asılır. Ak Yurt, " + DB.RACES[1].town + " ve Tarafsız Han'daki panolar aynı işleri gösterir."}]
	for i in a.size():
		var q: Dictionary = a[i]
		var done: bool = sim.pano_done(q)
		var rw: String = U.fmt(int(q.g)) + " altın · " + U.fmt(int(q.xp)) + " TP"
		var t := ""
		var bt: Array = []
		if String(q.k) == "getir":
			var have: int = int(P.mat.get(q.m, 0))
			t = c(DB.MATS[q.m][1], b("Getir: " + str(q.n) + " " + DB.MATS[q.m][0]))
			t += "\n[font_size=12]" + String(DB.MOBS[q.mob].name) + " avlarken düşer · elinde " + str(mini(have, int(q.n))) + "/" + str(q.n) + " · Ödül: " + rw + "[/font_size]"
			bt.append(btn("Teslim et", "pteslim:" + str(i), done, true))
		else:
			var dm: int = int(U.hyp(float(q.x) - P.x, float(q.y) - P.y) / 10)
			t = c("#e8d39a", b("Devriye: " + String(q.nm)))
			t += "\n[font_size=12]" + ("Gidildi, teslim edebilirsin" if done else "Oraya git ve bir dolaş · " + str(dm) + " m") + " · Ödül: " + rw + "[/font_size]"
			if done:
				bt.append(btn("Teslim et", "pteslim:" + str(i), true, true))
			else:
				bt.append(btn("Git", "goto:" + String(q.nm) + ":" + str(int(q.x)) + ":" + str(int(q.y)), dm > 25, true))
		bt.append(btn("Değiştir · " + str(sim.pano_cost()), "pdegis:" + str(i), P.gold >= sim.pano_cost()))
		out.append({"row": [t, ""], "btns": bt})
	out.append({"p": "Teslim edilen pano işi: " + str(int(P.get("pano_n", 0))) + " · İstenen malzemeler pazarda satılmaz, avda daha sık düşer."})
	out.append_array(msg_part(m))
	return out
