// ELDORIA 1.1.0 Arena: yapay zekâ oyuncularla bire bir maç. Puan kazandıkça ligin yükselir; haftada bir lig sandığı açılır.
import { yontem, sar, olay, Box, Text, Btn, Icon, KOMUT, ETKINLIK, AYAR, TOZ, oyun, tam } from "./yenilikler.js";
import { PENCERE, MENU_EK, simdi } from "./yasam.js";
import { kadro, hal, yzDurum, yzPuan, guctenPuan, gucPuani } from "./oyuncular.js";
import { modelAdi } from "./kadin.js";
import { PALET } from "./diyar.js";
const { U, E, assets } = window.eldoria;
const EFSUN = "efsun_tasi";
const SEVIYE = 6;
const TAM = 5; // günde tam ödüllü maç
const SURE = 150;
export const LIG = [["Bronz", 0, "#c98a5a"], ["Gümüş", 1100, "#cfd8e6"], ["Altın", 1300, "#ffd25e"], ["Elmas", 1550, "#8fe3ff"], ["Efsane", 1800, "#ff9a6b"]];
export const ligi = (p) => LIG.reduce((s, l, i) => (p >= l[1] ? i : s), 0);
const gunNo = () => Math.floor((simdi() + 10800) / 86400), haftaNo = () => Math.floor((gunNo() + 3) / 7);

/* ---------- Veri: her sınıftan bir kadın bir erkek dövüşçü ---------- */
const DOVUS = {
  warrior: { behavior: "brute", range: 2.4, interval: 1.6, windup: 0.5, speed: 4.6 },
  ninja: { behavior: "pack", range: 2.2, interval: 1.15, windup: 0.32, speed: 5.9, onHit: "poison" },
  shaman: { behavior: "ranged", range: 8, interval: 1.7, windup: 0.5, speed: 4.8, shot: "ember" },
  mage: { behavior: "ranged", range: 9, interval: 1.75, windup: 0.55, speed: 4.5, shot: "ember", onHit: "burn" },
  archer: { behavior: "ranged", range: 9.5, interval: 1.45, windup: 0.4, speed: 5, shot: "arrow" },
  yalaz: { behavior: "brute", range: 2.6, interval: 1.7, windup: 0.5, speed: 4.6, onHit: "burn" },
};
const kimlik = (o) => "arena_" + o.sinif.Id + (o.kadin ? "_k" : "");
const onceki = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  onceki(metin);
  const l = JSON.parse(metin["Data/monsters"]), asil = l.find((m) => m.id === "rakip_savasci");
  for (const [s, d] of Object.entries(DOVUS))
    for (const k of ["", "_k"]) l.push({ ...asil, onHit: undefined, shot: undefined, ...d, id: "arena_" + s + k, name: "Rakip", model: s + (k && assets.models[s + k] ? k : ""), level: 12, drops: [], boss: false, faction: undefined, title: undefined, scale: 1 });
  metin["Data/monsters"] = JSON.stringify(l);
};

/* ---------- Kayıt: Ek.a = [puan, galibiyet, mağlubiyet, gün, o günkü maç, sandık haftası, seri, en yüksek puan] ---------- */
sar(E.Character, "FromJson", (eski, veri, j) => {
  const c = eski(veri, j), ham = j.$get$String("ek");
  if (!c || ham.IsNull) return c;
  try {
    const a = JSON.parse(ham.ToString()).a;
    if (Array.isArray(a)) c.Ek.a = [tam(a[0], 0, 4000), tam(a[1], 0, 1e6), tam(a[2], 0, 1e6), tam(a[3], 0, 1e6), tam(a[4], 0, 999), tam(a[5], 0, 1e6), tam(a[6], -999, 999), tam(a[7], 0, 4000)];
  } catch {}
  return c;
});
export const arenaDurum = (c) => {
  if (c.Ek.a) return c.Ek.a;
  const p = Math.max(800, guctenPuan(gucPuani(c.ComputeStats())) - 60);
  return [p, 0, 0, 0, 0, 0, 0, p];
};
const beklenti = (ben, o) => 1 / (1 + Math.pow(10, (o - ben) / 320));
const kazanc = (ben, o) => Math.max(6, Math.round(52 * (1 - beklenti(ben, o))));
const kayip = (ben, o) => Math.max(4, Math.round(30 * beklenti(ben, o)));
/** Sıradaki üç rakip: biraz altın, dengin, biraz üstün. Her maçtan sonra değişir. */
export const adaylar = (veri, c) => {
  const a = arenaDurum(c), l = kadro(veri).map((o) => ({ o, p: yzPuan(veri, o) })), no = a[1] + a[2] + gunNo() * 3, alinan = new Set();
  return [-70, 15, 110].map((fark, i) => {
    const s = l.filter((x) => !alinan.has(x.o.no)).sort((x, y) => Math.abs(x.p - a[0] - fark) - Math.abs(y.p - a[0] - fark)).slice(0, 4)[(no * 7 + i * 3) % 4];
    alinan.add(s.o.no);
    return { ...s, artar: kazanc(a[0], s.p), duser: kayip(a[0], s.p) };
  }).sort((x, y) => x.p - y.p);
};

/* ---------- Maç ---------- */
ETKINLIK.arena = {
  no: 6,
  alan: AYAR.meydan,
  yazi: {
    dalga: () => "Maç",
    basla: () => ["Dövüş!", "Kırmızı işaretten kaç, boşluk bulunca vur"],
    gecti: () => ["Kazandın!", "Rakibin selam verdi"],
    son: (n, kazandi) => (kazandi ? ["Arena galibi", "Puanın yükseldi"] : ["Maç bitti", "Bu kez olmadı, yeniden dene"]),
  },
  kur(burada, s) {
    const { o, p } = s.rakip, h = hal(o), d = yzDurum(this.Data, o, h), ben = burada[0];
    const fark = Math.max(-0.25, Math.min(0.45, (p - arenaDurum(ben.C)[0]) / 700));
    const asil = this.Data.Monster(kimlik(o)), k = Math.max(0, Math.min(1, (h.sv - 6) / 14)); // üst seviyede can çok, vuruş serttir
    s.basladi = this.Time;
    s.dovuscu = this.EtkinlikDusmani(asil, { seviye: h.sv, aci: 0, uzak: 8, ozel: { Hp: Math.round(Math.min(64000, d.Hp * (2.8 - 1.3 * k) * (1 + fark * 0.6))), Atk: Math.round(d.Atk * (0.45 + 0.13 * k) * (1 + fark * 0.5)), Def: Math.round(d.Def * 0.7), Xp: 0 } });
    return false;
  },
  gecti(burada, s) {
    for (const p of burada) this.ArenaSonuc(p, s, true);
    return false;
  },
  bitti(s, kazanildi) {
    if (!kazanildi) for (const id of s.kimler) if (this.FindPlayer(id)) this.ArenaSonuc(this.FindPlayer(id), s, false);
  },
};
E.World.prototype.ArenaSonuc = function (p, s, kazandi) {
  if (!s.rakip || s.yazildi) return;
  s.yazildi = true;
  const c = p.C, a = (c.Ek.a = [...arenaDurum(c)]), L = c.Level;
  if (a[3] !== gunNo()) (a[3] = gunNo()), (a[4] = 0);
  const pay = a[4]++ < TAM ? 1 : 0.3, d = kazandi ? kazanc(a[0], s.rakip.p) : -kayip(a[0], s.rakip.p);
  a[0] = Math.max(800, a[0] + d);
  a[7] = Math.max(a[7], a[0]);
  a[kazandi ? 1 : 2]++;
  a[6] = kazandi ? Math.max(1, a[6] + 1) : Math.min(-1, a[6] - 1);
  if (p.Dead) this.Revive(p, false);
  this.Dinlendir(p, 1, 1);
  this.Odullendir(p, {
    altin: Math.round((kazandi ? 40 + L * 11 : 12 + L * 3) * pay),
    xp: Math.round((L < 20 ? E.GameData.XpForNext(L) * (kazandi ? 0.03 : 0.01) : kazandi ? 260 : 80) * pay),
    seref: Math.round((kazandi ? 20 : 5) * pay),
    esya: kazandi && pay === 1 && a[1] % 3 === 0 ? [[TOZ, 1]] : [],
  });
  this.Emit(olay({ T: "arn", N: a[0], Dur: d, Flag: kazandi ? 1 : 0, S: s.rakip.o.ad, Dst: Math.max(0, a[6]), X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
  p.$arenadan = this.Time + 3;
};
/** N 0-2: sıradaki rakiplerden birine meydan oku. */
KOMUT.arn = function (p, k) {
  if (p.C.Level < SEVIYE) return this.Fail(p, `Arena ${SEVIYE}. seviyede açılır.`);
  if (this.sinama) return this.Fail(p, "Şu an başka bir mücadele sürüyor, bitmesini bekle.");
  const r = adaylar(this.Data, p.C)[k.N];
  if (!r) return;
  p.$arenaDonus = p.Pos.$c();
  this.EtkinligeGir(p, "arena");
  if (this.sinama?.tur !== "arena") return;
  this.sinama.rakip = r;
  this.sinama.sonra = this.Time + 5;
  const id = kimlik(r.o), m = this.Data.Monster(id);
  m.Name = r.o.ad;
  modelAdi(r.o.sinif, r.o.kadin);
  PALET.set(id, ["fire", "ice", "shadow"][r.o.f]);
  this.Toast(p, `Rakibin ${r.o.ad}, ${r.p} puan`, 1);
};
/** Haftalık lig sandığı: ligin ne kadar yüksekse o kadar dolu. */
KOMUT.ars = function (p) {
  const c = p.C, a = (c.Ek.a = [...arenaDurum(c)]), l = ligi(a[0]);
  if (a[1] + a[2] === 0) return this.Fail(p, "Önce bir arena maçı yap.");
  if (a[5] === haftaNo()) return this.Fail(p, "Bu haftanın sandığını açtın.");
  a[5] = haftaNo();
  this.Odullendir(p, { altin: 200 + l * 260 + c.Level * 20, xp: 0, seref: 40 + l * 40, esya: [[TOZ, 2 + l * 2], [EFSUN, 1 + l]] });
  this.Toast(p, `${LIG[l][0]} lig sandığı açıldı`, 1);
};
sar(E.RoomHost, "Must", (eski, t) => eski(t) || t === "arn");
/* Arenada ölüm yok: son darbede maç biter. Rakip bir kez iksir içer. */
yontem(E.World, "HurtPlayer", function (eski, p, n, kim, tur) {
  if (this.sinama?.tur !== "arena" || p.Dead || n < p.Hp || this.Time < p.SafeUntil || p.Get(5)) return eski(p, n, kim, tur);
  p.SafeUntil = this.Time + 3;
  p.Hp = Math.max(1, Math.round(p.MaxHp * 0.25));
  this.SinamaBitir(false);
});
yontem(E.World, "Step", function (eski) {
  eski();
  const s = this.sinama;
  if (s?.tur === "arena" && s.dovuscu && s.faz === "savas") {
    const m = s.dovuscu;
    if (!s.icti && !m.Dead && m.Hp < m.MaxHp * 0.38) {
      s.icti = true;
      m.Hp = Math.min(m.MaxHp, m.Hp + Math.round(m.MaxHp * 0.16));
      this.Emit(olay({ T: "heal", Src: m.Id, Dst: m.Id, N: Math.round(m.MaxHp * 0.16), X: m.Pos.X, Z: m.Pos.Z }));
      for (const id of s.kimler) this.FindPlayer(id) && this.Toast(this.FindPlayer(id), `${s.rakip.o.ad} iksir içti!`, 0);
    }
    if (this.Time - s.basladi > SURE) {
      for (const id of s.kimler) this.FindPlayer(id) && this.Toast(this.FindPlayer(id), "Süre doldu", 0);
      this.SinamaBitir(false);
    }
  }
  for (const p of this.players.Values)
    if (p.$arenadan && this.Time > p.$arenadan) {
      p.$arenadan = 0;
      const y = p.$arenaDonus;
      if (y && !this.sinama) {
        if (p.Dead) this.Revive(p, false);
        this.Isinla(p, y.X, y.Z, 0);
      }
      p.$arenaDonus = null;
    }
});

/* ---------- Ekran ---------- */
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  if (o.T !== "arn") return eski(o);
  const l = ligi(o.N), once = ligi(o.N - o.Dur), h = this.hud;
  h.Banner(o.Flag ? "Galibiyet!" : "Mağlubiyet", `${o.S} · ${o.Dur > 0 ? "+" : ""}${o.Dur} puan · ${o.N}`, 3.4);
  if (l > once) h.Toast(`${LIG[l][0]} lige yükseldin!`, true);
  else if (o.Dst >= 3) h.Toast(`${o.Dst} maçtır yenilmiyorsun`, true);
  if (o.Flag) this.fx.Column(this.fx.Ground(new E.Vec2().$ctor(o.X, o.Z)), new U.Color(1, 0.8, 0.35));
  this.sound.Play(o.Flag ? "levelup" : "horn", 0.9, 0, o.Flag ? 1 : 0.7);
});
PENCERE.arena = function () {
  const c = this.s.Self, a = arenaDurum(c), l = ligi(a[0]), sonraki = LIG[l + 1];
  this.title.text = "Arena";
  this.note.text = `${a[1]} galibiyet · ${a[2]} mağlubiyet`;
  if (c.Level < SEVIYE) {
    this.body.Add(Text(`Arena ${SEVIYE}. seviyede açılır. Yapay zekâ oyuncularla bire bir dövüşür, ligde yükselirsin.`, "text"));
    this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
    return;
  }
  const rozet = document.createElement("div");
  rozet.className = "lig";
  rozet.style.setProperty("--lig", LIG[l][2]);
  rozet.append(Icon("arena", "lig-ikon").el);
  const y = document.createElement("div");
  const oran = sonraki ? (a[0] - LIG[l][1]) / (sonraki[1] - LIG[l][1]) : 1;
  y.innerHTML = `<b>${LIG[l][0]} lig</b><span>${a[0]} puan${sonraki ? ` · ${sonraki[0]} lige ${sonraki[1] - a[0]} puan` : ""}</span><i><u style="width:${Math.round(Math.max(0, Math.min(1, oran)) * 100)}%"></u></i>`;
  rozet.append(y);
  this.body.el.append(rozet);
  this.body.Add(Text("Rakibini seç", "section"));
  adaylar(this.s.Data, c).forEach((r, i) => {
    const h = hal(r.o);
    this.body.Add(Box("item-row yoldas-satir", [Icon(window.eldoria.yuz(r.o.sinif.Id, r.o.kadin), "bas-ikon"), Box("item-row-body", [Text(r.o.ad, "item-row-title"), Text(`Sv ${h.sv} ${r.o.sinif.Name} · ${r.p} puan`, "item-row-sub"), Text(`Kazanırsan +${r.artar}, kaybedersen −${r.duser}`, "item-row-sub")]), Btn("Dövüş", "btn small primary", () => (this.Close(), this.s.Request("arn", 0, i, "")))]));
  });
  const kalan = Math.max(0, TAM - (a[3] === gunNo() ? a[4] : 0)), acik = a[5] !== haftaNo() && a[1] + a[2] > 0;
  this.body.Add(Text(kalan ? `Bugün tam ödüllü ${kalan} maçın kaldı.` : "Bugünün tam ödülleri bitti. Puan için dövüşmeye devam edebilirsin.", "text muted"));
  this.Satir("chest", "Haftalık lig sandığı", a[5] === haftaNo() ? "Bu haftakini açtın" : `${LIG[l][0]} sandığı: altın, şeref, toz ve efsun taşı`, acik ? Btn("Aç", "btn small primary", () => this.s.Request("ars", 0, 1, "")) : Text("", "text"));
  this.body.Add(Text("Rakiplerin yapay zekâ oyunculardır. Arenada ölmezsin, son darbede maç biter.", "text muted"));
  this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
  this.foot.Add(Btn("Sıralama", "btn", () => ((this.$olcu = "arena"), this.Go("siralama"))));
};
MENU_EK.push(["arena", "Arena", "arena", (c) => c.Level >= SEVIYE && c.Ek.a && c.Ek.a[1] + c.Ek.a[2] > 0 && c.Ek.a[5] !== haftaNo()]);
