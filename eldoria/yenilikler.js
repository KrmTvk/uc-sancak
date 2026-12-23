// ELDORIA 0.3.0 yenilikleri. (0.4.0'ın Okçu sınıfı okcu.js dosyasındadır.)
// game.js derlenmiş oyundur; bu dosya onun sınıflarına (E.*) ek sistemler bağlar:
//   1. Kurt bineği          (5. seviye)
//   2. Günün buyrukları     (her gün üç hedef ve sandık)
//   3. Kadim Sınama         (8. seviye, dalga dalga arena)
//   4. Ustalık              (20. seviyeden sonra)
//   5. +9 güçlendirme, en iyisini kuşan, çantayı düzenle
//   6. Her krallığa dört yeni hikâye görevi
// Dünya kuralları E.World içinde çalışır; böylece arkadaşının dünyasına katılan da aynı kurallarla oynar.
const { U, E, assets } = window.eldoria;

/* Motorun Transform sınıfında localRotation yoktu: kanatlar çırpmıyor, takla dönmüyordu. rotation zaten üst nesneye göredir. */
if (!("localRotation" in U.Transform.prototype))
  Object.defineProperty(U.Transform.prototype, "localRotation", {
    get() { return this.rotation; },
    set(q) { this.rotation = q; },
  });

/* ---------- Ayarlar ---------- */
export const AYAR = {
  binekSeviye: 5,
  binekHiz: 1.5,
  sinamaSeviye: 8,
  ustaSeviye: 20,
  ustaTavan: 40,
  dalTavan: 10,
  gucTavan: 9,
  meydan: { x: -2, z: 69, r: 14 },
};
export const TOZ = "kadim_toz";
const BINEK = 4096; // EntityFlags: bineğin üstünde
const PARILTI = 8192; // EntityFlags: silahı +7 ve üstü

const DALLAR = [
  { ad: "Güç", ikon: "attack", yazi: "Puan başına saldırı +%1" },
  { ad: "Direnç", ikon: "shield", yazi: "Puan başına can ve savunma +%1,5" },
  { ad: "Keskinlik", ikon: "blood", yazi: "Puan başına kritik +%0,5, kritik gücü +%2" },
  { ad: "Çeviklik", ikon: "step", yazi: "Puan başına hız +%0,5, kaçınma +%0,4" },
];
const ustaGerek = (m) => 3000 + 250 * m;

/* ---------- Yardımcılar ---------- */
export const sar = (hedef, ad, fn) => {
  const eski = hedef[ad];
  hedef[ad] = function (...a) {
    return fn.call(this, (...b) => eski.apply(this, b), ...a);
  };
};
export const yontem = (sinif, ad, fn) => sar(sinif.prototype, ad, fn);
export const V = (x, z) => new E.Vec2().$ctor(x, z);
export const sinirla = (n, a, b) => Math.min(b, Math.max(a, n));
export const tam = (n, a, b) => (Number.isFinite(+n) ? sinirla(Math.trunc(+n), a, b) : a);
export const olay = (o) => Object.assign(new E.GameEvent(), o);
export const { Box, Text, Btn, Icon, Show } = Object.fromEntries(["Box", "Text", "Btn", "Icon", "Show"].map((k) => [k, (...a) => E.UiRoot[k](...a)]));
export const bugun = () => {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
};

/* ---------- Yeni içerik (oyun verisi yüklenince eklenir) ---------- */
const HIKAYE = {
  fire: {
    canavar: "spider_queen",
    g18: ["Kuzeyin İpliği", "Kemik Kral'ı uyandıran şey hâlâ konuşuyor. İzler kuzeydeki Kristal Oyuk'a gidiyor. Örümcek Ana'yı sustur.", "Ağın ucunda bir ses varmış, öyle mi? O sesi tanıyorum.", "Örümcek Ana'yı yen"],
    g19: ["Kadim Meydan", "Atalarımız bu sesi Kadim Sınama'da yenmiş. Meydana çık, beş dalgayı geç. Buyruklar düğmesinden gidebilirsin.", "Beş dalga! Dedem üçünü anlatır dururdu."],
    g20: ["Yedi Kere Dövülen", "Vorath'ın külleri kıpırdıyor. Ona sıradan çelik yetmez. Bir eşyanı +7 yap; Kadim Toz'u sınamadan ve buyruklardan toplarsın.", "Yedi kere dövdüm, yedisinde de yanardağ cevap verdi."],
    g21: ["Külden Doğan", "Vorath geri döndü. Bu sefer külünü de bırakma.", "Korhisar bu gece ilk kez kapılarını kilitlemeden uyuyacak. Mühür senin."],
  },
  ice: {
    canavar: "bone_king",
    g18: ["Taçlı Uyku", "Bekçiyi uyandıran ses doğudaki Kral Mezarlığı'ndan geliyor. Kemik Kral'ı geri yatır.", "Demek kral da yalnızca bir kapıcıymış.", "Kemik Kral'ı yen"],
    g19: ["Kadim Meydan", "Eski Karakule savaşçıları sabrını Kadim Sınama'da ölçerdi. Beş dalgayı geç. Buyruklar düğmesinden gidebilirsin.", "Beşinci dalgada bile acele etmedin. İşte Karakule budur."],
    g20: ["Yedi Kat Buz", "Vorath'ın külleri soğumuyor. Bir eşyanı +7 yap; Kadim Toz'u sınamadan ve buyruklardan toplarsın.", "Yedi kat buz, yedi kat çelik. Bunu ben bile kıramam."],
    g21: ["Külden Doğan", "Vorath geri döndü. Kışı ona da öğret.", "Kül bile dondu. Mühür artık senin."],
  },
  shadow: {
    canavar: "ruin_guardian",
    g18: ["Taşın Fısıltısı", "Ana'yı uyandıran ses batıdaki Kadim Taşocağı'nda yankılanıyor. Harabe Bekçisi'ni durdur.", "Taş sustu ama yankısı sürüyor. Daha derinden geliyor.", "Harabe Bekçisi'ni yen"],
    g19: ["Kadim Meydan", "Sisorman'ın ustaları yüzlerini ilk kez Kadim Sınama'da gösterirdi. Beş dalgayı geç. Buyruklar düğmesinden gidebilirsin.", "Beş dalga geçti, seni gören olmadı. Neredeyse."],
    g20: ["Yedi Gölge", "Vorath'ın külleri kıpırdıyor. Bir eşyanı +7 yap; Kadim Toz'u sınamadan ve buyruklardan toplarsın.", "Yedi kere karanlıkta dövdüm. Kıvılcımı hâlâ gözümde."],
    g21: ["Külden Doğan", "Vorath geri döndü. Bu sefer gölgesini bile bırakma.", "Sis bu gece bizim için dans ediyor. Mühür senin."],
  },
};

window.eldoria.hazirla = (metin) => {
  const degis = (ad, fn) => (metin["Data/" + ad] = JSON.stringify(fn(JSON.parse(metin["Data/" + ad]))));

  degis("items", (l) => [
    ...l,
    {
      id: TOZ,
      name: "Kadim Toz",
      type: "material",
      level: 9,
      rarity: "rare",
      price: 60,
      icon: "spirit",
      desc: "Ekipmanı +5'ten sonra güçlendirmek için gerekir. Kadim Sınama, günün buyrukları ve bölge patronları verir.",
      stack: 99,
    },
  ]);

  degis("monsters", (l) => {
    for (const m of l) {
      if (m.id === "ash_dragon") m.drops.push({ item: TOZ, chance: 1, min: 3, max: 5 });
      else if (m.boss) m.drops.push({ item: TOZ, chance: m.faction ? 0.25 : 1, min: 1, max: m.faction ? 1 : 2 });
    }
    return l;
  });

  degis("quests", (l) => {
    for (const [f, h] of Object.entries(HIKAYE)) {
      const usta = "trainer_" + f;
      const gorev = (no, [ad, yazi, bitti], lv, hedef, odul, sonra, teslim = usta) => ({
        id: `${f}_${no}`,
        faction: f,
        name: ad,
        giver: usta,
        turnin: teslim,
        minLevel: lv,
        text: yazi,
        done: bitti,
        objective: hedef,
        rewards: odul,
        next: sonra ? `${f}_${sonra}` : "",
      });
      l.find((q) => q.id === f + "_17").next = f + "_18";
      l.push(
        gorev(18, h.g18, 17, { type: "kill", target: h.canavar, count: 1, label: h.g18[3] }, { xp: 3800, gold: 420, items: [{ item: TOZ, n: 3 }] }, 19),
        gorev(19, h.g19, 17, { type: "trial", target: "", count: 5, label: "Kadim Sınama'da dalga geç" }, { xp: 4200, gold: 460, items: [{ item: "dragon_helm", n: 1 }, { item: TOZ, n: 3 }] }, 20),
        gorev(20, h.g20, 18, { type: "upgrade", target: "", count: 7, label: "Bir eşyanı +7 yap" }, { xp: 4600, gold: 520, items: [{ item: "guardian_heart", n: 1 }, { item: TOZ, n: 4 }] }, 21, "smith_" + f),
        gorev(21, h.g21, 19, { type: "kill", target: "ash_dragon", count: 1, label: "Vorath'ı yeniden yen" }, { xp: 5200, gold: 900, honor: 100, items: [{ item: "ancient_seal", n: 1 }] }, 0),
      );
    }
    return l;
  });

  degis("zone", (z) => {
    const { x, z: y, r } = AYAR.meydan;
    z.regions.unshift({ name: "Kadim Meydan", x, z: y, r: r + 5 });
    z.props = z.props.filter((p) => Math.hypot(p.x - x, p.z - y) > r + 3);
    const koy = (m, aci, uzak, donus = 0, s = 1) => {
      const a = (aci * Math.PI) / 180;
      z.props.push({ m, x: +(x + Math.sin(a) * uzak).toFixed(2), z: +(y + Math.cos(a) * uzak).toFixed(2), r: donus, s });
    };
    for (let i = 0; i < 12; i++) {
      const a = i * 30 + 15;
      koy(i % 5 === 3 ? "column_broken" : "column", a, r + 1.6, a);
      if (i % 3 === 0) koy("brazier", a - 15, r + 0.4);
    }
    return z;
  });
};

/* Meydan ve kule zemini düz olsun. */
export const DUZLUK = [AYAR.meydan];
yontem(E.Zone, "Height", (eski, x, z) => {
  let y = eski(x, z);
  for (const m of DUZLUK) if (Math.hypot(x - m.x, z - m.z) < m.r + 14) y *= E.Zone.Flatten(x, z, m.x, m.z, m.r + 3, 10);
  return y;
});

/* ---------- Karakter kaydı ---------- */
export const bosEk = () => ({ m: 0, x: 0, p: [0, 0, 0, 0], r: 0, g: null });
Object.defineProperty(E.Character.prototype, "Ek", {
  get() {
    return (this.$ek ??= bosEk());
  },
});
yontem(E.Character, "ToJson", function (eski) {
  return eski().Set$String$Json("ek", E.Json.Parse(JSON.stringify(this.Ek)));
});
sar(E.Character, "FromJson", (eski, veri, j) => {
  const c = eski(veri, j);
  const ham = j.$get$String("ek");
  if (!c || ham.IsNull) return c;
  try {
    const o = JSON.parse(ham.ToString());
    const e = c.Ek;
    e.m = tam(o.m, 0, AYAR.ustaTavan);
    e.x = tam(o.x, 0, ustaGerek(e.m));
    e.r = tam(o.r, 0, 999);
    let kalan = e.m;
    e.p = e.p.map((_, i) => {
      const n = Math.min(kalan, tam(o.p?.[i], 0, AYAR.dalTavan));
      kalan -= n;
      return n;
    });
    if (o.g && /^\d{4}-\d\d-\d\d$/.test(o.g.t))
      e.g = { t: o.g.t, l: tam(o.g.l, 1, 20), a: [0, 1, 2].map((i) => tam(o.g.a?.[i], 0, 1e6)), o: [0, 1, 2, 3].map((i) => tam(o.g.o?.[i], 0, 1)), ...(veri.Class(o.g.s) ? { s: o.g.s } : {}) };
  } catch {}
  return c;
});
sar(E.Character, "StackFrom", (eski, veri, j) => {
  const s = eski(veri, j);
  if (s?.Def.IsEquipment) s.Plus = tam(j.$get$String("p").Int(0), 0, AYAR.gucTavan);
  return s;
});
yontem(E.Character, "ComputeStats", function (eski) {
  const s = eski();
  const [guc, direnc, keskin, cevik] = this.Ek.p;
  if (guc) s.Atk = Math.round(s.Atk * (1 + 0.01 * guc));
  if (direnc) {
    s.Hp = Math.trunc(s.Hp * (1 + 0.015 * direnc));
    s.Def = Math.round(s.Def * (1 + 0.015 * direnc));
  }
  s.Crit += 0.005 * keskin;
  s.CritPower += 0.02 * keskin;
  s.Speed += 0.005 * cevik;
  s.Dodge = (s.Dodge || 0) + 0.004 * cevik;
  return s;
});
const bosPuan = (c) => c.Ek.m - c.Ek.p.reduce((a, b) => a + b, 0);

/* ---------- Günün buyrukları ---------- */
/** Bugünün üç hedefi; aynı gün, aynı karakter için hep aynıdır. */
function buyruklar(veri, c) {
  const g = c.Ek.g;
  if (!g) return [];
  const anahtar = g.t + g.l;
  if (c.$buyruk?.anahtar === anahtar) return c.$buyruk.liste;
  let h = 2166136261;
  // g.s: gün içinde sınıf değiştirirse buyrukları değişmesin
  for (const k of g.t + c.Name + (g.s ?? c.Class.Id)) h = Math.imul(h ^ k.charCodeAt(0), 16777619);
  const zar = new E.Rng().$ctor(h >>> 0);
  const sec = (l) => l[zar.Int(0, l.length - 1)];
  const L = g.l;
  const avlar = veri.Quests.a
    .filter((q) => q.Faction === c.Faction.Index && q.ObjectiveType === "kill" && q.MinLevel <= Math.max(1, L) && !veri.Monster(q.Target).Boss && veri.Monster(q.Target).Respawn < 60)
    .slice(-2)
    .map((q) => veri.Monster(q.Target));
  const av = sec(avlar);
  const liste = [
    { tip: "hedef", hedef: av.Id, n: L < 12 ? 15 : 12, ad: av.Name + " yen", ikon: "skull" },
    sec([
      { tip: "av", n: 30, ad: "Yaratık yen", ikon: "fang" },
      { tip: "altin", n: 100 + L * 30, ad: "Altın kazan", ikon: "coin" },
      ...(L >= 7 ? [{ tip: "tas", n: 1, ad: "Sancak taşı ele geçir", ikon: "stone" }] : []),
      ...(L >= 9 ? [{ tip: "asker", n: 8, ad: "Düşman askeri yen", ikon: "sword" }] : []),
    ]),
    sec([
      { tip: "yetenek", n: 25, ad: "Yetenek kullan", ikon: "circle" },
      ...(L >= 2 ? [{ tip: "guc", n: 4, ad: "Sancak gücünü kullan", ikon: c.Faction.Power === "ember_fury" ? "power_fire" : c.Faction.Power === "ice_shield" ? "power_ice" : "power_shadow" }] : []),
      ...(L >= AYAR.sinamaSeviye ? [{ tip: "dalga", n: 4, ad: "Kadim Sınama'da dalga geç", ikon: "whirl" }] : []),
      ...(L >= 14 ? [{ tip: "patron", n: 1, ad: "Bir bölge patronu yen", ikon: "helm" }] : []),
    ]),
  ];
  c.$buyruk = { anahtar, liste };
  return liste;
}
const buyrukOdul = (L) => ({
  xp: L < 20 ? Math.max(30 + L * 10, Math.round(E.GameData.XpForNext(L) * 0.06)) : 260,
  altin: 40 + L * 12,
  esya: L >= AYAR.sinamaSeviye ? [[TOZ, 1]] : [["health_potion", 2]],
});
const sandikOdul = (L) => ({
  xp: L < 20 ? Math.max(60 + L * 15, Math.round(E.GameData.XpForNext(L) * 0.1)) : 450,
  altin: 100 + L * 25,
  seref: L >= 7 ? 50 : 0,
  esya: [...(L >= AYAR.sinamaSeviye ? [[TOZ, 2]] : []), ["health_potion", 3], ["mana_potion", 3]],
});
const alinabilir = (veri, c) => {
  const g = c.Ek.g;
  if (!g) return false;
  const l = buyruklar(veri, c);
  return l.some((b, i) => g.a[i] >= b.n && !g.o[i]) || (g.o[0] && g.o[1] && g.o[2] && !g.o[3]);
};

/* ---------- Dünya kuralları ---------- */
const W = E.World.prototype;

W.GunHazirla = function (p) {
  const t = bugun();
  if (p.C.Ek.g && p.C.Ek.g.t >= t) return;
  p.C.Ek.g = { t, s: p.C.Class.Id, l: p.C.Level, a: [0, 0, 0], o: [0, 0, 0, 0] };
  p.Touch();
};
W.Ilerle = function (p, tip, hedef, n = 1) {
  const g = p.C.Ek.g;
  if (!g) return;
  buyruklar(this.Data, p.C).forEach((b, i) => {
    if (b.tip !== tip || (b.hedef && b.hedef !== hedef) || g.a[i] >= b.n) return;
    g.a[i] = Math.min(b.n, g.a[i] + n);
    p.Touch();
    if (g.a[i] >= b.n) this.Toast(p, "Buyruk tamam: " + b.ad + ". Ödülünü al!", 1);
  });
};
W.Ver = function (p, id, n, arti = 0) {
  const d = this.Data.ResolveItem(id, p.C.Class);
  if (p.C.AddItem(d, n, arti)) {
    this.Emit(olay({ T: "loot", S: d.Id, N: n, OnlyFor: p.Id }));
  } else {
    const k = Object.assign(new E.Loot(), { Id: this.nextId++, Owner: p.Id, Pos: p.Pos.$c(), ExpiresAt: this.Time + 180 });
    k.Items.Add(new E.ItemStack().$ctor(d, n, arti));
    this.loot.Add(k);
  }
  p.Touch();
};
W.Odullendir = function (p, o) {
  p.C.Gold = E.World.AddGold(p.C.Gold, o.altin);
  this.Emit(olay({ T: "gold", N: o.altin, Flag: 9, OnlyFor: p.Id }));
  for (const [id, n, arti] of o.esya ?? []) this.Ver(p, id, n, arti);
  if (o.seref) this.GainHonor(p, o.seref, 0);
  this.GainXp(p, o.xp);
  p.Touch();
};
W.Isinla = function (p, x, z, yaw) {
  p.Pos = this.Zone.Resolve(V(x, z), 0.42);
  p.Yaw = yaw;
  p.SafeUntil = this.Time + 3;
  p.AutoHunt = false;
  p.Binek = false;
  p.Target = 0;
  E.World.ClearIntent(p);
  p.Inputs.Clear();
};

/** Oyuncunun yeni komutları; başka dosyalar da buraya ekler. */
export const KOMUT = {
  /** Bin ya da in. N=2: uzun yolda kendiliğinden, olmazsa sessiz kal. */
  bin(p, c) {
    const kendi = c.N === 2;
    if (p.Binek) {
      if (!kendi) p.Binek = false;
      return;
    }
    if (p.C.Level < AYAR.binekSeviye) return kendi || this.Fail(p, `Kurt bineği ${AYAR.binekSeviye}. seviyede gelir.`);
    if (this.Time < p.CombatUntil) return kendi || this.Fail(p, "Savaşırken bineğe binemezsin.");
    if (p.Stunned) return;
    p.AutoHunt = false;
    E.World.ClearIntent(p);
    p.Binek = true;
    this.Emit(olay({ T: "bnk", Src: p.Id, X: p.Pos.X, Z: p.Pos.Z }));
  },
  /** N 0-2: buyruk ödülü, 3: günün sandığı. */
  gun(p, c) {
    const g = p.C.Ek.g;
    const i = c.N;
    if (!g || !(i >= 0 && i <= 3) || g.o[i]) return;
    if (i < 3 ? g.a[i] < buyruklar(this.Data, p.C)[i].n : !(g.o[0] && g.o[1] && g.o[2])) return;
    g.o[i] = 1;
    this.Odullendir(p, i < 3 ? buyrukOdul(p.C.Level) : sandikOdul(p.C.Level));
    if (i === 3) this.Toast(p, "Günün sandığını açtın. Yarın yenisi gelir.", 1);
  },
  /** N 0-3: puan ver, 9: puanları geri al. */
  ust(p, c) {
    const e = p.C.Ek;
    if (c.N === 9) {
      if (p.C.Gold < 500) return this.Fail(p, "Altının yetmiyor.");
      if (!e.p.some(Boolean)) return;
      p.C.Gold -= 500;
      e.p = [0, 0, 0, 0];
    } else {
      if (!(c.N >= 0 && c.N <= 3) || bosPuan(p.C) <= 0 || e.p[c.N] >= AYAR.dalTavan) return;
      e.p[c.N]++;
    }
    p.RefreshStats();
    p.Touch();
  },
  eniyi(p) {
    let n = 0;
    p.C.Bag.forEach((s, i) => {
      if (!s?.Def.IsEquipment || p.C.EquipProblem(s) != null) return;
      const k = s.Def.Type;
      if (p.C.Equip[k] && p.C.Equip[k].Power >= s.Power) return;
      [p.C.Equip[k], p.C.Bag[i]] = [s, p.C.Equip[k]];
      n++;
    });
    if (n) {
      p.RefreshStats();
      p.Touch();
    }
    this.Toast(p, n ? n + " daha iyi parça kuşandın." : "En iyisi zaten üstünde.", 1);
  },
  diz(p) {
    const hepsi = p.C.Bag.filter(Boolean);
    p.C.Bag.fill(null);
    const yigin = [];
    for (const s of hepsi) {
      if (s.Def.Stack > 1)
        for (const y of yigin)
          if (y.Def === s.Def && y.Plus === s.Plus && s.Count > 0) {
            const n = Math.min(s.Count, y.Def.Stack - y.Count);
            y.Count += n;
            s.Count -= n;
          }
      if (s.Count > 0) yigin.push(s);
    }
    yigin.sort((a, b) => a.Def.Type - b.Def.Type || b.Def.Rarity.Index - a.Def.Rarity.Index || b.Power - a.Power || a.Def.Name.localeCompare(b.Def.Name, "tr"));
    yigin.forEach((s, i) => (p.C.Bag[i] = s));
    p.Touch();
  },
  /** N 1: sınamaya gir ya da süren sınamaya katıl, 2: süren etkinlikten ayrıl. */
  sina(p, c) {
    if (c.N === 2) {
      if (Object.values(ETKINLIK).some((e) => icinde(p.Pos, e.alan))) this.EvineGonder(p);
      return;
    }
    if (p.C.Level < AYAR.sinamaSeviye) return this.Fail(p, `Kadim Sınama ${AYAR.sinamaSeviye}. seviyede açılır.`);
    this.EtkinligeGir(p, "sinama");
  },
};
yontem(E.World, "Submit", function (eski, id, k) {
  const is = k && Object.hasOwn(KOMUT, k.T) ? KOMUT[k.T] : null;
  if (!is) return eski(id, k);
  const p = this.FindPlayer(id);
  const eskiIstek = !p || (k.R !== 0 && p.RecentSet.Contains(k.R));
  eski(id, k);
  if (!eskiIstek && !p.Dead) is.call(this, p, k);
});

/* Binek */
const hiz = Object.getOwnPropertyDescriptor(E.Player.prototype, "Speed").get;
Object.defineProperty(E.Player.prototype, "Speed", {
  configurable: true,
  get() {
    return hiz.call(this) * (this.Binek ? this.$bhiz || AYAR.binekHiz : 1);
  },
});
yontem(E.World, "StepPlayer", function (eski, p) {
  if (p.Binek && !p.$gok && (p.Dead || this.Time < p.CombatUntil)) p.Binek = false;
  if (this.Tick % 100 === 1) this.GunHazirla(p);
  eski(p);
});
yontem(E.World, "AddPlayer", function (eski, c) {
  const p = eski(c);
  this.GunHazirla(p);
  return p;
});
yontem(E.World, "Spend", function (eski, p, n, y) {
  if (!p.$gok) p.Binek = false;
  eski(p, n, y);
  this.Ilerle(p, "yetenek");
});
sar(E.World, "FlagsOf", (eski, a) => {
  let n = eski(a);
  if (a instanceof E.Player) {
    if (a.Binek && !a.Dead) n |= BINEK;
    if (a.C.Equip[0]?.Plus >= 7) n |= PARILTI;
  }
  return n;
});

/* Buyrukların saydığı işler */
yontem(E.World, "QuestProgress", function (eski, p, tip, hedef) {
  eski(p, tip, hedef);
  if (tip === "kill") {
    this.Ilerle(p, "hedef", hedef);
    this.Ilerle(p, "av");
    if (this.Data.Monster(hedef)?.Boss) this.Ilerle(p, "patron");
  } else if (tip === "soldier") this.Ilerle(p, "asker");
  else if (tip === "capture") this.Ilerle(p, "tas");
  else if (tip === "power") this.Ilerle(p, "guc");
  else if (tip === "trial") this.Ilerle(p, "dalga");
});
yontem(E.World, "Emit", function (eski, o) {
  eski(o);
  if (o.T === "gold" && o.OnlyFor && o.Flag !== 9) {
    const p = this.FindPlayer(o.OnlyFor);
    if (p) this.Ilerle(p, "altin", null, o.N);
  }
});

/* Ustalık: 20. seviyeden sonra kazanılan deneyim puana döner. */
yontem(E.World, "GainXp", function (eski, p, n) {
  const c = p.C;
  if (c.Level < AYAR.ustaSeviye) {
    const once = c.Level;
    eski(p, n);
    const gecti = (s) => once < s && c.Level >= s;
    if (gecti(AYAR.binekSeviye)) this.Toast(p, "Kurt bineğin geldi! Kurt düğmesine dokun.", 1);
    if (gecti(AYAR.sinamaSeviye)) this.Toast(p, "Kadim Sınama açıldı. Buyruklar düğmesinden gir.", 1);
    if (gecti(AYAR.ustaSeviye)) this.Toast(p, "Ustalık açıldı: artık deneyimin puana dönüşür.", 1);
    return;
  }
  const e = c.Ek;
  if (n <= 0 || e.m >= AYAR.ustaTavan) return;
  n = Math.round(n * (1 + 0.05 * this.StonesOf(p.Side)));
  e.x += n;
  this.Emit(olay({ T: "xp", N: n, OnlyFor: p.Id }));
  while (e.m < AYAR.ustaTavan && e.x >= ustaGerek(e.m)) {
    e.x -= ustaGerek(e.m);
    e.m++;
    this.Emit(olay({ T: "ust", Dst: p.Id, N: e.m, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
  }
  if (e.m >= AYAR.ustaTavan) e.x = 0;
  p.Touch();
});

/* +5'ten sonra güçlendirme: aynı malzeme, üstüne Kadim Toz. */
const tozGerek = (s) => Math.max(0, s.Plus - 4);
sar(E.World, "UpgradeCost", (eski, s) => eski(s) * (s.Plus >= 5 ? 2 : 1));
yontem(E.World, "UpgradeItem", function (eski, p, i, ustunde) {
  const s = ustunde ? p.C.Equip[i] : p.C.Bag[i];
  if (s?.Def.IsEquipment && s.Plus >= 5) {
    if (this.NearNpc(p, "smith") == null) return;
    if (s.Plus >= AYAR.gucTavan) return this.Fail(p, "Bu eşya en üst seviyede.");
    const m = E.World.UpgradeMaterial(s.Def);
    const n = E.World.UpgradeMaterials(s);
    const altin = E.World.UpgradeCost(s);
    if (p.C.Gold < altin) return this.Fail(p, "Altının yetmiyor.");
    if (p.C.CountOf(m) < n) return this.Fail(p, `${n} ${this.Data.Item(m).Name} gerekiyor.`);
    if (!p.C.RemoveItem(TOZ, tozGerek(s))) return this.Fail(p, `${tozGerek(s)} Kadim Toz gerekiyor.`);
    p.C.RemoveItem(m, n);
    p.C.Gold -= altin;
    s.Plus++;
    p.RefreshStats();
    p.Touch();
    this.Emit(olay({ T: "upg", S: s.Title, OnlyFor: p.Id }));
    return;
  }
  eski(p, i, ustunde);
});

/* ---------- Arena etkinlikleri: Kadim Sınama, Kor Kulesi, lonca savaşı ----------
   Dünyada aynı anda tek etkinlik sürer. Her tür ETKINLIK içine kendini yazar:
     alan   {x,z,r}          nerede geçer
     no     sayı             "sin" olayında Src olarak gider, ekran yazısını seçer
     kur    (burada, s)      s.dalga artmış hâlde düşmanları kurar
     gecti  (burada, s)      ödül verir; false dönerse etkinlik kazanılmış biter
     bitti  (s, kazanildi)   isteğe bağlı
     yazi   {dalga, basla, gecti, son} */
export const ETKINLIK = {};
export const etkinlikNo = (no) => Object.values(ETKINLIK).find((e) => e.no === no) ?? ETKINLIK.sinama;
export const icinde = (pos, alan, pay = 9) => Math.hypot(pos.X - alan.x, pos.Z - alan.z) < alan.r + pay;
/** Süren etkinliğin alanı, bu nokta içindeyse. */
export const aktifAlan = (w, pos) => {
  const a = w.sinama && ETKINLIK[w.sinama.tur].alan;
  return a && icinde(pos, a) ? a : null;
};

yontem(E.World, "RollLoot", function (eski, p, m) {
  if (!m.Sinama) eski(p, m);
});
yontem(E.World, "Step", function (eski) {
  eski();
  if (this.sinama) this.SinamaAdim();
});
/** Etkinliği başlatır ya da süren aynı türe katılır. */
W.EtkinligeGir = function (p, tur, baslangic = 0) {
  if (this.Time < p.CombatUntil) return this.Fail(p, "Önce savaştan çık.");
  if (this.sinama && this.sinama.tur !== tur) return this.Fail(p, "Şu an başka bir mücadele sürüyor, bitmesini bekle.");
  const { alan } = ETKINLIK[tur];
  if (this.sinama && icinde(p.Pos, alan)) return;
  this.Isinla(p, alan.x, alan.z - alan.r * 0.55, 0);
  p.Hp = p.MaxHp;
  p.Mp = p.MaxMp;
  this.sinama ??= { tur, dalga: baslangic, faz: "bekle", sonra: this.Time + 6, kalan: new Set(), bos: 0, kimler: new Set() };
  this.sinama.kimler.add(p.Id);
};
W.EvineGonder = function (p) {
  const ev = this.Zone.Home(p.Side);
  this.Isinla(p, ev.Spawn.X, ev.Spawn.Z, ev.SpawnYaw);
};
W.SinamaAdim = function () {
  const s = this.sinama;
  const tur = ETKINLIK[s.tur];
  const burada = [...this.players.Values].filter((p) => !p.Dead && icinde(p.Pos, tur.alan));
  for (const p of burada) s.kimler.add(p.Id);
  s.bos = burada.length ? 0 : s.bos + 0.05;
  if (s.bos > 1.5) return this.SinamaBitir(false);

  for (const id of s.kalan) {
    const m = this.FindMonster(id);
    if (!m || m.Dead) s.kalan.delete(id);
  }
  if (s.faz === "savas" && !s.kalan.size) {
    s.faz = "bekle";
    s.sonra = this.Time + 6;
    const surer = tur.gecti.call(this, burada, s);
    for (const p of burada) this.Emit(olay({ T: "sin", Src: tur.no, S: "gecti", N: s.dalga, Flag: s.rekor?.has(p.Id) ? 1 : 0, OnlyFor: p.Id }));
    if (surer === false) return this.SinamaBitir(true);
  } else if (s.faz === "bekle" && this.Time >= s.sonra) {
    s.faz = "savas";
    s.dalga++;
    const ozel = tur.kur.call(this, burada, s);
    for (const p of burada) this.Emit(olay({ T: "sin", Src: tur.no, S: "basla", N: s.dalga, Flag: ozel ? 1 : 0, OnlyFor: p.Id }));
  }

  if (this.Tick % 100 === 0) this.SinamaSupur((m) => m.Dead && this.Time > m.StateUntil);
  if (this.Tick % 10 === 0)
    for (const p of burada)
      this.Emit(olay({ T: "sin", Src: tur.no, S: s.faz, N: s.faz === "bekle" ? s.dalga + 1 : s.dalga, Flag: s.kalan.size, Dur: Math.max(0, s.sonra - this.Time), OnlyFor: p.Id }));
};
W.SinamaSupur = function (hangi) {
  this.monsters.RemoveAll((m) => {
    if (!m.Sinama || !hangi(m)) return false;
    this.monsterById.Remove(m.Id);
    return true;
  });
};
W.SinamaBitir = function (kazanildi) {
  const s = this.sinama;
  const tur = ETKINLIK[s.tur];
  this.sinama = null;
  this.SinamaSupur(() => true);
  const gecilen = Math.max(0, s.faz === "bekle" ? s.dalga : s.dalga - 1);
  tur.bitti?.call(this, s, kazanildi);
  for (const id of s.kimler) if (this.FindPlayer(id)) this.Emit(olay({ T: "sin", Src: tur.no, S: "son", N: gecilen, Flag: kazanildi ? 1 : 0, OnlyFor: id }));
};
/** Etkinliğe düşman koyar. Güç, asıl yaratığın seviyesinden istenen seviyeye ölçeklenir. */
W.EtkinlikDusmani = function (asil, { seviye, can = 1, hasar = 1, xp = 0.35, aci = 0, uzak = 0, ozel = {} }) {
  const s = this.sinama;
  const { alan } = ETKINLIK[s.tur];
  const oran = seviye / asil.Level;
  const d = Object.assign(
    Object.create(Object.getPrototypeOf(asil)),
    asil,
    {
      Level: seviye,
      Hp: Math.round(Math.min(65000, asil.Hp * Math.pow(oran, 1.5) * can)),
      Atk: Math.round(asil.Atk * Math.pow(oran, 0.9) * hasar),
      Def: Math.round(asil.Def * Math.pow(oran, 0.6)),
      Xp: Math.round(asil.Xp * oran * xp),
      Aggro: 60,
      Leash: 60,
      Respawn: 1e9,
      Drops: [],
    },
    ozel,
  );
  const yon = E.Vec2.FromYaw(aci);
  const grup = Object.assign(new E.SpawnGroup(), { MonsterId: asil.Id, Center: V(alan.x + yon.X * uzak, alan.z + yon.Z * uzak), Radius: 0.4, Count: 1 });
  const m = this.AddMonster(d, grup);
  m.Sinama = true;
  this.PlaceMonster(m);
  s.kalan.add(m.Id);
  this.Emit(olay({ T: "smn", Src: m.Id, Dst: m.Id, X: m.Pos.X, Z: m.Pos.Z }));
  return m;
};
W.Dinlendir = function (p, can = 0.3, oz = 0.5) {
  this.HealPlayer(p, Math.trunc(p.MaxHp * can));
  p.Mp = Math.min(p.MaxMp, p.Mp + Math.trunc(p.MaxMp * oz));
};

ETKINLIK.sinama = {
  no: 0,
  alan: AYAR.meydan,
  yazi: {
    dalga: (n) => n + ". dalga",
    basla: (n, ozel) => [n + ". dalga", ozel ? "Meydana bir bölge patronu indi" : "Hepsini yen"],
    gecti: (n, rekor) => [n + ". dalga geçildi", rekor ? "Yeni rekorun!" : "Nefes al, sıradaki geliyor"],
    son: (n) => ["Sınama bitti", n ? n + " dalga geçtin" : "Bir dahaki sefere"],
  },
  kur(burada, s) {
    const w = s.dalga;
    const L = Math.max(...burada.map((p) => p.C.Level));
    const guc = L + Math.floor((w - 1) / 2); // düşmanların seviyesi
    const artis = 1 + 0.06 * (w - 1);
    const patronlu = w % 5 === 0;
    const uygun = this.Data.Monsters.a.filter((m) => m.Faction < 0 && !m.Boss && m.Behavior < 5 && !m.Id.startsWith("rakip_") && m.Level <= L + 1 && m.Level >= Math.min(L - 5, 10));
    const patronlar = ["ruin_guardian", "bone_king", "spider_queen"].map((id) => this.Data.Monster(id));
    const sec = (l) => l[this.rng.Int(0, l.length - 1)];
    const turler = [sec(uygun), sec(uygun)];
    const kalabalik = burada.length - 1;
    const adet = (patronlu ? 2 : Math.min(6, 3 + Math.floor((w - 1) / 3))) + kalabalik * 2;
    const dizi = Array.from({ length: adet }, (_, i) => turler[i % 2]);
    if (patronlu) dizi.unshift(patronlar[(w / 5 - 1) % patronlar.length]);
    dizi.forEach((asil, i) =>
      this.EtkinlikDusmani(asil, {
        seviye: guc,
        can: (asil.Boss ? 0.42 : 0.7) * artis * (1 + 0.35 * kalabalik),
        hasar: 0.8 * artis,
        xp: asil.Boss ? 0.2 : 0.35,
        aci: (360 / dizi.length) * i + w * 40,
        uzak: asil.Boss ? 7 : AYAR.meydan.r - 3,
      }),
    );
    return patronlu;
  },
  gecti(burada, s) {
    const w = s.dalga;
    s.rekor = new Set();
    for (const p of burada) {
      const c = p.C;
      if (w > c.Ek.r) {
        c.Ek.r = w;
        s.rekor.add(p.Id);
      }
      this.Dinlendir(p);
      this.QuestProgress(p, "trial", "");
      const esya = [];
      if (w % 3 === 0) esya.push([TOZ, 1 + Math.floor(w / 9)]);
      if (w % 5 === 0) {
        const l = [...this.Data.Items.Values].filter((d) => d.IsEquipment && !d.Honor && d.Rarity.Index < 4 && (!d.ClassId || d.ClassId === c.Class.Id) && d.Level <= c.Level && d.Level >= c.Level - 7);
        if (l.length) esya.push([l[this.rng.Int(0, l.length - 1)].Id, 1, Math.min(5, w / 5)]);
      }
      this.Odullendir(p, {
        altin: Math.round((12 + c.Level * 3) * (1 + 0.2 * w)),
        xp: Math.round((c.Level < 20 ? E.GameData.XpForNext(c.Level) * 0.02 : 90) * (1 + 0.12 * w)),
        esya,
      });
    }
  },
};
sar(E.RoomHost, "Must", (eski, t) => eski(t) || t === "ust");

/* ---------- Görünüm: binek ---------- */
const OTURUS = { thighL: [2.05, 0, -0.62], thighR: [2.05, 0, 0.62], shinL: [1.15, 0, 0], shinR: [1.15, 0, 0] };
const kemikler = (v) => (v.$kemik ??= Object.keys(OTURUS).map((ad) => [v.gameObject.$o.getObjectByName(ad), OTURUS[ad]]).filter(([k]) => k));
export const otur = (v) => {
  for (const [k, [x, y, z]] of kemikler(v)) {
    k.userData.ayakta ??= k.quaternion.clone();
    k.rotation.set(x, y, z);
  }
};
export const kalk = (v) => {
  for (const [k] of kemikler(v))
    if (k.userData.ayakta) {
      k.quaternion.copy(k.userData.ayakta);
      delete k.userData.ayakta;
    }
};
yontem(E.EntityVisual, "Animate", function (eski, s, dt) {
  if (this.$binekte && s.Anim <= 1 && this.player) {
    this.seq = s.AnimSeq;
    this.player.Play("Idle", true, false, 1);
    this.player.Update(dt);
    return;
  }
  eski(s, dt);
});
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  const kurtlar = (this.$kurtlar ??= new Map());
  for (const [id, k] of kurtlar) {
    const v = this.Find(id);
    if (v) v.$binekte = k.acik || !!v.$ucta;
  }
  eski(dt);
  const gorulen = new Set();
  for (const g of this.Views.a) {
    if (g.Snap.Kind !== 0 || !(g.Snap.Flags & BINEK) || this.session.$binekler?.get(g.Snap.Id)) continue;
    const v = this.Find(g.Snap.Id);
    if (!v) continue;
    gorulen.add(g.Snap.Id);
    let k = kurtlar.get(g.Snap.Id);
    if (!k) {
      const kurt = E.Art.Spawn("wolf", this.transform).GetComponent(E.EntityVisual);
      kurt.Setup(1.42, g.Snap.Faction, U.Color.white);
      kurtlar.set(g.Snap.Id, (k = { kurt, acik: false }));
    }
    if (!k.acik) {
      k.acik = true;
      k.kurt.started = false;
      k.kurt.gameObject.SetActive(true);
    }
    v.$binekte = true;
    const snap = Object.assign(new E.EntitySnap(), { Anim: 0, AnimSeq: 0, Hp: 1, MaxHp: 1, Flags: g.Snap.Flags & 512 });
    k.kurt.Sync(Object.assign(new E.EntityView(), { Snap: snap, Pos: g.Pos, Yaw: g.Yaw }), this.session.Data.Zone, dt);
    const p = v.transform.position;
    const ileri = v.transform.forward;
    const sek = k.kurt.moved > 1 ? Math.abs(Math.sin(U.Time.time * 9)) * 0.09 : 0;
    v.transform.position = new U.Vector3(p.x - ileri.x * 0.12, p.y + 0.42 + sek, p.z - ileri.z * 0.12);
    otur(v);
  }
  for (const [id, k] of kurtlar)
    if (k.acik && !gorulen.has(id)) {
      k.acik = false;
      k.kurt.gameObject.SetActive(false);
      const v = this.Find(id);
      if (v) {
        v.$binekte = false;
        kalk(v);
      }
    }
});
yontem(E.WorldRenderer, "Park", (eski, v) => {
  if (!U.$dead(v)) {
    v.$binekte = false;
    if (v.$kemik) kalk(v);
  }
  eski(v);
});
yontem(E.WorldRenderer, "End", function (eski) {
  for (const { kurt } of this.$kurtlar?.values() ?? []) U.Object.Destroy(kurt.gameObject);
  this.$kurtlar?.clear();
  eski();
});
/* +7 silah: elden yükselen köz. */
yontem(E.WorldRenderer, "Aura", function (eski, v, f, dt) {
  eski(v, f, dt);
  if (!(f & PARILTI) || Math.random() > dt * 14) return;
  const el = (v.$el ??= v.gameObject.$o.getObjectByName("propR"));
  if (!el) return;
  const m = el.matrixWorld.elements;
  const s = () => (Math.random() - 0.5) * 0.35;
  this.fx.Rise(new U.Vector3(-m[12] + s(), m[13] + Math.random() * 0.5, m[14] + s()), new U.Color(1, 0.76, 0.3), 0.3, 0.9, 0.55);
});

/* ---------- Olaylar ---------- */
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  const yer = V(o.X, o.Z);
  if (o.T === "bnk") {
    const uzak = E.Vec2.Distance(yer, this.session.SelfPos);
    this.fx.Sparks(U.Vector3.op_Addition(this.fx.Ground(yer), U.Vector3.up), E.Hud.SideColors[3], 12, 2.4);
    this.sound.Play("growl", 0.7, uzak, 1.3);
  } else if (o.T === "ust") {
    this.fx.Column(this.fx.Ground(yer), new U.Color(1, 0.8, 0.35));
    this.hud.Banner("Ustalık " + o.N, "Karakter penceresinde bir puanın var", 2.8);
    this.sound.Play("levelup", 1, 0, 1.1);
  } else if (o.T === "sin") {
    const h = this.hud;
    const y = etkinlikNo(o.Src).yazi;
    if (o.S === "basla") {
      h.Banner(...y.basla(o.N, !!o.Flag), 2.2);
      this.sound.Play("horn", 0.7, 0, 1 + o.N * 0.01);
    } else if (o.S === "gecti") {
      h.Banner(...y.gecti(o.N, !!o.Flag), 2.4);
      this.sound.Play("quest", 0.9, 0, 1.1);
    } else if (o.S === "son") {
      h.$sinama = null;
      h.Banner(...y.son(o.N, !!o.Flag), 3.4);
      this.sound.Play("horn", 0.8, 0, o.Flag ? 1.15 : 0.8);
    } else h.$sinama = { tur: o.Src, faz: o.S, dalga: o.N, kalan: o.Flag, sure: o.Dur, an: U.Time.unscaledTime };
  } else eski(o);
});
yontem(E.Sound, "Music", (eski, ad, dt) => {
  const h = E.GameRoot.Instance?.Hud;
  eski(h?.$sinama && E.GameRoot.Instance.Session ? "war" : ad, dt);
});

/* ---------- Ekran ---------- */
export const adli = (v, ad) => ((v.el.dataset.n = v.name = ad), v);
export const oyun = () => E.GameRoot.Instance;

yontem(E.Hud, "$ctor", function (eski, kok) {
  eski(kok);
  const dugme = adli(Btn("", "menu-btn", () => this.MenuPressed?.("etkinlik")), "btn-etkinlik");
  dugme.Add(Icon("chest", "menu-icon"));
  const ayar = kok.Q("btn-settings");
  ayar.el.parentNode.insertBefore(dugme.el, ayar.el);

  const kurt = adli(Box("act potion binek hidden", [Icon("wolf", "act-icon")]), "binek");
  E.Hud.Press(kurt, () => {
    const o = oyun();
    if (!o.Session?.InWorld) return;
    o.tips.Did("binek");
    o.Session.Request("bin", 0, 1, "");
  });
  kok.Q("actions").Add(kurt);

  const s = adli(Btn("", "war sinama hidden", () => this.MenuPressed?.("etkinlik")), "sinama");
  s.Add(Icon("whirl", "sinama-ikon"));
  s.Add(adli(Text("", "sinama-yazi"), "sinama-yazi"));
  kok.Q("war").el.after(s.el);

  this.$yeni = { dugme, kurt, sinama: s, yazi: s.Q("sinama-yazi") };
  return this;
});
yontem(E.Hud, "Begin", function (eski, s) {
  this.$sinama = null;
  eski(s);
});
yontem(E.Hud, "Refresh", function (eski, s, ...a) {
  eski(s, ...a);
  const { dugme, kurt, sinama, yazi } = this.$yeni;
  const c = s.Self;
  const ben = s.Latest.Entities.a.find((x) => x.Id === s.Latest.SelfId);
  Show(kurt, c.Level >= AYAR.binekSeviye);
  kurt.EnableInClassList("on", !!(ben && ben.Flags & BINEK));
  if (c.Level >= AYAR.ustaSeviye) E.Hud.Fill(this.xpFill, c.Ek.m >= AYAR.ustaTavan ? 1 : c.Ek.x, c.Ek.m >= AYAR.ustaTavan ? 1 : ustaGerek(c.Ek.m));
  if (this.$surum !== s.SelfVersion) {
    this.$surum = s.SelfVersion;
    dugme.EnableInClassList("alert", alinabilir(s.Data, c));
    this.root.Q("btn-char").EnableInClassList("alert", bosPuan(c) > 0 || (c.Level >= 10 && !c.Spec));
  }
  const d = this.$sinama;
  const acik = !!d && U.Time.unscaledTime - d.an < 2.5 && !s.Latest.Dead;
  Show(sinama, acik);
  if (acik) {
    const ad = etkinlikNo(d.tur).yazi.dalga(d.dalga);
    yazi.text = d.faz === "bekle" ? `${ad} ${Math.ceil(Math.max(0, d.sure - (U.Time.unscaledTime - d.an)))} sn sonra` : `${ad} · ${d.kalan} düşman`;
  }
  if (!acik && d && !s.Latest.Dead) this.$sinama = null;
});
yontem(E.Hud, "Track", function (eski, s) {
  eski(s);
  const q = s.Self.Tracked(s.Data, {});
  if (q?.ObjectiveType === "trial" && s.Self.Quests.ContainsKey(q.Id) && !s.Self.QuestReady(q)) this.trackHint.text = "Dokun: Kadim Sınama'yı aç";
  if (!q && s.Self.Completed.Contains(s.Self.Faction.Id + "_21")) this.trackText.text = "Ustalık, sınama ve cephe seni bekliyor";
});
sar(E.Hud, "RegionNote", (eski, veri, ad) => (ad === "Kadim Meydan" ? "Dalga dalga gelirler, ayakta kal" : eski(veri, ad)));

yontem(E.GameRoot, "Menu", function (eski, ad) {
  if (ad !== "etkinlik") return eski(ad);
  if (!this.Session) return;
  const acik = this.Panels.Open && this.Panels.Kind === ad;
  this.Panels.Close();
  if (!acik) {
    this.tips.Did("buyruk");
    this.Panels.Begin(ad);
  }
});
yontem(E.GameRoot, "WalkToGoal", function (eski) {
  if (this.route == null && this.GoalType() === "trial") return void this.Panels.Begin("etkinlik");
  eski();
});
/* Uzun yolda kurda kendiliğinden bin. */
yontem(E.GameRoot, "WalkTo", function (eski, hedef, npc) {
  eski(hedef, npc);
  if (this.route && this.Session.Self.Level >= AYAR.binekSeviye && E.Vec2.Distance(hedef, this.Session.SelfPos) > 24) this.Session.Request("bin", 0, 2, "");
});
yontem(E.GameRoot, "Keyboard", function (eski) {
  eski();
  const k = U.Keyboard.current;
  if (!k || this.Typing) return;
  if (k.rKey?.wasPressedThisFrame) this.Session.Request("bin", 0, 1, "");
  if (k.gKey?.wasPressedThisFrame) this.Menu("etkinlik");
});

/* ---------- Pencereler ---------- */
const P = E.Panels.prototype;
yontem(E.Panels, "Rebuild", function (eski) {
  eski();
  if (this.kind === "etkinlik") this.Etkinlik();
});
P.Satir = function (ikon, baslik, alt, sag) {
  this.body.Add(Box("item-row", [Icon(ikon, "slot-icon"), Box("item-row-body", [Text(baslik, "item-row-title"), Text(alt, "item-row-sub")]), sag]));
};
P.Odul = function (o) {
  return [`${this.Num(o.xp)} deneyim`, `${this.Num(o.altin)} altın`, ...(o.seref ? [o.seref + " şeref"] : []), ...o.esya.map(([id, n]) => `${n} ${this.s.Data.Item(id).Name}`)].join(", ");
};
/** Buyruklar penceresine eklenen bölümler. */
export const BOLUMLER = [];
P.Etkinlik = function () {
  const c = this.s.Self;
  const g = c.Ek.g;
  const L = c.Level;
  this.title.text = "Buyruklar";
  this.note.text = "Rekor: " + (c.Ek.r ? c.Ek.r + ". dalga" : "yok");
  this.foot.Add(Btn("Kapat", "btn", () => this.Close()));

  this.body.Add(Text("Günün buyrukları", "section first"));
  const liste = buyruklar(this.s.Data, c);
  const al = (i, hazir) => {
    if (g.o[i]) return Text("Alındı", "text muted alindi");
    const b = Btn("Al", "btn small" + (hazir ? " primary" : ""), () => this.s.Request("gun", 0, i, ""));
    b.SetEnabled(hazir);
    return b;
  };
  liste.forEach((b, i) => this.Satir(b.ikon, `${b.ad}  ${this.Num(g.a[i])}/${this.Num(b.n)}`, this.Odul(buyrukOdul(L)), al(i, g.a[i] >= b.n)));
  if (g) this.Satir("chest", "Günün sandığı  " + (g.o[0] + g.o[1] + g.o[2]) + "/3", this.Odul(sandikOdul(L)), al(3, !!(g.o[0] && g.o[1] && g.o[2])));
  this.body.Add(Text("Üç ödülü de alınca sandık açılır. Buyruklar her gece yarısı yenilenir.", "text muted"));

  this.body.Add(Text("Kadim Sınama", "section"));
  this.body.Add(Text("Meydanda dalga dalga gelen düşmanlara karşı ne kadar dayanırsın? Her dalga altın ve deneyim, her üçüncüsü Kadim Toz, her beşincisi bir patron ve ekipman getirir.", "text"));
  const suren = !!oyun().Hud.$sinama;
  if (L < AYAR.sinamaSeviye) this.body.Add(Text(AYAR.sinamaSeviye + ". seviyede açılır.", "text gold"));
  for (const b of BOLUMLER) b.call(this, c, suren);
  if (L < AYAR.sinamaSeviye) return;
  if (suren)
    this.foot.Add(
      Btn("Mücadeleden ayrıl", "btn danger", () => {
        this.s.Request("sina", 0, 2, "");
        this.Close();
      }),
    );
  else
    this.foot.Add(
      Btn("Sınamaya gir", "btn primary", () => {
        this.s.Request("sina", 0, 1, "");
        this.Close();
      }),
    );
};

yontem(E.Panels, "Bag", function (eski) {
  eski();
  if (this.bagSlot >= 0 || this.equipSlot >= 0) return;
  this.foot.Clear();
  this.foot.Add(Btn("Düzenle", "btn", () => this.s.Request("diz", 0, 0, "")));
  this.foot.Add(Btn("En iyisini kuşan", "btn primary", () => this.s.Request("eniyi", 0, 0, "")));
});

yontem(E.Panels, "Specs", function (eski) {
  const c = this.s.Self;
  const e = c.Ek;
  if (c.Level < AYAR.ustaSeviye) {
    eski();
    this.body.Add(Text(`Ustalık ${AYAR.ustaSeviye}. seviyede açılır: sonrasında kazandığın deneyim kalıcı güç puanına dönüşür.`, "text muted"));
    return;
  }
  const bos = bosPuan(c);
  this.body.Add(Text(`Ustalık ${e.m}` + (bos ? ` · ${bos} puanın var` : ""), "section"));
  this.body.Add(E.Panels.Stat("Sonraki puan", e.m >= AYAR.ustaTavan ? "en üst" : `${this.Num(e.x)} / ${this.Num(ustaGerek(e.m))}`, ""));
  DALLAR.forEach((d, i) => {
    const b = Btn("+1", "btn small" + (bos ? " primary" : ""), () => this.s.Request("ust", 0, i, ""));
    b.SetEnabled(bos > 0 && e.p[i] < AYAR.dalTavan);
    this.Satir(d.ikon, `${d.ad}  ${e.p[i]}/${AYAR.dalTavan}`, d.yazi, b);
  });
  if (e.p.some(Boolean)) {
    const b = Btn("Puanları geri al (500 altın)", "btn small", () => this.s.Request("ust", 0, 9, ""));
    b.SetEnabled(c.Gold >= 500);
    this.body.Add(b);
  }
  eski();
});

P.Smith = function () {
  const c = this.s.Self;
  this.title.text = "Demirci";
  this.note.text = this.Num(c.Gold) + " altın";
  this.foot.Add(Btn("Geri", "btn", () => this.Go("npc")));
  this.body.Add(Text(`+9'a kadar güçlendirme her zaman başarılıdır ve her seviye eşyanın değerlerini %10 artırır. +5'ten sonra Kadim Toz gerekir (sende ${c.CountOf(TOZ)}). `, "text muted"));
  let var_ = false;
  const satir = (s, i, ustunde) => {
    if (!s?.Def.IsEquipment) return;
    var_ = true;
    const son = s.Plus >= AYAR.gucTavan;
    const m = this.s.Data.Item(E.World.UpgradeMaterial(s.Def));
    const n = E.World.UpgradeMaterials(s);
    const altin = E.World.UpgradeCost(s);
    const toz = tozGerek(s);
    const b = Btn(son ? "Örste" : "Güçlendir", "btn small" + (son ? "" : " primary"), () => this.s.Request("upg", 0, i, ustunde ? "e" : ""));
    b.SetEnabled(!son && c.Gold >= altin && c.CountOf(m.Id) >= n && c.CountOf(TOZ) >= toz);
    this.body.Add(
      this.Row(
        s.Def,
        s.Title + (ustunde ? " (kuşanılı)" : ""),
        son ? (s.Plus >= 12 ? "En üst seviyede" : "Devamı aşağıda, Kadim Örs'te") : `+${s.Plus + 1} için ${n} ${m.Name} (sende ${c.CountOf(m.Id)})${toz ? `, ${toz} Kadim Toz` : ""} ve ${this.Num(altin)} altın`,
        b,
      ),
    );
  };
  c.Equip.forEach((s, i) => satir(s, i, true));
  c.Bag.forEach((s, i) => satir(s, i, false));
  if (!var_) this.body.Add(Text("Güçlendirilecek ekipmanın yok.", "text"));
};

/* ---------- İpuçları ve giriş ekranı ---------- */
E.Tips.order.push("binek", "buyruk");
sar(E.Tips, "Ready", (eski, ad, s) => (ad === "binek" ? s.Self.Level >= AYAR.binekSeviye && !s.Latest.AutoHunt : ad === "buyruk" ? s.Self.Level >= 3 : eski(ad, s)));
sar(E.Tips, "Text", (eski, ad) =>
  ad === "binek" ? "Kurt düğmesine dokun ve bineğine bin" : ad === "buyruk" ? "Sandık düğmesinde günün buyrukları seni bekliyor" : eski(ad),
);
U.Application.version = "1.8.0";
