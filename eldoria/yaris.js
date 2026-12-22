// ELDORIA 1.1.0 Gök Yarışı: uçan binekle halkalardan geçilir, süre tutulur. Yarışta bütün binekler aynı hızda uçar;
// uçan bineği olmayana kartal ödünç verilir. Halkanın tam ortasından geçen kısa süre hızlanır.
import { yontem, sar, V, olay, Box, Text, Btn, Icon, KOMUT, TOZ, oyun, tam } from "./yenilikler.js";
import { PENCERE, MENU_EK, simdi } from "./yasam.js";
import { kadro } from "./oyuncular.js";
import { ucusY } from "./ucan.js";
const { U, E, assets } = window.eldoria;
const HIZ = 2.15, KOS = 5.4; // yarış hızı çarpanı ve yaklaşık yürüme hızı
const GEC = 4.3, TAM = 1.7;
const TAMODUL = 3; // günde tam ödüllü yarış
const gunNo = () => Math.floor((simdi() + 10800) / 86400);

/* ---------- Pistler ---------- */
const halka = (n, f) => Array.from({ length: n }, (_, i) => f((i / n) * 6.2832, i).map((x) => +x.toFixed(1)));
const PIST = [
  { ad: "Üç Taş Turu", yazi: "Sancak taşlarının üstünden, ısınma turu", n: halka(11, (a) => [Math.sin(a) * (36 + 7 * Math.sin(3 * a)), Math.cos(a) * (36 + 7 * Math.sin(3 * a))]) },
  { ad: "Yılan Yolu", yazi: "Keskin dönüşlerle sınır boyu", n: halka(16, (a) => [Math.sin(a) * (66 + 13 * Math.sin(4 * a + 0.6)), Math.cos(a) * (66 + 13 * Math.sin(4 * a + 0.6))]) },
  { ad: "Üç Kale", yazi: "Üç başkentin üstünden uzun tur", n: halka(21, (a) => [Math.sin(a) * (101 + 9 * Math.cos(3 * a) + 7 * Math.sin(7 * a)), Math.cos(a) * (101 + 9 * Math.cos(3 * a) + 7 * Math.sin(7 * a))]) },
];
for (const p of PIST) {
  p.yol = p.n.reduce((t, q, i) => t + (i ? Math.hypot(q[0] - p.n[i - 1][0], q[1] - p.n[i - 1][1]) : 14), 0);
  const t0 = p.yol / (HIZ * KOS);
  p.sinir = [t0 * 1.35, t0 * 1.1, t0 * 0.98].map((x) => Math.round(x * 10) / 10); // bronz, gümüş, altın
  p.yon = p.n.map((q, i) => {
    const a = p.n[Math.max(0, i - 1)], b = p.n[Math.min(p.n.length - 1, i + 1)], u = Math.hypot(b[0] - a[0], b[1] - a[1]);
    return [(b[0] - a[0]) / u, (b[1] - a[1]) / u];
  });
}
window.eldoria.$pist = PIST;
const MADALYA = ["", "Bronz", "Gümüş", "Altın"];
const madalya = (p, sn) => (sn <= p.sinir[2] ? 3 : sn <= p.sinir[1] ? 2 : sn <= p.sinir[0] ? 1 : 0);
/* Yapay zekâ oyuncuların dereceleri */
const kar = (n) => ((n = Math.imul(n ^ (n >>> 15), 2246822519)), (n = Math.imul(n ^ (n >>> 13), 3266489917)), ((n ^ (n >>> 16)) >>> 0) / 4294967296);
const rekorlar = (veri, i) => kadro(veri).filter((o) => kar(o.no * 19 + i * 7) < 0.45).map((o) => ({ ad: o.ad, t: Math.round(PIST[i].sinir[2] * (0.965 + 0.5 * kar(o.no * 23 + i * 11 + Math.floor(gunNo() / 3) * 5)) * 10) / 10 }));

/* ---------- Kayıt: Ek.q = [süre1, süre2, süre3 (onda bir saniye), gün, yarış sayısı, madalyalar] ---------- */
sar(E.Character, "FromJson", (eski, veri, j) => {
  const c = eski(veri, j), ham = j.$get$String("ek");
  if (!c || ham.IsNull) return c;
  try {
    const q = JSON.parse(ham.ToString()).q;
    if (Array.isArray(q)) c.Ek.q = [0, 1, 2, 3, 4, 5].map((i) => tam(q[i], 0, i === 5 ? 63 : 1e6));
  } catch {}
  return c;
});

/* ---------- Yarış kuralları ---------- */
/** N 1-3: yarışa başla, 0: bırak. */
KOMUT.yar = function (p, k) {
  if (k.N === 0) return void (p.$yaris && this.YarisBitir(p, false));
  const d = PIST[k.N - 1];
  if (!d || p.$yaris) return;
  if (this.sinama) return this.Fail(p, "Şu an bir mücadele sürüyor, bitmesini bekle.");
  if (this.Time < p.CombatUntil) return this.Fail(p, "Önce savaştan çık.");
  const donus = p.Pos.$c(), [x, z] = d.n[0], [dx, dz] = d.yon[0];
  this.Isinla(p, x - dx * 14, z - dz * 14, (Math.atan2(dx, dz) * 180) / Math.PI);
  p.Pos = V(x - dx * 14, z - dz * 14);
  const n = p.C.Ek.n;
  p.Binek = true;
  p.$bt = n?.[1] || 2;
  p.$bson = 0;
  p.$ucuk = true;
  p.$yhiz = 0.0001;
  p.$yaris = { no: k.N - 1, i: 0, bas: this.Time + 3.5, hizli: 0, donus, yan: null, tam: 0 };
  this.Emit(olay({ T: "yrs", S: "hazir", N: k.N - 1, X: x, Z: z, OnlyFor: p.Id }));
};
E.World.prototype.YarisBitir = function (p, bitti) {
  const y = p.$yaris, c = p.C, d = PIST[y.no];
  p.$yaris = null;
  p.$yhiz = 0;
  if (!bitti) {
    p.Binek = false;
    p.$ucuk = false;
    this.Isinla(p, y.donus.X, y.donus.Z, 0);
    return void this.Emit(olay({ T: "yrs", S: "birak", N: y.no, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
  }
  const q = (c.Ek.q ??= [0, 0, 0, 0, 0, 0]), ds = Math.round((this.Time - y.bas) * 10), m = madalya(d, ds / 10), eskiM = (q[5] >> (y.no * 2)) & 3, rekor = !q[y.no] || ds < q[y.no];
  if (rekor) q[y.no] = ds;
  if (q[3] !== gunNo()) (q[3] = gunNo()), (q[4] = 0);
  const pay = q[4]++ < TAMODUL ? 1 : 0.25, L = c.Level;
  if (m > eskiM) q[5] = (q[5] & ~(3 << (y.no * 2))) | (m << (y.no * 2));
  this.Odullendir(p, { altin: Math.round((30 + L * 7) * (1 + y.no * 0.5) * (0.6 + m * 0.35) * pay) + (m > eskiM ? m * 120 : 0), xp: Math.round((L < 20 ? E.GameData.XpForNext(L) * 0.018 : 150) * (1 + y.no * 0.5) * pay), esya: m > eskiM ? [[TOZ, m + y.no]] : [] });
  p.$yarisSon = { t: this.Time + 3.5, donus: y.donus };
  this.Emit(olay({ T: "yrs", S: "son", N: ds, Flag: m, Dst: rekor ? 1 : 0, Src: y.no, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
};
yontem(E.World, "StepPlayer", function (eski, p) {
  const y = p.$yaris;
  if (y) p.$yhiz = this.Time < y.bas ? 0.0001 : HIZ * (this.Time < y.hizli ? 1.36 : 1);
  eski(p);
  if (p.$yarisSon && this.Time > p.$yarisSon.t) {
    const s = p.$yarisSon;
    p.$yarisSon = null;
    p.Binek = false;
    p.$ucuk = false;
    this.Isinla(p, s.donus.X, s.donus.Z, 0);
  }
  if (!y || p.$yaris !== y) return;
  if (!p.Binek || p.Dead || this.sinama) return this.YarisBitir(p, false);
  const d = PIST[y.no], [x, z] = d.n[y.i], [a, b] = d.yon[y.i], ux = p.Pos.X - x, uz = p.Pos.Z - z;
  const ileri = ux * a + uz * b, yan = Math.abs(ux * b - uz * a);
  if (y.yan !== null && Math.sign(ileri) !== Math.sign(y.yan) && Math.abs(ileri - y.yan) < 4 && yan < GEC) {
    const tamOrta = yan < TAM;
    if (tamOrta) (y.hizli = this.Time + 1.3), y.tam++;
    y.i++;
    y.yan = null;
    this.Emit(olay({ T: "yrs", S: "halka", N: y.i, Flag: tamOrta ? 1 : 0, X: x, Z: z, OnlyFor: p.Id }));
    if (y.i >= d.n.length) this.YarisBitir(p, true);
    return;
  }
  y.yan = ileri || 0.001;
  if (this.Time - y.bas > d.sinir[0] * 3) {
    this.Toast(p, "Süre doldu, yarış bitti", 0);
    return this.YarisBitir(p, false);
  }
  if (this.Tick % 4 === 0) this.Emit(olay({ T: "yrs", S: "sure", N: y.i, Dst: y.no, Dur: this.Time - y.bas, OnlyFor: p.Id }));
});
sar(E.RoomHost, "Must", (eski, t) => eski(t) || t === "yrs");

/* ---------- Ekran: halkalar, ok, sayaç ---------- */
const Y = { no: -1, i: 0, l: [], el: null, an: 0, t: 0, say: 0 };
const temizle = () => {
  for (const g of Y.l) U.Object.Destroy(g.o);
  Y.l = [];
  Y.no = -1;
  if (Y.el) Y.el.style.display = "none";
  Y.hud?.classList.remove("yarista");
};
const serit = (hud) => {
  if (Y.el?.isConnected) return Y.el;
  const e = (Y.el = document.createElement("div"));
  e.className = "yaris-serit";
  e.innerHTML = '<div class="yaris-ok"><svg viewBox="0 0 40 40" width="40" height="40"><path d="M20 3 L34 34 L20 26 L6 34 Z" fill="#ffd277" stroke="#3a2208" stroke-width="2.5" stroke-linejoin="round"/></svg></div><div class="yaris-yazi"><b></b><span></span></div>';
  const x = document.createElement("button");
  x.className = "yaris-birak";
  x.textContent = "Bırak";
  x.addEventListener("click", () => oyun().Session?.Request("yar", 0, 0, ""));
  e.append(x);
  Y.hud = hud.trackText.el.closest(".hud");
  Y.hud.append(e);
  return e;
};
const kur = (w, no, i) => {
  const zone = w.session.Data.Zone, d = PIST[no];
  for (const g of Y.l) U.Object.Destroy(g.o);
  Y.l = [];
  for (let k = i; k < Math.min(d.n.length, i + 3); k++) {
    const o = assets.spawn("yaris_halka", w.transform), [x, z] = d.n[k], [a, b] = d.yon[k];
    o.transform.position = new U.Vector3(x, ucusY(zone, x, z) + 1.1, z);
    o.transform.rotation = U.Quaternion.Euler(0, (Math.atan2(a, b) * 180) / Math.PI, 0);
    Y.l.push({ o, k });
  }
  Y.no = no;
  Y.i = i;
};
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  if (o.T !== "yrs") return eski(o);
  const h = this.hud;
  if (o.S === "hazir") {
    kur(this, o.N, 0);
    Y.say = 4;
    const [a, b] = PIST[o.N].yon[0];
    oyun().rig.yaw = (Math.atan2(a, b) * 180) / Math.PI;
    h.Banner(PIST[o.N].ad, "Halkaların ortasından geç, hızlan", 2.6);
  } else if (o.S === "sure") {
    if (Y.no < 0) kur(this, o.Dst, o.N);
    Y.t = o.Dur;
    Y.an = U.Time.time;
    const n = Math.ceil(-o.Dur);
    if (o.Dur < 0 && n < Y.say && n <= 3) (Y.say = n), h.Toast(String(n), true), this.sound.Play("coin", 0.8, 0, 0.8);
    if (o.Dur >= 0 && Y.say > 0) (Y.say = 0), h.Toast("Uç!", true), this.sound.Play("horn", 0.7, 0, 1.3);
  } else if (o.S === "halka") {
    const g = Y.l[0]?.o.transform.position;
    if (g) this.fx.Sparks(g, new U.Color(1, 0.85, 0.35), o.Flag ? 34 : 16, o.Flag ? 7 : 4);
    this.sound.Play("coin", o.Flag ? 1 : 0.7, 0, o.Flag ? 1.35 : 1);
    if (o.Flag) h.Toast("Tam ortası!", true);
    if (Y.no >= 0 && o.N < PIST[Y.no].n.length) kur(this, Y.no, o.N);
  } else {
    temizle();
    if (o.S === "son") {
      h.Banner(o.Flag ? MADALYA[o.Flag] + " madalya!" : "Yarış bitti", `${(o.N / 10).toLocaleString("tr-TR")} sn${o.Dst ? " · yeni rekorun" : ""}`, 3.4);
      this.sound.Play("levelup", 1, 0, 1 + o.Flag * 0.06);
    } else h.Toast("Yarış bırakıldı", false);
  }
});
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  eski(dt);
  if (Y.no < 0) return;
  const s = this.session, d = PIST[Y.no], n = U.Time.time, p = s.SelfPos;
  if (n - Y.an > 3 && Y.an && Y.t !== 0) return temizle();
  Y.l.forEach(({ o, k }) => {
    const b = k === Y.i ? 1.06 + Math.sin(n * 5) * 0.05 : 0.86;
    o.transform.localScale = new U.Vector3(b, b, b);
  });
  const e = serit(this.hud), [x, z] = d.n[Math.min(Y.i, d.n.length - 1)], u = Math.hypot(x - p.X, z - p.Z);
  const aci = U.Mathf.DeltaAngle(oyun().rig.yaw, (Math.atan2(x - p.X, z - p.Z) * 180) / Math.PI);
  e.style.display = oyun().Panels.Open ? "none" : "";
  Y.hud.classList.add("yarista");
  e.children[0].style.transform = `rotate(${aci.toFixed(0)}deg)`;
  const t = Math.max(0, Y.t + (n - Y.an));
  e.querySelector("b").textContent = `${t.toFixed(1).replace(".", ",")} sn`;
  e.querySelector("span").textContent = `Halka ${Math.min(Y.i + 1, d.n.length)}/${d.n.length} · ${Math.round(u)} m`;
});
yontem(E.WorldRenderer, "End", function (eski) {
  temizle();
  eski();
});

/* ---------- Pencere ---------- */
PENCERE.yaris = function () {
  const c = this.s.Self, q = c.Ek.q ?? [0, 0, 0, 0, 0, 0];
  this.title.text = "Gök Yarışı";
  const kalan = Math.max(0, TAMODUL - (q[3] === gunNo() ? q[4] : 0));
  this.note.text = kalan ? `${kalan} tam ödül` : "";
  this.body.Add(Text(`Halkalardan sırayla geç. Tam ortasından geçersen hızlanırsın.${c.Ek.n?.[1] ? "" : " Uçan bineğin yoksa kartal ödünç veriyoruz."}`, "text muted"));
  const sn = (x) => x.toLocaleString("tr-TR", { minimumFractionDigits: 1 });
  PIST.forEach((d, i) => {
    const m = (q[5] >> (i * 2)) & 3, l = rekorlar(this.s.Data, i);
    if (q[i]) l.push({ ad: c.Name, t: q[i] / 10, ben: true });
    l.sort((a, b) => a.t - b.t);
    const yer = l.findIndex((x) => x.ben);
    this.body.Add(Text(d.ad, "section"));
    this.body.Add(Box("item-row yoldas-satir", [Icon("yaris", "bas-ikon" + (m ? " mad" + m : "")), Box("item-row-body", [Text(`${d.n.length} halka · ${Math.round(d.yol)} m`, "item-row-title"), Text(d.yazi, "item-row-sub"), Text(`Altın ${sn(d.sinir[2])} · gümüş ${sn(d.sinir[1])} · bronz ${sn(d.sinir[0])} sn`, "item-row-sub")]), Btn("Yarış", "btn small primary", () => (this.Close(), this.s.Request("yar", 0, i + 1, "")))]));
    const tablo = l.slice(0, 3).map((x, k) => `${k + 1}. ${x.ad} ${sn(x.t)}`).join("  ·  ");
    this.body.Add(Text(tablo, "text muted"));
    this.body.Add(Text(yer < 0 ? "Henüz derecen yok" : `Derecen ${sn(q[i] / 10)} sn${m ? ` (${MADALYA[m].toLocaleLowerCase("tr")})` : ""}, ${yer + 1}. sıradasın`, yer < 0 ? "text muted" : "text gold"));
  });
  this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
};
MENU_EK.push(["yaris", "Gök Yarışı", "yaris"]);
