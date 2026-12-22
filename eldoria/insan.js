// Gerçekçi insan modelleri: doku, metal, kumaş ve ten için ayrı malzeme.
// Modeller MakeHuman'ın serbest (CC0) gövdesinden üretildi; eski iskelet ve hareketler aynen kullanılır.
const { U, R, assets } = window.eldoria;
const T = R.THREE;

const SANCAK = { fire: [0.78, 0.07, 0.045], ice: [0.07, 0.24, 0.66], shadow: [0.3, 0.085, 0.58], neutral: [0.36, 0.27, 0.17] };

/* Metalin yansıtacağı gök: üstte koyu, ufukta kor kızılı, güneş yönünde parlak. */
function gok() {
  const w = 128, h = 64, c = document.createElement("canvas");
  c.width = w;
  c.height = h;
  const g = c.getContext("2d");
  const d = g.createLinearGradient(0, 0, 0, h);
  for (const [o, r] of [[0, "#3d3f55"], [0.3, "#6a6272"], [0.47, "#c79a78"], [0.52, "#8a5f48"], [0.6, "#3a2a24"], [1, "#1a1412"]]) d.addColorStop(o, r);
  g.fillStyle = d;
  g.fillRect(0, 0, w, h);
  for (const [x, y, r, k] of [[30, 20, 16, "255,226,186"], [92, 14, 20, "170,190,235"], [64, 8, 12, "235,235,245"], [112, 30, 10, "255,190,130"]]) {
    const p = g.createRadialGradient(x, y, 0, x, y, r);
    p.addColorStop(0, `rgba(${k},1)`);
    p.addColorStop(0.35, `rgba(${k},.75)`);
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
const kap = new Map();
const V = (s) =>
  s
    .replace("#include <common>", "#include <common>\nattribute vec4 color;\nvarying vec4 vMaske;")
    .replace("#include <begin_vertex>", "#include <begin_vertex>\nvMaske = color;");
const F = (s) =>
  s
    .replace("#include <common>", "#include <common>\nvarying vec4 vMaske;\nuniform vec3 uSancak;\nuniform vec3 uParla;")
    .replace(
      "#include <map_fragment>",
      `#include <map_fragment>
{ float mt = texture2D( metalnessMap, vMetalnessMapUv ).b;
  diffuseColor.rgb *= mix( vec3( 1. ), uSancak, vMaske.x * clamp( 1.4 - 3. * mt, 0., 1. ) ); }`,
    )
    .replace(
      "#include <emissivemap_fragment>",
      `#include <emissivemap_fragment>
{ float fr = pow( 1. - abs( dot( normalize( vNormal ), normalize( vViewPosition ) ) ), 1.6 );
  totalEmissiveRadiance += diffuseColor.rgb * vMaske.y * 1.25 + diffuseColor.rgb * vec3( .10, .035, .02 ) * vMaske.w;
  totalEmissiveRadiance += uParla * vMaske.z * ( .16 + 1.15 * fr ); }`,
    );

/** Bir modelin bir sancaktaki malzemesi; aynısı bütün askerlerde paylaşılır. */
export function malzeme(ad, sancak, parla = null) {
  const k = ad + sancak;
  if (!parla && kap.has(k)) return kap.get(k);
  GOK ??= gok();
  const r = R.texture("Insan/" + ad + "_r", { flip: false });
  const o = R.texture("Insan/" + ad + "_o", { flip: false, srgb: false });
  const m = new T.MeshStandardMaterial({
    map: r, roughnessMap: o, metalnessMap: o, bumpMap: o, bumpScale: 1.6,
    roughness: 1, metalness: 1, envMap: GOK, envMapIntensity: 1, side: T.DoubleSide, alphaTest: 0.42,
  });
  R.patch(m, {
    rim: 0.28, extraV: V, extraF: F,
    uniforms: { uSancak: { value: new T.Color(...SANCAK[sancak]) }, uParla: { value: parla ?? new T.Color(0, 0, 0) } },
  });
  m.name = "Gercek";
  if (!parla) kap.set(k, m);
  return m;
}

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
  if (!assets.urls["Insan/" + ad + "_r"]) return n;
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
    const m = malzeme(ad, sancak, new T.Color(0, 0, 0));
    m.envMapIntensity = 2.3;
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
