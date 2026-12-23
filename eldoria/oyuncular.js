// ELDORIA 0.9.0: yapay zekâ oyuncular. Sıralamada yarışır, sohbette konuşur, başkentte ve yollarda gezerler.
// Hepsi yapay zekâdır ve sorulunca bunu söylerler; gerçek bir oyuncuyu taklit etmezler.
import { yontem, sar, V, Box, Text, Btn, Icon, oyun, tam } from "./yenilikler.js";
import { PENCERE, patronZaman, sureYaz, simdi } from "./yasam.js";
import { baskinZaman, isikVer } from "./nostalji.js";
import { modelAdi } from "./kadin.js";
import { diyar, HALKA_YOL } from "./diyar.js";
import { yuru } from "./sehir.js";
const { U, E, R, assets } = window.eldoria;

/* ---------- Kadro: en güçlüden başlayarak ---------- */
const AD = "Kara Alper e|Ceren Han k|Demir Kutlu e|Gece Kuşu k|Boz Timur e|Ayça Su k|Kızıl Tuna e|Mira k|Yıldırım Efe e|Eylül k|Sarp Yamaç e|Defne Işık k|Kurt Bora e|Şirin k|Oğuz Ata e|Hazal k|Ilgaz e|Nehir k|Barlas e|Lara k|Toprak e|Azra k|Çağan e|Beren k|Koray e|Pelin k|Atlas e|İpek k|Rüzgâr e|Zehra k|Doğu e|Ada k|Yiğit e|Selin k|Cenk e|Bahar k|Taylan e|Duru k|Mert e|Ezgi k|Uras e|Melis k|Levent e|Asya k|Volkan e|Yonca k|Arda e|Gizem k|Emir e|Cemre k|Savaş e|Nil k|Berk e|Dilara k|Kaan e|Ece k|Yavuz e|Ilgın k|Deniz e|Su k".split("|");
const LONCA = ["Kor Ocağı", "Buz Sancağı", "Gece Nöbeti", "Altın Pençe", "Son Kale"];
const DEVIR = 1797966000; // yarışın başladığı an
const kar = (n) => {
  n = Math.imul(n ^ (n >>> 15), 2246822519);
  n = Math.imul(n ^ (n >>> 13), 3266489917);
  return ((n ^ (n >>> 16)) >>> 0) / 4294967296;
};
let KADRO = null;
export const kadro = (veri) =>
  (KADRO ??= AD.map((x, i) => {
    const s = veri.Classes.a[Math.floor(kar(i * 7 + 3) * 6)];
    return { no: i, ad: x.slice(0, -2), kadin: x.endsWith("k"), sinif: s, f: Math.floor(kar(i * 13 + 5) * 3), lonca: LONCA[Math.floor(kar(i * 17 + 1) * LONCA.length)], bas: 31 * Math.pow(1 - i / 62, 1.35) + 2.5 + kar(i * 29) * 1.6, hiz: 0.25 + kar(i * 31 + 9) * 0.55, kalite: 0.35 + kar(i * 37 + 2) * 0.6 };
  }));
/** Bugünkü hâli: her gün biraz ilerler, gün içinde de kıpırdar. */
export const hal = (o) => {
  const g = Math.max(0, (simdi() - DEVIR) / 86400);
  const p = Math.min(56, o.bas + o.hiz * Math.pow(g, 0.8) + 0.12 * Math.sin(g * 9 + o.no));
  const sv = Math.max(2, Math.min(20, Math.floor(p)));
  return { sv, usta: p > 20 ? Math.min(40, Math.floor(p - 20)) : 0, av: Math.round(p * p * (14 + o.kalite * 16)) };
};
/** Silahının ışıltısı: gücüyle gelir (+7, +9, zirvedekilerde +11) */
export const yzIsik = (o) => {
  const h = hal(o), a = o.kalite * (2 + h.sv * 0.4);
  return h.usta >= 24 ? 3 : a >= 8.5 ? 2 : a >= 6 ? 1 : 0;
};
export const gucPuani = (s) => Math.round(s.Atk * 6 + s.Hp * 0.55 + s.Def * 4 + s.Crit * 500);
const gucKap = new Map();
/* Yapay zekâ oyuncunun gücü, aynı seviyede gerçekten kuşanılabilecek eşyadan hesaplanır. */
export const yzDurum = (veri, o, h = hal(o)) => {
  const arti = Math.min(9, Math.round(o.kalite * (2 + h.sv * 0.4)));
  const k = `${o.sinif.Id}|${h.sv}|${arti}|${h.usta}`;
  if (!gucKap.has(k)) {
    const c = E.Character.Create(veri, "x", ["fire", "ice", "shadow"][o.f], o.sinif.Id);
    c.Level = h.sv;
    for (const d of veri.Items.Values)
      if (d.IsEquipment && !d.Honor && d.Level <= h.sv && (!d.ClassId || d.ClassId === o.sinif.Id) && (!c.Equip[d.Type] || d.Level > c.Equip[d.Type].Def.Level)) c.Equip[d.Type] = new E.ItemStack().$ctor(d, 1, arti);
    if (h.usta) c.Ek.p = [0, 1, 2, 3].map((i) => Math.min(10, Math.floor((h.usta + i) / 4)));
    gucKap.set(k, c.ComputeStats());
  }
  return gucKap.get(k);
};
const yzGuc = (veri, o, h) => gucPuani(yzDurum(veri, o, h));
/* ---------- Arena puanı: güçten gelir, her gün biraz oynar ---------- */
export const guctenPuan = (g) => Math.round(700 + 1250 * Math.pow(Math.min(1.25, g / 3300), 0.9));
export const yzPuan = (veri, o) => guctenPuan(yzGuc(veri, o, hal(o))) + Math.round((kar(Math.floor(simdi() / 86400) * 61 + o.no * 7) - 0.5) * 90);
export const siralama = (veri, ben) => {
  const l = kadro(veri).map((o) => {
    const h = hal(o);
    return { ad: o.ad, kadin: o.kadin, sinif: o.sinif, f: o.f, lonca: o.lonca, ...h, guc: yzGuc(veri, o, h), arena: yzPuan(veri, o) };
  });
  l.push({ ben: true, kadin: !!ben.Ek.c, ad: ben.Name, sinif: ben.Class, f: ben.Faction.Index, lonca: ben.Ek.l?.a ?? "", sv: ben.Level, usta: ben.Ek.m, av: ben.Kills, guc: gucPuani(ben.ComputeStats()), arena: ben.Ek.a?.[0] || guctenPuan(gucPuani(ben.ComputeStats())) });
  return l;
};
const OLCU = [["guc", "Güç"], ["sv", "Seviye"], ["av", "Av"], ["arena", "Arena"]];
const deg = (x, k) => (k === "sv" ? x.sv * 1000 + x.usta * 20 + x.guc / 1e5 : x[k]);
PENCERE.siralama = function () {
  const k = this.$olcu ?? "guc", l = siralama(this.s.Data, this.s.Self).sort((a, b) => deg(b, k) - deg(a, k));
  this.title.text = "Sıralama";
  const yer = l.findIndex((x) => x.ben);
  this.note.text = `${yer + 1}. sıradasın`;
  const sec = Box("seg", []);
  for (const [id, ad] of OLCU) sec.Add(Btn(ad, "seg-btn" + (id === k ? " on" : ""), () => ((this.$olcu = id), this.Rebuild())));
  this.body.Add(sec);
  const satir = (x, i) => {
    const d = document.createElement("div");
    d.className = "sira" + (x.ben ? " ben" : "") + (i < 3 ? " ilk" + i : "");
    const b = document.createElement("div");
    b.className = "sira-ad";
    b.append(Object.assign(document.createElement("b"), { textContent: x.ad }), Object.assign(document.createElement("span"), { textContent: `Sv ${x.sv}${x.usta ? "+" + x.usta : ""} ${x.sinif.Name}${x.lonca ? " · " + x.lonca : ""}` }));
    const n = Object.assign(document.createElement("em"), { textContent: i + 1 });
    const p = Object.assign(document.createElement("strong"), { textContent: k === "sv" ? "Sv " + x.sv + (x.usta ? "+" + x.usta : "") : this.Num(x[k]) });
    d.append(n, Icon(window.eldoria.yuz(x.sinif.Id, x.kadin), "sira-ikon f" + x.f).el, b, p);
    this.body.el.append(d);
  };
  const ust = Math.min(20, l.length);
  l.slice(0, ust).forEach(satir);
  if (yer >= ust) {
    this.body.Add(Text("· · ·", "text muted"));
    for (let i = Math.max(ust, yer - 2); i <= Math.min(l.length - 1, yer + 2); i++) satir(l[i], i);
  }
  const once = l[yer - 1];
  if (once) this.body.Add(Text(k === "guc" ? `${once.ad} seni ${this.Num(once.guc - l[yer].guc)} güçle geçiyor.` : `Bir üstünde ${once.ad} var.`, "text gold"));
  else this.body.Add(Text("Zirvedesin! Herkes seni konuşuyor.", "text gold"));
  this.body.Add(Text("Listedeki öteki oyuncular yapay zekâdır; her gün biraz daha güçlenirler.", "text muted"));
  this.foot.Add(Btn("Menü", "btn", () => this.Go("menu")));
};

/* ---------- Başkentte ve yolda gezenler ---------- */
window.eldoria.gezginler = (f, n) => {
  const veri = oyun().Data, t = Math.floor(simdi() / 900);
  const l = kadro(veri).filter((o) => o.f === f || o.no % 5 === 0);
  const bas = Math.floor(kar(t * 3 + f) * l.length);
  return Array.from({ length: n }, (_, i) => {
    const o = l[(bas + i * 5) % l.length];
    return { ad: o.ad, f: o.f, sv: hal(o).sv, model: modelAdi(o.sinif, o.kadin), isik: yzIsik(o) };
  });
};

/* Av yerlerinde koşan oyuncular: diyarda halka yolu, ana haritada en yakın yolu izlerler. */
const Y = { l: [], yer: null, sonra: 0 };
const yolSec = (zone, p) => {
  const d = diyar(p);
  if (d) return { k: d.id, sv: d.sv, n: [...HALKA_YOL, HALKA_YOL[0]].map(([x, z]) => V(d.x + x, d.z + z)), halka: true };
  let en = null, u = 38;
  zone.Paths.a.forEach((y, i) => {
    const b = Math.min(...Array.from(y, (q) => Math.hypot(q.X - p.X, q.Z - p.Z)));
    if (b < u) [u, en] = [b, i];
  });
  if (en === null || Math.hypot(p.X, p.Z) > 118) return null;
  const r = Math.hypot(p.X, p.Z);
  return { k: "yol" + en, sv: r > 85 ? [2, 8] : [6, 14], n: Array.from(zone.Paths.a[en]), halka: false };
};
const yolcuSil = () => {
  for (const k of Y.l) {
    U.Object.Destroy(k.v.gameObject);
    k.el.remove();
  }
  Y.l = [];
  Y.yer = null;
};
yontem(E.WorldRenderer, "Sync", function (eski, dt) {
  eski(dt);
  const s = this.session, zone = s.Data.Zone, p = s.SelfPos, n = U.Time.time;
  if (n > Y.sonra || n < Y.sonra - 5) {
    Y.sonra = n + 1.2;
    const y = this.hud?.$sinama || s.constructor !== E.LocalSession || zone.SafeZones.a.some((z) => E.Vec2.Distance(z.Center, p) < 40) ? null : yolSec(zone, p);
    if ((y?.k ?? null) !== Y.yer) {
      yolcuSil();
      Y.yer = y?.k ?? null;
      const kac = [0, 3, 5][E.GameSettings.Quality] ?? 3;
      if (y) {
        const uygun = kadro(s.Data).filter((o) => { const v = hal(o).sv; return v >= y.sv[0] - 1 && v <= y.sv[1] + 4; });
        const bas = Math.floor(Math.random() * uygun.length);
        for (let i = 0; i < kac && uygun.length; i++) {
          const o = uygun[(bas + i * 3) % uygun.length];
          const v = E.Art.Spawn(modelAdi(o.sinif, o.kadin), this.transform).GetComponent(E.EntityVisual);
          v.Setup(1, o.f, U.Color.white);
          isikVer(v, yzIsik(o));
          yuru(v);
          const el = document.createElement("div");
          el.className = "gezgin-ad";
          el.append(Object.assign(document.createElement("b"), { textContent: o.ad }), Object.assign(document.createElement("span"), { textContent: "Sv " + hal(o).sv }));
          el.style.display = "none";
          this.hud.world.el.append(el);
          const j = Math.floor(((i + 0.5) / kac) * (y.n.length - 1));
          Y.l.push({ v, el, yol: y, j, yon: i % 2 ? 1 : -1, yer: V(y.n[j].X + i - 1, y.n[j].Z + 1.2), yaw: 0, hiz: 4.4 + i * 0.35, bekle: 0, pay: (i % 2 ? 1.5 : -1.5) });
        }
      }
    }
  }
  const h = U.Screen.height;
  for (const k of Y.l) {
    const m = k.yol.n, t = m[k.j];
    const dx = t.X + k.pay - k.yer.X, dz = t.Z + k.pay * 0.6 - k.yer.Z, u = Math.hypot(dx, dz);
    let kosar = false;
    if ((k.bekle -= dt) <= 0) {
      if (u < 0.8) {
        k.j += k.yon;
        if (k.yol.halka) k.j = (k.j + m.length - 1) % (m.length - 1);
        else if (k.j < 0 || k.j >= m.length) (k.yon *= -1), (k.j += 2 * k.yon);
        if (Math.random() < (k.yol.halka ? 0.3 : 0.06)) k.bekle = 2 + Math.random() * 4;
      } else {
        const a = Math.min(u, k.hiz * dt);
        k.yer = V(k.yer.X + (dx / u) * a, k.yer.Z + (dz / u) * a);
        k.yaw += U.Mathf.DeltaAngle(k.yaw, (Math.atan2(dx, dz) * 180) / Math.PI) * (1 - Math.exp(-8 * dt));
        kosar = true;
      }
    }
    const uzak = Math.hypot(k.yer.X - p.X, k.yer.Z - p.Z), gor = uzak < 60;
    if (k.gor !== gor) k.v.gameObject.SetActive((k.gor = gor));
    let ad = false;
    if (gor) {
      const y = zone.Height(k.yer.X, k.yer.Z);
      k.v.transform.position = new U.Vector3(k.yer.X, y, k.yer.Z);
      k.v.transform.rotation = U.Quaternion.Euler(0, k.yaw, 0);
      k.v.player?.Play(kosar ? "Run" : "Idle", true, false, kosar ? k.hiz / 5.2 : 1);
      k.v.player?.Update(dt);
      if (uzak < 20 && this.rig?.Camera) {
        const q = this.rig.Camera.WorldToViewportPoint(new U.Vector3(k.yer.X, y + 2.25, k.yer.Z));
        if (q.z > 1 && q.x > 0.03 && q.x < 0.97 && q.y > 0.2 && q.y < 0.93) {
          ad = true;
          k.el.style.transform = `translate(-50%,-100%) translate(${(q.x * 100).toFixed(2)}vw,${((1 - q.y) * h).toFixed(1)}px)`;
        }
      }
    }
    if (k.adG !== ad) k.el.style.display = (k.adG = ad) ? "" : "none";
  }
});
yontem(E.WorldRenderer, "End", function (eski) {
  yolcuSil();
  eski();
});

/* ---------- Sohbet ---------- */
const sec = (l) => l[Math.floor(Math.random() * l.length)];
const sirala = (x) => x;
const YER = ["Altın Bozkır", "Zümrüt Bataklık", "Kızıl Çöl", "Kor Derinlik", "Yanık Tarla", "Kül Koruluğu", "Donmuş Ova", "Ağ Ormanı", "Fener Bataklığı", "Köz Kampı", "Buzul Dili", "Eski Mezarlar"];
const ESYA = ["+7 Ejder Kıran", "+5 Şövalye Zırhı", "2 efsunlu yüzük", "Kurt Tılsımı", "10 Kara Cevher", "+6 asa", "Ejder Miğferi"];
/* Tek satır ya da soru cevap; her biri bir işlev, o anki dünyaya göre konuşur. */
const KONU = [
  () => [`Pazara ${sec(ESYA)} koydum, bakan var mı?`],
  () => [`${sec(YER)} için grup arıyorum`, sec(["Geliyorum", "Beş dakikaya oradayım", "Ben de katılayım"])],
  () => ["Golemden Ejder Tılsımı düştü!", sec(["Tebrikler, ben hâlâ baykuştayım", "Şanslısın", "Uğurlu olsun"])],
  () => ["Örste +10'u tutturdum sonunda", sec(["Kaçıncı denemede?", "Helal olsun", "Benimki iki kere geri düştü"])],
  () => ["Balık tutmak bayağı dinlendirici", sec(["Ay Balığı yakaladın mı?", "Göl kenarı en sevdiğim yer"])],
  () => ["Takla atmadan patrona girmeyin, yere kırmızı çıkınca kaçın"],
  () => ["Oyunu kapatınca da deneyim geliyor, sabah iyi birikmiş"],
  () => [sec(["Herkese merhaba", "Selam millet", "İyi oyunlar herkese"]), sec(["Selam", "Hoş geldin", "Merhaba"])],
  () => ["Defterde Kül Kurdu'nu tamamladım, küçük küçük güç birikiyor"],
  () => ["Efsun Taşı en çok nereden düşüyor?", "Gök taşı ve Dünya Patronu. Köy baskını da veriyor"],
  () => ["Şaman mı büyücü mü daha rahat?", "Şaman kendini iyileştiriyor, tek başına oynayana iyi gelir", "Büyücü daha hızlı temizliyor ama kırılgan"],
  () => ["Güveç yemeden sınamaya girmem"],
  () => ["Arenada üç maçtır yenilmiyorum", sec(["Sıradaki rakibin benim o zaman", "Helal, hangi ligdesin?", "Dördüncüde görüşürüz"])],
  () => ["Boran beni üç kez aşağı attı, inadım inat", sec(["Alev solurken yanından geç", "Kuzgunlar gelince önce onları temizle", "Dördüncüde olur"])],
  () => ["Aybike'nin sandığını bulan var mı?", "Halka yolun kıyısında, Kurt Tepesi tarafında"],
  () => ["Gece olunca yarık daha çok açılıyor sanki", "Evet, ben de hep gece avlanıyorum"],
  () => ["Yağmurda balık tutun, Ay Balığı yağıyor resmen"],
  () => ["Kartalla surların üstünden geçtim, manzara müthiş", sec(["Ben hâlâ kurda biniyorum", "Tüyünü nereden düşürdün?", "Gördüm seni yukarıda!"])],
  () => ["Ejder Pulu düşmedi hâlâ, Göksel Harabeler'deyim", sec(["Üç yüz avda kesin veriyor, sabret", "Aybars'ı dene, şansı yüksek"])],
  () => ["Anka mı ejder mi?", "Ejder daha hızlı ama ankanın kuyruğu bir başka"],
  () => ["Göksel Harabeler'e çıkan var mı? Aybars çok sert vuruyor", sec(["Takla atmadan olmuyor", "+9 zırhla ancak dayandım", "Manzarası için bile gidilir"])],
  () => ["Toynak Han'ı ilk denemede yıktım", "Bozkır'ın en sevdiğim yanı başak tarlaları"],
  () => ["Kızgan'dan Ejder Kıran düştü!", sec(["Vay be", "Satılık mı?", "Hayırlı olsun"])],
  () => ["Çöldeki vahanın yanında mola verdim, ne güzel yer"],
  () => ["Yarık açıldı, Cam Savaşı çıktı. Zor ama hızlı bitti"],
  () => [`${sec(["Kor Taşı", "Rüzgâr Taşı", "Ay Taşı"])} elimizden gidiyor, yardım!`, "Yoldayım"],
  () => ["Pahalıya koyduğum yüzük gece satılmış"],
  () => ["Kurt yavrusu mu tilki mi?", "Altın için tilki, vuruş için kurt"],
  () => ["Kor Kulesi'nde kaçıncı kattasınız?", sec(["Yedideyim", "Azgar'da takıldım", "Dörtte dönüyorum"])],
];
const zamanli = () => {
  const d = patronZaman(), b = baskinZaman(), l = [];
  if (d.acik) l.push(() => [`${d.kim[1]} meydanda, herkes gelsin!`, sec(["Geliyorum", "Güveçleri hazırlayın", "Bu sefer yıkıyoruz"])]);
  else if (d.kalan < 240) l.push(() => [`Dev ${sureYaz(d.kalan)} sonra iniyor, hazırlanın`]);
  if (b.acik) l.push(() => ["Köy baskını başladı, savunmaya!"]);
  return l;
};
const norm = (s) => s.toLocaleLowerCase("tr").replace(/[^\p{L}\p{N}+ ?]/gu, " ");
/* Oyuncunun yazdığına cevap. İlk eşleşen konu kazanır. */
const CEVAP = [
  [/yapay|robot|bot (mu|mı|mus)|botsun|gerçek (mi|kişi|oyuncu|insan)|insan mı/, () => ["Ben yapay zekâyım. Buradaki öteki oyuncular da öyle, tek gerçek oyuncu sensin", "Doğru, bizi oyun yönetiyor. Ama sohbeti seviyoruz"]],
  [/\b(slm|selam|merhaba|sa|hey|mrb|günaydın|iyi akşamlar)\b/, (b) => [`Selam ${b}!`, sec(["Hoş geldin", "Merhaba, iyi oyunlar", "Aleyküm selam"])]],
  [/nasılsın|naber|ne haber|napıyorsun|nasıl gidiyor/, () => [sec(["İyiyim, defteri dolduruyorum. Sen?", "Avdan döndüm şimdi, sen nasılsın?", "Örsle kavga ediyorum yine"])]],
  [/uçan|binek|kartal|kuzgun|anka|ejderha|tüy|pul\b/, () => ["Kuzgun Bozkır'dan, kartal Bataklık'tan, anka Çöl'den, ejderha Göksel Harabeler'den düşüyor", "Menüde Binekler'e bak, günde bir deneme uçuşu bedava"]],
  [/arena|lig\b|puan/, () => ["Arena Menü'de. Üç rakip çıkıyor, güçlüsünü yenersen puanı bol", "Haftalık lig sandığını açmayı unutma"]],
  [/boran|gök av|fırtına/, () => ["Boran alev solurken karşısında durma, takla düğmesi havada da çalışıyor", "Bineğin yoksa bile gidebilirsin, kartal ödünç veriyorlar"]],
  [/unvan|başarım/, () => ["Menü'de Başarımlar'a bak, ödülünü alınca unvanı da açılıyor"]],
  [/hikaye|hikâye|sancağın|yitik|dördüncü/, () => ["Bozkır kampındaki Aybike ile konuş, dördüncü sancağın hikâyesi orada başlıyor"]],
  [/gece|gündüz|hava|yağmur/, () => ["Geceleri yarıklar daha sık açılıyor, yağmurda da balıklar iştahlı oluyor", "Saati Menü'nün altında görürsün"]],
  [/tilki/, () => ["Tilki Tılsımı domuz ve goblinlerden düşüyor. Bana altmışıncı avda çıktı", "Altın kasacaksan ilk onu düşür"]],
  [/baykuş/, () => ["Baykuş Tılsımı örümcek ve iskeletlerden düşüyor", "Seviye atlarken baykuş şart"]],
  [/kurt yavru|kurt tılsım/, () => ["Kurtlardan düşüyor, Bozkır'daki Sarı Kurtlar iyi yer"]],
  [/ejder yavru|ejder tılsım/, () => ["Golemlerden düşüyor ama asıl şans ejderlerde: Vorath, Kızgan, Aybars"]],
  [/yumurta|yoldaş|\bpet|tılsım/, () => ["Yoldaşlar tılsım olarak düşüyor: domuz ve goblinden tilki, kurttan kurt yavrusu, örümcek ve iskeletten baykuş, golemden ejder", "Yumurta da Dünya Patronu'ndan, yarıklardan, bazen balıktan çıkıyor"]],
  [/patron|boss|dev\b|dünya patron/, () => [patronZaman().acik ? `${patronZaman().kim[1]} şu an meydanda, Buyruklar'dan katıl` : `${patronZaman().kim[1]} ${sureYaz(patronZaman().kalan)} sonra iner. 8. seviye gerekiyor`]],
  [/baskın/, () => [baskinZaman().acik ? "Baskın sürüyor, Buyruklar'dan savunmaya katıl" : `Sıradaki baskın ${sureYaz(baskinZaman().kalan)} sonra`]],
  [/balık|olta|göl/, () => ["Menüden Balık'ı aç, \"Göle git\" seni götürür. Şamandıra batınca dokun, ibreyi ortada durdur"]],
  [/efsun/, () => ["Efsun Taşı gök taşından, yarıktan ve Dünya Patronu'ndan düşer. Çantada eşyaya dokunup Efsun'u aç"]],
  [/örs|\+ ?1?\d|basma|güçlendir|upgrade/, () => ["+9'a kadar hep tutuyor, demircide yap. Sonrası Kadim Örs, orada düşebilir"]],
  [/yarık|portal|geçit/, () => ["5. seviyeden sonra avlanırken aniden açılıyor. Üstte mor düğme çıkınca 60 saniyen var"]],
  [/altın|para|zengin|fakir/, () => ["Fazla eşyanı kendi tezgâhına koy, tüccardan çok kazandırıyor. Kor Tilkisi de altını artırır"]],
  [/harita|diyar|nereye git|nerede kas|nerede avlan|nereden kas|nerede level/, () => ["Harita'dan seviyene uygun diyarı seç, tehlike işareti sana göre renkleniyor", "Rehber'de de seviyene göre av yerleri var"]],
  [/seviye|level|lvl|kasmak|deneyim/, () => ["Günün buyrukları ve görevler en hızlısı. Baykuş alırsan deneyim de artıyor"]],
  [/lonca|guild/, () => ["7. seviyede Savaş penceresinden lonca kurabilirsin"]],
  [/takla|kaç(ma|ın)/, () => ["Mavi oklu düğme. O sırada hasar almıyorsun, 3 saniyede bir kullanılıyor"]],
  [/sıralama|kaçıncı|birinci|güçlü/, () => ["Menüden Sıralama'ya bak, güç, seviye ve av ayrı ayrı var"]],
  [/teşekkür|sağ ?ol|eyvallah|tşk/, () => [sec(["Rica ederim", "Ne demek", "Her zaman"])]],
  [/güle güle|görüşürüz|bay bay|iyi geceler|çıkıyorum/, (b) => [`Görüşürüz ${b}`, "Kahramanın dinlensin, dönünce ödülünü alırsın"]],
  [/tebrik|helal|bravo/, () => ["Sağ ol!"]],
  [/\bgel(ir|sene|in)?\b|grup|parti|yardım/, () => [sec(["Birazdan yanındayım, önce iksir alayım", "Şimdilik uzaktayım ama yarığa girersen bağır", "Meydanda buluşalım"])]],
];
const GENEL = ["Haklısın", "Aynen öyle", "Olabilir, bir dene bakalım", "Ben de öyle düşünüyorum", "Hahaha", "İlginç, hiç aklıma gelmemişti", "Bunu loncada da konuşuyorduk"];
const S = { sira: [], sonra: 0, son: [], susma: 0 };
const kisi = (yok = []) => {
  const l = kadro(oyun().Data).filter((o) => !yok.includes(o.ad) && !S.son.includes(o.ad));
  const o = sec(l);
  S.son.push(o.ad);
  if (S.son.length > 8) S.son.shift();
  return o.ad;
};
const planla = (satirlar, ilk, kim) => {
  let t = U.Time.unscaledTime + ilk;
  let once = kim;
  for (const m of satirlar) {
    const ad = once ?? kisi();
    once = null;
    S.sira.push({ t, ad, m });
    t += 2.5 + Math.random() * 3.5 + m.length * 0.03;
  }
  S.sira.sort((a, b) => a.t - b.t);
};
const soyle = (s, ad, m) => s.Chat.Enqueue(Object.assign(new E.ChatLine(), { Id: 0, From: ad, Text: m }));
/** Oyuncunun yazdığı satıra yapay zekâların tepkisi. */
const karsilik = (s, m) => {
  const q = norm(m), ben = s.Self.Name;
  const adi = kadro(s.Data).find((o) => q.includes(norm(o.ad)));
  const c = CEVAP.find(([r]) => r.test(q));
  let l = c ? c[1](ben) : /\?/.test(m) ? [sec(["Bunu bilmiyorum ama Rehber'de yazıyor olabilir, Menü'den aç", "Emin değilim, Rehber'e bir bak istersen"])] : [sec(GENEL)];
  if (l.length > 1 && !/yapay|gerçek|bot/.test(q) && Math.random() < 0.4) l = [l[0]];
  S.sira = S.sira.filter((x) => x.t < U.Time.unscaledTime + 1);
  planla(l, 1.4 + Math.random() * 1.8, adi?.ad ?? S.konusan);
  S.sonra = U.Time.unscaledTime + 40;
};
yontem(E.LocalSession, "SendChat", function (eski, m) {
  m = String(m).trim().slice(0, 160);
  if (!m) return;
  if (this.Host) eski(m);
  else soyle(this, this.Self.Name, m);
  if (!this.Online) karsilik(this, m);
});
yontem(E.Panels, "AddChat", function (eski, n) {
  if (n.From !== this.s?.Self.Name) S.konusan = null;
  eski(n);
});
yontem(E.Hud, "Refresh", function (eski, s, ...a) {
  eski(s, ...a);
  const b = this.root.Q("btn-chat");
  if (b?.ClassListContains("hidden")) Show_(b);
  if (s.constructor !== E.LocalSession) return;
  const n = U.Time.unscaledTime;
  if (!S.sonra) S.sonra = n + 9;
  while (S.sira.length && S.sira[0].t <= n) {
    const x = S.sira.shift();
    soyle(s, x.ad, x.m);
    S.konusan = x.ad;
  }
  if (n < S.sonra) return;
  S.sonra = n + 28 + Math.random() * 34;
  if (E.GameSettings.$sessiz || s.Online || S.sira.length) return;
  const l = zamanli();
  const kac = 6;
  let k;
  for (let i = 0; i < kac; i++) {
    k = l.length && Math.random() < 0.45 ? sec(l) : sec(KONU);
    if (!S.gecmis?.includes(k)) break;
  }
  (S.gecmis ??= []).push(k);
  if (S.gecmis.length > 9) S.gecmis.shift();
  planla(sirala(k()), 0.1);
});
const Show_ = (b) => E.UiRoot.Show(b, true);
yontem(E.Hud, "Begin", function (eski, s) {
  S.sira = [];
  S.sonra = U.Time.unscaledTime + 9;
  eski(s);
});
/* Önemli anlarında tepki verirler */
yontem(E.WorldRenderer, "Handle", function (eski, o) {
  eski(o);
  const s = this.session, ben = s.Latest.SelfId;
  if (s.constructor !== E.LocalSession || s.Online || E.GameSettings.$sessiz) return;
  if (o.T === "lvl" && o.Dst === ben) planla([sec([`Tebrikler ${s.Self.Name}!`, `${s.Self.Name} ${s.Self.Level} oldu, helal`, "Hızlı gidiyorsun"])], 2.5);
  else if (o.T === "die" && o.Dst === ben && Math.random() < 0.6) planla([sec(["Geçmiş olsun", "Takla atmayı unutma", "Bir dahakine alırsın onu"])], 2.5);
  else if (o.T === "yum") planla([sec(["Ooo yeni yoldaş, hayırlı olsun", "Ben de istiyorum ondan"])], 3);
  else if (o.T === "ors" && o.Flag && o.N >= 10) planla([`+${o.N} mı? Eline sağlık ${s.Self.Name}`], 2.5);
});
/* Sohbet penceresi */
yontem(E.Panels, "Chat", function (eski) {
  eski();
  this.title.text = "Sohbet";
  this.note.text = this.s.Online ? this.note.text : "yapay zekâ oyuncular";
  if (!this.s.Online) {
    const b = Btn(E.GameSettings.$sessiz ? "Sohbeti aç" : "Sessize al", "btn small", () => {
      E.GameSettings.$sessiz = !E.GameSettings.$sessiz;
      S.sira = [];
      this.Rebuild();
    });
    b.el.classList.add("sohbet-sus");
    this.body.el.prepend(b.el);
  }
  for (const x of this.body.el.querySelectorAll(".chat-row .btn")) x.remove();
});
