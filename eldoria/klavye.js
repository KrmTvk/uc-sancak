// Yazı yazarken ekranı sabit tutar.
// iPhone klavye açılınca innerHeight'ı yarıya indirir ve sayfayı yukarı kaydırır; oyun buna göre
// yeniden dizilirse pencere görünen alanın dışında kalır. Bu yüzden alan odaktayken ölçü dondurulur.
const { E } = window.eldoria;
const vv = window.visualViewport;
const PAY = 14;
const ALT = 46; // alanın altında hata yazısına da yer kalsın
const yazi = (o) => !!o && /^(INPUT|TEXTAREA)$/.test(o.tagName) && !o.readOnly;
const panel = () => document.getElementById("panel");

let kayma = 0;
let bekci = 0;
let bitis = 0;

/* Alan hâlâ klavyenin altında ya da ekranın üstünde kalıyorsa arayüzü gerektiği kadar kaydır. */
function yerlestir() {
  const o = document.activeElement;
  if (!globalThis.$ekran || !yazi(o)) return;
  const r = o.getBoundingClientRect();
  const ust = (vv?.offsetTop ?? 0) + PAY;
  const alt = (vv?.offsetTop ?? 0) + (vv?.height ?? innerHeight) - ALT;
  const a = r.top - kayma;
  const b = r.bottom - kayma;
  const yeni = Math.round(b > alt ? Math.max(alt - b, ust - a) : a < ust ? ust - a : 0);
  if (yeni === kayma) return;
  kayma = yeni;
  panel().style.translate = kayma ? `0 ${kayma}px` : "";
}

function birak() {
  clearInterval(bekci);
  bekci = 0;
  kayma = 0;
  globalThis.$ekran = null;
  panel().style.translate = "";
  window.scrollTo(0, 0);
  window.dispatchEvent(new Event("resize"));
}

function bak() {
  if (yazi(document.activeElement)) {
    bitis = 0;
    yerlestir();
    return;
  }
  // Klavye kapanırken ölçü bir süre küçük kalır; eski boya dönünce bırak.
  bitis ||= performance.now();
  if (innerHeight >= globalThis.$ekran.h - 110 || performance.now() - bitis > 1200) birak();
}

document.addEventListener("focusin", (o) => {
  if (!yazi(o.target)) return;
  bitis = 0;
  globalThis.$ekran ??= { w: innerWidth, h: globalThis.$boy ?? innerHeight };
  bekci ||= setInterval(bak, 150);
});
document.addEventListener("focusout", () => {
  if (bekci) bitis = performance.now();
});
/* Boş bir yere dokununca klavye kapansın; düğmeler çalışmaya devam eder. */
document.addEventListener(
  "pointerdown",
  (o) => {
    const alan = document.activeElement;
    if (yazi(alan) && !yazi(o.target) && !o.target.closest?.(".Button")) alan.blur();
  },
  true,
);
window.addEventListener(
  "resize",
  () => {
    // Yazarken telefon döndüyse yeni yönün tam boyunu al
    const e = globalThis.$ekran;
    if (e && innerWidth !== e.w) globalThis.$ekran = { w: innerWidth, h: document.getElementById("c").clientHeight };
  },
  true,
);
vv?.addEventListener("resize", yerlestir);
vv?.addEventListener("scroll", yerlestir);

E.FrontScreens.Input = ((eski) => (...a) => {
  const g = eski.apply(E.FrontScreens, a);
  g.i.enterKeyHint = "done";
  g.i.addEventListener("keydown", (t) => t.key === "Enter" && g.i.blur());
  return g;
})(E.FrontScreens.Input);
