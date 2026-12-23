// Gerçekçi malzemeler: kesme taş, kiremit, ahşap, mermer, kaya, çim, toprak... (1.3.0)
// Dokular gorsel/doku.py ile sıfırdan üretilir. Yapıların doku koordinatları tools/kapla.py ile modellere işlenir.
const { R } = window.eldoria;
const T = R.THREE;
const N = 512;
export const KAT = ["cim", "toprak", "cakil", "kar", "kum", "tas", "kesme", "moloz", "kiremit", "kalas", "ahsap", "kabuk", "kaya", "metal", "kumas", "siva", "mermer"];
const no = Object.fromEntries(KAT.map((k, i) => [k, i]));
/* Parlaklık: taş mat, mermer ve metal parlak */
const PARLA = [0.05, 0.03, 0.12, 0.2, 0.08, 0.16, 0.1, 0.1, 0.16, 0.08, 0.1, 0.03, 0.1, 0.75, 0.03, 0.02, 0.42];

const dizi = (b, srgb, veri) => {
  const t = new T.DataArrayTexture(veri ?? new Uint8Array(b * b * 4 * KAT.length).fill(128), b, b, KAT.length);
  t.format = T.RGBAFormat;
  t.type = T.UnsignedByteType;
  t.wrapS = t.wrapT = T.RepeatWrapping;
  t.magFilter = T.LinearFilter;
  t.minFilter = T.LinearMipmapLinearFilter;
  t.generateMipmaps = true;
  t.anisotropy = 8;
  if (srgb) t.colorSpace = T.SRGBColorSpace;
  t.needsUpdate = true;
  return t;
};
const renk = { value: dizi(1, true) }, norm = { value: dizi(1, false) };

const resim = (u) => new Promise((ok, red) => {
  const i = new Image();
  i.onload = () => ok(i);
  i.onerror = () => red(new Error("doku yüklenemedi: " + u));
  i.src = u;
});
/** Dokuları açıp ekran kartına hazırlar; yükleme ekranı bunu bekler. Biri açılmazsa düz renkle devam edilir. */
async function yukle(urls) {
  const a = new Uint8Array(N * N * 4 * KAT.length), b = new Uint8Array(a.length);
  const c = document.createElement("canvas");
  c.width = N * 3;
  c.height = N;
  const g = c.getContext("2d", { willReadFrequently: true });
  a.fill(128);
  b.fill(128);
  const sira = KAT.map((k) => [resim(urls["Doku/" + k + "_c"]), resim(urls["Doku/" + k + "_n"])]);
  for (let k = 0; k < KAT.length; k++) {
    try {
      const [r, n] = await Promise.all(sira[k]);
      g.drawImage(r, 0, 0);
      const x = g.getImageData(0, 0, N, N).data;
      g.drawImage(n, 0, 0);
      const y = g.getImageData(0, 0, N * 3, N).data;
      let o = N * N * 4 * k;
      for (let s = N - 1; s >= 0; s--) // yukarı yön +v olsun diye satırlar ters
        for (let i = 0, p = s * N * 4, q = s * N * 12; i < N; i++, p += 4, q += 4, o += 4) {
          a[o] = x[p];
          a[o + 1] = x[p + 1];
          a[o + 2] = x[p + 2];
          a[o + 3] = 255;
          b[o] = y[q];
          b[o + 1] = y[q + N * 4];
          b[o + 2] = y[q + N * 8];
          b[o + 3] = 255;
        }
    } catch (h) {
      console.warn(h.message);
    }
  }
  renk.value = dizi(N, true, a);
  norm.value = dizi(N, false, b);
  for (const t of [renk.value, norm.value]) t.onUpdate = () => (t.source.data.data = null); // kopyası bellekte kalmasın
}

/* 0 kuru, 1 sırılsıklam: yağmurda hava.js artırır */
const islak = { value: 0 };
/* Gece ışıkları: en yakın sekiz meşale, mangal, fener ya da kristal çevresini aydınlatır (yerlerini hava.js seçer) */
const LN = 8;
const lamba = { uLamba: { value: Array.from({ length: LN }, () => new T.Vector4()) }, uLambaR: { value: Array.from({ length: LN }, () => new T.Vector3()) }, uLambaN: { value: 0 } };
T.ShaderChunk.fog_pars_fragment = T.ShaderChunk.fog_pars_fragment.replace(
  /#endif\s*$/,
  `uniform vec4 uLamba[ ${LN} ]; uniform vec3 uLambaR[ ${LN} ]; uniform int uLambaN;
void lambaIsik( vec3 n, float g, inout vec3 dif, inout vec3 par ){
  vec3 r = reflect( normalize( vWorldP - cameraPosition ), n );
  for( int i = 0; i < ${LN}; i ++ ){ if( i >= uLambaN ) break; vec3 d = uLamba[ i ].xyz - vWorldP; float u = length( d ), w = uLamba[ i ].w;
    if( u < w ){ d /= max( u, .01 ); float z = 1. - u / w; dif += uLambaR[ i ] * z * z * ( .28 + .72 * max( dot( n, d ), 0. ) ); par += uLambaR[ i ] * g * z * pow( max( dot( r, d ), 0. ), 28. ); } } }
#endif`,
);
/** n: dünya eksenlerinde yüzey yönü, g: parlaklık */
const LAMBA = (n, g, k = 1) => `#ifdef USE_FOG
if( uLambaN > 0 ){ vec3 dL = vec3( 0. ), pL = vec3( 0. ); lambaIsik( ${n}, ${g}, dL, pL ); outgoingLight += diffuseColor.rgb * dL * ${k.toFixed(2)} / ( 1. + .35 * dL ) + pL; }
#endif
`;
const ORTAK = `
uniform highp sampler2DArray uRenk, uNorm; uniform float uIslak;
float dGl = 0., dSu = 0.; vec3 dRk = vec3( 1. );
const float PARLA[ ${KAT.length} ] = float[ ${KAT.length} ]( ${PARLA.map((v) => v.toFixed(2)).join(", ")} );
`;
/* Güneş parıltısı ve eğik açıda gök yansıması; gölgede kalan yer parlamaz */
const PARILTI = `#include <lights_fragment_end>
vec3 dYan = vec3( 0. );
if( dGl > .01 ){ vec3 vd = normalize( vViewPosition ), sd = normalize( ( viewMatrix * vec4( uSunDir, 0. ) ).xyz );
  float g = clamp( dot( reflectedLight.directDiffuse, vec3( 1. ) ) / max( dot( diffuseColor.rgb, vec3( 1. ) ), .01 ), 0., 1.3 );
  float nh = max( dot( normal, normalize( vd + sd ) ), 0. ), fr = pow( 1. - clamp( dot( vd, normal ), 0., 1. ), 4. );
  dYan = uFogSun * pow( nh, mix( 14., 70., dGl ) ) * dGl * g * 1.1 + uFogTop * fr * dGl * .8;
  if( dSu > .01 ){ vec3 rv = reflect( - vd, normal ); float ry = dot( rv, normalize( ( viewMatrix * vec4( 0., 1., 0., 0. ) ).xyz ) );
    dYan += mix( fogColor, uFogTop, smoothstep( .05, .75, ry ) ) * dSu * ( .16 + .84 * pow( 1. - clamp( dot( vd, normal ), 0., 1. ), 4. ) ); } }`;
const parilti = (s) => s.replace("#include <lights_fragment_end>", PARILTI).replace("#include <opaque_fragment>", "outgoingLight += dYan * dRk;\n" + LAMBA("inverseTransformDirection( normal, viewMatrix )", "dGl * .55 + dSu * .7") + "#include <opaque_fragment>");

const GURULTU = `
float gH( vec3 p ){ p = fract( p * vec3( .1031, .1030, .0973 ) ); p += dot( p, p.yxz + 33.33 ); return fract( ( p.x + p.y ) * p.z ); }
float gN( vec3 p ){ vec3 i = floor( p ), f = fract( p ); f = f * f * ( 3. - 2. * f ); vec2 e = vec2( 0., 1. );
  return mix( mix( mix( gH( i ), gH( i + e.yxx ), f.x ), mix( gH( i + e.xyx ), gH( i + e.yyx ), f.x ), f.y ), mix( mix( gH( i + e.xxy ), gH( i + e.yxy ), f.x ), mix( gH( i + e.xyy ), gH( i + e.yyy ), f.x ), f.y ), f.z ); }
/** çatlak: iki en yakın hücre merkezinin uzaklık farkı */
float gV( vec2 p ){ vec2 i = floor( p ), f = p - i, m = vec2( 9. ); for( int a = - 1; a < 2; a ++ ) for( int b = - 1; b < 2; b ++ ){ vec2 g = vec2( a, b ); float d = length( g + vec2( gH( vec3( i + g, 11. ) ), gH( vec3( i + g, 17. ) ) ) - f ); if( d < m.x ) m = vec2( d, m.x ); else if( d < m.y ) m.y = d; } return m.y - m.x; }
/** benek: en yakın rastgele noktaya uzaklık / o noktanın yarıçapı */
float gB( vec2 p ){ vec2 i = floor( p ), f = p - i; float d = 9.; for( int a = - 1; a < 2; a ++ ) for( int b = - 1; b < 2; b ++ ){ vec2 g = vec2( a, b ); float h = gH( vec3( i + g, 3. ) ), k = gH( vec3( i + g, 7. ) ); d = min( d, length( g + vec2( h, k ) - f ) / mix( .08, .42, fract( h * 7.3 + k * 3.1 ) ) ); } return d; }
`;
/* ---------- Yapılar, kayalar, eşyalar ve palet boyalı yaratıklar ---------- */
const dunyaPalet = (r) => R.texture((R.FAC.includes(r) ? "Textures/dunya_" : "Textures/palette_") + r, { flip: false, nearest: true });
function palet(r, o = {}) {
  const m = new T.MeshLambertMaterial({ map: R.texture("Textures/palette_" + r, { flip: false, nearest: true }) });
  R.patch(m, {
    ...o,
    rim: Math.min(o.rim ?? 0.9, 0.45) * 0.5,
    uniforms: { uRenk: renk, uNorm: norm, uIslak: islak, ...lamba, uDunya: { value: dunyaPalet(r) }, uKar: { value: r === "ice" ? 1 : 0 } },
    extraV: (s) =>
      s
        .replace("#include <common>", "#include <common>\nattribute vec2 uv1; attribute vec4 _mal; varying vec3 vWN; varying vec2 vU1; varying vec4 vMal; varying vec3 vDP, vDN;")
        .replace("#include <begin_vertex>", "#include <begin_vertex>\n{ vec3 wn = objectNormal;\n#ifdef USE_INSTANCING\nwn = mat3( instanceMatrix ) * wn;\n#endif\nvWN = normalize( mat3( modelMatrix ) * wn ); }\nvDP = position; vDN = normal; vU1 = uv1; vMal = vec4( _mal.x * 255., _mal.yzw );"),
    extraF: (s) =>
      parilti(s)
        .replace("#include <common>", "#include <common>" + ORTAK + "uniform sampler2D uDunya; uniform float uKar; varying vec2 vU1; varying vec4 vMal; varying vec3 vDP, vDN; varying vec3 vWN; vec3 dN = vec3( 0., 0., 1. ); float dH = 0., dKar = 0.;" + GURULTU)
        .replace(
          "#include <map_fragment>",
          `
vec2 dU = dFdx( vU1 ), dV = dFdy( vU1 );
if( vMal.x > 17.5 ){ /* tezgâh malları: 18 meyve, 19 cam ve taş, 20 sırlı çömlek, 21 balık, 22 ekmek, 23 kristal, 24 buz, 25 mantar, 26 kemik, 27 saman, 28 parlak metal, 29 kor kaya */
  float tur = floor( vMal.x + .5 ), nv = min( abs( dot( normalize( vNormal ), normalize( vViewPosition ) ) ), 1. ); vec3 c = texture2D( uDunya, vMapUv ).rgb;
  float b1 = texture( uNorm, vec3( vDP.xz * 1.9 + vDP.y * 1.2, 15. ) ).z, b2 = texture( uNorm, vec3( vDP.xy * 6.5 + vDP.z * 4.3, 15. ) ).z;
  if( tur < 18.5 ){ c = pow( c, vec3( 1.12 ) ) * 1.75; c *= .78 + .44 * b1; c = mix( c, c * vec3( 1.30, 1.18, .70 ), smoothstep( .50, .78, b1 ) * .5 ); c *= 1. - .16 * smoothstep( .58, .76, b2 ); totalEmissiveRadiance += c * ( uFogTop * .16 + uFogSun * .10 ) * mix( .3, 1., vMal.y ); dH = b2 * .08; dGl = .34 * vMal.y * vMal.y; }
  else if( tur < 19.5 ){ float sise = step( .0005, vU1.x ) * step( .0005, abs( vU1.x - .5 ) + abs( vU1.y - .5 ) ), bos = sise * smoothstep( .565, .585, vU1.y ), kabar = sise * ( 1. - bos ) * smoothstep( .54, .565, vU1.y );
    vec3 sivi = c * ( .30 + .95 * pow( nv, 1.3 ) ); sivi += sivi * kabar * .8; c = mix( sivi, vec3( .26, .32, .31 ) * ( 1.35 - nv ) + c * .10, bos );
    totalEmissiveRadiance += c * ( uFogTop * .30 + uFogSun * .22 ) * pow( nv, 1.5 ) * ( 1. - .8 * bos ); dGl = 1.25; dSu = .5; }
  else if( tur < 20.5 ){ c *= .80 + .40 * b1; c *= 1. - .25 * smoothstep( .60, .80, b2 ); dH = b1 * .06; dGl = .85; dSu = .14; }
  else if( tur < 21.5 ){ vec2 g = vec2( vU1.x * 58., vU1.y * 52. ); g.y += .5 * mod( floor( g.x ), 2. ); vec2 h = fract( g ) - vec2( .15, .5 ); float pl = smoothstep( .75, .25, length( h * vec2( .9, 1.25 ) ) ) * smoothstep( .10, .24, vU1.x ) * smoothstep( .95, .82, vU1.x );
    pl = mix( .5, pl, clamp( 1.6 - fwidth( g.x ) * 1.6, 0., 1. ) ); c *= .88 + .16 * pl + .30 * ( b1 - .5 ); c += vec3( .10, .14, .18 ) * ( .2 + .8 * pow( 1. - nv, 1.5 ) ) * .6; dH = pl * .035; dGl = 1.05; dSu = .22; }
  else if( tur < 22.5 ){ c *= .56 + .88 * b1; c = mix( c, vec3( .60, .47, .32 ), smoothstep( .52, .74, b2 ) * .38 * clamp( vWN.y, 0., 1. ) ); dH = b1 * .5 + b2 * .35; dGl = .08; }
  else if( tur < 23.5 ){ /* ışıyan kristal: dipte koyu, uçta aydınlık; içinde çatlak ve sis */
    vec3 k = texture2D( map, vMapUv ).rgb; float h = vU1.y, kv = vU1.x * 40., da = gN( vDP * vec3( 5., 1.7, 5. ) + kv ) * .65 + gN( vDP * vec3( 13., 4.5, 13. ) + kv ) * .35, ct = smoothstep( .10, .0, abs( fract( dot( vDP, vec3( 1.9, 2.6, 1.3 ) ) + kv + da * .9 ) - .5 ) ) * smoothstep( .45, .62, gN( vDP * 3.1 + kv ) ), ke = pow( 1. - nv, 2. );
    vec3 ic = k * k * mix( .12, 1.05, smoothstep( .0, .95, h ) ) * ( .35 + 1.25 * da ); ic += ( k * .7 + .12 ) * ct * .55; ic = mix( ic, k * .55 + .42, ke * ( .25 + .5 * h ) );
    totalEmissiveRadiance += ic * ( .55 + .75 * h ); c = k * .22; dGl = 1.3; dSu = .55; }
  else if( tur < 24.5 ){ /* buz: derini koyu, kenarı açık; çatlak ve kırağı */
    float kv = vU1.x * 40., da = gN( vDP * vec3( 3.6, 1.3, 3.6 ) + kv ) * .6 + gN( vDP * vec3( 9., 3., 9. ) + kv ) * .4, ct = smoothstep( .07, .0, abs( fract( dot( vDP, vec3( 1.3, 1.7, .9 ) ) + kv + da * 1.1 ) - .5 ) ) * smoothstep( .42, .60, gN( vDP * 2.3 + kv ) ), ke = pow( 1. - nv, 1.5 ); c = mix( vec3( .030, .125, .185 ), vec3( .40, .64, .76 ), clamp( .06 + .72 * ke + .95 * ( da - .34 ), 0., 1. ) ); c += vec3( .42, .50, .54 ) * ct * .55;
    float kr = smoothstep( .52, .86, vWN.y * .55 + gN( vDP * 17. + kv ) * .40 + b2 * .18 + ( .16 - vU1.y ) * 1.6 ); c = mix( c, vec3( .72, .80, .86 ) * ( .7 + .5 * b2 ), kr * .9 ); totalEmissiveRadiance += c * ( uFogTop * .34 + uFogSun * .10 ) * ( .35 + .65 * ke ); dGl = mix( 1.3, .2, kr ); dSu = .75 * ( 1. - kr ); }
  else if( tur < 25.5 ){ /* mantar: 0-1 şapka, 1-2 solungaç, 2-3 sap; vMal.z ışıma */
    vec3 k = c;
    if( vU1.y < 1. ){ float r = vU1.y, gu = gN( vDP * 7. ), be = smoothstep( 1.05, .70, gB( vDP.xz * mix( 24., 8.5, vMal.z ) ) + ( gu - .5 ) * .9 + r * .55 ) * smoothstep( .98, .60, r ); c = mix( c, vec3( dot( c, vec3( .4, .4, .2 ) ) ) * vec3( 1.10, .92, .80 ), .52 ); c *= mix( .55, 1.25, r * r ) * ( .62 + .76 * gu ); c *= 1. - .16 * smoothstep( .55, 1., r ) * ( .5 + .5 * sin( vU1.x * 440. ) ) * clamp( 1.4 - fwidth( vU1.x ) * 160., 0., 1. ); c = mix( c, c * 1.5 + vec3( .13, .115, .09 ) * ( .6 + .8 * b2 ), be * .85 ); dH = gu * .10 + be * .30; dGl = .42; totalEmissiveRadiance += k * pow( 1. - nv, 2.5 ) * vMal.z * .7; }
    else if( vU1.y < 2. ){ float g = abs( fract( vU1.x * 64. ) - .5 ) * 2.; g = mix( .55, g, clamp( 1.5 - fwidth( vU1.x * 64. ) * 1.5, 0., 1. ) ); c *= .30 + .85 * g; totalEmissiveRadiance += texture2D( map, vMapUv ).rgb * vMal.z * ( .25 + .95 * g ) * mix( 1.5, .5, vU1.y - 1. ); dGl = .10; }
    else { float t = texture( uNorm, vec3( vU1.x * 2.6, vU1.y * .34, 15. ) ).z; c *= .55 + .90 * t; c = mix( c, c * vec3( .62, .50, .36 ), smoothstep( 2.35, 2., vU1.y ) * .7 ); totalEmissiveRadiance += c * vMal.z * smoothstep( 2.4, 3., vU1.y ) * .35; dH = t * .22; dGl = .16; } }
  else if( tur < 26.5 ){ /* kemik */
    float gu = gN( vDP * 4.3 ) * .6 + gN( vDP * 11. ) * .4; c *= .72 + .52 * gu; c = mix( c * vec3( .40, .29, .19 ), c * vec3( 1., .94, .82 ), smoothstep( .22, .84, vMal.y + ( gu - .5 ) * .7 ) ); c *= 1. - .40 * smoothstep( .035, .0, abs( gN( vDP * vec3( 6., 2.2, 6. ) + 5. ) - .5 ) ) * smoothstep( .50, .66, gu ); c *= .88 + .24 * b2; dH = gu * .10 + b2 * .12; dGl = .20; }
  else if( tur < 27.5 ){ /* saman: üst üste binmiş saplar */
    vec3 k = c * .34; float eg = gN( vDP * 2.7 ) + gN( vDP * 7. ) * .3, en = 0., pay = clamp( 1.7 - length( fwidth( vU1 ) ) * 60., 0., 1. );
    for( int i = 0; i < 4; i ++ ){ float f = float( i ), a = ( f - 1.5 ) * .21; vec2 q = vec2( vU1.y * cos( a ) + vU1.x * sin( a ), vU1.x * cos( a ) - vU1.y * sin( a ) ); q.x = ( q.x + eg * .035 ) * 54. + f * .37; float id = floor( q.x ), r1 = fract( sin( id * 12.9898 + f * 78.233 ) * 43758.5453 ), y = q.y * 3.1 + r1 * 9., se = floor( y ), r2 = fract( sin( id * 39.346 + se * 11.135 + f * 7.7 ) * 24634.6345 );
      float pr = 1. - pow( abs( fract( q.x ) - .5 ) * 2., 2. ), uz = smoothstep( .0, .05, fract( y ) ) * smoothstep( 1., .95, fract( y ) ), yk = r2 * uz + pr * .15; if( yk > en ){ en = yk; k = mix( c * vec3( .46, .36, .20 ), c * vec3( 1.50, 1.36, 1.00 ), r2 * r2 ) * ( .34 + .80 * pr ); dH = yk * .06; } }
    c = mix( c * .72, k, pay ) * ( .80 + .40 * b1 ); dH *= pay; dGl = .16; }
  else if( tur < 28.5 ){ /* parlatılmış metal: göğü ve ufku yansıtır, ince çizikli */
    vec3 vv = normalize( vViewPosition ), nn = normalize( normalize( vNormal ) + ( vec3( b1, b2, .5 ) - .5 ) * .05 ), rv = reflect( - vv, nn ); float ry = dot( rv, normalize( ( viewMatrix * vec4( 0., 1., 0., 0. ) ).xyz ) ), kir = smoothstep( .54, .76, b1 ) * .55 + ( 1. - smoothstep( .30, .80, vMal.y ) ) * .6;
    float do_ = clamp( ( c.r - c.b ) / max( c.r, .01 ) * 1.6, 0., 1. ), du = gN( vDP * 8. ) - .5; ry += du * .22; vec3 gk = mix( uFogSun * vec3( .11, .095, .08 ), mix( uFogSun * .95, uFogTop * .66, smoothstep( .10, .50, ry ) ), smoothstep( - .04, .14, ry ) );
    c = mix( min( c * 1.15, vec3( .66 ) ), c * 2.1 / ( 1. + c * .8 ), do_ ); gk = mix( gk, vec3( dot( gk, vec3( .35, .45, .20 ) ) ) * 1.35 + uFogSun * .10, do_ ); c = mix( c, c * vec3( 1.12, .90, .50 ), do_ ); dRk = mix( vec3( 1. ), c / max( c.r, .01 ), .85 );
    totalEmissiveRadiance += c * gk * ( .62 + .4 * pow( 1. - nv, 3. ) ) * ( 1. - .75 * kir ) * smoothstep( .0, .55, vMal.y ); c = mix( c * mix( .20, .44, do_ ), c * vec3( .34, .27, .22 ), kir ); c *= .82 + .36 * b2; dH = b2 * .05; dGl = 1.35 * ( 1. - .7 * kir ); dSu = .12; }
  else { /* kor kaya: çatlaklarından lav ışır; vMal.z çatlak gücü */
    vec3 dW = abs( normalize( vDN ) ); vec2 q = dW.y > dW.x && dW.y > dW.z ? vDP.xz : dW.x > dW.z ? vDP.zy : vDP.xy; vec3 ky = textureLod( uRenk, vec3( q * .55, 12. ), log2( max( length( fwidth( vDP ) ) * 280., 1. ) ) ).rgb / .214; float gu = gN( vDP * 5.5 ), da = gV( vDP.xz * 2.7 + vDP.y * .35 + ( vec2( gu, gN( vDP * 5.5 + 21. ) ) - .5 ) * .55 ), ge = vMal.z * vMal.z * .17 * ( .35 + gu ) + .006, ct = smoothstep( ge, ge * .15, da ) * smoothstep( .22, .62, vMal.z + ( gN( vDP * 2.1 + 9. ) - .5 ) * .9 );
    c *= ky; c *= 1. - .7 * smoothstep( .30, .0, da ) * vMal.z; totalEmissiveRadiance += mix( vec3( 1.1, .10, .01 ), vec3( 1.9, .52, .07 ), ct * ct ) * ct + vec3( .42, .055, .008 ) * smoothstep( .34, .0, da ) * vMal.z * vMal.z * .7; dH = ky.g * .22; dGl = .10; }
  diffuseColor.rgb *= c * mix( .26, 1., vMal.y );
} else if( vMal.x > .5 ){
  float k = floor( vMal.x - .5 ); vec3 u = vec3( vU1, k ); vec3 c = textureGrad( uRenk, u, dU, dV ).rgb, b = textureGrad( uRenk, vec3( vU1.yx * .23 + .4, k ), dU.yx * .23, dV.yx * .23 ).rgb;
  dN = textureGrad( uNorm, u, dU, dV ).xyz * 2. - 1.;
  diffuseColor.rgb *= texture2D( uDunya, vMapUv ).rgb * c / .214 * mix( vec3( 1. ), b / .214, .22 ) * mix( .38, 1., vMal.y );
  if( k == 6. || k == 7. || k == 15. ) diffuseColor.rgb *= mix( vec3( .60, .60, .52 ), vec3( 1. ), smoothstep( -.1, .9, vDP.y + c.g * .8 - .2 ) );
  dGl = PARLA[ int( k ) ] * ( .5 + c.g * 1.6 );
  float ky = 0.; if( uKar > .5 && k > 4.5 && k < 12.5 && k != 9. && k != 10. || uKar > .5 && k == 16. ) ky = clamp( ( vWN.y - .35 ) * 1.7, 0., 1. );
  ky = max( ky, vMal.z ); ky = smoothstep( .42, .60, ky + ( c.g - .22 ) * 1.1 ); dKar = ky;
  if( ky > .001 ){ vec3 kc = textureGrad( uRenk, vec3( vU1 * 1.3, 3. ), dU * 1.3, dV * 1.3 ).rgb / .214; diffuseColor.rgb = mix( diffuseColor.rgb, vec3( .74, .79, .86 ) * kc * mix( .55, 1., vMal.y ), ky ); dGl = mix( dGl, .16, ky ); dN.xy *= 1. - .7 * ky; }
  if( uIslak > .01 ){ float su = uIslak * ( 1. - ky ) * ( .55 + .45 * clamp( vWN.y + .5, 0., 1. ) ); diffuseColor.rgb *= 1. - .30 * su; dGl = max( dGl, su * ( .16 + .34 * clamp( vWN.y, 0., 1. ) ) * ( .4 + c.g * 1.8 ) ); }
} else {
  diffuseColor.rgb *= texture2D( map, vMapUv ).rgb;
  vec3 dW = pow( abs( normalize( vDN ) ), vec3( 3. ) ); dW /= dW.x + dW.y + dW.z; vec3 dP = vDP * 1.3;
  dH = texture( uNorm, vec3( dP.zy, 14. ) ).z * dW.x + texture( uNorm, vec3( dP.xz, 14. ) ).z * dW.y + texture( uNorm, vec3( dP.xy, 14. ) ).z * dW.z;
  diffuseColor.rgb *= .70 + .56 * dH;
}`,
        )
        .replace("#include <fog_fragment>", "#ifdef USE_FOG\ngl_FragColor.rgb = applyFog( gl_FragColor.rgb, vMal.x > .5 ? ( 1. - vMal.w ) * .95 : 0. );\n#endif")
        .replace(
          "#include <normal_fragment_maps>",
          `#include <normal_fragment_maps>
{ vec3 q0 = dFdx( - vViewPosition ), q1 = dFdy( - vViewPosition );
if( vMal.x > .5 && vMal.x < 17.5 ){ vec3 p1 = cross( q1, normal ), p0 = cross( normal, q0 ), t = p1 * dU.x + p0 * dV.x, b = p1 * dU.y + p0 * dV.y; float d = max( dot( t, t ), dot( b, b ) ), k = d == 0. ? 0. : inversesqrt( d );
  normal = normalize( ( t * dN.x + b * dN.y ) * k * 1.25 + normal * sqrt( max( 1. - dot( dN.xy, dN.xy ), .05 ) ) ); }
else { vec3 r1 = cross( q1, normal ), r2 = cross( normal, q0 ); float dt = dot( q0, r1 ); vec2 g = vec2( dFdx( dH ), dFdy( dH ) ) * .07; normal = normalize( abs( dt ) * normal - sign( dt ) * ( g.x * r1 + g.y * r2 ) ); } }`,
        ),
  });
  const a = [r, o.wind, o.base, o.rim].join();
  m.customProgramCacheKey = () => "eld-palet|" + [o.wind, o.base, o.rim].join();
  m.userData.puruz = true; // insan.js ayrıca pürüz eklemesin
  m.name = "Palette|" + a;
  return m;
}

/* ---------- Yaprak: saydam kenarlı dal kartları ---------- */
function yaprak(r, ruz, ad) {
  const t = R.texture("Doku/yaprak", { flip: false });
  t.channel = 1;
  t.anisotropy = 4;
  const m = new T.MeshLambertMaterial({ map: t, side: T.DoubleSide, alphaTest: 0.45, alphaToCoverage: true });
  R.patch(m, {
    wind: ruz?.[0] ?? 0.014,
    base: ruz?.[1] ?? 0.8,
    uniforms: { ...lamba, uDunya: { value: dunyaPalet(r) } },
    extraV: (s) => s.replace("#include <common>", "#include <common>\nattribute vec4 _mal; varying vec2 vPal; varying float vAo;").replace("#include <begin_vertex>", "#include <begin_vertex>\nvPal = uv; vAo = _mal.y;"),
    extraF: (s) =>
      s
        .replace("#include <common>", "#include <common>\nuniform sampler2D uDunya; varying vec2 vPal; varying float vAo;")
        .replace(
          "#include <map_fragment>",
          `{ vec4 k = texture2D( map, vMapUv ); vec2 d = fwidth( vMapUv ) * 1024.; float l = max( 0., log2( max( d.x, d.y ) ) ); k.a *= 1. + l * .22;
diffuseColor *= vec4( k.rgb / .214 * texture2D( uDunya, vPal ).rgb * mix( .30, 1., vAo ), k.a ); }`,
        )
        .replace("#include <normal_fragment_begin>", "vec3 normal = normalize( vNormal ); vec3 nonPerturbedNormal = normal;")
        .replace(
          "#include <opaque_fragment>",
          `{ vec3 sd = normalize( ( viewMatrix * vec4( uSunDir, 0. ) ).xyz ); outgoingLight += diffuseColor.rgb * vec3( 1., .95, .45 ) * uFogSun * pow( max( dot( - normalize( vViewPosition ), sd ), 0. ), 3. ) * vAo * .9; }
${LAMBA("vec3( 0., 1., 0. )", "0.", 1.1)}#include <opaque_fragment>`,
        ),
  });
  m.customProgramCacheKey = () => "eld-yaprak|" + (ruz ?? []).join();
  m.userData.puruz = true;
  m.name = "Yaprak|" + r + ad;
  return m;
}

/* ---------- Işıyanlar: pencere, alev, fener camı, su, lav, kristal ---------- */
// Tür modelden gelir (_mal.x): 1 pencere, 2 alev, 3 fener camı, 4 akan su, 5 su ya da lav yüzü, 0 kristal ve tamga
const gun = { value: 1 }; // 1 gündüz, ~0.25 gece
R.hooks.push(() => {
  const c = R.hemi.color;
  gun.value = Math.min(1, 0.12 + (c.r * 0.3 + c.g * 0.59 + c.b * 0.11) * R.hemi.intensity * 0.95);
});
const PAR_V = (s) =>
  s
    .replace("#include <common>", `#include <common>
#ifndef USE_UV1
attribute vec2 uv1;
#endif
attribute vec4 _mal; varying vec4 vTur; varying vec2 vPen; varying vec3 vIz, vYon; varying vec3 vYer;`)
    .replace("#include <begin_vertex>", `#include <begin_vertex>
vTur = vec4( floor( _mal.xyz * 255. + .5 ), _mal.w * 255. ); vPen = uv1; vec3 oz = vec3( modelMatrix[3].xz, 0. );
#ifdef USE_INSTANCING
oz.xy += instanceMatrix[3].xz;
#endif
oz.z = fract( ( oz.x * .173 + oz.y * .291 ) + vTur.y * .0137 );
if( vTur.x > 1.5 && vTur.x < 2.5 ){ float t = uTime * ( 2.4 + oz.z ) + oz.z * 40., h = uv1.y * uv1.y * vTur.z * .02; transformed.x += ( sin( t * 1.9 + uv1.y * 4. ) * .10 + sin( t * 4.3 + uv1.y * 7. ) * .05 ) * h; transformed.z += ( cos( t * 1.6 + uv1.y * 3.6 ) * .10 + sin( t * 3.7 + 2. + uv1.y * 6. ) * .05 ) * h; }
vIz = oz; { vec3 yn = normal;
#ifdef USE_INSTANCING
yn = mat3( instanceMatrix ) * yn;
#endif
vYon = normalize( mat3( modelMatrix ) * yn ); }`)
    .replace("#include <project_vertex>", `#include <project_vertex>
{ vec4 wq = vec4( transformed, 1. );
#ifdef USE_INSTANCING
wq = instanceMatrix * wq;
#endif
vYer = ( modelMatrix * wq ).xyz; }`);
const PAR_F = (s) =>
  s
    .replace("#include <common>", `#include <common>
uniform float uTime, uGun, uGuc; varying vec4 vTur; varying vec2 vPen; varying vec3 vIz, vYon, vYer;
float pH( vec2 p ){ p = fract( p * vec2( .1031, .1030 ) ); p += dot( p, p.yx + 33.33 ); return fract( ( p.x + p.y ) * p.y ); }
float pG( vec2 p ){ vec2 i = floor( p ), f = fract( p ); f = f * f * ( 3. - 2. * f ); return mix( mix( pH( i ), pH( i + vec2( 1, 0 ) ), f.x ), mix( pH( i + vec2( 0, 1 ) ), pH( i + vec2( 1, 1 ) ), f.x ), f.y ); }`)
    .replace("#include <map_fragment>", `vec3 tx = texture2D( map, vMapUv ).rgb; float tr = vTur.x; diffuseColor.rgb = tx * uGuc;
vec3 bak = normalize( cameraPosition - vYer ); vec3 yn = normalize( vYon ); if( dot( yn, bak ) < 0. ) yn = - yn; float nv = min( dot( yn, bak ), 1. );
if( tr > .5 && tr < 1.5 ){ /* kurşun çıtalı cam: içeride mum ışığı */
  float hw = vTur.z * .005, H = vTur.w * .01, u = vPen.x, v = vPen.y; float px = fwidth( u ) + fwidth( v ) + 1e-4;
  vec2 k = vec2( u + v, u - v ) / .30; vec2 kk = abs( fract( k ) - .5 ); float cz = max( kk.x, kk.y ); float w = .045 + px * 1.2; float lat = smoothstep( .5 - w, .5 - w * .35, cz ) * clamp( 1.6 - px * 14., .35, 1. );
  float ust = 1. - smoothstep( .62, 1., v / max( H, .1 ) ); float dik = 1. - smoothstep( .016 + px * .6, .030 + px, abs( u ) ); float yat = 1. - smoothstep( .014 + px * .6, .028 + px, abs( v - H * .52 ) );
  float ken = smoothstep( hw, hw - .07, abs( u ) ) * smoothstep( 0., .07, v ); vec2 cel = floor( k ); float cm = .72 + .56 * pH( cel + floor( vIz.z * 91. ) );
  float mum = exp( - ( u * u * 6. + ( v - H * .30 ) * ( v - H * .30 ) * 1.9 ) ) * ( .94 + .06 * sin( uTime * 5. + vIz.z * 60. ) * sin( uTime * 3.1 + vIz.z * 21. ) );
  float od = step( .22, fract( vIz.z * 7.31 + vTur.y * .21 ) ); vec3 sicak = tx * tx * vec3( 1.05, .82, .52 ); vec3 ic = sicak * ( .16 + 1.45 * mum * od ) * cm * mix( 1.55, .62, uGun ) * ( .55 + .45 * ust );
  vec3 r = reflect( - bak, yn ); ic += mix( vec3( .10, .11, .12 ), vec3( .42, .50, .60 ), clamp( r.y * 1.4 + .3, 0., 1. ) ) * uGun * ( .16 + .55 * pow( 1. - nv, 3. ) ) * cm;
  diffuseColor.rgb = mix( ic, vec3( .030, .027, .024 ) * ( .4 + uGun ), max( max( lat, dik ), yat ) ); diffuseColor.rgb *= .25 + .75 * ken; }
else if( tr < 2.5 && tr > 1.5 ){ /* yalaz */
  float h = vPen.y, t = uTime * 1.7 + vIz.z * 37.; float a = vPen.x * 6.2832; vec2 q = vec2( cos( a ), sin( a ) ) * 1.6; float n = pG( vec2( q.x + q.y * .7, h * 4.2 - t * 2.6 ) * 1.7 + vIz.z * 9. ) * .62 + pG( vec2( q.x * 2.3 - q.y, h * 8. - t * 4.3 ) * 2. ) * .38;
  float ka = nv * 1.25 + ( n - .5 ) * 1.25 - h * .62 - smoothstep( .06, 0., h ) * .3; if( ka < .10 ) discard;
  vec3 b = tx / max( max( tx.r, tx.g ), max( tx.b, .01 ) ); vec3 dis = b * b * b * vec3( 1., .55, .55 ), or_ = b * b; float c = clamp( ka * 1.25 + ( .45 - h ) * .55, 0., 1. );
  diffuseColor.rgb = mix( mix( dis * 1.15, or_ * 1.9, smoothstep( .10, .46, c ) ), mix( b, vec3( 1. ), .55 ) * 2.5, smoothstep( .48, .98, c ) ); }
else if( tr < 3.5 && tr > 2.5 ){ vec2 q = vPen - vec2( 0., .38 ); float m = exp( - dot( q * vec2( 1.5, 2.1 ), q * vec2( 1.5, 2.1 ) ) * 1.6 ); float k = smoothstep( 1., .86, abs( vPen.x ) ) * smoothstep( 0., .06, vPen.y ) * smoothstep( 1., .94, vPen.y ); diffuseColor.rgb = tx * tx * vec3( 1.1, .86, .55 ) * ( .25 + 2.1 * m ) * mix( 1.35, .75, uGun ) * ( .2 + .8 * k ); }
else if( tr < 4.5 && tr > 3.5 ){ /* akan su */
  float d = vPen.y, a = vPen.x * 6.2832; float v = d * 3. - uTime * 3.4 - vTur.y * .7; float n = pG( vec2( cos( a ) * 1.7 + vTur.y, v * 1.6 + sin( a ) ) ) * .6 + pG( vec2( sin( a ) * 3. + vTur.y, v * 3.7 ) ) * .4; if( n + ( 1. - smoothstep( .15, 1.3, d ) ) * .45 - ( 1. - nv ) * .28 < .36 ) discard;
  float kp = smoothstep( .45, .85, n ); diffuseColor.rgb = mix( vec3( .13, .185, .205 ), vec3( .74, .82, .85 ), kp * .75 + .25 * pow( 1. - nv, 2. ) ) * ( .08 + .95 * uGun * uGun ); }
else if( tr > 4.5 && tr < 5.5 ){ vec2 p = vYer.xz; float lav = step( tx.b + .12, tx.r );
  if( lav > .5 ){ float t = uTime * .10; vec2 q = p * .9 + vec2( pG( p * .8 + t ), pG( p * .8 - t + 7. ) ) * 1.6; float n = pG( q * 1.3 + t ) * .6 + pG( q * 3.1 - t * 1.6 ) * .4; float c = 1. - smoothstep( .0, .16, abs( n - .5 ) ); float s2 = smoothstep( .52, .74, n ); diffuseColor.rgb = vec3( .035, .018, .014 ) + vec3( 1.9, .42, .05 ) * c * c + vec3( 1.5, .55, .10 ) * s2 * .8 + vec3( .22, .03, .01 ); }
  else { float t = uTime * .55; vec2 g = vec2( pG( p * 2.3 + vec2( t, - t * .7 ) ) - pG( p * 2.3 + vec2( .12 + t, - t * .7 ) ), pG( p * 2.3 + vec2( t, - t * .7 ) ) - pG( p * 2.3 + vec2( t, .12 - t * .7 ) ) ) + .6 * vec2( pG( p * 5.7 - t * 1.4 ) - pG( p * 5.7 - t * 1.4 + vec2( .16, 0. ) ), pG( p * 5.7 - t * 1.4 ) - pG( p * 5.7 - t * 1.4 + vec2( 0., .16 ) ) );
    vec3 n = normalize( vec3( g.x * 1.1, 1., g.y * 1.1 ) ), r = reflect( - bak, n ); float fr = .05 + .95 * pow( 1. - clamp( dot( n, bak ), 0., 1. ), 4. ); vec3 gk = mix( vec3( .50, .53, .52 ), vec3( .17, .27, .42 ), clamp( r.y * 1.5, 0., 1. ) ); vec3 dip = tx * tx * vec3( .16, .26, .28 ) + vec3( .012, .026, .028 );
    float par = pow( max( dot( r, normalize( uSunDir ) ), 0. ), 90. ); diffuseColor.rgb = mix( dip, gk, fr ) * ( .05 + .97 * uGun * uGun ) + vec3( 1.5, 1.25, .9 ) * par * uGun; } }
else if( tr > 5.5 ){ /* geçit: içe akan sis girdabı */
  float ra = length( vPen ), a = atan( vPen.y, vPen.x ), t = uTime * .55; float s = a * 1.5915 + 2.6 * log( ra + .08 ) + t * 1.4; float n = pG( vec2( s * 1.6, ra * 5. + t * 2. ) ) * .55 + pG( vec2( s * 4.1 + 9., ra * 11. + t * 3.4 ) ) * .45; float kol = smoothstep( .42, .86, n + .18 * sin( a * 3. + 6. * log( ra + .08 ) + t * 4. ) );
  vec3 b = tx / max( max( tx.r, tx.g ), max( tx.b, .01 ) ); float dl = smoothstep( .0, .62, ra ), ke = smoothstep( .62, 1., ra ); diffuseColor.rgb = mix( vec3( .010, .008, .022 ), b * b * vec3( .32, .26, .62 ), dl ) + b * b * vec3( .75, .62, 1.25 ) * kol * ( .25 + .75 * dl ) * .85 + b * vec3( .9, .8, 1.2 ) * ke * ke * .95 + vec3( .8, .75, 1. ) * exp( - ra * ra * 60. ) * .35; if( vTur.z < 250. ) discard; }
else { /* kristal, tamga: göbeği aydınlık, kenarı koyu */ diffuseColor.rgb *= mix( .55, 1.05, nv ) * mix( 1.05, .78, uGun ); }`);
/** Işıyan malzeme; eskiden düz renkti */
function isiyan(r, guc) {
  const m = new T.MeshBasicMaterial({ map: R.texture("Textures/palette_" + r, { flip: false, nearest: true }) });
  R.patch(m, { keep: 0.55, uniforms: { uGun: gun, uGuc: { value: guc } }, extraV: PAR_V, extraF: (s) => PAR_F(s).replace("uniform float uTime, uGun", "uniform float uGun").replace("#include <common>", "#include <common>\nuniform float uTime;\n#ifndef USE_FOG\nuniform vec3 uSunDir;\n#endif") });
  m.customProgramCacheKey = () => "eld-parilti";
  m.side = T.DoubleSide;
  return m;
}

/* ---------- Zemin ---------- */
// [katman no, karo boyu (m)] x4: maskenin çim, toprak, taş, kar kanalları
const v3 = (a) => a.map((q) => new T.Vector3(...q));
const ZEMIN = {
  "": { kat: ["cim", "toprak", "cakil", "kar"], boy: [2.6, 3.2, 3.4, 5], kol: 1, mey: [[0, -108, 16.6, 0], [93.53, 54, 16.6, 2.0944], [-93.53, 54, 16.6, -2.0944]],
    a: [[0.36, 0.315, 0.255], [0.35, 0.375, 0.41], [0.30, 0.29, 0.325]], b: [[0.205, 0.105, 0.07], [0.12, 0.165, 0.245], [0.135, 0.105, 0.185]], c: [[0.45, 0.405, 0.335], [0.47, 0.50, 0.54], [0.38, 0.365, 0.41]] },
  bozkir: { kaya: [0.30, 0.24, 0.17], kat: ["cim", "toprak", "cakil", "kar"], a: [0.34, 0.285, 0.215], b: [0.21, 0.115, 0.075] },
  batak: { kaya: [0.15, 0.16, 0.13], kat: ["cim", "toprak", "cakil", "kar"], a: [0.235, 0.235, 0.195], b: [0.12, 0.155, 0.115] },
  col: { kaya: [0.36, 0.19, 0.115], kat: ["cim", "kum", "kaya", "kar"], a: [0.43, 0.345, 0.24], b: [0.26, 0.13, 0.085] },
  kor: { kaya: [0.10, 0.085, 0.08], kat: ["cim", "cakil", "kaya", "kar"], a: [0.185, 0.165, 0.16], b: [0.24, 0.10, 0.055] },
  gok: { kaya: [0.36, 0.36, 0.39], kat: ["cim", "toprak", "tas", "kar"], a: [0.40, 0.395, 0.42], b: [0.33, 0.25, 0.12] },
};
const bekle = new Set(); // resmi henüz inmemiş zeminler: siyah değil, düz toprak rengi görünsün
R.hooks.push(() => {
  for (const b of bekle) if (b[1].image?.width && b[2].image?.width) (b[0].value = 1), bekle.delete(b);
});
const yer = {}; // diyar -> merkez; diyar.js bildirir
function zemin(ad) {
  const id = ad.includes("diyar_") ? ad.split("diyar_")[1] : "", z = ZEMIN[id];
  const mer = yer[id] ?? { x: 0, z: 0 };
  const mey = z.mey ?? [[-mer.x, mer.z - 56, 10.8, 0], [-mer.x, mer.z + 55, 14.8, 0], [0, 0, -99, 0]];
  const uc = (q) => (Array.isArray(q[0]) ? v3(q) : v3([q, q, q]));
  const m = new T.MeshLambertMaterial({ map: R.texture(ad) }), mask = R.texture(ad + "_mask", { srgb: false }), hazir = { value: 0 };
  R.patch(m, {
    uniforms: {
      uRenk: renk, uNorm: norm, uIslak: islak, ...lamba,
      uMask: { value: mask }, uHazir: hazir,
      uKat: { value: new T.Vector4(...z.kat.map((k) => no[k])) },
      uBoy: { value: new T.Vector4(...(z.boy ?? [2.6, 3.2, 3.6, 5])) },
      uMey: { value: mey.map((q) => new T.Vector4(...q)) },
      uA: { value: uc(z.a) }, uB: { value: uc(z.b) }, uC: { value: uc(z.c ?? z.a.map((v) => v * 1.22)) },
      uKol: { value: z.kol ?? 0 },
      uKaya: { value: new T.Vector3(...(z.kaya ?? [0.235, 0.215, 0.19])) },
      uLav: { value: id === "kor" ? 1 : 0 },
    },
    extraF: (s) =>
      parilti(s)
        .replace(
          "#include <common>",
          `#include <common>${ORTAK}uniform sampler2D uMask; uniform vec4 uKat, uBoy, uMey[ 3 ]; uniform vec3 uA[ 3 ], uB[ 3 ], uC[ 3 ]; uniform float uKol; uniform vec3 uKaya;
uniform float uLav, uTime, uHazir; vec3 dLav = vec3( 0. ); vec2 dS = vec2( 0. );
void katman( vec2 q, float i, float m, vec2 dx, vec2 dy, float pz, out vec3 c, out vec3 n ){
  vec2 u = q / m; c = textureGrad( uRenk, vec3( u, i ), dx / m, dy / m ).rgb / .214; n = textureGrad( uNorm, vec3( u, i ), dx / m, dy / m ).xyz; n.xy = n.xy * 2. - 1.;
  float w = m * 4.3; vec3 d = textureGrad( uRenk, vec3( q.yx / w + .37, i ), dx.yx / w, dy.yx / w ).rgb / .214; c = mix( c * mix( vec3( 1. ), d, .42 ), d, smoothstep( 16., 70., pz ) * .6 ); }`,
        )
        .replace(
          "#include <map_fragment>",
          `#include <map_fragment>
{ vec2 q = vWorldP.xz, dx = dFdx( q ), dy = dFdy( q ); float pz = length( vViewPosition );
  vec4 k = texture2D( uMask, vMapUv ); k.a = 1. - k.a; if( uHazir < .5 ){ diffuseColor.rgb = uA[ 0 ] * .55; k = vec4( 0., 1., 0., 0. ); } k /= max( dot( k, vec4( 1. ) ), .001 );
  int a = 0; for( int i = 1; i < 4; i ++ ) if( k[ i ] > k[ a ] ) a = i;
  int b = a == 0 ? 1 : 0; for( int i = 0; i < 4; i ++ ) if( i != a && k[ i ] > k[ b ] ) b = i;
  vec3 c, n; katman( q, uKat[ a ], uBoy[ a ], dx, dy, pz, c, n ); dGl = PARLA[ int( uKat[ a ] ) ];
  float t = k[ b ] / max( k[ a ] + k[ b ], .001 );
  if( t > .04 ){ vec3 c2, n2; katman( q, uKat[ b ], uBoy[ b ], dx, dy, pz, c2, n2 ); float f = clamp( ( t - .5 + ( n2.z - n.z ) * .42 ) / .26 + .5, 0., 1. ) * smoothstep( .04, .16, t ); c = mix( c, c2, f ); n = mix( n, n2, f ); dGl = mix( dGl, PARLA[ int( uKat[ b ] ) ], f ); }
  vec3 dz = diffuseColor.rgb * c; dS = n.xy; dGl *= n.z;
  /* dik yamaçta çıplak kaya */
  { vec3 wn = normalize( ( vec4( normalize( vNormal ), 0. ) * viewMatrix ).xyz ); float eg = smoothstep( .13, .30, 1. - wn.y + ( n.z - .5 ) * .10 );
    if( eg > .003 ){ vec3 p3 = vWorldP / 7.; vec2 u = abs( wn.x ) > abs( wn.z ) ? p3.zy : p3.xy; if( wn.y > .80 ) u = p3.xz; vec2 ux = dFdx( p3.xz ), uy = dFdy( p3.xz ); float gy = max( length( ux ), length( uy ) ) * .8;
      vec3 kc = textureGrad( uRenk, vec3( u, 12. ), vec2( gy, 0. ), vec2( 0., gy ) ).rgb / .214, kd = textureGrad( uRenk, vec3( u * .21 + .3, 12. ), vec2( gy * .21, 0. ), vec2( 0., gy * .21 ) ).rgb / .214, kn = textureGrad( uNorm, vec3( u, 12. ), vec2( gy, 0. ), vec2( 0., gy ) ).xyz * 2. - 1.;
      dz = mix( dz, mix( uKaya, diffuseColor.rgb, .30 ) * kc * mix( vec3( 1. ), kd, .6 ), eg ); dS = mix( dS, kn.xy * 1.2, eg ); dGl = mix( dGl, .07, eg ); } }
  /* taş meydanlar: her taş ayrı, derzler her mesafede keskin */
  for( int i = 0; i < 3; i ++ ){ vec2 dd = q - uMey[ i ].xy; float R0 = uMey[ i ].z, e = length( dd );
    if( e < R0 + .2 + uKol * 9.2 ){
      float cy = cos( uMey[ i ].w ), sy = sin( uMey[ i ].w ), kr = 0., der = 1., bant = 0., al = 0., g3 = 0.; vec2 rr = vec2( dd.x * cy - dd.y * sy, dd.x * sy + dd.y * cy ), yon = vec2( 0. );
      vec3 h = textureGrad( uNorm, vec3( q / 1.3, 5. ), dx / 1.3, dy / 1.3 ).xyz; float eg = ( h.z - .5 ) * .085 + ( h.x - .5 ) * .03;
      if( e < R0 ){ float hh = e / .82, ks = floor( hh ), f = hh - ks, an = atan( rr.x, rr.y ), ad = max( 6., floor( ks * 4.6 + .5 ) ), tt = ( an / 6.2831853 + .5 ) * ad + ks * .37, ti = mod( floor( tt ), ad ), tf = fract( tt ), en = 6.2831853 * max( e, .6 ) / ad;
        al = 1. - smoothstep( R0 - .2, R0, e + eg * 2. ); kr = fract( sin( ks * 127.1 + ti * 311.7 ) * 43758.5453 ); vec2 rh = dd / max( e, .01 ), th = vec2( rh.y, - rh.x ); float d1 = min( f, 1. - f ) * .82, d2 = min( tf, 1. - tf ) * en;
        if( e > R0 - .5 ){ d1 = min( abs( e - R0 + .5 ), max( R0 - e, 0. ) ); kr = .9; }
        der = min( d1, d2 ); yon = d1 < d2 ? rh * ( f < .5 ? -1. : 1. ) : th * ( tf < .5 ? -1. : 1. );
        bant = float( ks == 7. || ks == 8. || ks == floor( R0 / .82 ) - 3. ); float kol = abs( fract( an / .7853982 ) - .5 ) * 2.; bant = max( bant, smoothstep( .05, -.02, e / 5.6 - ( .32 + .68 * pow( kol, 1.6 ) ) ) ); g3 = step( .8, kr ) * .55 + step( R0 - .5, e ); }
      else if( uKol > .5 ){ bool yx = abs( rr.x ) > abs( rr.y ); float il = yx ? abs( rr.x ) : abs( rr.y ), yy = yx ? rr.y : rr.x; float sr = floor( il / .82 ), qq = ( yy + mod( sr, 2. ) * .5 ) / .94, f1 = fract( il / .82 ), f2 = fract( qq ), d1 = min( f1, 1. - f1 ) * .82, d2 = min( f2, 1. - f2 ) * .94;
        der = min( d1, d2 ); kr = fract( sin( sr * 91.7 + floor( qq ) * 37.3 ) * 43758.5 ); bant = 1. - smoothstep( .3, .34, abs( abs( yy ) - 3.75 ) ); al = ( 1. - smoothstep( 3.85, 4.15, abs( yy ) + eg * 3. ) ) * ( 1. - smoothstep( 24.2, 25.4, e + ( h.z - .5 ) * 3. + kr ) ); g3 = step( .8, kr ) * .5;
        vec2 y2 = d1 < d2 ? ( yx ? vec2( sign( rr.x ) * ( f1 < .5 ? -1. : 1. ), 0. ) : vec2( 0., sign( rr.y ) * ( f1 < .5 ? -1. : 1. ) ) ) : ( yx ? vec2( 0., f2 < .5 ? -1. : 1. ) : vec2( f2 < .5 ? -1. : 1., 0. ) ); yon = vec2( y2.x * cy + y2.y * sy, - y2.x * sy + y2.y * cy ); }
      if( al > .001 ){
        der += eg; float fw = pz * .0016 + .008, uz = clamp( pz / 60. - .15, 0., 1. ), dj = mix( smoothstep( .022, .022 + fw + .012, der ), .88, uz ), k2 = fract( kr * 71.3 ), k3 = fract( kr * 517.7 );
        float ac = floor( kr * 4. ) * 1.5708, ca = cos( ac ), sa = sin( ac ); mat2 D = mat2( ca, sa, - sa, ca ); vec2 u = D * q / 1.9 + vec2( k2, k3 ) * 7.; vec2 ux = D * dx / 1.9, uy = D * dy / 1.9;
        vec3 tc = textureGrad( uRenk, vec3( u, 5. ), ux, uy ).rgb / .214, tn = textureGrad( uNorm, vec3( u, 5. ), ux, uy ).xyz; vec2 ts = ( tn.xy * 2. - 1. ) * D;
        vec3 ge = textureGrad( uRenk, vec3( q / 9., 5. ), dx / 9., dy / 9. ).rgb / .214;
        vec3 cc = mix( mix( uA[ i ], uC[ i ], min( g3, 1. ) ), uB[ i ], bant * .92 ) * ( .76 + .46 * kr ) * tc * mix( vec3( 1. ), ge, .8 ) * mix( vec3( 1. ), vec3( 1.06, 1., .92 ), k2 - .3 );
        cc *= mix( .70, 1., smoothstep( .0, .15, der ) ); float ys = smoothstep( .55, .8, ge.g * .4 + c.g * .25 + .12 ); vec3 dc = mix( vec3( .115, .095, .068 ), vec3( .075, .092, .038 ), ys ) * c;
        cc = mix( dc, cc, dj ); dz = mix( dz, cc, al );
        vec2 eg2 = yon * smoothstep( .085, .02, der ) * dj * .75 * ( 1. - uz ) + ( vec2( k2, k3 ) - .5 ) * .09; dS = mix( dS, mix( dS * .8, ts + eg2, dj ), al ); dGl = mix( dGl, PARLA[ 5 ] * ( .5 + tn.z ) * dj * 1.5, al );
      } break; } }
  if( uLav > .5 ){ vec3 mr = diffuseColor.rgb; float lv = smoothstep( .10, .42, mr.r - mr.b ) * smoothstep( .75, .35, n.z + ( 1. - smoothstep( .3, .8, mr.r ) ) * .5 ); dLav = vec3( 1., .30, .055 ) * lv * ( 1.6 + .5 * sin( uTime * 1.1 + q.x * .4 + q.y * .3 ) ); dz *= 1. - lv * .8; }
  diffuseColor.rgb = dz;
  /* yağmurda yer koyulaşıp parlar, çukurlarda su birikir, damlalar halka yapar */
  if( uIslak > .01 ){ float wy = normalize( ( vec4( normalize( vNormal ), 0. ) * viewMatrix ).xyz ).y;
    diffuseColor.rgb *= mix( 1., .62, uIslak ); dGl = mix( dGl, max( dGl, .30 * ( .4 + n.z ) ), uIslak );
    if( uKat[ a ] > .5 && uKat[ a ] != 3. && uLav < .5 ){
      float gz = textureGrad( uNorm, vec3( q / 26., 1. ), dx / 26., dy / 26. ).z * .6 + textureGrad( uNorm, vec3( q.yx / 9.1 + .3, 1. ), dx.yx / 9.1, dy.yx / 9.1 ).z * .4;
      dSu = smoothstep( .355, .205, gz + ( n.z - .42 ) * .07 ) * smoothstep( .975, .995, wy ) * smoothstep( .3, .95, uIslak ) * ( 1. - smoothstep( .25, .5, t ) * float( uKat[ b ] < .5 ) );
      if( dSu > .02 ){ vec2 hl = vec2( 0. ); if( pz < 26. ) for( int i = 0; i < 2; i ++ ){ vec2 h = q * ( 1.7 + float( i ) * .8 ) + float( i ) * 3.7, hc = floor( h ); float r1 = fract( sin( dot( hc, vec2( 127.1, 311.7 ) ) ) * 43758.5453 ), r2 = fract( r1 * 57.3 ), t1 = fract( uTime * 1.4 + r1 ); vec2 hd = h - hc - .3 - .4 * vec2( r1, r2 ); float hr = length( hd ), hx = hr - t1 * .30; hl += hd / max( hr, .01 ) * sin( hx * 90. ) * smoothstep( .075, .0, abs( hx ) ) * ( 1. - t1 ); }
        diffuseColor.rgb *= mix( 1., .40, dSu ); dS = mix( dS, hl * .30, dSu ); dGl = mix( dGl, 1.5, dSu ); } } } }`,
        )
        .replace("#include <opaque_fragment>", "outgoingLight += dLav;\n#include <opaque_fragment>")
        .replace("#include <normal_fragment_maps>", "#include <normal_fragment_maps>\nnormal = normalize( normal + ( viewMatrix * vec4( dS.x * 1.15, 0., dS.y * 1.15, 0. ) ).xyz );"),
  });
  m.customProgramCacheKey = () => "eld-zemin";
  bekle.add([hazir, m.map, mask]);
  return m;
}
/* ---------- Çimen: tek tek üçgen yerine yaprak dokulu tutamlar ---------- */
const OD = R.look.focus;
const cimsiz = []; // [x, z, yarıçap]: burada ot bitmez
function tutamKur(c) {
  c.$doku = true;
  for (const [x, z, r] of cimsiz) for (let a = -r; a <= r; a += 0.5) for (let b = -r; b <= r; b += 0.5) if (a * a + b * b < r * r) c.mask[c.at(x + a, z + b)] = 0;
  const P = [], N3 = [], A2 = [], H = [], I = [];
  for (const [a, k] of [[0.25, 1], [1.82, 0.92]]) {
    const x = Math.cos(a), z = Math.sin(a), n = P.length / 3;
    for (const [s, y] of [[-1, 0], [1, 0], [-1, 1], [1, 1]]) {
      P.push(x * s * 0.46 * k, y * 1.32 * k, z * s * 0.46 * k);
      N3.push(0, 1, 0);
      A2.push((0.006 + (s + 1) * 0.494) / 4, (2 - 0.004 - y * 0.985) / 2);
      H.push(y);
    }
    I.push(n, n + 1, n + 2, n + 1, n + 3, n + 2);
  }
  const g = new T.BufferGeometry();
  g.setAttribute("position", new T.Float32BufferAttribute(P, 3));
  g.setAttribute("normal", new T.Float32BufferAttribute(N3, 3));
  g.setAttribute("uv1", new T.Float32BufferAttribute(A2, 2));
  g.setAttribute("aH", new T.Float32BufferAttribute(H, 1));
  g.setIndex(I);
  const t = R.texture("Doku/yaprak", { flip: false });
  t.channel = 1;
  const m = new T.MeshLambertMaterial({ map: t, side: T.DoubleSide, alphaTest: 0.4, alphaToCoverage: true });
  R.patch(m, {
    uniforms: { ...lamba, uOdak: { value: OD } },
    extraV: (s) =>
      s.replace("#include <common>", "#include <common>\nuniform vec3 uOdak; attribute float aH; varying float vH;").replace(
        "#include <begin_vertex>",
        `#include <begin_vertex>
{ vec3 o = instanceMatrix[3].xyz; vH = aH; float w = sin( uTime * 1.7 + o.x * .35 + o.z * .27 ) * .5 + .3 * sin( uTime * 4.1 + o.x * 1.7 ) + .25; vec2 d = o.xz - uOdak.xz; float l = length( d ); vec2 push = l < 1.1 ? d / max( l, .05 ) * ( 1.1 - l ) * .75 : vec2( 0. );
transformed.xz += ( vec2( w * .15, w * .09 ) + push ) * aH; transformed.y *= 1. - .35 * length( push ) * aH; transformed.y *= 1. - smoothstep( 17.5, 25., l ); }`,
      ),
    extraF: (s) =>
      s
        .replace("#include <common>", "#include <common>\nvarying float vH;")
        .replace(
          "#include <map_fragment>",
          `{ vec4 k = texture2D( map, vMapUv ); vec2 d = fwidth( vMapUv ) * vec2( 2048., 1024. ); float l = max( 0., log2( max( d.x, d.y ) ) ); k.a *= 1. + l * .25;
diffuseColor *= vec4( k.rgb / .214 * mix( .34, .92, vH ), k.a ); }`,
        )
        .replace("#include <normal_fragment_begin>", "vec3 normal = normalize( vNormal ); vec3 nonPerturbedNormal = normal;")
        .replace(
          "#include <opaque_fragment>",
          `{ vec3 sd = normalize( ( viewMatrix * vec4( uSunDir, 0. ) ).xyz ); outgoingLight += diffuseColor.rgb * vec3( 1., .95, .45 ) * uFogSun * pow( max( dot( - normalize( vViewPosition ), sd ), 0. ), 3. ) * vH * .8; }
${LAMBA("vec3( 0., 1., 0. )", "0.", 1.1)}#include <opaque_fragment>`,
        ),
  });
  m.customProgramCacheKey = () => "eld-tutam";
  if (c.mesh) {
    c.mesh.geometry = g;
    c.mesh.material = m;
  }
  c.geo = g;
  c.mat = m;
}
R.hooks.unshift(() => {
  const c = R.cim();
  if (c && !c.$doku) tutamKur(c);
});
globalThis.$doku = { islak, lamba, LAMBA, palet, isiyan, gun, yaprak, zemin, yukle, yer, renk, norm, cimsiz };
