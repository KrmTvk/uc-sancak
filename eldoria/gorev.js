// ELDORIA 1.1.0: "Yitik Sancak". Beş diyarda yirmi görevlik tek hikâye; her diyarın kampında bir anlatıcı, yol kıyısında bir sandık.
import { yontem, sar, V, TOZ } from "./yenilikler.js";
import { YUMURTA } from "./yasam.js";
import { DIYARLAR } from "./diyar.js";
const { E } = window.eldoria;
const EFSUN = "efsun_tasi";

/* Her görev: [ad, verirken, bitince, hedef yazısı] */
const HIKAYE = {
  bozkir: {
    kim: ["Aybike", "Kervanbaşı", "npc_trainer_k", ["Bozkırda yol aranmaz, yıldız aranır.", "Kervan geç kalır ama kimseyi geride bırakmaz."]],
    sandik: [-29, 21, 120], canavar: ["bz_domuz", 8, "bz_haydut", 10],
    g: [
      ["Ezilen Başaklar", "Domuz sürüsü hasadı çiğniyor. Sekizini hakla, yoksa kışın kampta ekmek pişmez.", "Başaklar doğruldu. Otur da anlatayım: bu ovada eskiden üç değil, dört sancak dalgalanırmış.", "Bozkır Domuzu yen"],
      ["Gömülü Sandık", "Babam haydutlar gelmeden sandığını halka yolun kıyısına gömmüş. Kurt Tepesi'ne giden yolu izle.", "İçinden bir sancak resmi çıktı, dördüncü sancağın resmi. Ben onu masal sanırdım.", "Eski sandığı bul"],
      ["Obanın Fısıltısı", "Haydutlar resmi duymuş, obalarında bizi konuşuyorlar. On tanesine konuşacak daha iyi bir konu ver.", "Sustular. Biri kaçarken bağırmış: Toynak Han'ın boynunda eski bir kumaş sallanıyormuş.", "Bozkır Haydudu yen"],
      ["Toynak Han", "Sancağın bir parçası o devin boynunda. Meydanına gir; yerde kırmızı görünce durma, kaç.", "İlk parça elimizde. Şu yosun lekesine bak, sıradaki bataklıkta olmalı.", "Toynak Han'ı yen"],
    ],
  },
  batak: {
    kim: ["Selman Dede", "Sazcı", "npc_merchant", ["Bataklık acele edeni yutar, oturanı dinler.", "Sazı kestim, düdük yaptım. Kurbağalar beğenmedi."]],
    sandik: [29, 21, 240], canavar: ["bt_orumcek", 8, "bt_golem", 10],
    g: [
      ["Zehirli Ağlar", "Nilüferlerin arasına ağ germişler, kayığım geçmiyor. Sekiz örümceği temizle.", "Sular açıldı. Aybike'nin haberi geldi, ne aradığını biliyorum evlat.", "Zehir Örümceği yen"],
      ["Suyun Sakladığı", "Eski muhafızlar kaçarken bir sandığı yolun kıyısında bırakmış. Yosunu kazı, altından çıkar.", "Defterde tek cümle var: \"Sancağı beşe böldük ki kimse tek başına taşımasın.\"", "Yosunlu sandığı bul"],
      ["Yosunlu Yumruklar", "Golemler defteri istiyor, gece kampın çevresinde dolandılar. Onunu durdur.", "Göğüslerinde aynı damga vardı. Bunlar bir zamanlar o krallığın bekçileriymiş.", "Yosun Golemi yen"],
      ["Zehir Ana", "İkinci parça onun ağında asılı. Yavruları gelince önce onları temizle, sonra anaya dön.", "İkinci parça da bizde. Kıvrımlarına kum dolmuş, bu bezin yolu çölden geçmiş.", "Zehir Ana'yı yen"],
    ],
  },
  col: {
    kim: ["Zühre", "Kuyu Bekçisi", "npc_healer", ["Su burada altından pahalıdır, ama yolcudan para almam.", "Kum her izi siler. Hatırlamak bize düşer."]],
    sandik: [-29, 21, 60], canavar: ["cl_kurt", 8, "cl_iskelet", 10],
    g: [
      ["Kuyunun Başı", "Kum kurtları kuyunun başını tuttu, üç gündür su çekemiyoruz. Sekizini uzaklaştır.", "Al, ilk kova senin. Selman'ın gönderdiği defteri de okudum, doğru yerdesin.", "Kum Kurdu yen"],
      ["Kumun Altı", "Fırtına dün gece yol kıyısında bir sandığın kapağını açığa çıkardı. Kum yine örtmeden yetiş.", "Bir ferman bu. Altında dört mühür var; dördüncünün üstünü kazımışlar.", "Kum altındaki sandığı bul"],
      ["Gömülü Alay", "Gömülü askerler her gece boş bir direğe selam duruyor. Onunu yatır, belki huzur bulurlar.", "Biri düşerken \"Kağan bize yalan söyledi\" demiş. O krallığı yıkan savaş değilmiş demek.", "Gömülü Asker yen"],
      ["Kum Kağanı", "Kağan sancağı üstüne pelerin yapmış. Bin yıldır taşıdığı yalanı sırtından al.", "Üçüncü parça. Kenarı yanık, hâlâ kor kokuyor. Yolun derinliğe iniyor.", "Kum Kağanı'nı yen"],
    ],
  },
  kor: {
    kim: ["Kürşat", "Kor Nöbetçisi", "npc_smith", ["Buranın serin yeri gölgem, onu da ben kullanıyorum.", "Lav yavaş akar. Yine de yarışma."]],
    sandik: [29, 21, 300], canavar: ["kr_kurt", 8, "kr_golem", 10],
    g: [
      ["Közden Köpekler", "Köpekler nöbet yerimi üç kez bastı. Sekizini haklarsan bu gece sırtımı dönüp uyurum.", "İlk rahat uykum olacak. Zühre'nin fermanını gördüm, kazınan mührü tanıyorum.", "Kor Köpeği yen"],
      ["Yanmayan Sandık", "Lavın kıyısında yıllardır duran bir sandık var, ne yanıyor ne batıyor. Elini çabuk tut.", "Mühür kalıbı bu: üç kuş, tek yuva. Üç krallığın sancağındaki kuşlarla aynı.", "Yanmayan sandığı bul"],
      ["Magma Yürekleri", "Kalıbı ısıtmak için golem yüreği gerek. Onunu yen, gerisini ocakta hallederim.", "Kalıp ısındı, arkasında yazı çıktı: \"Gökte buluşuruz.\" Harabeler'i kastetmiş olmalı.", "Magma Golemi yen"],
      ["Kızgan", "Dördüncü parça Kızgan'ın yuvasında. Alev solurken yanında durma, yanından geç.", "Dört parça oldu. Sonuncusu yukarıda, bulutların üstünde. Benim yerime de bak oraya.", "Kızgan'ı yen"],
    ],
  },
  gok: {
    kim: ["İlay", "Yıldız Okuyan", "npc_trainer_k", ["Yıldızlar konuşmaz, tekrar eder. Dikkat edersen anlarsın.", "Buradan bakınca üç krallığın sınırı görünmüyor."]],
    sandik: [-29, 21, 150], canavar: ["gk_golem", 8, "gk_iskelet", 10],
    g: [
      ["Işığın Bekçileri", "Muhafızlar seni düşman sanıyor. Sekizini geç ki öbürleri yol versin.", "Yol verdiler. Seni bekliyordum, dört parçayı buraya kadar getiren ilk kişi sensin.", "Gök Muhafızı yen"],
      ["Son Mektup", "Kraliçenin sandığı halka yolun kıyısında duruyor. Kimse açamadı, sen dene.", "Mektup şöyle: \"Üç çocuğuma üç sancak bıraktım. Dördüncüsü yeniden bir araya gelecekleri güne kalsın.\" Üç krallık kardeşmiş.", "Kraliçenin sandığını bul"],
      ["Yıldız Şövalyeleri", "Şövalyeler kraliçeye verdikleri sözü tutuyor, sancağa kimseyi yaklaştırmıyorlar. Onuna gücünü göster.", "Kılıçlarını indirdiler. Geriye yalnız Aybars kaldı.", "Yıldız Şövalyesi yen"],
      ["Aybars", "Son parça Aybars'ın kanadının altında. Onu yıkman değil, layık olduğunu göstermen gerek. Yine de hafife alma.", "Beş parça birleşti. Üç krallığın mirası artık tek bir sancak ve onu sen taşıyorsun. Eldoria bunu unutmayacak.", "Aybars'ı yen"],
    ],
  },
};
export const HIKAYE_SIRA = ["bozkir", "batak", "col", "kor", "gok"];
export const hikayeNo = (f, id, n) => `${f}_y${HIKAYE_SIRA.indexOf(id)}${n}`;
/** Bu karakter kaç diyarın hikâyesini bitirdi? */
export const hikayeBitti = (c, id) => c.Completed.Contains(hikayeNo(c.Faction.Id, id, 4));

const onceki = window.eldoria.hazirla;
window.eldoria.hazirla = (metin) => {
  onceki(metin);
  const oku = (ad) => JSON.parse(metin["Data/" + ad]), yaz = (ad, x) => (metin["Data/" + ad] = JSON.stringify(x));
  const kisi = oku("npcs"), asil = kisi.find((n) => n.id === "trainer_fire"), z = oku("zone"), q = oku("quests"), mon = oku("monsters");
  const yeni = [];
  for (const d of DIYARLAR) {
    const h = HIKAYE[d.id], [ad, unvan, model, sozler] = h.kim, npc = "yol_" + d.id, sandik = "sandik_" + d.id;
    kisi.push({ ...asil, id: npc, name: ad, title: unvan, model, lines: sozler, role: "quest", shop: undefined });
    z.npcs.push({ id: npc, x: d.x + 3.6, z: d.z - 60.4, yaw: 335 });
    const [sx, sy, yon] = h.sandik;
    z.objects.push({ id: sandik, name: "Eski Sandık", model: "chest", x: d.x + sx, z: d.z + sy, yaw: yon });
    z.props = z.props.filter((p) => Math.hypot(p.x - d.x - sx, p.z - d.z - sy) > (/grass|flower|fern|mushroom$|rubble|bones/.test(p.m) ? 1.2 : 3.6) && Math.hypot(p.x - d.x - 3.6, p.z - d.z + 60.4) > 1.6);
    const L = d.sv, xp = (oran, lv) => Math.round(E.GameData.XpForNext(Math.min(19, lv)) * oran), silah = Math.min(6, 2 + Math.ceil(L[1] / 4));
    const [m1, n1, m2, n2] = h.canavar, dev = mon.find((m) => m.id === d.dev[0]);
    const hedef = [{ type: "kill", target: m1, count: n1 }, { type: "open", target: sandik, count: 1 }, { type: "kill", target: m2, count: n2 }, { type: "kill", target: dev.id, count: 1 }];
    const odul = [
      { xp: xp(0.1, L[0]), gold: 60 + L[0] * 14, items: [{ item: "health_potion", n: 4 }, { item: EFSUN, n: 1 }] },
      { xp: xp(0.08, L[0]), gold: 40 + L[0] * 10, items: [{ item: YUMURTA, n: 1 }] },
      { xp: xp(0.13, L[0] + 1), gold: 80 + L[0] * 18, items: [{ item: TOZ, n: 3 }, { item: EFSUN, n: 1 }] },
      { xp: xp(0.24, L[1]), gold: 200 + L[1] * 40, honor: 60, items: [{ item: "class_weapon_" + silah, n: 1 }, { item: TOZ, n: 5 }] },
    ];
    for (const f of ["fire", "ice", "shadow"])
      h.g.forEach(([isim, yazi, son, etiket], i) =>
        yeni.push({ id: hikayeNo(f, d.id, i + 1), faction: f, name: isim, giver: npc, turnin: npc, minLevel: Math.max(d.ac, i === 3 ? L[0] : d.ac), text: yazi, done: son, objective: { ...hedef[i], label: etiket }, rewards: odul[i], next: i < 3 ? hikayeNo(f, d.id, i + 2) : "" }),
      );
  }
  yaz("npcs", kisi);
  yaz("zone", z);
  yaz("quests", [...q, ...yeni]);
};
/* Diyardayken önce o diyarın hikâyesi izlenir; ana haritada ana görev önde kalır. */
const nerede = () => {
  const s = window.eldoria.root?.Session;
  if (!s?.InWorld) return -1;
  const p = s.SelfPos;
  return HIKAYE_SIRA.indexOf(DIYARLAR.find((d) => Math.hypot(d.x - p.X, d.z - p.Z) < 150)?.id);
};
yontem(E.Character, "Tracked", function (eski, veri, yeni) {
  const no = nerede(), kok = `${this.Faction.Id}_y${no}`;
  if (no >= 0) {
    let aday = null;
    for (const q of veri.Quests.a) {
      if (!q.Id.startsWith(kok)) continue;
      if (this.Quests.ContainsKey(q.Id)) return (yeni.v = false), q;
      if (!aday && this.CanAccept(veri, q)) aday = q;
    }
    if (aday) return (yeni.v = true), aday;
  }
  return eski(veri, yeni);
});
