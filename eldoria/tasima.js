// ELDORIA 0.5.0: kaydı başka yere taşıma. Ayarlar'da kayıt kodu kopyalanır, giriş ekranında yapıştırılır.
// Kod, kaydın kendisidir (UTF-8 JSON -> base64url); sunucuya hiçbir şey gitmez.
import { yontem, Box, Text, Btn } from "./yenilikler.js";
const { U, E } = window.eldoria;
const ON = "ELDORIA-";

const kodla = (json) => {
  let s = "";
  for (const b of new TextEncoder().encode(json)) s += String.fromCharCode(b);
  return ON + btoa(s).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
};
const coz = (kod) => {
  const t = kod.replace(/\s+/g, "");
  const i = t.indexOf(ON);
  if (i < 0) throw new Error("kod değil");
  const s = atob(t.slice(i + ON.length).replaceAll("-", "+").replaceAll("_", "/"));
  return new TextDecoder("utf-8", { fatal: true }).decode(Uint8Array.from(s, (c) => c.charCodeAt(0)));
};

/** Dokunuşun içinde çağrılmalı. Panoya yazılamazsa false döner. */
async function kopyala(metin) {
  try {
    await navigator.clipboard.writeText(metin);
    return true;
  } catch {}
  const k = Object.assign(document.createElement("textarea"), { value: metin, readOnly: true });
  k.style.cssText = "position:fixed;left:0;top:0;opacity:0;-webkit-user-select:text;user-select:text";
  document.body.append(k);
  k.select();
  k.setSelectionRange(0, metin.length);
  let oldu = false;
  try {
    oldu = document.execCommand("copy");
  } catch {}
  k.remove();
  return oldu;
}

yontem(E.Panels, "Settings", function (eski) {
  eski();
  const o = E.GameRoot.Instance;
  if (!o.Session) return;
  this.body.Add(Text("Kaydı taşı", "section"));
  this.body.Add(Text("Kodu kopyala, oyunu başka yerde açınca giriş ekranındaki \"Kayıt kodum var\" düğmesiyle yapıştır. Yedek olarak da saklayabilirsin.", "text muted"));
  this.body.Add(
    Btn("Kayıt kodunu kopyala", "btn primary", async () => {
      o.SaveOffline();
      const kod = kodla(U.File.ReadAllText(o.SavePath));
      const oldu = await kopyala(kod);
      o.Hud.Toast(oldu ? "Kayıt kodu kopyalandı" : "Kopyalanamadı, kodu aşağıdan seç", oldu);
      if (oldu || this.kind !== "settings") return;
      const k = Object.assign(document.createElement("textarea"), { value: kod, readOnly: true, className: "kayit-kodu", rows: 5 });
      k.addEventListener("focus", () => k.select());
      this.body.el.querySelector(".kayit-kodu")?.remove();
      this.body.el.append(k);
      k.scrollIntoView({ block: "center" });
    }),
  );
});

yontem(E.FrontScreens, "Start", function (eski) {
  eski();
  const b = Btn("Kayıt kodum var", "btn", () => this.Page("kod"));
  this.body.el.insertBefore(b.el, this.body.el.querySelector(".Label") ?? null);
});
yontem(E.FrontScreens, "Build", function (eski) {
  eski();
  if (this.page !== "kod") return;
  this.logo.EnableInClassList("compact", true);
  let emin = false;
  this.body.Add(Text("Kayıt kodunu yapıştır", "section first"));
  const giris = E.FrontScreens.Input("ELDORIA-…", "", false, 200000, () => {});
  this.body.Add(giris);
  this.body.Add(Text("Kod, oyunun Ayarlar penceresindeki \"Kayıt kodunu kopyala\" düğmesinden gelir.", "text muted"));
  const yukle = Btn("Kaydı yükle", "btn primary", () => {
    let json, c;
    try {
      json = coz(giris.value);
      c = E.Character.FromJson(this.data, E.Json.Parse(json));
    } catch {}
    if (!c) return void (this.error.text = "Bu kod okunamadı. Baştan sona kopyaladığından emin ol.");
    if (this.HasSave && !emin) {
      emin = true;
      yukle.text = `Buradaki kaydın yerine ${c.Name}, seviye ${c.Level} gelsin mi? Evet`;
      yukle.AddToClassList("danger");
      return;
    }
    const yol = E.GameRoot.Instance.SavePath;
    if (this.HasSave) U.File.WriteAllText(yol + ".yedek", U.File.ReadAllText(yol));
    U.File.WriteAllText(yol, json);
    this.HasSave = true;
    this.Page("start");
    this.error.text = `${c.Name}, seviye ${c.Level} yüklendi.`;
  });
  this.body.Add(yukle);
  this.body.Add(Btn("Geri", "btn", () => this.Page("start")));
});
