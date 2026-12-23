// ELDORIA 0.8.0: dolu başkentler. Pazar tezgâhları, çeşme, fenerler, ağaçlar ve meydanda gezen gezginler.
import { yontem, V, Box, Text, Btn, Icon, Show, adli, oyun } from "./yenilikler.js";
const { U, E, R } = window.eldoria;

/* Başkentin krokisi: Ateş ülkesine göre yazılır (x sağ, z kapıya doğru), öteki ülkeler için döndürülür. */
export const TEZGAHLAR = [
  { id: "azik", ad: "Azık Tezgâhı", m: "tezgah_meyve", x: 11.4, z: 5.9, satici: "Gökçe", model: "npc_merchant_k", ikon: "azik" },
  { id: "silah", ad: "Çelik Tezgâhı", m: "tezgah_silah", x: 8.0, z: 10.2, satici: "Baran", model: "npc_smith", ikon: "sword" },
  { id: "kumas", ad: "Zırh ve Kumaş", m: "tezgah_kumas", x: -8.0, z: 10.2, satici: "Selcen", model: "npc_trainer_k", ikon: "armor" },
  { id: "iksir", ad: "İksir Tezgâhı", m: "tezgah_iksir", x: -11.6, z: 6.1, satici: "Umay", model: "npc_healer", ikon: "potion_hp" },
  { id: "maden", ad: "Taş ve Tılsım", m: "tezgah_comlek", x: 11.9, z: -6.2, satici: "Yaman", model: "npc_merchant", ikon: "ore" },
  { id: "balik", ad: "Balıkçı", m: "tezgah_balik", x: -11.9, z: -3.4, satici: "Doruk", model: "npc_merchant", ikon: "balik" },
];
const bak = (x, z) => (Math.atan2(-x, -z) * 180) / Math.PI;
/** Krokideki noktayı ülke f'nin başkentine taşır. */
export const yerlestir = (f, x, z) => {
  const a = (f * 120 * Math.PI) / 180, c = Math.cos(a), s = Math.sin(a), X = x, Z = z - 108;
  return [X * c + Z * s, -X * s + Z * c];
};

const onceki = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  onceki?.(metin);
  const z = JSON.parse(metin["Data/zone"]);
  const kutu = (a, b) => ({ t: "b", a, b }), yuvarlak = (a) => ({ t: "c", a, b: 0 });
  Object.assign(z.colliders, {
    ...Object.fromEntries(TEZGAHLAR.map((t) => [t.m, kutu(1.85, 1.15)])),
    cesme: yuvarlak(2.4), fener: yuvarlak(0.26), bayrak_ip: { t: "b2", a: 4.6, b: 0.2 }, saksi: kutu(0.9, 0.36), bank: kutu(0.95, 0.32), saman: kutu(1.2, 0.6), kiraz: yuvarlak(0.5), iskele: null,
  });
  // Meydanda tezgâhların yerini tutan eski parçalar kalkar
  const eskiler = new Set(["stall", "barrel", "crate", "cart", "dummy"]);
  z.props = z.props.filter((p) => !(eskiler.has(p.m) && z.safe.some((s) => Math.hypot(p.x - s.x, p.z - s.z) < 18)));
  for (let f = 0; f < 3; f++) {
    const koy = (m, x, y, r = 0, s = 1) => {
      const [X, Z] = yerlestir(f, x, y);
      z.props.push({ m, x: +X.toFixed(2), z: +Z.toFixed(2), r: +(((r + f * 120) % 360) + 360).toFixed(1) % 360, s, f });
    };
    for (const t of TEZGAHLAR) koy(t.m, t.x, t.z, bak(t.x, t.z));
    koy("cesme", 0, 0);
    for (const a of [17, 73, 107, 163]) for (const s of [1, -1]) koy("fener", Math.sin((a * s * Math.PI) / 180) * 15.6, Math.cos((a * s * Math.PI) / 180) * 15.6, a * s + 90);
    koy("bayrak_ip", 0, -16.2);
    koy("bayrak_ip", 16.4, 0, 90);
    koy("bayrak_ip", -16.4, 0, 90);
    koy("bayrak_ip", 0, 17.4);
    for (const s of [1, -1]) {
      koy("bank", 5.1 * s, 2.6, bak(5.1 * s, 2.6));
      koy("bank", 5.1 * s, -2.6, bak(5.1 * s, -2.6));
      koy("saksi", 8.2 * s, -13.0, bak(8.2 * s, -13.0));
      koy("saksi", 14.7 * s, 5.1, 90);
      koy("saksi", 4.9 * s, 14.4, 12 * s);
      koy("kiraz", 19.2 * s, -7.8, 40 * s, 0.95);
      koy("kiraz", 18.7 * s, 8.8, 130 * s, 0.88);
      koy("kiraz", 9.6 * s, 18.4, 220 * s, 0.92);
      koy("kiraz", 11.2 * s, -17.0, 310 * s, 1);
      koy("barrel", 14.4 * s, 7.6, 20);
      koy("crate", 13.4 * s, 8.6, 35);
      koy("crate", 10.6 * s, 11.8, 12);
      koy("barrel", 14.3 * s, -8.2, 70);
      koy("flowers", 7.2 * s, 17.0, 0, 1.2);
    }
    koy("saman", 18.2, 3.9, 60);
    koy("saman", -18.0, -4.6, 120);
    koy("dummy", -18.4, 4.4, 90);
    koy("dummy", -18.9, 6.3, 80);
    koy("cart", 8.6, -15.6, 60);
    for (let i = 0; i < 34; i++) {
      const a = i * 2.399, r = 17.4 + ((i * 7) % 11) * 0.42;
      const x = Math.sin(a) * r, y = Math.cos(a) * r;
      if (Math.min(Math.abs(x), Math.abs(y)) > 4.8) koy(i % 3 ? "flowers" : "bush", x, y, i * 50, 0.9 + (i % 4) * 0.12);
    }
  }
  // Büyük göllere iskele
  for (const p of z.props.filter((q) => q.m === "pool")) {
    const s = p.s ?? 1;
    const ev = z.safe.reduce((a, b) => (Math.hypot(a.x - p.x, a.z - p.z) < Math.hypot(b.x - p.x, b.z - p.z) ? a : b));
    if (s < 1.1) continue;
    const u = Math.hypot(ev.x - p.x, ev.z - p.z), x = (ev.x - p.x) / u, y = (ev.z - p.z) / u, d = 2.55 * s + 0.75;
    z.props.push({ m: "iskele", x: +(p.x + x * d).toFixed(2), z: +(p.z + y * d).toFixed(2), r: +(((Math.atan2(-x, -y) * 180) / Math.PI + 360) % 360).toFixed(1), s: 1, f: ev.f });
  }
  metin["Data/zone"] = JSON.stringify(z);
};

/* Kamera biraz alçaldı: kale, gök ve tezgâhlar kadraja girsin. */
const EGIM = 15;
yontem(E.CameraRig, "Snap", function (eski, y) {
  eski(y);
  this.pitch = EGIM;
  this.focusHeight = 1.75;
  this.portraitDistance = 8.9;
});

/* ---------- Kalabalık ---------- */
const ADLAR = ["Alper", "Ceren", "Kutlu", "Defne", "Toprak", "Ayça", "Sarp", "Mira", "Çağan", "Nil", "Ilgaz", "Ece", "Bora Han", "Şirin", "Atlas", "Pelin"];
const KILIK = ["warrior", "mage", "ninja", "shaman", "archer", "yalaz", "soldier", "npc_trainer_k"];
const HALKA = 7.4;
const adet = () => [[6, 0], [6, 3], [6, 7]][E.GameSettings.Quality] ?? [6, 4];
let kalabalik = null;
const sil = () => {
  if (!kalabalik) return;
  for (const k of kalabalik.l) {
    U.Object.Destroy(k.v.gameObject);
    k.el?.remove();
  }
  kalabalik = null;
};
export const tezgahYeri = (f, t, d = 0) => {
  const u = Math.hypot(t.x, t.z);
  return V(...yerlestir(f, t.x - (t.x / u) * d, t.z - (t.z / u) * d));
};
/* Yürüyüş: koşu hareketinin yarısı, ayakta duruşla karıştırılır. */
const Q = new R.THREE.Quaternion(), Q0 = new R.THREE.Quaternion();
export const yuru = (v) => {
  const c = v.player?.clips;
  if (!c || c.ContainsKey("Walk") || !c.ContainsKey("Run")) return;
  const w = c.get_Item("Run").$clip.clone(), dur = c.get_Item("Idle").$clip;
  w.name = "Walk";
  for (const t of w.tracks) {
    const d = dur.tracks.find((q) => q.name === t.name);
    if (!d) continue;
    const n = t.getValueSize();
    t.values = t.values.slice();
    if (n === 4) {
      Q0.fromArray(d.values);
      for (let i = 0; i < t.values.length; i += 4) Q.fromArray(t.values, i).slerp(Q0, 0.48).toArray(t.values, i);
    } else for (let i = 0; i < t.values.length; i++) t.values[i] = t.values[i] * 0.4 + d.values[i % n] * 0.6;
  }
  c.set_Item("Walk", { $clip: w });
};
const levha = (k, kok) => {
  const d = document.createElement("div");
  d.className = k.t ? "levha" : "gezgin-ad";
  if (k.t) {
    d.append(Icon(k.t.ikon, "levha-ikon").el, Object.assign(document.createElement("b"), { textContent: k.t.ad }), Object.assign(document.createElement("span"), { textContent: k.t.satici }));
    d.addEventListener("pointerdown", (e) => e.stopPropagation());
    d.addEventListener("click", (e) => (e.stopPropagation(), oyun().$tezgahaGit?.(k.t)));
  } else d.append(Object.assign(document.createElement("b"), { textContent: k.ad }), Object.assign(document.createElement("span"), { textContent: "Sv " + k.sv }));
  kok.append(d);
  return d;
};
/** Bir başkentin tezgâhtarlarını ve gezginlerini kurar. */
export function kur(f, kok, ust, adetler = adet()) {
  sil();
  const l = [];
  const [satici, gezgin] = adetler;
  for (const t of TEZGAHLAR.slice(0, satici)) {
    const v = E.Art.Spawn(t.model, ust).GetComponent(E.EntityVisual);
    v.Setup(1, f, U.Color.white);
    l.push({ v, t, yer: tezgahYeri(f, t, -0.45), yaw: bak(t.x, t.z) + f * 120, el: kok && levha({ t }, kok), faz: l.length * 1.7 });
  }
  const kisiler = window.eldoria.gezginler?.(f, gezgin);
  for (let i = 0; i < gezgin; i++) {
    const o = kisiler?.[i];
    const v = E.Art.Spawn(o?.model ?? KILIK[(i + f * 2) % KILIK.length], ust).GetComponent(E.EntityVisual);
    yuru(v);
    const g = o?.f ?? f;
    v.Setup(1, g, U.Color.white);
    if (o?.isik) window.eldoria.isikVer?.(v, o.isik);
    const dugum = kok ? (i * 3 + f) % 12 : [3, 5, 7, 9][i % 4]; // giriş ekranında kimse kahramanların önünden geçmesin
    const k = { v, ad: o?.ad ?? ADLAR[(i + f * 5) % ADLAR.length], sv: o?.sv ?? 6 + ((i * 7 + f * 3) % 15), dugum, yon: i % 2 ? 1 : -1, bekle: 0.5 + i, yer: null, hiz: 1.55 + (i % 3) * 0.25 };
    k.yer = V(...yerlestir(f, Math.sin(dugum * 0.5236) * HALKA, Math.cos(dugum * 0.5236) * HALKA));
    k.hedef = k.yer;
    k.yaw = i * 77;
    k.el = kok && levha(k, kok);
    l.push(k);
  }
  kalabalik = { f, l, kok };
  return kalabalik;
}
const adim = (k, f, dt) => {
  k.bekle -= dt;
  if (k.bekle > 0) return false;
  const dx = k.hedef.X - k.yer.X, dz = k.hedef.Z - k.yer.Z, u = Math.hypot(dx, dz);
  if (u < 0.15) {
    if (k.tezgah) {
      // tezgâhtan halkaya dön
      k.tezgah = null;
    } else if (Math.random() < 0.3) {
      const yakin = TEZGAHLAR.filter((t) => Math.abs(((Math.atan2(t.x, t.z) / 0.5236 - k.dugum + 18) % 12) - 6) < 0.75)[0];
      if (yakin) {
        k.tezgah = yakin;
        k.hedef = tezgahYeri(f, yakin, 2.2);
        return true;
      }
      k.bekle = 1.5 + Math.random() * 3;
    } else if (Math.random() < 0.12) k.yon *= -1;
    const sonraki = (k.dugum + k.yon + 12) % 12;
    if (!kalabalik.kok && (sonraki >= 11 || sonraki <= 1)) k.yon *= -1;
    k.dugum = (k.dugum + k.yon + 12) % 12;
    const r = HALKA + Math.sin(k.dugum * 3.1 + k.sv) * 0.9;
    k.hedef = V(...yerlestir(f, Math.sin(k.dugum * 0.5236) * r, Math.cos(k.dugum * 0.5236) * r));
    return k.bekle <= 0;
  }
  const a = Math.min(u, k.hiz * dt);
  k.yer = V(k.yer.X + (dx / u) * a, k.yer.Z + (dz / u) * a);
  const hedefYaw = (Math.atan2(dx, dz) * 180) / Math.PI;
  k.yaw += U.Mathf.DeltaAngle(k.yaw, hedefYaw) * (1 - Math.exp(-7 * dt));
  if (k.tezgah && u < 0.3) k.bekle = 3 + Math.random() * 5;
  return true;
};
/** Her karede: yürüt, canlandır, levhaları yerleştir. */
export function yurut(dt, zone, kamera, ben) {
  if (!kalabalik) return;
  const { f, l } = kalabalik;
  const w = U.Screen.width, h = U.Screen.height;
  for (const k of l) {
    const yurur = !k.t && adim(k, f, dt);
    const uzak = ben ? Math.hypot(k.yer.X - ben.X, k.yer.Z - ben.Z) : 0;
    const gor = uzak < 34;
    if (k.gor !== gor) k.v.gameObject.SetActive((k.gor = gor));
    if (!gor) {
      if (k.el && k.gorunur !== false) k.el.style.display = (k.gorunur = false) ? "" : "none";
      continue;
    }
    const y = zone.Height(k.yer.X, k.yer.Z);
    k.v.transform.position = new U.Vector3(k.yer.X, y, k.yer.Z);
    k.v.transform.rotation = U.Quaternion.Euler(0, k.yaw, 0);
    k.v.player?.Play(yurur ? "Walk" : "Idle", true, false, yurur ? k.hiz / 2.1 : 1);
    k.v.player?.Update(dt * (k.t ? 0.8 + (k.faz % 0.4) : 1));
    if (!k.el) continue;
    let g = false;
    if (kamera && ben && uzak < (k.t ? 17 : 15)) {
      const on = k.t ? tezgahYeri(f, k.t, 1.0) : k.yer;
      const p = kamera.WorldToViewportPoint(new U.Vector3(on.X, y + (k.t ? 3.35 : 2.25), on.Z));
      if (p.z > 1 && p.x > 0.03 && p.x < 0.97 && p.y > 0.2 && p.y < 0.93) {
        g = true;
        k.el.style.transform = `translate(-50%,-100%) translate(${(p.x * 100).toFixed(2)}vw,${((1 - p.y) * h).toFixed(1)}px) scale(${Math.min(1, Math.max(0.66, 10.5 / p.z)).toFixed(3)})`;
      }
    }
    if (k.gorunur !== g) k.el.style.display = (k.gorunur = g) ? "" : "none";
  }
}

yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  eski(dt);
  const s = this.session, veri = s.Data, ben = s.SelfPos;
  const ev = veri.Zone.SafeZones.a.find((z) => z.Faction < 3 && E.Vec2.Distance(z.Center, ben) < 48);
  if (!ev) return void (kalabalik && sil());
  if (!kalabalik || kalabalik.f !== ev.Faction || kalabalik.q !== E.GameSettings.Quality) {
    const kok = (this.$levhalar ??= (() => {
      const d = document.createElement("div");
      d.className = "levhalar";
      oyun().Hud.world.el.append(d);
      return d;
    })());
    kur(ev.Faction, kok, this.transform).q = E.GameSettings.Quality;
  }
  yurut(dt, veri.Zone, this.rig?.Camera, ben);
});
yontem(E.WorldRenderer, "End", function (eski) {
  sil();
  eski();
});
export const kalabalikSil = sil;
