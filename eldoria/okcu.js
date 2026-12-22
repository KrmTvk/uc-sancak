// ELDORIA 0.4.0: Okçu sınıfı ve eğitmende sınıf değiştirme.
// Model "archer" ile uçan ok "arrow" assets/pack3.json içindedir; simgeler assets/manifest.json içinde.
import { sar, yontem, V, olay, Box, Text, Btn, Icon, KOMUT, aktifAlan } from "./yenilikler.js";
const { U, E } = window.eldoria;

/* ---------- Veri ---------- */
const SINIF = {
  id: "archer",
  name: "Okçu",
  role: "Uzun menzil, hareketli",
  desc: "En uzaktan o vurur. Yakına gelen olursa geri sıçrar, okunu yine de atar.",
  model: "archer",
  projectile: "arrow",
  hp: 114,
  hpPerLevel: 17.5,
  mp: 70,
  mpPerLevel: 7,
  atk: 12.5,
  atkPerLevel: 2.5,
  def: 3.5,
  defPerLevel: 0.95,
  crit: 0.12,
  range: 11,
  interval: 1.15,
  speed: 5.7,
  hitDelay: 0.3,
  starter: "hunting_bow",
  skills: ["piercing_arrow", "leap_shot", "arrow_rain"],
  specs: [
    { id: "sniper", name: "Keskin Nişancı", desc: "Saldırı +%6, kritik gücü +%35. Yaralı hedefi tek okla bitirir.", skill: "heart_shot", atk: 0.06, critPower: 0.35 },
    { id: "hunter", name: "Avcı", desc: "Can +%12, hız +%8, saldırı +%8. Kapan kurup düşmanları olduğu yere çiviler.", skill: "hunter_trap", hp: 0.12, speed: 0.08, atk: 0.08 },
  ],
};

const yetenek = (o) => ({ cls: "archer", radius: 0, status: "", statusDur: 0, statusVal: 0, ...o });
const YETENEKLER = [
  yetenek({ id: "piercing_arrow", name: "Delici Ok", level: 1, mp: 10, cooldown: 5, range: 12.5, power: 2.0, type: "bolt", icon: "arrow", desc: "Yayı sonuna kadar gerer, zırh delen bir ok atar." }),
  yetenek({ id: "leap_shot", name: "Geri Sıçrayış", level: 3, mp: 14, cooldown: 9, range: 0, radius: 3.8, power: 1.1, type: "nova", status: "slow", statusDur: 3, statusVal: 0.5, icon: "leap", desc: "Çevrendekilere ok saçıp yavaşlatır ve geriye sıçrarsın." }),
  yetenek({ id: "arrow_rain", name: "Ok Yağmuru", level: 5, mp: 23, cooldown: 14, range: 12, radius: 3.8, power: 1.9, type: "aoe", status: "slow", statusDur: 2.5, statusVal: 0.35, icon: "arrow_rain", desc: "Hedefin çevresine gökten ok yağdırır ve yavaşlatır." }),
  yetenek({ id: "heart_shot", name: "Kalbe Nişan", level: 10, mp: 26, cooldown: 12, range: 14, power: 2.9, type: "bolt", icon: "heart_shot", desc: "Tek ve ağır bir ok. Canı %35'in altındaki hedefe %80 fazla hasar verir.", execute: 0.8 }),
  yetenek({ id: "hunter_trap", name: "Avcı Kapanı", level: 10, mp: 24, cooldown: 15, range: 11, radius: 3.4, power: 1.7, type: "aoe", status: "stun", statusDur: 2, icon: "trap", desc: "Hedefin altına kapan atar; içindekiler yaralanır ve 2 saniye kıpırdayamaz.", delay: 0.6 }),
];

const yay = (id, name, level, rarity, price, atk, crit, desc) => ({ id, name, type: "weapon", cls: "archer", level, rarity, price, icon: "bow", atk, ...(crit ? { crit } : {}), desc });
const YAYLAR = [
  yay("hunting_bow", "Av Yayı", 1, "common", 12, 3, 0, "Tavşan için yapılmış. Şimdilik idare eder."),
  yay("yew_bow", "Porsuk Yayı", 3, "rare", 70, 7, 0.02, "Porsuk ağacından, elde inatçı, hedefte sadık."),
  yay("wind_bow", "Rüzgâr Yayı", 6, "epic", 210, 14, 0.04, "Kirişi çekince uğultu kesilir."),
  yay("falcon_bow", "Doğan Yayı", 10, "epic", 620, 23, 0.06, "Kolları doğan kanadı gibi kıvrılır."),
  yay("dragon_string", "Ejder Kirişi", 15, "legendary", 1700, 37, 0.09, "Kirişi Vorath'ın soyundan. Bir daha kopmaz."),
];

const onceki = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  onceki(metin);
  const ekle = (ad, l) => (metin["Data/" + ad] = JSON.stringify([...JSON.parse(metin["Data/" + ad]), ...l]));
  ekle("classes", [SINIF]);
  ekle("skills", YETENEKLER);
  ekle("items", YAYLAR);
};

/* ---------- Geri sıçrayış: altı adımda yaklaşık dört metre ---------- */
yontem(E.World, "UseSkill", function (eski, p, sira, hedef) {
  const y = p.C.SkillAt(this.Data, sira);
  const once = p.SkillReady[sira];
  eski(p, sira, hedef);
  if (y?.Id !== "leap_shot" || p.SkillReady[sira] === once) return;
  const h = this.Target(p, hedef) ?? this.Target(p, p.Target) ?? this.NearestFoe(p, 8);
  if (h) this.Face(p, h.Pos);
  E.World.ClearIntent(p);
  p.Sicra = { yon: E.Vec2.FromYaw(p.Yaw + 180), adim: 6 };
});
yontem(E.World, "StepPlayer", function (eski, p) {
  eski(p);
  if (!p.Sicra) return;
  if (p.Dead || p.Stunned || p.Sicra.adim-- <= 0) return void (p.Sicra = null);
  const yeni = E.World.MoveStep(this.Zone, p.Pos, p.Sicra.yon, 13.5, 0.05, 0.42);
  // Sınama sürerken sıçrayış oyuncuyu meydandan dışarı atmasın.
  const alan = aktifAlan(this, p.Pos);
  const uzak = (v) => Math.hypot(v.X - alan.x, v.Z - alan.z);
  if (alan && uzak(yeni) > alan.r && uzak(yeni) > uzak(p.Pos)) return void (p.Sicra = null);
  p.Pos = yeni;
});
yontem(E.World, "Isinla", function (eski, p, ...a) {
  p.Sicra = null;
  eski(p, ...a);
});

/* ---------- Sınıf değiştirme ---------- */
const sinifUcreti = (c) => c.Level * 25;
const silahlar = (veri, id) => [...veri.Items.Values].filter((d) => d.Type === 0 && d.ClassId === id);
KOMUT.sinif = function (p, k) {
  const c = p.C;
  const yeni = this.Data.Class(k.S);
  if (!yeni || yeni === c.Class || this.NearNpc(p, "quest") == null) return;
  if (this.Time < p.CombatUntil) return this.Fail(p, "Savaşın içindeyken sınıf değiştiremezsin.");
  if (c.Gold < sinifUcreti(c)) return this.Fail(p, "Altının yetmiyor.");
  c.Gold -= sinifUcreti(c);
  // Eski sınıfın silahları aynı kademede yeni sınıfın silahına döner, artısı kalır.
  const eskiler = silahlar(this.Data, c.Class.Id);
  const yeniler = silahlar(this.Data, yeni.Id);
  for (const s of [...c.Equip, ...c.Bag]) {
    const i = s ? eskiler.indexOf(s.Def) : -1;
    if (i >= 0) s.Def = yeniler[i];
  }
  if (c.Ek.g) c.Ek.g.s ??= c.Class.Id;
  c.Class = yeni;
  c.Spec = "";
  p.SkillReady.fill(this.Time);
  p.Statuses.Clear();
  p.Sicra = null;
  E.World.ClearIntent(p);
  p.RefreshStats();
  p.Hp = p.MaxHp;
  p.Mp = p.MaxMp;
  p.Touch();
  this.Emit(olay({ T: "snf", Src: p.Id, S: yeni.Id, X: p.Pos.X, Z: p.Pos.Z }));
};

/* ---------- Görünüm ---------- */
const OKLAR = { arrow: 1, bone_arrow: 1, piercing_arrow: 1.35, heart_shot: 1.6 };
const RENK = {
  arrow: [1, 0.9, 0.66],
  piercing_arrow: [1, 0.76, 0.32],
  heart_shot: [1, 0.32, 0.28],
  arrow_rain: [1, 0.84, 0.5],
  leap_shot: [0.55, 1, 0.78],
  hunter_trap: [0.82, 0.88, 1],
};
sar(E.Effects, "KindColor", (eski, k) => (RENK[k] ? new U.Color(...RENK[k]) : eski(k)));
yontem(E.Effects, "Shoot", function (eski, bas, son, hedef, bekle, sure, tur) {
  const boy = OKLAR[tur];
  if (!boy) return eski(bas, son, hedef, bekle, sure, tur);
  if (tur !== "bone_arrow") bas = new U.Vector3(bas.x, bas.y + (hedef ? 0.3 : 0), bas.z);
  eski(bas, son, hedef, bekle, sure, tur);
  const a = this.shots.a[this.shots.Count - 1];
  a.Arc = 0.2;
  a.Ok = boy;
  a.Model = E.Art.Spawn("arrow", this.transform);
  a.Model.transform.localScale = U.Vector3.op_Multiply(U.Vector3.one, boy);
  a.Model.transform.position = bas;
  a.Model.SetActive(false);
});
yontem(E.Effects, "Tick", function (eski, dt) {
  const oklar = this.shots.a.filter((a) => a.Ok && a.Delay <= dt);
  for (const a of oklar) a.$once = a.Model.transform.position;
  eski(dt);
  for (const a of oklar) {
    if (U.$dead(a.Model)) continue;
    const p = a.Model.transform.position;
    let yon = U.Vector3.op_Subtraction(p, a.$once);
    if (yon.sqrMagnitude < 1e-5) yon = U.Vector3.op_Subtraction(a.To, a.From);
    a.Model.transform.rotation = U.Quaternion.LookRotation(yon);
    if (a.Age > 0) this.Puff(p, U.Color.op_Multiply(a.Color, a.Ok > 1 ? 0.7 : 0.28), 0.1 * a.Ok, 0.02, a.Ok > 1 ? 0.3 : 0.16, true);
  }
});

const okcuMu = (r, id) => {
  const g = r.Views.a.find((x) => x.Snap.Id === id && x.Snap.Kind === 0);
  return !!g && r.session.Data.Classes.a[g.Snap.Def].Id === "archer";
};
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  const yer = V(o.X, o.Z);
  if (o.T === "swg" && okcuMu(this, o.Src)) return; // yayın savurma izi olmaz
  if (o.T === "snf") {
    this.fx.Column(this.fx.Ground(yer), new U.Color(1, 0.8, 0.35));
    this.sound.Play("levelup", 0.8, E.Vec2.Distance(yer, this.session.SelfPos), 1.15);
    if (o.Src === this.session.Latest.SelfId) this.hud.Banner(this.session.Data.Class(o.S).Name, "Yeni sınıfın hazır", 2.8);
    return;
  }
  if (o.T === "imp" && o.S === "hunter_trap") {
    this.fx.Burst(yer, o.R, new U.Color(...RENK.hunter_trap), false);
    this.fx.Sparks(U.Vector3.op_Addition(this.fx.Ground(yer), U.Vector3.up), new U.Color(1, 0.86, 0.5), 22, 4);
    this.sound.Play("anvil", 0.9, E.Vec2.Distance(yer, this.session.SelfPos), 0.8);
    return;
  }
  eski(o);
});
yontem(E.WorldRenderer, "Skill", function (eski, o, v, uzak) {
  const hedef = V(o.X2, o.Z2);
  switch (o.S) {
    case "arrow_rain": {
      if (v) v.$yagmur = true;
      this.fx.WarnCircle(hedef, o.R, 0.55);
      const yer = this.fx.Ground(hedef);
      for (let i = 0; i < 16; i++) {
        const a = i * 2.4;
        const r = o.R * Math.sqrt((i + 0.5) / 16);
        const p = new U.Vector3(yer.x + Math.cos(a) * r, yer.y, yer.z + Math.sin(a) * r);
        this.fx.Shoot(new U.Vector3(p.x - 1.4, p.y + 9, p.z - 1.4), p, null, 0.24 + i * 0.022, 0.26, "arrow");
      }
      this.sound.Play("shoot", 1, uzak, 0.75);
      break;
    }
    case "leap_shot": {
      const yer = this.fx.Ground(V(o.X, o.Z));
      if (v) v.$zipla = U.Time.time;
      for (let i = 0; i < 8; i++) {
        const a = (i / 8) * 6.283;
        const y = new U.Vector3(yer.x, yer.y + 1.2, yer.z);
        this.fx.Shoot(y, new U.Vector3(yer.x + Math.cos(a) * o.R, yer.y + 0.1, yer.z + Math.sin(a) * o.R), null, 0, 0.22, "arrow");
      }
      this.fx.Puff(U.Vector3.op_Addition(yer, U.Vector3.op_Multiply(U.Vector3.up, 0.3)), new U.Color(0.8, 0.78, 0.7, 0.5), 0.8, 2.6, 0.5, false);
      this.sound.Play("swing", 1, uzak, 1.25);
      break;
    }
    case "hunter_trap":
      this.fx.WarnCircle(hedef, o.R, o.Dur || 0.6);
      this.sound.Play("shoot", 0.8, uzak, 0.7);
      break;
    case "piercing_arrow":
    case "heart_shot":
      if (v) this.fx.Sparks(U.Vector3.op_Addition(v.Chest, v.transform.forward), new U.Color(...RENK[o.S]), o.S === "heart_shot" ? 18 : 8, 2.2);
      if (o.S === "heart_shot") this.fx.WarnCircle(hedef, 1.1, 0.45);
      this.sound.Play("shoot", 1, uzak, o.S === "heart_shot" ? 0.65 : 0.85);
      break;
    default:
      eski(o, v, uzak);
  }
});
/* Yağmurda yay göğe nişan alır; sıçrayışta ayaklar yerden kesilir. */
yontem(E.EntityVisual, "Animate", function (eski, s, dt) {
  if (s.Anim === 3 && this.player?.Has("Yagmur")) {
    if (s.AnimSeq !== this.seq && this.$yagmur) {
      this.$yagmur = false;
      this.$gok = this.seq = s.AnimSeq;
      this.player.Play("Yagmur", false, true, 1);
    }
    if (this.$gok === s.AnimSeq) return void this.player.Update(dt);
  } else this.$gok = -1;
  eski(s, dt);
});
yontem(E.EntityVisual, "Sync", function (eski, g, zemin, dt) {
  eski(g, zemin, dt);
  const k = (U.Time.time - (this.$zipla ?? -9)) / 0.34;
  if (k < 1) {
    const p = this.transform.position;
    this.transform.position = new U.Vector3(p.x, p.y + Math.sin(k * Math.PI) * 0.75, p.z);
  }
});
/* Sınıfı değişen oyuncunun gövdesi de değişsin. */
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  eski(dt);
  for (const g of this.Views.a) {
    if (g.Snap.Kind !== 0) continue;
    const v = this.Find(g.Snap.Id);
    if (v && v.name !== (this.session.$model?.(g.Snap) ?? this.session.Data.Classes.a[g.Snap.Def].Model)) {
      this.Park(v);
      this.live.Remove(g.Snap.Id);
    }
  }
});
yontem(E.Hud, "Refresh", function (eski, s, ...a) {
  const id = s.Self.Class.Id;
  if (this.$sinif !== id) {
    this.$sinif = id;
    this.skillKey = "";
    E.UiRoot.SetIcon(this.root.Q("avatar-icon"), "class_" + id);
  }
  eski(s, ...a);
});

/* ---------- Eğitmende sınıf penceresi ---------- */
yontem(E.Panels, "Npc", function (eski) {
  eski();
  if (!this.npc.Id.startsWith("trainer_")) return;
  const b = Btn("Sınıf değiştir", "btn", () => {
    this.$sec = "";
    this.Go("sinif");
  });
  this.foot.el.prepend(b.el);
});
yontem(E.Panels, "Rebuild", function (eski) {
  eski();
  if (this.kind === "sinif") this.Siniflar();
});
E.Panels.prototype.Siniflar = function () {
  const c = this.s.Self;
  const ucret = sinifUcreti(c);
  this.title.text = "Sınıf değiştir";
  this.note.text = this.Num(c.Gold) + " altın";
  this.foot.Add(Btn("Geri", "btn", () => this.Go("npc")));
  this.body.Add(
    Text(
      `Ücreti ${this.Num(ucret)} altın. Seviyen, altının ve zırhın kalır; silahın aynı güçte yeni sınıfının silahına dönüşür.` + (c.Spec ? " Uzmanlığını yeniden seçersin." : ""),
      "text",
    ),
  );
  for (const k of this.s.Data.Classes.a) {
    const simdi = k.Id === c.Class.Id;
    const kesin = this.$sec === k.Id;
    const b = simdi
      ? Text("Şu anki", "text muted alindi")
      : Btn(kesin ? "Kesin seç" : "Seç", "btn small" + (kesin ? " primary" : ""), () => {
          if (!kesin) {
            this.$sec = k.Id;
            return this.Rebuild();
          }
          this.$sec = "";
          this.s.Request("sinif", 0, 0, k.Id);
          this.Close();
        });
    if (!simdi) b.SetEnabled(c.Gold >= ucret);
    this.body.Add(Box("item-row", [Icon("class_" + k.Id, "slot-icon"), Box("item-row-body", [Text(k.Name, "item-row-title"), Text(k.Role + ". " + k.Desc, "item-row-sub")]), b]));
  }
};
