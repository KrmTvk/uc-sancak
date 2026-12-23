// ELDORIA 1.6.0: gerçekçi simgeler, karakterin kendi yüzü, çantada canlı kuşanma görünümü, tunç çerçeveler.
import { yontem, sar, Box, oyun } from "./yenilikler.js";
const { U, E, R, assets } = window.eldoria;
const T = R.THREE;
const IK = (k) => assets.urls["UI/Icons/" + k];

/* ---------- Simgeler ---------- */
/* HUD'daki sabit simgeler stil dosyasından gelirdi; yenileri buradan bağlanır */
const eskiHazirla = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  const s = document.createElement("style");
  s.textContent = ["bag", "scroll", "gear", "talk", "attack", "auto", "potion_hp", "potion_mp", "chest", "coin", "person", "close"]
    .filter(IK)
    .map((k) => `.icon-${k.replace("_", "-")}{background-image:url(${IK(k)})}`)
    .join("");
  document.head.append(s);
  // Yetenek simgeleri boyalı: aynı adı eşya da kullanıyorsa yeteneğe "b_" hali verilir
  try {
    const y = JSON.parse(metin["Data/skills"]);
    const l = Array.isArray(y) ? y : Object.values(y).find(Array.isArray) ?? Object.values(y);
    for (const k of l) if (IK("b_" + k.icon)) k.icon = "b_" + k.icon;
    metin["Data/skills"] = JSON.stringify(y);
  } catch {}
  return eskiHazirla?.(metin);
};
/* Sınıf simgesi yerine sınıfın yüzü; kadın karakterin kendi yüzü */
export const yuz = (sinif, kadin) => (IK("yuz_" + sinif + (kadin ? "_k" : "")) ? "yuz_" + sinif + (kadin ? "_k" : "") : "class_" + sinif);
window.eldoria.yuz = yuz;
/* Canavarın kendi yüzü: defterde, rehberde ve hedef çerçevesinde */
const UCAR = { gok_kuzgun: "kuzgun", gok_boran: "ejder" }; // havada dövüşenler kurt iskeleti kullanır, yüzleri başkadır
export const canavarYuz = (m) => UCAR[m?.Id] ?? (m ? ["c_", "yuz_"].map((o) => o + m.Model).find(IK) : null) ?? (m?.Boss ? "patron" : "fang");
window.eldoria.canavarYuz = canavarYuz;
sar(E.UiRoot, "SetIcon", (eski, el, ad) => {
  if (ad?.startsWith?.("class_") && el?.el?.classList.contains("avatar-icon")) {
    const c = oyun()?.Session?.Self;
    ad = yuz(ad.slice(6), !!c?.Ek?.c);
  }
  return eski(el, ad);
});
sar(E.UiRoot, "Icon", (eski, ad, sinif) => {
  if (ad?.startsWith?.("class_")) {
    const id = ad.slice(6);
    let k = false;
    if (sinif === "class-icon") k = !!oyun()?.Front?.$kadin;
    else if (sinif === "giris-sinif") {
      try {
        k = !!oyun()?.Front?.$kayit?.Ek?.c;
      } catch {}
    }
    ad = yuz(id, k);
  }
  return eski(ad, sinif);
});

/* Hedef çerçevesinde düşmanın yüzü */
yontem(E.Hud, "Target", function (eski, t, l) {
  eski(t, l);
  const n = t.Latest.TargetId;
  if (n === this.$hedefNo) return;
  this.$hedefNo = n;
  const g = n && l.a.find((x) => x.Snap.Id === n);
  if (!g) return;
  if (!this.$hedefYuz) {
    this.$hedefYuz = Object.assign(document.createElement("div"), { className: "hedef-yuz" });
    this.target.el.prepend(this.$hedefYuz);
  }
  const ad = g.Snap.Kind === 0 ? yuz(t.Data.Classes.a[g.Snap.Def]?.Id, t.$kadinlar?.has(n)) : canavarYuz(t.Data.Monsters.a[g.Snap.Def]);
  this.$hedefYuz.style.backgroundImage = IK(ad) ? `url(${IK(ad)})` : "none";
});

/* ---------- Çantada canlı karakter ---------- */
/* Dünyadaki karakterin kendisi (zırhı, silah ışıltısı, kanadı) ayrı bir kamerayla çizilir ve çantadaki küçük tuvale kopyalanır. */
const KAT = 7; // yalnız bu kameranın gördüğü katman
const kam = new T.PerspectiveCamera(26, 0.7, 0.1, 30);
kam.layers.set(KAT);
const G = { el: null, g: null, yaw: 0.35, hiz: 0, sonra: 0, hedef: null, kap: null, v: null };
const kat = (o, ac) => o.traverse((h) => h.isMesh && (ac ? h.layers.enable(KAT) : h.layers.disable(KAT)));
const SON = new T.ShaderMaterial({
  uniforms: { t: { value: null } },
  vertexShader: "varying vec2 v; void main(){ v = uv; gl_Position = vec4( position.xy, 0., 1. ); }",
  fragmentShader: `varying vec2 v; uniform sampler2D t;
vec3 a( vec3 x ){ x = mat3( .59719, .076, .0284, .35458, .90834, .13383, .04823, .01566, .83777 ) * x; vec3 p = x * ( x + .0245786 ) - .000090537, q = x * ( .983729 * x + .4329510 ) + .238081; return clamp( mat3( 1.60475, -.10208, -.00327, -.53108, 1.10813, -.07276, -.07367, -.00605, 1.07602 ) * ( p / q ), 0., 1. ); }
void main(){ vec4 c = texture2D( t, v ); vec3 k = a( c.rgb * 1.05 ); k = mix( 12.92 * k, 1.055 * pow( max( k, 1e-5 ), vec3( 1. / 2.4 ) ) - .055, step( .0031308, k ) ); gl_FragColor = vec4( k * c.a, c.a ); }`,
  depthTest: false, depthWrite: false, toneMapped: false,
});
const sahne = new T.Scene(), duz = new T.Mesh(new T.PlaneGeometry(2, 2), SON);
duz.frustumCulled = false;
const DUZ = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1);
sahne.add(duz);
const P0 = new T.Vector3(), RENK = new T.Color(), BOY = new T.Vector2();
function ciz() {
  const el = G.el;
  if (!el?.isConnected || !R.cizer) return birak();
  const an = performance.now();
  if (an < G.sonra) return;
  G.sonra = an + 38;
  const o = oyun(), v = o?.world?.Find?.(o.Session?.Latest?.SelfId);
  const kok = v && !U.$dead(v) ? v.gameObject.$o : null;
  if (!kok) return;
  if (G.kok !== kok) {
    if (G.kok) kat(G.kok, false);
    G.kok = kok;
  }
  kat(kok, true);
  const re = R.cizer(), dpr = Math.min(2.5, window.devicePixelRatio || 1);
  re.getDrawingBufferSize(BOY);
  const w = Math.min(Math.round(el.clientWidth * dpr), BOY.x | 0), h = Math.min(Math.round(el.clientHeight * dpr), BOY.y | 0);
  if (w < 8 || h < 8) return;
  if (el.width !== w || el.height !== h) (el.width = w), (el.height = h);
  if (!G.hedef || G.hedef.width !== w || G.hedef.height !== h) {
    G.hedef?.dispose();
    G.hedef = new T.WebGLRenderTarget(w, h, { type: re.extensions.has("EXT_color_buffer_float") || re.extensions.has("EXT_color_buffer_half_float") ? T.HalfFloatType : T.UnsignedByteType, samples: 4 });
  }
  G.yaw += G.hiz;
  G.hiz *= 0.9;
  kok.updateWorldMatrix(true, false);
  P0.setFromMatrixPosition(kok.matrixWorld);
  const e = kok.matrixWorld.elements, a = Math.atan2(e[8], e[10]) + G.yaw, uz = 5.35;
  kam.aspect = w / h;
  kam.updateProjectionMatrix();
  kam.position.set(P0.x + Math.sin(a) * uz, P0.y + 1.42, P0.z + Math.cos(a) * uz);
  kam.lookAt(P0.x, P0.y + 0.90, P0.z);
  kam.updateMatrixWorld();
  // gece bile stüdyo ışığı: yalnız bu çizim için
  const hv = R.hemi, gn = R.sun, sk = R.scene, y = { hi: hv.intensity, hc: hv.color.clone(), hg: hv.groundColor.clone(), gi: gn.intensity, gc: gn.color.clone(), gp: gn.position.clone(), si: gn.shadow.intensity, au: re.shadowMap.autoUpdate, tm: re.toneMapping, ac: re.autoClear, al: re.getClearAlpha(), cl: re.getClearColor(RENK).clone(), rt: re.getRenderTarget(), fog: sk.fog, bg: sk.background };
  hv.layers.enable(KAT);
  gn.layers.enable(KAT);
  hv.intensity = 1.35;
  hv.color.setRGB(0.80, 0.86, 1);
  hv.groundColor.setRGB(0.42, 0.33, 0.26);
  gn.intensity = 2.7;
  gn.color.setRGB(1, 0.90, 0.76);
  gn.position.set(gn.target.position.x + Math.sin(a - 0.8) * 60, gn.target.position.y + 52, gn.target.position.z + Math.cos(a - 0.8) * 60);
  gn.updateMatrixWorld();
  gn.shadow.intensity = 0;
  const env = [];
  kok.traverse((q) => q.isMesh && q.material?.envMap && !env.some((x) => x[0] === q.material) && env.push([q.material, q.material.envMapIntensity]));
  for (const [m] of env) m.envMapIntensity = 1.25;
  try {
    re.shadowMap.autoUpdate = false;
    re.toneMapping = T.NoToneMapping;
    sk.background = null;
    re.setClearColor(0, 0);
    re.setRenderTarget(G.hedef);
    re.clear();
    re.render(sk, kam);
    re.setRenderTarget(null);
    SON.uniforms.t.value = G.hedef.texture;
    const vp = re.getPixelRatio();
    re.setViewport(0, 0, w / vp, h / vp);
    re.setScissor(0, 0, w / vp, h / vp);
    re.setScissorTest(true);
    re.render(sahne, DUZ);
    re.setScissorTest(false);
    G.g.globalCompositeOperation = "copy";
    G.g.drawImage(re.domElement, 0, re.domElement.height - h, w, h, 0, 0, w, h);
  } finally {
    re.setViewport(0, 0, BOY.x / re.getPixelRatio(), BOY.y / re.getPixelRatio());
    re.shadowMap.autoUpdate = y.au;
    re.toneMapping = y.tm;
    re.setClearColor(y.cl, y.al);
    re.setRenderTarget(y.rt);
    sk.background = y.bg;
    hv.intensity = y.hi;
    hv.color.copy(y.hc);
    hv.groundColor.copy(y.hg);
    gn.intensity = y.gi;
    gn.color.copy(y.gc);
    gn.position.copy(y.gp);
    gn.updateMatrixWorld();
    gn.shadow.intensity = y.si;
    for (const [m, i] of env) m.envMapIntensity = i;
  }
  el.classList.add("hazir");
}
function birak() {
  if (G.kok) kat(G.kok, false);
  G.hedef?.dispose();
  G.hedef = G.kok = G.el = G.g = null;
}
R.hooks.push(() => {
  if (G.el) ciz();
});
const surukle = (el) => {
  let x = null;
  el.addEventListener("pointerdown", (e) => {
    x = e.clientX;
    el.setPointerCapture?.(e.pointerId);
    e.stopPropagation();
  });
  el.addEventListener("pointermove", (e) => {
    if (x === null) return;
    G.hiz = -(e.clientX - x) * 0.012;
    x = e.clientX;
  });
  for (const t of ["pointerup", "pointercancel"]) el.addEventListener(t, () => (x = null));
};
/* Kuşanılanlar karakterin iki yanında durur; altında can, saldırı, savunma yazar */
yontem(E.Panels, "Bag", function (eski) {
  eski();
  const b = this.body.el, bas = [...b.querySelectorAll(":scope > .section")].find((e) => /^Kuşanılan/.test(e.textContent)), kap = bas?.nextElementSibling;
  if (!kap || kap.children.length < 4) return;
  const yuva = [...kap.children], c = this.s.Self;
  const el = G.el ?? document.createElement("canvas");
  if (!G.el) {
    el.className = "kusam-tuval";
    G.g = el.getContext("2d");
    G.el = el;
    G.yaw = 0.35;
    surukle(el);
  }
  const sol = Object.assign(document.createElement("div"), { className: "kusam-yan" }), sag = Object.assign(document.createElement("div"), { className: "kusam-yan" }), orta = Object.assign(document.createElement("div"), { className: "kusam-orta " + c.Faction.Id });
  sol.append(yuva[1], yuva[2]);
  sag.append(yuva[0], yuva[3]);
  orta.append(el);
  const n = Object.assign(document.createElement("div"), { className: "kusam-guc" });
  const g = c.ComputeStats();
  for (const [ad, d] of [["Can", g.Hp], ["Saldırı", g.Atk], ["Savunma", g.Def]]) {
    const s = document.createElement("span");
    s.append(ad + " ", Object.assign(document.createElement("b"), { textContent: this.Num(Math.round(d)) }));
    n.append(s);
  }
  orta.append(n);
  kap.className = "kusam";
  kap.replaceChildren(sol, orta, sag);
  bas.remove();
  b.querySelector(":scope > .section")?.classList.add("kusam-alti");
});
yontem(E.Panels, "Close", function (eski, ...a) {
  birak();
  return eski(...a);
});
