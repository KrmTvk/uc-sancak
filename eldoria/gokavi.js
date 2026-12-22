// ELDORIA 1.2.0 Gök Avı: fırtına bulutlarının üstünde, binek sırtında hava savaşı.
//   Üç dalga: kuzgun sürüsü, binekli yağmacılar, binicisi düşmüş savaş ejderi Boran. Oynanış yerdeki savaşla aynı kurallara uyar;
//   yalnız herkes havadadır, menzil uzar, takla yerine fıçı dönüşü yapılır. Uçan bineği olmayana kartal ödünç verilir.
import { yontem, sar, V, olay, Box, Text, Btn, Icon, KOMUT, ETKINLIK, TOZ, oyun, tam, otur, kalk } from "./yenilikler.js";
import { PENCERE, MENU_EK, simdi } from "./yasam.js";
import { BINEKLER, GOK, gokte, ucanKur, ucanSil, ucanOyna, bindir } from "./ucan.js";
const { U, E, R, assets } = window.eldoria;
const T = R.THREE;
const W = E.World.prototype;
const EFSUN = "efsun_tasi";
const SEVIYE = 8;
const TAM = 3; // günde tam ödüllü av
const gunNo = () => Math.floor((simdi() + 10800) / 86400);

/* ---------- Düşmanlar: hepsi uçar; "no" altındaki bineğin türü ---------- */
const UCANLAR = {
  gok_kuzgun: { no: 1, olcek: 0.62, y: 0.9 },
  gok_yagmaci: { no: 1, olcek: 0.92, y: 1, binici: true },
  gok_buyucu: { no: 2, olcek: 0.95, y: 1, binici: true },
  gok_boran: { no: 4, olcek: 2.15, y: 0.2 },
};
const onceki = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  onceki(metin);
  const l = JSON.parse(metin["Data/monsters"]), al = (id) => l.find((m) => m.id === id), bos = { drops: [], faction: undefined, tint: undefined, respawn: 600, gold: [0, 0] };
  const kurt = al("ash_wolf"), ok = al("rakip_okcu"), ejder = al("ash_dragon");
  l.push(
    { ...ok, ...bos, id: "gok_kuzgun", name: "Fırtına Kuzgunu", model: "wolf", scale: 1.1, behavior: "pack", shot: undefined, onHit: undefined, range: 2.8, interval: 1.5, windup: 0.45, speed: 7.2, radius: 0.9, hp: 330, atk: 27, def: 8 },
    { ...ok, ...bos, id: "gok_yagmaci", name: "Gök Yağmacısı", model: "archer", behavior: "ranged", range: 11, interval: 1.7, windup: 0.45, speed: 6, radius: 1, hp: 470, atk: 30, def: 11, shot: "arrow" },
    { ...ok, ...bos, id: "gok_buyucu", name: "Fırtına Büyücüsü", model: "mage", behavior: "ranged", range: 12, interval: 2.1, windup: 0.6, speed: 5.4, radius: 1, hp: 420, atk: 36, def: 9, shot: "ember", onHit: "burn" },
    { ...ejder, ...bos, id: "gok_boran", name: "Boran", title: "Binicisi düşmüş savaş ejderi", model: "wolf", scale: 2.6, level: 18, radius: 2.4, leash: 24, speed: 4.6 },
  );
  metin["Data/monsters"] = JSON.stringify(l);
};

/* ---------- Kayıt: Ek.q = [zafer, en iyi süre (onda bir sn), gün, o günkü av] ---------- */
sar(E.Character, "FromJson", (eski, veri, j) => {
  const c = eski(veri, j), ham = j.$get$String("ek");
  if (!c || ham.IsNull) return c;
  try {
    const q = JSON.parse(ham.ToString()).q;
    if (Array.isArray(q) && q.length === 4) c.Ek.q = q.map((x) => tam(x, 0, 1e6));
  } catch {}
  return c;
});

/* ---------- Fırtına Göğü: haritanın dışında, zemini olmayan bir yer ---------- */
yontem(E.Zone, "Height", (eski, x, z) => (gokte({ X: x, Z: z }) ? 0 : eski(x, z)));
yontem(E.Zone, "Resolve", (eski, t, r) => {
  if (!gokte(t)) return eski(t, r);
  const x = t.X - GOK.x, z = t.Z - GOK.z, u = Math.hypot(x, z);
  return u > GOK.r ? V(GOK.x + (x * GOK.r) / u, GOK.z + (z * GOK.r) / u) : t.$c();
});
yontem(E.Zone, "RegionName", (eski, p) => (gokte(p) ? "Fırtına Göğü" : eski(p)));

ETKINLIK.gokavi = {
  no: 7,
  alan: GOK,
  yazi: {
    dalga: (n) => (n === 3 ? "Boran" : n + ". dalga"),
    basla: (n) => [["Kuzgun Sürüsü", "Yağmacılar", "Boran"][n - 1], ["Kanat sesine doğru dön, etrafını sarmasınlar", "Binekli okçular ve büyücüler geliyor", "Binicisini kaybetti, öfkesini değil"][n - 1]],
    gecti: (n) => [n === 3 ? "Boran düştü!" : "Gök açıldı", n === 3 ? "Bulutlar onu yuttu" : "Bineğin soluklanıyor, sıradaki geliyor"],
    son: (n, kazandi) => (kazandi ? ["Gök Avı bitti", "Ganimet senin"] : ["Av yarım kaldı", "Bineğin seni aşağı indirdi"]),
  },
  kur(burada, s) {
    const L = Math.max(...burada.map((p) => p.C.Level)), w = s.dalga, k = 1 + 0.45 * (burada.length - 1), sert = 0.58 + 0.62 * Math.max(0, Math.min(1, (L - 8) / 12)); // zırh arttıkça onlar da sertleşir
    s.basladi ??= this.Time;
    const koy = (id, aci, uzak, can, hasar, sv = L) => this.EtkinlikDusmani(this.Data.Monster(id), { seviye: sv, can: can * k, hasar: hasar * sert, xp: 0.35, aci, uzak });
    if (w === 1) for (let i = 0; i < 5; i++) koy("gok_kuzgun", -60 + i * 30, 20, 0.85, 2.5);
    else if (w === 2) [-50, 0, 50].forEach((a, i) => koy(i === 1 ? "gok_buyucu" : "gok_yagmaci", a, 21, 0.9, 2.5)), koy("gok_kuzgun", -90, 20, 0.7, 2.4), koy("gok_kuzgun", 90, 20, 0.7, 2.4);
    else s.boran = koy("gok_boran", 0, 17, 0.5, 2.3, L + 1);
    return w === 3;
  },
  gecti(burada, s) {
    for (const p of burada) {
      const c = p.C, L = c.Level, son = s.dalga === 3;
      this.Dinlendir(p, 0.45, 0.6);
      if (!son) {
        this.Odullendir(p, { altin: 14 + L * 4, xp: Math.round((L < 20 ? E.GameData.XpForNext(L) : 6000) * 0.012), esya: [] });
        continue;
      }
      const q = (c.Ek.q ??= [0, 0, 0, 0]), ds = Math.round((this.Time - s.basladi) * 10);
      if (q[2] !== gunNo()) (q[2] = gunNo()), (q[3] = 0);
      const pay = q[3]++ < TAM ? 1 : 0.3, rekor = !q[1] || ds < q[1];
      q[0]++;
      if (rekor) q[1] = ds;
      const esya = pay === 1 ? [[TOZ, 3], [EFSUN, 1]] : [[TOZ, 1]];
      /* Boran'ın sırtındaki eyerde bazen bir tüy ya da pul takılı kalır */
      const eksik = [1, 2, 3, 4].filter((i) => !((c.Ek.n?.[0] ?? 1) & (1 << i)) && this.Data.Item(BINEKLER[i].esya).Level <= L);
      if (pay === 1 && eksik.length && this.rng.Chance(0.09)) esya.push([BINEKLER[eksik[this.rng.Int(0, eksik.length - 1)]].esya, 1]);
      if (pay === 1 && this.rng.Chance(0.35)) {
        const l = [...this.Data.Items.Values].filter((d) => d.IsEquipment && !d.Honor && d.Rarity.Index < 4 && (!d.ClassId || d.ClassId === c.Class.Id) && d.Level <= L && d.Level >= L - 6);
        if (l.length) esya.push([l[this.rng.Int(0, l.length - 1)].Id, 1, this.rng.Int(2, 5)]);
      }
      this.Odullendir(p, { altin: Math.round((90 + L * 24) * pay), xp: Math.round((L < 20 ? E.GameData.XpForNext(L) * 0.07 : 520) * pay), seref: Math.round(50 * pay), esya });
      this.Emit(olay({ T: "gav", S: "zafer", N: ds, Flag: rekor ? 1 : 0, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
    }
    return s.dalga < 3;
  },
  bitti(s) {
    for (const id of s.kimler) {
      const p = this.FindPlayer(id);
      if (p?.$gok) p.$gokten = this.Time + (s.dalga === 3 && !s.kalan.size ? 4 : 1.6);
    }
  },
};
/* Oyun gökteyken kapatıldıysa karakter başkentinde uyanır */
yontem(E.World, "AddPlayer", function (eski, c) {
  const p = eski(c);
  if (gokte(p.Pos)) this.EvineGonder(p);
  return p;
});
/** N 1: ava çık, 0: yarıda bırak. */
KOMUT.gav = function (p, k) {
  if (k.N === 0) {
    if (p.$gok && this.sinama?.tur === "gokavi") this.SinamaBitir(false);
    return;
  }
  if (p.C.Level < SEVIYE) return this.Fail(p, `Gök Avı ${SEVIYE}. seviyede açılır.`);
  if (this.sinama) return this.Fail(p, "Şu an başka bir mücadele sürüyor, bitmesini bekle.");
  const donus = p.Pos.$c();
  this.EtkinligeGir(p, "gokavi");
  if (this.sinama?.tur !== "gokavi") return;
  this.sinama.sonra = this.Time + 5;
  p.$gokDonus = donus;
  p.$gok = true;
  p.$bt = p.C.Ek.n?.[1] || 2;
  p.$bson = 0;
  p.Binek = true;
  this.Emit(olay({ T: "gav", S: "basla", X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
};
W.GoktenIn = function (p) {
  p.$gok = false;
  p.$gokten = 0;
  p.Binek = false;
  p.$bt = 0;
  p.$ucuk = false;
  if (p.Dead) this.Revive(p, false);
  const y = p.$gokDonus ?? this.Zone.Home(p.Side).Spawn;
  this.Isinla(p, y.X, y.Z, 0);
};
sar(E.RoomHost, "Must", (eski, t) => eski(t) || t === "gav");
yontem(E.World, "Step", function (eski) {
  eski();
  for (const p of this.players.Values) {
    if (p.$gokten && this.Time > p.$gokten) this.GoktenIn(p);
    else if (p.$gok && !p.$gokten && this.sinama?.tur !== "gokavi") p.$gokten = this.Time + 1;
  }
  const s = this.sinama;
  if (s?.tur !== "gokavi" || s.dalga !== 3 || s.faz !== "savas") return;
  const m = s.boran;
  if (m && !m.Dead && !s.cagirdi && m.Hp < m.MaxHp * 0.5) {
    s.cagirdi = true;
    for (const a of [100, 180, 260]) this.EtkinlikDusmani(this.Data.Monster("gok_kuzgun"), { seviye: m.Def.Level - 1, can: 0.55, hasar: 1.9, xp: 0.15, aci: a, uzak: 22 });
  }
});
/* Son darbede binek seni kurtarır: gökte ölüm yok */
yontem(E.World, "HurtPlayer", function (eski, p, n, kim, tur) {
  if (!p.$gok || p.Dead || n < p.Hp || this.Time < p.SafeUntil || p.Get(5)) return eski(p, n, kim, tur);
  p.SafeUntil = this.Time + 6;
  p.Hp = Math.max(1, Math.round(p.MaxHp * 0.3));
  this.Toast(p, "Bineğin seni son anda aşağı indirdi", 2);
  if (this.sinama?.tur === "gokavi") this.SinamaBitir(false);
});
yontem(E.World, "KillMonster", function (eski, m) {
  if (m.Def.Id !== "gok_boran") return eski(m);
  const b = m.Def.Behavior;
  m.Def.Behavior = 4; // ana haritadaki ejder haberi çıkmasın
  eski(m);
  m.Def.Behavior = b;
});
/* Gökte menzil uzar: vuruş bineğin soluğuyla gider */
const SOLUK = { 1: "spirit", 2: "spirit", 3: "ember", 4: "ember" };
for (const ad of ["StepIntent", "StepAutoHunt"])
  yontem(E.World, ad, function (eski, p) {
    if (!p.$gok) return eski(p);
    const c = p.C.Class, eskiC = [c.Range, c.Projectile], y = [0, 1, 2, 3, 4].map((i) => p.C.SkillAt(this.Data, i)).filter((x) => x?.NeedsTarget).map((x) => [x, x.Range]);
    c.Range = Math.max(c.Range, 10.5);
    if (!c.Projectile) c.Projectile = SOLUK[p.$bt] ?? "ember";
    for (const [x, r] of y) x.Range = Math.max(r, 10.5);
    try {
      eski(p);
    } finally {
      [c.Range, c.Projectile] = eskiC;
      for (const [x, r] of y) x.Range = r;
    }
  });
/* Otomatik avda patrona da saldırsın */
yontem(E.World, "NearestMonster", function (eski, yer, uzak, kosul) {
  const m = eski(yer, uzak, kosul);
  return m || !kosul || !gokte(yer) ? m : eski(yer, 40, (x) => x.Sinama);
});

/* ---------- Görünüm: uçan düşmanlar ---------- */
const gizle = (v, g) => v.gameObject.$o.traverse((h) => h.isMesh && (h.visible = !g));
const boya = (k) => {
  for (const r of k.kok.GetComponentsInChildren(U.Renderer)) r.sharedMaterials = r.sharedMaterials.map((m) => assets.material((m.name.startsWith("Glow") ? "Glow_" : "Palette_") + "firtina"));
};
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  const l = (this.$gokcu ??= new Map());
  for (const k of l.values()) if (k.v && !U.$dead(k.v)) k.v.$ucta = k.v.$binekte = !!k.b.binici;
  eski(dt);
  const s = this.session, icerde = gokte(s.SelfPos);
  if (!S.palet) S.palet = [assets.material("Palette_firtina"), assets.material("Glow_firtina")]; // doku ilk dalgadan önce hazır olsun
  sahne(this, icerde, dt);
  if (!icerde && !l.size) return;
  const gor = new Set();
  for (const g of this.Views.a) {
    if (g.Snap.Kind !== 1) continue;
    const b = UCANLAR[s.Data.Monsters.a[g.Snap.Def].Id];
    if (!b) continue;
    const id = g.Snap.Id, v = this.Find(id);
    if (!v) continue;
    gor.add(id);
    let k = l.get(id);
    if (!k) {
      k = Object.assign(ucanKur(b.no, this.transform, 2, b.olcek), { b, v, y: 9 + Math.random() * 6, yaw: g.Yaw, x: g.Pos.X, z: g.Pos.Z });
      boya(k);
      if (!b.binici) gizle(v, true);
      l.set(id, k);
    }
    k.v = v;
    const p = v.transform.position, olu = g.Snap.Anim === 7;
    if (olu) {
      k.dus = (k.dus ?? 0) + dt;
      k.y -= (3 + k.dus * 16) * dt;
      k.don2 = (k.don2 ?? 0) + dt * (b.no === 4 ? 70 : 260);
      if (Math.random() < dt * 22) this.fx.Puff(new U.Vector3(p.x, k.y + 1, p.z), new U.Color(0.16, 0.15, 0.2, 0.7), 0.8 * b.olcek + 0.4, 2.6 * b.olcek, 0.9, false);
    } else k.y += (b.y + Math.sin(U.Time.time * 1.1 + id) * 0.35 - k.y) * (1 - Math.exp(-1.6 * dt));
    const hiz = dt > 0 ? Math.min(14, Math.hypot(p.x - k.x, p.z - k.z) / dt) : 0;
    k.x = p.x;
    k.z = p.z;
    ucanOyna(k, { x: p.x, y: k.y, z: p.z, yaw: g.Yaw, hiz: olu ? 0 : hiz, dik: 0 }, dt);
    if (olu) k.kok.transform.rotation = k.don = U.Quaternion.Euler(28, k.yaw + k.don2 * 0.4, k.don2);
    if (b.binici) {
      v.$binekte = v.$ucta = true;
      bindir(v, k);
    } else v.transform.position = new U.Vector3(p.x, Math.max(-20, k.y) + (b.no === 4 ? 0.8 : 0), p.z);
    k.kok.SetActive(k.y > -15);
    if (b.no === 4 && !olu && k.vurdu) this.sound.Play("swing", 0.5, E.Vec2.Distance(g.Pos, s.SelfPos) * 0.4, 0.32);
  }
  for (const [id, k] of l)
    if (!gor.has(id)) {
      if (k.v && !U.$dead(k.v)) (k.v.$ucta = k.v.$binekte = false), gizle(k.v, false), kalk(k.v);
      ucanSil(k);
      l.delete(id);
    }
});
yontem(E.WorldRenderer, "Park", (eski, v) => {
  if (!U.$dead(v)) gizle(v, false);
  eski(v);
});
yontem(E.WorldRenderer, "End", function (eski) {
  for (const k of this.$gokcu?.values() ?? []) ucanSil(k);
  this.$gokcu?.clear();
  sahne(this, false, 0);
  eski();
});

/* ---------- Görünüm: bulut denizi, yüzen kayalar, şimşek ---------- */
const S = { acik: false, g: null, kaya: [], sonra: 0, isik: 0, palet: null };
const doku = () => {
  const n = 128, c = document.createElement("canvas");
  c.width = c.height = n;
  const g = c.getContext("2d"), im = g.createImageData(n, n), kat = [4, 8, 16, 32].map((f) => ({ f, d: Float32Array.from({ length: f * f }, () => Math.random()) })), yum = (t) => t * t * (3 - 2 * t);
  for (let y = 0; y < n; y++)
    for (let x = 0; x < n; x++) {
      let v = 0;
      kat.forEach(({ f, d }, i) => {
        const u = (x / n) * f, w = (y / n) * f, a = Math.floor(u), b = Math.floor(w), p = yum(u - a), q = yum(w - b), s = (i, j) => d[(j % f) * f + (i % f)];
        v += [0.5, 0.27, 0.15, 0.08][i] * ((s(a, b) * (1 - p) + s(a + 1, b) * p) * (1 - q) + (s(a, b + 1) * (1 - p) + s(a + 1, b + 1) * p) * q);
      });
      const k = Math.max(0, Math.min(255, 128 + (v - 0.5) * 430));
      im.data.set([k, k, k, 255], (y * n + x) * 4);
    }
  g.putImageData(im, 0, 0);
  const t = new T.CanvasTexture(c);
  t.wrapS = t.wrapT = T.RepeatWrapping;
  return t;
};
const bulutKati = (t, y, ust) => {
  const m = new T.ShaderMaterial({
    transparent: ust, depthWrite: !ust, fog: false, side: T.DoubleSide,
    uniforms: { uN: { value: t }, uT: { value: 0 }, uSis: { value: new T.Color() }, uIsik: { value: 0 }, uYer: { value: new T.Vector2() } },
    vertexShader: "varying vec3 vP; void main(){ vec4 p = modelMatrix * vec4( position, 1. ); vP = p.xyz; gl_Position = projectionMatrix * viewMatrix * p; }",
    fragmentShader: `uniform sampler2D uN; uniform float uT, uIsik; uniform vec3 uSis; uniform vec2 uYer; varying vec3 vP;
void main(){ vec2 q = vP.xz * ${ust ? ".0105" : ".0068"}; float a = texture2D( uN, q + vec2( uT * ${ust ? ".016" : ".007"}, uT * .004 ) ).r, b = texture2D( uN, q * 2.9 - vec2( uT * .011, 0. ) ).r; float n = a * .68 + b * .32;
vec3 c = mix( vec3( .035, .042, .075 ), vec3( .30, .33, .46 ), smoothstep( .30, .78, n ) ); c += vec3( .16, .09, .05 ) * smoothstep( .62, .9, n );
float d = distance( vP.xz, uYer ); c += vec3( .55, .66, 1. ) * uIsik * ( .25 + smoothstep( .35, .75, n ) ) * ( .35 + exp( -d * .022 ) );
float u = distance( vP, cameraPosition ); c = mix( c, uSis, smoothstep( 60., 300., u ) ); gl_FragColor = vec4( c, ${ust ? "smoothstep( .50, .74, n ) * .62 * ( 1. - smoothstep( 90., 220., u ) )" : "1."} ); }`,
  });
  const o = new T.Mesh(new T.PlaneGeometry(900, 900), m);
  o.rotation.x = -Math.PI / 2;
  o.position.set(-GOK.x, y, GOK.z);
  o.frustumCulled = false;
  if (ust) o.renderOrder = 4;
  return o;
};
const simsekCiz = () => {
  const p = S.simsek.geometry.attributes.position, a = Math.random() * 6.28, u = 90 + Math.random() * 60;
  let x = -GOK.x + Math.sin(a) * u, z = GOK.z + Math.cos(a) * u, y = 62;
  S.alt.material.uniforms.uYer.value.set(x, z);
  S.ust.material.uniforms.uYer.value.set(x, z);
  const yx = Math.cos(a), yz = -Math.sin(a);
  for (let i = 0; i <= 12; i++) {
    const g = 0.75 * (1 - i / 16);
    p.setXYZ(i * 2, x - yx * g, y, z - yz * g);
    p.setXYZ(i * 2 + 1, x + yx * g, y, z + yz * g);
    const s = (Math.random() - 0.5) * 13;
    x += yx * s;
    z += yz * s;
    y -= 6.4;
  }
  p.needsUpdate = true;
};
const kurSahne = (w) => {
  S.g = new T.Group();
  const t = doku();
  S.alt = bulutKati(t, -19, false);
  S.ust = bulutKati(t, -8.5, true);
  const g = new T.BufferGeometry(), ix = [];
  g.setAttribute("position", new T.Float32BufferAttribute(new Float32Array(26 * 3), 3));
  for (let i = 0; i < 12; i++) ix.push(i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2);
  g.setIndex(ix);
  S.simsek = new T.Mesh(g, new T.MeshBasicMaterial({ color: new T.Color(3, 3.6, 5), transparent: true, blending: T.AdditiveBlending, depthWrite: false, fog: false, side: T.DoubleSide }));
  S.simsek.frustumCulled = false;
  S.simsek.visible = false;
  S.g.add(S.alt, S.ust, S.simsek);
  R.scene.add(S.g);
};
const kayalar = (w) => {
  const KAYA = [["ucan_ada", 47, 20, -9, 1.5], ["ucan_ada", 62, 95, -3, 2.1], ["ucan_ada", 52, 160, -12, 1.3], ["ucan_ada", 70, 215, 2, 2.4], ["ucan_ada", 50, 285, -7, 1.7], ["ucan_ada", 88, 330, 7, 3], ["ucan_ada", 95, 55, 9, 2.8], ["column_broken", 49, 24, -4.6, 1.6], ["arch", 64, 94, 2.8, 1.8], ["column", 72, 212, 8.6, 1.6], ["tower", 89, 331, 14, 1.3]];
  return KAYA.map(([m, u, a, y, s], i) => {
    const o = assets.spawn(m, w.transform), r = (a * Math.PI) / 180;
    o.transform.localScale = new U.Vector3(s, s, s);
    o.transform.rotation = U.Quaternion.Euler(m === "ucan_ada" ? 0 : 7, a * 3, m === "ucan_ada" ? 0 : 9);
    boya({ kok: o });
    return { o, x: GOK.x + Math.sin(r) * u, z: GOK.z + Math.cos(r) * u, y, f: Math.floor((i + 3) / 2) };
  });
};
const sahne = (w, acik, dt) => {
  if (!acik) {
    if (S.acik) {
      S.acik = false;
      S.g.visible = false;
      for (const k of S.kaya) U.Object.Destroy(k.o);
      S.kaya = [];
      window.eldoria.$simsek = 0;
      S.hud?.classList.remove("gokavi");
    }
    return;
  }
  if (!S.g) kurSahne(w);
  if (!S.acik) {
    S.acik = true;
    S.g.visible = true;
    S.kaya = kayalar(w);
    S.sonra = U.Time.time + 2.5;
    S.hud = w.hud.trackText.el.closest(".hud");
    S.hud.classList.add("gokavi");
    dugme(S.hud);
  }
  const n = U.Time.time;
  for (const k of S.kaya) k.o.transform.position = new U.Vector3(k.x, k.y + Math.sin(n * 0.35 + k.f) * 0.8, k.z);
  /* Şimşek: tek, yumuşak sönen parıltı; en az altı saniyede bir */
  if (n > S.sonra || n < S.sonra - 20) {
    S.sonra = n + 6 + Math.random() * 7;
    S.isik = 1;
    simsekCiz();
    w.sound.Play("slam", 0.35, 0, 0.35);
  }
  S.isik = Math.max(0, S.isik - dt * 2.1);
  S.simsek.visible = S.isik > 0.45;
  S.simsek.material.opacity = S.isik;
  window.eldoria.$simsek = S.isik * S.isik;
  const f = U.RenderSettings.fogColor;
  for (const m of [S.alt.material, S.ust.material]) {
    m.uniforms.uT.value = n % 5000;
    m.uniforms.uSis.value.setRGB(f.r, f.g, f.b, T.SRGBColorSpace).multiplyScalar(0.92);
    m.uniforms.uIsik.value = S.isik * S.isik;
  }
};
const dugme = (hud) => {
  if (S.dugme?.isConnected) return;
  const b = (S.dugme = document.createElement("button"));
  b.className = "gokavi-cik";
  b.textContent = "Geri dön";
  let emin = 0;
  b.addEventListener("click", () => {
    if (Date.now() - emin < 3000) return void oyun().Session?.Request("gav", 0, 0, "");
    emin = Date.now();
    b.textContent = "Emin misin?";
    setTimeout(() => (b.textContent = "Geri dön"), 3000);
  });
  hud.append(b);
};

/* ---------- Olaylar: soluk, fıçı dönüşü, sonuç ---------- */
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  if (o.T === "gav") {
    if (o.S === "basla") {
      oyun().rig.yaw = 0;
      this.hud.Banner("Fırtına Göğü", "Vur düğmesi bineğinin soluğunu yollar", 3);
      this.sound.Play("horn", 1, 0, 0.7);
    } else this.hud.Toast(`${(o.N / 10).toLocaleString("tr-TR")} saniyede bitirdin${o.Flag ? ", yeni rekorun" : ""}`, true);
    return;
  }
  const s = this.session;
  if (!gokte(s.SelfPos)) return eski(o);
  if (o.T === "tak") {
    const k = this.$ucanlar?.get(o.Src);
    if (k) k.tk = 0.5;
    this.sound.Play("swing", 0.8, 0, 0.6);
    return;
  }
  if (o.T === "swg") {
    const k = this.$ucanlar?.get(o.Src), hedef = this.Find(o.Dst);
    if (k && hedef) {
      /* bineğin ağzından üç parçalı soluk */
      const a = (k.yaw * Math.PI) / 180, i = (k.no === 4 ? 2.5 : 1.8) * k.d.olcek, yer = new U.Vector3(k.x + Math.sin(a) * i, k.y + (k.no === 4 ? 1.2 : 0.8), k.z + Math.cos(a) * i);
      const tur = SOLUK[k.no] ?? "ember", sure = Math.max(0.12, Math.hypot(hedef.transform.position.x - yer.x, hedef.transform.position.z - yer.z) / 26);
      for (let j = 0; j < 3; j++) this.fx.Shoot(yer, hedef.Chest, hedef, j * 0.07, sure, tur);
      this.sound.Play(k.no > 2 ? "fire" : "shoot", 0.55, 0, k.no > 2 ? 1.2 : 0.8);
      return;
    }
  }
  eski(o);
  if (o.T === "dmg") {
    const k = this.$gokcu?.get(o.Dst);
    if (k && Math.random() < 0.6) this.fx.Sparks(new U.Vector3(k.x, k.y + 0.8 * k.b.olcek + 0.4, k.z), new U.Color(0.6, 0.85, 1), 6, 4);
  }
});

/* ---------- Pencere ---------- */
PENCERE.gokavi = function () {
  const c = this.s.Self, q = c.Ek.q?.length === 4 ? c.Ek.q : [0, 0, 0, 0], kalan = Math.max(0, TAM - (q[2] === gunNo() ? q[3] : 0));
  this.title.text = "Gök Avı";
  this.note.text = q[0] ? `${q[0]} zafer` : "";
  this.body.Add(Text("Sınırın üstünde günlerdir fırtına var. İçinde binicisini kaybetmiş bir savaş ejderi dolanıyor, ardında yağmacılarla. Bineğine atla ve onu gökten indir.", "text"));
  if (c.Level < SEVIYE) this.body.Add(Text(`${SEVIYE}. seviyede açılır.`, "text gold"));
  this.body.Add(Text("Dalgalar", "section"));
  this.Satir("kuzgun", "1. Kuzgun Sürüsü", "Beş yırtıcı, dört yandan dalar", Text("", "text"));
  this.Satir("class_archer", "2. Yağmacılar", "Binekli okçular ve bir büyücü", Text("", "text"));
  this.Satir("gokavi", "3. Boran", "Alev soluğu, yıldırım yağmuru, yardıma gelen sürü", Text("", "text"));
  this.body.Add(Text("Ganimet", "section"));
  this.body.Add(Text("Altın, 50 şeref, 3 Kadim Toz, Efsun Taşı; şansın varsa sağlam bir eşya ya da sende olmayan bir bineğin tüyü.", "text"));
  this.body.Add(Text(kalan ? `Bugün tam ganimetli ${kalan} avın kaldı.` : "Bugünün tam ganimeti bitti, av yine de açık.", "text muted"));
  if (q[1]) this.body.Add(Text(`En hızlı avın: ${(q[1] / 10).toLocaleString("tr-TR")} saniye`, "text gold"));
  if (!c.Ek.n?.[1]) this.body.Add(Text("Uçan bineğin yok ya da seçili değil: bir savaş kartalı ödünç alırsın.", "text muted"));
  this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
  const b = Btn("Havalan", "btn primary", () => (this.Close(), this.s.Request("gav", 0, 1, "")));
  b.SetEnabled(c.Level >= SEVIYE);
  this.foot.Add(b);
};
MENU_EK.push(["gokavi", "Gök Avı", "gokavi"]);
