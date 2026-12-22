// ELDORIA 0.9.0: altı sınıfın hepsi kadın ya da erkek olabilir. Seçim karakterin kaydında durur (Ek.c: 1 kadın).
import { yontem, sar, Box, Text, Btn, KOMUT, oyun } from "./yenilikler.js";
const { E, R, assets } = window.eldoria;
export const kadinVar = (m) => !!assets.models[m + "_k"];
const dokuYukle = (m) => ["_r", "_o"].forEach((x) => assets.urls["Insan/" + m + "_k" + x] && R.texture("Insan/" + m + "_k" + x, { flip: false, srgb: x === "_r" }));
export const modelAdi = (sinif, kadin) => (kadin && kadinVar(sinif.Model) ? (dokuYukle(sinif.Model), sinif.Model + "_k") : sinif.Model);

/* ---------- Kayıt ---------- */
sar(E.Character, "FromJson", (eski, veri, j) => {
  const c = eski(veri, j);
  const ham = j.$get$String("ek");
  if (c && !ham.IsNull && ham.$get$String("c").Int(0) === 1) c.Ek.c = 1;
  return c;
});
sar(E.Character, "Create", (eski, ...a) => {
  const c = eski(...a);
  if (c && oyun()?.Front?.$kadin) c.Ek.c = 1;
  return c;
});

/* ---------- Kim kadın? Anlık görüntüde seviyenin en üst biti taşır ---------- */
yontem(E.World, "BuildSnapshot", function (eski, p) {
  const s = eski(p);
  for (const e of s.Entities.a) if (e.Kind === 0 && e.Level < 128 && this.FindPlayer(e.Id)?.C.Ek.c) e.Level |= 128;
  return s;
});
yontem(E.GameSession, "Receive", function (eski, s) {
  const k = (this.$kadinlar ??= new Set());
  for (const e of s.Entities.a)
    if (e.Kind === 0) {
      if (e.Level >= 128) {
        e.Level -= 128;
        k.add(e.Id);
      } else k.delete(e.Id);
    }
  eski(s);
});
E.GameSession.prototype.$model = function (l) {
  const c = this.Data.Classes.a[l.Def];
  return modelAdi(c, this.$kadinlar?.has(l.Id));
};
KOMUT.cns = function (p) {
  p.C.Ek.c = p.C.Ek.c ? 0 : 1;
  p.Touch();
};
/* ---------- Seçim ---------- */
E.FrontScreens.prototype.$onizleme = function () {
  return modelAdi(this.data.Class(this.PreviewClass), this.$kadin);
};
yontem(E.FrontScreens, "Create", function (eski, t) {
  for (const c of this.data.Classes.a) dokuYukle(c.Model);
  eski(t);
  const kutu = document.createElement("div");
  kutu.className = "cins";
  for (const [k, ad, im] of [[false, "Erkek", "♂"], [true, "Kadın", "♀"]]) {
    const b = Btn("", "cins-dugme" + (!!this.$kadin === k ? " on" : ""), () => {
      if (!!this.$kadin === k) return;
      this.$kadin = k;
      const o = oyun();
      if (o) o.previewKey = "";
      this.Build();
      this.Clicked?.();
    });
    b.el.append(Object.assign(document.createElement("i"), { textContent: im }), Object.assign(document.createElement("b"), { textContent: ad }));
    kutu.append(b.el);
  }
  this.body.el.querySelector(".classes").before(kutu);
});
yontem(E.Panels, "Specs", function (eski) {
  eski();
  const c = this.s.Self;
  this.body.Add(Text("Görünüş", "section"));
  this.Satir("person", c.Ek.c ? "Kadın" : "Erkek", "İstediğin zaman ücretsiz değiştir", Btn(c.Ek.c ? "Erkek yap" : "Kadın yap", "btn small", () => this.s.Request("cns", 0, 1, "")));
});
