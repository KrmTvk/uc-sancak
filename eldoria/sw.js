// Damgalı dosyalar (?v=...) ve yazı tipleri önbellekten, geri kalanı önce ağdan gelir.
// Ağ yoksa son açılan sürüm çalışmaya devam eder.
const AD = "eldoria-1";
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (o) => o.waitUntil(self.clients.claim()));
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
        const y = await (o.request.mode === "navigate" || kalici ? fetch(o.request) : fetch(o.request, { cache: "no-cache" }));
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
