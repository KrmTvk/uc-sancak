// ELDORIA 1.10.0: yere düşen eşya. Dönen çuval yerine eşyanın kendisi yatar, adı üstünde yazar; değerli olanın üstünden ışık yükselir.
// Açılan sandığın kapağı açık kalır.
import { yontem, Text, Box } from "./yenilikler.js";
const { U, E, R } = window.eldoria;
const T = R.THREE;

/* ---------- Hangi eşya, hangi model ---------- */
const TAS = /taş|toz|cevher|mühür|yumurta|kristal/i;
const RENK = ["#FFD45E", "#E4E6EA", "#6FB6FF", "#C595FF", "#FFB945", "#FF7B68"]; // altın, sıradan, nadir, destansı, efsanevi, kadim
const bul = (s, id) => {
  const L = s?.World?.loot;
  for (let i = 0; L && i < L.Count; i++) if (L.a[i].Id === id) return L.a[i];
  return null;
};
const deger = (q) => q.Def.Rarity.Index * 100 + (q.Def.IsEquipment ? 50 : 0) + q.Plus * 5 + q.Def.Level * 0.1;
/** en değerli parça */
const bas = (k) => {
  let e = null;
  for (let i = 0; i < k.Items.Count; i++) if (!e || deger(k.Items.a[i]) > deger(e)) e = k.Items.a[i];
  return e;
};
export const ganimetModeli = (s, id, def) => {
  const k = bul(s, id), e = k && bas(k);
  if (def >= 4) return "loot_kutu";
  if (!e) return def === 0 ? "loot_altin" : "loot_bag";
  const t = e.Def.Type;
  return t === 0 ? "loot_silah" : t === 1 || t === 2 ? "loot_zirh" : t === 3 ? "loot_tas" : t === 4 ? "loot_iksir" : TAS.test(e.Def.Name) ? "loot_tas" : "loot_bag";
};
export const ganimetAdi = (s, id, def) => {
  const k = bul(s, id), e = k && bas(k);
  if (!e) return [k?.Gold > 0 ? k.Gold.toLocaleString("tr-TR") + " altın" : def === 0 ? "Altın" : "Ganimet", ""];
  const kalan = k.Items.Count - 1;
  return [e.Def.Name + (e.Plus > 0 ? " +" + e.Plus : "") + (e.Count > 1 ? " ×" + e.Count : ""), [kalan > 0 ? kalan + " parça daha" : "", k.Gold > 0 ? k.Gold.toLocaleString("tr-TR") + " altın" : ""].filter(Boolean).join(", ")];
};

/* ---------- Işık sütunu ve yerdeki hale: tek çizim ---------- */
const uT = { value: 0 };
R.hooks.push(() => (uT.value = U.Time.time % 1000));
const geo = (() => {
  const g = new T.BufferGeometry(), P = [], uv = [], t = [];
  for (const [x, y] of [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]) P.push(x * 0.42, y, 0), uv.push(x, y), t.push(0);
  for (const [x, z] of [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]) P.push(x * 0.95, 0.05, z * 0.95), uv.push(x, z), t.push(1);
  g.setAttribute("position", new T.Float32BufferAttribute(P, 3));
  g.setAttribute("uv", new T.Float32BufferAttribute(uv, 2));
  g.setAttribute("aT", new T.Float32BufferAttribute(t, 1));
  g.boundingSphere = new T.Sphere(new T.Vector3(0, 2, 0), 3.5);
  return g;
})();
const isikM = new Map();
function isikMalz(def) {
  if (isikM.has(def)) return isikM.get(def);
  const c = new T.Color(RENK[Math.min(def, 5)]), [boy, guc] = [[0, 0.32], [0, 0.22], [1.5, 0.55], [2.7, 0.8], [4.2, 1.05], [5, 1.2]][Math.min(def, 5)];
  const m = new T.ShaderMaterial({
    transparent: true, depthWrite: false, blending: T.AdditiveBlending, side: T.DoubleSide, uniforms: { uR: { value: c }, uB: { value: new T.Vector2(boy, guc) }, uT },
    vertexShader: `attribute float aT; varying vec2 vU; varying float vK, vF; uniform vec2 uB;
void main(){ vU = uv; vK = aT; vec4 p; if( aT < .5 ){ p = modelViewMatrix * vec4( 0., position.y * uB.x, 0., 1. ); p.x += position.x; } else p = modelViewMatrix * vec4( position, 1. ); vF = smoothstep( 46., 22., - p.z ); gl_Position = projectionMatrix * p; }`,
    fragmentShader: `varying vec2 vU; varying float vK, vF; uniform vec3 uR; uniform vec2 uB; uniform float uT;
void main(){ float g; if( vK < .5 ){ float x = abs( vU.x ), y = vU.y; g = ( exp( - x * x * 11. ) * .42 + exp( - x * x * 95. ) * .95 ) * pow( max( 1. - y, 0. ), 1.5 ) * smoothstep( 0., .05, y ) * ( .86 + .14 * sin( uT * 2.6 - y * 14. ) ); }
  else { float r = length( vU ), h = ( r - .66 ) * 13.; g = smoothstep( 1., .0, r ) * smoothstep( 1., .0, r ) * .26 + exp( - h * h ) * .30 * ( .8 + .2 * sin( uT * 2.6 ) ); }
  gl_FragColor = vec4( uR * uR * g * uB.y * vF, 1. );
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`,
  });
  m.name = "ganimet-isik";
  isikM.set(def, m);
  return m;
}

/* ---------- Dünyada gösterim ---------- */
let secilen = null;
{
  const eski = E.Art.Spawn;
  E.Art.Spawn = function (ad, ...a) {
    return eski.call(this, ad === "loot_bag" && secilen ? secilen : ad, ...a);
  };
}
const SEK = 0.62; // havadan yere düşüş süresi (sn)
const sek = (t) => (t < 0.42 ? 4 * 0.95 * (t / 0.42) * (1 - t / 0.42) : 4 * 0.16 * ((t - 0.42) / 0.2) * (1 - (t - 0.42) / 0.2));
yontem(E.WorldRenderer, "SyncProp", function (eski, v) {
  const s = v.Snap;
  if (s.Kind === 4) {
    eski(v);
    return sandik(this, s);
  }
  if (s.Kind !== 3) return eski(v);
  let o = this.props.m.get(s.Id);
  if (!o) {
    secilen = ganimetModeli(this.session, s.Id, s.Def);
    try {
      eski(v);
    } finally {
      secilen = null;
    }
    o = this.props.m.get(s.Id);
    if (!o) return;
    const y = (s.Id * 137.508) % 360, k = (o.$gan = { t: U.Time.time, yaw: y, y: o.transform.position.y });
    o.transform.rotation = U.Quaternion.Euler(0, y, 0);
    const m = (k.isik = new T.Mesh(geo, isikMalz(s.Def)));
    m.renderOrder = 6;
    m.scale.y = 0.001;
    o.$o.add(m);
    return;
  }
  const k = o.$gan;
  if (!k || k.bitti) return;
  const t = U.Time.time - k.t, p = o.transform.position;
  o.transform.position = new U.Vector3(p.x, k.y + (t < SEK ? sek(t) : 0), p.z);
  o.transform.rotation = U.Quaternion.Euler(t < 0.42 ? (1 - t / 0.42) * 50 : 0, k.yaw + (t < 0.42 ? (1 - t / 0.42) * 160 : 0), 0);
  const a = Math.min(1, Math.max(0, (t - 0.4) / 0.5));
  k.isik.scale.set(1, Math.max(0.001, 1 - (1 - a) ** 3), 1);
  if (a >= 1) k.bitti = true;
});

/* ---------- Sandık: açılınca kapağı açık kalır ---------- */
function sandik(w, s) {
  const o = w.props.m.get(s.Id), acik = (s.Flags & 64) !== 0;
  if (!o || o.name !== "chest" || o.$acik === acik) return;
  if (acik || o.$acik !== undefined) {
    if (!o.$ic) {
      o.$kapali = [];
      o.$o.traverse((m) => m.isMesh && o.$kapali.push(m));
      o.$ic = E.Art.Spawn("chest_acik", o.transform);
    }
    for (const m of o.$kapali) m.visible = !acik;
    o.$ic.SetActive(acik);
  }
  o.$acik = acik;
}

/* ---------- Eşya adı ---------- */
document.head.append(Object.assign(document.createElement("style"), { textContent: `
.gan-ad { position: absolute; width: 190px; margin-left: -95px; align-items: center; }
.gan-ad-ic { align-items: center; padding: 1px 7px 2px 7px; background: linear-gradient(90deg, rgba(8,6,4,0), rgba(8,6,4,.62) 18%, rgba(8,6,4,.62) 82%, rgba(8,6,4,0)); }
.gan-ad-1 { margin: 0; padding: 0; font-family: 'AlegreyaSans-ExtraBold'; font-size: 12.5px; line-height: 15px; text-align: center; text-shadow: 0 1px 2px #000, 0 0 3px rgba(0,0,0,.9); white-space: nowrap; }
.gan-ad-2 { margin: -1px 0 0 0; padding: 0; font-size: 10px; line-height: 12px; text-align: center; color: #ffdc92; text-shadow: 0 1px 2px #000; white-space: nowrap; }` }));
const COK = 7;
yontem(E.Hud, "Plates", function (eski, t, e, n, i) {
  eski(t, e, n, i);
  const L = (this.$gan ??= []);
  let k = 0;
  if (!t.Self.Dead) {
    const o = t.SelfPos, y = [];
    for (let q = 0; q < n.Count; q++) if (n.a[q].Snap.Kind === 3) y.push([Math.hypot(n.a[q].Pos.X - o.X, n.a[q].Pos.Z - o.Z), n.a[q]]);
    y.sort((a, b) => a[0] - b[0]);
    const Z = t.Data.Zone, kutu = {}, dolu = [];
    for (const [uz, v] of y) {
      if (uz > 17 || k >= COK) break;
      if (!this.Project(e, new U.Vector3(v.Pos.X, Z.Height(v.Pos.X, v.Pos.Z) + 0.72, v.Pos.Z), kutu)) continue;
      const s = kutu.v, S = v.Snap;
      if (s.x < 232 && s.y < 70) continue;
      let q = L[k];
      if (!q) {
        const ad = Text("", "gan-ad-1"), alt = Text("", "gan-ad-2");
        q = L[k] = { ad, alt, b: Box("gan-ad", [Box("gan-ad-ic", [ad, alt])]) };
        q.b.pickingMode = 1;
        q.b.Query().ForEach(U.PickingMode, (z) => (z.pickingMode = 1));
        this.world.Add(q.b);
      }
      k++;
      let ay = s.y; // üst üste binen adlar yukarı kayar
      for (const [dx, dy] of dolu) if (Math.abs(dx - s.x) < 110 && Math.abs(dy - ay) < 17) ay = dy - 17;
      dolu.push([s.x, ay]);
      const [a1, a2] = ganimetAdi(t, S.Id, S.Def), im = a1 + "|" + a2 + "|" + S.Def;
      if (q.im !== im) {
        q.im = im;
        q.ad.text = a1;
        q.alt.text = a2;
        q.ad.style.color = E.Art.Hex(RENK[Math.min(S.Def, 5)], 1);
        E.UiRoot.Show(q.alt, a2 !== "");
      }
      q.b.style.display = 0;
      q.b.style.left = s.x;
      q.b.style.bottom = this.root.resolvedStyle.height - ay;
      q.b.style.opacity = Math.min(1, (17 - uz) / 4);
    }
  }
  for (let q = k; q < L.length; q++) L[q].b.style.display = 1;
});
