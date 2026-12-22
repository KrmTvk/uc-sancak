// ELDORIA 0.7.0: klasik MMORPG'lerin sevilen yanlarından esinlenen sistemler.
//   1. Gök taşı        gökten düşer, vurdukça yaratık çağırır, kırılınca ganimet verir
//   2. Efsun           eşyaya rastgele güçler eklenir ve yenilenir
//   3. Kadim Örs       +9'dan sonrası riskli basılır; silah +7, +9 ve +11'de başka renkte parlar
//   4. Köy baskını     saati gelince krallığa saldırılır
//   5. Kanatlar ve rütbeler (şerefle)
import { yontem, sar, V, olay, Box, Text, Btn, Icon, Show, KOMUT, ETKINLIK, BOLUMLER, TOZ, AYAR, adli, oyun, tam } from "./yenilikler.js";
import { malzeme } from "./insan.js";
const { U, E, R, assets } = window.eldoria;
const T = R.THREE;
const W = E.World.prototype;
const P = E.Panels.prototype;

const EFSUN = "efsun_tasi";
const GOK = "gok_tasi";
const ORS_TAVAN = 12;
const ORS_SANS = [0.6, 0.45, 0.3]; // +10, +11, +12
const KUTSA = { toz: 4, sans: 0.2 };
const EFSUN_SANS = [1, 0.9, 0.7, 0.5];
const TURLER = [
  { yazi: (n) => `Can +%${n}`, a: 2, b: 10 },
  { yazi: (n) => `Saldırı +%${n}`, a: 1, b: 6 },
  { yazi: (n) => `Savunma +%${n}`, a: 2, b: 9 },
  { yazi: (n) => `Kritik +%${n}`, a: 1, b: 4 },
  { yazi: (n) => `Yaratıklara karşı güç +%${n}`, a: 3, b: 12 },
  { yazi: (n) => `Krallık askerlerine karşı güç +%${n}`, a: 3, b: 12 },
  { yazi: (n) => `Verdiğin hasarın %${n}'i can olur`, a: 1, b: 4 },
  { yazi: (n) => `Deneyim +%${n}`, a: 2, b: 8 },
  { yazi: (n) => `Yaratıklardan altın +%${n}`, a: 4, b: 15 },
];
const KANATLAR = [
  null,
  { ad: "Kartal Kanadı", seref: 250, yazi: "Can +%3", g: { hp: 0.03 } },
  { ad: "Kor Kanadı", seref: 900, yazi: "Saldırı +%3, can +%2", g: { atk: 0.03, hp: 0.02 } },
  { ad: "Ejder Kanadı", seref: 2200, yazi: "Saldırı +%4, can +%4, kritik +%1", g: { atk: 0.04, hp: 0.04, crit: 0.01 } },
];
const RUTBELER = [[0, "Acemi"], [100, "Er"], [300, "Onbaşı"], [700, "Çavuş"], [1500, "Yüzbaşı"], [3000, "Binbaşı"], [6000, "Paşa"], [12000, "Kağan"]];
const rutbe = (h) => RUTBELER.reduce((s, [n], i) => (h >= n ? i : s), 0);

/* ---------- Veri ---------- */
const er = (id, name, model, o) => ({ id, name, model, level: 12, hp: 430, atk: 30, def: 11, xp: 150, gold: [0, 0], speed: 4.6, aggro: 14, leash: 40, behavior: "pack", range: 2.4, interval: 1.7, windup: 0.5, radius: 0.5, respawn: 600, scale: 1, boss: false, drops: [], ...o });
const onceki = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  onceki(metin);
  const ekle = (ad, l) => (metin["Data/" + ad] = JSON.stringify([...JSON.parse(metin["Data/" + ad]), ...l]));
  ekle("items", [{ id: EFSUN, name: "Efsun Taşı", type: "material", level: 5, rarity: "epic", price: 90, icon: "efsun", desc: "Kuşanılan eşyaya rastgele bir güç ekler ya da güçlerini yeniler. Gök taşlarından ve köy baskınından çıkar.", stack: 99 }]);
  ekle("monsters", [
    er(GOK, "Gök Taşı", GOK, { hp: 1000, atk: 0, def: 8, xp: 60, speed: 0, aggro: 0, behavior: "brute", radius: 1.0 }),
    er("baskin_er", "Baskıncı", "soldier", {}),
    er("baskin_okcu", "Baskıncı Okçu", "archer", { hp: 320, behavior: "ranged", range: 9, shot: "arrow" }),
    er("baskin_bey", "Baskın Beyi", "captain", { hp: 2300, atk: 40, def: 16, xp: 700, behavior: "boss", range: 3, interval: 2.3, windup: 0.95, radius: 0.8, scale: 1.2, boss: true, title: "Baskının başı" }),
  ]);
};

/* ---------- Kayıt ---------- */
const efsunOku = (s) =>
  String(s ?? "")
    .split("_")
    .map((x) => x.split(".").map(Number))
    .filter(([t, n]) => TURLER[t] && n >= TURLER[t].a && n <= TURLER[t].b)
    .slice(0, 4);
sar(E.Character, "StackJson", (eski, s) => {
  const j = eski(s);
  return s?.Ef?.length ? j.Set$String$String("f", s.Ef.map((e) => e.join(".")).join("_")) : j;
});
sar(E.Character, "StackFrom", (eski, veri, j) => {
  const s = eski(veri, j);
  if (s?.Def.IsEquipment) {
    s.Plus = tam(j.$get$String("p").Int(0), 0, ORS_TAVAN);
    const f = j.$get$String("f");
    if (!f.IsNull) s.Ef = efsunOku(f.Str(""));
  }
  return s;
});
sar(E.Character, "FromJson", (eski, veri, j) => {
  const c = eski(veri, j);
  const ham = j.$get$String("ek");
  if (!c || ham.IsNull) return c;
  try {
    const o = JSON.parse(ham.ToString());
    c.Ek.w = [tam(o.w?.[0], 0, 15) & 14, tam(o.w?.[1], 0, 3)];
    if (!(c.Ek.w[0] & (1 << c.Ek.w[1]))) c.Ek.w[1] = 0;
    c.Ek.h = Math.max(c.Honor, tam(o.h, 0, 1e7));
    c.Ek.b = tam(o.b, 0, 1e9);
  } catch {}
  return c;
});
const kanatli = (c) => KANATLAR[c.Ek.w?.[1] ?? 0];
yontem(E.Character, "ComputeStats", function (eski) {
  const s = eski();
  const t = TURLER.map(() => 0);
  for (const e of this.Equip) for (const [k, n] of e?.Ef ?? []) t[k] += n;
  this.$ef = t;
  const k = kanatli(this)?.g ?? {};
  s.Hp = Math.trunc(s.Hp * (1 + t[0] / 100 + (k.hp ?? 0)));
  s.Atk = Math.round(s.Atk * (1 + t[1] / 100 + (k.atk ?? 0)));
  s.Def = Math.round(s.Def * (1 + t[2] / 100));
  s.Crit += t[3] / 100 + (k.crit ?? 0);
  return s;
});
const guc = Object.getOwnPropertyDescriptor(E.ItemStack.prototype, "Power").get;
Object.defineProperty(E.ItemStack.prototype, "Power", {
  configurable: true,
  get() {
    return Math.trunc(guc.call(this) * (1 + (this.Ef ?? []).reduce((a, [k, n]) => a + (n / TURLER[k].b) * 0.05, 0)));
  },
});

/* ---------- Efsun ---------- */
const eskiYer = (p, k) => (k.S === "e" ? p.C.Equip[k.N] : p.C.Bag[k.N]);
/** Id 0: yeni güç ekle, 1: var olanları yenile. */
KOMUT.efs = function (p, k) {
  const s = eskiYer(p, k);
  if (!s?.Def.IsEquipment) return;
  const l = (s.Ef ??= []);
  if (k.Id === 1 ? !l.length : l.length >= 4) return;
  if (!p.C.RemoveItem(EFSUN, 1)) return this.Fail(p, "Efsun Taşın yok. Gök taşı kır ya da baskına katıl.");
  let oldu = true;
  if (k.Id === 1) s.Ef = this.EfsunAt(l.length);
  else if ((oldu = this.rng.Chance(EFSUN_SANS[l.length]))) l.push(this.EfsunAt(1, l.map((e) => e[0]))[0]);
  if (k.S === "e") p.RefreshStats();
  p.Touch();
  this.Emit(olay({ T: "efs", Flag: oldu ? 1 : 0, S: s.Title, OnlyFor: p.Id }));
};
W.EfsunAt = function (n, dolu = []) {
  const bos = TURLER.map((_, i) => i).filter((i) => !dolu.includes(i));
  return Array.from({ length: n }, () => {
    const t = bos.splice(this.rng.Int(0, bos.length - 1), 1)[0];
    return [t, this.rng.Int(TURLER[t].a, TURLER[t].b)];
  });
};
yontem(E.World, "DamageMonster", function (eski, p, m, n, i) {
  const t = p.C?.$ef;
  if (!t) return eski(p, m, n, i);
  const once = m.Hp;
  eski(p, m, Math.round(n * (1 + (m.Def.Faction >= 0 ? t[5] : t[4]) / 100)), i);
  if (!t[6] || p.Dead) return;
  p.$emme = (p.$emme ?? 0) + ((once - Math.max(0, m.Hp)) * t[6]) / 100;
  const esik = p.MaxHp * 0.025;
  if (p.$emme >= esik && p.Hp < p.MaxHp) {
    this.HealPlayer(p, Math.trunc(Math.min(p.$emme, p.MaxHp * 0.06)));
    p.$emme = 0;
  }
});
yontem(E.World, "GainXp", function (eski, p, n) {
  eski(p, n > 0 ? Math.round(n * (1 + (p.C.$ef?.[7] ?? 0) / 100)) : n);
});

/* ---------- Kadim Örs ---------- */
export const orsTutar = (s) => ({ altin: E.World.UpgradeCost(s), malzeme: E.World.UpgradeMaterial(s.Def), n: E.World.UpgradeMaterials(s), toz: s.Plus - 4 });
/** Id 1: kutsanmış. Başarısızlıkta eşya yanmaz, bir basamak iner. */
KOMUT.ors = function (p, k) {
  const s = eskiYer(p, k);
  if (!s?.Def.IsEquipment || s.Plus < AYAR.gucTavan || s.Plus >= ORS_TAVAN || this.NearNpc(p, "smith") == null) return;
  const g = orsTutar(s);
  const toz = g.toz + (k.Id ? KUTSA.toz : 0);
  if (p.C.Gold < g.altin || p.C.CountOf(g.malzeme) < g.n || p.C.CountOf(TOZ) < toz) return this.Fail(p, "Malzemen yetmiyor.");
  p.C.Gold -= g.altin;
  p.C.RemoveItem(g.malzeme, g.n);
  p.C.RemoveItem(TOZ, toz);
  const oldu = this.rng.Chance(ORS_SANS[s.Plus - AYAR.gucTavan] + (k.Id ? KUTSA.sans : 0));
  s.Plus += oldu ? 1 : -1;
  if (k.S === "e") p.RefreshStats();
  p.Touch();
  this.Emit(olay({ T: "ors", Flag: oldu ? 1 : 0, N: s.Plus, S: s.Title, OnlyFor: p.Id }));
  if (oldu) for (const q of this.players.Values) if (q !== p) this.Toast(q, `${p.C.Name}, ${s.Title} bastı!`, 1);
};

/* ---------- Gök taşı ---------- */
W.GokDusur = function () {
  const adaylar = [...this.players.Values].filter((p) => !p.Dead && p.C.Level >= 3);
  if (!adaylar.length) return;
  const p = adaylar[this.rng.Int(0, adaylar.length - 1)];
  const L = p.C.Level;
  const yerler = this.Zone.Spawns.a
    .map((g) => ({ g, d: this.Data.Monster(g.MonsterId), u: E.Vec2.Distance(g.Center, p.Pos) }))
    .filter(({ g, d, u }) => d && !d.Boss && d.Faction < 0 && g.Radius >= 2 && d.Level <= L + 2 && d.Level >= Math.min(L - 5, 12) && u > 16 && u < 170)
    .sort((a, b) => a.u - b.u)
    .slice(0, 5);
  if (!yerler.length) return;
  const { g, d: tur } = yerler[this.rng.Int(0, yerler.length - 1)];
  const sv = Math.max(tur.Level, Math.min(L, tur.Level + 3));
  const asil = this.Data.Monster(GOK);
  const d = Object.assign(Object.create(Object.getPrototypeOf(asil)), asil, { Level: sv, Hp: Math.round(120 + 175 * sv + 1.2 * sv * sv), Def: Math.round(4 + sv * 0.9), Xp: Math.round(Math.min(420, E.GameData.XpForNext(Math.min(sv, 19)) * 0.035)), Respawn: 1e9, Drops: [], GoldMin: 0, GoldMax: 0 });
  const yer = this.Zone.Resolve(E.Vec2.op_Addition(g.Center, E.Vec2.op_Multiply(E.Vec2.FromYaw(this.rng.Range(0, 360)), g.Radius * 0.5)), 1.1);
  const m = this.AddMonster(d, Object.assign(new E.SpawnGroup(), { MonsterId: GOK, Center: yer, Radius: 0.01, Count: 1 }));
  this.PlaceMonster(m);
  m.Pos = yer.$c();
  this.gok = { id: m.Id, m, yer: yer.$c(), sv, tur, bitis: this.Time + 420, dalga: 0, cagri: [] };
  this.Emit(olay({ T: "gok", S: "indi", X: yer.X, Z: yer.Z, N: sv, Global: true }));
};
W.GokAdim = function () {
  const g = this.gok;
  if (!g) {
    this.gokSonra ??= this.Time + 45;
    if (this.Time >= this.gokSonra && !this.sinama) {
      this.GokDusur();
      this.gokSonra = this.Time + (this.gok ? 200 + this.rng.Int(0, 120) : 20);
    }
    return;
  }
  const { m } = g;
  const bitti = m.Dead || this.Time > g.bitis;
  if (!bitti) {
    const esik = [0.78, 0.5, 0.24][g.dalga];
    if (esik && m.Hp / m.MaxHp < esik) this.GokCagir(g);
    if (this.Tick % 60 === 0) this.Emit(olay({ T: "gok", S: "var", X: g.yer.X, Z: g.yer.Z, N: g.sv, Global: true }));
    return;
  }
  if (!g.son) {
    g.son = this.Time + 4;
    this.gokSonra = this.Time + 200 + this.rng.Int(0, 120);
    this.Emit(olay({ T: "gok", S: m.Dead ? "kirildi" : "sondu", X: g.yer.X, Z: g.yer.Z, Global: true }));
  }
  if (this.Time > g.son && g.cagri.every((x) => x.Dead || this.Time > g.bitis)) {
    const sil = new Set([m, ...g.cagri]);
    this.monsters.RemoveAll((x) => sil.has(x) && (this.monsterById.Remove(x.Id), true));
    this.gok = null;
  }
};
W.GokCagir = function (g) {
  g.dalga++;
  let hedef = null;
  for (const p of this.players.Values) if (!p.Dead && E.Vec2.Distance(p.Pos, g.yer) < 24 && (!hedef || E.Vec2.Distance(p.Pos, g.yer) < E.Vec2.Distance(hedef.Pos, g.yer))) hedef = p;
  const n = g.dalga === 3 ? 4 : 3;
  for (let i = 0; i < n; i++) {
    const oran = g.sv / g.tur.Level;
    const d = Object.assign(Object.create(Object.getPrototypeOf(g.tur)), g.tur, { Level: g.sv, Hp: Math.round(g.tur.Hp * oran * 0.75), Atk: Math.round(g.tur.Atk * Math.sqrt(oran) * 0.85), Respawn: 1e9, Leash: 40 });
    const yer = E.Vec2.op_Addition(g.yer, E.Vec2.op_Multiply(E.Vec2.FromYaw((360 / n) * i + g.dalga * 50), 2.6));
    const m = this.AddMonster(d, Object.assign(new E.SpawnGroup(), { MonsterId: g.tur.Id, Center: yer, Radius: 0.3, Count: 1 }));
    this.PlaceMonster(m);
    g.cagri.push(m);
    if (hedef) this.Aggro(m, hedef.Id, 1, false);
    this.Emit(olay({ T: "smn", Src: m.Id, Dst: m.Id, X: m.Pos.X, Z: m.Pos.Z }));
  }
};
yontem(E.World, "StepMonster", function (eski, m) {
  if (m.Def.Id !== GOK) return eski(m);
  if (m.State === 6) return;
  this.StepStatuses(m);
  m.State = 0;
  m.Anim = 0;
  if (this.gok) m.Pos = this.gok.yer.$c();
});
yontem(E.World, "RollLoot", function (eski, p, m) {
  if (m.Def.Id !== GOK) {
    eski(p, m);
    const t = p.C.$ef?.[8];
    const son = this.loot.a[this.loot.Count - 1];
    if (t && son?.Owner === p.Id) son.Gold = Math.round(son.Gold * (1 + t / 100));
    return;
  }
  const L = p.C.Level;
  const esya = [[EFSUN, 1 + this.rng.Int(0, 1)], [TOZ, 1]];
  if (this.rng.Chance(0.3)) {
    const l = [...this.Data.Items.Values].filter((d) => d.IsEquipment && !d.Honor && d.Rarity.Index < 4 && (!d.ClassId || d.ClassId === p.C.Class.Id) && d.Level <= L && d.Level >= L - 6);
    if (l.length) esya.push([l[this.rng.Int(0, l.length - 1)].Id, 1, this.rng.Int(1, 4)]);
  }
  this.Odullendir(p, { altin: 25 + L * 11, xp: 0, esya });
  this.LoncaKazan?.(p, 10);
});

/* ---------- Köy baskını ---------- */
const BASKIN = { arasi: 900, acik: 360, seviye: 6 };
export const baskinZaman = () => {
  const s = Math.floor(Date.now() / 1000);
  const gecen = s % BASKIN.arasi;
  return { no: Math.floor(s / BASKIN.arasi) % 1e6, acik: gecen < BASKIN.acik, kalan: gecen < BASKIN.acik ? BASKIN.acik - gecen : BASKIN.arasi - gecen };
};
const CEPHE = [{ x: 0, z: -48, r: 13 }, { x: -41.57, z: 24, r: 13 }, { x: 41.57, z: 24, r: 13 }];
const KADRO = [["baskin_er", "baskin_er", "baskin_er"], ["baskin_er", "baskin_okcu", "baskin_er", "baskin_okcu"], ["baskin_bey", "baskin_er", "baskin_okcu", "baskin_er"]];
ETKINLIK.baskin = {
  no: 3,
  alan: CEPHE[0],
  yazi: {
    dalga: (n) => n + ". akın",
    basla: (n) => [n === 3 ? "Son akın" : n + ". akın", n === 3 ? "Baskının beyi geldi" : "Düşman cepheye dayandı"],
    gecti: (n) => [n === 3 ? "Köy kurtuldu!" : n + ". akın püskürtüldü", n === 3 ? "Baskın dağıldı" : "Yeniden toplanıyorlar"],
    son: (n, kazandi) => (kazandi ? ["Baskın püskürtüldü", "Krallığın sana borçlu"] : ["Baskın kaybedildi", "Bir dahaki baskında öcünü al"]),
  },
  kur(burada, s) {
    const L = Math.max(...burada.map((p) => p.C.Level));
    const kadro = KADRO[s.dalga - 1];
    const kalabalik = 1 + 0.4 * (burada.length - 1);
    s.taraf ??= (burada[0].Side + this.rng.Int(1, 2)) % 3;
    kadro.forEach((id, i) => {
      const asil = this.Data.Monster(id);
      this.EtkinlikDusmani(asil, { seviye: Math.max(4, L + s.dalga - 2), can: (asil.Boss ? 0.8 : 0.85) * kalabalik, hasar: 0.85, xp: 0.35, aci: -50 + i * (100 / (kadro.length - 1)), uzak: 8.5, ozel: { Faction: s.taraf } });
    });
    return s.dalga === 3;
  },
  gecti(burada, s) {
    const son = s.dalga === 3;
    for (const p of burada) {
      const L = p.C.Level;
      this.Dinlendir(p, 0.4, 0.6);
      if (son) p.C.Ek.b = baskinZaman().no;
      this.Odullendir(p, { altin: son ? 50 + L * 13 : 15 + L * 4, xp: Math.round(L < 20 ? E.GameData.XpForNext(L) * (son ? 0.06 : 0.02) : son ? 450 : 110), seref: son ? 45 : 8, esya: son ? [[EFSUN, 2], [TOZ, 1]] : [] });
    }
    return !son;
  },
};
KOMUT.bsk = function (p) {
  const z = baskinZaman();
  if (p.C.Level < BASKIN.seviye) return this.Fail(p, `Köy baskını ${BASKIN.seviye}. seviyede açılır.`);
  if (!z.acik) return this.Fail(p, "Şu an baskın yok.");
  if (p.C.Ek.b === z.no) return this.Fail(p, "Bu baskını savundun, sıradakini bekle.");
  if (!this.sinama) ETKINLIK.baskin.alan = CEPHE[p.Side];
  this.EtkinligeGir(p, "baskin");
};
yontem(E.World, "Step", function (eski) {
  eski();
  if (this.Tick % 5 === 0) this.GokAdim();
  if (this.Tick % 40) return;
  const z = baskinZaman();
  if (z.acik)
    for (const p of this.players.Values)
      if (p.$bsk !== z.no && p.C.Level >= BASKIN.seviye && !this.sinama) {
        p.$bsk = z.no;
        if (p.C.Ek.b !== z.no) this.Emit(olay({ T: "bsk", OnlyFor: p.Id }));
      }
});

/* ---------- Kanat ve rütbe ---------- */
KOMUT.knt = function (p, k) {
  const w = (p.C.Ek.w ??= [0, 0]);
  const d = KANATLAR[k.N];
  if (!d) return;
  if (w[0] & (1 << k.N)) w[1] = w[1] === k.N ? 0 : k.N;
  else {
    if (p.C.Honor < d.seref) return this.Fail(p, "Şerefin yetmiyor.");
    p.C.Ek.h = Math.max(p.C.Ek.h ?? 0, p.C.Honor);
    p.C.Honor -= d.seref;
    w[0] |= 1 << k.N;
    w[1] = k.N;
    this.Toast(p, d.ad + " artık senin!", 1);
  }
  p.RefreshStats();
  p.Touch();
};
yontem(E.World, "GainHonor", function (eski, p, n, y) {
  const e = p.C.Ek;
  const once = rutbe((e.h = Math.max(e.h ?? 0, p.C.Honor)));
  eski(p, n, y);
  e.h += Math.max(0, n);
  const yeni = rutbe(e.h);
  if (yeni > once) {
    this.Emit(olay({ T: "rut", N: yeni, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
    this.Ver(p, TOZ, 2);
  }
});

/* ---------- Bayraklar: silah ışıltısı (2 bit) ve kanat (2 bit) ---------- */
const ISIK = [8192, 16384];
const KNT = [128, 32768];
const oku = (f, [a, b]) => (f & a ? 1 : 0) | (f & b ? 2 : 0);
sar(E.World, "FlagsOf", (eski, a) => {
  let n = eski(a);
  if (!(a instanceof E.Player)) return n;
  const p = a.C.Equip[0]?.Plus ?? 0;
  const k = p >= 11 ? 3 : p >= 9 ? 2 : p >= 7 ? 1 : 0;
  const w = a.C.Ek.w?.[1] ?? 0;
  n &= ~(ISIK[0] | ISIK[1] | KNT[0] | KNT[1]);
  return n | (k & 1 ? ISIK[0] : 0) | (k & 2 ? ISIK[1] : 0) | (w & 1 ? KNT[0] : 0) | (w & 2 ? KNT[1] : 0);
});
const RENK = [null, new T.Color(0.12, 0.38, 1.0), new T.Color(1.0, 0.3, 0.05), new T.Color(0.85, 0.2, 1.1)];
const KOZ = [null, new U.Color(0.45, 0.7, 1), new U.Color(1, 0.55, 0.2), new U.Color(0.85, 0.45, 1)];
const SANCAK = ["fire", "ice", "shadow", "neutral"];

/** Kanat, karakterin göğüs kemiğine takılan ayrı bir modeldir. */
function kanatTak(v, no, sancak) {
  if (v.$kanat) {
    v.$kanat.kok.parent?.remove(v.$kanat.kok);
    v.$kanat = null;
  }
  const gogus = no && v.gameObject.$o.getObjectByName("chest");
  const model = assets.models["kanat" + no];
  if (!gogus || !model) return;
  const kok = model.scene.clone(true);
  kok.traverse((o) => {
    if (!o.isSkinnedMesh) return;
    o.bind(new T.Skeleton(o.skeleton.bones.map((b) => kok.getObjectByName(b.name)), o.skeleton.boneInverses), o.bindMatrix);
    o.material = malzeme("kanat" + no, sancak);
    o.castShadow = true;
    o.frustumCulled = false;
  });
  kok.position.set(0, -1.27, 0);
  gogus.add(kok);
  const kol = ["armL", "armR"].map((ad) => kok.getObjectByName(ad)).map((b) => [b, b.quaternion.clone()]);
  v.$kanat = { kok, kol, hiz: 0 };
}
const DIK = new T.Vector3(0, 1, 0);
const YAN = new T.Vector3(0, 0, 1);
const q1 = new T.Quaternion();
const q2 = new T.Quaternion();
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  eski(dt);
  const n = U.Time.time;
  for (const g of this.Views.a) {
    if (g.Snap.Kind !== 0) continue;
    const v = this.Find(g.Snap.Id);
    if (!v) continue;
    const isik = oku(g.Snap.Flags, ISIK);
    if (isik !== (v.$isik ?? 0)) {
      v.$isik = isik;
      v.GetComponentInChildren(U.Renderer).$isilti?.(RENK[isik]);
    }
    const no = oku(g.Snap.Flags, KNT);
    if (no !== (v.$knt ?? 0)) {
      v.$knt = no;
      kanatTak(v, no, SANCAK[g.Snap.Faction] ?? "neutral");
    }
    if (!v.$kanat) continue;
    const kos = v.moved > 1 && !v.$binekte;
    v.$kanat.hiz += ((kos ? 1 : 0) - v.$kanat.hiz) * Math.min(1, dt * 4);
    const h = v.$kanat.hiz;
    const a = Math.sin(n * (1.6 + h * 5.5)) * (0.1 + h * 0.2) + 0.12 - h * 0.1;
    v.$kanat.kol.forEach(([b, d], i) => {
      const s = i ? -1 : 1;
      q1.setFromAxisAngle(DIK, s * a);
      q2.setFromAxisAngle(YAN, s * a * 0.45);
      b.quaternion.copy(d).premultiply(q2).premultiply(q1);
    });
  }
});
yontem(E.WorldRenderer, "Park", function (eski, v) {
  if (!U.$dead(v)) {
    if (v.$isik) v.GetComponentInChildren(U.Renderer).$isilti?.(null);
    kanatTak(v, 0);
    v.$isik = v.$knt = 0;
  }
  eski(v);
});
yontem(E.WorldRenderer, "Aura", function (eski, v, f, dt) {
  eski(v, f, dt);
  const k = oku(f, ISIK);
  if (k < 2 || Math.random() > dt * (k === 3 ? 26 : 16)) return;
  const m = (v.$el2 ??= v.gameObject.$o.getObjectByName("propR"))?.matrixWorld.elements;
  if (!m) return;
  const s = (b) => (Math.random() - 0.5) * b;
  this.fx.Rise(new U.Vector3(-m[12] + s(0.6), m[13] + s(0.5) + 0.2, m[14] + s(0.6)), KOZ[k], 0.26, 0.8, 0.6);
});

/* ---------- Olaylar ---------- */
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  const h = this.hud;
  const yer = V(o.X, o.Z);
  const yakin = () => E.Vec2.Distance(yer, this.session.SelfPos);
  if (o.T === "gok") {
    if (o.S === "indi") {
      h.$gok = { yer, sv: o.N, an: U.Time.unscaledTime };
      h.Banner("Gök taşı düştü!", `Seviye ${o.N}. Yanına git ve kır`, 3);
      this.sound.Play("slam", 0.9, 0, 0.7);
      this.fx.Column(this.fx.Ground(yer), new U.Color(0.45, 0.75, 1));
      this.fx.Sparks(U.Vector3.op_Addition(this.fx.Ground(yer), U.Vector3.up), new U.Color(0.5, 0.8, 1), 30, 6);
    } else if (o.S === "var") h.$gok = { yer, sv: o.N, an: U.Time.unscaledTime };
    else {
      if (o.S === "kirildi") {
        this.fx.Column(this.fx.Ground(yer), new U.Color(0.45, 0.75, 1));
        this.fx.Sparks(U.Vector3.op_Addition(this.fx.Ground(yer), U.Vector3.up), new U.Color(0.55, 0.85, 1), 46, 7);
        this.sound.Play("slam", 1, yakin(), 1.2);
        if (yakin() < 30) h.Banner("Gök taşı kırıldı", "İçinden Efsun Taşı çıktı", 2.6);
      }
      h.$gok = null;
    }
  } else if (o.T === "ors") {
    const b = this.fx.Ground(this.session.SelfPos);
    this.fx.Column(b, o.Flag ? new U.Color(1, 0.8, 0.35) : new U.Color(0.5, 0.1, 0.05));
    this.sound.Play(o.Flag ? "levelup" : "die", 1, 0, o.Flag ? 1 : 0.8);
    oyun().Panels.OrsSonuc?.(!!o.Flag, o.N, o.S);
  } else if (o.T === "efs") {
    this.sound.Play(o.Flag ? "buff" : "hurt", 0.9, 0, 1.1);
    h.Toast(o.Flag ? "Efsun tuttu" : "Efsun tutmadı, taş söndü", !!o.Flag);
  } else if (o.T === "bsk") {
    h.Banner("Köy baskını!", "Buyruklar düğmesinden savunmaya koş", 4);
    this.sound.Play("horn", 1, 0, 0.85);
  } else if (o.T === "rut") {
    this.fx.Column(this.fx.Ground(yer), new U.Color(1, 0.8, 0.35));
    h.Banner(RUTBELER[o.N][1], "Rütben yükseldi, 2 Kadim Toz kazandın", 3);
    this.sound.Play("levelup", 1, 0, 0.95);
  } else eski(o);
});

/* ---------- Ekran ---------- */
yontem(E.Hud, "$ctor", function (eski, kok) {
  eski(kok);
  const b = adli(Btn("", "war gok hidden", () => {
    const o = oyun();
    if (this.$gok && o.Session?.InWorld) o.WalkTo(this.$gok.yer, 0);
  }), "gok");
  b.Add(Icon("gok_tasi", "sinama-ikon"));
  b.Add(adli(Text("", "sinama-yazi"), "gok-yazi"));
  kok.Q("sinama").el.after(b.el);
  this.$gokKutu = { b, yazi: b.Q("gok-yazi") };
  return this;
});
yontem(E.Hud, "Begin", function (eski, s) {
  this.$gok = null;
  eski(s);
});
yontem(E.Hud, "Refresh", function (eski, s, ...a) {
  eski(s, ...a);
  const g = this.$gok;
  const { b, yazi } = this.$gokKutu;
  const acik = !!g && U.Time.unscaledTime - g.an < 9 && !this.$sinama && !s.Latest.Dead;
  Show(b, acik);
  if (acik) {
    const u = Math.round(E.Vec2.Distance(g.yer, s.SelfPos));
    yazi.text = u < 9 ? `Gök taşı · Sv ${g.sv} · Kır!` : `Gök taşı · Sv ${g.sv} · ${u} m`;
  }
  const z = baskinZaman();
  if (z.acik && s.Self.Level >= BASKIN.seviye && s.Self.Ek.b !== z.no) this.$yeni.dugme.EnableInClassList("alert", true);
  else if (this.$bskAlarm) this.$surum = -1;
  this.$bskAlarm = z.acik;
});

/* ---------- Pencereler ---------- */
const dk = (n) => `${Math.floor(n / 60)}:${String(n % 60).padStart(2, "0")}`;
BOLUMLER.push(function (c) {
  const z = baskinZaman();
  this.body.Add(Text("Köy baskını", "section"));
  this.body.Add(Text("Her çeyrek saatte bir düşman krallık cepheye saldırır. Üç akını püskürt, Efsun Taşı ve şeref kazan.", "text"));
  if (c.Level < BASKIN.seviye) return void this.body.Add(Text(BASKIN.seviye + ". seviyede açılır.", "text gold"));
  const bitti = c.Ek.b === z.no;
  const b = Btn(z.acik && !bitti ? "Savunmaya koş" : "Bekle", "btn small" + (z.acik && !bitti ? " primary" : ""), () => {
    this.s.Request("bsk", 0, 1, "");
    this.Close();
  });
  b.SetEnabled(z.acik && !bitti);
  this.Satir("shield", z.acik ? (bitti ? "Bu baskını savundun" : "Baskın sürüyor!") : "Sıradaki baskın", z.acik && !bitti ? `Katılmak için ${dk(z.kalan)}` : `${dk(z.acik ? BASKIN.arasi - BASKIN.acik + z.kalan : z.kalan)} sonra`, b);
});
const efYaz = (kutu, s) => {
  for (const [t, n] of s.Ef ?? []) kutu.Add(Text("✦ " + TURLER[t].yazi(n), "text efsun"));
};
yontem(E.Panels, "Detail", function (eski, s, e) {
  const d = eski(s, e);
  efYaz(d, s);
  return d;
});
yontem(E.Panels, "Bag", function (eski) {
  eski();
  const c = this.s.Self;
  const kus = this.equipSlot >= 0;
  const i = kus ? this.equipSlot : this.bagSlot;
  const s = i < 0 ? null : kus ? c.Equip[i] : c.Bag[i];
  if (!s?.Def.IsEquipment) return;
  const b = Btn("Efsun", "btn", () => {
    this.$is = { i, kus };
    this.Go("efsun");
  });
  this.foot.el.insertBefore(b.el, this.foot.el.lastChild);
});
yontem(E.Panels, "Rebuild", function (eski) {
  eski();
  if (this.kind === "efsun") this.Efsun();
  if (this.kind === "ors") this.Ors();
});
P.$Is = function () {
  const { i, kus } = this.$is ?? {};
  return kus ? this.s.Self.Equip[i] : this.s.Self.Bag[i];
};
P.Efsun = function () {
  const s = this.$Is();
  const c = this.s.Self;
  this.title.text = "Efsun";
  const tas = c.CountOf(EFSUN);
  this.note.text = tas + " Efsun Taşı";
  this.foot.Add(Btn("Geri", "btn", () => this.Go("bag")));
  if (!s?.Def.IsEquipment) return;
  this.body.Add(this.Detail(s, s));
  const n = s.Ef?.length ?? 0;
  this.body.Add(Text(n < 4 ? `Yeni güç tutma şansı %${EFSUN_SANS[n] * 100}. Bir eşyada en çok dört güç olur.` : "Dört güç de dolu. Yenileyerek daha iyisini arayabilirsin.", "text muted"));
  this.body.Add(Text("Yenilemek bütün güçleri rastgele değiştirir. Her deneme bir Efsun Taşı ister. Taş, gök taşından ve köy baskınından çıkar.", "text muted"));
  const iste = (id) => this.s.Request("efs", id, this.$is.i, this.$is.kus ? "e" : "");
  const y = Btn("Yenile", "btn", () => iste(1));
  y.SetEnabled(tas > 0 && n > 0);
  const e = Btn("Güç ekle", "btn primary", () => iste(0));
  e.SetEnabled(tas > 0 && n < 4);
  this.foot.Add(y);
  this.foot.Add(e);
};
yontem(E.Panels, "Smith", function (eski) {
  eski();
  const c = this.s.Self;
  const l = [...c.Equip.map((s, i) => [s, i, true]), ...c.Bag.map((s, i) => [s, i, false])].filter(([s]) => s?.Def.IsEquipment && s.Plus >= AYAR.gucTavan);
  this.body.Add(Text("Kadim Örs", "section"));
  this.body.Add(Text("+9 olan eşya burada +12'ye kadar basılır. Tutmazsa eşya yanmaz, bir basamak iner. Silah +7'de mavi, +9'da kor, +11'de mor parlar.", "text muted"));
  for (const [s, i, kus] of l) {
    const son = s.Plus >= ORS_TAVAN;
    const b = Btn(son ? "En üst" : "Örse koy", "btn small" + (son ? "" : " primary"), () => {
      this.$is = { i, kus };
      this.$kutsa = false;
      this.$sonuc = null;
      this.Go("ors");
    });
    b.SetEnabled(!son);
    this.body.Add(this.Row(s.Def, s.Title + (kus ? " (kuşanılı)" : ""), son ? "Efsane oldu" : `+${s.Plus + 1} şansı %${Math.round(ORS_SANS[s.Plus - 9] * 100)}`, b));
  }
  if (!l.length) this.body.Add(Text("Örse koyacak +9 eşyan henüz yok.", "text"));
});
P.Ors = function () {
  const s = this.$Is();
  const c = this.s.Self;
  this.title.text = "Kadim Örs";
  this.note.text = this.Num(c.Gold) + " altın";
  const geri = Btn("Geri", "btn", () => this.Go("smith"));
  this.foot.Add(geri);
  if (!s?.Def.IsEquipment || s.Plus < AYAR.gucTavan - 1) return;
  const kutu = Box("ors", [Icon("ors", "ors-resim"), Icon(s.Def.Icon, "ors-esya")]);
  this.body.Add(kutu);
  this.body.Add(Text(s.Title, "ors-ad"));
  if (this.$sonuc) this.body.Add(Text(this.$sonuc.yazi, "ors-sonuc " + (this.$sonuc.oldu ? "up" : "down")));
  if (s.Plus >= ORS_TAVAN) return void this.body.Add(Text("Bu eşya artık bir efsane.", "text gold"));
  if (s.Plus < AYAR.gucTavan) return void this.body.Add(Text("+9'un altına indi. Demircide yeniden +9 yapabilirsin.", "text"));
  const g = orsTutar(s);
  const toz = g.toz + (this.$kutsa ? KUTSA.toz : 0);
  const sans = Math.round((ORS_SANS[s.Plus - 9] + (this.$kutsa ? KUTSA.sans : 0)) * 100);
  this.body.Add(E.Panels.Stat(`+${s.Plus + 1} şansı`, `%${sans}`, "up"));
  this.body.Add(E.Panels.Stat(this.s.Data.Item(g.malzeme).Name, `${c.CountOf(g.malzeme)}/${g.n}`, ""));
  this.body.Add(E.Panels.Stat("Kadim Toz", `${c.CountOf(TOZ)}/${toz}`, ""));
  this.body.Add(E.Panels.Stat("Altın", this.Num(g.altin), ""));
  this.body.Add(
    Btn(this.$kutsa ? "Kutsandı (+%20)" : `Kutsa: +%20 şans, ${KUTSA.toz} Kadim Toz`, "btn small" + (this.$kutsa ? " primary" : ""), () => {
      this.$kutsa = !this.$kutsa;
      this.Rebuild();
    }),
  );
  const bas = Btn("Bas!", "btn primary", () => {
    if (this.$dov) return;
    this.$dov = true;
    this.$sonuc = null;
    bas.SetEnabled(false);
    geri.SetEnabled(false);
    kutu.AddToClassList("dov");
    const { i, kus } = this.$is;
    const kutsa = this.$kutsa ? 1 : 0;
    [0, 420, 840].forEach((t, n) => setTimeout(() => oyun().sound.Play("anvil", 1, 0, 0.9 + n * 0.12), t + 180));
    setTimeout(() => {
      this.$dov = false;
      this.s?.Request("ors", kutsa, i, kus ? "e" : "");
    }, 1350);
  });
  bas.SetEnabled(!this.$dov && c.Gold >= g.altin && c.CountOf(g.malzeme) >= g.n && c.CountOf(TOZ) >= toz);
  this.foot.Add(bas);
};
P.OrsSonuc = function (oldu, n, ad) {
  this.$sonuc = { oldu, yazi: oldu ? `Tuttu! Artık ${ad}` : `Çatladı. ${ad} oldu` };
  if (this.kind === "ors") this.Rebuild();
};
yontem(E.Panels, "Specs", function (eski) {
  eski();
  const c = this.s.Self;
  const h = Math.max(c.Ek.h ?? 0, c.Honor);
  const r = rutbe(h);
  this.body.Add(Text("Rütbe ve kanatlar", "section"));
  this.body.Add(E.Panels.Stat("Rütben", RUTBELER[r][1], "up"));
  if (RUTBELER[r + 1]) this.body.Add(E.Panels.Stat(RUTBELER[r + 1][1] + " için", `${this.Num(h)}/${this.Num(RUTBELER[r + 1][0])} şeref`, ""));
  this.body.Add(Text(`Şeref; krallık askerlerinden, taş almaktan, baskından ve lonca savaşından gelir. Harcanabilir şerefin: ${this.Num(c.Honor)}`, "text muted"));
  const w = c.Ek.w ?? [0, 0];
  KANATLAR.forEach((k, i) => {
    if (!k) return;
    const var_ = w[0] & (1 << i);
    const b = Btn(var_ ? (w[1] === i ? "Çıkar" : "Tak") : `${this.Num(k.seref)} şeref`, "btn small" + (var_ && w[1] !== i ? " primary" : ""), () => this.s.Request("knt", 0, i, ""));
    b.SetEnabled(!!var_ || c.Honor >= k.seref);
    this.Satir("kanat" + i, k.ad, k.yazi, b);
  });
});
