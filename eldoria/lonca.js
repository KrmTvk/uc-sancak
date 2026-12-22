// ELDORIA 0.6.0: lonca, yoldaş ve lonca savaşı.
// Rakip loncaları ve yoldaşları oyun yönetir. Lonca kaydı karakterle birlikte saklanır (Ek.l).
import { yontem, sar, olay, Box, Text, Btn, Icon, Show, adli, oyun, KOMUT, ETKINLIK, AYAR, TOZ, tam, bugun } from "./yenilikler.js";
const { U, E } = window.eldoria;

const LONCA_SEVIYE = 7;
const SAVAS_SEVIYE = 10;
const KURMA = 500;
const TAVAN = 10;
export const ARMALAR = ["guild", "wolf", "flame", "skull", "frost", "spirit"];
const gerek = (v) => 150 + 130 * v;
const YOLDASLAR = [
  null,
  { id: "yoldas_savasci", ad: "Savaşçı yoldaş", seviye: 1, ikon: "class_warrior", yazi: "Yanında dövüşür." },
  { id: "yoldas_okcu", ad: "Okçu yoldaş", seviye: 3, ikon: "class_archer", yazi: "Uzaktan ok atar." },
  { id: "yoldas_saman", ad: "Şaman yoldaş", seviye: 5, ikon: "class_shaman", yazi: "Canın azalınca seni iyileştirir." },
];
const RAKIPLER = ["Kara Sancaklar", "Demir Yemin", "Gece Bekçileri", "Kızıl Tuğlar", "Yitik Ocak", "Boz Atlılar"];

/* ---------- Veri ---------- */
const yoldas = (id, name, model, o) => ({ id, name, model, level: 10, hp: 500, atk: 28, def: 9, xp: 0, gold: [0, 0], speed: 7.4, aggro: 6, leash: 22, behavior: "pet", range: 2.2, interval: 1.7, windup: 0.3, radius: 0.45, respawn: 18, scale: 0.96, boss: false, drops: [], ...o });
const rakip = (id, name, model, o) => ({ id, name, model, level: 12, hp: 420, atk: 31, def: 11, xp: 150, gold: [0, 0], speed: 4.9, aggro: 12, leash: 30, behavior: "pack", range: 2.3, interval: 1.7, windup: 0.5, radius: 0.5, respawn: 600, scale: 1, boss: false, drops: [], ...o });
const YARATIKLAR = [
  yoldas("yoldas_savasci", "Savaşçı Yoldaş", "warrior", {}),
  yoldas("yoldas_okcu", "Okçu Yoldaş", "archer", { range: 9, interval: 1.9 }),
  yoldas("yoldas_saman", "Şaman Yoldaş", "shaman", { range: 7, interval: 2.2 }),
  rakip("rakip_savasci", "Lonca Savaşçısı", "warrior", { hp: 560, def: 15, behavior: "brute", speed: 4.2 }),
  rakip("rakip_ninja", "Lonca Ninjası", "ninja", { hp: 330, atk: 34, speed: 5.6, onHit: "poison" }),
  rakip("rakip_okcu", "Lonca Okçusu", "archer", { hp: 320, behavior: "ranged", range: 9, shot: "arrow" }),
  rakip("rakip_buyucu", "Lonca Büyücüsü", "mage", { hp: 300, atk: 35, behavior: "ranged", range: 9, shot: "ember", onHit: "burn" }),
  rakip("rakip_yalaz", "Lonca Yalazı", "yalaz", { hp: 430, atk: 33, behavior: "brute", onHit: "burn" }),
  rakip("rakip_bey", "Lonca Beyi", "warrior", { hp: 2300, atk: 40, def: 16, xp: 700, behavior: "boss", range: 3, interval: 2.3, windup: 0.95, radius: 0.8, scale: 1.3, boss: true, title: "Rakip lonca" }),
];
const onceki = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  onceki(metin);
  metin["Data/monsters"] = JSON.stringify([...JSON.parse(metin["Data/monsters"]), ...YARATIKLAR]);
};

/* ---------- Kayıt ve güç ---------- */
sar(E.Character, "FromJson", (eski, veri, j) => {
  const c = eski(veri, j);
  const ham = j.$get$String("ek").$get$String("l");
  if (!c || ham.IsNull) return c;
  try {
    const o = JSON.parse(ham.ToString());
    if (E.Character.ValidName(o.a)) {
      const v = tam(o.v, 1, TAVAN);
      c.Ek.l = { a: o.a, s: tam(o.s, 0, ARMALAR.length - 1), v, x: tam(o.x, 0, gerek(v)), y: tam(o.y, 0, 3), z: tam(o.z, 0, 9999), g: [String(o.g?.[0] ?? "").slice(0, 10), tam(o.g?.[1], 0, 99)] };
    }
  } catch {}
  return c;
});
yontem(E.Character, "ComputeStats", function (eski) {
  const s = eski();
  const v = this.Ek.l?.v ?? 0;
  if (v) {
    s.Atk = Math.round(s.Atk * (1 + 0.01 * v));
    s.Hp = Math.trunc(s.Hp * (1 + 0.01 * v));
  }
  return s;
});

const W = E.World.prototype;
W.LoncaKazan = function (p, n) {
  const l = p.C.Ek.l;
  if (!l || l.v >= TAVAN || n <= 0) return;
  l.x += n;
  while (l.v < TAVAN && l.x >= gerek(l.v)) {
    l.x -= gerek(l.v);
    l.v++;
    p.RefreshStats();
    this.Toast(p, `${l.a} ${l.v}. seviyeye çıktı. Saldırı ve canın arttı.`, 1);
  }
  if (l.v >= TAVAN) l.x = 0;
  p.Touch();
};

/* ---------- Komutlar ---------- */
KOMUT.lkur = function (p, k) {
  const [ad, arma] = k.S.split("|");
  if (p.C.Ek.l) return;
  if (p.C.Level < LONCA_SEVIYE) return this.Fail(p, `Lonca ${LONCA_SEVIYE}. seviyede kurulur.`);
  if (!E.Character.ValidName(ad)) return this.Fail(p, "Lonca adı 2-16 karakter olmalı; harf ve rakam kullan.");
  if (p.C.Gold < KURMA) return this.Fail(p, "Altının yetmiyor.");
  p.C.Gold -= KURMA;
  p.C.Ek.l = { a: ad, s: tam(arma, 0, ARMALAR.length - 1), v: 1, x: 0, y: 1, z: 0, g: ["", 0] };
  p.RefreshStats();
  p.Touch();
  this.Emit(olay({ T: "lon", Src: p.Id, S: ad, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
};
/** N 1: 100 altın, 2: 1 Kadim Toz, 3: 1000 altın. */
KOMUT.lbag = function (p, k) {
  const l = p.C.Ek.l;
  if (!l || l.v >= TAVAN) return;
  if (k.N === 2) {
    if (!p.C.RemoveItem(TOZ, 1)) return this.Fail(p, "Kadim Tozun yok.");
    return this.LoncaKazan(p, 20);
  }
  const altin = k.N === 3 ? 1000 : 100;
  if (p.C.Gold < altin) return this.Fail(p, "Altının yetmiyor.");
  p.C.Gold -= altin;
  this.LoncaKazan(p, altin / 10);
};
KOMUT.lyol = function (p, k) {
  const l = p.C.Ek.l;
  if (!l || !(k.N >= 0 && k.N <= 3) || (k.N && l.v < YOLDASLAR[k.N].seviye)) return;
  l.y = k.N;
  p.YoldasAt = 0;
  p.Touch();
};
KOMUT.ldagit = function (p) {
  if (!p.C.Ek.l) return;
  delete p.C.Ek.l;
  p.RefreshStats();
  p.Touch();
  this.Toast(p, "Loncan dağıldı.", 0);
};
KOMUT.lsavas = function (p) {
  if (!p.C.Ek.l) return;
  if (p.C.Level < SAVAS_SEVIYE) return this.Fail(p, `Lonca savaşı ${SAVAS_SEVIYE}. seviyede açılır.`);
  this.EtkinligeGir(p, "lonca");
  if (this.sinama?.tur === "lonca" && !this.sinama.rakip) {
    this.sinama.rakip = RAKIPLER[this.rng.Int(0, RAKIPLER.length - 1)];
    this.sinama.taraf = (p.Side + this.rng.Int(1, 2)) % 3;
    this.Toast(p, "Rakibin: " + this.sinama.rakip, 1);
  }
};

/* ---------- Yoldaş ---------- */
yontem(E.World, "StepPlayer", function (eski, p) {
  eski(p);
  if (this.Tick % 10 !== 3) return;
  const y = p.Dead ? 0 : (p.C.Ek.l?.y ?? 0);
  const m = p.Yoldas ? this.FindMonster(p.Yoldas) : null;
  const var_ = m && !m.Dead && m.ExpireAt > this.Time;
  if (var_ && (!y || m.Def.Id !== YOLDASLAR[y].id || m.Def.Level !== p.C.Level)) {
    m.ExpireAt = 0;
    p.Yoldas = 0;
    p.YoldasAt = this.Time + 0.3;
    return;
  }
  if (!y || var_ || this.Time < (p.YoldasAt ?? 0)) return;
  const asil = this.Data.Monster(YOLDASLAR[y].id);
  const L = p.C.Level;
  const d = Object.assign(Object.create(Object.getPrototypeOf(asil)), asil, { Level: L, Hp: 200 + L * 45 });
  const grup = Object.assign(new E.SpawnGroup(), { MonsterId: d.Id, Center: E.Vec2.op_Addition(p.Pos, E.Vec2.op_Multiply(E.Vec2.FromYaw(p.Yaw + 140), 1.8)), Radius: 0.1, Count: 1 });
  const n = this.AddMonster(d, grup);
  n.Owner = p.Id;
  n.OwnerSide = p.Side;
  this.PlaceMonster(n);
  n.ExpireAt = 1e12;
  n.Yaw = p.Yaw;
  n.Yoldas = y;
  p.Yoldas = n.Id;
  p.YoldasAt = this.Time + 6;
  this.Emit(olay({ T: "smn", Src: p.Id, Dst: n.Id, X: n.Pos.X, Z: n.Pos.Z }));
});
/* Şamanın kurt ruhu yoldaşı göndermesin. */
yontem(E.World, "Summon", function (eski, p, y) {
  eski(p, y);
  const m = p.Yoldas ? this.FindMonster(p.Yoldas) : null;
  if (m && !m.Dead) m.ExpireAt = 1e12;
});
yontem(E.World, "StepPet", function (eski, m) {
  if (m.Yoldas === 2 && m.State === 2 && this.Time >= m.StateUntil) {
    const h = this.FindActor(m.Target);
    if (h && !h.Dead) this.Emit(olay({ T: "prj", Src: m.Id, Dst: h.Id, X: m.Pos.X, Z: m.Pos.Z, X2: h.Pos.X, Z2: h.Pos.Z, Dur: 0.18, S: "arrow" }));
  } else if (m.Yoldas === 3) {
    const p = this.FindPlayer(m.Owner);
    if (p && !p.Dead && p.Hp < p.MaxHp * 0.7 && this.Time >= (m.Sifa ?? 0)) {
      m.Sifa = this.Time + 9;
      m.Play(3, this.Time + 0.6);
      this.HealPlayer(p, Math.trunc(p.MaxHp * 0.12));
      this.Emit(olay({ T: "skl", Src: m.Id, S: "healing_wave", X: p.Pos.X, Z: p.Pos.Z, R: 4 }));
    } else if (m.State === 2 && this.Time >= m.StateUntil) {
      const h = this.FindActor(m.Target);
      if (h && !h.Dead) this.Emit(olay({ T: "prj", Src: m.Id, Dst: h.Id, X: m.Pos.X, Z: m.Pos.Z, X2: h.Pos.X, Z2: h.Pos.Z, Dur: 0.25, S: "spirit" }));
    }
  }
  eski(m);
});

/* ---------- Lonca deneyimi: buyruk, sınama, patron ---------- */
yontem(E.World, "QuestProgress", function (eski, p, tip, hedef) {
  eski(p, tip, hedef);
  if (tip === "trial") this.LoncaKazan(p, 5);
  else if (tip === "kill" && this.Data.Monster(hedef)?.Boss && !this.sinama) this.LoncaKazan(p, 25);
  else if (tip === "capture") this.LoncaKazan(p, 10);
});
const gun = KOMUT.gun;
KOMUT.gun = function (p, k) {
  const once = p.C.Ek.g?.o.slice();
  gun.call(this, p, k);
  if (once && p.C.Ek.g.o[k.N] !== once[k.N]) this.LoncaKazan(p, k.N === 3 ? 60 : 25);
};

/* ---------- Lonca savaşı ---------- */
const KADRO = [
  ["rakip_savasci", "rakip_ninja", "rakip_okcu"],
  ["rakip_yalaz", "rakip_ninja", "rakip_buyucu", "rakip_okcu"],
  ["rakip_bey", "rakip_savasci", "rakip_buyucu", "rakip_okcu"],
];
ETKINLIK.lonca = {
  no: 2,
  alan: AYAR.meydan,
  yazi: {
    dalga: (n) => n + ". tur",
    basla: (n) => [n === 3 ? "Son tur" : n + ". tur", n === 3 ? "Rakip loncanın beyi meydana indi" : "Rakip lonca saldırıyor"],
    gecti: (n) => [n === 3 ? "Zafer!" : n + ". tur senin", n === 3 ? "Rakip lonca dağıldı" : "Rakip yeniden toplanıyor"],
    son: (n, kazandi) => (kazandi ? ["Lonca savaşı kazanıldı", "Sancağın meydanda dalgalanıyor"] : ["Lonca savaşı kaybedildi", n ? n + " tur aldın" : "Yoldaşların seni bekliyor"]),
  },
  kur(burada, s) {
    const L = Math.max(...burada.map((p) => p.C.Level));
    const kalabalik = 1 + 0.4 * (burada.length - 1);
    const kadro = KADRO[s.dalga - 1];
    kadro.forEach((id, i) => {
      const asil = this.Data.Monster(id);
      this.EtkinlikDusmani(asil, { seviye: L + s.dalga - 1, can: (asil.Boss ? 0.85 : 0.9) * kalabalik, hasar: 0.85, xp: 0.35, aci: -45 + i * (90 / (kadro.length - 1)), uzak: 8.5, ozel: { Faction: s.taraf ?? -1 } });
    });
    return s.dalga === 3;
  },
  gecti(burada, s) {
    for (const p of burada) {
      const c = p.C;
      this.Dinlendir(p, 0.4, 0.6);
      const son = s.dalga === 3;
      let pay = 1;
      const l = c.Ek.l;
      if (son && l) {
        const t = bugun();
        if (l.g[0] !== t) l.g = [t, 0];
        pay = l.g[1]++ < 3 ? 1 : 0.4; // günde üç savaş tam ödül
        l.z++;
      }
      this.Odullendir(p, {
        altin: Math.round((son ? 60 + c.Level * 14 : 20 + c.Level * 4) * pay),
        xp: Math.round((c.Level < 20 ? E.GameData.XpForNext(c.Level) * (son ? 0.07 : 0.02) : son ? 500 : 120) * pay),
        seref: son ? Math.round(40 * pay) : 5,
        esya: son && pay === 1 ? [[TOZ, 2]] : [],
      });
      if (son) this.LoncaKazan(p, Math.round(130 * pay));
    }
    return s.dalga < 3;
  },
  bitti(s, kazanildi) {
    if (!kazanildi) for (const id of s.kimler) this.FindPlayer(id) && this.LoncaKazan(this.FindPlayer(id), 15);
  },
};

/* ---------- Ekran ---------- */
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  if (o.T !== "lon") return eski(o);
  this.fx.Column(this.fx.Ground(new E.Vec2().$ctor(o.X, o.Z)), new U.Color(1, 0.8, 0.35));
  this.hud.Banner(o.S, "Loncan kuruldu", 3);
  this.sound.Play("horn", 1, 0, 1.1);
});
yontem(E.Hud, "$ctor", function (eski, kok) {
  eski(kok);
  const b = adli(Btn("", "menu-btn", () => this.MenuPressed?.("lonca")), "btn-lonca");
  b.Add(Icon("guild", "menu-icon"));
  const ayar = kok.Q("btn-settings");
  ayar.el.parentNode.insertBefore(b.el, ayar.el);
  return this;
});
yontem(E.Hud, "Refresh", function (eski, s, ...a) {
  eski(s, ...a);
  if (this.$lonca === s.SelfVersion) return;
  this.$lonca = s.SelfVersion;
  const c = s.Self;
  this.root.Q("player-name").text = c.Name + (c.Ek.l ? "  ·  " + c.Ek.l.a : "");
  Show(this.root.Q("btn-lonca"), c.Level >= LONCA_SEVIYE);
  this.root.Q("btn-lonca").EnableInClassList("alert", c.Level >= LONCA_SEVIYE && !c.Ek.l && c.Gold >= KURMA);
});
yontem(E.Hud, "Begin", function (eski, s) {
  this.$lonca = -1;
  eski(s);
});
yontem(E.GameRoot, "Menu", function (eski, ad) {
  if (ad !== "lonca") return eski(ad);
  if (!this.Session) return;
  const acik = this.Panels.Open && this.Panels.Kind === ad;
  this.Panels.Close();
  if (!acik) this.Panels.Begin(ad);
});
yontem(E.Panels, "Rebuild", function (eski) {
  eski();
  if (this.kind === "lonca") this.Lonca();
});
E.Panels.prototype.Lonca = function () {
  const c = this.s.Self;
  const l = c.Ek.l;
  this.foot.Add(Btn("Kapat", "btn", () => this.Close()));
  if (!l) return this.LoncaKur(c);
  this.title.text = l.a;
  this.note.text = "Seviye " + l.v;
  const son = l.v >= TAVAN;

  const dolu = Box("bar-fill xp-fill", []);
  dolu.style.width = U.Length.Percent(son ? 100 : (l.x / gerek(l.v)) * 100);
  this.body.Add(Box("lonca-bas", [Icon(ARMALAR[l.s], "lonca-arma"), Box("lonca-bilgi", [Text(son ? "En üst seviye" : `Lonca deneyimi ${this.Num(l.x)} / ${this.Num(gerek(l.v))}`, "item-row-title"), Box("bar lonca-bar", [dolu]), Text(`Saldırı ve can +%${l.v}. Kazanılan savaş: ${l.z}`, "item-row-sub")])]));

  if (!son) {
    this.body.Add(Text("Bağış", "section"));
    const sira = Box("row bagis", []);
    const bag = (yazi, n, olur) => {
      const b = Btn(yazi, "btn small", () => this.s.Request("lbag", 0, n, ""));
      b.SetEnabled(olur);
      sira.Add(b);
    };
    bag("100 altın", 1, c.Gold >= 100);
    bag("1.000 altın", 3, c.Gold >= 1000);
    bag(`Kadim Toz (${c.CountOf(TOZ)})`, 2, c.CountOf(TOZ) > 0);
    this.body.Add(sira);
    this.body.Add(Text("Buyruklar, sınama, kule, patronlar ve sancak taşları da loncana deneyim kazandırır.", "text muted"));
  }

  this.body.Add(Text("Yoldaşın", "section"));
  YOLDASLAR.forEach((y, i) => {
    if (!y) return;
    const acik = l.v >= y.seviye;
    const b = l.y === i ? Btn("Gönder", "btn small", () => this.s.Request("lyol", 0, 0, "")) : Btn("Çağır", "btn small" + (acik ? " primary" : ""), () => this.s.Request("lyol", 0, i, ""));
    b.SetEnabled(acik);
    this.Satir(y.ikon, y.ad, acik ? y.yazi : `Lonca ${y.seviye}. seviyede açılır.`, b);
  });

  this.body.Add(Text("Lonca savaşı", "section"));
  const kalan = l.g[0] === bugun() ? Math.max(0, 3 - l.g[1]) : 3;
  this.body.Add(Text(`Kadim Meydan'da rakip bir loncaya karşı üç tur. Rakipleri bilgisayar yönetir. Tam ödüllü kalan savaş: ${kalan}/3.`, "text"));
  if (c.Level < SAVAS_SEVIYE) this.body.Add(Text(SAVAS_SEVIYE + ". seviyede açılır.", "text gold"));
  else
    this.foot.Add(
      Btn("Savaşa gir", "btn primary", () => {
        this.s.Request("lsavas", 0, 0, "");
        this.Close();
      }),
    );
  const dagit = Btn(this.$dagit ? "Emin misin? Loncan silinir" : "Loncayı dağıt", "btn small" + (this.$dagit ? " danger" : ""), () => {
    if (!this.$dagit) {
      this.$dagit = true;
      return this.Rebuild();
    }
    this.$dagit = false;
    this.s.Request("ldagit", 0, 0, "");
  });
  this.body.Add(dagit);
};
E.Panels.prototype.LoncaKur = function (c) {
  this.title.text = "Lonca kur";
  this.note.text = this.Num(c.Gold) + " altın";
  this.body.Add(Text(`Kendi sancağını aç. Loncan seviye atladıkça güçlenirsin, yanına yoldaş çağırır ve rakip loncalarla savaşırsın. Ücreti ${KURMA} altın.`, "text"));
  this.body.Add(Text("Adı", "section"));
  const ad = E.FrontScreens.Input("Lonca adı", this.$lad ?? "", false, 16, (v) => (this.$lad = v));
  ad.i.addEventListener("input", () => (this.$lad = ad.value));
  this.body.Add(ad);
  this.body.Add(Text("Arması", "section"));
  const sira = Box("wrap", []);
  this.$larma ??= 0;
  const dugmeler = ARMALAR.map((k, i) => {
    const b = Btn("", "slot" + (i === this.$larma ? " selected" : ""), () => {
      this.$larma = i;
      dugmeler.forEach((d, j) => d.EnableInClassList("selected", j === i));
    });
    b.Add(Icon(k, "slot-icon"));
    sira.Add(b);
    return b;
  });
  this.body.Add(sira);
  const kur = Btn("Loncayı kur", "btn primary", () => {
    const v = (this.$lad ?? "").trim();
    if (!E.Character.ValidName(v)) return oyun().Hud.Toast("Lonca adı 2-16 karakter olmalı", false);
    this.s.Request("lkur", 0, 0, v + "|" + this.$larma);
  });
  kur.SetEnabled(c.Gold >= KURMA);
  this.foot.Add(kur);
};
yontem(E.Panels, "Close", function (eski) {
  this.$dagit = false;
  eski();
});
