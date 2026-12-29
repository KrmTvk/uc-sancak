// Damgalı dosyalar (?v=...) ve yazı tipleri önbellekten, geri kalanı önce ağdan gelir.
// Ağ yoksa son açılan sürüm çalışmaya devam eder.
const AD = "eldoria-1";
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (o) => o.waitUntil(self.clients.claim()));
/* Sayfa "hepsini sakla" deyince eksikleri sırayla tamamlar */
self.addEventListener("message", (o) => {
  if (o.data?.t !== "indir") return;
  o.waitUntil(
    (async () => {
      const on = await caches.open(AD);
      let eksik = 0;
      for (const a of o.data.l) {
        try {
          if (await on.match(a)) continue;
          const y = await fetch(a);
          if (y.ok && y.status === 200) await on.put(a, y);
          else eksik++;
        } catch {
          eksik++;
        }
      }
      if (eksik) return;
      // eski sürümden kalan, artık hiç istenmeyen dosyalar yer tutmasın
      const l = new Set(o.data.l);
      for (const k of await on.keys()) if ((k.url.includes("/assets/") || /\.(js|css)$/.test(k.url)) && !l.has(k.url)) await on.delete(k);
      o.source?.postMessage({ t: "tamam" });
    })(),
  );
});
self.addEventListener("fetch", (o) => {
  const u = new URL(o.request.url);
  if (o.request.method !== "GET" || u.origin !== location.origin) return;
  const kalici = u.searchParams.has("v") || u.pathname.includes("/fonts/");
  o.respondWith(
    (async () => {
      const on = await caches.open(AD);
      const eski = await on.match(o.request);
      if (kalici && eski) return eski;
      try {
        const ag = o.request.mode === "navigate" || kalici ? fetch(o.request) : fetch(o.request, { cache: "no-cache" });
        /* Zayıf bağlantı: sayfa 4 saniyede gelmezse eldeki sürüm açılır, yenisi arkada inip bir dahaki açılışa kalır */
        const y = eski && !kalici ? await Promise.race([ag, new Promise((ok) => setTimeout(ok, 4000))]) : await ag;
        if (!y) {
          o.waitUntil(ag.then((z) => (z.ok && z.status === 200 ? on.put(o.request, z) : 0)).catch(() => {}));
          return eski;
        }
        if (y.ok && y.status === 200) {
          const kopya = y.clone();
          o.waitUntil(
            (async () => {
              // aynı dosyanın eski damgalı kopyalarını at
              if (u.searchParams.has("v")) for (const k of await on.keys()) if (new URL(k.url).pathname === u.pathname && k.url !== o.request.url) await on.delete(k);
              await on.put(o.request, kopya);
            })().catch(() => {}),
          );
        }
        return y;
      } catch (h) {
        if (eski) return eski;
        throw h;
      }
    })(),
  );
});
