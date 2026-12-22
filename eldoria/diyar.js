// ELDORIA 0.9.0: beş yeni diyar. Her biri ayrı bir harita; seviyeye göre açılır ve giderek zorlaşır.
// Diyarlar aynı dünyanın uzak köşelerinde durur; geçitten ya da Harita penceresinden gidilir.
import { yontem, sar, V, olay, Box, Text, Btn, Icon, Show, KOMUT, oyun, tam } from "./yenilikler.js";
import { yerlestir } from "./sehir.js";
import { DEFTER, PATRONLAR, YUMURTA, tilsimEkle } from "./yasam.js";
const { U, E, R, assets } = window.eldoria;
const T = R.THREE;
const W = E.World.prototype;
const YARI = 100; // zemin karesinin yarısı
const R0 = 76; // yürünebilen yarıçap
const KAMP = { x: 0, z: -56, r: 10.5 };
const DEV = { x: 0, z: 55 };
const YERLER = [[-34, -18], [34, -16], [-36, 25], [36, 27], [0, 6]];

/* kind: [ad, model, davranış, seviye farkı, boy, renk, ek] */
const D = (id, ad, sv, ac, x, z, o) => ({ id, ad, sv, ac, x, z, ...o });
export const DIYARLAR = [
  D("bozkir", "Altın Bozkır", [6, 10], 5, 600, 0, {
    yazi: "Uçsuz bucaksız başaklar, keçe çadırlar ve haydutlar",
    hava: [[0.86, 0.82, 0.72], [0.62, 0.68, 0.78], [0.55, 0.48, 0.35], [1, 0.89, 0.68], 46, 320], pal: 3,
    yerler: ["Başak Denizi", "Haydut Obası", "Kurt Tepesi", "Taş Balbal", "Rüzgâr Düzü"],
    canavar: [
      ["bz_domuz", "Bozkır Domuzu", "boar", "wild_boar", 6, 1.15, [1.35, 1.05, 0.6]],
      ["bz_kurt", "Sarı Kurt", "wolf", "ash_wolf", 7, 1.05, [1.5, 1.2, 0.7]],
      ["bz_haydut", "Bozkır Haydudu", "goblin", "ember_goblin", 8, 1.12, [1.2, 1, 0.8]],
      ["bz_okcu", "Haydut Okçu", "scout", "bone_archer", 9, 1, [1.2, 1, 0.75]],
      ["bz_muhafiz", "Balbal Muhafızı", "guardian", "stone_golem", 10, 0.6, [1.25, 1.1, 0.85]],
    ],
    dev: ["bz_han", "Toynak Han", "boar", "bone_king", 11, 2.7, [1.6, 1.15, 0.5], "Bozkırın hükümdarı"],
  }),
  D("batak", "Zümrüt Bataklık", [10, 13], 9, -600, 0, {
    yazi: "Yosunlu sular, dev mantarlar ve zehir",
    hava: [[0.58, 0.65, 0.58], [0.50, 0.58, 0.56], [0.36, 0.40, 0.32], [0.93, 0.92, 0.76], 20, 190], pal: 2,
    yerler: ["Nilüfer Gölcüğü", "Yosun Çukuru", "Zehir Deresi", "Batık Orman", "Kurbağa Düzü"],
    canavar: [
      ["bt_orumcek", "Zehir Örümceği", "spider", "ice_spider", 10, 1.1, [0.55, 1.6, 0.6]],
      ["bt_goblin", "Batak Goblini", "goblin", "ember_goblin", 11, 1.15, [0.7, 1.35, 0.8]],
      ["bt_golem", "Yosun Golemi", "guardian", "stone_golem", 12, 0.68, [0.55, 1.25, 0.6]],
      ["bt_ork", "Batak Orku", "orc", "glacier_orc", 13, 1.08, [0.75, 1.25, 0.8]],
      ["bt_ruh", "Bataklık Okçusu", "scout", "bone_archer", 12, 1, [0.6, 1.3, 0.9]],
    ],
    dev: ["bt_ana", "Zehir Ana", "spider", "spider_queen", 14, 2.9, [0.6, 2.2, 0.7], "Bataklığın kalbi"],
  }),
  D("col", "Kızıl Çöl", [13, 16], 12, 0, 600, {
    yazi: "Kum fırtınaları, kızıl kayalar ve gömülü krallık",
    hava: [[0.92, 0.80, 0.64], [0.68, 0.69, 0.75], [0.62, 0.48, 0.36], [1, 0.87, 0.65], 40, 280], pal: 0,
    yerler: ["Kaktüs Vadisi", "Vaha", "Kemik Çukuru", "Kızıl Kayalar", "Kum Denizi"],
    canavar: [
      ["cl_kurt", "Kum Kurdu", "wolf", "frost_wolf", 13, 1.2, [1.6, 1.05, 0.65]],
      ["cl_orumcek", "Kum Örümceği", "spider", "crystal_spider", 14, 1.3, [1.7, 1.1, 0.6]],
      ["cl_iskelet", "Gömülü Asker", "skeleton", "cursed_knight", 15, 1.15, [1.35, 1.1, 0.85]],
      ["cl_golem", "Kum Golemi", "guardian", "obsidian_golem", 16, 0.72, [1.6, 1.05, 0.65]],
      ["cl_okcu", "Mezar Okçusu", "scout", "bone_archer", 15, 1.05, [1.4, 1.05, 0.7]],
    ],
    dev: ["cl_kagan", "Kum Kağanı", "skeleton", "bone_king", 17, 2.4, [1.7, 1.25, 0.6], "Gömülü krallığın son sahibi"],
  }),
  D("kor", "Kor Derinlik", [16, 19], 15, 0, -600, {
    yazi: "Lav gölleri, bazalt sütunlar ve ateşten doğanlar",
    hava: [[0.46, 0.30, 0.25], [0.52, 0.42, 0.42], [0.46, 0.27, 0.19], [1, 0.72, 0.52], 26, 230], pal: 3,
    yerler: ["Bazalt Ormanı", "Lav Gölleri", "Kül Yatağı", "Çatlak Ova", "Kor Yolu"],
    canavar: [
      ["kr_kurt", "Kor Köpeği", "wolf", "ash_wolf", 16, 1.3, [2.2, 0.75, 0.4]],
      ["kr_goblin", "Alev Goblini", "goblin", "ember_goblin", 17, 1.25, [1.9, 0.75, 0.45]],
      ["kr_golem", "Magma Golemi", "guardian", "magma_golem", 18, 0.78, [1.5, 0.7, 0.5]],
      ["kr_ork", "Kor Orku", "orc", "glacier_orc", 19, 1.2, [1.7, 0.7, 0.5]],
      ["kr_okcu", "Kül Okçusu", "scout", "bone_archer", 18, 1.1, [1.6, 0.8, 0.6]],
    ],
    dev: ["kr_ejder", "Kızgan", "dragon", "ash_dragon", 20, 0.95, [2.2, 0.75, 0.4], "Lavın içinden doğan ejder"],
  }),
  D("gok", "Göksel Harabeler", [19, 22], 18, 600, 600, {
    yazi: "Bulutların üstünde yüzen, ustalara ayrılmış diyar",
    hava: [[0.76, 0.81, 0.90], [0.54, 0.61, 0.76], [0.42, 0.43, 0.50], [0.98, 0.89, 0.76], 60, 380], pal: 1,
    yerler: ["Mermer Avlu", "Yıldız Bahçesi", "Kırık Köprü", "Işık Kapısı", "Sessiz Teras"],
    canavar: [
      ["gk_kurt", "Işık Kurdu", "wolf", "frost_wolf", 19, 1.35, [1.7, 1.7, 2.2]],
      ["gk_golem", "Gök Muhafızı", "guardian", "obsidian_golem", 20, 0.82, [1.7, 1.7, 1.9]],
      ["gk_iskelet", "Yıldız Şövalyesi", "skeleton", "cursed_knight", 21, 1.3, [1.6, 1.5, 1.1]],
      ["gk_okcu", "Gökçe Okçu", "scout", "bone_archer", 21, 1.15, [1.4, 1.5, 1.9]],
      ["gk_orumcek", "Kristal Dokuyan", "spider", "crystal_spider", 22, 1.5, [1.5, 1.3, 2.1]],
    ],
    dev: ["gk_ejder", "Aybars", "dragon", "ash_dragon", 24, 1.05, [2.6, 2.7, 3], "Göğün son ejderi", "ak"],
  }),
];
/** Bu nokta hangi diyarda? Ana haritadaysa null. */
export const diyar = (p) => {
  const x = p.X ?? p.x, z = p.Z ?? p.z;
  if (x * x + z * z < 90000) return null;
  for (const d of DIYARLAR) if ((x - d.x) ** 2 + (z - d.z) ** 2 < 32400) return d;
  return null;
};

/* ---------- Veri: canavarlar, eşyalar, köylüler, yerleşim ---------- */
const tohum = (n) => () => ((n = Math.imul(n ^ (n >>> 15), 2246822519) + 2654435769), ((n ^ (n >>> 13)) >>> 0) / 4294967296);
const GOKLER = [
  ["warrior", "gok_kiran", "Gök Kıran", "sword", 47, { def: 11, crit: 0.07 }],
  ["ninja", "gok_pence", "Gök Pençeleri", "dagger", 46, { crit: 0.13 }],
  ["shaman", "gok_dal", "Gök Dalı", "staff", 47, { hp: 60, mp: 80, crit: 0.05 }],
  ["mage", "gok_goz", "Gök Gözü", "staff", 50, { mp: 90, crit: 0.08 }],
  ["archer", "gok_yay", "Gök Yayı", "bow", 47, { crit: 0.11 }],
  ["yalaz", "gok_pala", "Gök Palası", "falchion", 48, { hp: 70, crit: 0.06 }],
];
const onceki = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  onceki(metin);
  const oku = (ad) => JSON.parse(metin["Data/" + ad]), yaz = (ad, x) => (metin["Data/" + ad] = JSON.stringify(x));
  /* Son kademe eşyalar */
  yaz("items", [
    ...oku("items"),
    ...GOKLER.map(([cls, id, name, icon, atk, ek]) => ({ id, name, type: "weapon", cls, level: 19, rarity: "ancient", price: 5200, icon, desc: "Göksel Harabeler'in ışığından dövüldü.", atk, ...ek })),
    { id: "gok_migfer", name: "Gök Miğferi", type: "helm", level: 18, rarity: "ancient", price: 4200, icon: "helm", desc: "Takınca rüzgârın sesi kesilir.", def: 20, hp: 135, crit: 0.03 },
    { id: "gok_zirh", name: "Gök Zırhı", type: "armor", level: 19, rarity: "ancient", price: 5600, icon: "armor", desc: "Bulut kadar hafif, dağ kadar sağlam.", def: 36, hp: 240 },
    { id: "gok_muhur", name: "Gök Mührü", type: "ring", level: 20, rarity: "ancient", price: 6400, icon: "ring", desc: "İçinde küçük bir yıldız döner.", atk: 28, def: 13, hp: 190, mp: 80, crit: 0.09 },
  ]);
  /* Canavarlar: ana haritadaki bir türün gücü istenen seviyeye taşınır */
  const mon = oku("monsters"), bul = Object.fromEntries(mon.map((m) => [m.id, m]));
  const yakin = (sv) => ["ember_goblin", "glacier_orc", "stone_golem", "bone_knight"].map((k) => bul[k]).sort((a, b) => Math.abs(a.level - sv) - Math.abs(b.level - sv))[0];
  const yeni = [];
  const tasi = ([id, name, model, kok, lv, scale, tint], boss, title) => {
    const a = bul[kok], o = lv / a.level;
    const drops = boss
      ? [
          { item: "dark_ore", chance: 1, min: 4, max: 8 }, { item: "efsun_tasi", chance: 1, min: 1, max: 2 }, { item: "kadim_toz", chance: 1, min: 1, max: 3 }, { item: YUMURTA, chance: 0.12, min: 1, max: 1 },
          ...(lv >= 19 ? [{ item: "class_weapon_6", chance: 0.3, min: 1, max: 1 }, { item: "gok_migfer", chance: 0.22, min: 1, max: 1 }, { item: "gok_zirh", chance: 0.2, min: 1, max: 1 }, { item: "gok_muhur", chance: 0.1, min: 1, max: 1 }] : lv >= 14 ? [{ item: "class_weapon_5", chance: 0.4, min: 1, max: 1 }, { item: "dragon_helm", chance: 0.28, min: 1, max: 1 }, { item: "dragon_plate", chance: 0.25, min: 1, max: 1 }, { item: "ancient_seal", chance: 0.06, min: 1, max: 1 }] : [{ item: "class_weapon_4", chance: 0.5, min: 1, max: 1 }, { item: "knight_helm", chance: 0.35, min: 1, max: 1 }, { item: "knight_plate", chance: 0.35, min: 1, max: 1 }, { item: "guardian_heart", chance: 0.15, min: 1, max: 1 }]),
        ]
      : [
          { item: lv >= 9 ? "dark_ore" : "ruin_stone", chance: 0.5, min: 1, max: 2 }, { item: "health_potion", chance: 0.12, min: 1, max: 1 }, { item: "mana_potion", chance: 0.1, min: 1, max: 1 },
          ...(lv >= 19 ? [{ item: "class_weapon_6", chance: 0.008, min: 1, max: 1 }, { item: "gok_migfer", chance: 0.007, min: 1, max: 1 }, { item: "class_weapon_5", chance: 0.03, min: 1, max: 1 }] : lv >= 14 ? [{ item: "class_weapon_5", chance: 0.022, min: 1, max: 1 }, { item: "dragon_helm", chance: 0.016, min: 1, max: 1 }, { item: "dragon_plate", chance: 0.014, min: 1, max: 1 }] : lv >= 9 ? [{ item: "class_weapon_4", chance: 0.045, min: 1, max: 1 }, { item: "knight_helm", chance: 0.035, min: 1, max: 1 }, { item: "knight_plate", chance: 0.03, min: 1, max: 1 }] : [{ item: "class_weapon_3", chance: 0.05, min: 1, max: 1 }, { item: "scout_helm", chance: 0.04, min: 1, max: 1 }, { item: "ruin_plate", chance: 0.035, min: 1, max: 1 }]),
        ];
    const b = boss ? a : { ...yakin(lv), ...{ hp: (yakin(lv).hp + a.hp * Math.pow(yakin(lv).level / a.level, 1.6)) / 2, atk: (yakin(lv).atk + a.atk * Math.pow(yakin(lv).level / a.level, 0.95)) / 2 } };
    const p = lv / b.level;
    yeni.push(tilsimEkle({ ...a, id, name, level: lv, model, scale, tint, ...(title ? { title } : {}), hp: Math.round(b.hp * Math.pow(p, 1.5)), atk: Math.round(b.atk * Math.pow(p, 0.9)), def: Math.round(b.def * Math.pow(p, 0.8)), xp: Math.round(b.xp * Math.pow(p, 1.25) * (boss ? 0.55 : 1)), gold: b.gold.map((g) => Math.round(g * p * (boss ? 0.6 : 1))), respawn: boss ? 240 : 16, boss: !!boss, drops, radius: boss ? Math.max(a.radius ?? 0.8, model === "dragon" ? 2.4 : 1.1) : (a.radius ?? 0.5) * Math.min(1.3, scale / (a.scale || 1)) }));
  };
  for (const d of DIYARLAR) {
    for (const m of d.canavar) tasi(m, false);
    tasi(d.dev, true, d.dev[7]);
  }
  yaz("monsters", [...mon, ...yeni]);

  /* Kampta tüccar, demirci ve şifacı; hepsi üç krallığa da hizmet eder */
  const koy = oku("npcs");
  const soz = { merchant: "Kervan uzak yoldan geldi. Fiyatım aynı, manzaram güzel.", smith: "Seyyar örs de örstür. Uzat bakalım.", healer: "Buraya kadar gelen yorulur. Otur, soluklan." };
  yaz("npcs", [...koy, ...[["merchant", "Kervancı", "npc_merchant_k", "Aysu"], ["smith", "Seyyar Demirci", "npc_smith", "Tolga"], ["healer", "Yol Şifacısı", "npc_healer", "Bengü"]].map(([rol, unvan, model, ad]) => ({ ...koy.find((n) => n.id === rol + "_fire"), id: rol + "_yol", name: ad, title: unvan, model, faction: "", lines: [soz[rol]] }))]);

  /* Yerleşim */
  const z = oku("zone");
  const c = (a) => ({ t: "c", a, b: 0 });
  Object.assign(z.colliders, { kaktus: c(0.45), palmiye: c(0.32), kece_cadir: c(2.45), kumtasi: c(2.3), saz: null, nilufer: null, lav_gol: c(2.95), bazalt: c(1.7), gok_sutun: c(0.85), ucan_ada: null, bulut: null, gecit: { t: "b2", a: 2.25, b: 0.42 } });
  for (const d of DIYARLAR) {
    const r = tohum(d.x * 7 + d.z * 13 + 5);
    const dolu = [[KAMP.x, KAMP.z, KAMP.r + 1], [DEV.x, DEV.z, 15.5]];
    const ekle = (m, x, y, don = r() * 360, s = 1, f = d.pal, yuk) => z.props.push({ m, x: +(d.x + x).toFixed(2), z: +(d.z + y).toFixed(2), r: +don.toFixed(1), s: +s.toFixed(2), f, ...(yuk !== undefined ? { y: yuk } : {}) });
    /* Kamp */
    ekle("gecit", 0, -64.5, 0, 1, 3);
    const yurt = d.id === "bozkir" || d.id === "col" ? "kece_cadir" : "tent";
    ekle(yurt, -7.6, -60.4, 50, 0.95, 3);
    ekle(yurt, 7.6, -60.4, -50, 0.95, 3);
    ekle("torch", -4.2, -49.4, 0, 1, 3);
    ekle("torch", 4.2, -49.4, 0, 1, 3);
    ekle("crate", -9.2, -55, 20, 1, 3);
    ekle("barrel", -9.6, -53.8, 0, 1, 3);
    ekle("cart", 9.4, -54.6, 110, 1, 3);
    z.npcs.push({ id: "merchant_yol", x: d.x + 5.6, z: d.z - 55.2, yaw: 290 }, { id: "smith_yol", x: d.x - 5.6, z: d.z - 55.2, yaw: 70 }, { id: "healer_yol", x: d.x - 3.4, z: d.z - 60.6, yaw: 25 });
    dolu.push([0, -64.5, 4], [-7.6, -60.4, 4], [7.6, -60.4, 4], [9.4, -54.6, 2]);
    /* Bölgeler ve sürüler */
    YERLER.forEach(([x, y], i) => {
      z.regions.unshift({ name: d.yerler[i], x: d.x + x, z: d.z + y, r: 14 });
      const m = d.canavar[i];
      for (const [dx, dz, n] of [[-5, 3, 3], [5, -2, 3], [0, -7, 2]]) z.spawns.push({ monster: m[0], x: d.x + x + dx, z: d.z + y + dz, r: 4.5, count: n });
    });
    z.regions.unshift({ name: d.dev[1] + " Meydanı", x: d.x + DEV.x, z: d.z + DEV.z, r: 15 }, { name: d.ad + " Kampı", x: d.x + KAMP.x, z: d.z + KAMP.z, r: KAMP.r });
    z.spawns.push({ monster: d.dev[0], x: d.x + DEV.x, z: d.z + DEV.z, r: 0.01, count: 1 });
    const yolda = (x, y) => (Math.abs(x) < 4.2 && y > -62 && y < 44) || [[2, -30, 34, -16], [34, -16, 42, 0], [42, 0, 36, 27], [36, 27, 3, 40], [0, -28, -34, -18], [-34, -18, -42, 2], [-42, 2, -36, 25], [-36, 25, 0, 40]].some(([a, b, e, f]) => {
      const t = Math.max(0, Math.min(1, ((x - a) * (e - a) + (y - b) * (f - b)) / ((e - a) ** 2 + (f - b) ** 2)));
      return Math.hypot(x - a - (e - a) * t, y - b - (f - b) * t) < 4;
    });
    const serp = (m, n, { ic = 0, dis = R0 + 6, ara = 2, s = [0.85, 1.25], f = d.pal, yer, yolsuz = true, sinir = 0 } = {}) => {
      let k = 0;
      for (let i = 0; i < n * 14 && k < n; i++) {
        const a = r() * 6.2832, u = yer ? yer[2] * Math.sqrt(r()) : Math.sqrt(ic * ic + (dis * dis - ic * ic) * r());
        const x = (yer?.[0] ?? 0) + Math.sin(a) * u, y = (yer?.[1] ?? 0) + Math.cos(a) * u;
        if (Math.hypot(x, y) < sinir) continue;
        if ((yolsuz && yolda(x, y)) || dolu.some(([p, q, w]) => Math.hypot(x - p, y - q) < w + ara)) continue;
        ekle(m, x, y, r() * 360, s[0] + (s[1] - s[0]) * r(), f);
        if (ara > 0.5) dolu.push([x, y, ara]);
        k++;
      }
    };
    /* Kenar: her diyarın kendi duvarı */
    const kenar = (l, n, u, s, f = d.pal) => {
      for (let i = 0; i < n; i++) {
        const a = (i / n) * 6.2832 + r() * 0.08, w = u + r() * 7;
        ekle(l[i % l.length], Math.sin(a) * w, Math.cos(a) * w, r() * 360, s[0] + (s[1] - s[0]) * r(), f);
      }
    };
    const dik = (x, y, m, s, f = d.pal) => (ekle(m, x, y, r() * 360, s, f), dolu.push([x, y, 3 * s]));
    if (d.id === "bozkir") {
      kenar(["rock_b", "oak", "rock_a", "oak"], 46, 80, [1.2, 2]);
      kenar(["peak", "mountain"], 12, 176, [0.8, 1.15]);
      [[-40, -22], [-29, -25], [40, -20], [27, -8]].forEach(([x, y], i) => dik(x, y, i > 1 ? "kece_cadir" : "rock_a", i > 1 ? 1 : 1.2, 3));
      dik(44, 33, "statue", 1.1); dik(29, 34, "statue", 0.95); dik(-44, 30, "rock_b", 1.4);
      serp("saman", 12, { ara: 2.4, f: 3 }); serp("oak", 14, { ara: 4, s: [0.8, 1.15] }); serp("rock_c", 16, { ara: 1.4 }); serp("bush", 36, { ara: 0.4 }); serp("flowers", 60, { ara: 0.2, s: [0.9, 1.5] }); serp("log", 6, { ara: 2 });
    } else if (d.id === "batak") {
      kenar(["shadow_tree", "rock_b", "dead_tree", "shadow_tree"], 58, 79, [1.1, 1.8]);
      kenar(["cliff"], 20, 92, [1.2, 1.7]);
      for (const [x, y] of [[-44, -14], [-27, -29], [45, -24], [-20, 10], [22, 8], [-47, 34], [48, 20], [18, -40]]) { dik(x, y, "pool", 1.1); for (let i = 0; i < 2; i++) ekle("nilufer", x + (r() - 0.5) * 2, y + (r() - 0.5) * 2, r() * 360, 1.1, 3, 0.42); for (let i = 0; i < 5; i++) { const a = r() * 6.28; ekle("saz", x + Math.sin(a) * 3.9, y + Math.cos(a) * 3.9, r() * 360, 1, 3); } }
      serp("big_mushroom", 22, { ara: 2.4, s: [0.8, 1.7] }); serp("shadow_tree", 26, { ara: 3.4, s: [0.9, 1.35] }); serp("dead_tree", 12, { ara: 2.6 }); serp("fern", 80, { ara: 0.2, s: [1, 1.7] }); serp("mushroom", 40, { ara: 0.2 }); serp("log", 9, { ara: 2 }); serp("saz", 26, { ara: 0.6, f: 3 });
    } else if (d.id === "col") {
      kenar(["kumtasi", "rock_b", "kumtasi"], 34, 82, [1.2, 2.1]);
      kenar(["kumtasi"], 14, 108, [3.2, 5]);
      dik(38, -22, "pool", 1.35, 3); for (let i = 0; i < 9; i++) { const a = (i / 9) * 6.28; ekle("palmiye", 38 + Math.sin(a) * (5 + r() * 2), -22 + Math.cos(a) * (5 + r() * 2), r() * 360, 0.9 + r() * 0.35, 3); }
      ekle("ribs", -40, 30, 40, 1.5, 3); ekle("ribs", -30, 21, 100, 1.2, 3); ekle("skull", -44, 21, 60, 1.1, 3); dolu.push([-40, 30, 4], [-44, 21, 3]);
      [[43, 33], [30, 36], [46, 20]].forEach(([x, y]) => dik(x, y, "kumtasi", 1.25));
      for (const [x, y] of [[-9, 14], [9, -1], [-10, 0]]) dik(x, y, "column_broken", 1.1, 0); dik(10, 15, "obelisk", 1, 0);
      serp("kaktus", 40, { ara: 2.2, s: [0.75, 1.35], f: 3 }); serp("rock_c", 26, { ara: 1.4 }); serp("bones", 18, { ara: 0.5 }); serp("palmiye", 9, { ara: 3, f: 3 }); serp("rubble", 34, { ara: 0.2 });
    } else if (d.id === "kor") {
      kenar(["bazalt", "lava_rock", "bazalt", "rock_b"], 48, 79, [1.3, 2.2]);
      kenar(["spire"], 13, 172, [0.9, 1.25], 0);
      [[40, -10], [29, -24], [45, -22], [-18, 6], [18, 14], [-46, 14], [-24, 36], [22, -44], [48, 38]].forEach(([x, y], i) => dik(x, y, "lav_gol", 0.95 + (i % 3) * 0.2, 0));
      serp("bazalt", 26, { ara: 3, s: [0.7, 1.4] }); serp("lava_rock", 24, { ara: 2.4, f: 0 }); serp("dead_tree", 18, { ara: 2.4 }); serp("vent", 12, { ara: 2.2, f: 0 }); serp("bones", 14, { ara: 0.4 }); serp("rubble", 40, { ara: 0.2 });
    } else {
      kenar(["bulut"], 46, 80, [1.6, 3], 1);
      kenar(["ucan_ada"], 16, 104, [1.1, 2.2], 1);
      for (let i = 0; i < 12; i++) { const a = (i / 12) * 6.2832; ekle("gok_sutun", Math.sin(a) * 17, 55 + Math.cos(a) * 17, 0, 1.15, 1); }
      for (const [x, y] of YERLER.slice(0, 4)) for (let i = 0; i < 4; i++) { const a = i * 1.5708 + 0.6; ekle(i % 3 ? "gok_sutun" : "column_broken", x + Math.sin(a) * 12.4, y + Math.cos(a) * 12.4, r() * 360, 0.85 + r() * 0.2, 1); dolu.push([x + Math.sin(a) * 12.4, y + Math.cos(a) * 12.4, 1.4]); }
      dik(0, -20, "arch", 1.1, 1);
      serp("kiraz", 22, { ara: 3.4, s: [0.8, 1.15], f: 1 }); serp("crystal", 22, { ara: 1.8, f: 2 }); serp("statue", 6, { ara: 3, f: 1 }); serp("flowers", 70, { ara: 0.2, s: [0.9, 1.5], f: 2 }); serp("bush", 22, { ara: 0.4, f: 2 });
    }
  }
  /* Her başkentte bir geçit */
  for (let f = 0; f < 3; f++) {
    const [x, y] = yerlestir(f, 0, -12.9);
    z.props.push({ m: "gecit", x: +x.toFixed(2), z: +y.toFixed(2), r: (f * 120) % 360, s: 0.92, f });
  }
  yaz("zone", z);
  for (const d of DIYARLAR) {
    DEFTER.push(...d.canavar.map((m) => m[0]), d.dev[0]);
    PATRONLAR.add(d.dev[0]);
  }
};

/* ---------- Coğrafya ---------- */
/* Yürünemeyen dış kuşak: düz bir yamaç yerine kayalık sırtlar */
const rast = (i, j) => {
  const s = Math.sin(i * 127.1 + j * 311.7) * 43758.5453;
  return s - Math.floor(s);
};
const deger = (x, z) => {
  const i = Math.floor(x), j = Math.floor(z);
  let a = x - i, b = z - j;
  a = a * a * (3 - 2 * a);
  b = b * b * (3 - 2 * b);
  return (rast(i, j) * (1 - a) + rast(i + 1, j) * a) * (1 - b) + (rast(i, j + 1) * (1 - a) + rast(i + 1, j + 1) * a) * b;
};
const sirt = (x, z, i) => {
  let v = 0, k = 0.55, f = 0.034, w = 1;
  for (let o = 0; o < 4; o++) {
    const q = 1 - Math.abs(deger(x * f + o * 17, z * f - o * 9) * 2 - 1);
    v += q * q * k * w;
    w = Math.min(1, q * 1.5);
    k *= 0.5;
    f *= 2.1;
  }
  const t = Math.min(1, i / 30);
  return t * t * (3 - 2 * t) * (7 + 24 * v);
};
const kay = (d, x, z) => {
  let h = 0.8 * Math.sin(x * 0.061 + d.x) * Math.cos(z * 0.055 - 0.4) + 0.42 * Math.sin(x * 0.13 + z * 0.11 + 0.7) + 0.14 * Math.sin(x * 0.4) * Math.sin(z * 0.36 + 2.1);
  if (d.id === "col") h = h * 0.8 + 0.5 * Math.sin((x * 0.8 + z * 0.35) * 0.32);
  h *= E.Zone.Flatten(x, z, KAMP.x, KAMP.z - 3, KAMP.r + 5, 10) * E.Zone.Flatten(x, z, DEV.x, DEV.z, 16, 8);
  const i = Math.sqrt(x * x + z * z) - (R0 + 1.5);
  if (i > 0) h += d.id === "gok" ? -Math.min(26, i * i * 0.05) : sirt(x + d.x, z + d.z, i);
  return h;
};
yontem(E.Zone, "Height", function (eski, x, z) {
  const d = x * x + z * z > 90000 && diyar({ X: x, Z: z });
  if (d) return kay(d, x - d.x, z - d.z);
  const i = Math.sqrt(x * x + z * z) - (this.Bound + 2);
  return i > 0 ? eski(x, z) - i * i * 0.022 + sirt(x, z, i) : eski(x, z);
});
yontem(E.Zone, "PropHeight", function (eski, p) {
  const d = diyar(p);
  if (!d) return eski(p);
  if (p.Model === "ucan_ada") return -9 + ((p.X * 7.3 + p.Z * 3.1) % 15);
  if (p.Model === "bulut") return -4.5;
  if (p.Model === "peak" || p.Model === "mountain" || p.Model === "spire") return -2; // dağın eteği havada kalmasın
  return this.Height(p.X, p.Z) + p.Y;
});
yontem(E.Zone, "Resolve", function (eski, t, e) {
  const d = diyar(t);
  if (!d) return eski(t, e);
  const l = (d.$engel ??= this.colliders.a.filter((c) => (c.X - d.x) ** 2 + (c.Z - d.z) ** 2 < 14400));
  t = t.$c();
  const tut = { get v() { return t; }, set v(x) { t = x; } };
  for (let i = 0; i < 3; i++) {
    let s = false;
    for (const c of l) if (Math.abs(c.X - t.X) < c.Bound + 1.5 && Math.abs(c.Z - t.Z) < c.Bound + 1.5 && E.Zone.Push(c, tut, e)) s = true;
    if (!s) break;
  }
  const x = t.X - d.x, z = t.Z - d.z, u = Math.hypot(x, z);
  return u > R0 ? V(d.x + (x * R0) / u, d.z + (z * R0) / u) : t;
});
yontem(E.Zone, "SafeAt", (eski, p) => {
  const d = diyar(p);
  return d ? (Math.hypot(p.X - d.x - KAMP.x, p.Z - d.z - KAMP.z) < KAMP.r ? { Faction: 99, Center: V(d.x + KAMP.x, d.z + KAMP.z), Radius: KAMP.r } : null) : eski(p);
});
yontem(E.Zone, "Influence", (eski, f, p) => (diyar(p) ? 0 : eski(f, p)));
yontem(E.Zone, "RegionName", (eski, p) => {
  const a = eski(p), d = diyar(p);
  return d && a === "Üç Krallığın Sınırı" ? d.ad : a;
});
/* Diyar içinde yol: engelin çevresinden dolaşan birkaç adımlık düz yol */
yontem(E.PathFinder, "Find", function (eski, a, b) {
  const d = diyar(a);
  if (d !== diyar(b)) return null;
  if (!d) return eski(a, b);
  const l = new U.List();
  const z = this.zone, bos = (p) => !z.Blocked(p, 0.5);
  let p = a.$c();
  for (let i = 0; i < 40 && E.Vec2.Distance(p, b) > 5; i++) {
    const yon = Math.atan2(b.X - p.X, b.Z - p.Z);
    let s = null;
    for (const sapma of [0, 0.4, -0.4, 0.8, -0.8, 1.25, -1.25, 1.7, -1.7]) {
      const q = V(p.X + Math.sin(yon + sapma) * 4.5, p.Z + Math.cos(yon + sapma) * 4.5), orta = V(p.X + Math.sin(yon + sapma) * 2.2, p.Z + Math.cos(yon + sapma) * 2.2);
      if (bos(q) && bos(orta)) {
        s = q;
        break;
      }
    }
    if (!s) break;
    l.Add((p = s));
  }
  l.Add(z.Resolve(b, 0.42));
  return l;
});

/* ---------- Yolculuk ---------- */
const kampYeri = (d) => V(d.x + KAMP.x, d.z + KAMP.z + 1.5);
/** N 0: krallığına dön, 1-5: diyar. */
KOMUT.gec = function (p, k) {
  const d = DIYARLAR[k.N - 1];
  if (this.sinama) return this.Fail(p, "Mücadele sürerken yolculuk edemezsin.");
  if (this.Time < p.CombatUntil) return this.Fail(p, "Savaşın içindeyken yolculuk edemezsin.");
  if (d && p.C.Level < d.ac) return this.Fail(p, `${d.ad} ${d.ac}. seviyede açılır.`);
  if (d ? diyar(p.Pos) === d : !diyar(p.Pos)) return;
  if (d) {
    const y = kampYeri(d);
    this.Isinla(p, y.X, y.Z, 0);
  } else this.EvineGonder(p);
  this.Emit(olay({ T: "gec", N: d ? k.N : 0, X: p.Pos.X, Z: p.Pos.Z, OnlyFor: p.Id }));
  p.Touch();
};
yontem(E.World, "Revive", function (eski, p, e) {
  const d = p.Dead ? diyar(p.Pos) : null;
  eski(p, e);
  if (!d || p.Dead) return;
  const y = kampYeri(d);
  this.Isinla(p, y.X, y.Z, 0);
});
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  if (o.T !== "gec") return eski(o);
  const d = DIYARLAR[o.N - 1];
  this.fx.Column(this.fx.Ground(V(o.X, o.Z)), new U.Color(0.7, 0.5, 1));
  this.sound.Play("levelup", 0.6, 0, 0.8);
  if (d) this.hud.Banner(d.ad, `Sv ${d.sv[0]}–${d.sv[1]} · ${d.yazi}`, 3.6);
  this.rig.Snap(this.session.Latest.Yaw);
});

/* ---------- Görünüm: zemin, çimen, hava, küçük harita ---------- */
const kurZemin = (d, zone) => {
  const n = 104, g = new T.PlaneGeometry(1, 1, n, n), p = g.attributes.position, uv = g.attributes.uv;
  for (let i = 0; i < p.count; i++) {
    const u = uv.getX(i), v = uv.getY(i), x = (u * 2 - 1) * YARI, z = (v * 2 - 1) * YARI;
    p.setXYZ(i, -(x + d.x), zone.Height(x + d.x, z + d.z), z + d.z);
  }
  const ix = g.index.array; // x aynalı olduğundan yüzler ters döner
  for (let i = 0; i < ix.length; i += 3) [ix[i], ix[i + 1]] = [ix[i + 1], ix[i]];
  g.computeVertexNormals();
  if (g.attributes.normal.getY(Math.floor(p.count / 2)) < 0) {
    for (let i = 0; i < ix.length; i += 3) [ix[i], ix[i + 1]] = [ix[i + 1], ix[i]];
    g.computeVertexNormals();
  }
  globalThis.$doku.yer[d.id] = { x: d.x, z: d.z };
  const m = new T.Mesh(g, R.zemin("Textures/diyar_" + d.id));
  m.receiveShadow = true;
  R.scene.add(m);
  return m;
};
const pikseller = (ad, b) =>
  new Promise((ok) => {
    const i = new Image();
    i.onload = () => {
      const c = document.createElement("canvas");
      c.width = c.height = b;
      const g = c.getContext("2d", { willReadFrequently: true });
      g.drawImage(i, 0, 0, b, b);
      ok(g.getImageData(0, 0, b, b).data);
    };
    i.src = assets.urls[ad];
  });
const cimenKur = async (d) => {
  const c = R.cim();
  if (!c) return;
  c.$asil ??= { at: c.at, col: c.col, mask: c.mask };
  let k = c.$asil;
  if (d) {
    const b = 512;
    const [col, mask] = d.$cim ?? (d.$cim = [await pikseller("Textures/diyar_" + d.id, b), await pikseller(`Textures/diyar_${d.id}_mask`, b)]);
    if (S.d !== d) return;
    const s = (v) => Math.min(b - 1, Math.max(0, Math.floor(v * b)));
    k = { col, mask, at: (x, z) => (s((d.z + YARI - z) / (2 * YARI)) * b + s((x - d.x + YARI) / (2 * YARI))) * 4 };
  }
  Object.assign(c, k);
  c.ic = d ? (x, z) => Math.hypot(x - d.x, z - d.z) < R0 + 5 : null;
  c.tiles.clear();
  if (c.mesh) {
    const n = c.mesh.count / c.per;
    c.free = Array.from({ length: n }, (_, i) => n - 1 - i);
    c.mesh.instanceMatrix.array.fill(0);
    c.mesh.instanceMatrix.needsUpdate = true;
  }
};
const S = { d: null, zemin: new Map(), hava: null };
const gecis = (d, zone) => {
  S.d = d;
  if (d && !S.zemin.has(d)) S.zemin.set(d, kurZemin(d, zone));
  for (const [k, m] of S.zemin) m.visible = k === d;
  const m = E.Atmosphere.moods[3];
  S.hava ??= { Fog: m.Fog, Sky: m.Sky, Ground: m.Ground, Sun: m.Sun, Near: m.Near, Far: m.Far };
  if (d) {
    const [sis, gok, yer, gunes, yakin, uzak] = d.hava;
    Object.assign(m, { Fog: new U.Color(...sis), Sky: new U.Color(...gok), Ground: new U.Color(...yer), Sun: new U.Color(...gunes), Near: yakin, Far: uzak });
  } else Object.assign(m, S.hava);
  cimenKur(d);
};
yontem(E.Atmosphere, "Tick", function (eski, p, zone, ...a) {
  const d = diyar(p);
  if (d !== S.d) {
    gecis(d, zone);
    this.set = false; // hava bir anda değişsin
  }
  eski(p, zone, ...a);
});
yontem(E.Atmosphere, "Emit", function (eski, fx, p) {
  const d = S.d, w = this.weight;
  if (d) this.weight = d.id === "kor" ? [1, 0, 0, 0] : d.id === "gok" || d.id === "batak" ? [0, 0, 1, 0] : [0, 0, 0, 1];
  eski(fx, p);
  this.weight = w;
});
yontem(E.Hud, "Map", function (eski, s, ...a) {
  eski(s, ...a);
  const d = diyar(s.SelfPos), el = this.mapImage.el;
  if (this.$mapD !== d) {
    this.$mapD = d;
    this.$mapEski ??= el.style.backgroundImage;
    el.style.backgroundImage = d ? `url("${assets.urls["Textures/diyar_" + d.id]}")` : this.$mapEski;
  }
  if (!d) return;
  const k = 1.35, o = YARI * 2 * k;
  this.mapImage.style.width = o;
  this.mapImage.style.height = o;
  this.mapImage.style.left = 44 - (s.SelfPos.X - d.x + YARI) * k;
  this.mapImage.style.top = 44 - (YARI - (s.SelfPos.Z - d.z)) * k;
});
sar(E.Hud, "RegionNote", (eski, veri, ad) => {
  for (const d of DIYARLAR) {
    if (ad === d.ad) return `Sv ${d.sv[0]}–${d.sv[1]}`;
    if (ad === d.ad + " Kampı") return "Güvenli bölge · tüccar, demirci, şifacı";
    if (ad === d.dev[1] + " Meydanı") return `${d.dev[7]} · Sv ${d.dev[4]}`;
  }
  return eski(veri, ad);
});

/* Kimi patron başka bir paletle boyanır (Aybars ak ejderdir) */
export const PALET = new Map(DIYARLAR.filter((d) => d.dev[8] !== undefined).map((d) => [d.dev[0], d.dev[8]]));
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  eski(dt);
  for (const g of this.Views.a) {
    if (g.Snap.Kind !== 1) continue;
    const p = PALET.get(this.session.Data.Monsters.a[g.Snap.Def].Id);
    if (p === undefined) continue;
    const v = this.Find(g.Snap.Id);
    if (v && v.$pal !== p) {
      v.$pal = p;
      for (const r of v.renderers) r.sharedMaterials = r.sharedMaterials.map((m) => (m.name.startsWith("Glow") ? assets.material("Glow_ice") : assets.material("Palette_" + p)));
    }
  }
});
yontem(E.WorldRenderer, "Park", (eski, v) => {
  if (!U.$dead(v) && v.$pal !== undefined) {
    v.$pal = undefined;
    v.faction = -1;
    E.Art.Paint(v.renderers, 0);
  }
  eski(v);
});
window.eldoria.diyarAdi = (p) => diyar(p)?.ad;
/** Yolda koşan oyuncuların izlediği halka. */
export const HALKA_YOL = [[0, -28], [-16, -24], [-34, -18], [-42, 2], [-36, 25], [-18, 38], [0, 40], [18, 38], [36, 27], [42, 0], [34, -16], [18, -24]];

/* ---------- Harita penceresi ---------- */
const zorluk = (L, [a, b]) => (L < a - 1 ? ["Tehlikeli", "zor"] : L > b + 1 ? ["Kolay", "kolay"] : ["Sana göre", "uygun"]);
const diyarSatirlari = function (P) {
  const c = P.s.Self, L = c.Level, su = diyar(P.s.SelfPos);
  P.body.Add(Text("Diyarlar", "section first"));
  const satir = (no, ad, sv, ac, yazi, id, burada) => {
    const [z, k] = zorluk(L, sv);
    const d = document.createElement("button");
    d.type = "button";
    d.className = `diyar ${k}${L < ac ? " kilitli" : ""}${burada ? " burada" : ""}`;
    d.style.backgroundImage = `linear-gradient(90deg,rgba(10,8,14,.92) 34%,rgba(10,8,14,.35)),url("${assets.urls["Textures/" + (id ? "diyar_" + id : "ground")]}")`;
    const b = document.createElement("div");
    b.append(Object.assign(document.createElement("b"), { textContent: ad }), Object.assign(document.createElement("span"), { textContent: yazi }));
    d.append(b, Object.assign(document.createElement("em"), { textContent: `Sv ${sv[0]}–${sv[1]}` }), Object.assign(document.createElement("i"), { textContent: burada ? "Buradasın" : L < ac ? `${ac}. seviyede` : z }));
    d.addEventListener("click", () => {
      if (burada || L < ac) return;
      P.s.Request("gec", 0, no, "");
      P.Close();
    });
    P.body.el.append(d);
  };
  satir(0, "Üç Krallığın Sınırı", [1, 12], 1, "Başkentler, sancak taşları, Vorath", null, !su);
  DIYARLAR.forEach((d, i) => satir(i + 1, d.ad, d.sv, d.ac, d.yazi, d.id, su === d));
};
yontem(E.Panels, "Map", function (eski) {
  diyarSatirlari(this);
  const d = diyar(this.s.SelfPos);
  if (!d) {
    this.body.Add(Text("Üç Krallığın Sınırı", "section"));
    const once = this.s.Data.Zone.Spawns;
    // Diyar patronları ana haritada görünmesin
    this.s.Data.Zone.Spawns = Object.assign(Object.create(Object.getPrototypeOf(once)), once, { a: once.a.filter((g) => !diyar(g.Center)) });
    try {
      eski();
    } finally {
      this.s.Data.Zone.Spawns = once;
    }
    return;
  }
  this.nextMap = U.Time.unscaledTime + 1;
  this.title.text = "Harita";
  this.note.text = this.s.Data.Zone.RegionName(this.s.SelfPos);
  this.body.Add(Text(d.ad, "section"));
  const h = document.createElement("div");
  h.className = "diyar-harita";
  h.style.backgroundImage = `url("${assets.urls["Textures/diyar_" + d.id]}")`;
  const nokta = (x, z, s, yazi) => {
    const n = document.createElement("div");
    n.className = "diyar-nokta " + s;
    n.style.left = ((x + YARI) / (2 * YARI)) * 100 + "%";
    n.style.top = ((YARI - z) / (2 * YARI)) * 100 + "%";
    if (yazi) n.append(Object.assign(document.createElement("span"), { textContent: yazi }));
    h.append(n);
  };
  nokta(KAMP.x, KAMP.z, "kamp", "Kamp");
  YERLER.forEach(([x, z], i) => nokta(x, z, "av", `${d.canavar[i][1]} Sv ${d.canavar[i][4]}`));
  nokta(DEV.x, DEV.z, "dev", `${d.dev[1]} Sv ${d.dev[4]}`);
  nokta(this.s.SelfPos.X - d.x, this.s.SelfPos.Z - d.z, "ben", "");
  this.body.el.append(h);
  this.foot.Add(Btn("Krallığına dön", "btn primary", () => (this.s.Request("gec", 0, 0, ""), this.Close())));
});

/* Geçidin içine yürüyünce harita açılır */
const gecitler = () => (S.gecit ??= [...[0, 1, 2].map((f) => yerlestir(f, 0, -12.9)), ...DIYARLAR.map((d) => [d.x, d.z - 64.5])]);
yontem(E.Hud, "Refresh", function (eski, s, ...a) {
  eski(s, ...a);
  const p = s.SelfPos, ic = gecitler().some(([x, z]) => Math.hypot(p.X - x, p.Z - z) < 1.5);
  if (ic && !this.$gecitte && !window.eldoria.havada?.(s) && !oyun().Panels.Open && !s.Latest.Dead) {
    oyun().StopRoute();
    oyun().Panels.OpenMap();
  }
  this.$gecitte = ic;
});
/* Hedef başka diyardaysa haritayı aç */
yontem(E.GameRoot, "WalkTo", function (eski, hedef, npc) {
  const s = this.Session;
  if (s?.InWorld && diyar(hedef) !== diyar(s.SelfPos)) {
    const d = diyar(hedef);
    this.Hud.Toast(d ? `Orası ${d.ad}: haritadan geç` : "Hedefin krallığında: haritadan dön", false);
    if (!this.Panels.Open) this.Panels.OpenMap();
    return;
  }
  eski(hedef, npc);
});
