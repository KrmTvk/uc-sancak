// Gerçekçi insan modelleri: doku, metal, kumaş ve ten için ayrı malzeme.
// Modeller MakeHuman'ın serbest (CC0) gövdesinden üretildi; eski iskelet ve hareketler aynen kullanılır.
const { U, R, assets } = window.eldoria;
const T = R.THREE;

const SANCAK = { fire: [0.6, 0.045, 0.035], ice: [0.055, 0.18, 0.52], shadow: [0.23, 0.07, 0.46], neutral: [0.3, 0.225, 0.14] };

/* Özel boyalı ejderler: Aybars ak, Boran fırtına rengi */
const OZEL = { ak: { boz: 1, agar: 4.4, renk: [1, 1, 1.03] }, firtina: { boz: 1, agar: 2.9, renk: [0.6, 0.8, 1.25] } };

/* Metalin yansıtacağı gök: üstte mavi-gri, ufukta açık altın, altta toprak; güneş tarafı çok parlak. */
function gok() {
  const w = 256, h = 128, c = document.createElement("canvas");
  c.width = w;
  c.height = h;
  const g = c.getContext("2d");
  const d = g.createLinearGradient(0, 0, 0, h);
  for (const [o, r] of [[0, "#46586f"], [0.22, "#7d92a8"], [0.4, "#c3ccd2"], [0.485, "#f3e2c4"], [0.515, "#a98c68"], [0.58, "#5d4a38"], [0.78, "#33291f"], [1, "#1b1612"]]) d.addColorStop(o, r);
  g.fillStyle = d;
  g.fillRect(0, 0, w, h);
  // ufukta dağ ve ağaç karaltısı: düz bir çizgi yerine kırık yansıma
  g.fillStyle = "rgba(58,52,48,.85)";
  g.beginPath();
  g.moveTo(0, h * 0.52);
  for (let x = 0; x <= w; x += 6) g.lineTo(x, h * (0.468 - 0.035 * Math.abs(Math.sin(x * 0.09) + 0.6 * Math.sin(x * 0.23 + 1))));
  g.lineTo(w, h * 0.52);
  g.fill();
  for (const [x, y, r, k] of [[60, 34, 34, "255,240,210"], [60, 34, 12, "255,255,250"], [184, 26, 44, "205,220,240"], [128, 14, 26, "235,238,245"], [226, 58, 18, "255,214,160"], [20, 60, 14, "255,206,150"]]) {
    const p = g.createRadialGradient(x, y, 0, x, y, r);
    p.addColorStop(0, `rgba(${k},1)`);
    p.addColorStop(0.35, `rgba(${k},.7)`);
    p.addColorStop(1, `rgba(${k},0)`);
    g.fillStyle = p;
    g.fillRect(0, 0, w, h);
  }
  const t = new T.CanvasTexture(c);
  t.mapping = T.EquirectangularReflectionMapping;
  t.colorSpace = T.SRGBColorSpace;
  return t;
}

let GOK;
const AN = { value: 0 };
R.hooks.push((dt) => (AN.value = (AN.value + (dt || 0)) % 628.3));
const kap = new Map();
const ORTAM = 1.05;
const V = (s) =>
  s
    .replace("#include <common>", "#include <common>\nattribute vec4 color;\nvarying vec4 vMaske;\nvarying vec3 vYer, vYon;")
    .replace("#include <begin_vertex>", "#include <begin_vertex>\nvMaske = color; vYer = position; vYon = normal;");
const F = (s) =>
  s
    .replace("#include <common>", "#include <common>\nvarying vec4 vMaske;\nvarying vec3 vYer, vYon;\nuniform highp sampler2DArray uNorm;\nuniform vec3 uSancak;\nuniform float uAgar, uBoz;\nuniform vec3 uOzel;\nuniform vec3 uParla;\nuniform float uAn;\nfloat dKat = 0.;")
    .replace(
      "#include <map_fragment>",
      `#include <map_fragment>
{ float mt = texture2D( metalnessMap, vMetalnessMapUv ).b;
  /* güçlü renk verilen canavar (kar domuzu, ruh kurdu...): önce ağarır, sonra boyanır; gözü ve tamgası kendi renginde kalır */
  float bk = max( uBoz, smoothstep( 1.45, 2.1, max( diffuse.r, max( diffuse.g, diffuse.b ) ) ) ); vec3 tx = diffuseColor.rgb / max( diffuse, vec3( .001 ) ); float gr = dot( tx, vec3( .3, .59, .11 ) );
  diffuseColor.rgb = mix( mix( tx, uOzel * gr * uAgar / ( 1. + gr * uAgar * .75 ) * 1.25, bk * .92 ) * diffuse, tx * mix( vec3( 1. ), diffuse / max( diffuse.r, max( diffuse.g, diffuse.b ) ), .35 ), vMaske.y );
  diffuseColor.rgb *= mix( vec3( 1. ), uSancak, vMaske.x * clamp( 1.4 - 3. * mt, 0., 1. ) );
  /* yakından bakınca metalde dövme izi, kumaşta dokuma */
  float yk = smoothstep( 5.5, 2.5, length( vViewPosition ) ) * ( 1. - vMaske.w ); vec3 an = abs( vYon ); vec2 u = an.x > an.y && an.x > an.z ? vYer.zy : an.y > an.z ? vYer.xz : vYer.xy; vec2 ux = dFdx( u ), uy = dFdy( u );
  if( yk > .01 ) dKat = ( mt > .5 ? textureGrad( uNorm, vec3( u * 1.6, 13. ), ux * 1.6, uy * 1.6 ).z * .55 : textureGrad( uNorm, vec3( u * 2.6, 14. ), ux * 2.6, uy * 2.6 ).z ) * yk;
  diffuseColor.rgb *= 1. + ( dKat - .5 * yk ) * ( mt > .5 ? .10 : .20 ); }`,
    )
    .replace(
      "#include <normal_fragment_maps>",
      `#include <normal_fragment_maps>
{ vec3 q0 = dFdx( - vViewPosition ), q1 = dFdy( - vViewPosition ), r1 = cross( q1, normal ), r2 = cross( normal, q0 ); float dt = dot( q0, r1 ); vec2 g = vec2( dFdx( dKat ), dFdy( dKat ) ) * .0035; normal = normalize( abs( dt ) * normal - sign( dt ) * ( g.x * r1 + g.y * r2 ) ); }`,
    )
    .replace(
      "#include <emissivemap_fragment>",
      `#include <emissivemap_fragment>
{ float fr = pow( 1. - abs( dot( normalize( vNormal ), normalize( vViewPosition ) ) ), 1.6 );
  totalEmissiveRadiance += diffuseColor.rgb * vMaske.y * 1.25 + diffuseColor.rgb * vec3( .10, .035, .02 ) * vMaske.w;
  /* artı silah: metal görünür kalır, kabzadan uca ışık dalgası akar, kenarlar ışır */
  float bc = vYer.z * 1.4 + vYer.y * .8, b1 = pow( .5 + .5 * sin( bc * 5. - uAn * 3.4 ), 7. ), b2 = .5 + .5 * sin( bc * 23. + uAn * 2.1 + sin( bc * 7. ) * 2. );
  totalEmissiveRadiance += uParla * vMaske.z * ( .06 + .42 * fr * fr + b1 * ( .3 + .5 * b2 ) ); }`,
    )
    .replace(
      "#include <opaque_fragment>",
      `#ifdef USE_FOG
if( uLambaN > 0 ){ vec3 dL = vec3( 0. ), pL = vec3( 0. ); lambaIsik( inverseTransformDirection( normal, viewMatrix ), .10 + 1.1 * metalnessFactor, dL, pL ); outgoingLight += diffuseColor.rgb * dL * ( 1. - .4 * metalnessFactor ) + pL * mix( vec3( .5 ), diffuseColor.rgb * 2.2, metalnessFactor ); }
#endif
#include <opaque_fragment>`,
    );

/** Kanat parçaları gövdeyle aynı dokuyu kullanır. */
const DOKU = (ad) => ad.replace(/_(ic|dis|kanat)$/, "");
/** Bir modelin bir sancaktaki malzemesi; aynısı bütün askerlerde paylaşılır. */
export function malzeme(ad, sancak, parla = null) {
  ad = DOKU(ad);
  const k = ad + sancak;
  if (!parla && kap.has(k)) return kap.get(k);
  GOK ??= gok();
  const r = R.texture("Insan/" + ad + "_r", { flip: false });
  const o = R.texture("Insan/" + ad + "_o", { flip: false, srgb: false });
  const m = new T.MeshStandardMaterial({
    map: r, roughnessMap: o, metalnessMap: o, bumpMap: o, bumpScale: 2.1,
    roughness: 1, metalness: 1, envMap: GOK, envMapIntensity: ORTAM, side: T.DoubleSide, alphaTest: 0.42,
  });
  R.patch(m, {
    rim: 0.28, extraV: V, extraF: F,
    uniforms: { ...globalThis.$doku.lamba, uNorm: globalThis.$doku.norm, uSancak: { value: new T.Color(...(SANCAK[sancak] ?? SANCAK.neutral)) }, uAgar: { value: OZEL[sancak]?.agar ?? { boar: 2.9, spider: 1.7 }[ad] ?? 1.2 }, uBoz: { value: OZEL[sancak]?.boz ?? 0 }, uOzel: { value: new T.Vector3(...(OZEL[sancak]?.renk ?? [1, 1, 1])) }, uParla: { value: parla ?? new T.Color(0, 0, 0) }, uAn: AN },
  });
  m.name = "Gercek";
  if (!parla) kap.set(k, m);
  return m;
}

/* Gece ve kapalı havada metal, gündüz göğünü yansıtmasın */
R.hooks.push(() => {
  const c = R.hemi.color, k = Math.min(1.1, 0.16 + (c.r * 0.3 + c.g * 0.59 + c.b * 0.11) * R.hemi.intensity * 1.05);
  for (const m of kap.values()) m.envMapIntensity = ORTAM * k;
});

/* Eski düz renkli modeller (golem, ağaç, kale, hayvanlar): taş ve ahşap gibi pürüz eklenir. */
let DETAY;
function detay() {
  const n = 256, c = document.createElement("canvas");
  c.width = c.height = n;
  const g = c.getContext("2d");
  const im = g.createImageData(n, n);
  const kat = [4, 8, 16, 32, 64, 128].map((f) => ({ f, d: Float32Array.from({ length: f * f }, () => Math.random()) }));
  const yum = (t) => t * t * (3 - 2 * t);
  for (let y = 0; y < n; y++)
    for (let x = 0; x < n; x++) {
      let v = 0, a = 0;
      kat.forEach(({ f, d }, i) => {
        const u = (x / n) * f, w = (y / n) * f, x0 = Math.floor(u), y0 = Math.floor(w), fx = yum(u - x0), fy = yum(w - y0);
        const s = (p, q) => d[(q % f) * f + (p % f)];
        const k = [0.5, 0.7, 0.9, 0.8, 0.7, 0.5][i];
        v += k * ((s(x0, y0) * (1 - fx) + s(x0 + 1, y0) * fx) * (1 - fy) + (s(x0, y0 + 1) * (1 - fx) + s(x0 + 1, y0 + 1) * fx) * fy);
        a += k;
      });
      const b = Math.max(0, Math.min(255, 128 + (v / a - 0.5) * 520));
      im.data.set([b, b, b, 255], (y * n + x) * 4);
    }
  g.putImageData(im, 0, 0);
  const t = new T.CanvasTexture(c);
  t.wrapS = t.wrapT = T.RepeatWrapping;
  t.anisotropy = 4;
  return t;
}
function puruz(m) {
  if (m.userData.puruz) return;
  m.userData.puruz = true;
  const once = m.onBeforeCompile, anahtar = m.customProgramCacheKey;
  m.onBeforeCompile = (l, r) => {
    once(l, r);
    l.uniforms.uDetay = { value: (DETAY ??= detay()) };
    l.vertexShader = l.vertexShader.replace("#include <common>", "#include <common>\nvarying vec3 vDP;\nvarying vec3 vDN;").replace("#include <begin_vertex>", "#include <begin_vertex>\nvDP = position; vDN = normal;");
    l.fragmentShader = l.fragmentShader
      .replace("#include <common>", "#include <common>\nvarying vec3 vDP;\nvarying vec3 vDN;\nuniform sampler2D uDetay;")
      .replace(
        "#include <map_fragment>",
        `#include <map_fragment>
vec3 dW = pow( abs( normalize( vDN ) ), vec3( 3. ) ); dW /= dW.x + dW.y + dW.z;
vec3 dP = vDP * .62;
float dH = texture2D( uDetay, dP.zy ).r * dW.x + texture2D( uDetay, dP.xz ).r * dW.y + texture2D( uDetay, dP.xy ).r * dW.z;
diffuseColor.rgb *= .66 + .68 * dH;`,
      )
      .replace(
        "#include <normal_fragment_maps>",
        `#include <normal_fragment_maps>
{ vec3 sX = dFdx( - vViewPosition ), sY = dFdy( - vViewPosition ), r1 = cross( sY, normal ), r2 = cross( normal, sX );
  float dt = dot( sX, r1 ); vec2 g = vec2( dFdx( dH ), dFdy( dH ) ) * .085;
  normal = normalize( abs( dt ) * normal - sign( dt ) * ( g.x * r1 + g.y * r2 ) ); }`,
      );
  };
  m.customProgramCacheKey = () => anahtar.call(m) + "|detay";
  m.needsUpdate = true;
}
const eskiMalzeme = assets.material;
assets.material = (ad) => {
  const t = eskiMalzeme(ad);
  if (t.kind === "Palette" && t.$m) puruz(t.$m);
  return t;
};
/** Dünya kurulunca kale, ev, ağaç gibi sabit parçaların malzemesini de işler. */
export function dunyaPuruz() {
  const paletler = new Set(["fire", "ice", "shadow", "neutral"].map((s) => R.texture("Textures/palette_" + s, { flip: false, nearest: true })));
  R.scene.traverse((o) => {
    for (const m of [o.material].flat()) if (m?.isMeshLambertMaterial && paletler.has(m.map)) puruz(m);
  });
}

const eskiSpawn = assets.spawn;
assets.spawn = (ad, ...a) => {
  const n = eskiSpawn(ad, ...a);
  if (!assets.urls["Insan/" + DOKU(ad) + "_r"]) return n;
  const agac = [];
  n.$o.traverse((h) => h.isMesh && agac.push(h));
  const o = n.GetComponentInChildren(U.Renderer);
  let sancak = "fire";
  const kur = (m) => {
    for (const h of agac) {
      h.material = m;
      h.castShadow = h.receiveShadow = true;
      h.userData.glow = false;
    }
  };
  o.$changed = () => {
    sancak = o.mats[0]?.name?.split("_")[1] ?? "neutral";
    o.own = false;
    kur(o.$parla ? malzeme(ad, sancak, o.$parla) : malzeme(ad, sancak));
    if (o.$parla) o.own = true;
    o.$tint();
  };
  o.$tint = () => {
    const h = o.block?.v._BaseColor;
    if (!h && !o.own) return;
    if (!o.own) {
      if (h.r === 1 && h.g === 1 && h.b === 1) return;
      o.own = true;
      const e = agac[0].material, m = e.clone();
      m.onBeforeCompile = e.onBeforeCompile;
      m.customProgramCacheKey = e.customProgramCacheKey;
      kur(m);
    }
    agac[0].material.color.setRGB(h?.r ?? 1, h?.g ?? 1, h?.b ?? 1);
  };
  /* Güçlü silah ışıltısı: renk verilirse yalnız bu karakterin malzemesi ayrılır */
  o.$isilti = (renk) => {
    o.$parla = renk;
    o.$changed();
  };
  /* Karakter seçme ekranı: yüz ve zırh daha aydınlık dursun */
  o.$vitrin = () => {
    const m = malzeme(ad, sancak, o.$parla ?? new T.Color(0, 0, 0));
    m.envMapIntensity = 1.35;
    kur(m);
    o.own = true;
  };
  o.$changed();
  return n;
};

/* Dokular yükleme ekranındayken çözülsün; yoksa karakter ilk an görünmez. */
const eskiHazirla = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  for (const k in assets.urls) if (k.startsWith("Insan/") && (!/_k_/.test(k) || /npc_|warrior_k|mage_k|archer_k/.test(k))) R.texture(k, { flip: false, srgb: k.endsWith("_r") });
  // Kadın adı taşıyan köylüler kadın görünür
  const kadin = { trainer_fire: "npc_trainer_k", trainer_shadow: "npc_trainer_k", merchant_ice: "npc_merchant_k" };
  const koy = JSON.parse(metin["Data/npcs"]);
  for (const n of koy) if (kadin[n.id] && assets.urls["Insan/" + kadin[n.id] + "_r"]) n.model = kadin[n.id];
  metin["Data/npcs"] = JSON.stringify(koy);
  return eskiHazirla?.(metin);
};
