// ELDORIA 1.0.0 uçan binekler: Gece Kuzgunu, Rüzgâr Kartalı, Kor Anka ve Sancak Ejderi.
//   Havadayken ağaçların, surların üstünden geçilir; kimse dokunamaz, sen de vuramazsın. İnince yere en yakın yürünebilir yere konulur.
//   Her biri belli diyarlarda düşer; günde bir kez, birini denemek için kısa bir uçuş hakkı vardır.
import { yontem, sar, V, olay, Box, Text, Btn, Icon, KOMUT, ETKINLIK, AYAR, oyun, tam, otur, kalk } from "./yenilikler.js";
import { PENCERE, DEFTER, simdi } from "./yasam.js";
import { diyar } from "./diyar.js";
import { kadro, hal } from "./oyuncular.js";
import { modelAdi } from "./kadin.js";
const { U, E, assets } = window.eldoria;
const W = E.World.prototype;
const BINEK = 4096;
const DENEME = 75; // saniye
const H = 11; // yerden yükseklik

/* omuz: kanadın gövdeye bağlandığı yer; bilek: dış kanadın iç kanada bağlandığı yer; sele: binicinin yeri */
const KUS = { omuz: [0.36, 0.62, 0.3], bilek: [1.42, 0.02, 0.12], sele: [0.0, -0.14], cirp: 7.2, ic: 30, dis: 30 };
export const BINEKLER = [
  { ad: "Boz Kurt", ikon: "wolf", hiz: AYAR.binekHiz, yazi: "Koşar" },
  { ad: "Gece Kuzgunu", ikon: "kuzgun", model: "kuzgun", esya: "kuzgun_tuyu", hiz: 1.8, olcek: 0.95, ...KUS, yer: "Altın Bozkır", tur: ["bz_"], garanti: 120, dev: 0.2 },
  { ad: "Rüzgâr Kartalı", ikon: "kartal", model: "kartal", esya: "kartal_tuyu", hiz: 2, olcek: 1, ...KUS, yer: "Zümrüt Bataklık", tur: ["bt_"], garanti: 180, dev: 0.18 },
  { ad: "Kor Anka", ikon: "anka", model: "anka", esya: "anka_tuyu", hiz: 2.2, olcek: 1.05, ...KUS, yer: "Kızıl Çöl ve Kor Derinlik", tur: ["cl_", "kr_"], garanti: 250, dev: 0.16 },
  { ad: "Sancak Ejderi", ikon: "ejder", model: "ejder_binek", esya: "ejder_pulu", hiz: 2.4, olcek: 0.86, omuz: [0.42, 0.78, 0.55], bilek: [1.7, 0.26, 0.34], sele: [0.02, -0.1], sirt: 0.98, cirp: 4.6, ic: 30, dis: 26, yer: "Göksel Harabeler", tur: ["gk_"], garanti: 300, dev: 0.15 },
];
const SANS = 0.006;
const turu = (id) => BINEKLER.findIndex((b) => b.tur?.some((t) => id.startsWith(t)));

/* ---------- Veri: tüyler ve pullar ---------- */
const onceki = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  onceki(metin);
  const oku = (ad) => JSON.parse(metin["Data/" + ad]), yaz = (ad, x) => (metin["Data/" + ad] = JSON.stringify(x));
  const ESYA = [["Kuzgun Tüyü", 6, "epic", 2600], ["Kartal Tüyü", 10, "epic", 3600], ["Anka Tüyü", 14, "legendary", 5200], ["Ejder Pulu", 18, "ancient", 8000]];
  yaz("items", [...oku("items"), ...ESYA.map(([name, level, rarity, price], i) => ({ id: BINEKLER[i + 1].esya, name, type: "material", level, rarity, price, icon: BINEKLER[i + 1].ikon, desc: `${BINEKLER[i + 1].ad} bununla çağrılır. ${BINEKLER[i + 1].yer} yaratıklarından düşer.`, stack: 9 }))]);
  yaz("monsters", oku("monsters").map((m) => {
    const no = turu(m.id);
    return no < 1 ? m : { ...m, drops: [...(m.drops ?? []), { item: BINEKLER[no].esya, chance: m.boss ? BINEKLER[no].dev : SANS, min: 1, max: 1 }] };
  }));
};

/* ---------- Kayıt: Ek.n = [sahip olunanlar, seçili, deneme günü] ---------- */
const bos = () => [1, 0, 0];
const gunNo = () => Math.floor((simdi() - new Date().getTimezoneOffset() * 60) / 86400);
sar(E.Character, "FromJson", (eski, veri, j) => {
  const c = eski(veri, j);
  const ham = j.$get$String("ek");
  if (!c || ham.IsNull) return c;
  try {
    const n = JSON.parse(ham.ToString()).n;
    if (Array.isArray(n)) {
      c.Ek.n = [tam(n[0], 0, 31) | 1, tam(n[1], 0, 4), tam(n[2], 0, 1e6)];
      if (!(c.Ek.n[0] & (1 << c.Ek.n[1]))) c.Ek.n[1] = 0;
    }
  } catch {}
  return c;
});
yontem(E.World, "AddPlayer", function (eski, c) {
  c.Ek.n ??= bos();
  return eski(c);
});
const secili = (c) => c.Ek.n?.[1] ?? 0;

/* ---------- Uçuş kuralları ---------- */
const UC = { on: false };
/** Gök Avı'nın geçtiği yer (gokavi.js): zemini olmayan gök. */
export const GOK = { x: 0, z: 1200, r: 31 };
export const gokte = (p) => Math.hypot(p.X - GOK.x, p.Z - GOK.z) < 120;
const kaleler = (zone) =>
  (zone.$kale ??= zone.Props.a.filter((q) => /^castle_/.test(q.Model)).flatMap((q) => zone.colliders.a.filter((c) => Math.hypot(c.X - q.X, c.Z - q.Z) < 9 && c.Bound > 8)));
sar(E.World, "MoveStep", (eski, zone, yer, yon, hiz, dt, r) => {
  if (!UC.on || gokte(yer)) return eski(zone, yer, yon, hiz, dt, r);
  const n = Math.max(1, Math.hypot(yon.X, yon.Z)), kap = { v: V(yer.X + (yon.X / n) * hiz * dt, yer.Z + (yon.Z / n) * hiz * dt) };
  const d = diyar(yer);
  if (!d) for (const c of kaleler(zone)) E.Zone.Push(c, kap, 2.6);
  const [mx, mz, R] = d ? [d.x, d.z, 74] : [0, 0, zone.Bound - 4];
  const x = kap.v.X - mx, z = kap.v.Z - mz, u = Math.hypot(x, z);
  return u > R ? V(mx + (x * R) / u, mz + (z * R) / u) : kap.v;
});
/* Yürüyerek ulaşılabilen kareler: iniş yeri hep bunlardan seçilir */
const erisim = (zone) => {
  if (zone.$erisim) return zone.$erisim;
  const f = oyun()?.pathTask?.Result;
  if (!f?.blocked) return null;
  const n = f.size, g = new Uint8Array(n * n), s = [];
  for (const i of [0, 1, 2]) {
    const k = f.NearestFree(zone.Home(i).Spawn);
    if (k >= 0 && !g[k]) (g[k] = 1), s.push(k);
  }
  while (s.length) {
    const k = s.pop(), x = k % n, y = (k - x) / n;
    for (const [a, b] of [[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]]) {
      const q = b * n + a;
      if (a >= 0 && b >= 0 && a < n && b < n && !g[q] && !f.blocked[q]) (g[q] = 1), s.push(q);
    }
  }
  return (zone.$erisim = (p) => !!g[f.Clamp(p.Z) * n + f.Clamp(p.X)]);
};
W.Kondur = function (p) {
  const z = this.Zone, d = diyar(p.Pos), er = d ? null : erisim(z);
  const uygun = (q) => !z.Blocked(q, 0.42) && (!er || er(q)) && diyar(q) === d;
  let y = z.Resolve(p.Pos, 0.42);
  if (!uygun(y)) {
    let en = null;
    for (let r = 1.5; r < 60 && !en; r += r < 12 ? 1.5 : 4)
      for (let i = 0; i < 20 && !en; i++) {
        const q = V(p.Pos.X + Math.sin((i / 20) * 6.2832) * r, p.Pos.Z + Math.cos((i / 20) * 6.2832) * r);
        if (uygun(q)) en = q;
      }
    y = en ?? (d ? y : z.Home(p.Side).Spawn.$c());
  }
  p.Pos = y;
};
const ucuyor = (p) => !!p.Binek && p.$bt > 0 && !p.Dead && !p.$gok;
const kurtBin = KOMUT.bin;
/** N 1: bin ya da in, 2: uzun yolda kendiliğinden, 11-14: günün deneme uçuşu. */
KOMUT.bin = function (p, k) {
  const kendi = k.N === 2;
  if (p.$gok) return;
  if (p.Binek) return void (kendi || (p.Binek = false));
  const dene = k.N >= 11 && k.N <= 14 ? k.N - 10 : 0, no = dene || secili(p.C);
  p.$bt = 0;
  p.$bson = 0;
  if (!no) return kurtBin.call(this, p, k);
  if (dene && p.C.Ek.n[2] === gunNo()) return this.Fail(p, "Bugünkü deneme uçuşunu yaptın, yarın yine gel.");
  if (this.Time < p.CombatUntil) return kendi || this.Fail(p, "Savaşırken havalanamazsın.");
  if (p.Stunned) return;
  if (this.sinama && Object.values(ETKINLIK).some((e) => e.alan && Math.hypot(p.Pos.X - e.alan.x, p.Pos.Z - e.alan.z) < e.alan.r + 2)) return kendi || this.Fail(p, "Bu meydanda uçamazsın.");
  p.AutoHunt = false;
  E.World.ClearIntent(p);
  p.Binek = true;
  p.$bt = no;
  if (dene) {
    p.C.Ek.n[2] = gunNo();
    p.$bson = this.Time + DENEME;
    p.Touch();
    this.Toast(p, `${DENEME} saniyelik deneme uçuşu başladı`, 1);
  }
  this.Emit(olay({ T: "bnk", Src: p.Id, N: no, X: p.Pos.X, Z: p.Pos.Z }));
};
/** N 0-4: bineği seç. */
KOMUT.bns = function (p, k) {
  if (p.$gok) return;
  const n = p.C.Ek.n;
  if (!BINEKLER[k.N] || !(n[0] & (1 << k.N))) return;
  n[1] = k.N;
  p.Binek = false;
  p.Touch();
};
/** N 1-4: tüyle ya da pulla çağır. */
KOMUT.bnc = function (p, k) {
  if (p.$gok) return;
  const n = p.C.Ek.n, b = BINEKLER[k.N];
  if (!b?.esya) return;
  if (n[0] & (1 << k.N)) return this.Fail(p, `${b.ad} zaten senin. Fazlasını tezgâhında satabilirsin.`);
  if (!p.C.RemoveItem(b.esya, 1)) return this.Fail(p, `Önce düşürmelisin: ${b.yer}.`);
  n[0] |= 1 << k.N;
  n[1] = k.N;
  p.Binek = false;
  p.Touch();
  this.Emit(olay({ T: "bng", N: k.N, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
};
sar(E.RoomHost, "Must", (eski, t) => eski(t) || t === "bng");
yontem(E.World, "StepPlayer", function (eski, p) {
  if (ucuyor(p)) {
    p.SafeUntil = Math.max(p.SafeUntil, this.Time + 0.3);
    if (p.$bson && this.Time > p.$bson) {
      p.Binek = false;
      this.Toast(p, "Deneme uçuşu bitti. Beğendiysen düşür, senin olsun!", 0);
    }
  }
  const once = ucuyor(p);
  p.$bhiz = once ? BINEKLER[p.$bt].hiz : 0;
  UC.on = once;
  try {
    eski(p);
  } finally {
    UC.on = false;
  }
  const simdiki = ucuyor(p);
  if (p.$ucuk && !simdiki) this.Kondur(p);
  p.$ucuk = simdiki;
});
yontem(E.World, "Isinla", function (eski, p, ...a) {
  p.$ucuk = false;
  eski(p, ...a);
});
/* Havadan ganimet toplanmaz, sancak taşı alınmaz */
yontem(E.World, "PickUpNearby", (eski, p) => ucuyor(p) || eski(p));
yontem(E.World, "StepStone", function (eski, i, tas) {
  const hava = [...this.players.Values].filter(ucuyor), yer = hava.map((p) => p.Pos);
  for (const p of hava) p.Pos = V(9999, 9999);
  eski(i, tas);
  hava.forEach((p, k) => (p.Pos = yer[k]));
});
/* Belli sayıda avda hâlâ düşmediyse kesin düşer */
export const binekAvi = (c, no) => DEFTER.reduce((t, id, i) => t + (turu(id) === no ? c.Ek.d?.[i] ?? 0 : 0), 0);
yontem(E.World, "RollLoot", function (eski, p, m) {
  eski(p, m);
  const no = m.Sinama ? 0 : turu(m.Def.Id), c = p.C;
  if (no < 1) return;
  const b = BINEKLER[no], son = this.loot.a[this.loot.Count - 1];
  if (son?.Owner !== p.Id) return;
  let dustu = son.Items.a.some((s) => s.Def.Id === b.esya);
  if (!dustu && !(c.Ek.n[0] & (1 << no)) && !c.CountOf(b.esya) && binekAvi(c, no) % b.garanti === 0) {
    son.Items.Add(new E.ItemStack().$ctor(this.Data.Item(b.esya), 1, 0));
    dustu = true;
  }
  if (dustu) this.Emit(olay({ T: "bnd", N: no, X: son.Pos.X, Z: son.Pos.Z, OnlyFor: p.Id }));
});

/* ---------- Kim neye biniyor? Seviyenin boş iki biti taşır; dördüncü tür "binek" işareti olmadan gelir ---------- */
yontem(E.World, "BuildSnapshot", function (eski, p) {
  const s = eski(p);
  for (const e of s.Entities.a) {
    if (e.Kind !== 0 || !(e.Flags & BINEK)) continue;
    const no = this.FindPlayer(e.Id)?.$bt ?? 0;
    if (no === 4) (e.Flags &= ~BINEK), (e.Level |= 32);
    else e.Level |= no << 5;
  }
  return s;
});
yontem(E.GameSession, "Receive", function (eski, s) {
  const l = (this.$binekler ??= new Map());
  for (const e of s.Entities.a) {
    if (e.Kind !== 0) continue;
    let no = (e.Level >> 5) & 3;
    e.Level &= ~96;
    if (no && !(e.Flags & BINEK)) (no = 4), (e.Flags |= BINEK);
    if (no) l.set(e.Id, no);
    else l.delete(e.Id);
    if (e.Id === s.SelfId) this.$ucuyorum = no > 0;
  }
  UC.on = !!this.$ucuyorum;
  try {
    eski(s);
  } finally {
    UC.on = false;
  }
});
yontem(E.GameSession, "InputStep", function (eski) {
  UC.on = !!this.$ucuyorum;
  try {
    eski();
  } finally {
    UC.on = false;
  }
});
export const havada = (s) => !!s?.$ucuyorum;
window.eldoria.havada = havada;

/* ---------- Görünüm ---------- */
export const ucanKur = (no, ust, f, olcek) => {
  const d = olcek ? { ...BINEKLER[no], olcek } : BINEKLER[no], kok = new U.GameObject("binek");
  kok.transform.SetParent(ust, false);
  const g = assets.spawn(d.model, kok);
  g.transform.localScale = new U.Vector3(d.olcek, d.olcek, d.olcek);
  const k = { no, d, kok, g, ic: [], dis: [], faz: Math.random() * 6, y: 0, yaw: 0, roll: 0, egim: 0, hiz: 0, tut: 0 };
  for (const s of [1, -1]) {
    const a = assets.spawn(d.model + "_ic", g);
    a.transform.localPosition = new U.Vector3(s * d.omuz[0], d.omuz[1], d.omuz[2]);
    // motorun x ekseni modelinkine göre aynalıdır: kanat gövdeden dışarı uzansın
    a.transform.localScale = new U.Vector3(-s, 1, 1);
    const b = assets.spawn(d.model + "_dis", a);
    b.transform.localPosition = new U.Vector3(-d.bilek[0], d.bilek[1], d.bilek[2]);
    k.ic.push([a, s]);
    k.dis.push(b);
  }
  E.Art.Paint(kok.GetComponentsInChildren(U.Renderer), f);
  return k;
};
export const ucanSil = (k) => k && U.Object.Destroy(k.kok);
/** h: {x, y, z, yaw, hiz, dik}; kanatlar çırpar ya da süzülür, dönüşte yana yatar. */
export const ucanOyna = (k, h, dt) => {
  const { d } = k, n = U.Time.time;
  k.hiz += (h.hiz - k.hiz) * Math.min(1, dt * 5);
  const don = U.Mathf.DeltaAngle(k.yaw, h.yaw);
  k.yaw += don * (1 - Math.exp(-6 * dt));
  k.roll += (U.Mathf.Clamp(-don * 0.9, -32, 32) - k.roll) * (1 - Math.exp(-4 * dt));
  const cikis = U.Mathf.Clamp(h.dik ?? 0, -6, 6);
  k.egim += (-cikis * 4.5 + Math.min(6, k.hiz * 0.45) - k.egim) * (1 - Math.exp(-4 * dt));
  const hizli = Math.min(1, k.hiz / 5), suz = hizli * U.Mathf.Clamp(Math.sin(n * 0.85 + k.no) * 1.8, 0, 0.88) * (cikis > 1 ? 0 : 1);
  k.guc = (k.guc ?? 1) + (1 - suz - (k.guc ?? 1)) * Math.min(1, dt * 3);
  const once = Math.floor((k.faz + 1.6) / 6.2832);
  k.faz += dt * d.cirp * (0.72 + 0.4 * Math.max(0, cikis) / 6 + 0.16 * hizli);
  k.vurdu = Math.floor((k.faz + 1.6) / 6.2832) !== once && k.guc > 0.4;
  const a = 9 + Math.sin(k.faz) * d.ic * k.guc, b = Math.sin(k.faz - 1.05) * d.dis * k.guc - 4 - 5 * (1 - k.guc);
  for (const [g, s] of k.ic) g.transform.localRotation = U.Quaternion.Euler(0, 0, s * a);
  for (const g of k.dis) g.transform.localRotation = U.Quaternion.Euler(0, 0, -b);
  k.salla = -Math.sin(k.faz - 0.5) * 0.13 * k.guc;
  k.kok.transform.position = new U.Vector3(h.x, h.y + k.salla, h.z);
  k.kok.transform.rotation = k.don = U.Quaternion.Euler(k.egim, k.yaw, k.roll + (k.tk > 0 ? 360 * ((k.tk -= dt), Math.max(0, k.tk) / 0.5) : 0));
};
/** Biniciyi seleye oturtur. */
export const bindir = (v, k) => {
  const { d } = k, y = ((d.sirt ?? 0.78) - 0.8) * d.olcek + d.sele[0], z = d.sele[1] * d.olcek;
  const o = U.Quaternion.op_Multiply(k.don, new U.Vector3(0, y, z)), p = k.kok.transform.position;
  v.transform.position = new U.Vector3(p.x + o.x, p.y + o.y, p.z + o.z);
  v.transform.rotation = k.don;
  otur(v);
};
/* Yüksek yapılar: üstlerinden geçerken yükselinir */
const tepeler = (zone) =>
  (zone.$tepe ??= zone.Props.a.flatMap((q) => {
    const b = assets.models[q.Model]?.box;
    if (!b || /castle|mountain|peak|spire|volcano|bulut|ucan_ada/.test(q.Model)) return [];
    const h = b.max.y * q.Scale;
    return h < 10.4 ? [] : [{ x: q.X, z: q.Z, r: (Math.max(b.max.x - b.min.x, b.max.z - b.min.z) * q.Scale) / 2 + 3, y: zone.Height(q.X, q.Z) + h + 2 }];
  }));
export const ucusY = (zone, x, z) => gokte({ X: x, Z: z }) ? 1 : tepeler(zone).reduce((y, t) => (Math.hypot(t.x - x, t.z - z) < t.r ? Math.max(y, t.y) : y), zone.Height(x, z) + H);

yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  const s = this.session, l = (this.$ucanlar ??= new Map());
  for (const id of l.keys()) {
    const v = this.Find(id);
    if (v) v.$ucta = true;
  }
  eski(dt);
  const zone = s.Data.Zone, gor = new Set();
  for (const g of this.Views.a) {
    if (g.Snap.Kind !== 0) continue;
    const id = g.Snap.Id, no = g.Snap.Flags & BINEK ? s.$binekler?.get(id) ?? 0 : 0;
    let k = l.get(id);
    if (!no && !k) continue;
    const v = this.Find(id);
    if (!v) continue;
    const p = v.transform.position, yer = zone.Height(p.x, p.z);
    if (no && k?.no !== no) {
      const y = k?.y ?? yer;
      ucanSil(k);
      l.set(id, (k = Object.assign(ucanKur(no, this.transform, g.Snap.Faction), { y, yaw: g.Yaw, x: p.x, z: p.z })));
    }
    gor.add(id);
    const hedef = no ? ucusY(zone, p.x, p.z) : yer, once = k.y;
    k.y += (hedef - k.y) * (1 - Math.exp(-(no ? 1.7 : 4.2) * dt));
    const hiz = dt > 0 ? Math.min(20, Math.hypot(p.x - k.x, p.z - k.z) / dt) : k.hiz;
    k.x = p.x;
    k.z = p.z;
    ucanOyna(k, { x: p.x, y: k.y, z: p.z, yaw: g.Yaw, hiz, dik: dt > 0 ? (k.y - once) / dt : 0 }, dt);
    if (!no && k.y - yer < 0.4) {
      ucanSil(k);
      l.delete(id);
      v.$ucta = v.$binekte = false;
      kalk(v);
      this.fx.Puff(this.fx.Ground(V(p.x, p.z)), new U.Color(0.85, 0.78, 0.66, 0.5), 1, 2.6, 0.5, false);
      continue;
    }
    v.$ucta = v.$binekte = true;
    bindir(v, k);
    if (id === s.Latest.SelfId) {
      if (k.vurdu) this.sound.Play("swing", 0.16, 0, 0.42);
      this.$benUcan = k;
    }
    if (no === 3 && Math.random() < dt * 16) this.fx.Rise(new U.Vector3(p.x + Math.random() * 2 - 1, k.y + 0.4, p.z + Math.random() * 2 - 1), new U.Color(1, 0.6, 0.2), 0.35, -0.4, 0.8);
  }
  if (!l.has(s.Latest.SelfId)) this.$benUcan = null;
  for (const [id, k] of l)
    if (!gor.has(id)) {
      ucanSil(k);
      l.delete(id);
    }
});
yontem(E.WorldRenderer, "Park", (eski, v) => {
  if (!U.$dead(v)) v.$ucta = false;
  eski(v);
});
yontem(E.WorldRenderer, "End", function (eski) {
  for (const k of this.$ucanlar?.values() ?? []) ucanSil(k);
  this.$ucanlar?.clear();
  this.$benUcan = null;
  gokSil();
  eski();
});
/* Kamera havada geri çekilir ve biraz yukarıdan bakar */
yontem(E.CameraRig, "Follow", function (eski, yer, zone, yon, dt) {
  const k = oyun()?.world?.$benUcan, s = this.snapped ? 1 - Math.exp(-2 * dt) : 1;
  this.$uc = (this.$uc ?? 0) + ((k ? 1 : 0) - (this.$uc ?? 0)) * s;
  if (this.$uc < 0.01) return eski(yer, zone, yon, dt);
  const [a, b, c] = [this.portraitDistance, this.landscapeDistance, this.pitch], u = this.$uc;
  const uzak = k && gokte({ X: yer.x, Z: yer.z }) ? 0.95 : (this.$ucNo = k?.no ?? this.$ucNo) === 4 ? 0.8 : 0.68; // açılmış kanatlar ekrana sığsın
  this.portraitDistance = a * (1 + uzak * u);
  this.landscapeDistance = b * (1 + uzak * u);
  const egim = Math.min(62, c + 6 * u);
  this.pitch = egim;
  eski(k ? new U.Vector3(yer.x, k.y - 0.4, yer.z) : yer, zone, yon, dt);
  this.pitch += c - egim;
  this.portraitDistance = a;
  this.landscapeDistance = b;
});
yontem(E.CameraRig, "Reach", function (eski, t, e) {
  return this.$uc > 0.35 ? e : eski(t, e);
});

/* ---------- Gökte gezen yapay zekâ oyuncular ---------- */
const G = { l: [], yer: null, sonra: 0 };
const gokSil = () => {
  for (const k of G.l) {
    U.Object.Destroy(k.v.gameObject);
    ucanSil(k.b);
  }
  G.l = [];
  G.yer = null;
};
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  eski(dt);
  const s = this.session, zone = s.Data.Zone, p = s.SelfPos, n = U.Time.time;
  if (n > G.sonra || n < G.sonra - 9) {
    G.sonra = n + 3;
    const d = diyar(p), ev = d ? null : zone.SafeZones.a.reduce((a, b) => (E.Vec2.Distance(a.Center, p) < E.Vec2.Distance(b.Center, p) ? a : b));
    const yer = this.hud?.$sinama || s.constructor !== E.LocalSession ? null : d ? d.id : "ev" + ev.Center.X;
    if (yer !== G.yer) {
      gokSil();
      G.yer = yer;
      const kac = [0, 1, 2][E.GameSettings.Quality] ?? 1;
      if (yer) {
        const uygun = kadro(s.Data).filter((o) => hal(o).sv >= 8);
        for (let i = 0; i < kac && uygun.length; i++) {
          const o = uygun[Math.floor(Math.random() * uygun.length)], sv = hal(o).sv;
          const v = E.Art.Spawn(modelAdi(o.sinif, o.kadin), this.transform).GetComponent(E.EntityVisual);
          v.Setup(1, o.f, U.Color.white);
          const no = sv >= 19 ? 4 : sv >= 15 ? 3 : sv >= 11 ? 2 : 1;
          const m = d ? { x: d.x, z: d.z, a: 44, b: 38 } : { x: ev.Center.X * 0.72, z: ev.Center.Z * 0.72, a: 46, b: 30 };
          G.l.push({ v, b: ucanKur(no, this.transform, o.f), m, t: Math.random() * 6.28, yon: i ? -1 : 1, y: 6 + i * 4, hiz: 7 + no });
        }
      }
    }
  }
  for (const k of G.l) {
    k.t += (k.yon * k.hiz * dt) / k.m.a;
    const x = k.m.x + Math.cos(k.t) * k.m.a, z = k.m.z + Math.sin(k.t) * k.m.b + Math.sin(k.t * 2) * 8;
    const x2 = k.m.x + Math.cos(k.t + k.yon * 0.05) * k.m.a, z2 = k.m.z + Math.sin(k.t + k.yon * 0.05) * k.m.b + Math.sin((k.t + k.yon * 0.05) * 2) * 8;
    const hy = ucusY(zone, x, z) + k.y;
    k.b.y ||= hy;
    k.b.y += (hy - k.b.y) * (1 - Math.exp(-0.8 * dt));
    ucanOyna(k.b, { x, y: k.b.y, z, yaw: (Math.atan2(x2 - x, z2 - z) * 180) / Math.PI, hiz: k.hiz }, dt);
    k.v.player?.Play("Idle", true, false, 1);
    k.v.player?.Update(dt);
    bindir(k.v, k.b);
  }
});

/* ---------- Olaylar ---------- */
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  const yer = () => this.fx.Ground(V(o.X, o.Z));
  if (o.T === "bnk" && o.N > 0) {
    this.fx.Puff(yer(), new U.Color(0.85, 0.78, 0.66, 0.5), 1.2, 3.4, 0.6, false);
    this.sound.Play(o.N === 4 ? "growl" : "swing", 0.8, E.Vec2.Distance(V(o.X, o.Z), this.session.SelfPos), o.N === 4 ? 0.7 : 0.5);
    return;
  }
  if (o.T === "bnd") {
    this.fx.Column(yer(), new U.Color(1, 0.72, 0.3));
    this.hud.Banner(this.session.Data.Item(BINEKLER[o.N].esya).Name + " düştü!", "Al ve çantandan bineğini çağır", 3.4);
    this.sound.Play("levelup", 1, 0, 0.85);
    return;
  }
  if (o.T === "bng") {
    this.fx.Column(yer(), new U.Color(0.6, 0.85, 1));
    this.hud.Banner(BINEKLER[o.N].ad, "Artık senin! Binek düğmesine dokun ve havalan", 3.4);
    this.sound.Play("levelup", 1, 0, 1.1);
    return;
  }
  eski(o);
});

/* ---------- Yol: havadayken kuş uçuşu ---------- */
yontem(E.GameRoot, "FollowRoute", function (eski) {
  const s = this.Session;
  if (havada(s) && this.route?.Count > 1) {
    const son = this.route.a[this.route.Count - 1];
    this.route.Clear();
    this.route.Add(son);
  }
  const vardi = !!this.route;
  eski();
  if (vardi && !this.route && havada(s)) s.Request("bin", 0, 1, "");
});
yontem(E.GameRoot, "FindInteraction", function (eski) {
  if (havada(this.Session)) return void (this.interactKind = null);
  eski();
});
yontem(E.Hud, "Refresh", function (eski, s, ...a) {
  eski(s, ...a);
  const { kurt } = this.$yeni, no = s.$binekler?.get(s.Latest.SelfId) ?? secili(s.Self);
  if (havada(s)) kurt.RemoveFromClassList("hidden");
  if (this.$binekIkon !== no) {
    this.$binekIkon = no;
    kurt.el.querySelector(".act-icon")?.replaceWith(Icon(BINEKLER[no].ikon, "act-icon" + (no ? " renkli" : "")).el);
  }
});

/* ---------- Pencere: Binekler ---------- */
PENCERE.binek = function () {
  const c = this.s.Self, n = c.Ek.n ?? bos(), dene = n[2] !== gunNo();
  this.title.text = "Binekler";
  this.note.text = dene ? "1 deneme uçuşu" : "";
  this.body.Add(Text("Uçan binekle ağaçların, surların üstünden geçersin; havadayken kimse sana dokunamaz.", "text muted"));
  BINEKLER.forEach((b, i) => {
    const var_ = (n[0] & (1 << i)) !== 0 && (i > 0 || c.Level >= AYAR.binekSeviye), sec = n[1] === i, esya = b.esya ? c.CountOf(b.esya) : 0;
    const kac = b.garanti ? b.garanti - (binekAvi(c, i) % b.garanti) : 0;
    const alt = var_ ? (sec ? "Seçili bineğin" : "Seçmek için dokun") : esya ? `${this.s.Data.Item(b.esya).Name} çantanda!` : i ? `${b.yer} · en geç ${kac} avda düşer` : `${AYAR.binekSeviye}. seviyede gelir`;
    const d = var_
      ? sec ? Btn("Bin", "btn small", () => (this.Close(), this.s.Request("bin", 0, 1, ""))) : Btn("Seç", "btn small primary", () => this.s.Request("bns", 0, i, ""))
      : esya ? Btn("Çağır", "btn small primary", () => this.s.Request("bnc", 0, i, ""))
      : i && dene ? Btn("Dene", "btn small", () => (this.Close(), this.s.Request("bin", 0, 10 + i, "")))
      : Text("", "text");
    this.body.Add(Box("item-row yoldas-satir" + (sec && var_ ? " secili" : "") + (var_ || esya ? "" : " yok"), [Icon(b.ikon, "yoldas-ikon"), Box("item-row-body", [Text(b.ad, "item-row-title"), Text(`${i ? "Uçar" : "Koşar"} · hız +%${Math.round((b.hiz - 1) * 100)}`, "item-row-sub"), Text(alt, "item-row-sub")]), d]));
  });
  this.body.Add(Text(dene ? "Her gün birini bir kez deneyebilirsin." : "Bugünkü deneme uçuşunu yaptın, yarın yenilenir.", "text muted"));
  this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
};
yontem(E.Panels, "Bag", function (eski) {
  eski();
  const s = this.bagSlot >= 0 && this.equipSlot < 0 ? this.s.Self.Bag[this.bagSlot] : null;
  const no = s ? BINEKLER.findIndex((b) => b.esya === s.Def.Id) : -1;
  if (no < 1) return;
  this.foot.Add(Btn("Çağır", "btn primary", () => {
    this.bagSlot = -1;
    this.s.Request("bnc", 0, no, "");
  }));
});
