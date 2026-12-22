// Yalnızca GitHub Pages sürümünde: çevrimdışı çalışma ve ana ekrana ekleme.
import { yontem, Text } from "./yenilikler.js";
const { E } = window.eldoria;
E.GameSettings.OnlineAllowed = false; // çevrim içi mod ayrı bir sunucu ister

const uygulama = matchMedia("(display-mode: standalone), (display-mode: fullscreen)").matches || navigator.standalone === true;
const iphone = /iPhone|iPad|iPod/.test(navigator.userAgent) || (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
yontem(E.FrontScreens, "Start", function (eski) {
  eski();
  if (!uygulama) this.body.Add(Text(iphone ? "Tam ekran oynamak için: Paylaş, sonra Ana Ekrana Ekle." : "Tam ekran oynamak için tarayıcı menüsünden ana ekrana ekle.", "text muted"));
});
/* Ana ekrandaki iPhone uygulaması: gerçek boy html'in ölçüsüdür, innerHeight kısa kalabiliyor */
const kok = document.documentElement;
if (kok.classList.contains("ios-uygulama")) {
  const olc = () => {
    if (globalThis.$ekran) return; // klavye açık
    const h = Math.round(kok.getBoundingClientRect().height);
    globalThis.$boy = h > innerHeight && h - innerHeight < 90 ? h : null;
  };
  olc();
  for (const [o, ad] of [[window, "resize"], [window, "orientationchange"], [window, "pageshow"], [document, "visibilitychange"]]) o.addEventListener(ad, () => (olc(), setTimeout(olc, 350)));
  for (const t of [200, 800, 2000]) setTimeout(() => (olc(), window.dispatchEvent(new Event("resize"))), t);
}
if ("serviceWorker" in navigator && location.protocol === "https:") navigator.serviceWorker.register("sw.js").catch(() => {});
navigator.storage?.persist?.().catch(() => {});
