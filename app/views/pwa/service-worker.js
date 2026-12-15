// MonBudget — service worker (EF13 / PWA)
// Pages : réseau d'abord, cache en secours. Fichiers CSS/JS/icônes : cache d'abord.
const VERSION = "v1";
const PAGES = "monbudget-pages-" + VERSION;
const STATIC = "monbudget-static-" + VERSION;
const PRECACHE = ["/offline.html", "/icon-192.png", "/icon-512.png"];

self.addEventListener("install", (event) => {
  event.waitUntil(caches.open(STATIC).then((c) => c.addAll(PRECACHE)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== PAGES && k !== STATIC).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

function cacheable(response) {
  return response && response.ok && !response.redirected && response.type === "basic";
}

// Pré-chargement des écrans principaux une fois connecté (demandé par application.js)
self.addEventListener("message", (event) => {
  if (!event.data || event.data.type !== "warm") return;
  event.waitUntil(caches.open(PAGES).then((cache) =>
    Promise.all(event.data.urls.map((url) =>
      fetch(url, { credentials: "same-origin" })
        .then((res) => { if (cacheable(res)) return cache.put(url, res); })
        .catch(() => {})
    ))
  ));
});

self.addEventListener("fetch", (event) => {
  const req = event.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;
  if (url.pathname.startsWith("/export") || url.pathname.startsWith("/admin")) return;

  // Fichiers statiques versionnés
  if (url.pathname.startsWith("/assets/") || /\.(png|svg|ico)$/.test(url.pathname)) {
    event.respondWith(
      caches.match(req).then((hit) => hit || fetch(req).then((res) => {
        if (cacheable(res)) { const copy = res.clone(); caches.open(STATIC).then((c) => c.put(req, copy)); }
        return res;
      }))
    );
    return;
  }

  // Navigation (pages HTML)
  if (req.mode === "navigate") {
    event.respondWith(
      fetch(req).then((res) => {
        if (cacheable(res)) { const copy = res.clone(); caches.open(PAGES).then((c) => c.put(url.pathname, copy)); }
        return res;
      }).catch(() =>
        caches.open(PAGES)
          .then((c) => c.match(url.pathname))
          .then((hit) => hit || caches.match("/offline.html"))
      )
    );
  }
});
