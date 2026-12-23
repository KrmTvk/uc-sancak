// ELDORIA 1.1.0: gece-gündüz döngüsü ve hava. Saat bütün oyuncularda aynıdır (gerçek saatten hesaplanır).
//   24 dakikada bir gün geçer. Hava bölgeye göre değişir: yağmur, kar, kül, kum fırtınası, sis, yıldız tozu.
import { yontem, Text } from "./yenilikler.js";
import { MENU_SAAT, sureYaz } from "./yasam.js";
import { diyar } from "./diyar.js";
import { gokte } from "./ucan.js";
const { U, E, R } = window.eldoria;
const T = R.THREE;
const DONGU = 1440; // saniye
const BLOK = 300;
const yum = (t) => ((t = Math.max(0, Math.min(1, t))), t * t * (3 - 2 * t));
const simdi = () => Date.now() / 1000;

/* ---------- Saat ---------- */
export const saat = () => {
  const t = window.eldoria.$saat ?? (simdi() % DONGU) / DONGU;
  const aksam = yum((t - 0.6) / 0.08), sabah = yum((t - 0.92) / 0.08);
  return { t, gece: aksam * (1 - sabah), alaca: Math.sin(Math.PI * Math.max(0, Math.min(1, (t - 0.58) / 0.1))) + Math.sin(Math.PI * Math.max(0, Math.min(1, (t - 0.91) / 0.09))) };
};
export const geceMi = () => saat().gece > 0.5;

/* ---------- Hava ---------- */
const kar = (n) => {
  n = Math.imul(n ^ (n >>> 15), 2246822519);
  n = Math.imul(n ^ (n >>> 13), 3266489917);
  return ((n ^ (n >>> 16)) >>> 0) / 4294967296;
};
/* Bölge: [hava, hava, ...]; uzun listede sık geçen daha olasıdır */
const BOLGE = { 0: ["kul", "yagmur"], 1: ["kar", "kar", "sis"], 2: ["sis", "yagmur"], 3: ["yagmur"], bozkir: ["yagmur"], batak: ["yagmur", "sis"], col: ["kum"], kor: ["kul"], gok: ["yildiz"] };
const AD = { yagmur: "Yağmurlu", kar: "Kar yağıyor", sis: "Sisli", kul: "Kül yağıyor", kum: "Kum fırtınası", yildiz: "Yıldız tozu", firtina: "Fırtına", "": "Açık" };
const bolgeKim = (zone, yer) => {
  const d = diyar(yer);
  if (d) return d.id;
  for (const i of [0, 1, 2]) if (zone.Influence(i, yer) > 0.5) return i;
  return 3;
};
export const havaNe = (zone, yer) => {
  if (gokte(yer)) return "firtina";
  if (window.eldoria.$hava !== undefined) return window.eldoria.$hava;
  const b = bolgeKim(zone, yer), blok = Math.floor(simdi() / BLOK), no = [...String(b)].reduce((t, c) => t * 31 + c.charCodeAt(0), 7);
  const l = BOLGE[b];
  return kar(blok * 131 + no) < 0.4 ? l[Math.floor(kar(blok * 57 + no * 3) * l.length)] : "";
};
window.eldoria.gece = geceMi;
window.eldoria.yagmur = (zone, yer) => havaNe(zone, yer) === "yagmur";

/* sis: [renk, uzaklık], bulut: göğün kapanması, isik: güneşin kalanı */
const ETKI = {
  firtina: { sis: [0.3, 0.33, 0.45], uzak: 300, bulut: 0.72, isik: 0.62, ortam: 0.8 },
  yagmur: { sis: [0.62, 0.68, 0.74], uzak: 190, bulut: 0.85, isik: 0.5, ortam: 0.86 },
  kar: { sis: [0.86, 0.9, 0.96], uzak: 150, bulut: 0.6, isik: 0.7, ortam: 1 },
  sis: { sis: [0.72, 0.74, 0.84], uzak: 72, bulut: 0.7, isik: 0.62, ortam: 0.95 },
  kul: { sis: [0.66, 0.5, 0.44], uzak: 170, bulut: 0.55, isik: 0.72, ortam: 0.92 },
  kum: { sis: [0.93, 0.72, 0.46], uzak: 74, bulut: 0.8, isik: 0.62, ortam: 1 },
  yildiz: { sis: [0.7, 0.74, 0.95], uzak: 260, bulut: 0, isik: 0.95, ortam: 1 },
};
const H = { k: 0, tur: "", e: null };
const renk = (c, r, g, b) => new U.Color(c.r * r, c.g * g, c.b * b, c.a);
const kar2 = (a, b, k) => a + (b - a) * k;

yontem(E.Atmosphere, "Tick", function (eski, yer, zone, fx, odak, dt) {
  eski(yer, zone, fx, odak, dt);
  const S = U.RenderSettings, { gece: g0, alaca } = saat(), I = R.isik();
  const ne0 = gokte(yer);
  const oyunda = !!window.eldoria.root?.Session?.InWorld;
  const ic = !oyunda ? 0.6 : ne0 ? 0.35 : diyar(yer)?.id === "kor" ? 0.55 : 1, g = g0 * ic; // lav geceyi aydınlatır; giriş ekranı loş kalır ama kararmaz
  const ne = oyunda ? havaNe(zone, yer) : "";
  const simsek = window.eldoria.$simsek ?? 0;
  if (ne === "firtina" && H.tur !== ne) (H.tur = ne), (H.e = ETKI[ne]), (H.k = 1);
  if (ne !== H.tur) {
    H.k = Math.max(0, H.k - dt * 0.35);
    if (H.k === 0) (H.tur = ne), (H.e = ETKI[ne] ?? null);
  } else if (H.e) H.k = Math.min(1, H.k + dt * 0.16);
  const h = H.e, k = h ? H.k : 0;
  let sis = S.fogColor;
  if (h) {
    sis = new U.Color(kar2(sis.r, h.sis[0], k * 0.8), kar2(sis.g, h.sis[1], k * 0.8), kar2(sis.b, h.sis[2], k * 0.8), 1);
    S.fogEndDistance = kar2(S.fogEndDistance, h.uzak, k);
    S.fogStartDistance = kar2(S.fogStartDistance, Math.min(S.fogStartDistance, h.uzak * 0.12), k);
  }
  const ks = (ne0 ? Math.max(0.8, alaca) : alaca) * (1 - g) * (1 - k * 0.6) * 0.5;
  sis = renk(sis, 1 + 0.12 * ks, 1 - 0.22 * ks, 1 - 0.34 * ks);
  S.fogColor = renk(sis, kar2(1, 0.125, g), kar2(1, 0.15, g), kar2(1, 0.225, g));
  const o = (h ? kar2(1, h.ortam, k) : 1) * (1 + 0.7 * simsek);
  S.ambientSkyColor = renk(S.ambientSkyColor, kar2(1, 0.58, g) * o, kar2(1, 0.62, g) * o, kar2(1, 0.77, g) * o);
  S.ambientGroundColor = renk(S.ambientGroundColor, kar2(1, 0.5, g) * o, kar2(1, 0.53, g) * o, kar2(1, 0.62, g) * o);
  S.ambientEquatorColor = U.Color.Lerp(S.ambientSkyColor, S.ambientGroundColor, 0.5);
  if (!U.$dead(this.sun)) this.sun.color = renk(this.sun.color, kar2(1, 0.56, g) * (1 + 0.1 * ks), kar2(1, 0.62, g) * (1 - 0.18 * ks), kar2(1, 0.84, g) * (1 - 0.42 * ks));
  I.gunes.intensity = 3.4 * kar2(1, 0.7, g) * (h ? kar2(1, h.isik, k) : 1) * (1 + 0.5 * simsek);
  if (I.gok) {
    I.gok.uGece.value = g;
    I.gok.uAlaca.value = Math.min(1, ne0 ? 1 : alaca) * (1 - g * 0.6);
    I.gok.uBulut.value = h ? h.bulut * k : 0;
  }
  yagis(H.tur, k, g, dt, odak, zone, ne0);
  atesBocegi(fx, odak, zone, g * (1 - k), dt);
  lambalar(odak, zone, Math.max(g, ne === "yagmur" || ne === "sis" ? 0.22 * k : 0), dt);
});
/* Giriş ekranı ve oyundan çıkış: gök yine gündüz olsun */
export const gunduzYap = () => {
  const I = R.isik();
  I.gunes.intensity = 3.4;
  if (I.gok) I.gok.uGece.value = I.gok.uAlaca.value = I.gok.uBulut.value = 0;
  if (Y.m) Y.m.visible = false;
  if (D.m) D.m.visible = false;
  globalThis.$doku.islak.value = globalThis.$doku.lamba.uLambaN.value = 0;
  H.k = 0;
  H.tur = "";
  H.e = null;
};
yontem(E.WorldRenderer, "End", function (eski) {
  eski();
  gunduzYap();
});

/* ---------- Gece ışıkları ---------- */
/* model: [yükseklik, yarıçap, güç, yana kayma, renk]; en yakın sekizi seçilir, dokuzuncuya yaklaşan söner ki ışık birden atlamasın */
const SICAK = [1.32, 0.64, 0.23], MOR = [0.6, 0.32, 1.2], KIZIL = [1.4, 0.34, 0.07], GOKCE = [0.4, 0.68, 1.3];
const LAMBA = {
  torch: [2.05, 8.5, 1.5, 0, SICAK], brazier: [1.6, 10.5, 1.7, 0, SICAK], fener: [2.32, 9, 1.35, 0.62, SICAK], forge: [1.25, 8, 1.5, 0, KIZIL], gate_post: [4.6, 11, 1.7, 0, SICAK],
  kule_sutun: [4.1, 12, 1.8, 0, SICAK, 0.75], gok_sutun: [5.1, 11, 1.3, 0, GOKCE], crystal: [0.9, 5.5, 1, 0, MOR], vent: [0.6, 6.5, 1.1, 0, KIZIL], lava_rock: [0.9, 5, 0.8, 0, KIZIL],
};
const L = { t: 0, l: [] };
const lambalar = (odak, zone, g, dt) => {
  const u = globalThis.$doku.lamba, N = u.uLamba.value.length;
  if (E.GameSettings.Quality === 0 || !zone?.Props) return void (u.uLambaN.value = 0);
  const hep = (zone.$lamba ??= zone.Props.a.filter((q) => LAMBA[q.Model]).map((q) => {
    const [h, r, guc, yan, c, az = 0] = LAMBA[q.Model], a = (q.Yaw * Math.PI) / 180, s = q.Scale;
    return { x: q.X - yan * s * Math.cos(a), z: q.Z + yan * s * Math.sin(a), y: zone.Height(q.X, q.Z) + h * s, r: r * Math.sqrt(s), guc, c, az, f: Math.random() * 60 };
  }));
  if ((L.t -= dt) < 0 || L.zone !== zone) {
    L.t = 0.12;
    L.zone = zone;
    for (const q of hep) q.d = Math.hypot(q.x - odak.x, q.z - odak.z) - q.r * 0.5;
    L.l = hep.filter((q) => q.d < 42).sort((a, b) => a.d - b.d).slice(0, N + 1);
    L.son = L.l.length > N ? L.l.pop().d : 42;
  }
  const n = U.Time.time;
  let i = 0;
  for (const q of globalThis.$doku.anlik ?? []) { // büyü ve patlama ışıkları
    if (q.k < 0.02 || i >= N) continue;
    u.uLamba.value[i].set(q.x, q.y, q.z, q.r);
    u.uLambaR.value[i++].set(q.c[0] * q.k, q.c[1] * q.k, q.c[2] * q.k);
  }
  for (const q of L.l) {
    if (i >= N) break;
    const k = Math.max(g, q.az) * q.guc * Math.min(1, Math.max(0, (L.son - q.d) / 5)) * (q.c === MOR || q.c === GOKCE ? 0.9 + 0.1 * Math.sin(n * 1.7 + q.f) : 0.9 + 0.07 * Math.sin(n * 9.3 + q.f) + 0.05 * Math.sin(n * 23.7 + q.f * 3));
    if (k < 0.02) continue;
    u.uLamba.value[i].set(-q.x, q.y, q.z, q.r);
    u.uLambaR.value[i++].set(q.c[0] * k, q.c[1] * k, q.c[2] * k);
  }
  u.uLambaN.value = i;
};

/* Geceleri ateş böcekleri */
let bocek = 0;
const atesBocegi = (fx, odak, zone, g, dt) => {
  if (g < 0.4 || E.GameSettings.Quality === 0 || U.$dead(fx)) return;
  for (bocek += dt * 5 * g; bocek > 1; bocek--) {
    const a = Math.random() * 6.28, u = 3 + Math.random() * 11, x = odak.x + Math.sin(a) * u, z = odak.z + Math.cos(a) * u;
    fx.Drift(new U.Vector3(x, zone.Height(x, z) + 0.4 + Math.random() * 1.8, z), new U.Vector3(Math.random() * 0.8 - 0.4, Math.random() * 0.4 - 0.1, Math.random() * 0.8 - 0.4), new U.Color(0.85, 1, 0.4, 0.95), 0.05 + Math.random() * 0.05, 2.5 + Math.random() * 2, true);
  }
};

/* ---------- Yağış: kamera çevresindeki kutuda dönüp duran tek parça ---------- */
const TUR = {
  firtina: { cizgi: 0.0075, hiz: [9, -19, 5], boy: 0.95, renk: [0.8, 0.9, 1.1], a: 0.5, n: 1.7, ince: 1 },
  yagmur: { cizgi: 0.0075, hiz: [2.2, -19, 1.2], boy: 0.8, renk: [0.84, 0.91, 1.02], a: 0.55, n: 1.8, ince: 1 },
  kum: { cizgi: 0.016, hiz: [17, -1.4, 7], boy: 1.3, renk: [1.15, 0.92, 0.6], a: 0.5, n: 0.8 },
  kar: { hiz: [0.9, -1.7, 0.5], boy: 0.075, renk: [1, 1, 1], a: 0.95, n: 0.9, sal: 0.9 },
  kul: { hiz: [0.8, -0.8, 0.4], boy: 0.085, renk: [1, 0.45, 0.16], a: 0.95, n: 0.4, sal: 1.1, koz: 1 },
  yildiz: { hiz: [0.2, -0.35, 0.15], boy: 0.075, renk: [0.75, 0.88, 1.4], a: 0.95, n: 0.35, sal: 0.7, koz: 1 },
};
const Y = { m: null, tur: "", t: 0 };
const yagisKur = (d) => {
  const n = Math.round([420, 1100, 1900][E.GameSettings.Quality] * d.n), g = new T.BufferGeometry();
  const p = [], u = [], s = [], ix = [];
  for (let i = 0; i < n; i++) {
    const q = [Math.random(), Math.random(), Math.random()];
    for (const [a, b] of d.cizgi ? [[0, -1], [0, 1], [1, -1], [1, 1]] : [[0, 0]]) p.push(...q), u.push(a), s.push(b);
    if (d.cizgi) ix.push(i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 2, i * 4 + 1, i * 4 + 3);
  }
  if (d.cizgi) g.setIndex(ix);
  g.setAttribute("position", new T.Float32BufferAttribute(p, 3));
  g.setAttribute("uc", new T.Float32BufferAttribute(u, 1));
  g.setAttribute("yan", new T.Float32BufferAttribute(s, 1));
  const m = new T.ShaderMaterial({
    transparent: true, depthWrite: false, fog: false, side: T.DoubleSide, blending: d.koz ? T.AdditiveBlending : T.NormalBlending,
    uniforms: { uT: { value: 0 }, uG: { value: 0 }, uHiz: { value: new T.Vector3(...d.hiz) }, uBoy: { value: d.boy }, uEn: { value: d.cizgi || 0 }, uSal: { value: d.sal ?? 0 }, uRenk: { value: new T.Color(...d.renk) }, uPx: { value: 1 }, uOrta: { value: new T.Vector3() } },
    vertexShader: `uniform float uT,uG,uBoy,uSal,uPx,uEn; uniform vec3 uHiz, uOrta; attribute float uc, yan; varying float vA; varying vec2 vC;
void main(){ vC = vec2( uc, yan ); vec3 B = vec3( 21., 13., 21. ); float r = fract( position.x * 91.7 + position.z * 37.1 );
vec3 y = uHiz * uT * ( .8 + .4 * r ); vec3 p = position * B + y; p.x += sin( uT * 1.3 + r * 40. ) * uSal; p.z += cos( uT * 1.1 + r * 57. ) * uSal;
p = mod( p - uOrta, B ) - .5 * B; float e = length( p.xz ); p += uOrta - cameraPosition;
vA = uG * smoothstep( 10.4, 6.5, e ) * smoothstep( 2.2, 5.6, length( p ) ) * ( .55 + .45 * r );
p += normalize( uHiz ) * uc * uBoy * ( .65 + .7 * r ); p += normalize( cross( uHiz, p + vec3( .001 ) ) ) * yan * uEn * ( .30 + .085 * length( p ) );
vec4 mv = viewMatrix * vec4( p + cameraPosition, 1. ); gl_Position = projectionMatrix * mv; gl_PointSize = uBoy * ( .6 + .8 * r ) * uPx / max( .5, -mv.z ); ${d.ince ? "" : "vA *= 1. - uc * .75;"} }`,
    fragmentShader: `uniform vec3 uRenk; uniform float uA; varying float vA; varying vec2 vC; void main(){ float a = vA;${d.ince ? " a *= ( 1. - vC.y * vC.y ) * smoothstep( 0., .55, vC.x ) * smoothstep( 1., .86, vC.x );" : d.cizgi ? "" : " vec2 q = gl_PointCoord - .5; a *= smoothstep( .5, .12, length( q ) );"} gl_FragColor = vec4( uRenk, a * ${d.a.toFixed(2)} ); }`.replace("uniform float uA; ", ""),
  });
  const o = d.cizgi ? new T.Mesh(g, m) : new T.Points(g, m);
  o.frustumCulled = false;
  o.renderOrder = 7;
  R.scene.add(o);
  return o;
};
/* Yere düşen damlaların sıçraması: ömrü biten halka başka bir yere düşer */
const D = { m: null, l: [], q: -1 };
const sicratKur = (n) => {
  const g = new T.BufferGeometry(), k = [], ix = [];
  for (let i = 0; i < n; i++) k.push(-1, -1, 1, -1, -1, 1, 1, 1), ix.push(i * 4, i * 4 + 2, i * 4 + 1, i * 4 + 1, i * 4 + 2, i * 4 + 3);
  g.setIndex(ix);
  g.setAttribute("kose", new T.Float32BufferAttribute(k, 2));
  g.setAttribute("position", new T.BufferAttribute(new Float32Array(n * 12), 3).setUsage(T.DynamicDrawUsage));
  g.setAttribute("omur", new T.BufferAttribute(new Float32Array(n * 4), 1).setUsage(T.DynamicDrawUsage));
  const m = new T.ShaderMaterial({
    transparent: true, depthWrite: false, fog: false, side: T.DoubleSide, uniforms: { uRenk: { value: new T.Color() }, uA: { value: 0 } },
    vertexShader: `attribute vec2 kose; attribute float omur; varying vec2 vK; varying float vT; void main(){ vK = kose; vT = omur; vec3 p = position; p.xz += kose * ( .025 + .085 * omur ); gl_Position = projectionMatrix * viewMatrix * vec4( p, 1. ); }`,
    fragmentShader: `uniform vec3 uRenk; uniform float uA; varying vec2 vK; varying float vT; void main(){ float r = length( vK ), h = smoothstep( .26, .0, abs( r - .72 ) ) + smoothstep( .35, .0, r ) * smoothstep( .35, .0, vT ) * 1.4; gl_FragColor = vec4( uRenk, h * uA * ( 1. - vT ) ); }`,
  });
  const o = new T.Mesh(g, m);
  o.frustumCulled = false;
  o.renderOrder = 6;
  R.scene.add(o);
  D.l = Array.from({ length: n }, () => ({ t: Math.random(), s: 1 }));
  return o;
};
const sicrat = (acik, k, s, dt, odak, zone) => {
  const n = [0, 70, 150][E.GameSettings.Quality];
  if (D.q !== n) {
    if (D.m) (R.scene.remove(D.m), D.m.geometry.dispose(), D.m.material.dispose());
    D.m = n ? sicratKur(n) : null;
    D.q = n;
  }
  if (!D.m) return;
  if (!(D.m.visible = acik && k > 0.1)) return;
  const p = D.m.geometry.attributes.position, o = D.m.geometry.attributes.omur;
  D.l.forEach((q, i) => {
    q.t += dt * q.s;
    if (q.t >= 1) {
      const a = Math.random() * 6.283, u = Math.sqrt(Math.random()) * 9.5, x = odak.x + Math.sin(a) * u, z = odak.z + Math.cos(a) * u, y = zone.Height(x, z) + 0.035;
      q.t = Math.random() * 0.1;
      q.s = 3.2 + Math.random() * 1.8;
      for (let j = 0; j < 4; j++) p.setXYZ(i * 4 + j, -x, y, z);
      p.needsUpdate = true;
    }
    for (let j = 0; j < 4; j++) o.array[i * 4 + j] = q.t;
  });
  o.needsUpdate = true;
  D.m.material.uniforms.uA.value = 0.5 * k;
  D.m.material.uniforms.uRenk.value.setRGB(0.84 * s, 0.91 * s, 1.02 * s);
};
const yagis = (tur, k, gece, dt, odak, zone, havada) => {
  const d = TUR[tur], yag = tur === "yagmur" || (tur === "firtina" && !havada);
  const isl = globalThis.$doku.islak;
  isl.value = yag ? Math.min(Math.max(isl.value, k * 0.35), 1) + (k - isl.value) * Math.min(1, dt * 0.12) : Math.max(0, isl.value - dt * 0.03);
  sicrat(yag && !havada, k, 1 - 0.55 * gece, dt, odak, zone);
  if (Y.tur !== tur || Y.q !== E.GameSettings.Quality) {
    if (Y.m) (R.scene.remove(Y.m), Y.m.geometry.dispose(), Y.m.material.dispose());
    Y.m = d ? yagisKur(d) : null;
    Y.tur = tur;
    Y.q = E.GameSettings.Quality;
  }
  if (!Y.m) return;
  Y.m.visible = k > 0.02;
  Y.t = (Y.t + dt) % 3600;
  const u = Y.m.material.uniforms;
  u.uT.value = Y.t;
  u.uG.value = k;
  u.uPx.value = window.innerHeight * Math.min(2, window.devicePixelRatio || 1) * 0.95;
  u.uOrta.value.set(-odak.x, odak.y + 2.5, odak.z).lerp(R.kamera().position, 0.35);
  const s = d.koz ? 1.6 : 1 - 0.55 * gece;
  u.uRenk.value.setRGB(d.renk[0] * s, d.renk[1] * s, d.renk[2] * s);
};

/* ---------- Menüde saat ve hava ---------- */
MENU_SAAT.push(function () {
  const { t } = saat(), gece = geceMi(), kalan = (gece ? (0.96 - t + 1) % 1 : (0.64 - t + 1) % 1) * DONGU;
  const h = havaNe(this.s.Data.Zone, this.s.SelfPos);
  const not = h === "yagmur" ? " · balıklar iştahlı" : gece ? " · yarıklar daha sık" : "";
  this.Satir(h === "yagmur" ? "yagmur" : gece ? "ay" : "gunes", `${gece ? "Gece" : "Gündüz"} · ${AD[h]}`, `${gece ? "Sabaha" : "Geceye"} ${sureYaz(kalan)}${not}`, Text("", "text"));
});
