// Hareketler: duruş, koşu, yürüyüş, sınıfa özel kombo vuruşlar ve yetenek hareketleri.
// Hazır klip yoktur; her hareket birkaç anahtar duruştan yazılır, kol ve bacaklar ters kinematikle çözülür.
// Bütün insan gövdeleri aynı iskeleti kullandığından klipler silah türü başına bir kez kurulur.
const { U, E, R, assets } = window.eldoria;
import { yontem, sar } from "./yenilikler.js";
const T = R.THREE;
const DER = Math.PI / 180;
const v3 = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z);
const sin = Math.sin, cos = Math.cos, TAU = Math.PI * 2;
const kis = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const yum = (a, b, x) => ((x = kis((x - a) / (b - a))), x * x * (3 - 2 * x));

/* ---------- Anahtarlar arası yumuşak geçiş (taşmayan kübik) ---------- */
const kanal = (rows, n, sure, dongu) => {
  let r = rows.slice().sort((a, b) => a[0] - b[0]);
  if (dongu) {
    const ek = [];
    for (const k of [-1, 1]) for (const q of r) ek.push([q[0] + k * sure, ...q.slice(1)]);
    r = r.concat(ek).sort((a, b) => a[0] - b[0]).filter((q, i, l) => !i || q[0] - l[i - 1][0] > 1e-6);
  }
  const m = r.length, X = r.map((q) => q[0]), Y = r.map((q) => { const s = q.slice(1, n + 1); while (s.length < n) s.push(0); return s; });
  const D = Y.map(() => new Array(n).fill(0));
  for (let c = 0; c < n; c++) {
    const h = [], e = [];
    for (let i = 0; i < m - 1; i++) (h[i] = X[i + 1] - X[i]), (e[i] = (Y[i + 1][c] - Y[i][c]) / h[i]);
    for (let i = 1; i < m - 1; i++)
      if (e[i - 1] * e[i] > 0) {
        const a = 2 * h[i] + h[i - 1], b = h[i] + 2 * h[i - 1];
        D[i][c] = (a + b) / (a / e[i - 1] + b / e[i]);
      }
  }
  return (t) => {
    if (t <= X[0]) return Y[0].slice();
    if (t >= X[m - 1]) return Y[m - 1].slice();
    let i = 0;
    while (X[i + 1] < t) i++;
    const h = X[i + 1] - X[i], u = (t - X[i]) / h, a = u * u * (3 - 2 * u), b = u * (1 - u) * (1 - u) * h, c = u * u * (1 - u) * h;
    return Y[i].map((y, k) => y * (1 - a) + Y[i + 1][k] * a + D[i][k] * b - D[i + 1][k] * c);
  };
};

/* ---------- İskelet ---------- */
const EKLEM = ["hips", "spine", "chest", "head", "armL", "foreL", "handL", "propL", "armR", "foreR", "handR", "propR", "thighL", "shinL", "footL", "thighR", "shinR", "footR"];
const iskeletler = new Map();
const iskeletAl = (model) => {
  const sahne = assets.models[model]?.scene;
  if (!sahne) return null;
  const o = {};
  for (const ad of EKLEM) if (!(o[ad] = sahne.getObjectByName(ad))) return null;
  const anahtar = o.hips.position.y.toFixed(2);
  if (iskeletler.has(anahtar)) return iskeletler.get(anahtar);
  sahne.updateMatrixWorld(true);
  const S = { p: {}, q: {}, w: {}, wp: {}, olcek: o.hips.position.y / 0.95 };
  for (const ad of EKLEM) (S.p[ad] = o[ad].position.clone()), (S.q[ad] = o[ad].quaternion.clone()), (S.w[ad] = o[ad].getWorldQuaternion(new T.Quaternion())), (S.wp[ad] = o[ad].getWorldPosition(v3()));
  S.kol = [S.p.foreL.length(), S.p.handL.length()];
  S.bacak = [S.p.shinL.length(), S.p.footL.length()];
  S.el = {};
  for (const y of ["L", "R"]) {
    const r = S.w["hand" + y].clone().invert().multiply(S.w["prop" + y]); // elden silaha dönüş
    const a = v3(0, 1, 0).applyQuaternion(r.clone().invert()); // parmakların yönü, silah ekseninde
    S.el[y] = { r, ri: r.clone().invert(), beta: Math.atan2(-a.x, -a.z) };
  }
  iskeletler.set(anahtar, S);
  return S;
};
const taban = (x, y, z) => new T.Quaternion().setFromRotationMatrix(new T.Matrix4().makeBasis(x, y, z));
const euler = ([p = 0, y = 0, r = 0], k = 1) => new T.Quaternion().setFromEuler(new T.Euler(p * DER * k, y * DER * k, r * DER * k, "YXZ"));
const ASA = new T.Quaternion().setFromAxisAngle(v3(1, 0, 0), -Math.PI / 2); // asanın boyu yerel z ekseninde

/** Tek duruşu çözer: p kök uzayında (sol +x, yukarı +y, ön +z) hedefler. */
const coz = (S, p, once) => {
  const L = {}, W = {}, P = {}, o = S.olcek;
  const koy = (ad, ana, q) => ((W[ad] = q), (L[ad] = (ana ? W[ana].clone().invert().multiply(q) : q.clone()).normalize()));
  const yer = (ad, ana) => (P[ad] = S.p[ad].clone().applyQuaternion(W[ana]).add(P[ana]));
  P.hips = S.p.hips.clone().add(v3(p.k[0] * o, p.k[1] * o, p.k[2] * o));
  koy("hips", null, euler(p.kd));
  // Bacaklar uzanamıyorsa kalça alçalır
  const ayak = {};
  for (const y of ["L", "R"]) {
    const [x, z, yaw, lift, pit] = p["a" + y], q = new T.Quaternion().setFromAxisAngle(v3(0, 1, 0), yaw * DER), f = pit * DER, on = 0.13 * o;
    const d = v3(0, (0.09 + lift) * o + (pit > 0 ? sin(f) * on : 0), pit > 0 ? on - cos(f) * on : 0);
    ayak[y] = { q: q.clone().multiply(new T.Quaternion().setFromAxisAngle(v3(1, 0, 0), f)), p: v3(d.x, 0, d.z).applyQuaternion(q).add(v3(x * o, d.y, z * o)), yaw };
  }
  const boy = (S.bacak[0] + S.bacak[1]) * 0.997;
  for (let i = 0; i < 4; i++)
    for (const y of ["L", "R"]) {
      const h = yer("thigh" + y, "hips"), d = ayak[y].p, yx = Math.hypot(h.x - d.x, h.z - d.z), u = h.distanceTo(d);
      if (u > boy) P.hips.y -= yx < boy ? h.y - d.y - Math.sqrt(boy * boy - yx * yx) : u - boy;
    }
  for (const y of ["L", "R"]) {
    const h = yer("thigh" + y, "hips"), [a, b] = S.bacak, hd = ayak[y].p.clone(), d = hd.clone().sub(h), u = kis(d.length(), Math.abs(a - b) + 0.02, boy);
    d.normalize();
    const yw = (ayak[y].yaw * 0.6 + p.kd[1] * 0.4 + (y === "L" ? 5 : -5) + (p["d" + y] ?? 0)) * DER, dz = v3(sin(yw), 0.12, cos(yw)), n = dz.addScaledVector(d, -dz.dot(d)).normalize();
    const x = (a * a - b * b + u * u) / (2 * u), yk = Math.sqrt(Math.max(0, a * a - x * x));
    const diz = h.clone().addScaledVector(d, x).addScaledVector(n, yk), bil = h.clone().addScaledVector(d, u);
    const X = n.clone().cross(d).normalize(), Y1 = diz.clone().sub(h).normalize(), Y2 = bil.clone().sub(diz).normalize();
    koy("thigh" + y, "hips", taban(X, Y1, X.clone().cross(Y1)));
    koy("shin" + y, "thigh" + y, taban(X, Y2, X.clone().cross(Y2)));
    koy("foot" + y, "shin" + y, ayak[y].q.clone().multiply(S.w["foot" + y]));
  }
  // Gövde ve baş
  yer("spine", "hips");
  koy("spine", "hips", W.hips.clone().multiply(euler(p.g, 0.45)));
  yer("chest", "spine");
  koy("chest", "spine", W.spine.clone().multiply(euler(p.g, 0.55)));
  yer("head", "chest");
  const bas = euler(p.b), gg = W.chest.clone(), ac = 2 * Math.acos(kis(Math.abs(gg.dot(bas)), 0, 1)) / DER;
  koy("head", "chest", gg.slerp(bas, ac > 78 ? (0.86 * 78) / ac : 0.86));
  // Kollar
  for (const y of ["L", "R"]) {
    const s = y === "L" ? 1 : -1, e = S.el[y], [a, b] = S.kol, h = yer("arm" + y, "chest"), t = p[y];
    const ham = v3(t.p[0] * o, t.p[1] * o, t.p[2] * o);
    const yuk = kis((t.p[1] - 1.42) / 0.36), dk = p["D" + y] ? v3(...p["D" + y]) : v3(s * (0.6 + yuk * 0.3), -0.8 + yuk * 0.75, -0.35 + yuk * 0.45 - (s * t.p[0] < 0 ? 0.25 : 0)).applyQuaternion(W.chest);
    let Pr = null, H = null, bil = ham.clone(), F = null, ust = null;
    for (let i = 0; i < 3; i++) {
      const d = bil.clone().sub(h), u = kis(d.length(), 0.1, (a + b) * 0.997);
      d.normalize();
      const n = dk.clone().addScaledVector(d, -dk.dot(d)).normalize(), x = (a * a - b * b + u * u) / (2 * u), yk = Math.sqrt(Math.max(0, a * a - x * x));
      const dir = h.clone().addScaledVector(d, x).addScaledVector(n, yk), wr = h.clone().addScaledVector(d, u), X = d.clone().cross(n).normalize();
      const Y1 = dir.clone().sub(h).normalize(), Y2 = wr.clone().sub(dir).normalize();
      ust = taban(X, Y1, X.clone().cross(Y1));
      F = taban(X, Y2, X.clone().cross(Y2));
      const H0 = F.clone().multiply(S.q["hand" + y]);
      if (t.w) {
        // Elin doğal tutuşu: silah avuçtan geçer, parmaklar ön kolun yönünde kalır
        const w = v3(...t.w).normalize();
        let ez;
        if (t.e) ez = v3(...t.e).addScaledVector(w, -v3(...t.e).dot(w)).normalize();
        else {
          const uu = Y2.clone().addScaledVector(w, -Y2.dot(w));
          if (uu.lengthSq() < 1e-4) uu.copy(once?.[y]?.uu ?? v3(0, -1, 0));
          uu.normalize();
          const vv = w.clone().cross(uu);
          ez = uu.clone().multiplyScalar(-cos(e.beta)).addScaledVector(vv, sin(e.beta));
          if (t.kes) {
            const k = v3(...t.kes).addScaledVector(w, -v3(...t.kes).dot(w));
            if (k.lengthSq() > 1e-3) {
              k.normalize();
              if (k.dot(ez) < 0) k.negate();
              ez.lerp(k, t.kg).normalize();
            }
          }
          (p.$uu ??= {})[y] = uu;
        }
        const Pv = taban(w.clone().cross(ez).normalize(), w, ez);
        const Hd = Pv.clone().multiply(e.ri);
        // Bilek sınırı: dönme ±85°, bükülme 55°; kalanı silah avuçta kayar
        const q = H0.clone().invert().multiply(Hd);
        if (q.w < 0) q.set(-q.x, -q.y, -q.z, -q.w);
        const tw = new T.Quaternion(0, q.y, 0, q.w).normalize(), sw = q.clone().multiply(tw.clone().invert());
        let ta = 2 * Math.atan2(tw.y, tw.w);
        if (ta > Math.PI) ta -= TAU;
        if (ta < -Math.PI) ta += TAU;
        ta = kis(ta, -1.48, 1.48);
        const sa = 2 * Math.acos(kis(Math.abs(sw.w), 0, 1));
        if (sa > 0.96) sw.slerp(new T.Quaternion(), 1 - 0.96 / sa);
        F.multiply(new T.Quaternion().setFromAxisAngle(v3(0, 1, 0), ta * 0.5));
        H = H0.clone().multiply(sw).multiply(new T.Quaternion().setFromAxisAngle(v3(0, 1, 0), ta)).normalize();
        Pr = t.asa ? Pv.clone().multiply(ASA) : Pv;
      } else {
        H = t.elq ? H0.clone().multiply(euler(t.elq)) : H0;
        Pr = H.clone().multiply(e.r);
      }
      if (i < 2) bil = ham.clone().sub(S.p["prop" + y].clone().applyQuaternion(H));
      P["hand" + y] = wr;
    }
    koy("arm" + y, "chest", ust);
    koy("fore" + y, "arm" + y, F);
    koy("hand" + y, "fore" + y, H);
    koy("prop" + y, "hand" + y, Pr);
    P["prop" + y] = S.p["prop" + y].clone().applyQuaternion(H).add(P["hand" + y]);
  }
  return { L, W, P };
};

/* ---------- Klip kurucu ---------- */
const KARE = 40;
/** tur: silah türü, D: hareket tanımı, B: başlangıç ve bitiş duruşu */
const klip = (S, ad, tur, D, B) => {
  const sure = D.s, dongu = !!D.dongu, fps = D.fps ?? KARE, N = Math.max(2, Math.round(sure * fps) + 1);
  const uc = (rows, b) => {
    if (dongu || !b) return rows;
    const r = rows.slice();
    if (r[0][0] > 1e-4) r.unshift([0, ...b]);
    if (r[r.length - 1][0] < sure - 1e-4 && !D.kal) r.push([sure, ...b]);
    return r;
  };
  const al = (k, n, b) => kanal(D[k] ? uc(D[k], b) : [[0, ...b]], n, sure, dongu);
  const c = { k: al("k", 3, B.k), kd: al("kd", 3, B.kd), g: al("g", 3, B.g), b: al("b", 3, B.b), aR: al("aR", 5, B.aR), aL: al("aL", 5, B.aL), R: al("R", 6, B.R), L: al("L", 9, B.L) };
  const don = D.don ? kanal(D.don, 1, sure, false) : null, iki = D.iki || B.iki ? kanal(D.iki ?? [[0, ...B.iki]], 2, sure, dongu) : null, kay = D.kay || B.kay ? kanal(D.kay ?? [[0, B.kay]], 1, sure, dongu) : null;
  const cek = D.cek ? kanal(D.cek, 2, sure, false) : null, DR = D.DR ? kanal(D.DR, 3, sure, dongu) : null, DL = D.DL ? kanal(D.DL, 3, sure, dongu) : null;
  const F = [];
  const yarali = (r, k) => (Math.hypot(r[k], r[k + 1], r[k + 2]) > 1e-3 ? [r[k], r[k + 1], r[k + 2]] : null);
  for (let i = 0; i < N; i++) {
    const t = (i / (N - 1)) * sure, p = {};
    for (const k of ["k", "kd", "g", "b", "aR", "aL"]) p[k] = c[k](t);
    if (D.ek) D.ek(p, t);
    const r = c.R(t), l = c.L(t), sr = v3(r[0], r[1], r[2]), w = yarali(r, 3);
    p.R = { p: [r[0], r[1], r[2]], w: tur.R ? w : null, asa: tur.R === "asa" };
    p.L = { p: [l[0], l[1], l[2]] };
    if (tur.L === "kilic") p.L.w = yarali(l, 3);
    else if (tur.L === "kalkan") {
      const n = v3(l[3], l[4], l[5]).normalize(), z = v3(l[6], l[7] || 1, l[8]);
      z.addScaledVector(n, -z.dot(n)).normalize();
      p.L.w = z.clone().cross(n.clone().negate()).toArray();
      p.L.e = z.toArray();
    } else if (tur.L === "yay") {
      const n = v3(l[6], l[7], l[8]);
      if (n.lengthSq() < 0.05) n.set(0.12, -0.95, 0.25);
      n.normalize();
      p.L.w = v3(l[3], l[4], l[5]).addScaledVector(n, -v3(l[3], l[4], l[5]).dot(n)).toArray();
      p.L.e = n.negate().toArray();
    }
    if (iki && w) {
      const [d, a] = iki(t);
      if (a > 0.001) {
        const y = v3(...w).normalize(), h = sr.clone().addScaledVector(y, d);
        p.L.p = v3(...p.L.p).lerp(h, a).toArray();
        if (a > 0.5) (p.L.w = y.toArray()), (p.L.asa = false);
      }
    }
    if (DR) p.DR = DR(t);
    if (DL) p.DL = DL(t);
    p.t = t;
    F.push(p);
  }
  // Kesen silahın ağzı savrulma yönüne döner
  for (const y of ["R", "L"]) {
    if (tur[y] !== "kilic") continue;
    const uc = F.map((p) => (p[y].w ? v3(...p[y].p).addScaledVector(v3(...p[y].w).normalize(), 0.9) : null));
    const ac = F.map((p) => (don ? don(p.t)[0] * DER : 0));
    const hiz = F.map((p, i) => {
      if (!p[y].w) return v3();
      const a = Math.max(0, i - 1), b = Math.min(N - 1, i + 1), dt = F[b].t - F[a].t, h = uc[b].clone().sub(uc[a]).divideScalar(dt), g = (ac[b] - ac[a]) / dt;
      return h.add(v3(g * uc[i].z, 0, -g * uc[i].x));
    });
    F.forEach((p, i) => {
      if (!p[y].w) return;
      const top = v3();
      for (let j = -2; j <= 2; j++) {
        const h = hiz[kis(i + j, 0, N - 1)].clone();
        if (h.dot(top) < 0) h.negate();
        top.addScaledVector(h, [0.5, 0.8, 1, 0.8, 0.5][j + 2] / 3.6);
      }
      p[y].kes = top.toArray();
      p[y].kg = yum(2.5, 8, top.length());
    });
  }
  const zaman = new Float32Array(N), iz = {}, kp = new Float32Array(N * 3), kir = cek ? new Float32Array(N * 3) : null, okl = cek ? new Float32Array(N * 3) : null, pr = kay ? new Float32Array(N * 3) : null;
  for (const a of EKLEM) iz[a] = new Float32Array(N * 4);
  let once = null, birak = null;
  F.forEach((p, i) => {
    zaman[i] = p.t;
    let r = coz(S, p, once);
    if (cek) {
      // Yay: ok kirişteyken sağ el gez yerini tutar, bırakınca geride kalır
      const [c1, tut] = cek(p.t), gez = v3(0, 0, 0.186 + 0.46 * c1), d = gez.clone().applyQuaternion(r.W.propL).add(r.P.propL).divideScalar(S.olcek);
      if (tut > 0.5) (birak = { t: p.t, f: d.clone().sub(v3(...p.R.p)) }), (p.R.p = d.toArray()), (r = coz(S, p, once));
      else if (birak && p.t - birak.t < 0.35) (p.R.p = v3(...p.R.p).addScaledVector(birak.f, 1 - yum(0, 0.35, p.t - birak.t)).toArray()), (r = coz(S, p, once));
      kir.set([0, 0, 0.186 + 0.46 * c1], i * 3);
      okl.set(tut > 0.5 ? [1, 1, 1] : [0, 0, 0], i * 3);
    }
    once = { L: { uu: p.$uu?.L }, R: { uu: p.$uu?.R } };
    if (don) {
      const q = new T.Quaternion().setFromAxisAngle(v3(0, 1, 0), don(p.t)[0] * DER);
      r.L.hips.premultiply(q);
      r.P.hips.applyQuaternion(q);
    }
    r.P.hips.toArray(kp, i * 3);
    if (pr) {
      const m = kay(p.t)[0], y = v3(...(p.R.w ?? [0, 1, 0])).normalize().applyQuaternion(r.W.handR.clone().invert());
      S.p.propR.clone().addScaledVector(y, m).toArray(pr, i * 3);
    }
    for (const a of EKLEM) {
      const q = r.L[a], d = iz[a], j = i * 4;
      if (i && d[j - 4] * q.x + d[j - 3] * q.y + d[j - 2] * q.z + d[j - 1] * q.w < 0) q.set(-q.x, -q.y, -q.z, -q.w);
      q.toArray(d, j);
    }
  });
  const tr = [new T.VectorKeyframeTrack("hips.position", zaman, kp)];
  for (const a of EKLEM) tr.push(new T.QuaternionKeyframeTrack(a + ".quaternion", zaman, iz[a]));
  if (cek) tr.push(new T.VectorKeyframeTrack("kiris.position", zaman, kir), new T.VectorKeyframeTrack("ok.scale", zaman, okl));
  else if (tur.L === "yay") tr.push(new T.VectorKeyframeTrack("kiris.position", [0], [0, 0, 0.186]), new T.VectorKeyframeTrack("ok.scale", [0], [0, 0, 0]));
  if (pr) tr.push(new T.VectorKeyframeTrack("propR.position", zaman, pr));
  const k = new T.AnimationClip(ad, sure, tr);
  return { name: ad, length: sure, $clip: k, D };
};

/* ---------- Duruşlar ----------
   k: kalça kayması, kd: kalça dönüşü [eğim, yön, yatış], g: gövde, b: baş (dünyaya göre),
   R/L: kabza yeri + silah yönü (kalkanda dış yüz), aR/aL: ayak [x, z, yön, yükseklik, topuk] */
const DURUS = {
  kalkan: {
    tur: { R: "kilic", L: "kalkan" },
    nobet: { k: [-0.01, -0.075, -0.02], kd: [3, -24, 0], g: [7, -4, 0], b: [2, 0, 0], R: [-0.4, 1.1, 0.12, -0.16, 0.74, 0.65], L: [0.24, 1.13, 0.28, 0.42, 0.06, 0.9], aR: [-0.17, -0.25, -50, 0, 0], aL: [0.13, 0.21, 8, 0, 0] },
    rahat: { k: [-0.03, -0.012, 0], kd: [0, -6, -3], g: [1, 3, 4], b: [0, 0, 0], R: [-0.35, 0.94, 0.1, -0.24, -0.66, 0.72], L: [0.34, 0.96, 0.05, 0.96, 0.05, 0.25], aR: [-0.11, -0.03, -20, 0, 0], aL: [0.17, 0.09, 26, 0, 0] },
  },
  cift: {
    tur: { R: "kilic", L: "kilic" },
    nobet: { k: [0, -0.15, -0.01], kd: [6, -22, 0], g: [14, -4, 0], b: [0, 0, 0], R: [-0.34, 1.0, 0.14, 0.25, 0.42, 0.87], L: [0.15, 1.1, 0.42, -0.42, 0.3, 0.86], aR: [-0.19, -0.28, -52, 0, 12], aL: [0.16, 0.24, 10, 0, 0] },
    rahat: { k: [0.03, -0.015, 0], kd: [0, 7, 3], g: [2, -3, -4], b: [0, 0, 0], R: [-0.34, 0.92, 0.1, -0.12, -0.5, 0.86], L: [0.33, 0.92, 0.08, 0.15, -0.55, 0.82], aR: [-0.17, 0.08, -26, 0, 0], aL: [0.1, -0.03, 18, 0, 0] },
  },
  ikiel: {
    tur: { R: "kilic", L: "" },
    nobet: { k: [0, -0.09, -0.01], kd: [3, -30, 0], g: [8, -8, 0], b: [2, 0, 0], R: [-0.2, 1.06, 0.26, 0.14, 0.66, 0.74], L: [0.1, 1, 0.2], iki: [-0.17, 1], aR: [-0.18, -0.27, -55, 0, 0], aL: [0.13, 0.22, 8, 0, 0] },
    rahat: { k: [-0.03, -0.012, 0], kd: [0, -6, -3], g: [0, 3, 4], b: [0, 0, 0], R: [-0.27, 1.4, 0.24, -0.12, 0.42, -0.9], L: [0.34, 0.9, 0.05], aR: [-0.12, -0.03, -20, 0, 0], aL: [0.17, 0.09, 26, 0, 0] },
  },
  asa: {
    tur: { R: "asa", L: "" },
    nobet: { k: [0, -0.05, -0.01], kd: [2, -26, 0], g: [4, -6, 0], b: [1, 0, 0], R: [-0.36, 1.16, 0.14, 0.05, 0.93, 0.36], L: [0.17, 1.2, 0.4], kay: 0, aR: [-0.15, -0.2, -48, 0, 0], aL: [0.12, 0.18, 10, 0, 0] },
    rahat: { k: [-0.025, -0.01, 0], kd: [0, -5, -2], g: [1, 3, 3], b: [0, 0, 0], R: [-0.37, 1.16, 0.17, 0, 1, 0.03], L: [0.31, 0.92, 0.1], kay: -0.24, aR: [-0.1, -0.02, -16, 0, 0], aL: [0.13, 0.07, 20, 0, 0] },
  },
  yay: {
    tur: { R: "", L: "yay" },
    nobet: { k: [0, -0.05, 0], kd: [2, -40, 0], g: [4, -10, 0], b: [2, 0, 0], R: [-0.02, 1.02, 0.18], L: [0.18, 1.04, 0.44, -0.4, 0.75, 0.5, 0.1, -0.45, 0.9], aR: [-0.14, -0.22, -68, 0, 0], aL: [0.1, 0.18, -8, 0, 0] },
    rahat: { k: [0.03, -0.012, 0], kd: [0, 6, 3], g: [1, -3, -4], b: [0, 0, 0], R: [-0.32, 0.9, 0.06], L: [0.35, 0.94, 0.1, 0.08, 0.25, 0.96, 0.15, -0.96, 0.25], aR: [-0.16, 0.08, -24, 0, 0], aL: [0.1, -0.03, 16, 0, 0] },
  },
  bos: {
    tur: { R: "", L: "" },
    nobet: { k: [0, -0.06, 0], kd: [2, -18, 0], g: [6, -4, 0], b: [0, 0, 0], R: [-0.24, 1.12, 0.28], L: [0.2, 1.18, 0.36], aR: [-0.15, -0.2, -44, 0, 0], aL: [0.13, 0.18, 8, 0, 0] },
    rahat: { k: [-0.03, -0.012, 0], kd: [0, -5, -3], g: [1, 3, 4], b: [0, 0, 0], R: [-0.33, 0.9, 0.06], L: [0.33, 0.9, 0.08], aR: [-0.11, -0.02, -18, 0, 0], aL: [0.16, 0.08, 24, 0, 0] },
  },
};
/* Golem: omuzları geniş, kolları yere yakın */
DURUS.golem = {
  tur: { R: "", L: "" },
  nobet: { k: [0, -0.05, -0.02], kd: [5, -8, 0], g: [12, -4, 0], b: [6, 0, 0], R: [-0.66, 0.95, 0.28], L: [0.66, 0.98, 0.34], aR: [-0.27, -0.16, -22, 0, 0], aL: [0.27, 0.16, 14, 0, 0] },
  rahat: { k: [-0.02, -0.02, 0], kd: [2, -4, -2], g: [8, 2, 2], b: [4, 0, 0], R: [-0.66, 0.86, 0.12], L: [0.66, 0.86, 0.14], aR: [-0.27, -0.03, -18, 0, 0], aL: [0.27, 0.06, 20, 0, 0] },
};
/* Demircinin çekici var, sol eli boş */
DURUS.cekic = { tur: { R: "kilic", L: "" }, nobet: { ...DURUS.bos.nobet, R: DURUS.kalkan.nobet.R }, rahat: { ...DURUS.bos.rahat, R: DURUS.kalkan.rahat.R } };

/* ---------- Beklerken nefes alma, ağırlık değiştirme, etrafa bakma ---------- */
const nefes = (B, sure, { bak = 14, guc = 1, kisa = false } = {}) => ({
  s: sure, dongu: true, fps: 15,
  ek(p, t) {
    const u = (t / sure) * TAU, n = kisa ? 2 : 2, s = sin(u * n), g = sin(u * n - 0.7), a = sin(u);
    p.k = [p.k[0] + a * 0.008 * guc, p.k[1] - 0.004 * guc + s * 0.005 * guc, p.k[2] + (kisa ? s * 0.012 : 0)];
    p.g = [p.g[0] - s * 1.3 * guc, p.g[1] + a * 1.2, p.g[2] - a * 1.1];
    p.b = [p.b[0] + s * 0.8 + (kisa ? 0 : 2.5 * sin(u + 2)), p.b[1] + bak * (sin(u + 0.6) * 0.7 + sin(2 * u + 2.1) * 0.3), 0];
    p.$el = [g * 0.007 * guc, s * 0.004];
  },
});
/* Bekleme klibinde eller de nefesle oynar */
const nefesli = (S, ad, tur, B, sure, a) => {
  const D = nefes(B, sure, a), n = 9;
  for (const y of ["R", "L"]) {
    D[y] = Array.from({ length: n }, (_, i) => {
      const u = (i / n) * TAU, h = sin(u * 2 - 0.7) * 0.007 * (a?.guc ?? 1), b = B[y].slice();
      b[1] += h;
      b[2] += sin(u * 2 - 0.3) * 0.004;
      if (tur[y] === "kilic" && b.length > 3) (b[4] += sin(u * 2 - 1) * 0.025), (b[3] += sin(u - 0.6) * 0.02);
      return [(i / n) * sure, ...b];
    });
  }
  return klip(S, ad, tur, D, B);
};

/* ---------- Koşu ve yürüyüş ---------- */
/** Ayak: basarken yer hızıyla geri gider, havada öne savrulur. */
const adim = (kosu, a) => {
  const v = a.v ?? (kosu ? 5.4 : 2.1), sure = a.sure ?? (kosu ? 0.6 : 0.66), bas = a.bas ?? (kosu ? 0.29 : 0.6), yol = v * sure * bas, on = kosu ? 0.34 : 0.4, geri = on - yol;
  const L = kosu
    ? [[0, on, 0, -12], [bas * 0.22, on - yol * 0.22, 0, 0], [bas * 0.6, on - yol * 0.6, 0, 6], [bas, geri, 0, 52], [0.42, geri - 0.03, 0.2, 78], [0.55, -0.28, 0.35, 66], [0.7, 0.16, 0.27, 28], [0.84, 0.46, 0.15, -4], [0.94, 0.44, 0.05, -16]]
    : [[0, on, 0, -16], [bas * 0.16, on - yol * 0.16, 0, 0], [bas * 0.62, on - yol * 0.62, 0, 6], [bas, geri, 0, 44], [0.7, geri + 0.12, 0.085, 48], [0.8, 0.06, 0.075, 18], [0.9, 0.33, 0.05, -10]];
  return { sure, bas, f: kanal(L, 3, 1, true) };
};
const kosuKlip = (S, ad, tur, B, kosu, a) => {
  const A = adim(kosu, a), sure = A.sure, gen = a.gen ?? (kosu ? 0.075 : 0.085), D = { s: sure, dongu: true, fps: kosu ? 40 : 30, hiz: a.v && a.v * S.olcek };
  const [eg, sal, yat] = kosu ? [a.egim ?? 13, 9, 3.5] : [3, 7, 2.5];
  D.ek = (p, t) => {
    const u = t / sure, c = cos(u * TAU), s = sin(u * TAU); // u=0: sol ayak önde basar
    const l = A.f(u % 1), r = A.f((u + 0.5) % 1);
    p.aL = [gen, l[0], 4, l[1], l[2]];
    p.aR = [-gen, r[0], -4, r[1], r[2]];
    // iki basış: en alçak yer basışın ortası, en yüksek yer uçuş
    const f = kosu ? 0.145 : 0.07;
    p.k = [s * (kosu ? 0.012 : 0.022), (kosu ? -0.055 : -0.03) - cos((u - f) * 2 * TAU) * (kosu ? 0.036 : 0.014), (kosu ? 0.02 : 0) + sin(u * 2 * TAU) * 0.008];
    p.kd = [eg * 0.45, -c * sal, -s * yat];
    p.g = [eg * 0.6 + sin(u * 2 * TAU + 1) * (kosu ? 2 : 0.8), c * sal * 2.1, s * yat * 1.3];
    p.b = [kosu ? 4 : 1, c * 2, 0];
  };
  // Kollar bacakların tersine salınır
  const kol = (y, m, ge, yk, wy) => Array.from({ length: 8 }, (_, i) => {
    const u = i / 8, c = cos(u * TAU - 0.35) * (y === "R" ? 1 : -1), b = m.slice(); // sol ayak öndeyken sağ el önde
    b[2] += c * ge;
    b[1] += (c > 0 ? c * yk : -c * yk * 0.45) - cos((u - 0.1) * 2 * TAU) * (kosu ? 0.02 : 0.006);
    b[0] += (y === "R" ? 1 : -1) * (c > 0 ? c * ge * 0.28 : 0);
    if (wy && b.length > 5) (b[4] += c * wy), (b[5] += 0);
    return [u * sure, ...b];
  });
  D.R = kol("R", a.R, a.sR ?? 0.2, a.yR ?? 0.07, a.wR);
  D.L = kol("L", a.L, a.sL ?? 0.2, a.yL ?? 0.07, a.wL);
  if (a.kay !== undefined) D.kay = [[0, a.kay]];
  const b2 = { ...B, iki: undefined };
  return klip(S, ad, tur, D, b2);
};
const KOSU = {
  kalkan: { R: [-0.38, 1.0, -0.05, -0.34, -0.24, -0.9], sR: 0.15, yR: 0.03, wR: 0.12, L: [0.3, 1.08, 0.16, 0.72, 0.1, 0.68], sL: 0.09, yL: 0.03 },
  cift: { egim: 21, R: [-0.35, 1.02, -0.12, -0.3, -0.3, -0.9], sR: 0.15, yR: 0.04, wR: 0.12, L: [0.35, 1.02, -0.12, 0.3, -0.3, -0.9], sL: 0.15, yL: 0.04, wL: 0.12 },
  ikiel: { egim: 14, R: [-0.38, 1.03, -0.08, -0.34, -0.13, -0.93], sR: 0.11, yR: 0.03, wR: 0.07, L: [0.29, 1.1, 0.02], sL: 0.26, yL: 0.12 },
  asa: { egim: 11, R: [-0.36, 0.98, 0.06, -0.06, 0.26, 0.96], sR: 0.13, yR: 0.03, wR: 0.05, kay: 0.05, L: [0.28, 1.1, 0.04], sL: 0.24, yL: 0.11 },
  yay: { egim: 14, R: [-0.29, 1.1, 0.02], sR: 0.26, yR: 0.12, L: [0.36, 1.0, 0.04, 0.05, 0.16, 0.98, 0.1, -0.98, 0.16], sL: 0.13, yL: 0.03, wL: 0.06 },
  bos: { R: [-0.29, 1.1, 0.02], sR: 0.26, yR: 0.12, L: [0.29, 1.1, 0.02], sL: 0.26, yL: 0.12 },
};
KOSU.cekic = { ...KOSU.bos, R: [-0.36, 1.0, 0, -0.3, -0.3, 0.85], sR: 0.15, yR: 0.03 };
KOSU.golem = { v: 2.69, sure: 0.9, bas: 0.36, gen: 0.24, egim: 14, R: [-0.68, 0.95, 0.06], sR: 0.3, yR: 0.1, L: [0.68, 0.95, 0.06], sL: 0.3, yL: 0.1 };
const YURU = {
  kalkan: { R: [-0.35, 0.95, 0.04, -0.3, -0.42, 0.85], sR: 0.09, yR: 0.02, L: [0.33, 0.98, 0.06, 0.95, 0.05, 0.3], sL: 0.07, yL: 0.015 },
  cift: { R: [-0.34, 0.92, 0.03, -0.15, -0.5, 0.85], sR: 0.13, yR: 0.03, L: [0.34, 0.92, 0.03, 0.15, -0.5, 0.85], sL: 0.13, yL: 0.03 },
  ikiel: { R: [-0.27, 1.38, 0.24, -0.12, 0.42, -0.9], sR: 0.02, yR: 0.01, L: [0.32, 0.92, 0.02], sL: 0.16, yL: 0.05 },
  asa: { R: [-0.37, 1.14, 0.18, 0, 1, 0.1], sR: 0.07, yR: 0.03, kay: -0.16, L: [0.31, 0.92, 0.03], sL: 0.15, yL: 0.05 },
  yay: { R: [-0.32, 0.92, 0.02], sR: 0.16, yR: 0.05, L: [0.35, 0.95, 0.06, 0.06, 0.18, 0.97, 0.1, -0.97, 0.18], sL: 0.1, yL: 0.02 },
  bos: { R: [-0.32, 0.91, 0.02], sR: 0.16, yR: 0.05, L: [0.32, 0.91, 0.02], sL: 0.16, yL: 0.05 },
};
YURU.golem = { v: 1.4, sure: 1.1, bas: 0.6, gen: 0.25, R: [-0.67, 0.86, 0.08], sR: 0.18, yR: 0.04, L: [0.67, 0.86, 0.08], sL: 0.18, yL: 0.04 };
YURU.cekic = { ...YURU.bos, R: [-0.35, 0.94, 0.04, -0.25, -0.5, 0.8], sR: 0.1, yR: 0.02 };

/* ---------- Vuruşlar ----------
   vur: temas anı, iz: silah izinin açık olduğu aralık */
const VUR = {
  kalkan: {
    // sağ omuzdan sol kalçaya çapraz kesiş
    V1: { s: 1, vur: 0.27, iz: [0.15, 0.42],
      k: [[0.13, -0.02, -0.06, -0.08], [0.27, 0.02, -0.11, 0.09], [0.38, 0.03, -0.12, 0.13], [0.55, 0.02, -0.1, 0.1]],
      kd: [[0.13, 0, -36, 0], [0.26, 5, 6, 0], [0.38, 7, 26, 0], [0.56, 6, 20, 0]],
      g: [[0.14, -5, -28, -5], [0.27, 10, 8, 4], [0.38, 15, 28, 5], [0.56, 12, 22, 3]],
      b: [[0.14, 2, 4, 0], [0.38, 4, 0, 0]],
      R: [[0.14, -0.46, 1.62, -0.16, -0.34, 0.68, -0.65], [0.2, -0.42, 1.58, 0.2, -0.6, 0.72, 0.35], [0.26, -0.14, 1.34, 0.5, -0.28, 0.12, 0.95], [0.31, 0.12, 1.08, 0.46, 0.5, -0.38, 0.78], [0.38, 0.3, 0.92, 0.26, 0.9, -0.42, 0.05], [0.56, 0.3, 0.94, 0.2, 0.92, -0.3, -0.12], [0.78, -0.16, 1.04, 0.26, 0.2, 0.4, 0.89]],
      L: [[0.14, 0.2, 1.2, 0.36, 0.3, 0.05, 0.95], [0.3, 0.4, 1.12, 0, 0.95, 0.1, 0.2], [0.55, 0.4, 1.08, 0.02, 0.92, 0.1, 0.3]],
      aL: [[0.08, 0.13, 0.21, 8, 0, 0], [0.17, 0.14, 0.32, 8, 0.07, 0], [0.25, 0.14, 0.4, 6, 0, 0], [0.68, 0.14, 0.4, 6, 0, 0], [0.82, 0.13, 0.3, 8, 0.05, 0]],
      aR: [[0.16, -0.17, -0.25, -50, 0, 0], [0.32, -0.17, -0.22, -30, 0, 34], [0.6, -0.17, -0.22, -32, 0, 28]] },
    // soldan sağa ters kesiş, sağ ayak öne
    V2: { s: 1, vur: 0.27, iz: [0.15, 0.42],
      k: [[0.13, 0.01, -0.08, -0.04], [0.27, 0, -0.11, 0.1], [0.4, -0.02, -0.1, 0.12]],
      kd: [[0.14, 2, 20, 0], [0.27, 4, -4, 0], [0.4, 3, -26, 0], [0.56, 3, -28, 0]],
      g: [[0.15, 6, 34, 4], [0.27, 8, 0, 0], [0.4, 3, -34, -5], [0.56, 3, -30, -4]],
      b: [[0.15, 3, -4, 0], [0.4, 0, 4, 0]],
      R: [[0.15, 0.2, 1.34, 0.26, 0.76, 0.38, -0.52], [0.21, 0.14, 1.32, 0.42, 0.86, 0.22, 0.46], [0.27, -0.16, 1.28, 0.54, -0.05, 0.06, 1], [0.32, -0.44, 1.28, 0.36, -0.78, 0.04, 0.62], [0.4, -0.6, 1.3, 0.06, -0.94, 0.12, -0.32], [0.56, -0.57, 1.28, 0.02, -0.92, 0.16, -0.36], [0.78, -0.46, 1.14, 0.12, -0.42, 0.62, 0.66]],
      L: [[0.15, 0.36, 1.1, 0.1, 0.9, 0.08, 0.4], [0.32, 0.22, 1.18, 0.34, 0.2, 0.05, 0.98], [0.56, 0.24, 1.16, 0.32, 0.3, 0.05, 0.95]],
      aR: [[0.07, -0.17, -0.25, -50, 0, 0], [0.16, -0.17, 0.06, -20, 0.08, 10], [0.25, -0.16, 0.3, -14, 0, 0], [0.62, -0.16, 0.3, -14, 0, 0], [0.78, -0.17, 0, -36, 0.07, 10], [0.92, -0.17, -0.25, -50, 0, 0]],
      aL: [[0.12, 0.13, 0.12, 14, 0, 0], [0.3, 0.13, 0.04, 24, 0, 22], [0.6, 0.13, 0.04, 24, 0, 18], [0.8, 0.13, 0.12, 12, 0.03, 0]] },
    // baş üstünden iniş
    V3: { s: 1.08, vur: 0.3, iz: [0.18, 0.44],
      k: [[0.17, -0.02, 0.01, -0.09], [0.3, 0.01, -0.13, 0.14], [0.38, 0.01, -0.18, 0.18], [0.6, 0.01, -0.16, 0.16]],
      kd: [[0.16, -5, -18, 0], [0.3, 9, 0, 0], [0.4, 13, 6, 0], [0.62, 12, 4, 0]],
      g: [[0.17, -14, -10, 0], [0.3, 18, 4, 0], [0.4, 27, 8, 0], [0.62, 24, 6, 0]],
      b: [[0.17, -4, 0, 0], [0.4, 8, 0, 0]],
      R: [[0.17, -0.2, 1.84, -0.04, -0.06, 0.36, -0.93], [0.23, -0.18, 1.86, 0.2, -0.1, 0.96, 0.24], [0.29, -0.12, 1.42, 0.54, -0.04, 0.1, 0.99], [0.34, -0.06, 1.02, 0.56, 0.04, -0.46, 0.88], [0.41, -0.02, 0.82, 0.44, 0.1, -0.66, 0.74], [0.62, -0.03, 0.84, 0.42, 0.1, -0.6, 0.79], [0.84, -0.26, 1.02, 0.28, 0, 0.4, 0.9]],
      L: [[0.17, 0.28, 1.42, 0.28, 0.5, 0.3, 0.8], [0.34, 0.42, 1.04, 0.04, 0.95, 0, 0.3], [0.62, 0.42, 1.02, 0.06, 0.92, 0, 0.35]],
      aL: [[0.1, 0.13, 0.2, 8, 0, 0], [0.2, 0.14, 0.36, 6, 0.12, -8], [0.29, 0.14, 0.5, 4, 0, 0], [0.7, 0.14, 0.5, 4, 0, 0], [0.88, 0.13, 0.32, 6, 0.06, 0]],
      aR: [[0.17, -0.17, -0.26, -48, 0, 8], [0.34, -0.17, -0.24, -30, 0, 42], [0.66, -0.17, -0.24, -30, 0, 36]] },
    // kendi çevresinde dönerek biçme
    V4: { s: 1.1, vur: 0.28, iz: [0.08, 0.56], don: [[0, 0], [0.09, -26], [0.28, 128], [0.47, 344], [0.56, 360], [1.1, 360]],
      k: [[0.09, 0, -0.12, -0.02], [0.28, 0, -0.1, 0], [0.5, 0, -0.15, 0.03], [0.68, 0, -0.13, 0.02]],
      kd: [[0.09, 4, -30, 0], [0.28, 4, -10, 0], [0.52, 6, -8, 0]],
      g: [[0.1, 4, -20, 0], [0.28, 7, 6, -6], [0.5, 10, 14, -4], [0.68, 9, 8, 0]],
      b: [[0.1, 0, 0, 0], [0.28, 4, 10, 0], [0.52, 2, 0, 0]],
      R: [[0.09, -0.5, 1.2, -0.12, -0.8, 0.25, -0.54], [0.2, -0.6, 1.2, 0.14, -0.96, 0.02, 0.26], [0.36, -0.56, 1.16, 0.26, -0.86, -0.06, 0.5], [0.5, -0.4, 1.1, 0.4, -0.5, -0.06, 0.86], [0.6, -0.12, 1.04, 0.46, 0.2, -0.05, 0.98], [0.72, -0.08, 1.04, 0.42, 0.3, 0, 0.95]],
      L: [[0.1, 0.24, 1.2, 0.3, 0.4, 0, 0.9], [0.3, 0.42, 1.18, 0.02, 0.98, 0, 0.2], [0.55, 0.4, 1.12, 0.06, 0.95, 0, 0.3]],
      aL: [[0.12, 0.12, 0.12, 4, 0, 0], [0.24, 0.1, 0.1, 0, 0.05, 14], [0.4, 0.1, 0.12, 0, 0.03, 20], [0.52, 0.13, 0.26, 6, 0, 0], [0.8, 0.13, 0.26, 6, 0, 0]],
      aR: [[0.1, -0.16, -0.2, -40, 0, 10], [0.24, -0.15, -0.12, -20, 0.08, 24], [0.42, -0.15, -0.16, -26, 0.05, 20], [0.54, -0.18, -0.28, -46, 0, 0]] },
  },
};
/* Aynalama: bir vuruşun sağını soluna çevirir (çift hançer için) */
const ayna = (rows) => rows?.map(([t, ...q]) => [t, ...q.map((x, i) => (i % 3 === 0 ? -x : x))]);
VUR.cift = {
  V1: { s: 0.74, vur: 0.2, iz: [0.09, 0.34], kol: "R",
    k: [[0.1, 0, -0.16, -0.07], [0.2, 0.02, -0.2, 0.1], [0.3, 0.02, -0.22, 0.14], [0.46, 0.02, -0.19, 0.1]],
    kd: [[0.1, 4, -34, 0], [0.2, 8, 4, 0], [0.3, 8, 24, 0], [0.46, 7, 17, 0]],
    g: [[0.1, 6, -26, -4], [0.2, 16, 8, 3], [0.3, 20, 26, 4], [0.46, 18, 17, 2]],
    b: [[0.1, 2, 3, 0], [0.3, 4, 0, 0]],
    R: [[0.1, -0.5, 1.4, -0.1, -0.55, 0.5, -0.68], [0.15, -0.46, 1.36, 0.24, -0.72, 0.32, 0.62], [0.2, -0.12, 1.2, 0.54, -0.1, -0.05, 1], [0.25, 0.14, 1.06, 0.46, 0.62, -0.25, 0.74], [0.31, 0.32, 0.98, 0.24, 0.95, -0.2, 0.1], [0.46, 0.26, 0.98, 0.24, 0.9, -0.1, 0.3]],
    L: [[0.1, 0.18, 1.2, 0.42, -0.3, 0.4, 0.86], [0.28, 0.38, 1.06, -0.04, 0.4, 0.1, 0.9], [0.46, 0.36, 1.06, 0.02, 0.3, 0.2, 0.93]],
    aL: [[0.05, 0.16, 0.24, 10, 0, 0], [0.12, 0.16, 0.36, 8, 0.06, 0], [0.19, 0.16, 0.44, 6, 0, 0], [0.5, 0.16, 0.44, 6, 0, 0], [0.62, 0.16, 0.32, 10, 0.04, 0]],
    aR: [[0.1, -0.19, -0.28, -52, 0, 12], [0.26, -0.19, -0.26, -32, 0, 42], [0.5, -0.19, -0.26, -36, 0, 30]] },
  V2: { s: 0.74, vur: 0.2, iz: [0.09, 0.34], kol: "L",
    k: [[0.1, 0, -0.17, -0.02], [0.2, 0, -0.2, 0.1], [0.3, -0.02, -0.22, 0.13], [0.46, 0, -0.19, 0.08]],
    kd: [[0.1, 6, 18, 0], [0.2, 8, -12, 0], [0.3, 7, -34, 0], [0.46, 7, -30, 0]],
    g: [[0.1, 12, 28, 4], [0.2, 16, -6, -3], [0.3, 18, -28, -4], [0.46, 16, -18, -2]],
    b: [[0.1, 2, -3, 0], [0.3, 4, 0, 0]],
    L: [[0.1, 0.5, 1.38, -0.06, 0.55, 0.5, -0.68], [0.15, 0.46, 1.34, 0.26, 0.72, 0.32, 0.62], [0.2, 0.12, 1.2, 0.56, 0.1, -0.05, 1], [0.25, -0.14, 1.06, 0.48, -0.62, -0.25, 0.74], [0.31, -0.32, 0.98, 0.26, -0.95, -0.2, 0.1], [0.46, -0.26, 0.98, 0.28, -0.9, -0.1, 0.3]],
    R: [[0.1, -0.2, 1.16, 0.42, 0.3, 0.4, 0.86], [0.28, -0.4, 1.04, -0.06, -0.4, 0.1, 0.9], [0.46, -0.37, 1.04, 0.02, -0.2, 0.3, 0.93]],
    aR: [[0.04, -0.19, -0.28, -52, 0, 12], [0.11, -0.18, 0.06, -24, 0.08, 10], [0.19, -0.17, 0.34, -14, 0, 0], [0.48, -0.17, 0.34, -14, 0, 0], [0.6, -0.18, 0.02, -36, 0.06, 8], [0.7, -0.19, -0.28, -52, 0, 12]],
    aL: [[0.1, 0.16, 0.1, 14, 0, 0], [0.26, 0.16, 0, 26, 0, 28], [0.5, 0.16, 0, 26, 0, 20], [0.62, 0.16, 0.12, 14, 0.03, 0]] },
  V3: { s: 0.8, vur: 0.21, iz: [0.12, 0.38], kol: "LR",
    k: [[0.11, 0, -0.08, -0.07], [0.21, 0, -0.21, 0.13], [0.3, 0, -0.26, 0.17], [0.48, 0, -0.24, 0.13]],
    kd: [[0.11, -2, -14, 0], [0.21, 10, -4, 0], [0.31, 13, -2, 0], [0.5, 11, -4, 0]],
    g: [[0.11, -10, -8, 0], [0.21, 20, 0, 0], [0.31, 28, 0, 0], [0.5, 23, 0, 0]],
    b: [[0.11, -3, 0, 0], [0.3, 6, 0, 0]],
    R: [[0.11, -0.42, 1.68, -0.02, -0.4, 0.75, -0.5], [0.16, -0.36, 1.62, 0.26, -0.45, 0.72, 0.52], [0.21, -0.08, 1.2, 0.54, 0.1, 0, 1], [0.26, 0.16, 0.88, 0.42, 0.62, -0.55, 0.56], [0.34, 0.26, 0.8, 0.22, 0.86, -0.48, 0.1], [0.5, 0.22, 0.84, 0.22, 0.85, -0.3, 0.3]],
    L: [[0.12, 0.42, 1.68, -0.02, 0.4, 0.75, -0.5], [0.17, 0.36, 1.6, 0.28, 0.45, 0.72, 0.52], [0.22, 0.1, 1.18, 0.57, -0.1, 0, 1], [0.27, -0.14, 0.86, 0.46, -0.62, -0.55, 0.56], [0.35, -0.24, 0.78, 0.3, -0.86, -0.48, 0.1], [0.5, -0.2, 0.82, 0.3, -0.85, -0.3, 0.3]],
    aL: [[0.05, 0.16, 0.24, 10, 0, 0], [0.13, 0.17, 0.38, 8, 0.11, -6], [0.2, 0.17, 0.5, 6, 0, 0], [0.54, 0.17, 0.5, 6, 0, 0], [0.68, 0.16, 0.34, 8, 0.05, 0]],
    aR: [[0.11, -0.19, -0.28, -50, 0, 18], [0.24, -0.2, -0.28, -34, 0, 46], [0.54, -0.2, -0.28, -34, 0, 38]] },
  V4: { s: 0.86, vur: 0.2, iz: [0.05, 0.46], kol: "LR", don: [[0, 0], [0.06, -24], [0.2, 140], [0.35, 346], [0.43, 360], [0.86, 360]],
    k: [[0.06, 0, -0.2, 0], [0.19, 0, 0.02, 0], [0.33, 0, -0.06, 0.02], [0.43, 0, -0.26, 0.04], [0.6, 0, -0.2, 0.02]],
    kd: [[0.06, 4, -26, 0], [0.2, 2, -8, 0], [0.43, 8, -14, 0]],
    g: [[0.06, 14, -10, 0], [0.2, 2, 4, 0], [0.43, 20, 4, 0], [0.6, 16, 0, 0]],
    b: [[0.06, 2, 0, 0], [0.2, 0, 8, 0], [0.43, 4, 0, 0]],
    R: [[0.06, -0.3, 1.12, 0.2, -0.7, 0.1, 0.7], [0.18, -0.6, 1.26, 0.08, -0.98, 0.02, 0.1], [0.34, -0.58, 1.2, 0.12, -0.95, -0.05, 0.2], [0.45, -0.44, 1.0, 0.24, -0.6, -0.1, 0.8]],
    L: [[0.06, 0.3, 1.12, 0.2, 0.7, 0.1, 0.7], [0.18, 0.6, 1.32, -0.04, 0.98, 0.1, -0.15], [0.34, 0.58, 1.26, 0, 0.97, 0, -0.2], [0.45, 0.42, 1.06, 0.2, 0.6, 0.1, 0.8]],
    aL: [[0.06, 0.13, 0.12, 6, 0, 0], [0.19, 0.1, 0.02, 0, 0.2, 40], [0.33, 0.11, 0.1, 0, 0.12, 14], [0.41, 0.17, 0.28, 8, 0, 0], [0.7, 0.17, 0.28, 8, 0, 0]],
    aR: [[0.06, -0.16, -0.2, -40, 0, 14], [0.19, -0.12, -0.16, -20, 0.26, 52], [0.33, -0.15, -0.16, -30, 0.13, 24], [0.41, -0.2, -0.3, -50, 0, 10]] },
  // gölgeden çıkıp iki hançeri birden saplar
  Sapla: { s: 0.85, vur: 0.12, iz: [0, 0.26], kol: "LR",
    k: [[0, 0, 0.04, -0.06], [0.12, 0, -0.26, 0.14], [0.22, 0, -0.32, 0.16], [0.44, 0, -0.3, 0.14]],
    kd: [[0, -4, -10, 0], [0.12, 12, 0, 0], [0.44, 12, 0, 0]], g: [[0, -12, 0, 0], [0.12, 26, 0, 0], [0.22, 34, 0, 0], [0.44, 29, 0, 0]], b: [[0, 0, 0, 0], [0.2, 10, 0, 0]],
    R: [[0, -0.3, 1.8, 0.08, -0.1, 0.55, -0.83], [0.06, -0.26, 1.66, 0.36, -0.05, 0.6, 0.8], [0.12, -0.13, 1.1, 0.54, 0.08, -0.5, 0.86], [0.22, -0.11, 0.84, 0.48, 0.08, -0.74, 0.67], [0.46, -0.13, 0.88, 0.46, 0.05, -0.66, 0.75]],
    L: [[0, 0.3, 1.78, 0.1, 0.1, 0.55, -0.83], [0.07, 0.26, 1.64, 0.38, 0.05, 0.6, 0.8], [0.13, 0.14, 1.1, 0.56, -0.08, -0.5, 0.86], [0.23, 0.12, 0.84, 0.5, -0.08, -0.74, 0.67], [0.46, 0.13, 0.88, 0.48, -0.05, -0.66, 0.75]],
    aL: [[0, 0.17, 0.3, 6, 0.12, 10], [0.1, 0.18, 0.44, 6, 0, 0], [0.56, 0.18, 0.44, 6, 0, 0], [0.7, 0.17, 0.32, 8, 0.05, 0]],
    aR: [[0, -0.18, -0.2, -30, 0.1, 30], [0.1, -0.2, -0.3, -36, 0, 46], [0.56, -0.2, -0.3, -36, 0, 40]] },
  // zehirli saplama
  Batir: { s: 0.9, vur: 0.25, iz: [0.14, 0.36], kol: "R",
    k: [[0.13, 0, -0.2, -0.13], [0.25, 0, -0.2, 0.2], [0.34, 0, -0.23, 0.25], [0.52, 0, -0.2, 0.2]],
    kd: [[0.13, 4, -42, 0], [0.25, 10, 12, 0], [0.34, 11, 18, 0], [0.52, 10, 12, 0]], g: [[0.13, 8, -30, 0], [0.25, 20, 18, 0], [0.34, 22, 24, 0], [0.52, 20, 17, 0]], b: [[0.13, 0, 4, 0], [0.34, 4, 0, 0]],
    R: [[0.13, -0.42, 1.04, -0.24, 0.1, 0.1, 0.99], [0.2, -0.32, 1.12, 0.24, 0.12, 0.06, 0.99], [0.25, -0.06, 1.22, 0.68, 0.02, 0.05, 1], [0.34, 0, 1.22, 0.74, 0.02, 0.05, 1], [0.5, -0.06, 1.18, 0.62, 0, 0.1, 1]],
    L: [[0.13, 0.14, 1.22, 0.46, -0.5, 0.4, 0.77], [0.26, 0.42, 1.1, -0.12, 0.5, 0.1, 0.86], [0.5, 0.4, 1.08, -0.08, 0.4, 0.2, 0.9]],
    aL: [[0.08, 0.16, 0.24, 10, 0, 0], [0.17, 0.16, 0.44, 6, 0.07, -8], [0.24, 0.16, 0.6, 4, 0, 0], [0.58, 0.16, 0.6, 4, 0, 0], [0.75, 0.16, 0.38, 8, 0.05, 0]],
    aR: [[0.13, -0.19, -0.28, -50, 0, 6], [0.27, -0.19, -0.3, -28, 0, 48], [0.58, -0.19, -0.3, -30, 0, 42]] },
  // yere duman çalar
  Duman: { s: 0.95, k: [[0.16, 0, -0.04, -0.05], [0.28, 0, -0.34, 0.08], [0.52, 0, -0.36, 0.06]], kd: [[0.16, -2, -34, 0], [0.28, 12, 2, 0], [0.52, 12, -4, 0]], g: [[0.16, -8, -18, 0], [0.28, 32, 12, 0], [0.52, 28, 4, 0]], b: [[0.16, -4, 0, 0], [0.3, 12, 0, 0]],
    R: [[0.16, -0.36, 1.72, 0.02, -0.2, 0.5, -0.84], [0.28, -0.12, 0.84, 0.5, 0.1, -0.7, 0.7], [0.4, 0.02, 0.76, 0.42, 0.5, -0.5, 0.7], [0.6, -0.2, 0.8, 0.34, -0.1, -0.2, 0.95]], L: [[0.16, 0.24, 1.2, 0.4, -0.2, 0.5, 0.84], [0.28, 0.42, 0.96, -0.1, 0.5, 0.1, 0.8], [0.6, 0.38, 0.86, 0.1, 0.4, 0, 0.9]],
    aR: [[0.2, -0.2, -0.28, -44, 0, 20], [0.3, -0.2, -0.28, -40, 0, 50], [0.6, -0.2, -0.28, -40, 0, 46]] },
  // iki koldan hançer savurma
  Savur: { s: 0.95, vur: 0.3, iz: [0.16, 0.42], kol: "LR", k: [[0.14, 0, -0.26, -0.03], [0.3, 0, 0.03, 0.06], [0.42, 0, -0.06, 0.05], [0.6, 0, -0.16, 0.02]], kd: [[0.14, 8, -10, 0], [0.3, -4, -4, 0]], g: [[0.14, 26, 0, 0], [0.3, -14, 0, 0], [0.5, -4, 0, 0]], b: [[0.14, 8, 0, 0], [0.3, -14, 0, 0], [0.5, -8, 0, 0]],
    R: [[0.14, 0.16, 0.92, 0.32, 0.6, -0.3, 0.74], [0.22, -0.16, 1.3, 0.5, 0, 0.3, 0.95], [0.3, -0.38, 1.66, 0.38, -0.35, 0.6, 0.72], [0.45, -0.5, 1.6, 0.12, -0.7, 0.6, 0.3]], L: [[0.14, -0.14, 0.98, 0.36, -0.6, -0.3, 0.74], [0.22, 0.16, 1.32, 0.52, 0, 0.3, 0.95], [0.3, 0.38, 1.66, 0.38, 0.35, 0.6, 0.72], [0.45, 0.5, 1.6, 0.12, 0.7, 0.6, 0.3]],
    aL: [[0.2, 0.16, 0.24, 10, 0, 0], [0.3, 0.16, 0.24, 10, 0, 34], [0.42, 0.16, 0.24, 10, 0, 6]], aR: [[0.2, -0.19, -0.28, -48, 0, 12], [0.3, -0.19, -0.28, -44, 0, 44], [0.44, -0.19, -0.28, -48, 0, 16]] },
  Guc: { s: 1.1, k: [[0.2, 0, -0.3, 0], [0.36, 0, -0.02, 0.02], [0.75, 0, -0.04, 0.02]], kd: [[0.2, 10, -6, 0], [0.36, -4, 0, 0], [0.75, -4, 0, 0]], g: [[0.2, 30, 0, 0], [0.36, -16, 0, 0], [0.75, -14, 0, 0]], b: [[0.2, 14, 0, 0], [0.36, -14, 0, 0], [0.75, -12, 0, 0]],
    R: [[0.2, 0.08, 1.12, 0.32, 0.6, 0.6, 0.5], [0.38, -0.56, 1.2, -0.06, -0.8, -0.3, 0.5], [0.75, -0.56, 1.18, -0.06, -0.8, -0.3, 0.5]], L: [[0.2, -0.06, 1.08, 0.36, -0.6, 0.6, 0.5], [0.38, 0.56, 1.2, -0.06, 0.8, -0.3, 0.5], [0.75, 0.56, 1.18, -0.06, 0.8, -0.3, 0.5]] },
};
VUR.ikiel = {
  V1: { s: 1.05, vur: 0.29, iz: [0.17, 0.46],
    k: [[0.15, -0.03, -0.06, -0.09], [0.29, 0.02, -0.13, 0.1], [0.41, 0.03, -0.16, 0.15], [0.6, 0.02, -0.13, 0.12]],
    kd: [[0.15, -2, -40, 0], [0.28, 6, 4, 0], [0.41, 9, 28, 0], [0.6, 8, 22, 0]],
    g: [[0.16, -8, -26, -6], [0.29, 12, 8, 4], [0.41, 20, 28, 6], [0.6, 17, 22, 4]],
    b: [[0.16, 0, 4, 0], [0.41, 6, 0, 0]],
    R: [[0.16, -0.3, 1.6, 0, -0.42, 0.62, -0.66], [0.23, -0.32, 1.6, 0.26, -0.58, 0.76, 0.3], [0.29, -0.1, 1.34, 0.5, -0.2, 0.2, 0.96], [0.34, 0.1, 1.08, 0.46, 0.46, -0.36, 0.81], [0.42, 0.26, 0.9, 0.26, 0.9, -0.4, 0.12], [0.6, 0.26, 0.92, 0.24, 0.92, -0.32, 0.02], [0.84, -0.06, 1.04, 0.32, 0.24, 0.42, 0.88]],
    aL: [[0.08, 0.13, 0.22, 8, 0, 0], [0.18, 0.14, 0.34, 8, 0.07, 0], [0.27, 0.14, 0.46, 6, 0, 0], [0.7, 0.14, 0.46, 6, 0, 0], [0.86, 0.13, 0.32, 8, 0.05, 0]],
    aR: [[0.16, -0.18, -0.27, -52, 0, 0], [0.34, -0.18, -0.25, -30, 0, 38], [0.66, -0.18, -0.25, -32, 0, 30]] },
  V2: { s: 1.05, vur: 0.29, iz: [0.17, 0.46],
    k: [[0.15, 0.02, -0.16, -0.03], [0.29, 0, -0.1, 0.1], [0.42, -0.02, -0.04, 0.12], [0.6, -0.02, -0.06, 0.1]],
    kd: [[0.15, 7, 26, 0], [0.29, 4, -4, 0], [0.42, 0, -28, 0], [0.6, 1, -28, 0]],
    g: [[0.16, 20, 30, 6], [0.29, 8, 0, 0], [0.42, -8, -28, -7], [0.6, -5, -25, -5]],
    b: [[0.16, 6, -4, 0], [0.42, -4, 4, 0]],
    R: [[0.16, 0.24, 0.94, 0.2, 0.78, -0.44, -0.44], [0.22, 0.16, 0.98, 0.4, 0.82, -0.4, 0.42], [0.29, -0.06, 1.2, 0.54, 0.08, 0.02, 1], [0.34, -0.24, 1.42, 0.42, -0.52, 0.48, 0.7], [0.42, -0.36, 1.62, 0.12, -0.74, 0.64, -0.2], [0.6, -0.36, 1.6, 0.1, -0.72, 0.64, -0.24], [0.84, -0.26, 1.22, 0.24, -0.1, 0.75, 0.65]],
    aR: [[0.07, -0.18, -0.27, -55, 0, 0], [0.17, -0.17, 0.06, -22, 0.08, 10], [0.27, -0.16, 0.32, -14, 0, 0], [0.68, -0.16, 0.32, -14, 0, 0], [0.84, -0.17, 0, -36, 0.07, 10], [0.98, -0.18, -0.27, -55, 0, 0]],
    aL: [[0.13, 0.13, 0.12, 16, 0, 0], [0.32, 0.13, 0.02, 26, 0, 26], [0.66, 0.13, 0.02, 26, 0, 18], [0.86, 0.13, 0.14, 12, 0.03, 0]] },
  V3: { s: 1.18, vur: 0.31, iz: [0.19, 0.46],
    k: [[0.18, 0, 0.02, -0.1], [0.31, 0, -0.16, 0.16], [0.4, 0, -0.25, 0.22], [0.66, 0, -0.23, 0.2]],
    kd: [[0.18, -6, -14, 0], [0.31, 10, 0, 0], [0.42, 15, 4, 0], [0.68, 14, 2, 0]],
    g: [[0.18, -16, -6, 0], [0.31, 20, 2, 0], [0.42, 32, 4, 0], [0.68, 29, 3, 0]],
    b: [[0.18, -6, 0, 0], [0.42, 12, 0, 0]],
    R: [[0.18, -0.06, 1.84, 0, 0, 0.34, -0.94], [0.24, -0.06, 1.86, 0.22, 0, 0.97, 0.24], [0.3, -0.04, 1.42, 0.56, 0, 0.1, 1], [0.35, -0.03, 1.02, 0.6, 0.02, -0.46, 0.89], [0.42, -0.02, 0.82, 0.52, 0.03, -0.55, 0.83], [0.68, -0.02, 0.84, 0.5, 0.03, -0.52, 0.85], [0.94, -0.14, 1.02, 0.34, 0.08, 0.36, 0.92]],
    aL: [[0.1, 0.13, 0.22, 8, 0, 0], [0.21, 0.14, 0.4, 6, 0.14, -8], [0.3, 0.14, 0.56, 4, 0, 0], [0.76, 0.14, 0.56, 4, 0, 0], [0.96, 0.13, 0.34, 6, 0.06, 0]],
    aR: [[0.18, -0.18, -0.28, -48, 0, 12], [0.35, -0.18, -0.26, -30, 0, 46], [0.74, -0.18, -0.26, -30, 0, 38]] },
  V4: { s: 1.15, vur: 0.29, iz: [0.08, 0.58], don: [[0, 0], [0.09, -28], [0.29, 96], [0.48, 330], [0.58, 360], [1.15, 360]],
    k: [[0.09, 0, -0.13, -0.02], [0.29, 0, -0.12, 0], [0.52, 0, -0.18, 0.04], [0.72, 0, -0.15, 0.02]],
    kd: [[0.09, 4, -34, 0], [0.29, 4, -14, 0], [0.54, 6, 4, 0], [0.8, 5, -4, 0]],
    g: [[0.1, 6, -26, 0], [0.29, 9, -10, -5], [0.54, 13, 20, -3], [0.76, 11, 10, 0]],
    b: [[0.1, 0, 0, 0], [0.29, 4, 6, 0], [0.54, 3, 0, 0]],
    R: [[0.09, -0.36, 1.16, 0.06, -0.8, 0.2, -0.56], [0.2, -0.4, 1.14, 0.22, -0.98, -0.02, 0.18], [0.38, -0.34, 1.1, 0.36, -0.88, -0.08, 0.46], [0.52, -0.1, 1.06, 0.5, -0.2, -0.06, 0.98], [0.64, 0.12, 1.02, 0.4, 0.66, -0.05, 0.75], [0.8, 0.06, 1.04, 0.38, 0.5, 0.1, 0.86]],
    aL: [[0.12, 0.12, 0.12, 4, 0, 0], [0.25, 0.1, 0.1, 0, 0.05, 14], [0.42, 0.1, 0.12, 0, 0.03, 20], [0.54, 0.14, 0.3, 6, 0, 0], [0.85, 0.14, 0.3, 6, 0, 0]],
    aR: [[0.1, -0.17, -0.2, -40, 0, 10], [0.25, -0.15, -0.12, -20, 0.08, 24], [0.44, -0.15, -0.16, -26, 0.05, 20], [0.56, -0.19, -0.3, -46, 0, 0]] },
  // sıçrayıp çapraz indirir
  Atil: { s: 1.05, vur: 0.25, iz: [0.14, 0.42],
    k: [[0.13, -0.02, 0.1, -0.02], [0.25, 0.02, -0.12, 0.16], [0.34, 0.03, -0.24, 0.24], [0.6, 0.02, -0.21, 0.2]],
    kd: [[0.13, -6, -34, 0], [0.25, 10, 6, 0], [0.36, 14, 26, 0], [0.62, 12, 20, 0]], g: [[0.13, -14, -24, -6], [0.25, 16, 8, 4], [0.36, 27, 26, 6], [0.62, 23, 20, 4]], b: [[0.13, -2, 0, 0], [0.36, 10, 0, 0]],
    R: [[0.13, -0.28, 1.86, 0, -0.35, 0.68, -0.64], [0.19, -0.28, 1.78, 0.28, -0.45, 0.82, 0.36], [0.25, -0.06, 1.3, 0.56, -0.1, 0.1, 1], [0.3, 0.12, 0.98, 0.5, 0.5, -0.46, 0.73], [0.37, 0.26, 0.8, 0.34, 0.82, -0.52, 0.24], [0.62, 0.24, 0.84, 0.32, 0.85, -0.42, 0.3]],
    aL: [[0.04, 0.13, 0.24, 8, 0, 20], [0.13, 0.14, 0.34, 8, 0.24, 6], [0.22, 0.15, 0.56, 4, 0.02, -6], [0.26, 0.15, 0.58, 4, 0, 0], [0.7, 0.15, 0.58, 4, 0, 0], [0.88, 0.13, 0.34, 8, 0.06, 0]],
    aR: [[0.05, -0.18, -0.26, -48, 0, 34], [0.13, -0.17, -0.34, -30, 0.2, 56], [0.24, -0.18, -0.26, -30, 0, 46], [0.7, -0.18, -0.26, -30, 0, 38]] },
  // kılıcı yere saplar, kor yayılır
  YerSapla: { s: 1.35, vur: 0.45, iz: [0.3, 0.5],
    k: [[0.28, 0, 0.03, -0.02], [0.45, 0, -0.32, 0.12], [0.95, 0, -0.34, 0.12]], kd: [[0.28, -5, -8, 0], [0.45, 10, 0, 0], [0.95, 10, 0, 0]], g: [[0.28, -14, 0, 0], [0.45, 24, 0, 0], [0.95, 26, 0, 0]], b: [[0.28, -10, 0, 0], [0.45, 16, 0, 0], [0.95, 6, 0, 0]],
    R: [[0.14, -0.1, 1.5, 0.3, 0.1, 0.98, 0.1], [0.24, -0.03, 1.86, 0.24, 0.6, 0.2, 0.75], [0.33, -0.02, 1.84, 0.34, 0.1, -0.9, 0.42], [0.45, -0.02, 1.14, 0.5, 0, -0.99, 0.12], [0.95, -0.02, 1.13, 0.5, 0, -0.99, 0.12], [1.12, -0.1, 1.2, 0.4, 0.2, 0.1, 0.97]],
    iki: [[0, -0.17, 1], [0.2, -0.14, 1], [0.45, -0.14, 1], [1.35, -0.17, 1]],
    aL: [[0.3, 0.13, 0.22, 8, 0, 0], [0.45, 0.15, 0.3, 8, 0, 0], [1, 0.15, 0.3, 8, 0, 0]], aR: [[0.3, -0.18, -0.27, -50, 0, 10], [0.46, -0.18, -0.3, -30, 0, 56], [1, -0.18, -0.3, -30, 0, 56]] },
  // kılıcı göğe kaldırır, kapıyı yırtar gibi indirir
  Kapi: { s: 1.55, vur: 1.02, iz: [0.86, 1.2],
    k: [[0.3, 0, 0.02, -0.06], [0.86, 0, 0.03, -0.08], [1.02, 0, -0.18, 0.18], [1.12, 0, -0.26, 0.22], [1.3, 0, -0.22, 0.18]], kd: [[0.3, -4, -20, 0], [0.86, -7, -18, 0], [1.02, 10, 0, 0], [1.14, 14, 4, 0], [1.32, 12, 0, 0]], g: [[0.3, -10, -8, 0], [0.86, -16, -8, 0], [1.02, 20, 2, 0], [1.14, 30, 4, 0], [1.32, 24, 2, 0]], b: [[0.3, -14, 0, 0], [0.86, -20, 0, 0], [1.05, 8, 0, 0]],
    R: [[0.3, -0.24, 1.94, 0.08, -0.05, 0.99, 0.05], [0.6, -0.22, 1.97, 0.06, 0.02, 1, -0.02], [0.86, -0.14, 1.92, 0, 0, 0.5, -0.86], [0.94, -0.08, 1.86, 0.26, 0, 0.97, 0.24], [1.01, -0.04, 1.36, 0.58, 0, 0.05, 1], [1.12, -0.02, 0.84, 0.54, 0.02, -0.52, 0.85], [1.32, -0.02, 0.86, 0.5, 0.03, -0.48, 0.88]],
    L: [[0.3, 0.52, 1.5, 0.12], [0.7, 0.54, 1.56, 0.1]], iki: [[0, -0.17, 1], [0.14, -0.17, 0], [0.7, -0.17, 0], [0.86, -0.17, 1], [1.55, -0.17, 1]],
    aL: [[0.86, 0.13, 0.22, 8, 0, 0], [0.94, 0.14, 0.4, 6, 0.1, 0], [1.02, 0.14, 0.54, 4, 0, 0], [1.3, 0.14, 0.54, 4, 0, 0], [1.42, 0.13, 0.34, 6, 0.05, 0]], aR: [[0.4, -0.18, -0.27, -50, 0, 16], [0.86, -0.18, -0.27, -48, 0, 20], [1.04, -0.18, -0.26, -30, 0, 46], [1.32, -0.18, -0.26, -30, 0, 36]] },
  Guc: { s: 1.2, k: [[0.24, 0, -0.16, 0], [0.42, 0, 0, 0.02], [0.85, 0, -0.02, 0.02]], kd: [[0.24, 6, -8, 0], [0.42, -4, 0, 0], [0.85, -4, 0, 0]], g: [[0.24, 18, 0, 0], [0.42, -16, 0, 0], [0.85, -14, 0, 0]], b: [[0.24, 10, 0, 0], [0.42, -16, 0, 0], [0.85, -14, 0, 0]],
    R: [[0.24, -0.05, 1.22, 0.32, 0.02, 1, 0.02], [0.42, -0.58, 1.34, 0.04, -0.62, 0.76, -0.1], [0.85, -0.58, 1.32, 0.04, -0.62, 0.76, -0.1]], L: [[0.24, 0.04, 1.05, 0.32], [0.42, 0.58, 1.3, 0.02], [0.85, 0.58, 1.28, 0.02]], iki: [[0, -0.17, 1], [0.24, -0.17, 1], [0.34, -0.17, 0], [0.92, -0.17, 0], [1.12, -0.17, 1]] },
};
Object.assign(VUR.kalkan, {
  // kalkanla yüklenme
  Darbe: { s: 0.95, vur: 0.24,
    k: [[0.11, 0, -0.12, -0.08], [0.23, 0.02, -0.12, 0.22], [0.36, 0.02, -0.13, 0.26], [0.52, 0.01, -0.12, 0.2]],
    kd: [[0.11, 4, 10, 0], [0.23, 8, -34, 0], [0.36, 9, -38, 0], [0.52, 8, -34, 0]], g: [[0.11, 10, 26, 0], [0.23, 12, -22, 0], [0.36, 14, -26, 0], [0.52, 12, -20, 0]], b: [[0.11, 4, 0, 0], [0.3, 4, 0, 0]],
    L: [[0.11, 0.36, 1.1, -0.02, 0.6, 0, 0.8], [0.17, 0.28, 1.22, 0.36, 0.2, 0.02, 0.98], [0.23, 0.06, 1.3, 0.68, 0, 0.05, 1], [0.36, 0.04, 1.3, 0.72, 0, 0.05, 1], [0.54, 0.12, 1.26, 0.56, 0.1, 0.05, 1]],
    R: [[0.11, -0.4, 1.1, 0.16, -0.2, 0.6, 0.77], [0.25, -0.5, 1.12, -0.2, -0.4, 0.5, -0.77], [0.54, -0.48, 1.12, -0.12, -0.3, 0.7, -0.6]],
    aL: [[0.06, 0.13, 0.21, 8, 0, 0], [0.15, 0.13, 0.42, 6, 0.07, 0], [0.22, 0.13, 0.54, 4, 0, 0], [0.62, 0.13, 0.54, 4, 0, 0], [0.8, 0.13, 0.34, 6, 0.05, 0]], aR: [[0.12, -0.17, -0.25, -46, 0, 10], [0.26, -0.17, -0.24, -36, 0, 44], [0.62, -0.17, -0.24, -38, 0, 36]] },
  // iki tam dönüş
  Kasirga: { s: 1.2, vur: 0.25, iz: [0.05, 0.82], don: [[0, 0], [0.06, -24], [0.25, 180], [0.7, 672], [0.84, 720], [1.2, 720]],
    k: [[0.06, 0, -0.13, 0], [0.4, 0, -0.1, 0], [0.84, 0, -0.17, 0.02]], kd: [[0.06, 4, -26, 0], [0.3, 5, -6, 0], [0.86, 6, -12, 0]], g: [[0.06, 6, -16, 0], [0.3, 9, 4, -8], [0.7, 9, 6, -6], [0.86, 11, 10, 0]], b: [[0.1, 2, 0, 0], [0.4, 4, 8, 0], [0.86, 3, 0, 0]],
    R: [[0.06, -0.5, 1.18, -0.08, -0.85, 0.2, -0.5], [0.2, -0.62, 1.22, 0.1, -0.98, 0.02, 0.18], [0.45, -0.62, 1.1, 0.14, -0.97, -0.12, 0.2], [0.68, -0.6, 1.24, 0.14, -0.97, 0.06, 0.2], [0.84, -0.46, 1.08, 0.3, -0.6, -0.05, 0.8]],
    L: [[0.08, 0.28, 1.2, 0.28, 0.5, 0, 0.86], [0.3, 0.46, 1.24, 0, 0.98, 0, 0.15], [0.7, 0.46, 1.2, 0, 0.98, 0, 0.15], [0.86, 0.36, 1.12, 0.14, 0.9, 0, 0.4]],
    aL: [[0.1, 0.12, 0.1, 4, 0, 0], [0.2, 0.1, 0.06, 0, 0.04, 20], [0.32, 0.12, 0.1, 0, 0, 14], [0.44, 0.1, 0.06, 0, 0.05, 22], [0.58, 0.12, 0.1, 0, 0, 14], [0.72, 0.12, 0.14, 0, 0.04, 14], [0.84, 0.13, 0.24, 6, 0, 0]],
    aR: [[0.1, -0.15, -0.16, -36, 0, 14], [0.22, -0.13, -0.08, -16, 0.02, 24], [0.34, -0.14, -0.12, -16, 0.07, 26], [0.46, -0.13, -0.08, -16, 0, 18], [0.6, -0.14, -0.12, -20, 0.06, 26], [0.74, -0.14, -0.1, -24, 0, 16], [0.86, -0.18, -0.27, -48, 0, 0]] },
  // göğüs dolusu nara
  Nara: { s: 1.35, k: [[0.2, 0, -0.18, 0], [0.38, 0, 0, 0.03], [0.95, 0, -0.03, 0.03]], kd: [[0.2, 7, -10, 0], [0.38, -4, 0, 0], [0.95, -4, 0, 0]], g: [[0.2, 24, 0, 0], [0.38, -18, 0, 0], [0.6, -16, 0, 0], [0.95, -14, 0, 0]], b: [[0.2, 16, 0, 0], [0.38, -22, 0, 0], [0.95, -18, 0, 0]],
    R: [[0.2, -0.12, 1.12, 0.34, 0.3, 0.9, 0.2], [0.38, -0.56, 1.62, 0.06, -0.42, 0.9, 0.05], [0.5, -0.55, 1.6, 0.06, -0.4, 0.91, 0.05], [0.95, -0.55, 1.58, 0.06, -0.42, 0.9, 0.05]],
    L: [[0.2, 0.16, 1.1, 0.36, 0.3, 0, 0.95], [0.38, 0.6, 1.28, 0.08, 0.8, 0, 0.6], [0.95, 0.6, 1.26, 0.08, 0.8, 0, 0.6]],
    aL: [[0.24, 0.13, 0.2, 10, 0, 0], [0.34, 0.2, 0.18, 18, 0.05, 0], [0.42, 0.24, 0.16, 20, 0, 0], [1.05, 0.24, 0.16, 20, 0, 0]] },
  // sıçrayıp yere saplama
  YerVur: { s: 1.2, vur: 0.26, iz: [0.12, 0.36],
    k: [[0.14, 0, 0.16, -0.02], [0.26, 0, -0.32, 0.12], [0.34, 0, -0.38, 0.14], [0.75, 0, -0.36, 0.13]], kd: [[0.14, -8, -10, 0], [0.26, 10, 0, 0], [0.75, 11, 0, 0]], g: [[0.14, -16, -4, 0], [0.26, 24, 0, 0], [0.36, 32, 0, 0], [0.75, 28, 0, 0]], b: [[0.14, -4, 0, 0], [0.3, 18, 0, 0], [0.75, 6, 0, 0]],
    R: [[0.14, -0.16, 1.98, 0.04, -0.05, 0.5, -0.86], [0.2, -0.12, 1.82, 0.36, 0, 0.7, 0.72], [0.26, -0.08, 1.02, 0.6, 0.02, -0.72, 0.7], [0.34, -0.06, 0.78, 0.5, 0.04, -0.82, 0.57], [0.75, -0.06, 0.8, 0.5, 0.04, -0.8, 0.6]],
    L: [[0.14, 0.34, 1.6, 0.2, 0.6, 0.3, 0.74], [0.26, 0.5, 1.02, 0, 0.98, 0, 0.1], [0.75, 0.48, 0.98, 0.04, 0.96, 0, 0.2]],
    aL: [[0.05, 0.13, 0.21, 8, 0, 26], [0.14, 0.14, 0.28, 8, 0.3, 20], [0.24, 0.16, 0.42, 6, 0, 0], [0.82, 0.16, 0.42, 6, 0, 0], [1.02, 0.13, 0.28, 8, 0.05, 0]], aR: [[0.05, -0.17, -0.25, -48, 0, 34], [0.14, -0.16, -0.24, -30, 0.3, 50], [0.24, -0.18, -0.26, -30, 0, 54], [0.82, -0.18, -0.26, -30, 0, 50]] },
});
VUR.kalkan.Infaz = { ...VUR.ikiel.Atil, iki: undefined, L: [[0.13, 0.36, 1.5, 0.16, 0.7, 0.2, 0.68], [0.3, 0.46, 1.08, -0.02, 0.98, 0, 0.1], [0.62, 0.44, 1.04, 0.04, 0.95, 0, 0.25]] };
VUR.kalkan.Guc = VUR.kalkan.Nara;
VUR.cekic = VUR.kalkan;
VUR.asa = {
  // asayı ileri uzatır
  V1: { s: 1.12, vur: 0.3,
    k: [[0.15, 0, -0.05, -0.08], [0.3, 0, -0.09, 0.1], [0.42, 0, -0.1, 0.12], [0.62, 0, -0.09, 0.1]], kd: [[0.15, 0, -36, 0], [0.3, 5, 2, 0], [0.42, 6, 12, 0], [0.62, 5, 8, 0]], g: [[0.15, -4, -22, 0], [0.3, 10, 10, 0], [0.42, 12, 16, 0], [0.62, 10, 12, 0]], b: [[0.15, 0, 2, 0], [0.42, 2, 0, 0]],
    R: [[0.15, -0.44, 1.24, -0.14, -0.12, 0.96, -0.12], [0.3, -0.14, 1.36, 0.52, -0.04, 0.6, 0.8], [0.42, -0.08, 1.36, 0.56, 0, 0.5, 0.86], [0.64, -0.14, 1.32, 0.52, 0, 0.58, 0.81]], L: [[0.15, 0.2, 1.24, 0.38], [0.3, 0.38, 1.2, 0.1], [0.42, 0.44, 1.18, -0.04], [0.64, 0.42, 1.16, 0.02]],
    aL: [[0.08, 0.12, 0.18, 10, 0, 0], [0.18, 0.12, 0.3, 8, 0.05, 0], [0.27, 0.12, 0.36, 8, 0, 0], [0.72, 0.12, 0.36, 8, 0, 0], [0.9, 0.12, 0.26, 10, 0.04, 0]], aR: [[0.16, -0.15, -0.2, -48, 0, 0], [0.34, -0.15, -0.19, -34, 0, 30], [0.7, -0.15, -0.19, -36, 0, 22]] },
  // yandan savurur
  V2: { s: 1.12, vur: 0.3,
    k: [[0.15, 0.02, -0.08, -0.04], [0.3, 0, -0.1, 0.06], [0.44, -0.02, -0.08, 0.07]], kd: [[0.15, 3, 14, 0], [0.3, 4, -12, 0], [0.44, 3, -32, 0], [0.64, 3, -30, 0]], g: [[0.15, 8, 26, 3], [0.3, 7, -4, 0], [0.44, 3, -24, -3], [0.64, 3, -20, -2]], b: [[0.15, 2, -2, 0], [0.44, 0, 2, 0]],
    R: [[0.15, 0.12, 1.3, 0.34, 0.66, 0.68, -0.28], [0.23, 0.02, 1.34, 0.5, 0.52, 0.62, 0.58], [0.3, -0.2, 1.36, 0.54, -0.04, 0.62, 0.78], [0.44, -0.48, 1.34, 0.26, -0.58, 0.66, 0.46], [0.66, -0.48, 1.3, 0.24, -0.5, 0.74, 0.44]], L: [[0.15, 0.34, 1.2, 0.1], [0.3, 0.16, 1.32, 0.5], [0.44, 0.24, 1.26, 0.46], [0.66, 0.24, 1.22, 0.42]],
    aR: [[0.2, -0.15, -0.2, -48, 0, 0], [0.4, -0.16, -0.22, -54, 0, 0]], aL: [[0.15, 0.12, 0.18, 14, 0, 0], [0.34, 0.12, 0.2, 2, 0, 14], [0.7, 0.12, 0.2, 2, 0, 10]] },
  // iki elle yukarıdan indirir
  V3: { s: 1.2, vur: 0.31,
    k: [[0.18, 0, 0, -0.08], [0.31, 0, -0.12, 0.1], [0.44, 0, -0.15, 0.13], [0.7, 0, -0.13, 0.11]], kd: [[0.18, -4, -14, 0], [0.31, 7, 0, 0], [0.46, 9, 4, 0], [0.7, 8, 2, 0]], g: [[0.18, -12, -4, 0], [0.31, 14, 2, 0], [0.46, 20, 4, 0], [0.7, 17, 3, 0]], b: [[0.18, -6, 0, 0], [0.4, 6, 0, 0]],
    R: [[0.18, -0.1, 1.78, 0.06, 0, 0.86, -0.5], [0.25, -0.08, 1.7, 0.34, 0, 0.95, 0.3], [0.31, -0.06, 1.42, 0.54, 0, 0.42, 0.9], [0.44, -0.05, 1.18, 0.54, 0, 0.12, 0.99], [0.7, -0.06, 1.2, 0.52, 0, 0.18, 0.98]], iki: [[0, -0.35, 0], [0.12, -0.35, 1], [0.72, -0.35, 1], [0.92, -0.35, 0]],
    aL: [[0.1, 0.12, 0.18, 10, 0, 0], [0.21, 0.13, 0.32, 8, 0.08, 0], [0.3, 0.13, 0.42, 6, 0, 0], [0.78, 0.13, 0.42, 6, 0, 0], [0.96, 0.12, 0.28, 8, 0.04, 0]], aR: [[0.18, -0.15, -0.21, -46, 0, 8], [0.36, -0.15, -0.2, -34, 0, 34], [0.78, -0.15, -0.2, -36, 0, 24]] },
  // sol avuçtan büyü fırlatır
  Firlat: { s: 1.05, vur: 0.25,
    k: [[0.13, 0, -0.07, -0.08], [0.25, 0, -0.09, 0.1], [0.4, 0, -0.1, 0.11]], kd: [[0.13, 2, 10, 0], [0.25, 4, -30, 0], [0.4, 5, -38, 0], [0.6, 4, -34, 0]], g: [[0.13, 0, 22, 0], [0.25, 8, -18, 0], [0.4, 10, -24, 0], [0.6, 8, -18, 0]], b: [[0.13, 0, -2, 0], [0.4, 0, 2, 0]],
    L: [[0.13, 0.36, 1.26, -0.1], [0.18, 0.32, 1.38, 0.24], [0.25, 0.1, 1.42, 0.64], [0.4, 0.06, 1.42, 0.68], [0.62, 0.12, 1.34, 0.52]], R: [[0.13, -0.38, 1.2, 0.24, 0, 0.9, 0.42], [0.25, -0.5, 1.16, -0.14, -0.2, 0.94, -0.26], [0.62, -0.48, 1.16, -0.06, -0.15, 0.96, -0.2]],
    aL: [[0.07, 0.12, 0.18, 10, 0, 0], [0.17, 0.12, 0.3, 6, 0.05, 0], [0.24, 0.12, 0.38, 4, 0, 0], [0.66, 0.12, 0.38, 4, 0, 0], [0.84, 0.12, 0.26, 8, 0.04, 0]], aR: [[0.13, -0.15, -0.2, -46, 0, 6], [0.3, -0.15, -0.2, -44, 0, 26], [0.66, -0.15, -0.2, -46, 0, 18]] },
  // asanın dibini yere vurur
  Vur: { s: 1.15, vur: 0.24,
    k: [[0.12, 0, 0.01, 0], [0.24, 0, -0.26, 0.04], [0.34, 0, -0.3, 0.05], [0.66, 0, -0.28, 0.05]], kd: [[0.12, -3, -14, 0], [0.24, 7, -8, 0], [0.66, 7, -10, 0]], g: [[0.12, -10, -4, 0], [0.24, 18, 0, 0], [0.36, 22, 0, 0], [0.66, 18, 0, 0]], b: [[0.12, -6, 0, 0], [0.3, 12, 0, 0], [0.66, 4, 0, 0]],
    R: [[0.12, -0.28, 1.52, 0.3, 0, 1, 0.04], [0.24, -0.27, 0.95, 0.38, 0, 1, 0.02], [0.66, -0.27, 0.95, 0.38, 0, 1, 0.02]], L: [[0.12, 0.3, 1.62, 0.18], [0.24, 0.4, 0.86, 0.3], [0.36, 0.5, 0.8, 0.2], [0.66, 0.46, 0.86, 0.2]],
    aL: [[0.14, 0.12, 0.18, 10, 0, 0], [0.24, 0.14, 0.3, 8, 0, 0], [0.74, 0.14, 0.3, 8, 0, 0]], aR: [[0.14, -0.15, -0.2, -46, 0, 10], [0.25, -0.15, -0.26, -30, 0, 50], [0.74, -0.15, -0.26, -30, 0, 48]] },
  // asayı göğe tutup hedefe indirir
  Cagir: { s: 1.3, vur: 0.55,
    k: [[0.3, 0, 0.02, -0.06], [0.42, 0, 0.02, -0.06], [0.55, 0, -0.1, 0.1], [0.8, 0, -0.1, 0.1]], kd: [[0.3, -3, -18, 0], [0.55, 5, 0, 0], [0.8, 5, 2, 0]], g: [[0.3, -13, -4, 0], [0.42, -13, -4, 0], [0.56, 11, 4, 0], [0.8, 10, 4, 0]], b: [[0.3, -18, 0, 0], [0.42, -16, 0, 0], [0.58, 4, 0, 0]],
    R: [[0.28, -0.32, 1.78, 0.08, -0.1, 0.99, -0.08], [0.42, -0.3, 1.8, 0.06, -0.06, 0.98, -0.18], [0.55, -0.12, 1.42, 0.54, 0, 0.55, 0.83], [0.82, -0.12, 1.38, 0.54, 0, 0.56, 0.83]], L: [[0.28, 0.42, 1.7, 0.12], [0.42, 0.4, 1.74, 0.1], [0.56, 0.2, 1.42, 0.58], [0.82, 0.22, 1.36, 0.54]],
    aL: [[0.42, 0.12, 0.18, 10, 0, 0], [0.48, 0.12, 0.28, 8, 0.04, 0], [0.55, 0.12, 0.34, 8, 0, 0], [0.94, 0.12, 0.34, 8, 0, 0], [1.1, 0.12, 0.24, 10, 0.04, 0]], aR: [[0.3, -0.15, -0.2, -46, 0, 14], [0.42, -0.15, -0.2, -46, 0, 16], [0.6, -0.15, -0.2, -36, 0, 28], [0.94, -0.15, -0.2, -38, 0, 22]] },
  // göktaşını çeker gibi iki kolu birden indirir
  Gok: { s: 1.6, vur: 1.05,
    k: [[0.3, 0, 0.03, -0.04], [0.86, 0, 0.04, -0.06], [1.05, 0, -0.2, 0.1], [1.25, 0, -0.18, 0.09]], kd: [[0.3, -4, -8, 0], [0.86, -5, -8, 0], [1.05, 9, 0, 0], [1.25, 8, 0, 0]], g: [[0.3, -14, 0, 0], [0.86, -18, 0, 0], [1.05, 22, 0, 0], [1.25, 18, 0, 0]], b: [[0.3, -26, 0, 0], [0.86, -30, 0, 0], [1.08, 10, 0, 0]],
    R: [[0.3, -0.36, 1.8, 0.14, -0.14, 0.98, 0.05], [0.6, -0.38, 1.84, 0.12, -0.16, 0.98, 0], [0.86, -0.36, 1.86, 0.08, -0.12, 0.96, -0.24], [1.05, -0.16, 1.16, 0.52, 0, 0.48, 0.88], [1.28, -0.18, 1.16, 0.48, 0, 0.56, 0.83]], L: [[0.3, 0.42, 1.78, 0.18], [0.6, 0.44, 1.82, 0.16], [0.86, 0.42, 1.86, 0.12], [1.05, 0.22, 0.98, 0.54], [1.28, 0.24, 1.0, 0.48]],
    aL: [[0.3, 0.12, 0.18, 10, 0, 16], [0.86, 0.12, 0.18, 10, 0, 22], [1.03, 0.13, 0.3, 8, 0, 0], [1.34, 0.13, 0.3, 8, 0, 0]], aR: [[0.3, -0.15, -0.2, -40, 0, 20], [0.86, -0.15, -0.2, -40, 0, 28], [1.05, -0.15, -0.22, -34, 0, 40], [1.34, -0.15, -0.22, -36, 0, 32]] },
  // şifa: kollar yavaşça göğe açılır
  Sifa: { s: 1.35, vur: 0.35, k: [[0.12, 0, -0.1, 0], [0.45, 0, 0.02, 0], [0.85, 0, 0.01, 0]], kd: [[0.12, 4, -12, 0], [0.45, -2, -4, 0], [0.85, -2, -4, 0]], g: [[0.12, 12, 0, 0], [0.45, -12, 0, 0], [0.85, -10, 0, 0]], b: [[0.12, 10, 0, 0], [0.45, -20, 0, 0], [0.85, -16, 0, 0]],
    R: [[0.12, -0.3, 1.08, 0.3, 0, 0.98, 0.2], [0.45, -0.34, 1.56, 0.28, -0.06, 1, 0.02], [0.85, -0.34, 1.54, 0.28, -0.06, 1, 0.02]], L: [[0.12, 0.24, 0.98, 0.36], [0.3, 0.36, 1.36, 0.42], [0.48, 0.46, 1.68, 0.22], [0.85, 0.48, 1.66, 0.2]] },
  // can emme: avuç uzanır, sonra göğse çekilir
  Em: { s: 1.2, vur: 0.25, k: [[0.12, 0, -0.06, -0.06], [0.25, 0, -0.1, 0.1], [0.5, 0, -0.1, 0.08], [0.78, 0, -0.07, -0.05]], kd: [[0.12, 2, 8, 0], [0.25, 4, -32, 0], [0.5, 4, -36, 0], [0.8, 0, -12, 0]], g: [[0.12, 2, 18, 0], [0.25, 10, -20, 0], [0.5, 9, -22, 0], [0.8, -8, 4, 0]], b: [[0.25, 2, 0, 0], [0.8, -6, 0, 0]],
    L: [[0.12, 0.34, 1.24, -0.02], [0.25, 0.08, 1.42, 0.66], [0.5, 0.08, 1.44, 0.67], [0.66, 0.16, 1.4, 0.42], [0.8, 0.16, 1.3, 0.24], [0.95, 0.16, 1.28, 0.26]], R: [[0.12, -0.4, 1.2, 0.2, 0, 0.92, 0.38], [0.25, -0.5, 1.18, -0.1, -0.2, 0.95, -0.2], [0.8, -0.42, 1.26, 0.08, -0.1, 0.98, 0.1]] },
};
VUR.asa.Guc = VUR.asa.Sifa;
VUR.yay = {
  V1: { s: 1.05, vur: 0.3, cek: [[0, 0, 1], [0.07, 0, 1], [0.24, 1, 1], [0.3, 1, 1], [0.312, 0, 0], [1.05, 0, 0]],
    k: [[0.12, 0, -0.05, -0.02], [0.3, 0, -0.06, -0.03], [0.6, 0, -0.05, -0.01]], kd: [[0.12, 1, -58, 0], [0.3, 0, -62, 0], [0.6, 1, -56, 0]], g: [[0.12, 2, -14, 0], [0.3, -3, -18, -2], [0.36, -1, -20, 0], [0.6, 1, -13, 0]], b: [[0.12, 2, 0, 0], [0.6, 1, 0, 0]],
    L: [[0.13, 0.1, 1.38, 0.62, -0.14, 0.99, 0.02, 0, 0, 1], [0.3, 0.07, 1.46, 0.7, -0.12, 0.99, 0, 0, 0.01, 1], [0.35, 0.08, 1.45, 0.71, -0.22, 0.97, 0.05, 0, 0.01, 1], [0.6, 0.11, 1.38, 0.64, -0.26, 0.96, 0.08, 0.03, -0.05, 1]],
    R: [[0.13, -0.02, 1.4, 0.3], [0.3, -0.06, 1.47, 0.04], [0.42, -0.3, 1.5, -0.16], [0.62, -0.24, 1.32, -0.04], [0.85, -0.08, 1.08, 0.14]], DR: [[0, -0.7, -0.6, -0.4], [0.2, -0.8, 0.3, -0.5], [0.45, -0.8, 0.1, -0.5], [0.8, -0.7, -0.6, -0.4]],
    aR: [[0.15, -0.14, -0.24, -76, 0, 0], [0.7, -0.14, -0.24, -76, 0, 0]], aL: [[0.15, 0.1, 0.2, -14, 0, 0], [0.7, 0.1, 0.2, -14, 0, 0]] },
  // diz kırıp yayı yatırarak
  V2: { s: 1.05, vur: 0.3, cek: [[0, 0, 1], [0.07, 0, 1], [0.24, 1, 1], [0.3, 1, 1], [0.312, 0, 0], [1.05, 0, 0]],
    k: [[0.14, 0, -0.2, 0.02], [0.3, 0, -0.24, 0.02], [0.6, 0, -0.2, 0.02]], kd: [[0.12, 3, -58, 0], [0.3, 3, -60, 0], [0.6, 3, -54, 0]], g: [[0.12, 8, -14, 3], [0.3, 6, -18, 4], [0.6, 6, -14, 2]], b: [[0.12, 3, 0, 4], [0.6, 2, 0, 0]],
    L: [[0.13, 0.12, 1.14, 0.64, -0.6, 0.8, 0.02, 0, 0, 1], [0.3, 0.08, 1.22, 0.72, -0.62, 0.78, 0, 0, 0.03, 1], [0.36, 0.09, 1.21, 0.73, -0.7, 0.72, 0.04, 0, 0.03, 1], [0.6, 0.12, 1.16, 0.64, -0.6, 0.8, 0.08, 0.03, -0.05, 1]],
    R: [[0.13, 0, 1.16, 0.3], [0.3, -0.05, 1.23, 0.06], [0.42, -0.3, 1.24, -0.12], [0.62, -0.24, 1.14, 0], [0.85, -0.08, 1.04, 0.14]], DR: [[0, -0.7, -0.6, -0.4], [0.2, -0.85, 0.1, -0.5], [0.45, -0.8, 0, -0.5], [0.8, -0.7, -0.6, -0.4]],
    aL: [[0.05, 0.1, 0.18, -8, 0, 0], [0.12, 0.1, 0.3, -6, 0.04, 0], [0.18, 0.1, 0.38, -6, 0, 0], [0.68, 0.1, 0.38, -6, 0, 0], [0.86, 0.1, 0.26, -8, 0.04, 0]], aR: [[0.16, -0.14, -0.28, -66, 0, 14], [0.68, -0.14, -0.28, -66, 0, 14]] },
};
VUR.yay.V3 = { ...VUR.yay.V1, k: [[0.12, 0, -0.03, -0.1], [0.3, 0, -0.05, -0.14], [0.6, 0, -0.05, -0.08]], g: [[0.12, -2, -14, 0], [0.3, -9, -18, -4], [0.36, -6, -22, 0], [0.6, -1, -13, 0]], aR: [[0.05, -0.14, -0.22, -68, 0, 0], [0.12, -0.14, -0.34, -72, 0.05, 0], [0.18, -0.14, -0.44, -76, 0, 0], [0.7, -0.14, -0.44, -76, 0, 0], [0.88, -0.14, -0.3, -70, 0.04, 0]] };
VUR.yay.Keskin = { ...VUR.yay.V3, vur: 0.25, cek: [[0, 0, 1], [0.05, 0, 1], [0.19, 1.12, 1], [0.25, 1.12, 1], [0.262, 0, 0], [1.05, 0, 0]] };
VUR.yay.Yagmur = { ...VUR.yay.V1, k: [[0.14, 0, -0.08, -0.04], [0.3, 0, -0.1, -0.06], [0.6, 0, -0.08, -0.04]], g: [[0.12, -8, -14, 0], [0.3, -20, -14, -8], [0.36, -18, -16, -6], [0.6, -8, -12, 0]], b: [[0.14, -24, 0, 0], [0.4, -28, 0, 0], [0.7, -6, 0, 0]],
  L: [[0.13, 0.12, 1.6, 0.5, -0.12, 0.76, -0.64, 0, 0.64, 0.76], [0.3, 0.1, 1.86, 0.44, -0.12, 0.62, -0.77, 0, 0.8, 0.6], [0.36, 0.1, 1.87, 0.45, -0.2, 0.62, -0.76, 0, 0.8, 0.6], [0.6, 0.14, 1.6, 0.5, -0.24, 0.8, -0.5, 0.03, 0.5, 0.86]],
  R: [[0.13, -0.02, 1.4, 0.24], [0.3, -0.08, 1.36, 0.02], [0.42, -0.34, 1.3, -0.14], [0.62, -0.26, 1.2, -0.02], [0.85, -0.08, 1.06, 0.14]] };
// geri sıçrarken ok bırakma
VUR.yay.Sicra = { s: 0.85, vur: 0.2, cek: [[0, 0.7, 1], [0.12, 1, 1], [0.2, 1, 1], [0.212, 0, 0], [0.85, 0, 0]],
  k: [[0, 0, -0.16, 0], [0.12, 0, 0.02, -0.04], [0.26, 0, 0, -0.05], [0.36, 0, -0.28, -0.02], [0.5, 0, -0.22, 0]], kd: [[0, 4, -50, 0], [0.16, -14, -56, 0], [0.36, 8, -52, 0]], g: [[0, 8, -12, 0], [0.16, 14, -14, 0], [0.36, 18, -12, 0]], b: [[0, 8, 0, 0], [0.2, 14, 0, 0], [0.5, 4, 0, 0]],
  L: [[0, 0.12, 1.24, 0.62, -0.2, 0.96, 0.2, 0, -0.2, 0.98], [0.16, 0.1, 1.36, 0.68, -0.2, 0.9, 0.38, 0, -0.38, 0.92], [0.4, 0.14, 1.1, 0.58, -0.4, 0.8, 0.4, 0.05, -0.4, 0.9]], R: [[0, -0.03, 1.36, 0.2], [0.2, -0.06, 1.42, 0.04], [0.32, -0.32, 1.4, -0.12], [0.55, -0.12, 1.06, 0.12]], DR: [[0, -0.85, 0.2, -0.5], [0.4, -0.7, -0.6, -0.4]],
  aL: [[0, 0.1, 0.2, -8, 0, 30], [0.14, 0.12, 0.3, -8, 0.3, 30], [0.28, 0.12, 0.26, -8, 0.1, 20], [0.36, 0.12, 0.24, -8, 0, 0]], aR: [[0, -0.14, -0.2, -60, 0, 40], [0.14, -0.14, -0.1, -50, 0.36, 50], [0.28, -0.15, -0.2, -60, 0.12, 30], [0.36, -0.15, -0.26, -66, 0, 14]] };
// tuzağı yere kurar
VUR.yay.Kapan = { s: 1.15, vur: 0.4, k: [[0.3, 0.02, -0.42, 0.1], [0.62, 0.02, -0.42, 0.1]], kd: [[0.3, 12, -14, 0], [0.62, 12, -14, 0]], g: [[0.3, 34, 6, 0], [0.62, 34, 8, 0]], b: [[0.3, 30, 0, 0], [0.62, 20, 0, 0]],
  R: [[0.14, -0.2, 1.0, 0.3], [0.32, -0.04, 0.34, 0.56], [0.45, 0.02, 0.24, 0.6], [0.62, -0.04, 0.3, 0.56]], L: [[0.3, 0.42, 0.72, 0.2, -0.1, 0.5, 0.86, 0.15, -0.86, 0.5], [0.62, 0.42, 0.72, 0.2, -0.1, 0.5, 0.86, 0.15, -0.86, 0.5]],
  aL: [[0.24, 0.12, 0.3, 4, 0, 0], [0.7, 0.12, 0.3, 4, 0, 0]], aR: [[0.26, -0.16, -0.24, -40, 0, 58], [0.7, -0.16, -0.24, -40, 0, 58]] };
VUR.yay.Guc = { s: 1.1, k: [[0.2, 0, -0.18, 0], [0.38, 0, 0, 0.02], [0.8, 0, -0.02, 0.02]], kd: [[0.2, 7, -20, 0], [0.38, -4, -8, 0], [0.8, -4, -8, 0]], g: [[0.2, 22, 0, 0], [0.38, -16, 0, 0], [0.8, -14, 0, 0]], b: [[0.2, 14, 0, 0], [0.38, -18, 0, 0], [0.8, -15, 0, 0]],
  R: [[0.2, -0.08, 1.12, 0.32], [0.38, -0.54, 1.3, 0.04], [0.8, -0.54, 1.28, 0.04]], L: [[0.2, 0.2, 1.1, 0.4, -0.3, 0.9, 0.2, 0.2, 0, 1], [0.38, 0.5, 1.72, 0.14, -0.1, 0.9, 0.3, 0.4, -0.3, 0.86], [0.8, 0.5, 1.7, 0.14, -0.1, 0.9, 0.3, 0.4, -0.3, 0.86]] };


VUR.golem = {
  V1: { s: 1.2, vur: 0.35, k: [[0.2, 0, -0.03, -0.1], [0.35, 0, -0.14, 0.12], [0.43, 0, -0.2, 0.16], [0.66, 0, -0.17, 0.13]], kd: [[0.2, -3, -30, 0], [0.35, 10, 10, 0], [0.43, 14, 22, 0], [0.66, 12, 16, 0]], g: [[0.2, -6, -22, 0], [0.35, 22, 10, 0], [0.43, 30, 22, 0], [0.66, 26, 16, 0]],
    R: [[0.2, -0.62, 1.95, -0.15], [0.28, -0.42, 1.9, 0.5], [0.35, -0.12, 1.1, 0.95], [0.43, 0.04, 0.6, 0.85], [0.66, 0, 0.64, 0.8]], L: [[0.2, 0.7, 1.05, 0.38], [0.37, 0.76, 1.0, -0.15], [0.66, 0.74, 0.95, -0.05]],
    aL: [[0.1, 0.27, 0.16, 14, 0, 0], [0.24, 0.27, 0.36, 12, 0.1, 0], [0.34, 0.27, 0.46, 10, 0, 0], [0.76, 0.27, 0.46, 10, 0, 0], [0.96, 0.27, 0.28, 12, 0.06, 0]], aR: [[0.34, -0.27, -0.18, -22, 0, 0], [0.45, -0.27, -0.18, -20, 0, 24], [0.76, -0.27, -0.18, -20, 0, 18]] },
  V2: { s: 1.2, vur: 0.35, k: [[0.2, 0, -0.06, -0.06], [0.35, 0, -0.1, 0.1], [0.45, 0, -0.12, 0.12], [0.66, 0, -0.1, 0.1]], kd: [[0.2, 2, 26, 0], [0.35, 6, -10, 0], [0.45, 6, -30, 0], [0.66, 6, -26, 0]], g: [[0.2, 6, 26, 0], [0.35, 14, -8, 0], [0.45, 14, -28, 0], [0.66, 13, -22, 0]],
    L: [[0.2, 0.95, 1.5, -0.2], [0.29, 0.55, 1.38, 0.72], [0.35, -0.02, 1.22, 1.0], [0.44, -0.5, 1.08, 0.62], [0.66, -0.45, 1.02, 0.58]], R: [[0.2, -0.5, 1.1, 0.5], [0.4, -0.78, 1.05, -0.1], [0.66, -0.75, 1, 0]],
    aR: [[0.1, -0.27, -0.16, -22, 0, 0], [0.24, -0.27, 0.1, -16, 0.1, 0], [0.34, -0.27, 0.26, -14, 0, 0], [0.76, -0.27, 0.26, -14, 0, 0], [0.96, -0.27, 0, -18, 0.06, 0], [1.12, -0.27, -0.16, -22, 0, 0]] },
  V3: { s: 1.3, vur: 0.4, k: [[0.25, 0, 0.02, -0.08], [0.4, 0, -0.26, 0.14], [0.74, 0, -0.24, 0.12]], kd: [[0.25, -5, 0, 0], [0.4, 12, 0, 0], [0.74, 11, 0, 0]], g: [[0.25, -16, 0, 0], [0.4, 36, 0, 0], [0.74, 33, 0, 0]], b: [[0.25, -10, 0, 0], [0.42, 16, 0, 0], [0.74, 10, 0, 0]],
    R: [[0.25, -0.3, 2.35, 0.05], [0.33, -0.27, 1.85, 0.75], [0.4, -0.24, 0.46, 0.88], [0.74, -0.24, 0.5, 0.82]], L: [[0.25, 0.3, 2.35, 0.05], [0.33, 0.27, 1.85, 0.75], [0.4, 0.24, 0.46, 0.88], [0.74, 0.24, 0.5, 0.82]],
    aL: [[0.24, 0.27, 0.16, 14, 0, 0], [0.32, 0.29, 0.3, 14, 0.06, 0], [0.39, 0.29, 0.34, 14, 0, 0], [0.84, 0.29, 0.34, 14, 0, 0]] },
};

/* ---------- Düşüş, sersemleme, binekte oturuş ---------- */
const DUSUS = {
  // sırtüstü
  Die: { s: 1.2, kal: true,
    k: [[0.12, 0, -0.03, -0.1], [0.35, 0, -0.28, -0.22], [0.6, 0, -0.7, -0.42], [0.72, 0, -0.8, -0.48], [0.82, 0, -0.765, -0.48], [0.92, 0, -0.8, -0.48]],
    kd: [[0.12, -8, -14, 0], [0.35, -22, -10, 4], [0.6, -66, -8, 6], [0.74, -88, -6, 6]],
    g: [[0.12, -16, -8, 0], [0.35, -6, 0, 6], [0.6, 8, 4, 8], [0.74, -2, 6, 4], [0.84, 3, 6, 4], [0.95, 0, 6, 4]],
    b: [[0.12, -14, 0, 0], [0.35, -10, 10, 0], [0.6, -44, 14, 0], [0.76, -84, 20, 0], [1.2, -84, 30, 0]],
    R: [[0.12, -0.52, 1.3, 0.1, -0.5, 0.6, 0.6], [0.35, -0.62, 1.1, -0.1, -0.8, 0.2, 0.5], [0.6, -0.66, 0.5, -0.6, -0.9, -0.1, 0.3], [0.74, -0.62, 0.09, -0.85, -0.93, -0.03, 0.35]],
    L: [[0.12, 0.5, 1.36, 0.1, 0.7, 0.2, 0.7], [0.35, 0.6, 1.2, -0.1, 0.8, 0.4, 0.4], [0.6, 0.6, 0.55, -0.7, 0.35, 0.9, 0.2], [0.74, 0.56, 0.11, -0.9, 0.2, 0.97, 0.1]],
    aL: [[0.2, 0.13, 0.21, 8, 0, 0], [0.4, 0.16, 0.3, 14, 0.02, -8], [0.62, 0.2, 0.4, 22, 0.05, -34], [0.76, 0.2, 0.36, 28, 0, -68]],
    aR: [[0.2, -0.17, -0.25, -50, 0, 10], [0.45, -0.17, -0.1, -30, 0.03, 0], [0.7, -0.18, 0.02, -18, 0, 0]] },
  // dizüstü, sonra yüzüstü
  Die2: { s: 1.35, kal: true,
    k: [[0.15, 0, -0.06, 0.04], [0.42, 0, -0.46, 0.06], [0.62, 0, -0.48, 0.08], [0.95, 0, -0.8, 0.22]],
    kd: [[0.15, 6, -14, 0], [0.42, 4, -6, 0], [0.62, 12, 0, 0], [0.95, 84, 6, 4]],
    g: [[0.15, 14, -6, 0], [0.42, 10, 4, 0], [0.62, 26, 6, 4], [0.95, 2, 4, 0], [1.04, -5, 4, 0], [1.16, 0, 4, 0]],
    b: [[0.15, 18, 0, 0], [0.42, 26, 0, 0], [0.62, 40, 10, 0], [0.95, 78, 46, 0], [1.35, 80, 52, 0]],
    R: [[0.15, -0.3, 1.05, 0.2, -0.2, 0.2, 0.95], [0.42, -0.36, 0.7, 0.12, -0.4, -0.3, 0.85], [0.62, -0.36, 0.5, 0.24, -0.6, -0.2, 0.8], [0.95, -0.44, 0.07, 0.62, -0.72, -0.02, 0.7]],
    L: [[0.15, 0.12, 1.12, 0.26, 0.3, 0, 0.95], [0.42, 0.14, 0.92, 0.28, 0.4, 0.2, 0.9], [0.62, 0.24, 0.6, 0.4, 0.4, 0.5, 0.75], [0.95, 0.42, 0.1, 0.72, 0.2, 0.95, 0.2]],
    aL: [[0.15, 0.13, 0.15, 8, 0, 10], [0.42, 0.14, -0.34, 6, 0, 78], [0.62, 0.14, -0.34, 6, 0, 80], [0.95, 0.13, -0.46, 4, -0.05, 96]],
    aR: [[0.15, -0.16, -0.24, -40, 0, 24], [0.42, -0.14, -0.36, -8, 0, 78], [0.62, -0.14, -0.36, -8, 0, 80], [0.95, -0.14, -0.5, -8, -0.05, 96]] },
};
const sersem = (B, N) => ({
  s: 1.9, dongu: true, fps: 20,
  k: [[0, ...N.k]], aR: [[0, ...N.aR]], aL: [[0, ...N.aL]], kd: [[0, 4, -10, 0]], iki: [[0, -0.17, 0]],
  R: [[0, B.R[0], 0.94, 0.16, ...(B.R.length > 3 ? [-0.25, -0.45, 0.86] : [])]], L: [[0, 0.3, 0.96, 0.2, ...B.L.slice(3)]],
  ek(p, t) {
    const u = (t / 1.9) * TAU, s = sin(u), c = cos(u);
    p.k = [p.k[0] + c * 0.045, p.k[1] - 0.02 + s * 0.012, p.k[2] + s * 0.03];
    p.kd = [p.kd[0] + s * 3, p.kd[1], -c * 4];
    p.g = [15 + s * 7, c * 9, c * 7];
    p.b = [26 + s * 7, c * 16, c * 11];
  },
});
const BINEK = { s: 2.6, dongu: true, fps: 15 };

const STIL = { guardian: "golem", goblin: "cekic", orc: "ikiel", warrior: "kalkan", soldier: "kalkan", captain: "kalkan", skeleton: "kalkan", ninja: "cift", yalaz: "ikiel", mage: "asa", shaman: "asa", archer: "yay", scout: "yay", npc_smith: "cekic", npc_healer: "bos", npc_merchant: "bos", npc_trainer: "bos" };
export const stilAl = (model) => STIL[model?.replace(/_k$/, "")];
const setler = new Map();
const setKur = (S, stil) => {
  const an = stil + S.olcek.toFixed(2);
  if (setler.has(an)) return setler.get(an);
  const { tur, nobet, rahat } = DURUS[stil], l = {};
  const ekle = (k) => (l[k.name] = k);
  ekle(nefesli(S, "Idle", tur, rahat, 6.4));
  ekle(nefesli(S, "Nobet", tur, nobet, 2.6, { bak: 3, guc: 1.5, kisa: true }));
  ekle(kosuKlip(S, "Run", tur, rahat, true, KOSU[stil]));
  ekle(kosuKlip(S, "Walk", tur, rahat, false, YURU[stil]));
  for (const [ad, D] of Object.entries(VUR[stil] ?? {})) ekle(klip(S, ad, tur, D, nobet));
  if (stil !== "golem") for (const [ad, D] of Object.entries(DUSUS)) ekle(klip(S, ad, tur, { ...D, iki: nobet.iki && [[0, ...nobet.iki], [0.2, nobet.iki[0], 0]] }, nobet));
  ekle(klip(S, "Stun", tur, sersem(rahat, nobet), rahat));
  ekle(nefesli(S, "Bin", tur, { ...nobet, k: [0, 0, 0], kd: [2, 0, 0], g: [6, 0, 0], b: [2, 0, 0], iki: undefined, L: stil === "yay" || nobet.L.length > 3 ? nobet.L : [0.1, 1.08, 0.36] }, BINEK.s, { bak: 8, guc: 1.2 }));
  if (l.V1) (l.Attack = l.V1), (l.Cast = l.Guc ?? l.V1), (l.Windup = l.V1);
  setler.set(an, l);
  return l;
};
/* Köylülerin kendi bekleyişi: şifacı ellerini kavuşturur, tüccar anlatır, eğitmen kollarını bağlar */
const KISI = {
  npc_healer: { R: [-0.05, 1.05, 0.27], L: [0.05, 1.02, 0.28], el: 0.012 },
  npc_trainer: { R: [0.13, 1.25, 0.2], L: [-0.14, 1.2, 0.23], g: [-2, 2, 2], DR: [-0.7, -0.7, 0.1], DL: [0.7, -0.7, 0.1], el: 0.006 },
  npc_merchant: { L: [0.24, 1.03, 0.04], DL: [1, -0.1, -0.35], anlat: true },
};
const kisiKur = (S, model) => {
  const a = KISI[model.replace(/_k$/, "")];
  if (!a || setler.has(model)) return setler.get(model);
  const { tur, rahat } = DURUS.bos, B = { ...rahat, ...a }, n = 10, sure = 6, D = nefes(B, sure, { bak: 10 });
  const el = (y) => Array.from({ length: n }, (_, i) => {
    const u = (i / n) * TAU, [x, yy, z] = B[y], h = a.el ?? 0.008;
    if (a.anlat && y === "R") return [(i / n) * sure, -0.27 - 0.07 * sin(u * 2), 1.1 + 0.09 * sin(u * 3 + 1) + 0.05 * sin(u), 0.32 + 0.06 * sin(u * 2 + 2)];
    return [(i / n) * sure, x, yy + sin(u * 2 - 0.7) * h, z + sin(u * 2) * h * 0.6];
  });
  (D.R = el("R")), (D.L = el("L"));
  for (const k of ["DR", "DL"]) if (a[k]) D[k] = [[0, ...a[k]]];
  const k = klip(S, "Idle", tur, D, B);
  setler.set(model, k);
  return k;
};
sar(E.Art, "Clips", (eski, model) => {
  const d = eski(model);
  if (d.$hareket === undefined) {
    d.$hareket = "";
    const stil = stilAl(model), S = stil && iskeletAl(model);
    if (HAYVAN[model]) {
      const l = setKur4(model);
      if (l.V1) (d.$hareket = "hayvan"), Object.entries(l).forEach(([ad, k]) => d.set_Item(ad, k));
    } else if (S) {
      d.$hareket = stil;
      for (const [ad, k] of Object.entries(setKur(S, stil))) d.set_Item(ad, k);
      const k = kisiKur(S, model);
      if (k) d.set_Item("Idle", k);
    }
  }
  return d;
});

/* ---------- Dört ayaklılar: kurt, domuz, tilki ---------- */
const ZINCIR = [["body", null], ["chest", "body"], ["neck", "chest"], ["head", "neck"], ["jaw", "head"], ["tail1", "body"], ["tail2", "tail1"]];
const BACAK4 = [["oL", "fup", "flow", "L", "chest", -1], ["oR", "fup", "flow", "R", "chest", -1], ["aL", "bup", "blow", "L", "body", 1], ["aR", "bup", "blow", "R", "body", 1]];
const iskelet4 = (model) => {
  const sahne = assets.models[model]?.scene;
  if (!sahne) return null;
  sahne.updateMatrixWorld(true);
  const S = { w: {}, wp: {}, b: {} };
  const al = (ad) => {
    const o = sahne.getObjectByName(ad);
    if (o) (S.w[ad] = o.getWorldQuaternion(new T.Quaternion())), (S.wp[ad] = o.getWorldPosition(v3()));
    return o;
  };
  for (const [ad] of ZINCIR) if (!al(ad)) return null;
  for (const [k, u, l, y] of BACAK4) {
    if (!al(u + y) || !al(l + y)) return null;
    const a = S.wp[u + y], b = S.wp[l + y], d = v3(0, 1, 0).applyQuaternion(S.w[l + y]), L2 = (b.y / -d.y) * 0.985;
    S.b[k] = { L1: a.distanceTo(b), L2, x: b.x + d.x * L2, z: b.z + d.z * L2 - (u === "fup" ? 0.045 : 0), h: a.y, z0: a.z };
  }
  S.boy = S.wp.chest.y;
  return S;
};
/** Duruşu çözer: gövde zinciri dönüşlerle, ayaklar yer hedefleriyle */
const coz4 = (S, p) => {
  const Q = {}, P = {}, L = {}, D = {};
  const bag = (ad, ana, e) => {
    D[ad] = ana ? D[ana].clone().multiply(euler(e)) : euler(e);
    P[ad] = ana ? S.wp[ad].clone().sub(S.wp[ana]).applyQuaternion(D[ana]).add(P[ana]) : S.wp[ad].clone().add(v3(...p.k));
    Q[ad] = D[ad].clone().multiply(S.w[ad]);
    L[ad] = ana ? Q[ana].clone().invert().multiply(Q[ad]) : Q[ad].clone();
  };
  bag("body", null, p.kd);
  bag("chest", "body", p.g);
  bag("neck", "chest", p.n);
  bag("head", "neck", p.h);
  bag("jaw", "head", [p.c[0], 0, 0]);
  bag("tail1", "body", p.t);
  bag("tail2", "tail1", [p.t[0] * 0.7, p.t[1] * 0.9, 0]);
  for (const [k, u, l, y, ana, yon] of BACAK4) {
    const B = S.b[k], up = u + y, lo = l + y, h = S.wp[up].clone().sub(S.wp[ana]).applyQuaternion(D[ana]).add(P[ana]);
    const [dx, dz, ku] = p[k], ay = v3(B.x + dx, 0.015 + ku, B.z + dz), d = ay.clone().sub(h), a = B.L1, b = B.L2, m = kis(d.length(), Math.abs(a - b) + 0.03, (a + b) * 0.995);
    d.normalize();
    const n = v3(0, 0, yon).applyQuaternion(D[ana]);
    n.addScaledVector(d, -n.dot(d)).normalize();
    const x = (a * a - b * b + m * m) / (2 * m), yk = Math.sqrt(Math.max(0, a * a - x * x)), diz = h.clone().addScaledVector(d, x).addScaledVector(n, yk), uc = h.clone().addScaledVector(d, m);
    const X = (yon > 0 ? n.clone().cross(d) : d.clone().cross(n)).normalize(), Y1 = diz.clone().sub(h).normalize(), Y2 = uc.clone().sub(diz).normalize();
    Q[up] = taban(X, Y1, X.clone().cross(Y1));
    Q[lo] = taban(X, Y2, X.clone().cross(Y2));
    L[up] = Q[ana].clone().invert().multiply(Q[up]);
    L[lo] = Q[up].clone().invert().multiply(Q[lo]);
  }
  return { L, P };
};
const KN4 = { k: 3, kd: 3, g: 3, n: 3, h: 3, c: 1, t: 2, oL: 3, oR: 3, aL: 3, aR: 3 };
const klip4 = (S, ad, D, B) => {
  const sure = D.s, dongu = !!D.dongu, N = Math.max(2, Math.round(sure * (D.fps ?? 36)) + 1), c = {};
  for (const k in KN4) {
    const b = B[k] ?? new Array(KN4[k]).fill(0);
    let r = D[k] ?? [[0, ...b]];
    if (!dongu && D[k]) {
      r = r.slice();
      if (r[0][0] > 1e-4) r.unshift([0, ...b]);
      if (r[r.length - 1][0] < sure - 1e-4 && !D.kal) r.push([sure, ...b]);
    }
    c[k] = kanal(r, KN4[k], sure, dongu);
  }
  const adlar = [...ZINCIR.map((q) => q[0]), ...BACAK4.flatMap(([, u, l, y]) => [u + y, l + y])], iz = {}, zaman = new Float32Array(N), kp = new Float32Array(N * 3);
  for (const a of adlar) iz[a] = new Float32Array(N * 4);
  for (let i = 0; i < N; i++) {
    const t = (i / (N - 1)) * sure, p = {};
    for (const k in KN4) p[k] = c[k](t);
    D.ek?.(p, t, S);
    const r = coz4(S, p);
    zaman[i] = t;
    r.P.body.toArray(kp, i * 3);
    for (const a of adlar) {
      const q = r.L[a], d = iz[a], j = i * 4;
      if (i && d[j - 4] * q.x + d[j - 3] * q.y + d[j - 2] * q.z + d[j - 1] * q.w < 0) q.set(-q.x, -q.y, -q.z, -q.w);
      q.toArray(d, j);
    }
  }
  const tr = [new T.VectorKeyframeTrack("body.position", zaman, kp)];
  for (const a of adlar) tr.push(new T.QuaternionKeyframeTrack(a + ".quaternion", zaman, iz[a]));
  return { name: ad, length: sure, $clip: new T.AnimationClip(ad, sure, tr), D };
};
/** Koşu: arka ayaklar iter, gövde açılıp toplanır. tir: tırıs mı dört nala mı */
const kosu4 = (S, a) => {
  const f = a.faz, hiz = a.hiz, B = S.b, D = { s: a.s, dongu: true, fps: 40, hiz: a.hiz }, al = a.alcal * S.boy;
  D.ek = (p, t) => {
    const u = (t / a.s) % 1, TU = u * TAU;
    const sl = a.dal ? 1 : 0, ac = cos(TU - 2.4); // +1: gövde açık, -1: toplu
    p.k = [0, -al + (sl ? sin(TU - 0.4) * 0.05 * S.boy : -cos(TU * 2) * 0.018 * S.boy), 0];
    p.kd = [sl ? sin(TU + 0.5) * 7 : 0, 0, sl ? 0 : sin(TU) * 3];
    p.g = [sl ? -ac * 13 : 0, sl ? 0 : sin(TU) * 4, 0];
    p.n = [(a.boyun ?? 0) + (sl ? ac * 7 - sin(TU + 0.5) * 6 : sin(TU * 2) * 2), 0, 0];
    p.h = [(a.bas ?? 0) + (sl ? ac * 4 : 0), 0, 0];
    p.c = [a.agiz ?? 0];
    p.t = [(a.kuyruk ?? 0) + sin(TU - 1) * (sl ? 14 : 5), sin(TU + 0.6) * (sl ? 5 : 12)];
    for (const [k] of BACAK4) {
      const b = B[k], arka = k[0] === "a", v = (((u - f[k]) % 1) + 1) % 1, boy = b.h - al, L = (b.L1 + b.L2) * 0.985, er = Math.min(hiz * a.s * 0.5, Math.sqrt(Math.max(0.01, L * L - boy * boy)) * (a.er ?? 0.95) + (sl ? 0.05 : 0));
      const bas = kis((2 * er) / (hiz * a.s), 0.12, 0.64), m = b.z0 - b.z; // ayağın omuz altına göre kayması
      let z, y;
      if (v < bas) (z = er - (v / bas) * 2 * er), (y = 0);
      else {
        const w = (v - bas) / (1 - bas), g = w * w * (3 - 2 * w);
        z = -er - (sl ? 0.1 : 0.02) * S.boy * sin(Math.min(1, w * 2.2) * Math.PI) + 2 * er * g + (sl ? 0.12 * S.boy * sin(Math.max(0, w * 1.6 - 0.6) * Math.PI) : 0);
        y = sin(Math.PI * Math.pow(w, 0.8)) * (sl ? 0.3 : 0.14) * S.boy * (arka ? 0.85 : 1);
      }
      p[k] = [k.endsWith("L") ? -0.02 : 0.02, m + z, y];
    }
  };
  return D;
};
const HAYVAN = {
  wolf: {
    // bekleme: nefes, baş çevirme, kuyruk
    Idle: { s: 5.6, dongu: true, fps: 15, ek(p, t) { const u = (t / 5.6) * TAU, n = sin(u * 3); p.k = [sin(u) * 0.012, -0.03 + n * 0.004, 0]; p.g = [n * 0.8, sin(u) * 2, 0]; p.n = [2 + n * 1.5 + 7 * sin(u + 1), 13 * sin(u + 0.4) + 5 * sin(2 * u), 0]; p.h = [-2 + 4 * sin(u + 1), 9 * sin(u + 0.7), 5 * sin(2 * u + 1)]; p.c = [4 + 3 * sin(u * 3)]; p.t = [6 + 3 * sin(u * 2), 16 * sin(u * 2 + 0.6)]; } },
    // tehdit: baş aşağıda, dişler açık
    Nobet: { s: 1.9, dongu: true, fps: 20, ek(p, t) { const u = (t / 1.9) * TAU, n = sin(u * 2); p.k = [sin(u) * 0.018, -0.1 + n * 0.006, -0.03]; p.kd = [3, sin(u) * 3, 0]; p.g = [5 + n, -sin(u) * 5, 0]; p.n = [30 + n * 2, sin(u) * 7, 0]; p.h = [-18 + n * 1.5, sin(u) * 6, 4 * sin(u + 1)]; p.c = [15 + 4 * sin(u * 2 + 1)]; p.t = [-6, 9 * sin(u * 2)]; p.oL = [0.02, 0.05, 0]; p.oR = [-0.02, -0.03, 0]; p.aL = [0.03, -0.05, 0]; p.aR = [-0.03, 0.04, 0]; } },
    Run: { s: 0.46, hiz: 6, dal: true, alcal: 0.07, faz: { aL: 0, aR: 0.13, oL: 0.44, oR: 0.58 }, boyun: 26, bas: -10, agiz: 10, kuyruk: 34 },
    Walk: { s: 0.86, hiz: 1.7, alcal: 0.04, er: 0.8, faz: { aL: 0, oL: 0.25, aR: 0.5, oR: 0.75 }, boyun: 14, bas: -6, agiz: 4, kuyruk: 4 },
    // atılıp ısırır
    V1: { s: 0.78, vur: 0.26, k: [[0.14, 0, -0.17, -0.2], [0.26, 0, 0, 0.36], [0.36, 0, -0.06, 0.34], [0.52, 0, -0.1, 0.12]], kd: [[0.14, 6, 0, 0], [0.24, -13, 0, 0], [0.36, 3, 0, 0]], g: [[0.14, 12, 0, 0], [0.26, -8, 0, 0], [0.38, 6, 0, 0]],
      n: [[0.14, -14, 0, 0], [0.25, 34, 0, 0], [0.36, 40, 0, 0], [0.55, 26, 0, 0]], h: [[0.14, 8, 0, 0], [0.22, -30, 0, 0], [0.28, -4, 0, 0], [0.5, -14, 0, 0]], c: [[0.12, 16], [0.22, 46], [0.285, 2], [0.4, 4]], t: [[0.14, -14, 0], [0.28, 30, 0]],
      oL: [[0.14, 0.02, 0.06, 0], [0.22, 0, 0.36, 0.2], [0.31, 0, 0.42, 0], [0.5, 0, 0.42, 0], [0.62, 0, 0.2, 0.06]], oR: [[0.14, -0.02, 0, 0], [0.23, 0, 0.3, 0.17], [0.33, 0, 0.36, 0], [0.53, 0, 0.36, 0], [0.66, 0, 0.14, 0.06]], aL: [[0.15, 0.02, -0.04, 0], [0.24, 0.02, -0.08, 0], [0.34, 0.02, 0.12, 0.08], [0.42, 0.02, 0.2, 0], [0.6, 0.02, 0.1, 0.04]], aR: [[0.15, -0.02, 0.02, 0], [0.26, -0.02, -0.02, 0], [0.37, -0.02, 0.16, 0.08], [0.45, -0.02, 0.24, 0], [0.62, -0.02, 0.1, 0.04]] },
    // yandan kapıp silkeler
    V2: { s: 0.82, vur: 0.25, k: [[0.13, -0.05, -0.13, -0.12], [0.25, 0.05, -0.06, 0.24], [0.4, 0, -0.1, 0.2]], kd: [[0.13, 4, -14, 0], [0.26, -3, 10, 0], [0.42, 2, -4, 0]], g: [[0.13, 6, -12, 0], [0.26, 2, 14, 0], [0.42, 5, -4, 0]],
      n: [[0.13, 6, -30, 0], [0.25, 34, 24, 0], [0.33, 34, -14, 0], [0.41, 34, 16, 0], [0.5, 32, -6, 0]], h: [[0.13, -4, -24, -14], [0.24, -16, 22, 24], [0.33, -10, -22, -26], [0.41, -10, 20, 22], [0.5, -12, -6, 0]], c: [[0.12, 26], [0.21, 48], [0.265, 6], [0.5, 8]], t: [[0.13, 4, -22], [0.27, 10, 24], [0.42, 6, -12]],
      oL: [[0.14, 0.02, 0.04, 0], [0.2, 0.06, 0.16, 0.12], [0.27, 0.08, 0.28, 0], [0.55, 0.08, 0.28, 0], [0.67, 0.04, 0.14, 0.05]], oR: [[0.14, -0.02, 0, 0], [0.5, -0.04, 0.06, 0]] },
    // şahlanıp iki pençeyle iner
    V3: { s: 0.92, vur: 0.3, k: [[0.12, 0, -0.16, -0.1], [0.24, 0, 0.12, 0.1], [0.32, 0, -0.04, 0.26], [0.5, 0, -0.1, 0.14]], kd: [[0.12, 8, 0, 0], [0.23, -40, 0, 0], [0.33, 4, 0, 0], [0.5, 3, 0, 0]], g: [[0.12, 8, 0, 0], [0.23, -12, 0, 0], [0.34, 10, 0, 0]],
      n: [[0.12, 0, 0, 0], [0.23, 34, 0, 0], [0.34, 36, 0, 0]], h: [[0.12, 0, 0, 0], [0.24, -6, 0, 0], [0.34, -12, 0, 0]], c: [[0.12, 14], [0.24, 40], [0.36, 20]], t: [[0.12, -10, 0], [0.24, 24, 0], [0.36, -6, 0]],
      oL: [[0.12, 0.02, 0.04, 0], [0.23, 0.02, 0.44, 0.62], [0.32, 0.04, 0.4, 0], [0.6, 0.04, 0.4, 0], [0.75, 0.02, 0.18, 0.06]], oR: [[0.12, -0.02, 0, 0], [0.24, -0.02, 0.4, 0.56], [0.335, -0.04, 0.36, 0], [0.6, -0.04, 0.36, 0], [0.78, -0.02, 0.14, 0.06]] },
    // yana devrilir
    Die: { s: 1.05, kal: true, k: [[0.12, 0, 0.02, -0.06], [0.34, 0.04, -0.3, 0], [0.55, 0.16, -0.55, 0.02], [0.64, 0.18, -0.525, 0.02], [0.72, 0.18, -0.55, 0.02]], kd: [[0.12, -8, 0, 0], [0.34, 6, -4, -26], [0.55, 0, -10, -84], [0.72, 0, -10, -86]], g: [[0.12, -8, 0, 0], [0.4, 6, 6, 0], [0.72, 2, 8, 0]],
      n: [[0.12, -24, 10, 0], [0.4, 10, 10, 0], [0.62, 16, 16, 0], [0.8, 20, 12, 0]], h: [[0.12, -20, 0, 0], [0.4, 10, 0, 0], [0.8, 16, 10, 0]], c: [[0.12, 40], [0.5, 12], [0.9, 22]], t: [[0.12, 20, 0], [0.6, 0, 14], [0.9, 8, 20]],
      oL: [[0.14, 0, 0.12, 0.1], [0.34, -0.06, 0.12, 0], [0.56, -0.62, 0.2, 0.42], [0.68, -0.6, 0.14, 0.3], [0.8, -0.6, 0.12, 0.27]], oR: [[0.14, 0, 0.06, 0.04], [0.34, 0.02, 0.06, 0], [0.56, -0.36, 0.26, 0.05], [0.75, -0.36, 0.24, 0.02]], aL: [[0.34, -0.04, 0.02, 0], [0.56, -0.6, -0.06, 0.4], [0.68, -0.58, 0, 0.28], [0.8, -0.58, 0, 0.25]], aR: [[0.34, 0.02, 0.02, 0], [0.56, -0.34, -0.12, 0.04], [0.75, -0.34, -0.1, 0.02]] },
    Stun: { s: 1.7, dongu: true, fps: 20, ek(p, t) { const u = (t / 1.7) * TAU, s = sin(u), c = cos(u); p.k = [s * 0.04, -0.09, 0]; p.kd = [2, 0, s * 6]; p.g = [4, s * 6, 0]; p.n = [36 + c * 6, s * 18, 0]; p.h = [6 + c * 5, s * 10, c * 16]; p.c = [12]; p.t = [-10, s * 8]; } },
  },
};
HAYVAN.tilki = { ...HAYVAN.wolf, Run: { ...HAYVAN.wolf.Run, s: 0.42, boyun: 22, bas: -8, agiz: 3, kuyruk: 30 }, Idle: { ...HAYVAN.wolf.Idle, ek(p, t) { HAYVAN.wolf.Idle.ek(p, t); p.c = [0]; p.t = [14 + p.t[0], p.t[1] * 1.2]; p.n[0] -= 5; } } };
HAYVAN.boar = {
  Idle: { s: 5.2, dongu: true, fps: 15, ek(p, t) { const u = (t / 5.2) * TAU, n = sin(u * 3), e = yum(0.35, 0.8, sin(u + 0.5)); p.k = [sin(u) * 0.01, -0.008 + n * 0.003, 0]; p.g = [n * 0.7 + e * 3, sin(u) * 1.5, 0]; p.n = [e * 22 + n, 9 * sin(u) + e * 5 * sin(u * 9), 0]; p.h = [e * 12, 6 * sin(u + 0.6), 0]; p.c = [e * 5]; p.t = [4, 26 * sin(u * 5)]; } },
  Nobet: { s: 1.5, dongu: true, fps: 20, ek(p, t) { const u = (t / 1.5) * TAU, n = sin(u * 2), k = Math.max(0, sin(u)); p.k = [0, -0.06 + n * 0.006, -0.03]; p.kd = [4, 0, 0]; p.g = [6 + n, sin(u) * 3, 0]; p.n = [18 + n * 2, sin(u) * 6, 0]; p.h = [10, 0, sin(u) * 6]; p.c = [6 + n * 3]; p.t = [10, 12 * sin(u * 3)]; p.oR = [0, -0.1 * k, 0.07 * Math.max(0, sin(u * 2)) * k]; } },
  Run: { s: 0.4, hiz: 5.2, dal: true, alcal: 0.09, faz: { aL: 0, aR: 0.14, oL: 0.45, oR: 0.6 }, boyun: 4, bas: 4, agiz: 5, kuyruk: 40 },
  Charge: { s: 0.34, hiz: 7.5, dal: true, alcal: 0.12, faz: { aL: 0, aR: 0.12, oL: 0.46, oR: 0.58 }, boyun: 24, bas: 12, agiz: 8, kuyruk: 50 },
  Walk: { s: 0.62, hiz: 1.7, alcal: 0.04, er: 0.85, faz: { aL: 0, oL: 0.25, aR: 0.5, oR: 0.75 }, boyun: 8, bas: 4, kuyruk: 6 },
  // dişleriyle aşağıdan yukarı savurur
  V1: { s: 0.8, vur: 0.26, k: [[0.14, 0, -0.1, -0.16], [0.26, 0, 0, 0.28], [0.36, 0, 0, 0.26], [0.55, 0, -0.04, 0.1]], kd: [[0.14, 8, 0, 0], [0.28, -9, 0, 0], [0.42, -2, 0, 0]], g: [[0.14, 12, 0, 0], [0.28, -8, 0, 0], [0.42, 2, 0, 0]], n: [[0.15, 30, 0, 0], [0.23, 22, 0, 0], [0.31, -16, 0, 0], [0.46, -4, 0, 0]], h: [[0.15, 16, 0, 0], [0.3, -14, 6, 8], [0.48, -2, 0, 0]], c: [[0.14, 4], [0.27, 18], [0.45, 4]],
    oL: [[0.14, 0, 0.03, 0], [0.22, 0, 0.2, 0.12], [0.31, 0, 0.26, 0], [0.5, 0, 0.26, 0], [0.63, 0, 0.12, 0.05]], oR: [[0.14, 0, 0, 0], [0.24, 0, 0.16, 0.1], [0.33, 0, 0.22, 0], [0.52, 0, 0.22, 0], [0.66, 0, 0.1, 0.05]] },
  // yana kafa atar
  V2: { s: 0.8, vur: 0.26, k: [[0.14, -0.04, -0.08, -0.08], [0.26, 0.05, -0.03, 0.16], [0.42, 0.02, -0.03, 0.12]], kd: [[0.14, 5, -12, 0], [0.28, 0, 12, 0], [0.44, 0, 4, 0]], g: [[0.14, 8, -14, 0], [0.28, 0, 16, 0], [0.44, 2, 5, 0]], n: [[0.14, 22, -28, 0], [0.24, 8, 14, 0], [0.31, -10, 34, 0], [0.48, 0, 12, 0]], h: [[0.14, 10, -20, -10], [0.3, -10, 26, 24], [0.48, 0, 8, 6]], c: [[0.26, 14], [0.45, 3]],
    oL: [[0.14, 0, 0.02, 0], [0.21, 0.04, 0.1, 0.1], [0.28, 0.07, 0.16, 0], [0.55, 0.07, 0.16, 0], [0.68, 0.03, 0.08, 0.04]] },
  Die: { ...HAYVAN.wolf.Die, n: [[0.12, -8, 8, 0], [0.4, 8, 8, 0], [0.62, 6, 10, 0]], h: [[0.12, -6, 0, 0], [0.4, 6, 0, 0], [0.8, 8, 6, 0]], k: [[0.12, 0, 0.02, -0.06], [0.34, 0.03, -0.2, 0], [0.55, 0.12, -0.38, 0.02], [0.64, 0.14, -0.36, 0.02], [0.72, 0.14, -0.38, 0.02]],
    oL: [[0.14, 0, 0.1, 0.08], [0.34, -0.04, 0.08, 0], [0.56, -0.5, 0.14, 0.44], [0.68, -0.5, 0.1, 0.34], [0.8, -0.5, 0.08, 0.31]], oR: [[0.14, 0, 0.05, 0.04], [0.34, 0.02, 0.04, 0], [0.56, -0.26, 0.18, 0.05], [0.75, -0.26, 0.16, 0.03]], aL: [[0.34, -0.03, 0.02, 0], [0.56, -0.5, -0.05, 0.42], [0.68, -0.48, 0, 0.32], [0.8, -0.48, 0, 0.29]], aR: [[0.34, 0.02, 0.02, 0], [0.56, -0.24, -0.1, 0.05], [0.75, -0.24, -0.08, 0.03]] },
  Stun: HAYVAN.wolf.Stun,
};
const setKur4 = (model) => {
  if (setler.has(model)) return setler.get(model);
  const S = iskelet4(model), l = {};
  if (S) {
    const D = HAYVAN[model], B = {};
    if (D.Nobet) D.Nobet.ek((Object.assign(B, Object.fromEntries(Object.entries(KN4).map(([k, n]) => [k, new Array(n).fill(0)])))), 0);
    for (const [ad, q] of Object.entries(D)) l[ad] = klip4(S, ad, q.faz ? kosu4(S, q) : q, B);
    (l.Attack = l.V1), (l.Windup = l.V1);
  }
  setler.set(model, l);
  return l;
};

/* ---------- Hangi hareket ne zaman ---------- */
const YETENEK = {
  shield_bash: "Darbe", whirlwind: "Kasirga", war_cry: "Nara", unbroken: "YerVur", blood_rage: "V4", execute: "Infaz",
  shadow_step: "Sapla", venom_blade: "Batir", smoke_veil: "Duman", dagger_rain: "Savur",
  spirit_bolt: "Firlat", flame_orb: "Firlat", life_drain: "Em", healing_wave: "Sifa", spirit_spring: "Sifa", ancestor_circle: "Cagir", ash_storm: "Cagir", frost_ring: "Vur", spirit_wolf: "Vur", meteor: "Gok",
  piercing_arrow: "Keskin", heart_shot: "Keskin", leap_shot: "Sicra", arrow_rain: "Yagmur", hunter_trap: "Kapan",
  ember_claw: "Atil", flame_wave: "V4", hell_circle: "YerSapla", hell_gate: "Kapi", blood_oath: "V4",
  ember_fury: "Guc", ice_shield: "Guc", night_veil: "Guc",
};
const simdi = () => U.Time.time;
const cal = (y, ad, { bas = 0, hiz = 1, gecis = 0.1, dongu = false } = {}) => {
  const c = y.clips.m.get(ad)?.$clip;
  if (!c) return false;
  const a = y.mixer.clipAction(c), o = y.cur;
  y.rate = hiz;
  a.reset();
  a.setLoop(dongu ? 2201 : 2200, Infinity);
  a.clampWhenFinished = a.enabled = true;
  a.setEffectiveWeight(1);
  a.time = bas;
  a.play();
  if (o && o !== a) o.crossFadeTo(a, gecis, false);
  y.cur = a;
  y.name = ad;
  return true;
};
/** Süren hareket (bekleme, koşu): aynıysa yalnız hızı değişir */
const surdur = (y, ad, hiz, gecis) => (y.name === ad ? (y.rate = hiz) : cal(y, ad, { dongu: true, hiz, gecis }));
const vuruslar = (y) => (y.$kombo ??= ["V1", "V2", "V3", "V4"].filter((k) => y.clips.ContainsKey(k)));
const izle = (v, D, hiz, bas = 0) => {
  if (D?.iz) window.eldoria.efekt?.izAyar?.(v, (D.iz[0] - bas) / hiz, (D.iz[1] - bas) / hiz, D.kol);
};
yontem(E.EntityVisual, "Animate", function (eski, s, dt) {
  const y = this.player, c = y?.clips;
  if (!c?.$hareket || (this.$binekte && s.Anim <= 1) || !vuruslar(y).length) return eski(s, dt);
  const yeni = s.AnimSeq !== this.seq, an = simdi(), h = (this.$h ??= { k: -1, son: -9, hazir: null, ad: null, yet: null });
  this.seq = s.AnimSeq;
  if (s.Anim >= 2 && s.Anim <= 4) this.$dovus = an;
  const bitti = () => !h.ad || y.name !== h.ad || y.cur.time >= y.cur.getClip().duration - 0.03;
  if (s.Anim === 7) y.Play((h.ol ??= s.Id % 2 && c.ContainsKey("Die2") ? "Die2" : "Die"), false, false, 1);
  else if (((h.ol = null), s.Anim === 6)) y.Play("Stun", true, false, 1);
  else if (s.Anim === 4) {
    // düşman: silahını kaldırır ve vuruş anına kadar bekler
    const l = vuruslar(y);
    if (yeni || !h.hazir) {
      h.k = (h.k + 1) % l.length;
      if (l[h.k] === "V4") h.k = 0;
      if (h.sec && an - h.secAn < 0.2 && l.includes("V3")) h.k = l.indexOf("V3"); // yer çarpması: iki elle yukarıdan
      h.sec = false;
      h.ad = h.hazir = l[h.k];
      const D = c.get_Item(h.ad).D;
      h.on = D.cek ? D.vur - 0.02 : D.vur - 0.13;
      h.bas = an;
      h.wind = an - h.secAn < 0.2 ? h.sure : this.$wind ?? 0.5;
      cal(y, h.ad, { hiz: h.on / Math.min(0.34, h.wind * 0.65), gecis: 0.14 });
    }
    // hazırlık süresi biterken savurur; silah, hasar anında hedefe değer
    if (y.cur.time >= h.on) y.rate = an - h.bas >= h.wind - (c.get_Item(h.ad).D.vur - h.on) / 1.3 - 0.02 ? 1.3 : 0.03;
  } else if (s.Anim === 5) y.Play(c.ContainsKey("Charge") ? "Charge" : "Run", true, false, 1.5);
  else if ((s.Anim === 2 || s.Anim === 3) && (yeni || h.yet)) {
    const yt = h.yet && YETENEK[h.yet];
    h.yet = null;
    if (yt && cal(y, yt, { gecis: 0.08 })) (h.ad = yt), izle(this, c.get_Item(yt).D, 1);
    else if (yeni && s.Anim === 2 && h.hazir && y.name === h.hazir) {
      const D = c.get_Item(h.ad).D;
      y.cur.time = Math.max(y.cur.time, D.vur - 0.05);
      y.rate = 1.3;
      if (D.iz && c.$hareket !== "asa") window.eldoria.efekt?.izVur?.(this, [0.85, 0.82, 0.78], 0, (D.iz[1] - h.on) / 1.3, D.kol);
    } else if (yeni && s.Anim === 2) {
      const l = vuruslar(y);
      h.k = an - h.son < 2.4 ? (h.k + 1) % l.length : 0;
      h.ad = l[h.k];
      const D = c.get_Item(h.ad).D;
      cal(y, h.ad, { gecis: 0.09 });
      izle(this, D, 1);
    } else if (yeni) (h.ad = "Cast"), cal(y, "Cast", { gecis: 0.1 }), (h.ad = y.name);
    h.son = an;
    h.hazir = null;
  } else if (s.Anim <= 1 || bitti() || (this.moved / this.scale > 1.6 && an - h.son > 0.34)) {
    h.hazir = null;
    const v = this.moved / this.scale;
    if (v > (s.Anim === 0 && c.$hareket !== "hayvan" ? 3.4 : 0.35)) {
      const yurur = v < (y.name === "Walk" ? 3 : 2.4), D = c.get_Item(yurur ? "Walk" : "Run").D.hiz ?? (yurur ? 2.1 : 5.4);
      surdur(y, yurur ? "Walk" : "Run", kis(v / D, 0.5, 1.7), 0.13);
      h.ad = null;
    } else if (bitti()) {
      h.ad = null;
      surdur(y, an - (this.$dovus ?? -99) < 5 ? "Nobet" : "Idle", 1, 0.2);
    }
  }
  y.Update(dt);
});
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  if (o.T === "skl") {
    const v = this.Find(o.Src);
    if (v && !U.$dead(v)) (v.$h ??= { k: -1, son: -9 }).yet = o.S;
  }
  if ((o.T === "tc" || o.T === "tl") && o.Src) {
    const v = this.Find(o.Src);
    if (v && !U.$dead(v)) {
      const h = (v.$h ??= { k: -1, son: -9 }), an = simdi(), dip = Math.hypot(v.transform.position.x - o.X, v.transform.position.z - o.Z) < 0.6;
      if (!(an - h.secAn < 0.05)) Object.assign(h, { sec: o.T === "tc" && dip, secAn: an, sure: Math.max(0.3, o.Dur - (o.T === "tc" && !dip ? 0.33 : 0)) });
    }
  }
  eski(o);
});
/* Binek üstünde kendi oturuşu */
sar(U.ClipPlayer.prototype, "Play", function (eski, ad, ...a) {
  if (ad === "Idle" && this.$bin && this.clips.ContainsKey("Bin")) ad = "Bin";
  const once = this.name;
  eski(ad, ...a);
  // kalabalık aynı anda nefes almasın
  if (once !== ad && this.name === ad && (ad === "Idle" || ad === "Walk") && this.clips.$hareket) this.cur.time = Math.random() * this.cur.getClip().duration;
});
yontem(E.EntityVisual, "Animate", function (eski, s, dt) {
  if (this.player) this.player.$bin = !!this.$binekte;
  eski(s, dt);
});

/* ---------- Kareye eklenenler: pelerin, darbe sarsıntısı, dönüşte yatma, bakış ---------- */
const q1 = new T.Quaternion(), q2 = new T.Quaternion(), e1 = new T.Euler(), m1 = new T.Matrix4();
const a1 = v3(), a2 = v3(), a3 = v3(), bx = v3(), by = v3(), bz = v3();
const ekKur = (kok) => {
  const b = (ad) => kok.getObjectByName(ad) ?? null, e = { t: Math.random() * 50, saklanan: [], yaw: null, egim: 0, bak: 0 };
  Object.assign(e, { hips: b("hips"), spine: b("spine"), chest: b("chest"), head: b("head"), govde: b("body"), boyun: b("neck") ?? b("neck1") });
  const c1 = b("cape1"), c2 = b("cape2");
  if (c1 && c2 && e.chest) e.pel = { c1, c2, L1: c2.position.length(), L2: 0.47, p: null };
  return e;
};
const sakla = (e, k) => (e.saklanan.push([k, k.quaternion.clone()]), k);
/** Kemiği kendi ekseninde biraz daha çevirir; sonraki karede geri alınır */
const cevir = (e, k, x, y, z, on = false) => {
  if (!k) return;
  sakla(e, k);
  q1.setFromEuler(e1.set(x, y, z, "YXZ"));
  on ? k.quaternion.premultiply(q1) : k.quaternion.multiply(q1);
};
const RUZGAR = v3();
const kameraUzak = (x, z) => {
  const c = R.camera ?? R.kamera?.();
  return c ? Math.hypot(c.position.x - x, c.position.z - z) : 0;
};
/* Pelerin: iki halkalı sarkaç; hız, dönüş ve rüzgârla savrulur, gövdenin içine girmez */
const pelerin = (y, e, dt) => {
  const P = e.pel, kok = y.root;
  if (!P.c1.visible) return;
  e.chest.updateWorldMatrix(true, false);
  const C = e.chest.matrixWorld, olcek = a1.setFromMatrixColumn(C, 1).length() || 1;
  const p0 = a1.copy(P.c1.position).applyMatrix4(C).clone();
  const arka = bz.setFromMatrixColumn(C, 2).normalize().negate().clone(), yan = bx.setFromMatrixColumn(C, 0).normalize().clone(), L1 = P.L1 * olcek, L2 = P.L2 * olcek;
  const yer = kok.matrixWorld.elements[13] + 0.04;
  if (!P.p || P.once.distanceToSquared(p0) > 6) {
    P.p = [p0.clone().addScaledVector(arka, L1 * 0.2).add(v3(0, -L1 * 0.97, 0)), p0.clone().addScaledVector(arka, L1 * 0.28).add(v3(0, -L1 * 0.97 - L2 * 0.98, 0))];
    P.o = P.p.map((p) => p.clone());
    P.once = p0.clone();
  }
  const uzak = kameraUzak(p0.x, p0.z) > 32, n = uzak ? 1 : kis(Math.ceil(dt / 0.012), 1, 4), h = Math.min(dt, 0.05) / n;
  if (h > 1e-5)
    for (let i = 1; i <= n; i++) {
      const s = a2.copy(P.once).lerp(p0, i / n), t = e.t + (i / n) * dt;
      for (let j = 0; j < 2; j++) {
        const p = P.p[j], o = P.o[j], ust = j ? P.p[0] : s, L = j ? L2 : L1;
        const vx = (p.x - o.x) / h, vy = (p.y - o.y) / h, vz = (p.z - o.z) / h, k = 2.2 + j * 0.5;
        const rx = RUZGAR.x + sin(t * 2.3 + j + e.t) * 0.35, rz = RUZGAR.z + cos(t * 1.7 + j * 2) * 0.35;
        o.copy(p);
        p.x += (vx + (rx - vx) * k * h) * h;
        p.y += (vy + (-vy * k * 0.8 - 11 * olcek) * h) * h;
        p.z += (vz + (rz - vz) * k * h) * h;
        a3.copy(p).sub(ust);
        a3.multiplyScalar(L / Math.max(1e-4, a3.length()));
        // sırtın arkasında kalır, yana en çok yarım omuz kayar
        const d = a3.dot(arka), en = L * (j ? 0.02 : 0.13), yk = a3.dot(yan), ym = L * 0.55;
        if (d < en) a3.addScaledVector(arka, en - d);
        if (Math.abs(yk) > ym) a3.addScaledVector(yan, (yk > 0 ? ym : -ym) - yk);
        const ust2 = L * (j ? -0.02 : -0.36);
        if (a3.y > ust2) a3.y = ust2;
        a3.multiplyScalar(L / Math.max(1e-4, a3.length()));
        p.copy(ust).add(a3);
        if (p.y < yer) p.y = yer;
      }
    }
  P.once.copy(p0);
  // kemik yönleri
  const don = (k, ana, u, v) => {
    by.copy(v).sub(u).normalize();
    a3.copy(yan).addScaledVector(by, -yan.dot(by)).normalize();
    bz.copy(a3).cross(by);
    q1.setFromRotationMatrix(m1.makeBasis(a3, by, bz));
    k.quaternion.copy(q2.copy(ana).invert().multiply(q1));
    return q1.clone();
  };
  const w = don(P.c1, e.chest.getWorldQuaternion(q2).clone(), p0, P.p[0]);
  don(P.c2, w, P.p[0], P.p[1]);
};
const SARS = (t) => (t < 0.05 ? t / 0.05 : Math.exp(-(t - 0.05) * 9) * cos((t - 0.05) * 11));
yontem(U.ClipPlayer, "Update", function (eski, dt) {
  const e = (this.$ek ??= ekKur(this.root));
  for (let i = e.saklanan.length; i--; ) e.saklanan[i][0].quaternion.copy(e.saklanan[i][1]);
  e.saklanan.length = 0;
  e.t += dt;
  if (this.$dur > 0) (this.$dur -= dt), eski(dt * 0.06);
  else eski(dt);
  if (!(dt > 0)) return;
  // darbe: göğüs ve baş geriye savrulur
  const s = this.$sars;
  if (s) {
    s.t += dt;
    if (s.t > 0.6) this.$sars = null;
    else {
      const f = SARS(s.t) * s.g;
      if (e.chest && e.spine) cevir(e, e.spine, -0.12 * f, 0.1 * f * s.yan, 0), cevir(e, e.chest, -0.16 * f, 0.16 * f * s.yan, 0.06 * f * s.yan), cevir(e, e.head, -0.14 * f, -0.12 * f * s.yan, 0);
      else if (e.govde) cevir(e, e.govde, -0.1 * f, 0.1 * f * s.yan, 0.12 * f * s.yan), cevir(e, e.boyun, -0.2 * f, 0.25 * f * s.yan, 0), cevir(e, e.head, -0.12 * f, 0.2 * f * s.yan, 0);
    }
  }
  if (e.hips && this.clips.$hareket) {
    // koşarken dönüşe yatar
    const yw = 2 * Math.atan2(this.root.quaternion.y, this.root.quaternion.w), hz = e.yaw === null ? 0 : (((yw - e.yaw + Math.PI * 3) % TAU) - Math.PI) / dt;
    e.yaw = yw;
    const kos = this.name === "Run" ? 1 : this.name === "Walk" ? 0.4 : 0;
    e.egim += (kis(-hz * 0.055, -0.2, 0.2) * kos - e.egim) * (1 - Math.exp(-7 * dt));
    if (Math.abs(e.egim) > 0.004) cevir(e, e.hips, 0, 0, e.egim, true);
    // baktığı yer
    const b = this.$bak;
    let hedef = 0;
    if (b && (kos || this.name === "Idle" || this.name === "Nobet" || this.name === "Bin")) {
      const p = this.root.position;
      hedef = ((Math.atan2(b.x - p.x, b.z - p.z) - yw + Math.PI * 5) % TAU) - Math.PI;
      hedef = Math.abs(hedef) > 2.1 ? 0 : kis(hedef, -1.05, 1.05);
    }
    e.bak += (hedef - e.bak) * (1 - Math.exp(-5 * dt));
    if (Math.abs(e.bak) > 0.01) cevir(e, e.chest, 0, e.bak * 0.22, 0), cevir(e, e.head, 0, e.bak * 0.7, 0, true);
  }
  if (e.pel) pelerin(this, e, dt);
});
R.hooks.push(() => {
  const t = simdi(), h = window.eldoria.$ruzgar ?? 1;
  RUZGAR.set((0.7 + 0.5 * sin(t * 0.31)) * h, 0, (0.35 + 0.4 * sin(t * 0.23 + 2)) * h);
});

/* ---------- Darbe: sarsılma, geri itilme, bir an donma ---------- */
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  eski(o);
  if (o.T !== "dmg" || o.Flag & 2) return;
  const v = this.Find(o.Dst), k = this.Find(o.Src), ben = this.session.Latest.SelfId, kr = !!(o.Flag & 1), an = simdi();
  if (v && !U.$dead(v)) {
    v.$dovus = an;
    const g = this.Views.a.find((q) => q.Snap.Id === o.Dst), buyuk = g?.Snap.Kind === 1 && (this.session.Data.Monsters.a[g.Snap.Def].Boss || v.name === "guardian");
    const son = k?.$h?.ad === "V4" || k?.$h?.ad === "V3", guc = (kr ? 1.5 : 1) * (son ? 1.35 : 1) * (buyuk ? 0.35 : o.Dst === ben ? 0.6 : 1);
    if (v.player) (v.player.$sars = { t: 0, g: guc, yan: Math.random() < 0.5 ? -1 : 1 }), !buyuk && (o.Src === ben || kr) && (v.player.$dur = kr ? 0.09 : 0.05);
    if (k && !U.$dead(k) && !buyuk && o.Dst !== ben && g?.Snap.Anim !== 7) {
      const p = v.transform.position, q = k.transform.position, x = p.x - q.x, z = p.z - q.z, u = Math.hypot(x, z) || 1;
      v.$itme = { t: 0, x: (x / u) * 0.2 * guc, z: (z / u) * 0.2 * guc };
    }
  }
  if (o.Src === ben && k?.player && k.name.match(/^(warrior|ninja|yalaz)/)) (k.$dovus = an), (k.player.$dur = kr ? 0.08 : 0.04);
});
yontem(E.EntityVisual, "Sync", function (eski, g, zemin, dt) {
  eski(g, zemin, dt);
  const i = this.$itme;
  if (!i) return;
  i.t += dt;
  if (i.t > 0.5) return void (this.$itme = null);
  const f = i.t < 0.07 ? i.t / 0.07 : 1 - yum(0.07, 0.5, i.t), p = this.transform.position;
  this.transform.position = new U.Vector3(p.x + i.x * f, p.y, p.z + i.z * f);
});
/* Binici, kurdun sırtıyla birlikte inip kalkar */
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  eski(dt);
  for (const [id, k] of this.$kurtlar ?? []) {
    const v = k.acik && this.Find(id);
    if (!v || U.$dead(v) || v.$ucta) continue;
    const o = k.kurt.gameObject.$o, g = (k.$gogus ??= o.getObjectByName("chest")), b = (k.$bel ??= o.getObjectByName("body"));
    if (!g || !b) continue;
    g.updateWorldMatrix(true, false);
    const p = v.transform.position, q = k.kurt.transform.position, y = (g.matrixWorld.elements[13] + b.matrixWorld.elements[13]) / 2 - q.y;
    k.$sirt = (k.$sirt ?? y) + (y - (k.$sirt ?? y)) * (1 - Math.exp(-24 * dt));
    v.transform.position = new U.Vector3(p.x, q.y + 0.42 + (k.$sirt - 1.02), p.z);
  }
});
/* Ayak yere değdiği an: adım sesi ve kalkan toz */
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  const s = this.session, ben = s.Latest?.SelfId, bv = this.Find(ben);
  if (bv?.player?.clips.$hareket) this.nextStep = Infinity;
  eski(dt);
  const kalite = E.GameSettings.Quality, fx = window.eldoria.efekt, k = bv && !U.$dead(bv) ? bv.transform.position : null;
  if (!k) return;
  for (const g of this.Views.a) {
    if (g.Snap.Kind > 1) continue;
    const v = this.Find(g.Snap.Id), y = v?.player;
    if (!y?.cur || v.$binekte || !y.clips.$hareket || y.clips.$hareket === "hayvan" || (y.name !== "Run" && y.name !== "Walk")) {
      if (v) v.$faz = null;
      continue;
    }
    const f = y.cur.time / y.cur.getClip().duration < 0.5 ? "footL" : "footR", once = v.$faz;
    v.$faz = f;
    if (!once || once === f) continue;
    const p = v.transform.position, u = Math.hypot(p.x - k.x, p.z - k.z);
    if (g.Snap.Id === ben) this.sound.Play("step", y.name === "Run" ? 0.34 : 0.2, 0, 0.9 + Math.random() * 0.22);
    if (y.name === "Run" && kalite > 0 && u < 20 && fx?.duman) {
      const b = ((v.$ayak ??= {})[f] ??= v.gameObject.$o.getObjectByName(f)), e = b?.matrixWorld.elements;
      if (e) fx.duman(e[12], p.y + 0.06, e[14], 0.1, 2, 0.42 * v.scale, { renk: [0.66, 0.57, 0.46], k: 0.34, om: 0.6, hiz: 0.35, yuksel: 0.18, d: 2.4 });
    }
  }
});
/* Baş, hedefe ya da yakındaki kişiye döner */
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  const s = this.session, ben = this.Find(s.Latest.SelfId), hd = ben && this.Find(s.Target ?? s.Latest.Target ?? 0);
  if (ben?.player) ben.player.$bak = hd && hd !== ben && !U.$dead(hd) && hd.player?.name !== "Die" ? { x: -hd.transform.position.x, z: hd.transform.position.z } : null;
  if (ben)
    for (const g of this.Views.a) {
      if (g.Snap.Kind !== 1 && g.Snap.Kind !== 2) continue;
      const v = this.Find(g.Snap.Id);
      if (!v?.player) continue;
      if (g.Snap.Kind === 1) {
        const d = s.Data.Monsters.a[g.Snap.Def];
        v.$wind = d?.Behavior === 0 ? 0.45 : d?.Windup;
        continue;
      }
      const p = v.transform.position, q = ben.transform.position;
      v.player.$bak = Math.hypot(p.x - q.x, p.z - q.z) < 6.5 ? { x: -q.x, z: q.z } : null;
    }
  eski(dt);
});
window.eldoria.hareket = { setler, DURUS, VUR, HAYVAN, klip, iskeletAl, cal, YETENEK };
