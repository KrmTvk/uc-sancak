// ELDORIA 1.1.0 giriş ekranı: başkent meydanında duran kahramanlar, arkada çarşı, kale ve uçan Vorath.
import { yontem, Box, Text, Btn, Icon, V, adli } from "./yenilikler.js";
import { dunyaPuruz } from "./insan.js";
import { kur, yurut, kalabalikSil, yerlestir } from "./sehir.js";
import { modelAdi } from "./kadin.js";
const { U, E, assets } = window.eldoria;

/* ---------- Sahne ---------- */
const VITRIN = 6.1; // kahramanların meydandaki yeri (kapı yönünde)
const UCLU = [["warrior", 0, 0, 0], ["mage_k", 1, -1.12, -0.85], ["archer_k", 2, 1.12, -0.85]];
const KANAT = ["wing1L", "wing1R", "wing2L", "wing2R", "wing3L", "wing3R"];
const BACAK = ["fupL", "fupR", "bupL", "bupR"];
const yil = (n) => U.Vector3.op_Subtraction(n[1], n[0]);

const yikSahne = (o) => {
  const s = o.$sahne;
  if (!s) return;
  o.$sahne = null;
  kalabalikSil();
  for (const k of s.k) U.Object.Destroy(k.v.gameObject);
  for (const g of s.g) U.Object.Destroy(g);
  U.Object.Destroy(s.ejder.v.gameObject);
};
const kurSahne = (o) => {
  let kayit = null;
  try {
    kayit = o.Front.HasSave ? o.Saved() : null;
  } catch {}
  const f = kayit ? kayit.Faction.Index : 0;
  const s = (o.$sahne = { f, k: [], g: [], kayit });
  const siniflar = kayit ? [[modelAdi(kayit.Class, kayit.Ek.c), f, 0, 0], ...(kayit.Ek.c ? ["warrior", "mage", "archer"] : ["warrior_k", "mage_k", "archer_k"]).filter((m) => !m.startsWith(kayit.Class.Model)).slice(0, 2).map((m, i) => [m, f, i ? 1.12 : -1.12, -0.9])] : UCLU;
  for (const [m, ulke, x, z] of siniflar) {
    const v = E.Art.Spawn(m, o.transform).GetComponent(E.EntityVisual);
    v.Setup(1, ulke, U.Color.white);
    const arti = !x && kayit ? (kayit.Equip[0]?.Plus ?? 0) : 0;
    if (arti >= 7) window.eldoria.isikVer?.(v, arti >= 11 ? 3 : arti >= 9 ? 2 : 1);
    v.GetComponentInChildren(U.Renderer).$vitrin?.();
    s.k.push({ v, x, z, faz: s.k.length * 1.3 });
  }
  // Kadrajı dolduran iki tezgâh
  const [cx, cz] = yerlestir(f, 0, 0);
  for (const [m, x, z, y] of [["tezgah_meyve", -4.7, 0.2, 48], ["tezgah_silah", 4.7, 0.2, -48]]) {
    const g = assets.spawn(m, o.transform);
    const [X, Z] = yerlestir(f, x, z);
    g.transform.position = new U.Vector3(X, 0, Z);
    g.transform.rotation = U.Quaternion.Euler(0, y + f * 120, 0);
    s.g.push(g);
  }
  kur(f, null, o.transform, [6, 4]);
  const v = E.Art.Spawn("dragon", o.transform).GetComponent(E.EntityVisual);
  v.Setup(1, 3, new U.Color(0.62, 0.5, 0.5));
  const al = (ad) => {
    const k = v.gameObject.$o.getObjectByName(ad);
    return k && [k, k.quaternion.clone()];
  };
  s.ejder = { v, kanat: KANAT.map(al), bacak: BACAK.map(al) };
  s.kim = !!kayit;
  window.eldoria.girisSahne?.(s, o);
};

let islendi = 0;
yontem(E.GameRoot, "IdleCamera", function (eski, dt) {
  if (islendi < 3) {
    islendi++;
    dunyaPuruz();
  }
  const dik = U.Screen.height > U.Screen.width;
  const n = U.Time.unscaledTime;
  const olustur = this.Front.Creating;
  const f = olustur ? this.Front.PreviewFaction : (this.$sahne?.f ?? 0);
  const ev = this.Data.Zone.Home(f);
  const yer = (x, z, y) => {
    const [X, Z] = yerlestir(f, x, z);
    return new U.Vector3(X, y, Z);
  };
  const cek = (d, b, fov) => {
    this.rig.Camera.fieldOfView = fov;
    this.rig.transform.SetPositionAndRotation(d, U.Quaternion.LookRotation(U.Vector3.op_Subtraction(b, d)));
  };
  this.Preview(olustur, f, ev, dt);
  this.air.Tick(ev.Center, this.Data.Zone, this.effects, yer(0, 6, 2), dt);
  this.sound.Music(E.Art.Factions[f], dt);
  if (olustur) {
    if (this.$sahne) yikSahne(this);
    if (this.preview && !U.$dead(this.preview) && !this.preview.$vitrin) {
      this.preview.$vitrin = true;
      this.preview.GetComponentInChildren(U.Renderer).$vitrin?.();
    }
    const s = Math.sin(n * 0.4);
    if (dik) cek(yer(s * 0.35, VITRIN + 4.3, 1.5), yer(0, VITRIN, 0.42), 56);
    else cek(yer(s * 0.35, VITRIN + 5, 1.7), yer(-1.75, VITRIN, 1.3), 40);
    return;
  }
  if (this.Session) return;
  if (this.$sahne && this.$sahne.kim !== !!this.Front.HasSave) yikSahne(this);
  if (!this.$sahne) kurSahne(this);
  const S = this.$sahne;
  for (const k of S.k) {
    const p = yer(k.x, VITRIN + k.z, 0);
    p.y = this.Data.Zone.Height(p.x, p.z);
    k.v.transform.position = p;
    k.v.transform.rotation = U.Quaternion.Euler(0, ev.SpawnYaw + 180 - k.x * 9 + 5 * Math.sin(n * 0.5 + k.faz), 0);
    k.v.player?.Play("Idle", true, false, 1);
    k.v.player?.Update(dt);
  }
  yurut(dt, this.Data.Zone, null, null);
  const s = Math.sin(n * 0.22);
  if (dik) cek(yer(s * 0.5, VITRIN + 5.6, 1.32), yer(0, VITRIN, 0.86), 56);
  else cek(yer(0.9 + s * 0.4, VITRIN + 5.6, 1.3), yer(-1.35, VITRIN, 1.32), 42);

  // Vorath kalenin ardından geçer
  const { v, kanat, bacak } = S.ejder;
  const t = (n / 14) % 1;
  const x = 40 - t * 84, z = -58 - Math.sin(t * Math.PI) * 6, y = 27 + Math.sin(t * Math.PI) * 6 + Math.sin(n * 2.4) * 0.8;
  v.player?.Play("Idle", true, false, 1);
  v.player?.Update(dt);
  const p0 = yer(x, z, y), p1 = yer(x - 1, z, y);
  v.transform.position = p0;
  const d = yil([p0, p1]);
  v.transform.rotation = U.Quaternion.Euler(-6 + t * 10, (Math.atan2(d.x, d.z) * 180) / Math.PI, Math.sin(n * 1.2) * 5);
  kanat.forEach((k, i) => {
    if (!k) return;
    k[0].quaternion.copy(k[1]);
    k[0].rotateZ((i % 2 ? -1 : 1) * Math.sin(n * 4.2 - (i >> 1) * 0.75) * (i >> 1 ? 0.32 : 0.62));
  });
  for (const k of bacak)
    if (k) {
      k[0].quaternion.copy(k[1]);
      k[0].rotateX(1);
    }
  window.eldoria.girisKare?.(S, this, dt, yer);
});
/* Oluşturma ekranındaki kahraman çeşmenin önünde dursun. */
yontem(E.GameRoot, "Preview", function (eski, t, f, ev, dt) {
  const kaydir = V(ev.Center.X, ev.Center.Z);
  const c = E.Vec2.FromYaw(ev.SpawnYaw + 180);
  const sahte = Object.assign(Object.create(ev), {});
  Object.defineProperty(sahte, "Center", { value: V(kaydir.X + c.X * (VITRIN - 4), kaydir.Z + c.Z * (VITRIN - 4)) });
  eski(t, f, sahte, dt);
});
yontem(E.GameRoot, "StartSession", function (eski, s) {
  yikSahne(this);
  eski(s);
});

/* ---------- Ekran ---------- */
export const HABERLER = [
  ["loot", "Yerdeki ganimet", "Düşen eşya artık kendisi gibi yatıyor: kılıç, miğfer, iksir, altın. Adı üstünde yazıyor; destansı ve efsanevi olanın üstünden ışık yükseliyor."],
  ["shop", "Yeni pazar ve eşyalar", "Tezgâhlarda gerçek meyve, cam iksir, balık, çelik ve kumaş var. Sandık, mezar taşı, kristal, mantar, saman, lav kayası ve ejder kafatası da baştan yapıldı."],
  ["sword", "Gerçek hareketler", "Duruş, koşu ve vuruşların hepsi baştan yapıldı. Her sınıfın kendi kombosu, her yeteneğin kendi hareketi var; pelerin savruluyor, düşman darbeyle sarsılıyor. Kurtlar ve domuzlar da artık gerçekten koşup saldırıyor."],
  ["ors", "Parlayan silahlar", "+7 silah mavi, +9 altın, +11 mor ışıldıyor. Güçlü yapay zekâ oyuncuların silahı da öyle."],
  ["power_fire", "Yeni dövüş efektleri", "33 yeteneğin hepsi yeniden çizildi: gerçek alev ve patlama, buz dikenleri, şimşek, kılıç izi ve Orhun yazılı büyü çemberleri. Büyüler çevresini aydınlatıyor."],
  ["kartal", "Yeni binekler ve yoldaşlar", "Kuzgun, kartal, anka ve Sancak Ejderi tüy tüy, pul pul yeniden yapıldı; açılan kanatlarıyla gerçekten çırparak uçuyorlar. Tilki ile baykuş da yenilendi."],
  ["ay", "Geceler ve yağmur", "Gece meşaleler, fenerler ve kristaller çevresini aydınlatıyor. Yağmurda taşlar ıslanıyor, su birikintileri göğü yansıtıyor."],
  ["takla", "Gerçek takla", "Kaçış düğmesine basınca karakterin toplanıp yerde yuvarlanıyor."],
  ["izgara", "Yeni arayüz", "Yüzden fazla simge baştan çizildi. Sol üstte karakterinin yüzü, çantada kuşandıklarıyla kendisi duruyor; parmağınla çevir."],
  ["wolf", "Yeni canavarlar", "Kürklü kurtlar, dev örümcekler, yaylı iskeletler, tamgalı taş devler ve pullu Vorath. Hepsi baştan yapıldı."],
  ["class_warrior", "Yeni zırhlar ve silahlar", "Altı sınıfın kadını da erkeği de işlemeli zırh, büyük omuzluk ve süslü silah kuşandı. Askerler ve köylüler de yenilendi."],
  ["map", "Yeni görünüm", "Taş kaleler, kiremit çatılar, gerçek çimen, ağaçlar ve karlı dağlar. Yerdeki taşlar artık net."],
  ["scroll", "Yitik Sancak", "Beş diyarda yirmi görevlik yeni hikâye. Kamptaki anlatıcıyla konuşarak başla."],
  ["arena", "Arena", "Yapay zekâ oyuncularla bire bir dövüş, Bronz'dan Efsane'ye yüksel."],
  ["gokavi", "Gök Avı", "Fırtınanın içinde binek sırtında hava savaşı. Sonunda savaş ejderi Boran."],
  ["basarim", "Başarımlar ve unvanlar", "28 hedef, 19 unvan. Seçtiğin unvan adının altında görünür."],
  ["ay", "Gece, gündüz ve hava", "Güneş batar, yıldızlar çıkar; yağmur, kar ve kum fırtınası gelir."],
  ["ejder", "Uçan binekler", "Kuzgun, kartal, anka kuşu ve ejderha. Diyarlarda düşür; her gün birini ücretsiz dene."],
  ["map", "Beş yeni diyar", "Altın Bozkır'dan Göksel Harabeler'e, seviyene göre açılır. 25 yeni canavar, 5 patron."],
  ["sohbet", "Sohbet", "Yapay zekâ oyuncular aralarında konuşur, sorunca cevap verir."],
  ["kupa", "Oyuncu sıralaması", "Altmış yapay zekâ oyuncuyla güç, seviye ve avda yarış."],
  ["person", "Kadın ya da erkek", "Altı sınıfın hepsinde seç; sonradan Karakter penceresinden değişir."],
  ["pazar", "Pazar kuruldu", "Altı tezgâhtan al, kendi tezgâhını aç; sen yokken de satar."],
  ["yoldas", "Yoldaşlar avda düşer", "Tilki, baykuş, kurt ve ejder yavrusunun tılsımını düşür; yanında gezer, güç verir."],
  ["takla", "Takla", "Kırmızı işaret görünce düğmeye bas, darbeden kaç."],
  ["balik", "Balık tutma", "Göllerdeki iskelelerde olta at, tuttuğunu sat ya da pişir."],
  ["yarik", "Yarıklar ve Dünya Patronu", "Avlanırken yarık açılabilir; yarım saatte bir dev bir patron iner."],
  ["defter", "Canavar Defteri", "Yendiğin her tür kalıcı küçük güç bırakır."],
  ["kum", "Sen yokken", "Dönünce, dinlenirken kazandıklarının raporu seni bekler."],
  ["pusula", "Rehber", "Ne yapmalıyım, hangi eşya nereden düşer? Hepsi bir arada."],
];
const kutucuk = (b, ikon, yazi) => {
  b.el.className = "giris-kutu";
  b.el.replaceChildren(Icon(ikon, "giris-kutu-ikon").el, Object.assign(document.createElement("span"), { textContent: yazi }));
  return b.el;
};
yontem(E.FrontScreens, "Start", function (eski) {
  eski();
  const el = this.body.el;
  el.classList.add("giris");
  const btn = [...el.querySelectorAll(":scope > .btn")];
  const bul = (r) => btn.find((b) => r.test(b.textContent));
  const devam = bul(/^Devam/), yeni = bul(/^(Yeni oyun|Eski kayıt|Oyna)/), kod = bul(/^Kayıt kodum/), ag = bul(/^Çevrim içi/);
  const ana = devam ?? yeni;
  const yazilar = [...el.querySelectorAll(":scope > .Label.muted, :scope > .muted")];
  for (const y of yazilar) y.remove();
  ana.classList.add("giris-ana");
  if (ana === yeni) ana.textContent = "Maceraya başla";
  if (devam) {
    ana.textContent = "Devam et";
    const c = (this.$kayit ??= (() => {
      try {
        return E.GameRoot.Instance?.Saved();
      } catch {}
    })());
    if (c) {
      const k = document.createElement("div");
      k.className = "giris-kahraman " + c.Faction.Id;
      const b = document.createElement("div");
      b.append(Object.assign(document.createElement("b"), { textContent: c.Name }), Object.assign(document.createElement("span"), { textContent: `Sv ${c.Level} ${c.Class.Name} · ${c.Faction.Kingdom}` }));
      k.append(Icon("class_" + c.Class.Id, "giris-sinif").el, b);
      ana.before(k);
    }
  }
  if (yeni && yeni !== ana && this.eraseArmed) return;
  const satir = document.createElement("div");
  satir.className = "giris-satir";
  const ekle = (b, ikon, yazi) => b && satir.append(kutucuk({ el: b }, ikon, yazi));
  if (yeni !== ana) ekle(yeni, "sword", "Yeni oyun");
  ekle(kod, "scroll", "Kayıt kodu");
  ekle(ag, "map", "Çevrim içi");
  ekle(Btn("", "btn", () => this.Page("haber")).el, "chest", "Yenilikler");
  ana.after(satir);
  const alt = document.createElement("p");
  alt.className = "giris-alt";
  alt.textContent = "İndirme yok · Reklam yok · Satın alma yok";
  el.append(alt);
});
yontem(E.FrontScreens, "Build", function (eski) {
  this.body.el.classList.remove("giris");
  eski();
  this.safe.EnableInClassList("haber-mode", this.page === "haber" || this.page === "kod");
  if (this.page !== "haber") return;
  this.logo.EnableInClassList("compact", true);
  this.body.Add(Text("Bu sürümde yeni", "section first"));
  for (const [ikon, ad, yazi] of HABERLER) {
    const s = Box("haber", [Icon(ikon, "haber-ikon"), Box("haber-yazi", [Text(ad, "item-row-title"), Text(yazi, "item-row-sub")])]);
    this.body.Add(s);
  }
  this.body.Add(Btn("Geri", "btn", () => this.Page("start")));
});
sarKayit();
function sarKayit() {
  // Oyundan dönünce kart tazelensin
  yontem(E.FrontScreens, "ShowStart", function (eski, t) {
    this.$kayit = null;
    eski(t);
  });
}
