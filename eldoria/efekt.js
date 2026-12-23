// ELDORIA 1.8.0: dövüş efektleri. Hacimsel patlama, alev ve duman; silah izi; buz, şimşek, kaya; Orhun yazılı büyü çemberleri.
// Bütün parçacıklar tek çizimde gider. Dokular assets/fx içindedir, gorsel/fx ile sıfırdan üretildi.
// Bu dosyada konumlar three uzayındadır: oyunun x ekseni aynalıdır (three x = -oyun x).
import { sar, yontem, V } from "./yenilikler.js";
const { U, E, R } = window.eldoria;
const T = R.THREE, DK = globalThis.$doku, TAU = Math.PI * 2;
const ara = (a, b) => a + (b - a) * Math.random();
const yum = (a, b, x) => ((x = Math.max(0, Math.min(1, (x - a) / (b - a)))), x * x * (3 - 2 * x));
const RENK = {
  kor: [1, 0.42, 0.1], kan: [1, 0.1, 0.07], altin: [1, 0.52, 0.13], celik: [0.86, 0.9, 1], buz: [0.36, 0.74, 1], ruh: [0.2, 1, 0.68], golge: [0.6, 0.28, 1], zehir: [0.45, 1, 0.16], av: [0.62, 1, 0.42],
};

/* ---------- Dokular ---------- */
const uDoku = { value: null }, uCem = { value: null }, uIsik = { value: new T.Vector3(1, 1, 1) };
const resim = (u) => new Promise((ok, red) => {
  const i = new Image();
  i.onload = () => ok(i);
  i.onerror = () => red(new Error("efekt dokusu yüklenemedi: " + u));
  i.src = u;
});
const bos = new T.DataTexture(new Uint8Array([0, 0, 0, 255]), 1, 1);
bos.needsUpdate = true;
uDoku.value = uCem.value = bos;
/* Üç gri panel (ışıma, ışık, yoğunluk) tek dokuda birleşir; kayıplı sıkıştırma renkleri birbirine karıştırmasın diye ayrı duruyorlar. */
const fxYukle = async (urls) => {
  try {
    const [z, c] = await Promise.all([resim(urls["Fx/zerre"]), resim(urls["Fx/cember"])]);
    const w = z.width, h = z.height / 3, t = document.createElement("canvas");
    t.width = w;
    t.height = h;
    const g = t.getContext("2d", { willReadFrequently: true }), a = new Uint8Array(w * h * 4);
    for (let k = 0; k < 3; k++) {
      g.drawImage(z, 0, -k * h);
      const d = g.getImageData(0, 0, w, h).data;
      for (let i = 0; i < d.length; i += 4) a[i + k] = d[i];
    }
    for (let i = 3; i < a.length; i += 4) a[i] = 255;
    t.width = t.height = 1;
    const d = new T.DataTexture(a, w, h);
    d.magFilter = T.LinearFilter;
    d.minFilter = T.LinearMipmapLinearFilter;
    d.generateMipmaps = d.needsUpdate = true;
    uDoku.value = d;
    const m = new T.Texture(c);
    m.minFilter = T.LinearMipmapLinearFilter;
    m.anisotropy = 4;
    m.needsUpdate = true;
    uCem.value = m;
  } catch (e) {
    console.warn("[ELDORIA]", e.message);
  }
};
const onceki = DK.yukle;
DK.yukle = (urls) => Promise.all([onceki(urls), fxYukle(urls)]);
const K = (x, y, w, h = w, n = 1) => ({ u: x / 2048, v: y / 1024, w: w / 2048, h: h / 1024, n });
const S = {
  patlama: K(0, 0, 128, 128, 32), alev: K(0, 256, 128, 128, 16), duman: K(0, 384, 128, 128, 16), kure: K(0, 512, 128, 128, 16),
  isilti: K(0, 640, 256), halka: K(256, 640, 256), catlak: K(512, 640, 256), buz: K(768, 640, 256), yildiz: K(1024, 640, 256),
  simsek: [0, 1, 2, 3].map((i) => K(1280 + i * 64, 640, 64, 256)), sutun: K(1536, 640, 128, 256),
  kivilcim: K(0, 896, 256, 64), kesik: K(0, 960, 256, 64), yaprak: K(256, 896, 128), tuy: K(384, 896, 128), kor: K(512, 896, 128), ince: K(640, 896, 128), kar: K(768, 896, 128),
};
const PARLAK = `
/* düşük ışımada renk doyar, yüksekte aklaşır */
vec3 korRenk( vec3 r, float e ){ return pow( r + .001, vec3( 1. + ( 1. - e ) * 1.25 ) ) * e * 1.75 + mix( vec3( 1. ), r, .45 ) * pow( e, 5. ) * 1.0; }`;
const SON = "\n#include <tonemapping_fragment>\n#include <colorspace_fragment>\n";
const CARPIK = { transparent: true, depthWrite: false, fog: false, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.OneMinusSrcAlphaFactor, blendSrcAlpha: T.OneFactor, blendDstAlpha: T.OneMinusSrcAlphaFactor };

/* ---------- Zerreler ---------- */
/* mod 0: kameraya bakar, 1: ekseni x (kıvılcım), 2: ekseni y (alev dili, şimşek, sütun), 3: yere yatar */
const COK = 900, ADIM = 27, veri = new Float32Array(COK * ADIM), canli = [], havuz = [];
let zMesh, zTampon, sinir = COK, kalite = 1;
const ILK = {
  vx: 0, vy: 0, vz: 0, g: 0, d: 0, om: 0.5, b0: 1, b1: 1, en: 1, a: 0, da: 0, mod: 0, ax: 0, ay: 1, az: 0, r: 1, y: 1, m: 1, p: 1, sr: 0.5, sy: 0.5, sm: 0.5, k: 0, gi: 0.08, ci: 0.45, fps: 0, faz: 0, uzat: 0, yer: null, one: 0.3, bagli: null, us: 1,
};
/** Bir zerre ekler. s: doku karesi, o: ILK alanları (r,y,m renk; p ışıma; sr,sy,sm,k duman rengi ve yoğunluğu). */
const zerre = (s, x, yy, z, o) => {
  if (canli.length >= sinir) return null;
  const p = Object.assign(havuz.pop() ?? {}, ILK, o);
  p.s = s;
  p.x = x;
  p.yy = yy;
  p.z = z;
  p.t = -(o.bekle ?? 0);
  canli.push(p);
  return p;
};
const renkli = (c, p = 1) => ({ r: c[0], y: c[1], m: c[2], p });
const dumanli = (c, k) => ({ sr: c[0], sy: c[1], sm: c[2], k, p: 0 });
const zerreKur = () => {
  const g = new T.InstancedBufferGeometry();
  g.setAttribute("position", new T.Float32BufferAttribute([-0.5, -0.5, 0, 0.5, -0.5, 0, -0.5, 0.5, 0, 0.5, 0.5, 0], 3));
  g.setIndex([0, 1, 2, 2, 1, 3]);
  zTampon = new T.InstancedInterleavedBuffer(veri, ADIM, 1).setUsage(T.DynamicDrawUsage);
  let o = 0;
  for (const [ad, n] of [["iPos", 4], ["iBoy", 4], ["iRenk", 4], ["iDum", 4], ["iUv", 4], ["iUvB", 4], ["iEks", 3]]) {
    g.setAttribute(ad, new T.InterleavedBufferAttribute(zTampon, n, o));
    o += n;
  }
  zMesh = new T.Mesh(g, new T.ShaderMaterial({
    ...CARPIK, uniforms: { uDoku, uIsik }, side: T.DoubleSide,
    vertexShader: `attribute vec4 iPos, iBoy, iRenk, iDum, iUv, iUvB; attribute vec3 iEks; varying vec4 vRenk, vDum, vUv4; varying float vK;
void main(){ vec2 k = position.xy, q = k * iBoy.xy; vRenk = iRenk; vDum = iDum; vK = iUvB.z; vec2 w = vec2( k.x + .5, .5 - k.y ) * .984 + .008; vUv4 = vec4( iUv.xy + w * iUvB.xy, iUv.zw + w * iUvB.xy );
  vec4 mv; float c = cos( iBoy.z ), s = sin( iBoy.z );
  if( iBoy.w < .5 ){ mv = viewMatrix * vec4( iPos.xyz, 1. ); mv.xy += vec2( c * q.x - s * q.y, s * q.x + c * q.y ); }
  else if( iBoy.w < 2.5 ){ vec3 g = normalize( cameraPosition - iPos.xyz ), y = normalize( cross( iEks, g ) + 1e-5 ); mv = viewMatrix * vec4( iPos.xyz + ( iBoy.w < 1.5 ? iEks * q.x + y * q.y : iEks * q.y + y * q.x ), 1. ); }
  else { vec3 a = normalize( cross( iEks, vec3( 0., 0., 1. ) ) ), b = cross( a, iEks ); q = vec2( c * q.x - s * q.y, s * q.x + c * q.y ); mv = viewMatrix * vec4( iPos.xyz + a * q.x + b * q.y, 1. ); }
  gl_Position = projectionMatrix * mv; /* yere değen yerden kesilmesin: derinlik kameraya doğru kaydırılır */ vec4 o = projectionMatrix * vec4( mv.xy, mv.z + iPos.w, 1. ); if( mv.z + iPos.w < -.5 ) gl_Position.z = o.z / o.w * gl_Position.w; }`,
    fragmentShader: `uniform sampler2D uDoku; uniform vec3 uIsik; varying vec4 vRenk, vDum, vUv4; varying float vK;${PARLAK}
void main(){ vec3 d = mix( texture2D( uDoku, vUv4.xy ).rgb, texture2D( uDoku, vUv4.zw ).rgb, vK ); float a = d.b * vDum.a;
  gl_FragColor = vec4( vDum.rgb * uIsik * ( .30 + 1.15 * d.g ) * a + korRenk( vRenk.rgb, d.r ) * vRenk.a, a ); ${SON} }`,
  }));
  zMesh.frustumCulled = false;
  zMesh.renderOrder = 40;
  R.scene.add(zMesh);
};
const yaz = (p, n) => {
  const f = p.t / p.om, s = p.s, o = n * ADIM, b = p.b0 + (p.b1 - p.b0) * (p.us === 1 ? f : 1 - Math.pow(1 - f, p.us));
  const zar = Math.min(1, f / Math.max(p.gi, 1e-4)) * (1 - yum(p.ci, 1, f));
  let k1 = 0, k2 = 0, kar = 0;
  if (s.n > 1) {
    const q = p.fps ? (p.t * p.fps + p.faz) % s.n : f * (s.n - 1.001);
    k1 = Math.floor(q);
    k2 = p.fps ? (k1 + 1) % s.n : Math.min(k1 + 1, s.n - 1);
    kar = q - k1;
  }
  const hiz = p.uzat ? Math.hypot(p.vx, p.vy, p.vz) : 0;
  veri[o] = p.x;
  veri[o + 1] = p.yy;
  veri[o + 2] = p.z;
  veri[o + 3] = p.one * Math.min(b, 3);
  veri[o + 4] = p.mod === 1 ? b * p.en + hiz * p.uzat : b * p.en;
  veri[o + 5] = b;
  veri[o + 6] = p.a;
  veri[o + 7] = p.mod;
  veri[o + 8] = p.r;
  veri[o + 9] = p.y;
  veri[o + 10] = p.m;
  veri[o + 11] = p.p * zar;
  veri[o + 12] = p.sr;
  veri[o + 13] = p.sy;
  veri[o + 14] = p.sm;
  veri[o + 15] = p.k * zar;
  veri[o + 16] = s.u + (k1 & 15) * s.w;
  veri[o + 17] = s.v + (k1 >> 4) * s.h;
  veri[o + 18] = s.u + (k2 & 15) * s.w;
  veri[o + 19] = s.v + (k2 >> 4) * s.h;
  veri[o + 20] = s.w;
  veri[o + 21] = s.h;
  veri[o + 22] = kar;
  veri[o + 23] = 0;
  if (hiz > 0.01) (veri[o + 24] = p.vx / hiz), (veri[o + 25] = p.vy / hiz), (veri[o + 26] = p.vz / hiz);
  else (veri[o + 24] = p.ax), (veri[o + 25] = p.ay), (veri[o + 26] = p.az);
};
const zerreTik = (dt) => {
  for (let i = canli.length - 1; i >= 0; i--) {
    const p = canli[i];
    if ((p.t += dt) < 0) continue;
    if (p.t >= p.om) {
      canli[i] = canli[canli.length - 1];
      canli.pop();
      p.bagli = null;
      havuz.length < COK && havuz.push(p);
      continue;
    }
    if (p.bagli) p.bagli(p, dt);
    if (p.d) {
      const q = Math.exp(-p.d * dt);
      p.vx *= q;
      p.vy *= q;
      p.vz *= q;
    }
    p.vy -= p.g * dt;
    p.x += p.vx * dt;
    p.yy += p.vy * dt;
    p.z += p.vz * dt;
    p.a += p.da * dt;
    if (p.yer !== null && p.yy < p.yer && p.vy < 0) {
      p.yy = p.yer;
      p.vy *= -0.32;
      p.vx *= 0.55;
      p.vz *= 0.55;
    }
  }
};
const zerreCiz = () => {
  if (!zMesh) return;
  let n = 0;
  for (const p of canli) if (p.t >= 0 && p.k > 0) yaz(p, n++);
  for (const p of canli) if (p.t >= 0 && !(p.k > 0)) yaz(p, n++);
  zMesh.visible = n > 0;
  zMesh.geometry.instanceCount = n;
  zTampon.clearUpdateRanges();
  zTampon.addUpdateRange(0, n * ADIM);
  zTampon.needsUpdate = true;
};

/* ---------- Savurma yayları ---------- */
const YAY = 26, yaylar = [];
let yMesh;
const yayKur = () => {
  const g = new T.BufferGeometry(), P = [], I = [], N = 44;
  for (let i = 0; i <= N; i++) P.push(i / N, 0, 0, i / N, 1, 0);
  for (let i = 0; i < N; i++) I.push(i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 2, i * 2 + 1, i * 2 + 3);
  g.setAttribute("position", new T.Float32BufferAttribute(P, 3));
  g.setIndex(I);
  const r = new T.InstancedBufferAttribute(new Float32Array(YAY * 4), 4), y = new T.InstancedBufferAttribute(new Float32Array(YAY * 4), 4);
  r.setUsage(T.DynamicDrawUsage);
  y.setUsage(T.DynamicDrawUsage);
  g.setAttribute("iRenk", r);
  g.setAttribute("iYay", y);
  yMesh = new T.InstancedMesh(g, new T.ShaderMaterial({
    ...CARPIK, side: T.DoubleSide, uniforms: { uDoku },
    vertexShader: `attribute vec4 iRenk, iYay; varying vec4 vRenk, vY; varying vec2 vU; void main(){ vU = position.xy; vRenk = iRenk; vY = iYay; float a = ( vU.x - .5 ) * iYay.z, r = mix( iYay.w, 1., vU.y );
  vec4 mv = viewMatrix * instanceMatrix * vec4( sin( a ) * r, 0., cos( a ) * r, 1. ); gl_Position = projectionMatrix * mv; vec4 o = projectionMatrix * vec4( mv.xy, mv.z + .5, 1. ); if( mv.z < -1.2 ) gl_Position.z = o.z / o.w * gl_Position.w; }`,
    fragmentShader: `uniform sampler2D uDoku; varying vec4 vRenk, vY; varying vec2 vU;${PARLAK}
void main(){ float h = vY.x * 1.32, u = vU.x, v = vU.y, dar = 1. - pow( abs( u * 2. - 1. ), 2.6 );
  float bas = smoothstep( h, h - .05, u ), kuy = smoothstep( h - .92, h - .04, u ), s = textureLod( uDoku, vec2( .8125, .625 ) + vec2( fract( u * .5 + vY.y ) * .98 + .01, v * .94 + .03 ) * vec2( .125 ), 0. ).r;
  v = clamp( ( v - ( 1. - dar ) * .85 ) / max( dar + .15, .05 ), 0., 1. );
  float e = bas * kuy * kuy * ( pow( v, 1.8 ) * ( .20 + .95 * s ) * smoothstep( 1., .95, v ) + exp( - pow( ( v - .93 ) / .035, 2. ) ) * .75 ) * ( 1. - smoothstep( .5, 1., vY.x ) );
  gl_FragColor = vec4( korRenk( vRenk.rgb, min( e, 1. ) ) * vRenk.a, 0. ); ${SON} }`,
  }), YAY);
  yMesh.frustumCulled = false;
  yMesh.renderOrder = 41;
  yMesh.count = 0;
  R.scene.add(yMesh);
};
const EU = new T.Euler(), KU = new T.Quaternion(), M4 = new T.Matrix4(), V1 = new T.Vector3(), V2 = new T.Vector3();
/** Havada savrulan ışık yayı. yaw oyun derecesi, egim yana yatma, acik yay açıklığı (radyan), ters: soldan sağa. */
const yay = (x, y, z, yaw, r, renk, { egim = 0, dik = 0, acik = 2.6, om = 0.26, guc = 1, ters = false, bekle = 0, ic = 0.38 } = {}) => {
  if (yaylar.length >= YAY) return;
  yaylar.push({ x, y, z, q: new T.Quaternion().setFromEuler(EU.set((dik * Math.PI) / 180, (-yaw * Math.PI) / 180, (egim * Math.PI) / 180, "YXZ")), r, renk, acik, om, guc, ters, ic, t: -bekle, f: Math.random() });
};
const yayTik = (dt) => {
  if (!yMesh) return;
  const r = yMesh.geometry.attributes.iRenk, a = yMesh.geometry.attributes.iYay;
  let n = 0;
  for (let i = yaylar.length - 1; i >= 0; i--) {
    const q = yaylar[i];
    if ((q.t += dt) < 0) continue;
    if (q.t >= q.om) {
      yaylar.splice(i, 1);
      continue;
    }
    const f = q.t / q.om, b = q.r * (0.9 + 0.14 * f);
    yMesh.setMatrixAt(n, M4.compose(V1.set(q.x, q.y, q.z), q.q, V2.set(q.ters ? -b : b, b, b)));
    r.setXYZW(n, q.renk[0], q.renk[1], q.renk[2], q.guc);
    a.setXYZW(n++, 1 - Math.pow(1 - f, 1.7), q.f, q.acik, q.ic);
  }
  yMesh.count = n;
  yMesh.visible = n > 0;
  if (n) yMesh.instanceMatrix.needsUpdate = r.needsUpdate = a.needsUpdate = true;
};

/* ---------- Silah izi ---------- */
/* Saldırı canlandırılırken silahın dibi ve ucu kaydedilir, aradan şerit geçer; yavaş harekette iz görünmez. */
const IZ = 7, KAYIT = 16, ARA = 3, SATIR = (KAYIT - 1) * ARA + 1, izler = [];
let iMesh;
const izKur = () => {
  const g = new T.BufferGeometry(), n = IZ * SATIR * 2, I = [];
  for (const [ad, b] of [["position", 3], ["aRenk", 4], ["aU", 2]]) g.setAttribute(ad, new T.BufferAttribute(new Float32Array(n * b), b).setUsage(T.DynamicDrawUsage));
  for (let i = 0; i < IZ * SATIR - 1; i++) I.push(i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 2, i * 2 + 1, i * 2 + 3);
  g.setIndex(I);
  iMesh = new T.Mesh(g, new T.ShaderMaterial({
    ...CARPIK, side: T.DoubleSide, uniforms: { uDoku },
    vertexShader: `attribute vec4 aRenk; attribute vec2 aU; varying vec4 vRenk; varying vec2 vU; void main(){ vRenk = aRenk; vU = aU; gl_Position = projectionMatrix * viewMatrix * vec4( position, 1. ); }`,
    fragmentShader: `uniform sampler2D uDoku; varying vec4 vRenk; varying vec2 vU;${PARLAK}
void main(){ float s = textureLod( uDoku, vec2( .8125, .625 ) + vec2( fract( vU.x * .6 ) * .98 + .01, vU.y * .94 + .03 ) * vec2( .125 ), 0. ).r, e = ( 1. - vU.x ) * ( 1. - vU.x ) * ( pow( vU.y, 1.6 ) * ( .22 + .9 * s ) * smoothstep( 1., .95, vU.y ) + exp( - pow( ( vU.y - .95 ) / .035, 2. ) ) * .7 );
  gl_FragColor = vec4( korRenk( vRenk.rgb, min( e, 1. ) ) * vRenk.a, 0. ); ${SON} }`,
  }));
  iMesh.frustumCulled = false;
  iMesh.renderOrder = 41;
  R.scene.add(iMesh);
};
/** Silahın kemik içindeki dibi ve ucu: o kemiğe bağlı köşelerin en uzağı. */
const silahBoyu = (kok, ad) => {
  let s = null;
  kok.traverse((m) => {
    if (s || !m.isSkinnedMesh) return;
    const i = m.skeleton.bones.findIndex((b) => b.name === ad);
    if (i < 0) return;
    const g = m.geometry, j = g.attributes.skinIndex, w = g.attributes.skinWeight, p = g.attributes.position, B = M4.copy(m.skeleton.boneInverses[i]).multiply(m.bindMatrix), v = new T.Vector3();
    let en = 0, dip = 0;
    for (let k = 0; k < j.count; k++) {
      if (j.getX(k) !== i || w.getX(k) < 0.5) continue;
      v.fromBufferAttribute(p, k).applyMatrix4(B);
      const d = v.lengthSq();
      if (v.y > -0.05 && d > en) (en = d), (s = v.clone());
      dip = Math.min(dip, v.y);
    }
  });
  return s && s.length() > 0.3 ? s : null;
};
const BOYLAR = new Map();
const izBasla = (v, renk, { om = 0.6, guc = 1, kemik = "propR", bas = 0.13 } = {}) => {
  if (izler.length >= IZ || !v || U.$dead(v)) return false;
  const kok = v.gameObject.$o, b = ((v.$izKemik ??= {})[kemik] ??= kok.getObjectByName(kemik) ?? 0);
  if (!b) return false;
  const an = v.name + kemik;
  if (!BOYLAR.has(an)) BOYLAR.set(an, silahBoyu(kok, kemik));
  const uc = BOYLAR.get(an);
  if (!uc) return false;
  const eski = izler.find((q) => q.b === b);
  if (eski) return (eski.om = eski.t + om), (eski.renk = renk), (eski.guc = guc), true;
  izler.push({ v, b, uc, dip: uc.clone().multiplyScalar(0.3), renk, om, guc, bas, t: 0, l: [], d: 0.17 });
  return true;
};
/* Hareketin kendi savurma aralığı: [açılış, kapanış] saniye; kol: izi süren el */
const izAyar = (v, bas, son, kol) => {
  for (let i = izler.length - 1; i >= 0; i--) {
    const q = izler[i];
    if (q.v !== v || q.t > 0.12) continue;
    if (kol && !kol.includes(q.b.name.slice(-1))) izler.splice(i, 1);
    else (q.bas = bas), (q.om = Math.max(son, bas + 0.1));
  }
};
const izVur = (v, renk, bas, son, kol = "R") => {
  for (const k of kol) izBasla(v, renk, { kemik: "prop" + k, bas, om: son, guc: 0.5 });
};
const izTik = (dt) => {
  if (!iMesh) return;
  const g = iMesh.geometry, P = g.attributes.position, C = g.attributes.aRenk, W = g.attributes.aU;
  let n = 0;
  const kose = (a, b, r, k, u) => {
    P.setXYZ(n, a.x, a.y, a.z);
    P.setXYZ(n + 1, b.x, b.y, b.z);
    C.setXYZW(n, r[0], r[1], r[2], k);
    C.setXYZW(n + 1, r[0], r[1], r[2], k);
    W.setXY(n, u, 0);
    W.setXY(n + 1, u, 1);
    n += 2;
  };
  for (let i = izler.length - 1; i >= 0; i--) {
    const q = izler[i];
    q.t += dt;
    for (const k of q.l) k.y += dt;
    while (q.l.length && q.l[q.l.length - 1].y > q.d) q.l.pop();
    if (q.t < q.om && !U.$dead(q.v) && q.v.isActiveAndEnabled !== false) {
      if (q.t < q.bas) continue; // kol geriye alınırken iz çıkmaz
      q.b.updateWorldMatrix(true, false);
      const m = q.b.matrixWorld, a = q.dip.clone().applyMatrix4(m), b = q.uc.clone().applyMatrix4(m), o = q.l[0];
      const h = o ? b.distanceTo(o.b) / Math.max(dt, 0.004) : 0;
      if (!o || h > 0.4) q.l.unshift({ a, b, y: 0, k: yum(2, 7, h) });
      if (q.l.length > KAYIT) q.l.pop();
    } else if (!q.l.length) {
      izler.splice(i, 1);
      continue;
    }
    const L = q.l;
    if (L.length < 2 || n + (L.length * ARA + 2) * 2 > P.count) continue;
    const al = (k, u) => L[Math.max(0, Math.min(L.length - 1, k))][u];
    const cr = (k, f, u) => {
      const a = al(k - 1, u), b = al(k, u), c = al(k + 1, u), d = al(k + 2, u), h = (x0, x1, x2, x3) => 0.5 * (2 * x1 + (x2 - x0) * f + (2 * x0 - 5 * x1 + 4 * x2 - x3) * f * f + (3 * x1 - x0 - 3 * x2 + x3) * f * f * f);
      return { x: h(a.x, b.x, c.x, d.x), y: h(a.y, b.y, c.y, d.y), z: h(a.z, b.z, c.z, d.z) };
    };
    const N = (L.length - 1) * ARA;
    for (let j = 0; j <= N; j++) {
      const k = Math.min(Math.floor(j / ARA), L.length - 2), f = j / ARA - k, a = cr(k, f, "a"), b = cr(k, f, "b"), u = Math.min(1, (L[k].y + (L[k + 1].y - L[k].y) * f) / q.d), gk = (L[k].k + (L[k + 1].k - L[k].k) * f) * q.guc;
      if (!j) kose(a, a, q.renk, 0, 1);
      kose(a, b, q.renk, gk, u);
      if (j === N) kose(b, b, q.renk, 0, 1);
    }
  }
  iMesh.visible = n > 2;
  g.setDrawRange(0, Math.max(0, (n / 2 - 1) * 6));
  if (n) P.needsUpdate = C.needsUpdate = W.needsUpdate = true;
};

/* ---------- Artı silahın halesi: namluyu saran, hep kameraya dönük yumuşak ışık ---------- */
const HALE = [null, { renk: [0.3, 0.62, 1.1], k: 0.55, sn: 2.5 }, { renk: [1.15, 0.5, 0.13], k: 0.8, sn: 5 }, { renk: [0.75, 0.32, 1.15], k: 1, sn: 8 }];
const hAn = { value: 0 }, haleler = new Set();
let hGeo;
const haleTak = (v, no) => {
  for (const h of v.$hale ?? []) h.m.parent?.remove(h.m), h.m.material.dispose(), haleler.delete(h);
  v.$hale = null;
  v.$haleNo = no;
  const H = HALE[no];
  if (!H) return;
  const kok = v.gameObject.$o, ad0 = v.name.replace(/_k$/, "");
  v.$hale = [];
  for (const kemik of ad0 === "ninja" ? ["propR", "propL"] : ad0 === "archer" ? ["propL"] : ["propR"]) {
    const b = kok.getObjectByName(kemik), an = v.name + kemik;
    if (!b) continue;
    if (!BOYLAR.has(an)) BOYLAR.set(an, silahBoyu(kok, kemik));
    const uc = BOYLAR.get(an);
    if (!uc) continue;
    hGeo ??= new T.PlaneGeometry(1, 1);
    const asa = ad0 === "mage" || ad0 === "shaman", dip = ad0 === "archer" ? uc.clone().setY(-uc.y) : asa ? uc.clone().multiplyScalar(0.62) : uc.clone().multiplyScalar(0.12);
    const m = new T.Mesh(hGeo, new T.ShaderMaterial({
      ...CARPIK, side: T.DoubleSide,
      uniforms: { uDip: { value: dip }, uUc: { value: uc }, uEn: { value: asa ? 0.24 : 0.17 }, uRenk: { value: new T.Vector3(...H.renk).multiplyScalar(H.k) }, uAn: hAn },
      vertexShader: `uniform vec3 uDip, uUc; uniform float uEn; varying vec2 vU; void main(){ vU = uv; vec3 a = ( modelViewMatrix * vec4( mix( uDip, uUc, uv.y * 1.2 - .1 ), 1. ) ).xyz, d = normalize( ( modelViewMatrix * vec4( uUc - uDip, 0. ) ).xyz ); a += normalize( cross( d, a ) ) * ( uv.x - .5 ) * 2. * uEn; gl_Position = projectionMatrix * vec4( a, 1. ); }`,
      fragmentShader: `uniform vec3 uRenk; uniform float uAn; varying vec2 vU;
void main(){ float x = ( vU.x - .5 ) * 2., y = vU.y, n = .5 + .5 * sin( y * 9. - uAn * 5. + sin( x * 4. + uAn * 2.3 ) * 1.4 ), n2 = .5 + .5 * sin( y * 21. - uAn * 7.5 - x * 3. ), kn = smoothstep( 0., .14, y ) * smoothstep( 1., .84, y ) * smoothstep( 1., .6, abs( x ) );
  float e = kn * ( exp( - x * x * ( 7. + 5. * n ) ) * ( .22 + .34 * n * n2 ) + exp( - x * x * 38. ) * .22 );
  gl_FragColor = vec4( uRenk * e, 0. ); ${SON} }`,
    }));
    m.frustumCulled = false;
    m.renderOrder = 40;
    m.castShadow = m.receiveShadow = false;
    b.add(m);
    const h = { v, m, b, uc, dip, H };
    v.$hale.push(h);
    haleler.add(h);
  }
};
const haleTik = (dt) => {
  hAn.value = (hAn.value + dt) % 628.3;
  for (const h of haleler) {
    if (U.$dead(h.v)) { haleler.delete(h); continue; }
    if (h.v.gameObject.activeInHierarchy === false || Math.random() > dt * h.H.sn) continue;
    const e = h.b.matrixWorld.elements, t = Math.random(), x = h.dip.x + (h.uc.x - h.dip.x) * t, y = h.dip.y + (h.uc.y - h.dip.y) * t, z = h.dip.z + (h.uc.z - h.dip.z) * t;
    const X = e[0] * x + e[4] * y + e[8] * z + e[12], Y = e[1] * x + e[5] * y + e[9] * z + e[13], Z = e[2] * x + e[6] * y + e[10] * z + e[14];
    if (Math.random() < 0.6) yildiz(X, Y, Z, ara(0.12, 0.26), h.H.renk, ara(0.18, 0.34), 0.8);
    else kozler(X, Y, Z, 0.03, 1.2, h.H.renk, { hiz: 0.5, om: 0.7, b: 0.05, y1: 0.02 });
  }
};

/* ---------- Katı parçalar: buz dikeni, kaya, hançer ---------- */
const koseli = (p) => {
  const g = new T.BufferGeometry();
  g.setAttribute("position", new T.Float32BufferAttribute(p, 3));
  g.computeVertexNormals();
  return g;
};
const buzSekli = () => {
  const p = [], h = (i, r, y) => [Math.sin((i / 6) * TAU) * r * (1 + 0.18 * Math.sin(i * 2.4)), y, Math.cos((i / 6) * TAU) * r * (1 + 0.18 * Math.cos(i * 3.1))];
  for (let i = 0; i < 6; i++) {
    const a = h(i, 0.2, 0), b = h((i + 1) % 6, 0.2, 0), c = h(i, 0.165, 0.62), d = h((i + 1) % 6, 0.165, 0.62), t = [0.03, 1, -0.02];
    p.push(...a, ...b, ...c, ...c, ...b, ...d, ...c, ...d, ...t);
  }
  return koseli(p);
};
const tasSekli = () => {
  const g = new T.IcosahedronGeometry(0.5, 0), p = g.attributes.position, m = new Map();
  for (let i = 0; i < p.count; i++) {
    const k = [p.getX(i), p.getY(i), p.getZ(i)].map((v) => v.toFixed(3)).join(), s = m.get(k) ?? (m.set(k, 0.7 + 0.5 * Math.random()), m.get(k));
    p.setXYZ(i, p.getX(i) * s, p.getY(i) * s * 0.8, p.getZ(i) * s);
  }
  g.computeVertexNormals();
  return g;
};
const hancerSekli = () => {
  const p = [], kut = (a, b, c, d) => p.push(...a, ...b, ...c, ...c, ...b, ...d);
  for (const [x0, z0, x1, z1] of [[0.075, 0, 0, 0.022], [0, 0.022, -0.075, 0], [-0.075, 0, 0, -0.022], [0, -0.022, 0.075, 0]]) kut([x0, 0.5, z0], [x1, 0.5, z1], [x0 * 0.8, 0.14, z0], [x1 * 0.8, 0.14, z1]), p.push(x0 * 0.8, 0.14, z0, x1 * 0.8, 0.14, z1, 0, -0.18, 0);
  const kutu = (w, y0, y1, d) => { const q = [[w, d], [-w, d], [-w, -d], [w, -d]]; for (let i = 0; i < 4; i++) { const [a, b] = q[i], [c, e] = q[(i + 1) % 4]; kut([a, y1, b], [c, y1, e], [a, y0, b], [c, y0, e]); } };
  kutu(0.115, 0.5, 0.555, 0.045);
  kutu(0.034, 0.555, 0.8, 0.034);
  kutu(0.052, 0.8, 0.88, 0.052);
  return koseli(p);
};
const KATI = { buz: [80, buzSekli], tas: [64, tasSekli], hancer: [24, hancerSekli] }, kati = { buz: [], tas: [], hancer: [] }, kMesh = {};
const katiKur = () => {
  for (const [ad, [n, sekil]] of Object.entries(KATI)) {
    const g = sekil(), r = new T.InstancedBufferAttribute(new Float32Array(n * 4), 4).setUsage(T.DynamicDrawUsage);
    g.setAttribute("iRenk", r);
    const buz = ad === "buz";
    const o = (kMesh[ad] = new T.InstancedMesh(g, new T.ShaderMaterial({
      ...CARPIK, depthWrite: !buz, side: buz ? T.FrontSide : T.DoubleSide, uniforms: { uIsik, uGun: { value: R.look?.sun ?? new T.Vector3(0.4, 0.8, 0.4) } },
      vertexShader: `attribute vec4 iRenk; varying vec4 vRenk; varying vec3 vN, vW; varying float vY; void main(){ vRenk = iRenk; vY = position.y; vec4 w = instanceMatrix * vec4( position, 1. ); vW = w.xyz; vN = normalize( mat3( instanceMatrix ) * normal ); gl_Position = projectionMatrix * viewMatrix * w; }`,
      fragmentShader: buz
        ? `uniform vec3 uIsik, uGun; varying vec4 vRenk; varying vec3 vN, vW; varying float vY; void main(){ vec3 n = normalize( vN ), v = normalize( cameraPosition - vW ); float f = pow( 1. - abs( dot( n, v ) ), 1.6 ), s = pow( max( dot( reflect( - v, n ), uGun ), 0. ), 24. ), d = .5 + .5 * dot( n, uGun );
  vec3 c = mix( vec3( .10, .34, .60 ), vec3( .74, .92, 1. ), clamp( f * .75 + d * .35 + vY * .25, 0., 1. ) ) * ( uIsik * .9 + .28 ) + ( s * 1.8 + f * .35 ) * vec3( .85, .95, 1. ); float a = vRenk.a * ( .72 + .28 * f ); gl_FragColor = vec4( c * vRenk.rgb * a, a ); ${SON} }`
        : `uniform vec3 uIsik, uGun; varying vec4 vRenk; varying vec3 vN, vW; varying float vY; void main(){ vec3 n = normalize( vN ), v = normalize( cameraPosition - vW ); if( dot( n, v ) < 0. ) n = -n; float d = .45 + .75 * max( dot( n, uGun ), 0. ), s = pow( max( dot( reflect( - v, n ), uGun ), 0. ), 18. ); vec3 c = vRenk.rgb * uIsik * d${ad === "hancer" ? " + uIsik * s * 2.2 + vec3( .30, .42, .8 ) * .22" : ""}; gl_FragColor = vec4( c * vRenk.a, vRenk.a ); ${SON} }`,
    }), n));
    o.frustumCulled = false;
    o.renderOrder = 38;
    o.count = 0;
    R.scene.add(o);
  }
};
const parca = (ad, o) => {
  if (kati[ad].length < KATI[ad][0] * (kalite === 0 ? 0.4 : 1)) kati[ad].push({ vx: 0, vy: 0, vz: 0, g: 0, wx: 0, wy: 0, wz: 0, t: -(o.bekle ?? 0), bat: 0.4, cik: 0, renk: [1, 1, 1], yer: null, ...o });
};
const katiTik = (dt) => {
  for (const ad in kMesh) {
    const o = kMesh[ad], l = kati[ad], r = o.geometry.attributes.iRenk;
    let n = 0;
    for (let i = l.length - 1; i >= 0; i--) {
      const q = l[i];
      if ((q.t += dt) < 0) continue;
      if (q.t >= q.om) {
        l.splice(i, 1);
        continue;
      }
      q.vy -= q.g * dt;
      q.x += q.vx * dt;
      q.y += q.vy * dt;
      q.z += q.vz * dt;
      if (q.yer !== null && q.y < q.yer) {
        q.y = q.yer;
        if (q.sapla) (q.vx = q.vy = q.vz = q.g = q.wx = q.wy = q.wz = 0), q.sapla(q), (q.sapla = null), (q.yer = null);
        else if (q.vy < 0) (q.vy *= -0.3), (q.vx *= 0.5), (q.vz *= 0.5), (q.wx *= 0.5), (q.wz *= 0.5);
      }
      if (q.wx || q.wy || q.wz) q.q.multiply(KU.setFromEuler(EU.set(q.wx * dt, q.wy * dt, q.wz * dt, "XYZ")));
      const c = q.cik ? 1 - Math.pow(1 - Math.min(1, q.t / q.cik), 3) : 1, s = 1 - yum(q.om - q.bat, q.om, q.t), sy = q.sy * (q.cik ? c * (0.35 + 0.65 * s) : 1);
      o.setMatrixAt(n, M4.compose(V1.set(q.x, q.y, q.z), q.q, V2.set(q.sx * (q.cik ? 0.4 + 0.6 * c : 1), sy, q.sx * (q.cik ? 0.4 + 0.6 * c : 1))));
      r.setXYZW(n++, q.renk[0], q.renk[1], q.renk[2], s);
    }
    o.count = n;
    o.visible = n > 0;
    if (n) o.instanceMatrix.needsUpdate = r.needsUpdate = true;
  }
};

/* ---------- Yere yapışan izler ---------- */
/* tur 0-3: büyü çemberi, 4: dokudan (çatlak, buz, halka), 5: tehlike dairesi, 6: tehlike yolu */
const YER = 16, IZG = 15, yerler = [];
const yerSekli = () => {
  const g = new T.BufferGeometry(), I = [], uv = [];
  for (let j = 0; j < IZG; j++) for (let i = 0; i < IZG; i++) uv.push(i / (IZG - 1), j / (IZG - 1));
  for (let j = 0; j < IZG - 1; j++) for (let i = 0; i < IZG - 1; i++) { const a = j * IZG + i; I.push(a, a + 1, a + IZG, a + IZG, a + 1, a + IZG + 1); }
  g.setAttribute("position", new T.BufferAttribute(new Float32Array(IZG * IZG * 3), 3).setUsage(T.DynamicDrawUsage));
  g.setAttribute("uv", new T.Float32BufferAttribute(uv, 2));
  g.setIndex(I);
  return g;
};
const yerMalz = () => new T.ShaderMaterial({
  ...CARPIK, side: T.DoubleSide, uniforms: { uDoku, uCem, uIsik, uTur: { value: 0 }, uBol: { value: new T.Vector4() }, uRenk: { value: new T.Vector3() }, uGuc: { value: 1 }, uDon: { value: 0 }, uAc: { value: 1 }, uKoyu: { value: 0 }, uYol: { value: 1 }, uOn: { value: 0.15 } },
  vertexShader: `uniform float uOn; varying vec2 vU; void main(){ vU = uv; vec4 mv = viewMatrix * vec4( position, 1. ); gl_Position = projectionMatrix * mv; vec4 o = projectionMatrix * vec4( mv.xy, mv.z + uOn, 1. ); if( mv.z + uOn < -.5 ) gl_Position.z = o.z / o.w * gl_Position.w; }`,
  fragmentShader: `uniform sampler2D uDoku, uCem; uniform vec4 uBol; uniform vec3 uRenk, uIsik; uniform float uTur, uGuc, uDon, uAc, uKoyu, uYol; varying vec2 vU;${PARLAK}
void main(){ vec2 q = vU * 2. - 1.; float r = length( q ), e = 0., a = 0.; vec3 sm = vec3( 0. );
  if( uTur < 3.5 ){ float d = r > .772 ? uDon : - uDon * 1.5, c = cos( d ), s = sin( d ); vec2 u = clamp( vec2( c * q.x - s * q.y, s * q.x + c * q.y ) * .5 + .5, 0., 1. ); e = r < 1. ? texture2D( uCem, uBol.xy + u * uBol.zw ).r : 0.; e = e * smoothstep( uAc, uAc - .22, r ) + exp( - pow( ( r - uAc ) / .05, 2. ) ) * .5 * step( uAc, .99 ) * step( r, 1. ); e += .10 * smoothstep( 1., .2, r ) * step( r, .985 ); a = .30 * smoothstep( 1., .75, r ) * uKoyu; }
  else if( uTur < 4.5 ){ float c = cos( uDon ), s = sin( uDon ); vec2 u = clamp( vec2( c * q.x - s * q.y, s * q.x + c * q.y ) / max( uAc, .05 ) * .5 + .5, 0., 1. ); vec3 d = texture2D( uDoku, uBol.xy + u * uBol.zw ).rgb; e = d.r; a = d.b * uKoyu; sm = mix( vec3( .045, .035, .03 ), vec3( .70, .86, .98 ), d.g ) * uIsik; }
  else if( uTur < 5.5 ){ float k = fwidth( r ) * 1.5 + .004; e = smoothstep( k * 2.5, 0., abs( r - .965 ) ) * .85 + smoothstep( k * 1.6, 0., abs( r - .90 ) ) * .28; float d = step( r, .95 ); e += d * ( smoothstep( uAc - .16, uAc, r ) * step( r, uAc ) * .42 + step( r, uAc ) * .15 + pow( r, 5. ) * .22 ); a = d * .22 * uKoyu; }
  else { float x = abs( q.x ), k = fwidth( q.x ) * 1.5 + .006; e = smoothstep( k * 2., 0., abs( x - .95 ) ) * .8; float y = vU.y * uYol, o = fract( y - x * .55 - uDon ); e += step( x, .93 ) * ( step( vU.y, uAc ) * .16 + smoothstep( .16, .0, abs( o - .5 ) - .06 ) * .26 * smoothstep( .95, .5, x ) ); a = step( x, .95 ) * .18 * uKoyu; e *= smoothstep( 0., .03, vU.y ) * smoothstep( 1., .97, vU.y ); }
  gl_FragColor = vec4( sm * a * uGuc + korRenk( uRenk, min( e, 1. ) ) * uGuc, a * uGuc ); ${SON} }`,
});
let zemin = null;
const yuk = (x, z) => zemin?.Height(-x, z) ?? 0;
/** x,z three uzayında merkez; rx,rz yarım boy, yaw oyun derecesi. */
const yerIz = (tur, x, z, rx, { rz = rx, yaw = 0, renk = RENK.kor, om = 1, ac = 0.25, don = 0, guc = 1, koyu = 0, gi = 0.06, ci = 0.6, doku = null, bekle = 0, yol = 1, dolar = false, bas = 0 } = {}) => {
  let q = yerler.find((k) => !k.canli);
  if (!q) {
    if (yerler.length >= YER) return null;
    q = { o: new T.Mesh(yerSekli(), yerMalz()) };
    q.o.frustumCulled = false;
    q.o.renderOrder = 30;
    R.scene.add(q.o);
    yerler.push(q);
  }
  const p = q.o.geometry.attributes.position, a = (-yaw * Math.PI) / 180, c = Math.cos(a), s = Math.sin(a), u = q.o.material.uniforms;
  for (let j = 0, k = 0; j < IZG; j++)
    for (let i = 0; i < IZG; i++, k++) {
      const lx = ((i / (IZG - 1)) * 2 - 1) * rx, lz = ((j / (IZG - 1)) * 2 - 1) * rz, wx = x + lx * c + lz * s, wz = z - lx * s + lz * c;
      p.setXYZ(k, wx, yuk(wx, wz) + 0.06, wz);
    }
  p.needsUpdate = true;
  u.uTur.value = tur;
  if (tur < 4) u.uBol.value.set((tur & 1) * 0.5, tur < 2 ? 0.5 : 0, 0.5, 0.5);
  else if (doku) u.uBol.value.set(doku.u, doku.v, doku.w, doku.h);
  u.uRenk.value.set(...renk);
  u.uKoyu.value = koyu;
  u.uYol.value = yol;
  u.uOn.value = tur === 4 ? 0.2 : 0.75; // çember otun üstünden de seçilsin
  Object.assign(q, { canli: true, t: -bekle, om, ac, don, guc, gi, ci, dolar, bas });
  return q;
};
const yerTik = (dt) => {
  for (const q of yerler) {
    if (!q.canli) continue;
    q.t += dt;
    if (q.t >= q.om) {
      q.canli = q.o.visible = false;
      continue;
    }
    q.o.visible = q.t >= 0;
    if (q.t < 0) continue;
    const f = q.t / q.om, u = q.o.material.uniforms;
    u.uGuc.value = q.guc * Math.min(1, f / q.gi) * (1 - yum(q.ci, 1, f));
    u.uDon.value = q.bas + q.don * q.t;
    u.uAc.value = q.dolar ? f : q.ac > 0 ? 1 - Math.pow(1 - Math.min(1, q.t / q.ac), 2.2) : 1;
  }
};

/* ---------- Anlık ışıklar (hava.js gece ışıklarıyla birlikte işler) ---------- */
const isiklar = (DK.anlik = []);
const isik = (x, y, z, r, renk, guc = 1.6, om = 0.4, bekle = 0) => {
  if (isiklar.length > 9) isiklar.shift();
  const q = { x, y, z, r, c: renk, g: guc, om, t: -bekle, k: 0 };
  isiklar.push(q);
  return q;
};
const isikTik = (dt) => {
  for (let i = isiklar.length - 1; i >= 0; i--) {
    const q = isiklar[i];
    q.t += dt;
    if (q.t >= q.om) isiklar.splice(i, 1);
    else q.k = q.t < 0 ? 0 : q.g * Math.min(1, q.t / 0.04) * (1 - yum(0.25, 1, q.t / q.om)) * (0.92 + 0.08 * Math.sin(q.t * 60));
  }
};

/* ---------- Ortak parçalar ---------- */
const kac = (n) => Math.max(1, Math.round(n * [0.35, 0.7, 1][kalite]));
const kivilcim = (x, y, z, n, renk, hiz, { yon = null, dar = 1, g = 11, om = 0.5, b = 0.075, uzat = 0.045, p = 1.3 } = {}) => {
  const yr = yuk(x, z) + 0.05;
  for (let i = kac(n); i--; ) {
    const a = Math.random() * TAU, u = Math.random() * 2 - 1, q = Math.sqrt(1 - u * u), h = hiz * ara(0.45, 1.1);
    let vx = q * Math.cos(a), vy = Math.abs(u) * 0.9 + 0.15, vz = q * Math.sin(a);
    if (yon) (vx = yon[0] + vx * dar), (vy = yon[1] + (u * 0.8 + 0.2) * dar), (vz = yon[2] + vz * dar);
    zerre(S.kivilcim, x, y, z, { ...renkli(renk, p), vx: vx * h, vy: vy * h, vz: vz * h, g, d: 1.6, om: om * ara(0.6, 1.2), b0: b * ara(0.7, 1.4), b1: b * 0.35, en: 2, uzat, mod: 1, ci: 0.35, gi: 0.01, yer: yr, one: 0.1 });
  }
};
const kozler = (x, y, z, r, n, renk, { hiz = 1.6, om = 1.1, b = 0.07, d = 0.5, p = 1.4, y1 = 0.6 } = {}) => {
  for (let i = kac(n); i--; ) {
    const a = Math.random() * TAU, q = r * Math.sqrt(Math.random());
    zerre(S.kor, x + Math.cos(a) * q, y + Math.random() * y1, z + Math.sin(a) * q, { ...renkli(renk, p), vx: ara(-0.5, 0.5), vy: hiz * ara(0.5, 1.4), vz: ara(-0.5, 0.5), d, om: om * ara(0.5, 1.2), b0: b * ara(0.7, 1.6), b1: 0.01, bekle: Math.random() * 0.25, gi: 0.15, ci: 0.3, bagli: (p, dt) => ((p.vx += Math.sin(p.t * 7 + p.z * 3) * dt * 3), (p.vz += Math.cos(p.t * 6 + p.x * 3) * dt * 3)) });
  }
};
const parla = (x, y, z, b, renk, om = 0.22, p = 1) => zerre(S.isilti, x, y, z, { ...renkli(renk, p), om, b0: b * 0.7, b1: b * 1.15, gi: 0.02, ci: 0.1, one: 0.5 });
const yildiz = (x, y, z, b, renk, om = 0.16, p = 1) => zerre(S.yildiz, x, y, z, { ...renkli(renk, p), om, b0: b * 0.55, b1: b * 1.2, a: Math.random() * TAU, gi: 0.01, ci: 0.15, one: 0.5 });
const DUMAN = [0.42, 0.39, 0.37], TOZ = [0.62, 0.53, 0.42];
const duman = (x, y, z, r, n, b, { renk = DUMAN, k = 0.55, om = 1.3, hiz = 0.7, yuksel = 0.6, bekle = 0, d = 1.4 } = {}) => {
  for (let i = kac(n); i--; ) {
    const a = Math.random() * TAU, q = r * Math.sqrt(Math.random()), h = hiz * ara(0.4, 1.2);
    zerre(S.duman, x + Math.cos(a) * q, y + ara(0, 0.4) * b, z + Math.sin(a) * q, { ...dumanli(renk, k), vx: Math.cos(a) * h, vy: yuksel * ara(0.5, 1.3), vz: Math.sin(a) * h, d, om: om * ara(0.75, 1.25), b0: b * ara(0.6, 0.9), b1: b * ara(1.3, 1.8), a: Math.random() * TAU, da: ara(-0.5, 0.5), gi: 0.1, ci: 0.35, bekle: bekle + Math.random() * 0.08, us: 2 });
  }
};
const tozHalkasi = (x, z, r, n, b = 0.9, renk = TOZ, k = 0.4) => {
  for (let i = kac(n), m = i; i--; ) {
    const a = ((i + Math.random()) / m) * TAU, h = r * ara(2.2, 3);
    zerre(S.duman, x + Math.cos(a) * r * 0.25, yuk(x, z) + 0.25, z + Math.sin(a) * r * 0.25, { ...dumanli(renk, k), vx: Math.cos(a) * h, vy: ara(0.2, 0.7), vz: Math.sin(a) * h, d: 3, om: ara(0.6, 1), b0: b * 0.5, b1: b * 1.8, a: Math.random() * TAU, gi: 0.06, ci: 0.25, us: 2 });
  }
};
const alevler = (x, z, r, n, b, { renk = RENK.kor, om = 0.8, hiz = 0.8, bekle = 0, halka = false, disa = 0, p = 0.8 } = {}) => {
  for (let i = kac(n), m = i; i--; ) {
    const a = ((i + Math.random() * 0.8) / m) * TAU, q = halka ? r : r * Math.sqrt(Math.random()), h = b * ara(0.7, 1.3), px = x + Math.cos(a) * q, pz = z + Math.sin(a) * q;
    zerre(S.alev, px, yuk(px, pz) + h * 0.42, pz, { ...renkli(renk, p), vx: Math.cos(a) * disa, vy: hiz * ara(0.6, 1.2), vz: Math.sin(a) * disa, d: 1.2, om: om * ara(0.7, 1.2), b0: h * 0.75, b1: h * 1.15, en: 0.95, fps: ara(20, 28), faz: Math.random() * 16, gi: 0.12, ci: 0.45, bekle: bekle + Math.random() * 0.1, one: 0.5, us: 2 });
  }
};
const halka = (x, z, r, renk, om = 0.45, { p = 0.8, bekle = 0, b0 = 0.15 } = {}) => {
  const e = Math.max(0.6, r * 0.5), n = V1.set(yuk(x - e, z) - yuk(x + e, z), 2 * e, yuk(x, z - e) - yuk(x, z + e)).normalize();
  zerre(S.halka, x, yuk(x, z) + 0.12, z, { ...renkli(renk, p), om, b0: r * 2.1 * b0, b1: r * 2.1, mod: 3, ax: n.x, ay: n.y, az: n.z, a: Math.random() * TAU, gi: 0.02, ci: 0.25, us: 2.6, bekle, one: 0.12 });
};
const kayalar = (x, z, r, n, b, hiz, renk = [0.42, 0.37, 0.32]) => {
  const y = yuk(x, z);
  for (let i = kac(n); i--; ) {
    const a = Math.random() * TAU, h = hiz * ara(0.4, 1), s = b * ara(0.4, 1.2), q = r * Math.random();
    parca("tas", { x: x + Math.cos(a) * q, y: y + 0.1, z: z + Math.sin(a) * q, vx: Math.cos(a) * h * 0.6, vy: h * ara(0.8, 1.3), vz: Math.sin(a) * h * 0.6, g: 14, wx: ara(-9, 9), wy: ara(-9, 9), wz: ara(-9, 9), q: new T.Quaternion().setFromEuler(new T.Euler(ara(0, 6), ara(0, 6), 0)), sx: s, sy: s, om: ara(0.8, 1.4), bat: 0.35, yer: y + s * 0.25, renk: renk.map((c) => c * ara(0.8, 1.2)) });
  }
};
const buzlar = (x, z, r0, r1, n, boy, { bekle = 0, om = 1.3, yay: yy = 0.18 } = {}) => {
  for (let i = kac(n), m = i; i--; ) {
    const a = ((i + Math.random() * 0.7) / m) * TAU, q = ara(r0, r1), px = x + Math.cos(a) * q, pz = z + Math.sin(a) * q, b = boy * ara(0.55, 1.15), eg = ara(0.15, 0.55);
    parca("buz", { x: px, y: yuk(px, pz) - 0.08, z: pz, q: new T.Quaternion().setFromAxisAngle(new T.Vector3(Math.sin(a), 0, -Math.cos(a)), eg * (q > 0.4 ? -1 : 0.3)).multiply(new T.Quaternion().setFromAxisAngle(new T.Vector3(0, 1, 0), Math.random() * 6)), sx: b * ara(0.75, 1.15), sy: b, om: om * ara(0.85, 1.15), bat: 0.35, cik: 0.16, bekle: bekle + (q / Math.max(r1, 0.1)) * yy + Math.random() * 0.04 });
  }
};
const cicek = (s, x, y, z, r, n, renk, { hiz = 2, om = 1.4, b = 0.2, don = 2.6, p = 0.9 } = {}) => { // yaprak, tüy, kar: eksende dönerek yükselir
  for (let i = kac(n), m = i; i--; ) {
    const a0 = ((i + Math.random()) / m) * TAU, q = r * ara(0.4, 1), y0 = y + Math.random() * 0.5, h = hiz * ara(0.6, 1.2), w = don * ara(0.7, 1.3);
    zerre(s, x + Math.cos(a0) * q, y0, z + Math.sin(a0) * q, { ...renkli(renk, p), om: om * ara(0.7, 1.1), b0: b * ara(0.7, 1.2), b1: b * 0.6, a: Math.random() * TAU, da: ara(-4, 4), gi: 0.15, ci: 0.5, bekle: Math.random() * 0.3, bagli: (p) => { const a = a0 + p.t * w, k = q * (1 + p.t * 0.35); p.x = x + Math.cos(a) * k; p.z = z + Math.sin(a) * k; p.yy = y0 + h * p.t; } });
  }
};
const sutun = (x, z, renk, b = 5, en = 1.7, om = 0.9, p = 0.8, bekle = 0) => {
  const y = yuk(x, z);
  p *= 0.72;
  zerre(S.sutun, x, y + b * 0.42, z, { ...renkli(renk, p), om, b0: b, b1: b * 1.12, en: en / b, mod: 2, gi: 0.12, ci: 0.4, one: 0.12, bekle });
  zerre(S.isilti, x, y + 0.4, z, { ...renkli(renk, p * 0.7), om, b0: en * 1.6, b1: en * 1.9, gi: 0.12, ci: 0.35, bekle });
};
const simsek = (x, y, z, b, renk, om = 0.2, bekle = 0, p = 1.2) => {
  const s = S.simsek[(Math.random() * 4) | 0];
  zerre(s, x, y + b / 2, z, { ...renkli(renk, p), om, b0: b, b1: b, en: (Math.random() < 0.5 ? -1 : 1) * 0.25, mod: 2, gi: 0.01, ci: 0.3, bekle, one: 0.05 });
  parla(x, y + 0.2, z, 1.6, renk, om * 1.2, p * 0.8).bekle = bekle;
};
const kure = (x, y, z, b, renk, om = 0.4, p = 0.9, o = {}) => zerre(S.kure, x, y, z, { ...renkli(renk, p), om, b0: b * 0.5, b1: b, fps: 26, faz: Math.random() * 16, a: Math.random() * TAU, da: ara(-1, 1), gi: 0.08, ci: 0.35, us: 2, ...o });
/** Hacimsel patlama. b: yarıçap (metre). */
const patlama = (x, y, z, b, { renk = RENK.kor, om = 0.95, dum = [0.30, 0.27, 0.25], k = 0.85, n = 1, bekle = 0, p = 1.08 } = {}) => {
  for (let i = 0; i < n; i++) {
    const a = Math.random() * TAU, u = i ? b * 0.55 : 0;
    zerre(S.patlama, x + Math.cos(a) * u, y + (i ? ara(0, 0.4) * b : 0), z + Math.sin(a) * u, { ...renkli(renk, p), sr: dum[0], sy: dum[1], sm: dum[2], k, vy: 0.5, om: om * ara(0.85, 1.1), b0: b * 2.1 * (i ? 0.7 : 1), b1: b * 2.7 * (i ? 0.7 : 1), a: ara(-0.6, 0.6) + (Math.random() < 0.5 ? Math.PI : 0) * 0, gi: 0.001, ci: 0.82, bekle: bekle + i * 0.05, one: 0.45, us: 2 });
  }
};
const yanik = (x, z, r, om = 2.4, renk = RENK.kor) => yerIz(4, x, z, r, { doku: S.catlak, renk: renk.map((c) => c * 0.72), om, ac: 0.14, koyu: 0.95, ci: 0.3, bas: Math.random() * TAU, guc: 1 });

/* ---------- Renkten öge ---------- */
const oge = (c) => {
  const { r, g, b } = c;
  if (r > 0.7 && b > 0.65 && g < 0.62) return "golge";
  if (r < 0.75 && b > 0.8 && g > 0.6) return "buz";
  if (r < 0.75 && g > 0.8) return b > 0.55 ? "ruh" : "zehir";
  if (r < 0.8 && b > 0.7) return "golge";
  if (r > 0.8 && g < 0.34) return "kan";
  if (r > 0.8 && g < 0.66) return "kor";
  return g > 0.85 && b > 0.65 ? "celik" : "altin";
};
const d3 = (c) => [c.r, c.g, c.b];

/* ---------- Eski çizim işlevlerinin yeni karşılıkları ---------- */
const F = E.Effects.prototype;
const degis = (ad, fn) => (F[ad] = function (...a) { if (!this.$sus) fn.apply(this, a); });
degis("Puff", (t, c, n, i, s, isima) => {
  const b = Math.max(n, i);
  if (!isima) return void zerre(S.duman, -t.x, t.y, t.z, { ...dumanli([c.r, c.g, c.b].map((v) => v * 0.95), Math.min(1, (c.a ?? 1) * 0.9)), om: s * 1.3, b0: n * 1.5, b1: i * 1.7, vy: 0.35, a: Math.random() * TAU, da: ara(-0.5, 0.5), gi: 0.08, ci: 0.3, us: 2 });
  zerre(b < 0.5 ? S.kor : S.isilti, -t.x, t.y, t.z, { ...renkli(d3(c), Math.min(1.2, c.a ?? 1)), om: s, b0: n * 1.25, b1: i * 1.25, gi: 0.02, ci: 0.15 });
});
degis("Ring", (t, c, n, i, s) => halka(-t.x, t.z, i, d3(c), s, { p: 0.85, b0: n / i }));
degis("Rise", (t, c, n, i, s) => {
  if (n > 0.6 && oge(c) === "kor") return void zerre(S.alev, -t.x, t.y + n * 0.5, t.z, { ...renkli(d3(c), 0.85), vy: Math.abs(i) * 0.45, om: s * 1.1, b0: n * 1.5, b1: n * 1.9, fps: 26, faz: Math.random() * 16, gi: 0.12, ci: 0.4 });
  zerre(S.kor, -t.x, t.y, t.z, { ...renkli(d3(c), 1.2), vx: ara(-0.2, 0.2), vy: i, vz: ara(-0.2, 0.2), om: s, b0: n * 0.62, b1: 0.02, gi: 0.08, ci: 0.3 });
});
degis("Drift", (t, v, c, b, s, isima) => zerre(S.kor, -t.x, t.y, t.z, { ...renkli(d3(c), (c.a ?? 1) * 1.1), vx: -v.x, vy: v.y, vz: v.z, om: s, b0: b * 1.7, b1: b * 1.7, gi: 0.2, ci: 0.66 }));
degis("Sparks", (t, c, n, h) => {
  const o = oge(c), r = d3(c);
  kivilcim(-t.x, t.y, t.z, n, o === "altin" || o === "celik" ? [1, 0.66, 0.3] : r, h * 1.3, { g: o === "ruh" ? 1 : 10 });
});
degis("Slash", (t, yaw, c, b) => yay(-t.x, t.y, t.z, yaw, b * 0.62, d3(c), { egim: ara(-22, 22), acik: 2.7, om: 0.26, ters: Math.random() < 0.5, guc: 1.1 }));
degis("Column", (t, c) => {
  const x = -t.x, z = t.z, o = oge(c), r = d3(c), y = yuk(x, z);
  sutun(x, z, r, 5.2, 1.9, 1.1, 0.75);
  halka(x, z, 2.6, r, 0.7, { p: 0.9 });
  halka(x, z, 1.5, r, 0.9, { p: 0.7, bekle: 0.12 });
  yerIz(o === "ruh" || o === "zehir" ? 1 : o === "buz" ? 2 : o === "golge" ? 3 : 0, x, z, 1.9, { renk: r, om: 1.3, ac: 0.3, don: 1.4, guc: 0.8, ci: 0.5 });
  kozler(x, y, z, 0.9, 22, r, { hiz: 2.6, om: 1.2, b: 0.075 });
  if (o === "altin") cicek(S.tuy, x, y + 0.4, z, 1.1, 7, [1, 0.86, 0.55], { b: 0.24, hiz: 1.5 });
  isik(x, y + 1.3, z, 8, r, 1.5, 0.9);
});
/* Alan etkisi: ögesine göre */
const AN = {
  kor(x, z, r, buyuk) {
    const y = yuk(x, z);
    patlama(x, y + r * 0.32, z, Math.min(2.6, r * 0.62), { n: buyuk ? 3 : 2 });
    halka(x, z, r, RENK.kor, 0.5);
    kivilcim(x, y + 0.4, z, buyuk ? 26 : 16, RENK.kor, 7.5, { om: 0.8, b: 0.09 });
    kozler(x, y + 0.2, z, r * 0.7, 14, RENK.kor, { hiz: 2.6 });
    yanik(x, z, r * 0.8);
    duman(x, y + 0.5, z, r * 0.5, buyuk ? 7 : 4, r * 0.55, { bekle: 0.25, om: 1.7, k: 0.42, renk: [0.24, 0.22, 0.21] });
    if (buyuk) kayalar(x, z, r * 0.3, 10, 0.26, 6.5);
    isik(x, y + 1.2, z, r * 2.6 + 4, RENK.kor, 3, 0.55);
  },
  buz(x, z, r, buyuk) {
    const y = yuk(x, z);
    yerIz(4, x, z, r * 1.08, { doku: S.buz, renk: [0.5, 0.82, 1], om: 1.9, ac: 0.22, koyu: 0.85, guc: 0.62, ci: 0.5, bas: Math.random() * TAU });
    buzlar(x, z, r * 0.25, r * 0.95, buyuk ? 34 : 26, 1.45);
    if (buyuk) buzlar(x, z, r * 0.6, r * 0.9, 9, 2.3);
    halka(x, z, r * 1.05, RENK.buz, 0.42);
    tozHalkasi(x, z, r, 12, 1.1, [0.8, 0.9, 1], 0.34);
    for (let i = kac(18); i--; ) { const a = Math.random() * TAU, h = r * ara(1, 2.4); zerre(S.kar, x, y + 0.5, z, { ...renkli([0.6, 0.86, 1], 0.8), vx: Math.cos(a) * h, vy: ara(0.6, 2.4), vz: Math.sin(a) * h, d: 2, g: 1.6, om: ara(0.6, 1.2), b0: ara(0.12, 0.26), b1: 0.06, a: Math.random() * 6, da: ara(-3, 3), ci: 0.5 }); }
    kivilcim(x, y + 0.3, z, 14, [0.7, 0.9, 1], 6);
    isik(x, y + 1, z, r * 2.2 + 3, RENK.buz, 2.2, 0.6);
  },
  ruh(x, z, r) {
    const y = yuk(x, z);
    halka(x, z, r, RENK.ruh, 0.55, { p: 0.9 });
    kure(x, y + 0.9, z, Math.min(4, r * 1.1), RENK.ruh, 0.5, 0.6);
    cicek(S.yaprak, x, y + 0.2, z, r * 0.6, 14, [0.5, 1, 0.45], { b: 0.2, hiz: 1.7 });
    kozler(x, y, z, r * 0.8, 20, RENK.ruh, { hiz: 2 });
    isik(x, y + 1, z, r * 2 + 3, RENK.ruh, 1.6, 0.6);
  },
  zehir(x, z, r) {
    const y = yuk(x, z);
    halka(x, z, r, RENK.zehir, 0.5, { p: 0.8 });
    duman(x, y + 0.4, z, r * 0.7, 9, r * 0.55, { renk: [0.36, 0.55, 0.16], k: 0.5, om: 1.5 });
    kozler(x, y, z, r * 0.7, 16, RENK.zehir);
    isik(x, y + 0.8, z, r * 2 + 3, RENK.zehir, 1.3, 0.6);
  },
  golge(x, z, r, buyuk) {
    const y = yuk(x, z);
    kure(x, y + 0.9, z, Math.min(4.6, r * 1.3), RENK.golge, 0.45, 0.9);
    halka(x, z, r, RENK.golge, 0.5);
    duman(x, y + 0.4, z, r * 0.6, buyuk ? 12 : 8, r * 0.5 + 0.4, { renk: [0.16, 0.10, 0.26], k: 0.72, om: 1.4 });
    kivilcim(x, y + 0.8, z, 16, RENK.golge, 5, { g: 2 });
    isik(x, y + 1, z, r * 2 + 3, RENK.golge, 2, 0.5);
  },
  kan(x, z, r) {
    const y = yuk(x, z);
    halka(x, z, r, RENK.kan, 0.45);
    kure(x, y + 0.9, z, Math.min(3.6, r), RENK.kan, 0.35, 0.8);
    kivilcim(x, y + 0.7, z, 22, RENK.kan, 6.5);
    isik(x, y + 1, z, r * 2 + 3, RENK.kan, 1.9, 0.45);
  },
  altin(x, z, r, buyuk) {
    const y = yuk(x, z);
    halka(x, z, r, RENK.altin, 0.5);
    parla(x, y + 0.7, z, r * 1.3, RENK.altin, 0.3, 0.8);
    kivilcim(x, y + 0.5, z, buyuk ? 24 : 14, RENK.altin, 6.5);
    if (buyuk) tozHalkasi(x, z, r, 12), kayalar(x, z, r * 0.4, 8, 0.24, 5.5), yanik(x, z, r * 0.8, 1.9, RENK.altin);
    isik(x, y + 1, z, r * 2 + 3, RENK.altin, 1.9, 0.5);
  },
};
AN.celik = AN.altin;
/* Yer sarsan darbe: taş, toz, çatlak */
const sarsinti = (x, z, r, renk = RENK.altin, isiyan = 0.5) => {
  const y = yuk(x, z);
  const q = yanik(x, z, r * 0.95, 2.6, renk);
  if (q) q.guc = 1;
  tozHalkasi(x, z, r, 18, 1.25);
  duman(x, y + 0.3, z, r * 0.4, 7, r * 0.45, { renk: TOZ, k: 0.5, om: 1.3 });
  kayalar(x, z, r * 0.6, 18, 0.32, 7);
  halka(x, z, r, renk, 0.4, { p: isiyan });
  parla(x, y + 0.3, z, r * 1.2, renk, 0.18, isiyan);
  isik(x, y + 0.8, z, r * 2, renk, 1.6 * isiyan, 0.35);
};
degis("Burst", function (t, r, c, buyuk) {
  const x = -t.X, z = t.Z;
  if (this.$imp === "slam") return sarsinti(x, z, r, [1, 0.5, 0.18], 0.7);
  const o = IMP[this.$imp];
  o ? o(x, z, r) : AN[oge(c)](x, z, r, buyuk);
});
degis("Wave", (t, e, n, c) => {
  const N = 7, x0 = -t.X, z0 = t.Z, dx = -e.X - x0, dz = e.Z - z0;
  for (let i = 1; i <= N; i++) {
    const f = i / N, x = x0 + dx * f, z = z0 + dz * f, y = yuk(x, z), b = f * 0.22;
    patlama(x, y + 0.6, z, n * 0.5, { bekle: b, om: 0.7, k: 0.6 });
    alevler(x, z, n * 0.4, 3, n * 0.9, { bekle: b, om: 0.6 });
    setTimeoutOyun(b, () => (kayalar(x, z, n * 0.3, 3, 0.24, 5.5), kivilcim(x, y + 0.3, z, 5, RENK.kor, 6), isik(x, y + 0.8, z, 6, RENK.kor, 1.8, 0.3)));
  }
  const L = Math.hypot(dx, dz) / 2;
  yerIz(4, x0 + dx / 2, z0 + dz / 2, n * 0.7, { rz: L, yaw: (Math.atan2(-dx, dz) * 180) / Math.PI, doku: S.catlak, renk: [0.6, 0.22, 0.05], om: 2.2, ac: 0, koyu: 0.9, ci: 0.4 });
});
degis("WarnCircle", (t, r, om) => yerIz(5, -t.X, t.Z, r, { renk: [1, 0.2, 0.07], om: Math.max(0.1, om), dolar: true, koyu: 1, gi: 0.12, ci: 0.9, guc: 0.9 }));
degis("WarnLine", (t, e, n, om) => {
  const dx = e.X - t.X, dz = e.Z - t.Z, L = Math.hypot(dx, dz);
  yerIz(6, -(t.X + dx / 2), t.Z + dz / 2, n / 2, { rz: L / 2, yaw: (Math.atan2(dx, dz) * 180) / Math.PI, renk: [1, 0.2, 0.07], om, dolar: true, koyu: 1, gi: 0.12, ci: 0.9, guc: 0.9, yol: L / 1.6, don: 1.6 });
});
/* Oyun saatiyle gecikme (duraklayınca o da durur) */
const bekleyen = [];
const setTimeoutOyun = (s, f) => (s <= 0 ? f() : bekleyen.push({ s, f }));

/* ---------- Mermiler ---------- */
const atislar = [];
const atis = (o) => atislar.push({ t: 0, bekle: 0, yay: 0.15, iz: 0, ...o });
const EN = { // uçarken bıraktığı iz ve başı
  kor: (b) => ({ renk: RENK.kor, bas: (q) => { q.h = [zerre(S.patlama, 0, 0, 0, { ...renkli(RENK.kor, 1), om: 9, b0: b * 1.7, b1: b * 1.7, fps: 0.001, faz: 6, gi: 0, ci: 1 }), zerre(S.isilti, 0, 0, 0, { ...renkli(RENK.kor, 0.8), om: 9, b0: b * 2.4, b1: b * 2.4, gi: 0, ci: 1 })]; q.isik = isik(0, -99, 0, 4 + b * 2.5, RENK.kor, 1.7, 9); },
    iz: (q, x, y, z, yx, yy, yz) => { zerre(S.alev, x, y, z, { ...renkli(RENK.kor, 0.85), vx: -yx * 2, vy: -yy * 2 + 0.4, vz: -yz * 2, om: 0.3, b0: b * 1.4, b1: b * 0.5, a: Math.random() * TAU, fps: 30, faz: Math.random() * 16, gi: 0.02, ci: 0.2 }); if (Math.random() < 0.5) kivilcim(x, y, z, 1, RENK.kor, 1.6, { g: 3 }); if (b > 0.5) zerre(S.duman, x, y, z, { ...dumanli([0.22, 0.2, 0.19], 0.3), om: 0.8, b0: b, b1: b * 2, a: Math.random() * TAU, bekle: 0.08, gi: 0.2, ci: 0.2 }); },
    son: (x, y, z) => { patlama(x, y, z, b * 1.05, { om: 0.6, k: 0.5 }); kivilcim(x, y, z, 10, RENK.kor, 5); isik(x, y, z, 6, RENK.kor, 2, 0.35); } }),
  kure: (renk, b, dal = 2) => ({ renk, bas: (q) => { q.h = [zerre(S.kure, 0, 0, 0, { ...renkli(renk, 1.1), om: 9, b0: b * 1.7, b1: b * 1.7, fps: 26, gi: 0, ci: 1 }), zerre(S.isilti, 0, 0, 0, { ...renkli(renk, 0.75), om: 9, b0: b * 2.6, b1: b * 2.6, gi: 0, ci: 1 })]; q.isik = isik(0, -99, 0, 4 + b * 2, renk, 1.4, 9); },
    iz: (q, x, y, z, yx, yy, yz) => { for (let i = 0; i < dal; i++) { const a = q.t * 26 + (i / dal) * TAU, r = b * 0.55; zerre(S.kor, x + Math.cos(a) * r * -yz, y + Math.sin(a) * r, z + Math.cos(a) * r * yx, { ...renkli(renk, 1.2), om: 0.42, b0: b * 0.42, b1: 0.02, gi: 0.01, ci: 0.2 }); } zerre(S.isilti, x, y, z, { ...renkli(renk, 0.45), om: 0.26, b0: b * 1.3, b1: b * 0.3, gi: 0.01, ci: 0.1 }); },
    son: (x, y, z) => { kure(x, y, z, b * 4, renk, 0.32, 1); yildiz(x, y, z, b * 4.5, renk, 0.16); kivilcim(x, y, z, 10, renk, 4.5, { g: 3 }); isik(x, y, z, 6, renk, 1.9, 0.35); } }),
};
const MERMI = {
  ember: EN.kor(0.42), flame_orb: EN.kor(0.85), ash_bolt: EN.kor(0.36), ates: EN.kor(0.5),
  spirit: EN.kure(RENK.ruh, 0.36), spirit_bolt: EN.kure(RENK.ruh, 0.6, 3), life_drain: EN.kure(RENK.kan, 0.5, 3), frost: EN.kure(RENK.buz, 0.4), shadow: EN.kure(RENK.golge, 0.42), venom: EN.kure(RENK.zehir, 0.38), web: EN.kure([0.8, 0.85, 1], 0.36),
};
const MERMI_OGE = { kor: MERMI.ember, buz: MERMI.frost, ruh: MERMI.spirit, golge: MERMI.shadow, zehir: MERMI.venom, kan: EN.kure(RENK.kan, 0.4), altin: EN.kure(RENK.altin, 0.36), celik: EN.kure(RENK.celik, 0.34) };
yontem(E.Effects, "Shoot", function (eski, bas, son, hedef, bekle, sure, tur) {
  const once = this.shots.Count;
  if (tur === "rock" || /arrow|shot|trap/.test(tur)) return eski(bas, son, hedef, bekle, sure, tur); // gerçek oku ve taşı olanlar
  const e = MERMI[tur] ?? MERMI_OGE[oge(E.Effects.KindColor(tur))];
  void once;
  atis({ x: -bas.x, y: bas.y, z: bas.z, son: [-son.x, son.y, son.z], hedef, bekle: bekle ?? 0, om: Math.max(0.06, sure), e, tur });
});
const atisTik = (dt) => {
  for (let i = atislar.length - 1; i >= 0; i--) {
    const q = atislar[i];
    if (q.bekle > 0) {
      q.bekle -= dt;
      continue;
    }
    if (!q.h) {
      q.h = [];
      q.e.bas(q);
      q.px = q.x;
      q.py = q.y;
      q.pz = q.z;
    }
    q.t += dt;
    const f = Math.min(1, q.t / q.om), c = q.hedef && !U.$dead(q.hedef) && q.hedef.isActiveAndEnabled ? q.hedef.Chest : null, s = c ? [-c.x, c.y, c.z] : q.son;
    const x = q.x + (s[0] - q.x) * f, y = q.y + (s[1] - q.y) * f + Math.sin(f * Math.PI) * q.yay * 2, z = q.z + (s[2] - q.z) * f;
    const dx = x - q.px, dy = y - q.py, dz = z - q.pz, L = Math.hypot(dx, dy, dz) || 1e-4;
    for (const h of q.h) if (h) (h.x = x), (h.yy = y), (h.z = z), (h.t = Math.min(h.t, 1)), h.s === S.patlama && ((h.a += dt * 9), (h.s = PATLAMA_BAS));
    if (q.isik) (q.isik.x = x), (q.isik.y = y), (q.isik.z = z), (q.isik.t = 0.05);
    q.iz += L;
    for (let k = 0; q.iz > 0.28 && k < 6; k++) {
      q.iz -= 0.28;
      const g = Math.min(1, q.iz / L);
      q.e.iz(q, x - dx * g, y - dy * g, z - dz * g, dx / L, dy / L, dz / L);
    }
    q.px = x;
    q.py = y;
    q.pz = z;
    if (f >= 1) {
      for (const h of q.h) if (h) (h.om = h.t + 0.05), (h.ci = 0);
      if (q.isik) (q.isik.om = 0.1), (q.isik.t = 0.09);
      if (!q.sessiz) q.e.son(x, y, z, q);
      q.bitti?.(x, y, z);
      atislar.splice(i, 1);
    }
  }
};
const PATLAMA_BAS = K(768, 0, 128); // topun kendisi: patlamanın yanan karesi

/* Gökten düşenler */
const goktasi = (x, z, om, r) => {
  const y = yuk(x, z), h = 17, ox = 5.5, oz = -4;
  yerIz(0, x, z, r, { renk: RENK.kor, om: om + 0.25, ac: 0.3, don: 0.9, koyu: 1, ci: 0.85, guc: 1 });
  yerIz(5, x, z, r, { renk: RENK.kor, om: Math.max(0.1, om), dolar: true, koyu: 0, gi: 0.1, ci: 0.95, guc: 0.5 });
  const uc = Math.min(om, 0.62), e = EN.kor(1.7), tas = { q: new T.Quaternion(), sx: 1.5, sy: 1.5 };
  parca("tas", { x: x + ox, y: y + h, z: z + oz, vx: -ox / uc, vy: -(h - 0.4) / uc, vz: -oz / uc, wx: 6, wy: 4, ...tas, bekle: om - uc, om: uc, bat: 0.01, renk: [0.24, 0.17, 0.14] });
  atis({ x: x + ox, y: y + h, z: z + oz, son: [x, y + 0.4, z], bekle: om - uc, om: uc, e, sessiz: true, yay: 0 });
};
degis("Fall", (t, om, c, b) => {
  const x = -t.X, z = t.Z;
  if (b > 1) return goktasi(x, z, om, 4.4);
  hancer(x, z, om);
});
const hancer = (x, z, om, renk = [0.62, 0.68, 0.86]) => {
  const y = yuk(x, z), h = 9, uc = 0.24, ex = ara(1.4, 3.4), ez = ara(-1.6, 1.6), yon = V1.set(-ex, -h, -ez).normalize();
  const q = new T.Quaternion().setFromUnitVectors(new T.Vector3(0, -1, 0), yon);
  parca("hancer", { x: x + ex, y: y + h, z: z + ez, vx: -ex / uc, vy: -h / uc, vz: -ez / uc, q, sx: 1.7, sy: 1.55, bekle: Math.max(0, om - uc), om: 1.15, bat: 0.3, yer: y + 0.1, renk, sapla: (p) => { kivilcim(p.x, p.y, p.z, 4, RENK.celik, 3.4, { om: 0.3 }); duman(p.x, p.y, p.z, 0.1, 1, 0.5, { renk: TOZ, k: 0.4, om: 0.6 }); } });
  zerre(S.kesik, x + ex * 0.4, y + h * 0.42, z + ez * 0.4, { ...renkli([0.55, 0.62, 1], 0.6), mod: 1, ax: yon.x, ay: yon.y, az: yon.z, b0: 0.16, b1: 0.02, en: 38, om: 0.24, bekle: Math.max(0, om - 0.08), gi: 0.05, ci: 0.2 });
};
degis("Meteor", (t, r) => IMP.meteor(-t.X, t.Z, r));
/* Ejder soluğu: ağızdan yere yayılan gerçek alev */
degis("Breath", (v, e, n, w) => {
  const o = U.$dead(v) ? null : v.transform, kf = o && (v.$bas ??= v.gameObject.$o.getObjectByName("jaw") ?? v.gameObject.$o.getObjectByName("head") ?? 0), m = kf ? (kf.updateWorldMatrix(true, false), kf.matrixWorld.elements) : null, sc = v?.scale ?? 1; // ağızdan çıkar
  const ax = m ? m[12] - o.forward.x * 0.7 * sc : o ? -(o.position.x + o.forward.x * 4.2) : -e.X, ay = m ? m[13] : o ? o.position.y + 2.7 : yuk(-e.X, e.Z) + 2, az = m ? m[14] + o.forward.z * 0.7 * sc : o ? o.position.z + o.forward.z * 4.2 : e.Z;
  const bx = -n.X, bz = n.Z, by = yuk(bx, bz) + 0.5, L = Math.hypot(bx - ax, bz - az) || 1, sx = -(bz - az) / L, sz = (bx - ax) / L;
  for (let i = kac(90); i--; ) {
    const b = Math.random() * 0.85, hiz = ara(0.85, 1.1) * 15, om = (L / hiz) * ara(0.7, 1.05), yn = ara(-0.5, 0.5) * w, q = ara(0.55, 1);
    zerre(Math.random() < 0.62 ? S.patlama : S.alev, ax, ay, az, { ...renkli(RENK.kor, 1.05), sr: 0.2, sy: 0.17, sm: 0.16, k: 0.4, vx: ((bx - ax) / L) * hiz + (sx * yn) / om, vy: ((by - ay) / L) * hiz, vz: ((bz - az) / L) * hiz + (sz * yn) / om, d: 0.35, om: om + 0.25, b0: 0.8 * q, b1: w * 0.85 * q, a: Math.random() * TAU, da: ara(-2, 2), gi: 0.02, ci: 0.6, bekle: b, yer: yuk(ax, az) + 0.3 });
  }
  for (let i = 0; i < 6; i++) { const f = (i + 1) / 6, x = ax + (bx - ax) * f, z = az + (bz - az) * f; setTimeoutOyun(0.1 + f * 0.35, () => (isik(x, yuk(x, z) + 1.2, z, 8, RENK.kor, 2.4, 0.7), alevler(x, z, w * 0.3 * (0.4 + f), 3, 1.5, { om: 0.9 }), kozler(x, yuk(x, z) + 0.3, z, w * 0.4, 5, RENK.kor, { hiz: 2.6 }))); }
  yerIz(4, ax + (bx - ax) * 0.55, az + (bz - az) * 0.55, w * 0.62, { rz: L * 0.5, yaw: (Math.atan2(-(bx - ax), bz - az) * 180) / Math.PI, doku: S.catlak, renk: [0.55, 0.2, 0.05], om: 3, bekle: 0.3, ac: 0, koyu: 0.95, ci: 0.4 });
});

/* ---------- Yeteneklerin patlama anı ("imp" olayı) ---------- */
const alevHalkasi = (x, z, r, renk = RENK.kor) => {
  for (let i = kac(26), m = i; i--; ) {
    const a = ((i + Math.random() * 0.5) / m) * TAU, h = r * 2.3, c = Math.cos(a), s = Math.sin(a), b = ara(1.1, 1.7);
    zerre(S.alev, x + c * 0.7, yuk(x, z) + b * 0.42, z + s * 0.7, { ...renkli(renk, 0.95), vx: c * h, vy: 0.3, vz: s * h, d: 2.3, om: ara(0.55, 0.8), b0: b * 0.6, b1: b * 1.2, fps: 26, faz: Math.random() * 16, gi: 0.06, ci: 0.5, one: 0.5 });
  }
};
const IMP = {
  frost_ring: (x, z, r) => AN.buz(x, z, r, true),
  flame_orb: (x, z, r) => AN.kor(x, z, r * 1.15, false),
  meteor(x, z, r) {
    const y = yuk(x, z);
    patlama(x, y + 1.3, z, r * 0.62, { n: 4, om: 1.3 });
    sarsinti(x, z, r, RENK.kor, 1);
    kivilcim(x, y + 0.6, z, 34, RENK.kor, 11, { om: 1, b: 0.11 });
    kozler(x, y + 0.3, z, r * 0.8, 26, RENK.kor, { hiz: 3.4, om: 1.6, b: 0.1 });
    alevler(x, z, r * 0.7, 10, 1.7, { om: 1.3, bekle: 0.12 });
    duman(x, y + 1, z, r * 0.4, 8, r * 0.5, { bekle: 0.35, om: 2.2, k: 0.5, renk: [0.2, 0.18, 0.17], yuksel: 1.4 });
    isik(x, y + 2, z, r * 3 + 6, RENK.kor, 4, 0.8);
  },
  ash_storm(x, z, r) {
    const y = yuk(x, z);
    AN.kor(x, z, r, true);
    for (let i = 0; i < 5; i++) { const a = (i / 5) * TAU + 0.6, q = r * 0.62; patlama(x + Math.cos(a) * q, y + 0.7, z + Math.sin(a) * q, r * 0.3, { bekle: 0.07 + i * 0.06, om: 0.8 }); }
    duman(x, y + 0.6, z, r * 0.9, 12, 1.5, { renk: [0.26, 0.23, 0.22], k: 0.55, om: 2, bekle: 0.2, yuksel: 1.2 });
    alevler(x, z, r * 0.8, 9, 1.5, { bekle: 0.1, om: 1 });
  },
  ancestor_circle(x, z, r) {
    const y = yuk(x, z);
    AN.ruh(x, z, r);
    for (let i = 0; i < 5; i++) { const a = (i / 5) * TAU, q = r * 0.62, b = i * 0.05; simsek(x + Math.cos(a) * q, yuk(x + Math.cos(a) * q, z + Math.sin(a) * q), z + Math.sin(a) * q, 6.5, [0.35, 1, 0.8], 0.24, b); sutun(x + Math.cos(a) * q, z + Math.sin(a) * q, RENK.ruh, 3.4, 0.8, 0.6, 0.6, b); }
    simsek(x, y, z, 8, [0.5, 1, 0.9], 0.3, 0.1);
    isik(x, y + 2, z, r * 2.6 + 4, RENK.ruh, 2.6, 0.45);
  },
  dagger_rain: (x, z, r) => (halka(x, z, r, RENK.golge, 0.4, { p: 0.6 }), kivilcim(x, yuk(x, z) + 0.3, z, 16, RENK.celik, 5), tozHalkasi(x, z, r * 0.8, 9, 0.8), isik(x, yuk(x, z) + 1, z, r * 2, RENK.golge, 1.1, 0.35)),
  arrow_rain: (x, z, r) => (halka(x, z, r, RENK.altin, 0.4, { p: 0.55 }), tozHalkasi(x, z, r * 0.8, 10, 0.9), kivilcim(x, yuk(x, z) + 0.3, z, 14, RENK.altin, 5)),
  hunter_trap(x, z, r) {
    const y = yuk(x, z);
    for (let i = 0; i < 6; i++) { const a = (i / 6) * TAU; zerre(S.kesik, x + Math.cos(a) * r * 0.5, y + 0.25, z + Math.sin(a) * r * 0.5, { ...renkli([0.8, 0.88, 1], 1), mod: 1, ax: Math.cos(a), ay: 0.12, az: Math.sin(a), b0: 0.42, b1: 0.05, en: (r / 0.42) * 1.05, om: 0.4, ci: 0.2 }); }
    halka(x, z, r, [0.75, 0.85, 1], 0.42);
    tozHalkasi(x, z, r, 12);
    kivilcim(x, y + 0.4, z, 24, [1, 0.8, 0.45], 6.5);
    isik(x, y + 0.8, z, r * 2, [0.9, 0.85, 0.7], 1.4, 0.3);
  },
  flame_wave: (x, z, r) => (alevHalkasi(x, z, r), yanik(x, z, r * 0.7, 1.8), kozler(x, yuk(x, z), z, r, 18, RENK.kor, { hiz: 2.6 })),
  hell_circle(x, z, r) {
    AN.kor(x, z, r, true);
    alevler(x, z, r * 0.9, 20, 2, { om: 1.2 });
  },
  hell_gate(x, z, r) {
    const y = yuk(x, z);
    yanik(x, z, r * 1.15, 3.4);
    for (let i = 0; i < 7; i++) { const a = (i / 7) * TAU, q = r * 0.66, px = x + Math.cos(a) * q, pz = z + Math.sin(a) * q; zerre(S.alev, px, yuk(px, pz) + 2, pz, { ...renkli(RENK.kor, 1.1), om: 1.1, b0: 3.6, b1: 5.2, en: 0.55, fps: 26, faz: i * 2.3, gi: 0.1, ci: 0.55, bekle: i * 0.04, one: 0.4, us: 2.5 }); }
    patlama(x, y + 1.6, z, r * 0.6, { n: 3, om: 1.2 });
    sutun(x, z, RENK.kor, 8, 3.2, 0.9, 0.9);
    alevler(x, z, r * 0.95, 18, 2, { om: 1.3 });
    kayalar(x, z, r * 0.6, 18, 0.34, 8);
    kivilcim(x, y + 0.6, z, 30, RENK.kor, 10, { om: 0.9, b: 0.1 });
    kozler(x, y, z, r, 30, RENK.kor, { hiz: 3.6, om: 1.6, b: 0.1 });
    halka(x, z, r * 1.1, RENK.kor, 0.5);
    duman(x, y + 1, z, r * 0.6, 9, r * 0.5, { bekle: 0.3, om: 2.2, k: 0.45, renk: [0.2, 0.17, 0.16], yuksel: 1.5 });
    isik(x, y + 2, z, r * 3 + 6, RENK.kor, 4, 1);
  },
};
IMP.ember = IMP.ash_bolt = null;

/* ---------- Yeteneklerin başlangıcı ("skl" olayı) ---------- */
/* c: { x, y, z ayak ucu, yaw, on [x,z] önü, v görünüm, o olay, hx, hz hedef yeri } */
const YET = {
  shield_bash(c) {
    const x = c.x + c.on[0] * 1.5, z = c.z + c.on[1] * 1.5;
    yildiz(x, c.y + 1.15, z, 3.2, RENK.altin, 0.2);
    parla(x, c.y + 1.1, z, 2.4, RENK.altin, 0.2);
    yay(c.x, c.y + 1.1, c.z, c.yaw, 2.3, RENK.altin, { acik: 2, om: 0.24, ic: 0.55 });
    kivilcim(x, c.y + 1.1, z, 18, RENK.altin, 8, { yon: [c.on[0], 0.15, c.on[1]], dar: 0.75 });
    tozHalkasi(x, z, 1.4, 7, 0.8);
    yanik(x, z, 1.25, 1.5, RENK.altin);
    isik(x, c.y + 1, z, 6, RENK.altin, 2, 0.3);
    halkaDik(c, RENK.altin);
    izBasla(c.v, RENK.altin);
  },
  whirlwind(c) {
    for (let i = 0; i < 3; i++) yay(c.x, c.y + 0.75 + i * 0.28, c.z, c.yaw + i * 130, 3.6 - i * 0.35, i === 1 ? RENK.celik : RENK.altin, { acik: 5.6, om: 0.42, egim: [6, -9, 12][i], bekle: i * 0.07, ic: 0.5, guc: 1.1 });
    tozHalkasi(c.x, c.z, 3, 14, 1);
    halka(c.x, c.z, 3.5, RENK.altin, 0.42, { p: 0.55 });
    for (let i = kac(18); i--; ) { const a = Math.random() * TAU, r = ara(1.4, 3.2); zerre(S.kivilcim, c.x, 0, c.z, { ...renkli([1, 0.86, 0.6], 0.9), om: ara(0.3, 0.55), b0: 0.09, b1: 0.03, en: 9, mod: 1, bekle: Math.random() * 0.15, gi: 0.1, ci: 0.4, bagli: (p) => { const q = a + p.t * 11; p.x = c.x + Math.cos(q) * r; p.z = c.z + Math.sin(q) * r; p.yy = c.y + 0.5 + p.t * 1.6; p.ax = -Math.sin(q); p.ay = 0.1; p.az = Math.cos(q); } }); }
    isik(c.x, c.y + 1, c.z, 7, RENK.altin, 1.5, 0.4);
    izBasla(c.v, RENK.altin, { om: 0.7 });
  },
  war_cry(c) {
    yerIz(0, c.x, c.z, 2.7, { renk: [1, 0.3, 0.1], om: 1.4, ac: 0.25, don: 1.6, ci: 0.5 });
    halka(c.x, c.z, 5, [1, 0.36, 0.14], 0.6);
    halka(c.x, c.z, 3.4, [1, 0.5, 0.2], 0.6, { bekle: 0.12 });
    alevler(c.x, c.z, 1.5, 10, 1.3, { halka: true, om: 0.9 });
    sutun(c.x, c.z, [1, 0.35, 0.12], 5, 2, 0.9, 0.7);
    kozler(c.x, c.y, c.z, 1.6, 24, RENK.kor, { hiz: 3 });
    isik(c.x, c.y + 1.4, c.z, 9, [1, 0.4, 0.15], 2.2, 0.8);
  },
  shadow_step(c) {
    const p = [[c.ox, c.oz], [c.x, c.z]];
    for (const [x, z] of p) duman(x, yuk(x, z) + 0.7, z, 0.5, 7, 1.2, { renk: [0.13, 0.08, 0.22], k: 0.8, om: 0.9 }), kure(x, yuk(x, z) + 1, z, 2.4, RENK.golge, 0.32, 0.8), kivilcim(x, yuk(x, z) + 1, z, 9, RENK.golge, 4, { g: 2 });
    for (let i = 1; i < 7; i++) { const f = i / 7, x = p[0][0] + (p[1][0] - p[0][0]) * f, z = p[0][1] + (p[1][1] - p[0][1]) * f; zerre(S.duman, x, yuk(x, z) + 0.9, z, { ...dumanli([0.16, 0.1, 0.28], 0.6), om: 0.6, b0: 0.8, b1: 1.5, a: Math.random() * 6, bekle: f * 0.07, gi: 0.05, ci: 0.2 }); }
    isik(c.x, c.y + 1, c.z, 6, RENK.golge, 1.8, 0.35);
    izBasla(c.v, RENK.golge);
    izBasla(c.v, RENK.golge, { kemik: "propL" });
  },
  venom_blade(c) {
    yay(c.x + c.on[0] * 0.5, c.y + 1.1, c.z + c.on[1] * 0.5, c.yaw, 2.1, RENK.zehir, { egim: 28, om: 0.3 });
    yay(c.x + c.on[0] * 0.5, c.y + 1.1, c.z + c.on[1] * 0.5, c.yaw, 2, RENK.zehir, { egim: -34, om: 0.3, ters: true, bekle: 0.08 });
    const x = c.x + c.on[0] * 1.7, z = c.z + c.on[1] * 1.7;
    duman(x, c.y + 0.9, z, 0.5, 5, 0.9, { renk: [0.32, 0.55, 0.12], k: 0.5, om: 1.1 });
    kivilcim(x, c.y + 1.1, z, 12, RENK.zehir, 4.4, { g: 9 });
    isik(x, c.y + 1, z, 5, RENK.zehir, 1.4, 0.35);
    izBasla(c.v, RENK.zehir);
    izBasla(c.v, RENK.zehir, { kemik: "propL" });
  },
  smoke_veil(c) {
    duman(c.x, c.y + 0.4, c.z, 1.2, 16, 1.7, { renk: [0.27, 0.25, 0.32], k: 0.8, om: 1.9, hiz: 1.6 });
    tozHalkasi(c.x, c.z, 2, 8, 1, [0.3, 0.28, 0.36], 0.5);
    kivilcim(c.x, c.y + 0.6, c.z, 8, RENK.golge, 3);
  },
  night_veil(c) {
    yerIz(3, c.x, c.z, 2.5, { renk: RENK.golge, om: 1.7, ac: 0.3, don: 1.2, ci: 0.5 });
    duman(c.x, c.y + 0.4, c.z, 1.2, 16, 1.7, { renk: [0.12, 0.07, 0.22], k: 0.85, om: 1.8, hiz: 1.5 });
    kure(c.x, c.y + 1, c.z, 3.6, RENK.golge, 0.6, 0.9);
    kozler(c.x, c.y, c.z, 1.8, 26, [0.75, 0.5, 1], { hiz: 1.6, om: 1.7 });
    halka(c.x, c.z, 3.2, RENK.golge, 0.5);
    isik(c.x, c.y + 1.2, c.z, 7, RENK.golge, 2, 0.8);
  },
  spirit_bolt: (c) => el(c, RENK.ruh, 1), life_drain: (c) => el(c, RENK.kan, 1.1), flame_orb: (c) => el(c, RENK.kor, 1.3),
  healing_wave(c) {
    yerIz(1, c.x, c.z, 3.6, { renk: [0.35, 1, 0.55], om: 1.6, ac: 0.35, don: 1, ci: 0.5 });
    halka(c.x, c.z, 7.6, RENK.ruh, 0.95, { p: 0.75 });
    halka(c.x, c.z, 5, [0.7, 1, 0.5], 0.9, { p: 0.6, bekle: 0.15 });
    cicek(S.yaprak, c.x, c.y + 0.2, c.z, 2.2, 20, [0.55, 1, 0.4], { b: 0.22, hiz: 1.8, om: 1.7 });
    kozler(c.x, c.y, c.z, 3, 26, [0.6, 1, 0.6], { hiz: 2.2, om: 1.5 });
    sutun(c.x, c.z, [0.45, 1, 0.65], 4.6, 1.8, 1, 0.55);
    isik(c.x, c.y + 1.2, c.z, 9, RENK.ruh, 1.5, 1);
  },
  spirit_spring(c) {
    yerIz(1, c.x, c.z, 4.6, { renk: [0.3, 1, 0.7], om: 3, ac: 0.5, don: 0.7, ci: 0.6 });
    for (let i = 0; i < 3; i++) halka(c.x, c.z, 4 + i * 2, RENK.ruh, 1, { p: 0.6, bekle: i * 0.22 });
    cicek(S.yaprak, c.x, c.y + 0.1, c.z, 3.4, 26, [0.5, 1, 0.45], { b: 0.24, hiz: 1.5, om: 2.4 });
    sutun(c.x, c.z, RENK.ruh, 6, 2.4, 1.6, 0.6);
    kozler(c.x, c.y, c.z, 4, 34, RENK.ruh, { hiz: 2, om: 2 });
    isik(c.x, c.y + 1.4, c.z, 11, RENK.ruh, 1.6, 1.6);
  },
  ancestor_circle: (c) => (yerIz(1, c.hx, c.hz, c.o.R, { renk: RENK.ruh, om: 1.25, ac: 0.4, don: 2, ci: 0.6, koyu: 0.8 }), kozler(c.hx, yuk(c.hx, c.hz), c.hz, c.o.R * 0.8, 14, RENK.ruh, { om: 0.8 }), el(c, RENK.ruh, 0.9)),
  ash_storm: (c) => (yerIz(0, c.hx, c.hz, c.o.R, { renk: RENK.kor, om: 1.2, ac: 0.4, don: 2.4, ci: 0.55, koyu: 0.8 }), kozler(c.hx, yuk(c.hx, c.hz), c.hz, c.o.R * 0.8, 18, RENK.kor, { om: 0.8 }), el(c, RENK.kor, 1)),
  frost_ring: (c) => el(c, RENK.buz, 1.1),
  unbroken(c) {
    sarsinti(c.x, c.z, c.o.R || 4.2, RENK.altin, 1);
    yerIz(0, c.x, c.z, 2.6, { renk: RENK.altin, om: 1.6, ac: 0.25, don: 1.2, ci: 0.5 });
    sutun(c.x, c.z, RENK.altin, 6, 2.2, 0.9, 0.9);
    kozler(c.x, c.y, c.z, 2, 22, RENK.altin, { hiz: 3 });
    isik(c.x, c.y + 1.2, c.z, 11, RENK.altin, 2.6, 0.7);
  },
  blood_rage: (c) => kanli(c, 3.8), blood_oath: (c) => (kanli(c, 4.2), yerIz(0, c.x, c.z, 2.8, { renk: RENK.kan, om: 1.6, ac: 0.25, don: 2, ci: 0.5, koyu: 0.6 }), sutun(c.x, c.z, RENK.kan, 6, 2.2, 0.9, 0.8)),
  execute(c) {
    const x = c.x + c.on[0] * 1.6, z = c.z + c.on[1] * 1.6;
    yay(c.x + c.on[0] * 0.4, c.y + 1.2, c.z + c.on[1] * 0.4, c.yaw, 2.8, RENK.kan, { egim: 52, om: 0.34, guc: 1.3 });
    yay(c.x + c.on[0] * 0.4, c.y + 1.2, c.z + c.on[1] * 0.4, c.yaw, 2.8, RENK.kan, { egim: -52, om: 0.34, ters: true, bekle: 0.09, guc: 1.3 });
    setTimeoutOyun(0.12, () => (yildiz(x, c.y + 1.2, z, 4.4, RENK.kan, 0.24, 1.2), kivilcim(x, c.y + 1.2, z, 24, RENK.kan, 8), isik(x, c.y + 1.1, z, 7, RENK.kan, 2.4, 0.4)));
    duman(x, c.y + 0.8, z, 0.5, 5, 1, { renk: [0.14, 0.05, 0.06], k: 0.6, om: 0.9 });
    izBasla(c.v, RENK.kan);
    izBasla(c.v, RENK.kan, { kemik: "propL" });
  },
  dagger_rain(c) {
    yerIz(3, c.hx, c.hz, c.o.R, { renk: [0.5, 0.42, 1], om: 1.3, ac: 0.3, don: 1.6, ci: 0.6, koyu: 0.7 });
    for (let i = 0, n = kac(20); i < n; i++) { const a = i * 2.4, r = c.o.R * Math.sqrt((i + 0.5) / n) * 0.95; hancer(c.hx + Math.cos(a) * r, c.hz + Math.sin(a) * r, 0.3 + i * 0.024); }
  },
  meteor: (c) => (goktasi(c.hx, c.hz, c.o.Dur || 1, c.o.R), el(c, RENK.kor, 1.3)),
  ember_fury(c) {
    yerIz(0, c.x, c.z, 2.8, { renk: RENK.kor, om: 1.8, ac: 0.25, don: 1.8, ci: 0.5 });
    alevHalkasi(c.x, c.z, 2.6);
    alevler(c.x, c.z, 0.9, 12, 1.8, { om: 1.3 });
    sutun(c.x, c.z, RENK.kor, 6, 2.2, 1, 0.8);
    kozler(c.x, c.y, c.z, 1.6, 30, RENK.kor, { hiz: 3.4, om: 1.5 });
    isik(c.x, c.y + 1.3, c.z, 10, RENK.kor, 2.8, 1);
  },
  ice_shield(c) {
    yerIz(2, c.x, c.z, 2.8, { renk: RENK.buz, om: 1.9, ac: 0.25, don: 0.9, ci: 0.55 });
    AN.buz(c.x, c.z, c.o.R || 5, false);
    buzlar(c.x, c.z, 1.1, 1.5, 12, 1.7, { om: 1.6 });
    kure(c.x, c.y + 1.05, c.z, 3.4, RENK.buz, 0.9, 0.7);
    cicek(S.kar, c.x, c.y + 0.3, c.z, 1.6, 14, [0.7, 0.9, 1], { b: 0.26, hiz: 1.3 });
  },
  piercing_arrow: (c) => (el(c, RENK.av, 0.9), halkaDik(c, RENK.av)), heart_shot: (c) => (el(c, RENK.kan, 1.2), halkaDik(c, RENK.kan), yerIz(5, c.hx, c.hz, 1.1, { renk: RENK.kan, om: 0.5, ac: 0.3, guc: 0.9, ci: 0.6 })),
  leap_shot: (c) => (tozHalkasi(c.x, c.z, 2, 12, 1), halka(c.x, c.z, 3.4, RENK.av, 0.4, { p: 0.7 }), kivilcim(c.x, c.y + 0.4, c.z, 10, RENK.av, 5)),
  arrow_rain: (c) => (yerIz(0, c.hx, c.hz, c.o.R, { renk: [1, 0.76, 0.3], om: 1.2, ac: 0.3, don: 1.4, ci: 0.6, koyu: 0.7 }), el(c, RENK.altin, 0.9)),
  hunter_trap: (c) => yerIz(3, c.hx, c.hz, c.o.R, { renk: [0.7, 0.85, 1], om: (c.o.Dur || 0.6) + 0.4, ac: 0.3, don: 1.4, ci: 0.6, koyu: 0.8 }),
  ember_claw(c) {
    for (let i = -1; i < 2; i++) yay(c.x + c.on[0] * 0.5, c.y + 1.1 + i * 0.26, c.z + c.on[1] * 0.5, c.yaw + i * 6, 2.5, RENK.kor, { egim: 30, om: 0.32, bekle: (i + 1) * 0.03, ic: 0.7, guc: 1.2 });
    const x = c.x + c.on[0] * 1.8, z = c.z + c.on[1] * 1.8;
    patlama(x, c.y + 1, z, 0.8, { om: 0.55, k: 0.4 });
    kivilcim(x, c.y + 1.1, z, 16, RENK.kor, 7);
    isik(x, c.y + 1, z, 6, RENK.kor, 2, 0.35);
    izBasla(c.v, RENK.kor);
  },
  flame_wave: (c) => (IMP.flame_wave(c.x, c.z, c.o.R), halka(c.x, c.z, c.o.R, RENK.kor, 0.5), isik(c.x, c.y + 1, c.z, 9, RENK.kor, 2.6, 0.6), tozHalkasi(c.x, c.z, c.o.R * 0.8, 8, 1, [0.2, 0.18, 0.17], 0.4)),
  hell_circle: (c) => (yerIz(0, c.hx, c.hz, c.o.R, { renk: [1, 0.26, 0.06], om: (c.o.Dur || 0.7) + 0.6, ac: 0.35, don: 2.4, ci: 0.65, koyu: 1 }), kozler(c.hx, yuk(c.hx, c.hz), c.hz, c.o.R * 0.9, 18, RENK.kor, { om: 0.9 }), el(c, RENK.kor, 1)),
  hell_gate: (c) => (yerIz(0, c.hx, c.hz, c.o.R, { renk: [1, 0.2, 0.05], om: (c.o.Dur || 0.7) + 0.9, ac: 0.4, don: 1.8, ci: 0.7, koyu: 1 }), yanik(c.hx, c.hz, c.o.R * 0.8, (c.o.Dur || 0.7) + 0.6), kozler(c.hx, yuk(c.hx, c.hz), c.hz, c.o.R, 28, RENK.kor, { om: 1, hiz: 2.4 }), el(c, RENK.kor, 1.2)),
};
const kanli = (c, r) => {
  for (let i = 0; i < 4; i++) yay(c.x, c.y + 0.7 + i * 0.22, c.z, c.yaw + i * 95, r - i * 0.25, RENK.kan, { acik: 5, om: 0.44, egim: [10, -16, 22, -8][i], bekle: i * 0.06, ic: 0.55, guc: 1.2 });
  kure(c.x, c.y + 1, c.z, r * 0.8, RENK.kan, 0.4, 0.6);
  halka(c.x, c.z, r, RENK.kan, 0.45);
  kivilcim(c.x, c.y + 1, c.z, 26, RENK.kan, 7);
  duman(c.x, c.y + 0.4, c.z, 1.4, 6, 1.3, { renk: [0.2, 0.04, 0.05], k: 0.5, om: 1 });
  isik(c.x, c.y + 1, c.z, r * 2.4, RENK.kan, 2.2, 0.5);
  izBasla(c.v, RENK.kan, { om: 0.7 });
};
/* Büyüyü yollayan el parlar */
const el = (c, renk, b) => {
  const h = c.v && !U.$dead(c.v) ? c.v.gameObject.$o.getObjectByName("propR")?.matrixWorld.elements : null, x = h ? h[12] : c.x + c.on[0] * 0.6, y = h ? h[13] + 0.1 : c.y + 1.3, z = h ? h[14] : c.z + c.on[1] * 0.6;
  kure(x, y, z, b * 1.15, renk, 0.32, 0.8);
  yildiz(x, y, z, b * 1.5, renk, 0.18, 0.7);
  kivilcim(x, y, z, 8, renk, 2.6, { g: 2 });
  isik(x, y, z, 5 * b, renk, 1.6, 0.35);
};
/* Okun çıkışında yayın önünde açılan halka */
const halkaDik = (c, renk) => { const x = c.x + c.on[0] * 1.3, z = c.z + c.on[1] * 1.3; for (let i = 0; i < 2; i++) zerre(S.ince, x + c.on[0] * i * 0.7, c.y + 1.3, z + c.on[1] * i * 0.7, { ...renkli(renk, 1), mod: 3, ax: c.on[0], ay: 0.001, az: c.on[1], om: 0.34, b0: 0.3, b1: 2 - i * 0.5, ci: 0.15, us: 2.2, bekle: i * 0.05 }); };

yontem(E.WorldRenderer, "Skill", function (eski, o, v, uzak) {
  const yp = YET[o.S], fx = this.fx;
  if (!yp) return eski(o, v, uzak);
  fx.$sus = true; // sesi, sarsıntıyı ve okları eskisi yapar
  try {
    eski(o, v, uzak);
  } finally {
    fx.$sus = false;
  }
  zemin = this.session.Data.Zone;
  const dv = v && !U.$dead(v) ? v : null, p = dv?.transform.position, a = dv ? (dv.transform.eulerAngles.y * Math.PI) / 180 : 0, x = p ? -p.x : -o.X, z = p ? p.z : o.Z;
  yp({ x, y: p?.y ?? yuk(x, z), z, yaw: (a * 180) / Math.PI, on: [-Math.sin(a), Math.cos(a)], v: dv, o, ox: -o.X, oz: o.Z, hx: -o.X2, hz: o.Z2 });
});

/* ---------- Vuruş, savurma, isabet ---------- */
const HAYVAN = { wolf: 1, boar: 0.8, spider: 1, dragon: 2.6, guardian: 2, cat: 0.8 };
const IZRENK = { yalaz: RENK.kor, ninja: [0.72, 0.62, 1], shaman: RENK.ruh, mage: [1, 0.55, 0.25] };
const bilgi = (w, id) => w.Views.a.find((q) => q.Snap.Id === id);
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  const fx = this.fx;
  zemin = this.session.Data.Zone;
  if (o.T === "swg") {
    fx.$sus = true;
    try {
      eski(o);
    } finally {
      fx.$sus = false;
    }
    const g = bilgi(this, o.Src), v = this.Find(o.Src);
    if (!g || !v || U.$dead(v) || v.$binekte) return;
    const ad = v.name.replace(/_k$/, "");
    if (ad === "archer" || ad === "scout" || HAYVAN[ad]) return;
    const art = g.Snap.Flags & 4096 ? 1.15 : 0.85, r = IZRENK[ad] ?? [1, 0.86, 0.66];
    izBasla(v, r, { guc: ad === "mage" || ad === "shaman" ? 0.5 : art });
    if (ad === "ninja") izBasla(v, r, { guc: art, kemik: "propL" });
    return;
  }
  if (o.T === "dmg") {
    fx.$sus = true;
    try {
      eski(o);
    } finally {
      fx.$sus = false;
    }
    if (o.Flag & 2) return; // zehir, yanma: sayısı yeter
    const a = this.Find(o.Dst), s = bilgi(this, o.Src), kr = !!(o.Flag & 1), ben = o.Dst === this.session.Latest.SelfId, c = a && !U.$dead(a) ? a.Chest : null;
    const x = c ? -c.x : -o.X, y = c ? c.y : yuk(-o.X, o.Z) + 1.2, z = c ? c.z : o.Z, sv = s && this.Find(o.Src), mdl = sv?.name ?? "", cam = R.camera ?? R.kamera?.();
    const kx = cam ? cam.position.x - x : 0, kz = cam ? cam.position.z - z : 1, kl = Math.hypot(kx, kz) || 1, bx = x + (kx / kl) * 0.45, bz = z + (kz / kl) * 0.45; // gövdenin kameraya bakan yüzü
    const renk = ben ? [1, 0.3, 0.16] : kr ? [1, 0.6, 0.2] : [1, 0.8, 0.5];
    if (HAYVAN[mdl]) for (let i = -1; i < 2; i++) zerre(S.kesik, bx, y + i * 0.17, bz, { ...renkli([1, 0.42, 0.3], 1), mod: 0, b0: 0.2, b1: 0.05, en: 7.5 * Math.min(1.6, HAYVAN[mdl]), a: -0.7 + ara(-0.1, 0.1), om: 0.24, gi: 0.01, ci: 0.2, bekle: (i + 1) * 0.02, one: 2 });
    else if (Math.random() < 0.75 || kr) zerre(S.kesik, bx, y, bz, { ...renkli(renk, kr ? 1.3 : 0.9), mod: 0, b0: kr ? 0.42 : 0.26, b1: 0.04, en: kr ? 8 : 7, a: ara(-1, 1), om: kr ? 0.26 : 0.18, gi: 0.01, ci: 0.15, one: 2 });
    yildiz(bx, y, bz, kr ? 2.6 : 1.3, renk, kr ? 0.2 : 0.13, kr ? 1.1 : 0.75);
    kivilcim(bx, y, bz, kr ? 16 : 7, renk, kr ? 7 : 4.6, { om: 0.4 });
    if (kr) halkaBak(bx, y, bz, renk), isik(bx, y, bz, 5, renk, 1.4, 0.22);
    return;
  }
  if (o.T === "heal") {
    fx.$sus = true;
    try {
      eski(o);
    } finally {
      fx.$sus = false;
    }
    const a = this.Find(o.Dst);
    if (a && !U.$dead(a) && o.N > 0) { const p = a.transform.position; cicek(S.yaprak, -p.x, p.y + 0.2, p.z, 0.6, 5, [0.5, 1, 0.42], { b: 0.15, hiz: 1.9, om: 1 }); kozler(-p.x, p.y + 0.2, p.z, 0.5, 10, [0.55, 1, 0.6], { hiz: 2.2, om: 0.9 }); parla(-p.x, p.y + 1, p.z, 1.9, RENK.ruh, 0.35, 0.45); }
    return;
  }
  if (o.T === "abs") {
    const a = this.Find(o.Dst);
    if (a && !U.$dead(a)) kure(-a.Chest.x, a.Chest.y - 0.2, a.Chest.z, 2.5, RENK.buz, 0.3, 0.7);
  }
  if (o.T === "die") {
    const a = this.Find(o.Dst);
    if (a && !U.$dead(a)) { const p = a.transform.position; duman(-p.x, p.y + 0.3, p.z, 0.4, 5, 1, { renk: TOZ, k: 0.4, om: 1.1 }); kozler(-p.x, p.y + 0.3, p.z, 0.5, 9, [0.75, 0.85, 1], { hiz: 1.5, om: 1.3, b: 0.06, p: 0.9 }); }
  }
  if (o.T === "smn") {
    const x = -o.X, z = o.Z;
    yerIz(1, x, z, 2, { renk: RENK.ruh, om: 1.6, ac: 0.3, don: 1.6 });
    simsek(x, yuk(x, z), z, 6, [0.4, 1, 0.85], 0.28);
  }
  if (o.T === "imp") fx.$imp = o.S;
  try {
    eski(o);
  } finally {
    fx.$imp = null;
  }
  if (o.T === "imp" && o.S === "life_drain" && false) return;
});
const halkaBak = (x, y, z, renk) => zerre(S.ince, x, y, z, { ...renkli(renk, 0.9), om: 0.26, b0: 0.4, b1: 2.4, ci: 0.1, us: 2.4, one: 1 });
/* Can Emme: çekilen can geri akar */
const emCan = (x, y, z, v) => {
  for (let i = kac(9); i--; ) atis({ x: x + ara(-0.3, 0.3), y: y + ara(-0.3, 0.4), z: z + ara(-0.3, 0.3), son: [x, y, z], hedef: v, bekle: i * 0.045, om: 0.42, sessiz: true, yay: ara(0.1, 0.7), e: CAN });
};
const CAN = { bas: (q) => (q.h = [zerre(S.kor, 0, 0, 0, { ...renkli(RENK.kan, 1.4), om: 9, b0: 0.24, b1: 0.24, gi: 0, ci: 1 })]), iz: (q, x, y, z) => zerre(S.kor, x, y, z, { ...renkli(RENK.kan, 0.9), om: 0.3, b0: 0.16, b1: 0.02, gi: 0.01, ci: 0.2 }), son() {} };
MERMI.life_drain = { ...MERMI.life_drain, son: ((s) => (x, y, z, q) => (s(x, y, z), q.sahip && emCan(x, y, z, q.sahip)))(MERMI.life_drain.son) };
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  const n = atislar.length;
  eski(o);
  if (o.T === "prj" && o.S === "life_drain" && atislar.length > n) atislar[atislar.length - 1].sahip = this.Find(o.Src);
});

/* ---------- Okların ışıklı izi ---------- */
const okIzi = (fx, dt) => {
  for (const a of fx.shots.a) {
    if (!a.Ok || a.Delay > 0 || U.$dead(a.Model)) continue;
    const p = a.Model.transform.position, e = (a.$e ??= p.$c?.() ?? { x: p.x, y: p.y, z: p.z }), dx = -(p.x - e.x), dy = p.y - e.y, dz = p.z - e.z, L = Math.hypot(dx, dy, dz);
    if (L > 0.02) zerre(S.kesik, -p.x - dx * 0.5, p.y - dy * 0.5, p.z - dz * 0.5, { ...renkli(d3(a.Color), a.Ok > 1 ? 1 : 0.55), mod: 1, ax: dx / L, ay: dy / L, az: dz / L, b0: a.Ok > 1 ? 0.3 : 0.13, b1: 0.02, en: (L * 1.7) / (a.Ok > 1 ? 0.3 : 0.13), om: a.Ok > 1 ? 0.3 : 0.2, gi: 0.01, ci: 0.1 });
    a.$e = { x: p.x, y: p.y, z: p.z };
  }
  void dt;
};

/* ---------- Her kare ---------- */
let kuruldu = false, isinma = 0;
/* Gölgelendiriciler ilk vuruşta değil, oyuna girerken derlensin: her çizimden bir boş örnek iki kare gösterilir */
const isit = () => {
  zMesh.visible = yMesh.visible = iMesh.visible = true;
  veri.fill(0, 0, ADIM);
  zMesh.geometry.instanceCount = yMesh.count = 1;
  yMesh.setMatrixAt(0, M4.makeScale(0, 0, 0));
  yMesh.instanceMatrix.needsUpdate = zTampon.needsUpdate = true;
  iMesh.geometry.setDrawRange(0, 6);
  for (const m of Object.values(kMesh)) (m.visible = true), (m.count = 1), m.setMatrixAt(0, M4), (m.instanceMatrix.needsUpdate = true);
  if (!yerler.length) yerIz(5, 0, 0, 0.001, { om: 0.05, guc: 0 });
};
const guncelle = (fx, dt) => {
  if (!kuruldu) (kuruldu = true), (isinma = 2), zerreKur(), yayKur(), izKur(), katiKur();
  zemin = fx.zone ?? zemin;
  kalite = Math.max(0, Math.min(2, E.GameSettings.Quality));
  sinir = [280, 600, COK][kalite];
  for (let i = bekleyen.length - 1; i >= 0; i--) if ((bekleyen[i].s -= dt) <= 0) bekleyen.splice(i, 1)[0].f();
  atisTik(dt);
  okIzi(fx, dt);
  zerreTik(dt);
  yayTik(dt);
  katiTik(dt);
  yerTik(dt);
  isikTik(dt);
  zerreCiz();
  if (isinma > 0 && zMesh.geometry.instanceCount === 0) isinma--, isit();
};
yontem(E.Effects, "Tick", function (eski, dt) {
  eski(dt);
  guncelle(this, dt);
});
R.hooks.push((dt) => kuruldu && (izTik(dt), haleTik(dt)));
R.hooks.push(() => {
  const h = R.hemi, s = R.sun, f = 1 / Math.PI;
  uIsik.value.set(h.color.r * h.intensity * 0.75 + s.color.r * s.intensity * 0.55, h.color.g * h.intensity * 0.75 + s.color.g * s.intensity * 0.55, h.color.b * h.intensity * 0.75 + s.color.b * s.intensity * 0.55).multiplyScalar(f);
});
yontem(E.Effects, "Clear", function (eski) {
  eski();
  for (const l of [atislar, yaylar, izler, isiklar, bekleyen, kati.buz, kati.tas, kati.hancer]) l.length = 0;
  while (canli.length) havuz.push(canli.pop());
  for (const q of yerler) q.canli = q.o.visible = false;
  for (const m of [zMesh, yMesh, iMesh, ...Object.values(kMesh)]) if (m) m.visible = false;
});
window.eldoria.efekt = { izAyar, izVur, haleTak, S, RENK, zerre, yay, patlama, alevler, duman, halka, buzlar, kayalar, sutun, simsek, kure, yerIz, isik, kivilcim, kozler, sayi: () => canli.length };
void sar;
void V;
