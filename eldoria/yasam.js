// ELDORIA 0.8.0: yeni mobil MMORPG'lerin beğenilen yanlarından esinlenen, kendi kurallarıyla yazılmış sistemler.
//   1. Yoldaşlar            yanında gezen dört hayvan; avlandıkça seviye atlar
//   2. Takla                kısa süreli kaçınma
//   3. Balık tutma ve güveç
//   4. Canavar Defteri      kalıcı küçük güçler
//   5. Sen yokken           en çok sekiz saatlik dinlenme kazancı
//   6. Yarık ve Dünya Patronu
//   7. Rehber ve toplu menü
import { yontem, sar, V, olay, Box, Text, Btn, Icon, Show, KOMUT, ETKINLIK, BOLUMLER, TOZ, AYAR, adli, oyun, tam } from "./yenilikler.js";
import { baskinZaman } from "./nostalji.js";
const { U, E, assets } = window.eldoria;
const W = E.World.prototype;
const P = E.Panels.prototype;
const EFSUN = "efsun_tasi";
export const YUMURTA = "yoldas_yumurtasi";
export const GUVEC = "sicak_guvec";
/* Her yoldaş belli yaratıklardan tılsım olarak düşer; tılsım Yoldaşlar'dan ya da çantadan çağrılır. */
export const TILSIM = [null, "tilki_tilsimi", "baykus_tilsimi", "kurt_tilsimi", "ejder_tilsimi"];
const TILSIM_TUR = { boar: 1, goblin: 1, spider: 2, skeleton: 2, wolf: 3, guardian: 4, dragon: 4 };
const TILSIM_YER = [null, "Domuz ve goblinlerden", "Örümcek ve iskeletlerden", "Kurtlardan", "Golem ve ejderlerden"];
const NASIP = 250; // bu kadar avda hâlâ düşmediyse kesin düşer
/** Bir canavarın ganimetine türünün tılsımını ekler (m: monsters.json kaydı). */
export const tilsimEkle = (m) => {
  const no = TILSIM_TUR[m.model];
  if (!no) return m;
  const chance = m.boss ? (m.model === "dragon" ? 0.35 : 0.2) : m.level < 5 ? 0.008 : 0.012;
  return { ...m, drops: [...(m.drops ?? []), { item: TILSIM[no], chance, min: 1, max: 1 }] };
};
const tilsimHayvan = (d) => (d.Faction < 0 && DEFTER.includes(d.Id) ? TILSIM_TUR[d.Model] ?? 0 : 0);
export const BALIKLAR = ["gumus_sazan", "kizil_alabalik", "ay_baligi"];
export const simdi = () => Math.floor(Date.now() / 1000);
const xpGerek = (c) => (c.Level < 20 ? E.GameData.XpForNext(c.Level) : 6000);

/* ---------- Veri ---------- */
const DEV = [["dev_tas", "Dağ Yürüyen", "guardian", 1.5, "Kadim Taşocağı'nın uyanan devi"], ["dev_kemik", "Bin Yıllık Kağan", "skeleton", 2.7, "Kral Mezarlığı'nın efendisi"], ["dev_ag", "Gece Dokuyan", "spider", 3.1, "Kristal Oyuk'un anası"], ["dev_kul", "Kül Kanat", "dragon", 1.15, "Vorath'ın yavrusu"]];
const onceki = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  onceki(metin);
  const ekle = (ad, l) => (metin["Data/" + ad] = JSON.stringify([...JSON.parse(metin["Data/" + ad]), ...l]));
  ekle("items", [
    { id: YUMURTA, name: "Yoldaş Yumurtası", type: "material", level: 3, rarity: "epic", price: 1600, icon: "yumurta", desc: "Kırınca içinden, sende olmayan bir yol arkadaşı çıkar.", stack: 9 },
    { id: TILSIM[1], name: "Tilki Tılsımı", type: "material", level: 1, rarity: "epic", price: 1200, icon: "tilki", desc: "Kor Tilkisi'ni yanına çağırır. Domuz ve goblinlerden düşer.", stack: 9 },
    { id: TILSIM[2], name: "Baykuş Tılsımı", type: "material", level: 4, rarity: "epic", price: 1400, icon: "baykus", desc: "Bilge Baykuş'u yanına çağırır. Örümcek ve iskeletlerden düşer.", stack: 9 },
    { id: TILSIM[3], name: "Kurt Tılsımı", type: "material", level: 4, rarity: "epic", price: 1400, icon: "kurt_yavru", desc: "Kurt Yavrusu'nu yanına çağırır. Kurtlardan düşer.", stack: 9 },
    { id: TILSIM[4], name: "Ejder Tılsımı", type: "material", level: 10, rarity: "legendary", price: 2400, icon: "ejder_yavru", desc: "Ejder Yavrusu'nu yanına çağırır. Golem ve ejderlerden düşer.", stack: 9 },
    { id: BALIKLAR[0], name: "Gümüş Sazan", type: "material", level: 1, rarity: "common", price: 14, icon: "balik", desc: "Göllerin en kalabalık balığı. Sat ya da güveç yap.", stack: 99 },
    { id: BALIKLAR[1], name: "Kızıl Alabalık", type: "material", level: 4, rarity: "rare", price: 40, icon: "balik", desc: "Hızlı ve inatçı. Pazarda iyi para eder.", stack: 99 },
    { id: BALIKLAR[2], name: "Ay Balığı", type: "material", level: 8, rarity: "epic", price: 120, icon: "balik", desc: "Yalnız usta oltaların tuttuğu parlak balık.", stack: 99 },
    { id: GUVEC, name: "Sıcak Güveç", type: "consumable", level: 1, rarity: "rare", price: 46, icon: "pismis", desc: "Canının ve özünün %60'ını yeniler; on dakika can +%6, saldırı +%4 verir.", heal: 0.6, mana: 0.6, stack: 20 },
  ]);
  const asil = Object.fromEntries(JSON.parse(metin["Data/monsters"]).map((m) => [m.id, m]));
  const kok = { guardian: asil.ruin_guardian, skeleton: asil.bone_king, spider: asil.spider_queen, dragon: asil.ash_dragon };
  ekle("monsters", DEV.map(([id, name, model, scale, title]) => ({ ...kok[model], id, name, title, scale, level: 14, hp: 3000, atk: 43, def: 16, xp: 900, drops: [], boss: true })));
  const anaTur = new Set(DEFTER);
  metin["Data/monsters"] = JSON.stringify(JSON.parse(metin["Data/monsters"]).map((m) => (anaTur.has(m.id) ? tilsimEkle(m) : m)));
};

/** Başka dosyaların menüye eklediği kareler [simge, ad, pencere ya da iş, uyarı] ve saat satırları. */
export const MENU_EK = [];
export const MENU_SAAT = [];
/* ---------- Kayıt ---------- */
export const YOLDASLAR = [
  null,
  { ad: "Kor Tilkisi", ikon: "tilki", model: "tilki", olcek: 0.62, bas: 1.18, g: "altin", a: 5, b: 1, yazi: (n) => `Yaratıklardan altın +%${n}`, soz: "Parlayan her şeyin kokusunu alır." },
  { ad: "Bilge Baykuş", ikon: "baykus", model: "baykus", olcek: 0.8, ucar: 1.55, g: "xp", a: 4, b: 1, yazi: (n) => `Deneyim +%${n}`, soz: "Gördüğünü unutmaz, sana da öğretir." },
  { ad: "Kurt Yavrusu", ikon: "kurt_yavru", model: "wolf", olcek: 0.46, bas: 1.42, renk: [1.5, 1.55, 1.7], g: "atk", a: 1.5, b: 0.3, yazi: (n) => `Saldırı +%${n}`, soz: "Dişleri küçük, yüreği büyük." },
  { ad: "Ejder Yavrusu", ikon: "ejder_yavru", model: "dragon", olcek: 0.17, ucar: 1.5, renk: [0.8, 2.4, 1.3], g: "hp", a: 2, b: 0.5, yazi: (n) => `Can +%${n}`, soz: "Bir gün büyüyecek. Şimdilik omzunda." },
];
const yoldasSv = (xp) => {
  let s = 1;
  while (s < 10 && xp >= 15 * s * (s + 1)) s++;
  return s;
};
const yoldasGuc = (d, sv) => Math.round((d.a + d.b * (sv - 1)) * 10) / 10;
const secili = (c) => {
  const y = c.Ek.y;
  const d = YOLDASLAR[y?.[1] ?? 0];
  return d ? { no: y[1], d, sv: yoldasSv(y[1 + y[1]]), guc: yoldasGuc(d, yoldasSv(y[1 + y[1]])) } : null;
};
export const DEFTER = ["wild_boar", "ash_wolf", "alpha_wolf", "ember_goblin", "magma_golem", "snow_boar", "frost_wolf", "storm_wolf", "ice_spider", "glacier_orc", "bog_goblin", "night_spider", "goblin_chief", "skeleton", "cursed_knight", "stone_golem", "bone_archer", "crystal_spider", "obsidian_golem", "bone_knight", "void_spider", "ruin_guardian", "bone_king", "spider_queen", "ash_dragon"];
export const PATRONLAR = new Set(["ruin_guardian", "bone_king", "spider_queen", "ash_dragon"]);
const ANA = DEFTER.length; // sonradan eklenen diyar canavarları daha az güç verir
const esikler = (i) => (PATRONLAR.has(DEFTER[i]) ? [1, 5, 15] : [25, 100, 300]);
const kademe = (i, n) => esikler(i).filter((e) => n >= e).length;
const defterGuc = (i) => (i < ANA ? 0.4 : 0.25); // kademe başına yüzde
export const defterToplam = (c) => {
  const t = [0, 0, 0];
  (c.Ek.d ?? []).forEach((n, i) => (t[i % 3] += kademe(i, n) * defterGuc(i)));
  return t;
};
sar(E.Character, "FromJson", (eski, veri, j) => {
  const c = eski(veri, j);
  const ham = j.$get$String("ek");
  if (!c || ham.IsNull) return c;
  try {
    const o = JSON.parse(ham.ToString()), e = c.Ek;
    if (Array.isArray(o.y)) {
      e.y = [tam(o.y[0], 0, 31), tam(o.y[1], 0, 4), ...[2, 3, 4, 5].map((i) => tam(o.y[i], 0, 1500))];
      /* 0.9.1: baştan verilen tilki geri alınır, deneyimi saklı kalır. 1. bit "yeni düzen" demektir. */
      if (!(e.y[0] & 1)) {
        c.$tilkiGitti = !!(e.y[0] & 2);
        e.y[0] = (e.y[0] & ~2) | 1;
      }
      if (!e.y[1] || !(e.y[0] & (1 << e.y[1]))) e.y[1] = 0;
    }
    if (typeof o.d === "string" || Array.isArray(o.d)) {
      const l = typeof o.d === "string" ? o.d.split(".").map((x) => parseInt(x || "0", 36)) : o.d;
      e.d = DEFTER.map((_, i) => tam(l[i], 0, 300));
    }
    if (o.t) e.t = tam(o.t, 0, 4e9);
    if (Array.isArray(o.u)) e.u = [tam(o.u[0], 0, 1e9), tam(o.u[1], 0, 1e6), tam(o.u[2], 0, 999)];
  } catch {}
  return c;
});
/* Defter kısa yazılır; "son görülme" kayıt anıdır. */
yontem(E.Character, "ToJson", function (eski) {
  const e = this.Ek, d = e.d;
  if (this.$oyunda) e.t = simdi();
  if (Array.isArray(d)) e.d = d.map((n) => (n ? n.toString(36) : "")).join(".");
  try {
    return eski();
  } finally {
    if (d) e.d = d;
  }
});
yontem(E.Character, "ComputeStats", function (eski) {
  const s = eski();
  const [hp, atk, def] = defterToplam(this);
  const y = secili(this);
  const g = (this.$guvec ?? 0) > simdi() ? 1 : 0;
  s.Hp = Math.trunc(s.Hp * (1 + (hp + (y?.d.g === "hp" ? y.guc : 0) + g * 6) / 100));
  s.Atk = Math.round(s.Atk * (1 + (atk + (y?.d.g === "atk" ? y.guc : 0) + g * 4) / 100));
  s.Def = Math.round(s.Def * (1 + def / 100));
  return s;
});

/* ---------- Dünya: giriş, dinlenme ---------- */
yontem(E.World, "AddPlayer", function (eski, c) {
  const e = c.Ek;
  e.y ??= [1, 0, 0, 0, 0, 0];
  e.d ??= DEFTER.map(() => 0);
  e.u ??= [0, 0, 0];
  c.$oyunda = true;
  const p = eski(c);
  p.RefreshStats?.();
  p.Hp = p.MaxHp;
  p.Mp = p.MaxMp;
  if (c.$tilkiGitti) p.$tilki = this.Time + 4;
  const dk = e.t ? Math.min(480, Math.floor((simdi() - e.t) / 60)) : 0;
  p.$yok = { dk, satis: [] };
  if (dk >= 10) {
    const saat = dk / 60, L = c.Level;
    const y = secili(c);
    const r = Object.assign(p.$yok, { xp: Math.round(xpGerek(c) * 0.025 * saat), altin: Math.round((12 + L * 5) * saat), yoldas: y ? Math.round(8 * saat) : 0 });
    c.Gold = E.World.AddGold(c.Gold, r.altin);
    if (y) e.y[1 + y.no] = Math.min(1500, e.y[1 + y.no] + r.yoldas);
    this.GainXp(p, r.xp);
  }
  e.t = simdi();
  return p;
});
yontem(E.World, "StepPlayer", function (eski, p) {
  eski(p);
  if (this.Tick % 20) return;
  if (p.$tilki && this.Time > p.$tilki) {
    p.$tilki = 0;
    p.C.$tilkiGitti = false;
    this.Toast(p, "Kor Tilkisi doğaya döndü. Tılsımını avda düşür!", 0);
  }
  if (p.$yok && this.Time > 1.5) {
    const y = p.$yok;
    p.$yok = null;
    if (y.dk >= 10 || y.satis.length) this.Emit(olay({ T: "yok", N: y.dk, S: JSON.stringify(y), OnlyFor: p.Id }));
  }
  if (p.C.$guvec && p.C.$guvec <= simdi()) {
    p.C.$guvec = 0;
    p.RefreshStats();
    p.Touch();
    this.Toast(p, "Güvecin etkisi geçti.", 0);
  }
});

/* ---------- Yoldaş kuralları ---------- */
W.YoldasXp = function (p, n) {
  const y = secili(p.C);
  if (!y || y.sv >= 10) return;
  const e = p.C.Ek.y;
  e[1 + y.no] = Math.min(1500, e[1 + y.no] + n);
  const sv = yoldasSv(e[1 + y.no]);
  if (sv > y.sv) {
    p.RefreshStats();
    p.Touch();
    this.Toast(p, `${y.d.ad} ${sv}. seviyeye çıktı!`, 1);
  }
};
/** N 1-4: yanına al ya da eve gönder. */
KOMUT.yol = function (p, k) {
  const y = p.C.Ek.y;
  if (!YOLDASLAR[k.N] || !(y[0] & (1 << k.N))) return;
  y[1] = y[1] === k.N ? 0 : k.N;
  p.RefreshStats();
  p.Touch();
};
KOMUT.yum = function (p) {
  const y = p.C.Ek.y;
  if (!p.C.RemoveItem(YUMURTA, 1)) return this.Fail(p, "Yumurtan yok. Dünya Patronu'ndan, yarıklardan ya da balıktan çıkar.");
  const yok = [1, 2, 3, 4].filter((i) => !(y[0] & (1 << i)));
  const no = yok.length ? yok[this.rng.Int(0, yok.length - 1)] : this.rng.Int(1, 4);
  if (yok.length) {
    y[0] |= 1 << no;
    y[1] = no;
  } else y[1 + no] = Math.min(1500, y[1 + no] + 150);
  p.RefreshStats();
  p.Touch();
  this.Emit(olay({ T: "yum", N: no, Flag: yok.length ? 1 : 0, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
};
/** N 1-4: tılsımla çağır. Zaten varsa tılsım yoldaşı besler. */
KOMUT.tls = function (p, k) {
  const y = p.C.Ek.y, no = k.N;
  if (!YOLDASLAR[no]) return;
  const var_ = !!(y[0] & (1 << no));
  if (var_ && y[1 + no] >= 1500) return this.Fail(p, "Bu yoldaş en üst seviyede. Tılsımı tezgâhında satabilirsin.");
  if (!p.C.RemoveItem(TILSIM[no], 1)) return this.Fail(p, `Tılsımın yok. ${TILSIM_YER[no]} düşer.`);
  if (var_) y[1 + no] = Math.min(1500, y[1 + no] + 150);
  else {
    y[0] |= 1 << no;
    y[1] = no;
  }
  p.RefreshStats();
  p.Touch();
  this.Emit(olay({ T: "yum", N: no, Flag: var_ ? 0 : 1, S: "tls", X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
};
yontem(E.World, "GainXp", function (eski, p, n) {
  const y = secili(p.C);
  eski(p, n > 0 && y?.d.g === "xp" ? Math.round(n * (1 + y.guc / 100)) : n);
});

/* ---------- Takla ---------- */
const TAKLA = { sure: 0.35, hiz: 2.9, bekle: 3 };
const hiz = Object.getOwnPropertyDescriptor(E.Player.prototype, "Speed").get;
Object.defineProperty(E.Player.prototype, "Speed", {
  configurable: true,
  get() {
    return hiz.call(this) * (this.$tk ? TAKLA.hiz : 1);
  },
});
KOMUT.tak = function (p, k) {
  if (p.Stunned || (p.Binek && !p.$gok) || this.Time < (p.$tkS ?? 0) || this.sinama?.faz === "yok") return;
  p.$tk = this.Time + TAKLA.sure;
  p.$tkS = this.Time + TAKLA.bekle;
  p.SafeUntil = Math.max(p.SafeUntil, this.Time + TAKLA.sure + 0.08);
  E.World.ClearIntent(p);
  this.Emit(olay({ T: "tak", Src: p.Id, X: p.Pos.X, Z: p.Pos.Z, N: k.N }));
};
yontem(E.World, "StepPlayer", function (eski, p) {
  if (p.$tk && (p.Dead || this.Time > p.$tk)) p.$tk = 0;
  eski(p);
});
yontem(E.GameSession, "InputStep", function (eski) {
  const t = this.$takla;
  if (t && t.adim-- > 0) {
    const once = this.moveDir;
    this.moveDir = t.yon;
    eski();
    this.moveDir = once;
  } else {
    this.$takla = null;
    eski();
  }
});

/* ---------- Balık ---------- */
export const goller = (zone) => (zone.$gol ??= zone.Props.a.filter((q) => q.Model === "pool").map((q) => ({ x: q.X, z: q.Z, r: 2.7 * q.Scale })));
const golYakin = (zone, pos, pay = 3.4) => goller(zone).find((g) => Math.hypot(g.x - pos.X, g.z - pos.Z) < g.r + pay);
/** N 0: kaçtı, 1: tuttu, 2: ustaca tuttu. */
KOMUT.blk = function (p, k) {
  if (!golYakin(this.Zone, p.Pos, 4.5) || this.Time < (p.$blk ?? 0) || !(k.N === 1 || k.N === 2)) return;
  p.$blk = this.Time + 2.5;
  const usta = k.N === 2, L = p.C.Level, r = this.rng.Range(0, 1) * (window.eldoria.yagmur?.(this.Zone, p.Pos) ? 0.72 : 1);
  const eksik = (p.C.Ek.y[0] & 30) !== 30;
  let id;
  if (eksik && r < (usta ? 0.035 : 0.015)) id = YUMURTA;
  else if (r < (usta ? 0.22 : 0.07) && L >= 5) id = BALIKLAR[2];
  else if (r < (usta ? 0.62 : 0.34)) id = BALIKLAR[1];
  else id = BALIKLAR[0];
  const u = p.C.Ek.u;
  u[1] = Math.min(1e6, u[1] + 1);
  const gram = id === YUMURTA ? 0 : Math.round(this.rng.Range(3, 14) * (1 + BALIKLAR.indexOf(id) * 1.4) * (usta ? 1.4 : 1));
  const rekor = gram > u[2];
  if (rekor) u[2] = Math.min(999, gram);
  this.Ver(p, id, 1);
  this.GainXp(p, Math.round(4 + L * 1.6));
  this.YoldasXp(p, 2);
  this.Emit(olay({ T: "blk", S: id, N: gram, Flag: rekor ? 1 : 0, OnlyFor: p.Id }));
};
/** Üç balıktan bir güveç. */
KOMUT.gvc = function (p) {
  let n = 3;
  const var_ = BALIKLAR.reduce((a, id) => a + p.C.CountOf(id), 0);
  if (var_ < 3) return this.Fail(p, "Güveç için üç balık gerekir.");
  for (const id of BALIKLAR) {
    const al = Math.min(n, p.C.CountOf(id));
    if (al) p.C.RemoveItem(id, al);
    n -= al;
  }
  this.Ver(p, GUVEC, 1);
};
yontem(E.World, "UseItem", function (eski, p, i) {
  const s = p.C.Bag[i], once = s?.Count ?? 0, guvec = s?.Def.Id === GUVEC;
  eski(p, i);
  if (!guvec || (p.C.Bag[i]?.Count ?? 0) >= once) return;
  p.C.$guvec = simdi() + 600;
  p.RefreshStats();
  p.Touch();
  this.Toast(p, "Karnın tok, gücün yerinde: 10 dakika can +%6, saldırı +%4", 1);
});

/* ---------- Yarık ve Dünya Patronu ---------- */
export const KURALLAR = [
  { ad: "Cam Savaşı", yazi: "Düşmanların canı yarıya iner ama çok sert vururlar", adet: 4, can: 0.5, hasar: 1.45 },
  { ad: "Devler", yazi: "Az ama iri düşman", adet: 2, can: 1.9, hasar: 1.05 },
  { ad: "Sürü", yazi: "Çok ama güçsüz düşman", adet: 7, can: 0.34, hasar: 0.6 },
  { ad: "Altın Yağmuru", yazi: "Altın üç katı", adet: 4, can: 0.75, hasar: 0.85, altin: 3 },
];
const yarikAlan = { ...AYAR.meydan };
ETKINLIK.yarik = {
  no: 5,
  alan: yarikAlan,
  yazi: {
    dalga: (n) => `Yarık ${n}/3`,
    basla: (n) => [n === 3 ? "Yarığın sonu" : `Yarık ${n}. kat`, "Hepsini yen"],
    gecti: (n) => [n === 3 ? "Yarık kapandı!" : "Kat temizlendi", n === 3 ? "Ganimet senin" : "Sıradaki kat açılıyor"],
    son: (n, kazandi) => (kazandi ? ["Yarık kapandı", "Geldiğin yere dönüyorsun"] : ["Yarık seni geri attı", "Bir dahaki sefere"]),
  },
  kur(burada, s) {
    const k = KURALLAR[s.dalgaKural ??= burada[0].$yrkKural ?? 0];
    const L = Math.max(...burada.map((p) => p.C.Level));
    const uygun = this.Data.Monsters.a.filter((m) => m.Faction < 0 && !m.Boss && m.Behavior < 5 && !/^(rakip_|baskin_|gok_|dev_)/.test(m.Id) && m.Level <= L + 1 && m.Level >= Math.min(L - 5, 10));
    const tur = uygun[this.rng.Int(0, uygun.length - 1)];
    const adet = k.adet + (burada.length - 1);
    for (let i = 0; i < adet; i++) this.EtkinlikDusmani(tur, { seviye: Math.max(2, L + s.dalga - 2), can: k.can * (1 + 0.12 * s.dalga), hasar: k.hasar * 0.85, xp: 0.45, aci: (360 / adet) * i + s.dalga * 33, uzak: AYAR.meydan.r - 4 });
    return false;
  },
  gecti(burada, s) {
    const son = s.dalga === 3, k = KURALLAR[s.dalgaKural];
    for (const p of burada) {
      const L = p.C.Level, eksik = (p.C.Ek.y[0] & 30) !== 30;
      this.Dinlendir(p, 0.35, 0.6);
      const esya = son ? [[EFSUN, 1], [TOZ, 1], ...(eksik && this.rng.Chance(0.14) ? [[YUMURTA, 1]] : [])] : [];
      this.Odullendir(p, { altin: Math.round((son ? 30 + L * 9 : 10 + L * 3) * (k.altin ?? 1)), xp: Math.round(xpGerek(p.C) * (son ? 0.045 : 0.015)), esya });
    }
    return !son;
  },
  bitti: donusVer,
};
function donusVer(s) {
    for (const id of s.kimler) {
      const p = this.FindPlayer(id);
      if (p?.$donus) {
        if (!p.Dead) this.Isinla(p, p.$donus.X, p.$donus.Z, p.Yaw);
        p.$donus = null;
      }
    }
}
KOMUT.yrk = function (p) {
  if (!p.$yrk || this.Time > p.$yrk) return this.Fail(p, "Yarık kapanmış.");
  p.CombatUntil = 0;
  const once = p.Pos.$c();
  this.EtkinligeGir(p, "yarik");
  if (this.sinama?.tur === "yarik") {
    p.$yrk = 0;
    p.$donus = once;
  }
};
const PATRON = { arasi: 1800, bas: 480, acik: 480, seviye: 8 };
export const patronZaman = () => {
  const s = simdi() - PATRON.bas, gecen = ((s % PATRON.arasi) + PATRON.arasi) % PATRON.arasi;
  const no = Math.floor(s / PATRON.arasi) % 1e6;
  const acik = gecen < PATRON.acik;
  return { no, acik, kalan: acik ? PATRON.acik - gecen : PATRON.arasi - gecen, kim: DEV[(no + (acik ? 0 : 1)) % DEV.length] };
};
ETKINLIK.patron = {
  no: 4,
  alan: { ...AYAR.meydan },
  yazi: {
    dalga: () => "Dünya Patronu",
    basla: () => [patronZaman().kim[1], patronZaman().kim[4]],
    gecti: () => ["Dünya Patronu yıkıldı!", "Adın bu devirde anılacak"],
    son: (n, kazandi) => (kazandi ? ["Zafer senin", "Bir sonraki dev yarım saat sonra"] : ["Dev ayakta kaldı", "Güçlen ve yeniden dene"]),
  },
  kur(burada, s) {
    const L = Math.max(...burada.map((p) => p.C.Level));
    const asil = this.Data.Monster(patronZaman().kim[0]);
    s.dev = this.EtkinlikDusmani(asil, { seviye: L + 1, can: 1.25 * (1 + 0.45 * (burada.length - 1)), hasar: 0.92, xp: 0.5, uzak: 5 });
    s.cagri = 0;
    return true;
  },
  gecti(burada) {
    const z = patronZaman();
    for (const p of burada) {
      const L = p.C.Level, eksik = (p.C.Ek.y[0] & 30) !== 30;
      p.C.Ek.u[0] = z.no;
      this.Dinlendir(p, 0.5, 0.8);
      const esya = [[EFSUN, 2], [TOZ, 2]];
      if (this.rng.Chance(eksik ? 0.4 : 0.1)) esya.push([YUMURTA, 1]);
      if (this.rng.Chance(0.5)) {
        const l = [...this.Data.Items.Values].filter((d) => d.IsEquipment && !d.Honor && d.Rarity.Index < 4 && (!d.ClassId || d.ClassId === p.C.Class.Id) && d.Level <= L && d.Level >= L - 6);
        if (l.length) esya.push([l[this.rng.Int(0, l.length - 1)].Id, 1, this.rng.Int(2, 5)]);
      }
      this.Odullendir(p, { altin: 110 + L * 26, xp: Math.round(xpGerek(p.C) * 0.08), seref: 60, esya });
    }
    return false;
  },
  bitti: donusVer,
};
KOMUT.dev = function (p) {
  const z = patronZaman();
  if (p.C.Level < PATRON.seviye) return this.Fail(p, `Dünya Patronu ${PATRON.seviye}. seviyede açılır.`);
  if (!z.acik) return this.Fail(p, "Dev henüz inmedi.");
  if (p.C.Ek.u[0] === z.no) return this.Fail(p, "Bu devi yendin, sıradakini bekle.");
  const once = p.Pos.$c();
  this.EtkinligeGir(p, "patron");
  if (this.sinama?.tur === "patron") p.$donus ??= once;
};
yontem(E.World, "Step", function (eski) {
  eski();
  const s = this.sinama;
  if (s?.tur === "patron" && s.dev && !s.dev.Dead && s.faz === "savas" && this.Tick % 10 === 0) {
    const esik = [0.65, 0.35][s.cagri];
    if (esik && s.dev.Hp / s.dev.MaxHp < esik) {
      s.cagri++;
      const er = this.Data.Monster("stone_golem");
      for (const a of [90, 270]) this.EtkinlikDusmani(er, { seviye: Math.max(3, s.dev.Def.Level - 3), can: 0.4, hasar: 0.6, xp: 0.2, aci: a + s.cagri * 40, uzak: 8 });
    }
  }
  if (this.Tick % 40 !== 7) return;
  const z = patronZaman();
  if (z.acik && !s)
    for (const p of this.players.Values)
      if (p.$dev !== z.no && p.C.Level >= PATRON.seviye) {
        p.$dev = z.no;
        if (p.C.Ek.u[0] !== z.no) this.Emit(olay({ T: "dev", N: DEV.indexOf(z.kim), OnlyFor: p.Id }));
      }
});

/** Bir yoldaşın düştüğü türlerden toplam kaç av yapıldı (deftere göre). */
const avSayisi = (veri, c, no) => DEFTER.reduce((t, id, i) => t + (tilsimHayvan(veri.Monster(id)) === no ? c.Ek.d?.[i] ?? 0 : 0), 0);
/* Her avdan sonra: defter, yoldaş, altın, yarık */
yontem(E.World, "RollLoot", function (eski, p, m) {
  eski(p, m);
  const c = p.C;
  if (!m.Sinama) {
    const y = secili(c), son = this.loot.a[this.loot.Count - 1];
    if (y?.d.g === "altin" && son?.Owner === p.Id && son.Gold) son.Gold = Math.round(son.Gold * (1 + y.guc / 100));
  }
  this.YoldasXp(p, 1 + Math.floor(m.Def.Level / 4));
  const i = DEFTER.indexOf(m.Def.Id);
  if (i >= 0 && c.Ek.d && c.Ek.d[i] < 300) {
    const once = kademe(i, c.Ek.d[i]++), sonra = kademe(i, c.Ek.d[i]);
    if (sonra > once) {
      p.RefreshStats();
      p.Touch();
      this.Emit(olay({ T: "dft", S: m.Def.Name, N: sonra, Flag: i % 3, OnlyFor: p.Id }));
    }
  }
  const no = m.Sinama ? 0 : tilsimHayvan(m.Def);
  if (no) {
    const son = this.loot.a[this.loot.Count - 1];
    if (son?.Owner === p.Id) {
      let dustu = son.Items.a.some((s) => s.Def.Id === TILSIM[no]);
      if (!dustu && !(c.Ek.y[0] & (1 << no)) && !c.CountOf(TILSIM[no]) && avSayisi(this.Data, c, no) % NASIP === 0) {
        son.Items.Add(new E.ItemStack().$ctor(this.Data.Item(TILSIM[no]), 1, 0));
        dustu = true;
      }
      if (dustu) this.Emit(olay({ T: "tls", N: no, X: son.Pos.X, Z: son.Pos.Z, OnlyFor: p.Id }));
    }
  }
  if (!m.Sinama && m.Def.Faction < 0 && c.Level >= 5 && !this.sinama && this.Time > (p.$yrkS ?? 60) && this.rng.Chance(window.eldoria.gece?.() ? 0.09 : 0.05)) {
    p.$yrkS = this.Time + 300;
    p.$yrk = this.Time + 60;
    p.$yrkKural = this.rng.Int(0, KURALLAR.length - 1);
    this.Emit(olay({ T: "yrk", N: p.$yrkKural, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
  }
});
sar(E.RoomHost, "Must", (eski, t) => eski(t) || ["yok", "yum", "tls", "dft", "yrk", "dev", "blk"].includes(t));

/* ---------- Görünüm: yoldaş ---------- */
const yoldasKur = (no, ust, f) => {
  const d = YOLDASLAR[no];
  const v = E.Art.Spawn(d.model, ust).GetComponent(E.EntityVisual);
  v.Setup(d.olcek, d.model === "dragon" ? 0 : 3, d.renk ? new U.Color(...d.renk) : U.Color.white);
  const o = v.gameObject.$o;
  const k = { no, d, v, bas: o.getObjectByName("head"), kanat: [], poz: null, yaw: 0, hiz: 0 };
  if (d.model === "dragon") k.kanat = ["wing1L", "wing1R", "wing2L", "wing2R"].map((ad) => o.getObjectByName(ad)).filter(Boolean).map((b) => [b, b.quaternion.clone()]);
  if (d.model === "baykus")
    for (const s of [1, -1]) {
      const g = assets.spawn("baykus_kanat", v);
      g.transform.localPosition = new U.Vector3(s * 0.15, 0.5, 0);
      g.transform.localScale = new U.Vector3(-s, 1, 1);
      k.kanat.push(g);
    }
  return k;
};
const yoldasOyna = (k, dt, kosar) => {
  const n = U.Time.time;
  const { d, v } = k;
  v.player?.Play(kosar && !d.ucar ? "Run" : "Idle", true, false, kosar ? 1.25 : 1);
  v.player?.Update(dt);
  if (d.bas && k.bas) k.bas.scale.setScalar(d.bas);
  const vur = Math.sin(n * (kosar ? 13 : 8));
  if (d.model === "dragon") k.kanat.forEach(([b, q], i) => (b.quaternion.copy(q), b.rotateZ((i % 2 ? -1 : 1) * Math.sin(n * (kosar ? 13 : 9) - (i >> 1) * 0.7) * (i >> 1 ? 0.4 : 0.8))));
  else if (d.model === "baykus") k.kanat.forEach((g, i) => (g.transform.localRotation = U.Quaternion.Euler(0, 0, (i ? -1 : 1) * (8 + vur * 44))));
};
const yoldasSil = (k) => k && U.Object.Destroy(k.v.gameObject);

/* ---------- Görünüm: takla ---------- */
/* Gövde toplanır (dizler göğse, çene içe), kalçanın çevresinde öne doğru bir tur döner, sonra açılır. */
const T3 = window.eldoria.R.THREE;
const TOPLU = Object.entries({ thighL: [0.95, 0, -0.12], thighR: [0.95, 0, 0.12], shinL: [2.2, 0, 0], shinR: [2.2, 0, 0], spine: [0.5, 0, 0], chest: [0.55, 0, 0], head: [0.6, 0, 0] }).map(([ad, e]) => [ad, new T3.Quaternion().setFromEuler(new T3.Euler(...e))]);
const taklaGeri = (w) => {
  for (const [k, q] of w.$taklaPoz ?? []) k.quaternion.copy(q);
  w.$taklaPoz = null;
};
const taklaCiz = (w) => {
  for (const [id, t] of w.$taklalar ?? []) {
    const v = w.Find(id), g = v?.transform.childCount ? v.transform.GetChild(0) : null;
    const a = (U.Time.time - t.bas) / t.sure;
    if (!g || a >= 1 || v.$binekte) {
      if (g) {
        g.localRotation = U.Quaternion.identity;
        g.localPosition = U.Vector3.zero;
      }
      w.$taklalar.delete(id);
      continue;
    }
    const yum = (x) => (x = Math.max(0, Math.min(1, x))) * x * (3 - 2 * x), topla = yum(a / 0.24) * yum((1 - a) / 0.32);
    for (const [ad, q] of TOPLU) {
      const k = ((v.$tkKemik ??= {})[ad] ??= v.gameObject.$o.getObjectByName(ad));
      if (!k) continue;
      (w.$taklaPoz ??= []).push([k, k.quaternion.clone()]);
      k.quaternion.slerp(q, topla);
    }
    const aci = (a * 0.35 + yum(a) * 0.65) * 360, r = (aci * Math.PI) / 180, h = 0.95;
    g.localRotation = U.Quaternion.Euler(aci, 0, 0);
    g.localPosition = new U.Vector3(0, h - h * Math.cos(r) - topla * 0.44, -h * Math.sin(r));
  }
};
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  taklaGeri(this);
  eski(dt);
  taklaCiz(this);
  const s = this.session, no = s.Self?.Ek.y?.[1] ?? 0;
  if ((this.$yoldas?.no ?? 0) !== no) {
    yoldasSil(this.$yoldas);
    this.$yoldas = no ? yoldasKur(no, this.transform) : null;
  }
  const k = this.$yoldas, ben = this.Find(s.Latest.SelfId);
  if (!k || !ben) return;
  const p = ben.transform.position, i = ben.transform.forward;
  const hedef = { x: p.x - i.x * 0.9 + i.z * 1.15, z: p.z - i.z * 0.9 - i.x * 1.15 };
  k.poz ??= { ...hedef };
  let dx = hedef.x - k.poz.x, dz = hedef.z - k.poz.z, u = Math.hypot(dx, dz);
  if (u > 14) (k.poz = { ...hedef }), (u = 0);
  const istek = u > (k.hiz > 0.3 ? 0.25 : 1.2) ? Math.min(12, u * 3.2) : 0;
  k.hiz += (istek - k.hiz) * Math.min(1, dt * 8);
  if (u > 0.01) {
    const a = Math.min(u, k.hiz * dt);
    k.poz.x += (dx / u) * a;
    k.poz.z += (dz / u) * a;
  }
  const kosar = k.hiz > 0.5;
  const yon = kosar ? (Math.atan2(dx, dz) * 180) / Math.PI : ben.transform.eulerAngles.y;
  k.yaw += U.Mathf.DeltaAngle(k.yaw, yon) * (1 - Math.exp(-(kosar ? 9 : 2.5) * dt));
  const ucan = this.$benUcan;
  if (k.sakli !== (ucan ? !k.d.ucar : false)) k.v.gameObject.SetActive(!(k.sakli = ucan ? !k.d.ucar : false));
  const y = (ucan ? ucan.y : s.Data.Zone.Height(k.poz.x, k.poz.z)) + (k.d.ucar ? k.d.ucar + Math.sin(U.Time.time * 2.6) * 0.12 : 0);
  k.v.transform.position = new U.Vector3(k.poz.x, y, k.poz.z);
  const egim = !k.d.ucar ? 0 : k.d.model === "baykus" ? (kosar ? 42 : 20) : kosar ? 12 : 0; // baykuş öne yatarak uçar
  k.egim = (k.egim ?? egim) + (egim - (k.egim ?? egim)) * (1 - Math.exp(-6 * dt));
  k.v.transform.rotation = U.Quaternion.Euler(k.egim, k.yaw, 0);
  yoldasOyna(k, dt, kosar);
});
yontem(E.WorldRenderer, "End", function (eski) {
  yoldasSil(this.$yoldas);
  this.$yoldas = null;
  eski();
});
/* Giriş ekranında da kahramanın yanında otursun */
window.eldoria.girisSahne = (s, o) => {
  const no = s.kayit?.Ek.y?.[1] ?? 0;
  s.yoldas = no ? yoldasKur(no, o.transform) : null;
  if (s.yoldas) s.k.push(s.yoldas);
};
window.eldoria.girisKare = (s, o, dt, yer) => {
  const k = s.yoldas;
  if (!k) return;
  const p = yer(-0.72, 7.0, (k.d.ucar ?? 0) * 0.75 + (k.d.ucar ? Math.sin(U.Time.unscaledTime * 2.4) * 0.08 : 0));
  k.v.transform.position = p;
  k.v.transform.rotation = U.Quaternion.Euler(0, o.Data.Zone.Home(s.f).SpawnYaw + 180 + 14, 0);
  yoldasOyna(k, dt, false);
};

/* Çantada tılsıma ya da yumurtaya dokununca oradan da çağrılır */
yontem(E.Panels, "Bag", function (eski) {
  eski();
  const s = this.bagSlot >= 0 && this.equipSlot < 0 ? this.s.Self.Bag[this.bagSlot] : null;
  const no = s ? TILSIM.indexOf(s.Def.Id) : -1;
  if (no < 1 && s?.Def.Id !== YUMURTA) return;
  const var_ = no > 0 && (this.s.Self.Ek.y?.[0] ?? 0) & (1 << no);
  this.foot.Add(Btn(no < 1 ? "Kır" : var_ ? "Besle" : "Çağır", "btn primary", () => {
    this.bagSlot = -1;
    if (no < 1) this.s.Request("yum", 0, 1, "");
    else this.s.Request("tls", 0, no, "");
  }));
});

/* ---------- Olaylar ---------- */
const GUC_AD = ["can", "saldırı", "savunma"];
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  const h = this.hud, yer = () => U.Vector3.op_Addition(this.fx.Ground(V(o.X, o.Z)), U.Vector3.up);
  switch (o.T) {
    case "tak": {
      (this.$taklalar ??= new Map()).set(o.Src, { bas: U.Time.time, sure: 0.46 });
      const uzak = E.Vec2.Distance(V(o.X, o.Z), this.session.SelfPos);
      this.fx.Puff(this.fx.Ground(V(o.X, o.Z)), new U.Color(0.85, 0.78, 0.66, 0.5), 0.8, 1.9, 0.45, false);
      this.sound.Play("swing", 0.6, uzak, 0.75);
      return;
    }
    case "yok": {
      this.$yokRapor = JSON.parse(o.S);
      const g = oyun();
      if (!g.Panels.Open) {
        g.Panels.$yok = this.$yokRapor;
        g.Panels.Begin("yok");
      }
      return;
    }
    case "yum": {
      const d = YOLDASLAR[o.N];
      this.fx.Column(this.fx.Ground(V(o.X, o.Z)), new U.Color(1, 0.8, 0.4));
      h.Banner(d.ad, o.S === "tls" ? (o.Flag ? "Çağrına geldi! Artık yanında" : "Tılsımdan güç aldı") : o.Flag ? "Yumurtadan çıktı! Artık yanında" : "Zaten vardı, çok şey öğrendi", 3);
      this.sound.Play("levelup", 0.9, 0, 1.25);
      return;
    }
    case "tls":
      this.fx.Column(this.fx.Ground(V(o.X, o.Z)), new U.Color(0.75, 0.45, 1));
      h.Banner(this.session.Data.Item(TILSIM[o.N]).Name + " düştü!", "Al ve çantandan çağır", 3.2);
      this.sound.Play("levelup", 0.9, 0, 0.9);
      return;
    case "dft":
      h.Banner(o.S, `Defterde ${o.N}. kademe: ${GUC_AD[o.Flag]} gücün arttı`, 2.4);
      this.sound.Play("quest", 0.8, 0, 1.2);
      return;
    case "yrk": {
      const k = KURALLAR[o.N];
      h.$yarik = { bitis: U.Time.unscaledTime + 60, k };
      h.Banner("Bir yarık açıldı!", `${k.ad}: ${k.yazi}`, 2.8);
      this.fx.Column(this.fx.Ground(V(o.X, o.Z)), new U.Color(0.72, 0.35, 1));
      this.fx.Burst(V(o.X, o.Z), 5, new U.Color(0.72, 0.35, 1), false);
      this.sound.Play("horn", 0.6, 0, 1.5);
      return;
    }
    case "dev":
      h.Banner("Dünya Patronu indi", `${DEV[o.N][1]} meydanda. Buyruklar'dan katıl`, 3);
      this.sound.Play("growl", 1, 0, 0.6);
      return;
    case "blk": {
      const d = this.session.Data.Item(o.S);
      h.Toast(o.N ? `${d.Name}, ${(o.N / 10).toLocaleString("tr-TR")} kilo${o.Flag ? " · rekorun!" : ""}` : `Oltana ${d.Name} takıldı!`, true);
      this.sound.Play("loot", 0.8, 0, 1.1);
      return;
    }
  }
  eski(o);
});

/* ---------- Ekran: takla, olta, yarık, toplu menü ---------- */
yontem(E.Hud, "$ctor", function (eski, kok) {
  eski(kok);
  const takla = adli(Box("act potion takla", [Icon("takla", "act-icon"), Box("act-cd", [])]), "takla");
  E.Hud.Press(takla, () => this.$taklaAt());
  kok.Q("actions").Add(takla);
  const olta = adli(Btn("", "interact olta hidden", () => this.$oltaAt()), "olta");
  olta.Add(Icon("olta", "interact-icon"));
  olta.Add(Text("Olta at", "interact-text"));
  kok.Q("interact").el.after(olta.el);
  const yarik = adli(Btn("", "war sinama yarik hidden", () => (oyun().Session.Request("yrk", 0, 1, ""), (this.$yarik = null))), "yarik");
  yarik.Add(Icon("yarik", "sinama-ikon"));
  yarik.Add(adli(Text("", "sinama-yazi"), "yarik-yazi"));
  kok.Q("war").el.after(yarik.el);
  const menu = adli(Btn("", "menu-btn", () => this.MenuPressed?.("menu")), "btn-menu");
  menu.Add(Icon("izgara", "menu-icon"));
  const ayar = kok.Q("btn-settings");
  ayar.el.after(menu.el);
  for (const ad of ["btn-settings", "btn-lonca"]) kok.Q(ad)?.el.classList.add("menude");
  this.$y8 = { takla, cd: takla.el.querySelector(".act-cd"), olta, yarik, yazi: yarik.Q("yarik-yazi") };
  return this;
});
const PH = E.Hud.prototype;
PH.$taklaAt = function () {
  const o = oyun(), s = o.Session;
  const n = U.Time.unscaledTime;
  if (!s?.InWorld || s.Latest.Dead || n < (this.$tkS ?? 0)) return;
  o.tips.Did("takla");
  const y = s.moveDir.SqrLength > 0.01 ? s.moveDir.$c() : E.Vec2.FromYaw(s.SelfYaw);
  o.StopRoute();
  s.Request("tak", 0, 1, "");
  s.$takla = { yon: y, adim: 7 };
  this.$tkS = n + TAKLA.bekle;
};
yontem(E.Hud, "Refresh", function (eski, s, ...a) {
  eski(s, ...a);
  const { cd, olta, yarik, yazi, takla } = this.$y8, n = U.Time.unscaledTime;
  const kalan = Math.max(0, (this.$tkS ?? 0) - n);
  const y = Math.round((kalan / TAKLA.bekle) * 100);
  if (this.$tkY !== y) cd.style.height = (this.$tkY = y) + "%";
  const ben = s.Latest.Entities.a.find((x) => x.Id === s.Latest.SelfId);
  takla.EnableInClassList("locked", !!(ben && ben.Flags & 4096) && s.SelfPos.Z < 1000);
  const gol = !s.Latest.Dead && !window.eldoria.havada?.(s) && !this.$balik && !this.$sinama && golYakin(s.Data.Zone, s.SelfPos);
  Show(olta, !!gol && !oyun().interactKind);
  const r = this.$yarik, acik = !!r && n < r.bitis && !s.Latest.Dead && !this.$sinama;
  Show(yarik, acik);
  if (acik) yazi.text = `Yarığa gir · ${r.k.ad} · ${Math.ceil(r.bitis - n)} sn`;
  this.$balik?.kare(n, s);
});
yontem(E.Hud, "Begin", function (eski, s) {
  this.$balik?.kapat();
  this.$yarik = null;
  this.$tkS = 0;
  eski(s);
});

/* Balık oyunu: şamandıra batınca dokun, sonra ibreyi yeşilde durdur. */
PH.$oltaAt = function () {
  const o = oyun(), s = o.Session;
  if (this.$balik || !s) return;
  if (s.Latest.InCombat) return;
  o.StopRoute();
  const el = document.createElement("div");
  el.className = "balik-kutu";
  el.innerHTML = `<div class="balik-su"><i class="balik-samandira"></i><b class="balik-unlem">!</b></div><p class="balik-yazi"></p><div class="balik-cubuk"><i class="balik-hedef"></i><i class="balik-usta"></i><i class="balik-ibre"></i></div><div class="balik-alt"><button type="button" class="Button btn small">Oltayı topla</button></div>`;
  this.root.el.append(el);
  const q = (c) => el.querySelector("." + c), yazi = q("balik-yazi");
  const n0 = U.Time.unscaledTime;
  const k = { faz: "bekle", bas: n0, vur: n0 + 1.6 + Math.random() * 3.6, yer: s.SelfPos.$c() };
  const kur = () => {
    Object.assign(k, { faz: "bekle", bas: U.Time.unscaledTime, vur: U.Time.unscaledTime + 1.6 + Math.random() * 3.6 });
    yazi.textContent = "Şamandıra batınca dokun";
    el.dataset.faz = "bekle";
  };
  kur();
  k.kapat = () => {
    el.remove();
    this.$balik = null;
  };
  k.kare = (n, ses) => {
    if (E.Vec2.Distance(ses.SelfPos, k.yer) > 0.8 || ses.Latest.Dead || o.Panels.Open) return k.kapat();
    if (k.faz === "bekle" && n > k.vur) {
      k.faz = "vur";
      k.son = n + 1.15;
      el.dataset.faz = "vur";
      yazi.textContent = "Vurdu! Dokun!";
      o.sound?.Play("ice", 0.7, 0, 1.5);
      try {
        navigator.vibrate?.(40);
      } catch {}
    } else if (k.faz === "vur" && n > k.son) k.bitir("Kaçtı… Yeniden bekle", 0);
    else if (k.faz === "cek") {
      k.x = 0.5 + 0.5 * Math.sin((n - k.bas) * k.hiz);
      q("balik-ibre").style.left = (k.x * 100).toFixed(1) + "%";
      if (n - k.bas > 6) k.bitir("Misina gevşedi, kaçtı", 0);
    } else if (k.faz === "son" && n > k.son) kur();
  };
  k.bitir = (soz, sonuc) => {
    k.faz = "son";
    k.son = U.Time.unscaledTime + 1.5;
    el.dataset.faz = "son";
    yazi.textContent = soz;
    if (sonuc) s.Request("blk", 0, sonuc, "");
  };
  k.dokun = () => {
    const n = U.Time.unscaledTime;
    if (k.faz === "bekle") return k.bitir("Erken çektin, balık ürktü", 0);
    if (k.faz === "vur") {
      k.faz = "cek";
      k.bas = n;
      k.hiz = 2.6 + Math.random() * 1.6;
      k.hedef = 0.2 + Math.random() * 0.6;
      el.dataset.faz = "cek";
      yazi.textContent = "İbre yeşildeyken dokun, ortası usta işi";
      q("balik-hedef").style.left = (k.hedef - 0.14) * 100 + "%";
      q("balik-usta").style.left = (k.hedef - 0.045) * 100 + "%";
    } else if (k.faz === "cek") {
      const u = Math.abs((k.x ?? 0) - k.hedef);
      k.bitir(u < 0.045 ? "Usta işi!" : u < 0.14 ? "Tuttun!" : "Misina koptu, kaçtı", u < 0.045 ? 2 : u < 0.14 ? 1 : 0);
    }
  };
  el.addEventListener("pointerdown", (e) => {
    e.stopPropagation();
    if (!e.target.closest("button")) k.dokun();
  });
  el.querySelector("button").addEventListener("click", (e) => (e.stopPropagation(), k.kapat()));
  this.$balik = k;
};

/* ---------- Pencereler ---------- */
const sn = (n) => (n >= 3600 ? `${Math.floor(n / 3600)} sa ${Math.floor((n % 3600) / 60)} dk` : n >= 60 ? `${Math.ceil(n / 60)} dk` : `${n} sn`);
export const sureYaz = sn;
export const PENCERE = {
  menu() {
    const c = this.s.Self, o = oyun();
    this.title.text = "Menü";
    const izgara = Box("menu-izgara", []);
    const ekle = (ikon, ad, is, uyari) => {
      const b = Btn("", "menu-kare" + (uyari ? " uyari" : ""), is);
      b.Add(Icon(ikon, "menu-kare-ikon"));
      b.Add(Text(ad, "menu-kare-ad"));
      izgara.Add(b);
    };
    const git = (k) => () => this.Go(k);
    const menu = (k) => () => (this.Close(), o.Menu(k));
    ekle("pazar", "Pazar", git("pazar"));
    ekle("yoldas", "Yoldaşlar", git("yoldas"), c.CountOf(YUMURTA) > 0 || TILSIM.some((t, i) => t && c.CountOf(t) && !((c.Ek.y?.[0] ?? 0) & (1 << i))));
    ekle("pusula", "Rehber", git("rehber"));
    ekle("sohbet", "Sohbet", git("chat"));
    ekle("kupa", "Sıralama", git("siralama"));
    ekle("defter", "Defter", git("defter"));
    ekle("olta", "Balık", git("balik"));
    ekle("patron", "Etkinlikler", menu("etkinlik"));
    ekle("bag", "Çanta", git("bag"));
    ekle("person", "Karakter", git("char"));
    ekle("scroll", "Görevler", git("quest"));
    ekle("map", "Harita", git("map"));
    ekle("binek", "Binekler", git("binek"), [1, 2, 3, 4].some((i) => c.CountOf(["kuzgun_tuyu", "kartal_tuyu", "anka_tuyu", "ejder_pulu"][i - 1]) && !((c.Ek.n?.[0] ?? 1) & (1 << i))));
    ekle("guild", "Lonca", menu("lonca"));
    for (const [ikon, ad, is, uyari] of MENU_EK) ekle(ikon, ad, typeof is === "string" ? git(is) : () => (this.Close(), is(o)), !!uyari?.(c, this.s));
    ekle("gear", "Ayarlar", git("settings"));
    this.body.Add(izgara);
    const b = baskinZaman(), d = patronZaman();
    this.body.Add(Text("Saatler", "section"));
    for (const f of MENU_SAAT) f.call(this);
    this.Satir("patron", d.acik ? d.kim[1] + " meydanda!" : "Dünya Patronu", d.acik ? `${sn(d.kalan)} daha burada` : `${d.kim[1]} ${sn(d.kalan)} sonra iner`, d.acik && c.Level >= PATRON.seviye && c.Ek.u?.[0] !== d.no ? Btn("Katıl", "btn small primary", () => (this.s.Request("dev", 0, 1, ""), this.Close())) : Text("", "text"));
    this.Satir("shield", b.acik ? "Köy baskını sürüyor!" : "Köy baskını", b.acik ? `${sn(b.kalan)} daha açık` : `${sn(b.kalan)} sonra`, Text("", "text"));
  },
  yoldas() {
    const c = this.s.Self, y = c.Ek.y ?? [1, 0, 0, 0, 0, 0], n = c.CountOf(YUMURTA);
    this.title.text = "Yoldaşlar";
    this.note.text = n ? n + " yumurta" : "";
    this.body.Add(Text("Yoldaşlar tılsım olarak düşer. Seçtiğin yanında gezer, avlandıkça seviye atlar ve güç verir.", "text muted"));
    YOLDASLAR.forEach((d, i) => {
      if (!d) return;
      const var_ = y[0] & (1 << i), xp = y[1 + i], sv = yoldasSv(xp), guc = yoldasGuc(d, sv).toLocaleString("tr-TR");
      const yanda = y[1] === i;
      const tls = c.CountOf(TILSIM[i]), cagir = () => this.s.Request("tls", 0, i, "");
      const taban = 15 * (sv - 1) * sv, ust = 15 * sv * (sv + 1);
      const dugme = var_ ? Btn(yanda ? "Eve gönder" : "Yanına al", "btn small" + (yanda ? "" : " primary"), () => this.s.Request("yol", 0, i, "")) : tls ? Btn("Çağır", "btn small primary", cagir) : Text("Sende yok", "text muted");
      const satir = Box("item-row yoldas-satir" + (yanda ? " secili" : "") + (var_ ? "" : " yok"), [Icon(d.ikon, "yoldas-ikon"), Box("item-row-body", [Text(d.ad + (var_ ? ` · Sv ${sv}` : ""), "item-row-title"), Text(d.yazi(guc), "item-row-sub"), Text(var_ ? (sv >= 10 ? "En üst seviyede" : `Sonraki seviye ${xp - taban}/${ust - taban}`) : tls ? "Tılsımı çantanda!" : `${TILSIM_YER[i]} düşer · en geç ${NASIP - (avSayisi(this.s.Data, c, i) % NASIP)} avda`, "item-row-sub")]), var_ && tls && xp < 1500 ? Box("yoldas-dugme", [dugme, Btn(`Besle (${tls})`, "btn small", cagir)]) : dugme]);
      this.body.Add(satir);
    });
    this.body.Add(Text("Yoldaş Yumurtası da sende olmayan birini verir: Dünya Patronu, yarıklar, diyar patronları ve balık.", "text muted"));
    const b = Btn(n ? "Yumurtayı kır" : "Yumurtan yok", "btn primary", () => this.s.Request("yum", 0, 1, ""));
    b.SetEnabled(n > 0);
    this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
    this.foot.Add(b);
  },
  defter() {
    const c = this.s.Self, t = defterToplam(c).map((x) => x.toLocaleString("tr-TR", { maximumFractionDigits: 1 }));
    this.title.text = "Canavar Defteri";
    this.body.Add(Text(`Toplam: can +%${t[0]}, saldırı +%${t[1]}, savunma +%${t[2]}`, "text gold"));
    this.body.Add(Text("Her türün üç kademesi var. Her kademe kalıcı küçük bir güç bırakır.", "text muted"));
    DEFTER.forEach((id, i) => {
      const m = this.s.Data.Monster(id), n = c.Ek.d?.[i] ?? 0, k = kademe(i, n), e = esikler(i)[k];
      this.Satir(window.eldoria.canavarYuz?.(m) ?? (m.Boss ? "patron" : "fang"), `${m.Name}  ${"★".repeat(k)}${"☆".repeat(3 - k)}`, e ? `${n}/${e} · sıradaki: ${GUC_AD[i % 3]} +%${defterGuc(i).toLocaleString("tr-TR")}` : `Tamamlandı · ${GUC_AD[i % 3]} +%${(3 * defterGuc(i)).toLocaleString("tr-TR", { maximumFractionDigits: 2 })}`, Text("Sv " + m.Level, "text muted"));
    });
    this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
  },
  balik() {
    const c = this.s.Self, var_ = BALIKLAR.map((id) => c.CountOf(id)), toplam = var_.reduce((a, b) => a + b, 0), u = c.Ek.u ?? [0, 0, 0];
    this.title.text = "Balık";
    this.note.text = u[1] ? `${this.Num(u[1])} balık` : "";
    this.body.Add(Text("Göl kıyısında \"Olta at\"a dokun. Şamandıra batınca çek, ibreyi yeşilde durdur.", "text"));
    if (u[2]) this.body.Add(Text(`Rekorun: ${(u[2] / 10).toLocaleString("tr-TR")} kilo`, "text gold"));
    BALIKLAR.forEach((id, i) => this.Satir("balik", this.s.Data.Item(id).Name, this.s.Data.Item(id).Desc, Text(var_[i] + " tane", "text")));
    this.Satir("pismis", "Sıcak Güveç", "3 balıktan 1 güveç. Can ve öz yeniler, 10 dakika güç verir.", (() => {
      const b = Btn("Pişir", "btn small primary", () => this.s.Request("gvc", 0, 1, ""));
      b.SetEnabled(toplam >= 3);
      return b;
    })());
    this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
    this.foot.Add(
      Btn("Göle git", "btn primary", () => {
        const o = oyun(), p = this.s.SelfPos;
        const ev = this.s.Data.Zone.Home(this.s.Self.Faction.Index).Center;
        const g = goller(this.s.Data.Zone).filter((q) => Math.hypot(q.x - ev.X, q.z - ev.Z) < 75).sort((a, b) => Math.hypot(a.x - p.X, a.z - p.Z) - Math.hypot(b.x - p.X, b.z - p.Z))[0];
        this.Close();
        if (!g) return;
        const l = Math.hypot(ev.X - g.x, ev.Z - g.z), r = g.r + 1.6;
        o.WalkTo(V(g.x + ((ev.X - g.x) / l) * r, g.z + ((ev.Z - g.z) / l) * r), null);
      }),
    );
  },
  yok() {
    const r = this.$yok;
    this.title.text = "Sen yokken";
    if (!r) return void this.body.Add(Text("Henüz bir rapor yok.", "text"));
    this.body.Add(Icon("kum", "yok-ikon"));
    if (r.dk >= 10) {
      this.body.Add(Text(`${sn(r.dk * 60)} dinlendin${r.dk >= 480 ? " (en çok 8 saat sayılır)" : ""}. Kahramanın boş durmadı:`, "text"));
      this.Satir("scroll", `+${this.Num(r.xp)} deneyim`, "Dinlenirken öğrendiklerin", Text("", "text"));
      this.Satir("coin", `+${this.Num(r.altin)} altın`, "Küçük işlerden kazandın", Text("", "text"));
      if (r.yoldas) this.Satir("yoldas", `+${r.yoldas} yoldaş deneyimi`, "Yoldaşın yakınlarda oynadı", Text("", "text"));
    }
    for (const x of r.satis ?? []) this.Satir("pazar", `${x.kim} tezgâhından aldı`, x.ad, Text(`+${this.Num(x.altin)} altın`, "text gold"));
    this.foot.Add(Btn("Harika!", "btn primary", () => this.Close()));
  },
  rehber() {
    const c = this.s.Self, L = c.Level, veri = this.s.Data, o = oyun();
    this.title.text = "Rehber";
    this.note.text = "Sv " + L;
    this.body.Add(Text("Şimdi ne yapmalısın?", "section first"));
    const oneri = [];
    const daha = c.Bag.some((s) => s?.Def.IsEquipment && c.EquipProblem(s) == null && (!c.Equip[s.Def.Type] || c.Equip[s.Def.Type].Power < s.Power));
    if (daha) oneri.push(["bag", "Çantanda daha iyisi var", "En iyisini kuşan", "Kuşan", () => this.s.Request("eniyi", 0, 0, "")]);
    if (c.CountOf(YUMURTA)) oneri.push(["yumurta", "Yumurtan çatlamak üzere", "Kır ve yeni yoldaşınla tanış", "Aç", () => this.Go("yoldas")]);
    const tls = TILSIM.findIndex((t, i) => t && c.CountOf(t) && !((c.Ek.y?.[0] ?? 0) & (1 << i)));
    if (tls > 0) oneri.push([YOLDASLAR[tls].ikon, `${veri.Item(TILSIM[tls]).Name} sende`, `${YOLDASLAR[tls].ad} çağrılmayı bekliyor`, "Çağır", () => this.Go("yoldas")]);
    else if (!((c.Ek.y?.[0] ?? 0) & 30)) oneri.push(["tilki", "İlk yoldaşını düşür", "Domuz ve goblinlerden Tilki Tılsımı çıkar", "Bak", () => this.Go("yoldas")]);
    const guclen = c.Equip.find((s) => s?.Def.IsEquipment && s.Plus < 9 && c.CountOf(E.World.UpgradeMaterial(s.Def)) >= E.World.UpgradeMaterials(s) && c.Gold >= E.World.UpgradeCost(s) && c.CountOf(TOZ) >= Math.max(0, s.Plus - 4));
    if (guclen) oneri.push(["ors", `${guclen.Title} güçlenmeye hazır`, "Demirciye uğra, malzemen tamam", "Git", () => (this.Close(), o.WalkTo(veri.Zone.Npcs.a.find((n) => n.NpcId === "smith_" + c.Faction.Id).Pos, null))]);
    const d = patronZaman();
    if (d.acik && L >= PATRON.seviye && c.Ek.u?.[0] !== d.no) oneri.push(["patron", d.kim[1] + " meydanda", "Yumurta ve efsun taşı bırakabilir", "Katıl", () => (this.s.Request("dev", 0, 1, ""), this.Close())]);
    if (c.CountOf("health_potion") < 3) oneri.push(["potion_hp", "Can iksirin azaldı", "Pazarda toplu alırsan ucuz", "Pazar", () => this.Go("pazar")]);
    if (!oneri.length) oneri.push(["sword", "Her şey yolunda", "Görevine devam et ya da defterini doldur", "Defter", () => this.Go("defter")]);
    for (const [i, a, b, t, f] of oneri.slice(0, 4)) this.Satir(i, a, b, Btn(t, "btn small primary", f));

    this.body.Add(Text("Nerede avlanmalı?", "section"));
    const ben = this.s.SelfPos;
    const yerler = new Map();
    for (const g of veri.Zone.Spawns.a) {
      const m = veri.Monster(g.MonsterId);
      if (!m || m.Boss || m.Faction >= 0 || m.Level > L + 2 || m.Level < Math.min(L - 4, 12)) continue;
      const u = E.Vec2.Distance(g.Center, ben), e = yerler.get(m.Id);
      if (!e || u < e.u) yerler.set(m.Id, { m, g, u });
    }
    for (const { m, g, u } of [...yerler.values()].sort((a, b) => Math.abs(a.m.Level - L) - Math.abs(b.m.Level - L) || a.u - b.u).slice(0, 4))
      this.Satir(window.eldoria.canavarYuz?.(m) ?? "fang", `${m.Name} · Sv ${m.Level}`, window.eldoria.diyarAdi?.(g.Center) ?? `${Math.round(u)} adım ötede`, Btn("Git", "btn small", () => (this.Close(), o.WalkTo(g.Center, null))));

    this.body.Add(Text("Hangi eşya nereden düşer?", "section"));
    const ara = document.createElement("input");
    ara.type = "search";
    ara.placeholder = "Eşya adı yaz: ör. zırh, cevher";
    ara.className = "rehber-ara";
    ara.value = this.$ara ?? "";
    const sonuc = Box("rehber-sonuc", []);
    const kaynak = new Map();
    for (const m of veri.Monsters.a) for (const x of m.Drops?.a ?? m.Drops ?? []) (kaynak.get(x.Item ?? x.ItemId) ?? kaynak.set(x.Item ?? x.ItemId, []).get(x.Item ?? x.ItemId)).push(m);
    const goster = () => {
      const q = ara.value.trim().toLocaleLowerCase("tr");
      this.$ara = ara.value;
      sonuc.Clear();
      const esya = [...veri.Items.Values].filter((i) => (q ? i.Name.toLocaleLowerCase("tr").includes(q) || E.Panels.TypeName(i).includes(q) : i.Level >= L - 2 && i.Level <= L + 2 && i.IsEquipment && (!i.ClassId || i.ClassId === c.Class.Id))).slice(0, q ? 12 : 4);
      if (!esya.length) sonuc.Add(Text("Böyle bir eşya bulamadım.", "text muted"));
      for (const i of esya) {
        const l = [...new Set((kaynak.get(i.Id) ?? []).map((m) => m.Name))].slice(0, 4);
        const ek = { [YUMURTA]: "Dünya Patronu, yarık, balık", [EFSUN]: "Gök taşı, köy baskını, yarık", [TOZ]: "Kadim Sınama, buyruklar, patronlar", [GUVEC]: "Üç balıktan pişir, pazar" }[i.Id] ?? (BALIKLAR.includes(i.Id) ? "Göllerde balık tut" : i.Honor ? "Savaş Beyi'nden şerefle" : "");
        sonuc.Add(this.Row(i, i.Name + (i.IsEquipment ? " · Sv " + i.Level : ""), [l.join(", "), ek].filter(Boolean).join(" · ") || "Tüccar ve pazar", Text("", "text")));
      }
    };
    ara.addEventListener("input", goster);
    this.body.el.append(ara);
    this.body.Add(sonuc);
    goster();

    this.body.Add(Text("Püf noktaları", "section"));
    for (const t of ["Yerde kırmızı işaret görünce takla at; o anda hasar almazsın.", "Oyunu kapatınca kahramanın 8 saate kadar dinlenip deneyim toplar.", "Fazla eşyanı tüccara değil kendi tezgâhına koy; iki katından fazla eder.", "Defterdeki her kademe kalıcıdır, küçük yaratıkları da say."]) this.body.Add(Text("• " + t, "text"));
    this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
  },
};
yontem(E.Panels, "Rebuild", function (eski) {
  // Yazı yazılırken pencere yeniden kurulmasın
  if (this.kind === "rehber" && document.activeElement?.classList.contains("rehber-ara") && this.body.el.contains(document.activeElement)) return void (this.seen = this.s.SelfVersion);
  eski();
  PENCERE[this.kind]?.call(this);
});
yontem(E.GameRoot, "Menu", function (eski, ad) {
  if (!PENCERE[ad]) return eski(ad);
  if (!this.Session) return;
  const acik = this.Panels.Open && this.Panels.Kind === ad;
  this.Panels.Close();
  if (!acik) this.Panels.Begin(ad);
});
BOLUMLER.push(function (c) {
  const d = patronZaman(), L = c.Level;
  this.body.Add(Text("Dünya Patronu", "section"));
  const yendi = c.Ek.u?.[0] === d.no;
  const b = Btn(yendi && d.acik ? "Yendin" : "Katıl", "btn small" + (d.acik && !yendi ? " primary" : ""), () => (this.s.Request("dev", 0, 1, ""), this.Close()));
  b.SetEnabled(d.acik && !yendi && L >= PATRON.seviye);
  this.Satir("patron", d.kim[1], L < PATRON.seviye ? PATRON.seviye + ". seviyede açılır" : d.acik ? `${sn(d.kalan)} daha meydanda` : `${sn(d.kalan)} sonra iner`, b);
  this.body.Add(Text("Yarım saatte bir iner. Efsun Taşı, Kadim Toz, şeref ve şansın varsa Yoldaş Yumurtası bırakır.", "text muted"));
  this.body.Add(Text("Yarıklar", "section"));
  this.body.Add(Text("5. seviyeden sonra avlanırken aniden açılır. Üç kat, her seferinde başka bir kural. Üstte çıkan düğmeye 60 saniye içinde dokun.", "text"));
});
E.Tips.order.push("takla");
sar(E.Tips, "Ready", (eski, ad, s) => (ad === "takla" ? s.Self.Level >= 2 : eski(ad, s)));
sar(E.Tips, "Text", (eski, ad) => (ad === "takla" ? "Mavi ok düğmesiyle takla at, darbeden kaç" : eski(ad)));
yontem(E.GameRoot, "Keyboard", function (eski) {
  eski();
  const k = U.Keyboard.current;
  if (k && !this.Typing && k.spaceKey?.wasPressedThisFrame) this.Hud.$taklaAt();
});
