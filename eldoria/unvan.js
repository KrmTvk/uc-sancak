// ELDORIA 1.1.0: başarımlar ve unvanlar. Her başarım bir kez ödül verir; bazıları unvan kazandırır.
import { yontem, sar, olay, Box, Text, Btn, Icon, KOMUT, TOZ, oyun, tam } from "./yenilikler.js";
import { PENCERE, MENU_EK, DEFTER, PATRONLAR } from "./yasam.js";
import { HIKAYE_SIRA, hikayeBitti } from "./gorev.js";
const { U, E } = window.eldoria;

const bit = (n) => { let t = 0; for (n >>>= 0; n; n &= n - 1) t++; return t; };
const patron = (c) => DEFTER.reduce((t, id, i) => t + (PATRONLAR.has(id) ? c.Ek.d?.[i] ?? 0 : 0), 0);
const arti = (c) => Math.max(0, ...[...c.Equip, ...c.Bag].map((s) => (s?.Def.IsEquipment ? s.Plus : 0)));
const altinMadalya = (c) => [0, 1, 2].filter((i) => ((c.Ek.q?.[5] ?? 0) >> (i * 2) & 3) === 3).length;
/* [ad, ne istenir, simge, ölçü, hedef, altın, toz, unvan] — sıra kayıtta kullanılır, sonuna eklenir */
export const BASARIM = [
  ["İlk Kan", "50 yaratık yen", "fang", (c) => c.Kills, 50, 100, 0],
  ["Av Peşinde", "1.000 yaratık yen", "fang", (c) => c.Kills, 1000, 600, 3, "Avcı"],
  ["Sürülerin Korkusu", "5.000 yaratık yen", "fang", (c) => c.Kills, 5000, 2500, 8, "Av Ustası"],
  ["Büyük Av", "10 patron yen", "patron", patron, 10, 400, 3],
  ["Dev Deviren", "60 patron yen", "patron", patron, 60, 2000, 8, "Dev Deviren"],
  ["Yola Çıkan", "10. seviyeye ulaş", "sword", (c) => c.Level, 10, 300, 2],
  ["Zirve", "20. seviyeye ulaş", "sword", (c) => c.Level, 20, 1500, 6, "Usta"],
  ["Ustalık Yolu", "10 ustalık kazan", "kupa", (c) => c.Ek.m, 10, 1500, 6, "Büyük Usta"],
  ["Sıcak Demir", "Bir eşyanı +7 yap", "ors", arti, 7, 500, 4],
  ["Efsane Demir", "Bir eşyanı +9 yap", "ors", arti, 9, 2000, 8, "Demir Dövücü"],
  ["İlk Dost", "Bir yoldaş kazan", "yoldas", (c) => bit((c.Ek.y?.[0] ?? 0) & 30), 1, 200, 1],
  ["Kalabalık Aile", "Dört yoldaşı da kazan", "yoldas", (c) => bit((c.Ek.y?.[0] ?? 0) & 30), 4, 2000, 8, "Yoldaşların Dostu"],
  ["Göğe Çıkan", "Uçan bir binek kazan", "binek", (c) => bit((c.Ek.n?.[0] ?? 0) & 30), 1, 500, 3, "Göğe Çıkan"],
  ["Ejder Binicisi", "Sancak Ejderi'ni kazan", "ejder", (c) => ((c.Ek.n?.[0] ?? 0) >> 4) & 1, 1, 2500, 8, "Ejder Binicisi"],
  ["Sabırlı Olta", "50 balık tut", "olta", (c) => c.Ek.u?.[1] ?? 0, 50, 300, 2],
  ["Göllerin Efendisi", "300 balık tut", "olta", (c) => c.Ek.u?.[1] ?? 0, 300, 1500, 6, "Balıkçı"],
  ["Kulenin Yarısı", "Kor Kulesi'nde 5. katı geç", "flame", (c) => c.Ek.k ?? 0, 5, 500, 3],
  ["Kulenin Tepesi", "Kor Kulesi'ni bitir", "flame", (c) => c.Ek.k ?? 0, 10, 2000, 8, "Kuleyi Aşan"],
  ["Ayakta Kalan", "Kadim Sınama'da 15 dalga geç", "whirl", (c) => c.Ek.r, 15, 1200, 6, "Sarsılmaz"],
  ["Yitik Sancak", "Bir diyarın hikâyesini bitir", "scroll", (c) => HIKAYE_SIRA.filter((d) => hikayeBitti(c, d)).length, 1, 400, 3],
  ["Üç Krallığın Mirası", "Beş diyarın hikâyesini bitir", "scroll", (c) => HIKAYE_SIRA.filter((d) => hikayeBitti(c, d)).length, 5, 4000, 12, "Dördüncü Sancak"],
  ["Meydan Okuyan", "Arenada 10 maç kazan", "arena", (c) => c.Ek.a?.[1] ?? 0, 10, 600, 4, "Meydan Okuyan"],
  ["Altın Kılıç", "Arenada 1.300 puana ulaş", "arena", (c) => c.Ek.a?.[7] ?? 0, 1300, 1200, 6, "Altın Kılıç"],
  ["Arena Efsanesi", "Arenada 1.800 puana ulaş", "arena", (c) => c.Ek.a?.[7] ?? 0, 1800, 4000, 12, "Arena Efsanesi"],
  ["İlk Halka", "Bir gök yarışını bitir", "yaris", (c) => [0, 1, 2].filter((i) => c.Ek.q?.[i]).length, 1, 300, 2],
  ["Rüzgârın Çocuğu", "Üç yarışta da altın madalya al", "yaris", altinMadalya, 3, 3000, 10, "Rüzgârın Çocuğu"],
  ["Meraklı", "Defterde 20 tür tanı", "defter", (c) => (c.Ek.d ?? []).filter(Boolean).length, 20, 500, 3, "Gezgin"],
  ["Sancaktar", "Loncanı 5. seviyeye çıkar", "guild", (c) => c.Ek.l?.v ?? 0, 5, 1000, 5, "Sancaktar"],
];
const alindi = (c, i) => ((c.Ek.o?.[i < 30 ? 0 : 1] ?? 0) >> i % 30) & 1;
const hazir = (c, i) => !alindi(c, i) && BASARIM[i][3](c) >= BASARIM[i][4];
export const unvan = (c) => (c.Ek.v ? BASARIM[c.Ek.v - 1]?.[7] ?? "" : "");

/* Kayıt: Ek.o = alınan başarımlar (30'ar bit), Ek.v = seçili unvanın başarım sırası + 1 */
sar(E.Character, "FromJson", (eski, veri, j) => {
  const c = eski(veri, j), ham = j.$get$String("ek");
  if (!c || ham.IsNull) return c;
  try {
    const o = JSON.parse(ham.ToString());
    if (Array.isArray(o.o)) c.Ek.o = [tam(o.o[0], 0, 2 ** 30 - 1), tam(o.o[1], 0, 2 ** 30 - 1)];
    if (o.v) c.Ek.v = tam(o.v, 0, BASARIM.length);
    if (c.Ek.v && !(BASARIM[c.Ek.v - 1][7] && alindi(c, c.Ek.v - 1))) c.Ek.v = 0;
  } catch {}
  return c;
});
/** N: başarımın sırası; ödülü bir kez verir. */
KOMUT.bsr = function (p, k) {
  const c = p.C, b = BASARIM[k.N];
  if (!b || !hazir(c, k.N)) return;
  const o = (c.Ek.o ??= [0, 0]);
  o[k.N < 30 ? 0 : 1] |= 1 << k.N % 30;
  if (b[7] && !c.Ek.v) c.Ek.v = k.N + 1;
  this.Odullendir(p, { altin: b[5], xp: 0, esya: b[6] ? [[TOZ, b[6]]] : [] });
  this.Emit(olay({ T: "bas", N: k.N, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
};
/** N: başarımın sırası + 1, 0 unvanı kaldırır. */
KOMUT.unv = function (p, k) {
  if (k.N !== 0 && !(BASARIM[k.N - 1]?.[7] && alindi(p.C, k.N - 1))) return;
  p.C.Ek.v = k.N;
  p.Touch();
};
sar(E.RoomHost, "Must", (eski, t) => eski(t) || t === "bas");

yontem(E.WorldRenderer, "Handle", function (eski, o) {
  if (o.T !== "bas") return eski(o);
  const b = BASARIM[o.N];
  this.fx.Column(this.fx.Ground(new E.Vec2().$ctor(o.X, o.Z)), new U.Color(1, 0.85, 0.4));
  this.hud.Banner(b[0], b[7] ? `Yeni unvan: ${b[7]}` : "Başarım ödülün çantanda", 3);
  this.sound.Play("levelup", 1, 0, 1.15);
});

/* ---------- Pencere ---------- */
PENCERE.basarim = function () {
  const c = this.s.Self, biten = BASARIM.filter((_, i) => alindi(c, i)).length;
  this.title.text = "Başarımlar";
  this.note.text = `${biten}/${BASARIM.length}`;
  const unvanlar = BASARIM.map((b, i) => [b[7], i]).filter(([u, i]) => u && alindi(c, i));
  this.body.Add(Text("Unvanın", "section first"));
  if (!unvanlar.length) this.body.Add(Text("Başarım topladıkça unvan kazanırsın. Seçtiğin unvan adının altında görünür.", "text muted"));
  else {
    const s = Box("unvanlar", []);
    for (const [u, i] of [["Yok", -1], ...unvanlar]) s.Add(Btn(u, "unvan" + ((c.Ek.v ?? 0) === i + 1 ? " on" : ""), () => this.s.Request("unv", 0, i + 1, "")));
    this.body.Add(s);
  }
  this.body.Add(Text("Hedefler", "section"));
  const sira = BASARIM.map((_, i) => i).sort((a, b) => (hazir(c, b) - hazir(c, a)) || (alindi(c, a) - alindi(c, b)) || 0);
  for (const i of sira) {
    const [ad, ne, ikon, olcu, hedef, altin, toz, u] = BASARIM[i], n = Math.min(hedef, olcu(c)), a = alindi(c, i);
    const dolu = Box("bas-dolu", []);
    dolu.style.width = U.Length.Percent((n / hedef) * 100);
    const govde = Box("item-row-body", [Text(ad, "item-row-title"), Text(ne + (u ? ` · unvan: ${u}` : ""), "item-row-sub")]);
    if (!a) govde.Add(Box("bas-cubuk", [dolu]));
    const sag = a ? Text("Alındı", "text muted") : hazir(c, i) ? Btn("Al", "btn small primary", () => this.s.Request("bsr", 0, i, "")) : Text(`${this.Num(n)}/${this.Num(hedef)}`, "text gold");
    this.body.Add(Box("item-row yoldas-satir" + (a ? " bas-bitti" : ""), [Icon(ikon, "bas-ikon"), govde, sag]));
  }
  this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
};
const bekleyen = (c) => BASARIM.some((_, i) => hazir(c, i));
MENU_EK.push(["basarim", "Başarımlar", "basarim", (c) => bekleyen(c)]);

/* ---------- Ekran: adının altında unvan, tamamlanınca haber ---------- */
yontem(E.Hud, "$ctor", function (eski, kok) {
  eski(kok);
  const ad = kok.Q("player-name").el;
  this.$unvan = document.createElement("div");
  this.$unvan.className = "unvan-serit";
  ad.parentNode.style.position = "relative";
  ad.parentNode.append(this.$unvan);
  return this;
});
yontem(E.Hud, "Begin", function (eski, s) {
  this.$basarim = null;
  this.$unvanYazi = null;
  eski(s);
});
yontem(E.Hud, "Refresh", function (eski, s, ...a) {
  eski(s, ...a);
  const c = s.Self, u = unvan(c);
  if (u !== this.$unvanYazi) {
    this.$unvan.textContent = this.$unvanYazi = u;
    this.$unvan.style.display = u ? "" : "none";
  }
  if (U.Time.unscaledTime < (this.$basSonra ?? 0) && U.Time.unscaledTime > (this.$basSonra ?? 0) - 9) return;
  this.$basSonra = U.Time.unscaledTime + 2;
  const simdi = new Set(BASARIM.map((_, i) => i).filter((i) => hazir(c, i)));
  if (this.$basarim) for (const i of simdi) if (!this.$basarim.has(i)) this.Toast(`Başarım: ${BASARIM[i][0]}. Ödülü Menü'de.`, true);
  this.$basarim = simdi;
  this.root.Q("btn-menu")?.EnableInClassList("alert", simdi.size > 0);
});
/* Başının üstünde unvan */
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  eski(dt);
  const s = this.session, u = unvan(s.Self), ben = u && this.Find(s.Latest.SelfId);
  if (!this.$unvanEl && !ben) return;
  if (!this.$unvanEl) {
    this.$unvanEl = document.createElement("div");
    this.$unvanEl.className = "gezgin-ad unvan-bas";
    this.hud.world.el.append(this.$unvanEl);
  }
  const e = this.$unvanEl;
  let gor = false;
  if (ben && this.rig?.Camera && !oyun().Panels.Open) {
    const p = ben.transform.position, q = this.rig.Camera.WorldToViewportPoint(new U.Vector3(p.x, p.y + 2.2, p.z));
    if (q.z > 1 && q.x > 0.05 && q.x < 0.95 && q.y > 0.1 && q.y < 0.95) {
      gor = true;
      e.style.transform = `translate(-50%,-100%) translate(${(q.x * 100).toFixed(2)}vw,${((1 - q.y) * U.Screen.height).toFixed(1)}px)`;
      if (e.$u !== u) e.textContent = e.$u = u;
    }
  }
  if (e.$g !== gor) e.style.display = (e.$g = gor) ? "" : "none";
});
yontem(E.WorldRenderer, "End", function (eski) {
  this.$unvanEl?.remove();
  this.$unvanEl = null;
  eski();
});
