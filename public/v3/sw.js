const CACHE = "karanta-v3-public-2";
const fallback = "/v3/offline.html";
const files = [
  fallback,
  "/v3/icon-192.png",
  "/v3/icon-512.png",
  "/v3/media/logo.webp",
  "/v3/media/I05.webp", // Illustration publique seulement. Les pistes et URL signées ne sont jamais mises en cache.
];
self.addEventListener("install", (event) =>
  event.waitUntil(caches.open(CACHE).then((cache) => cache.addAll(files))),
);
self.addEventListener("activate", (event) =>
  event.waitUntil(
    (async () => {
      for (const key of await caches.keys())
        if (key.startsWith("karanta-v3-public-") && key !== CACHE)
          await caches.delete(key);
      await self.clients.claim();
    })(),
  ),
);
self.addEventListener("fetch", (event) => {
  const request = event.request,
    url = new URL(request.url);
  if (
    request.method !== "GET" ||
    url.origin !== self.location.origin ||
    !url.pathname.startsWith("/v3/") ||
    request.headers.has("authorization")
  )
    return;
  if (request.mode === "navigate") {
    event.respondWith(
      fetch(request).catch(
        async () =>
          (await (await caches.open(CACHE)).match(fallback)) ||
          Response.error(),
      ),
    );
  } else if (files.includes(url.pathname) && !url.search) {
    event.respondWith(
      caches
        .open(CACHE)
        .then(async (cache) => (await cache.match(request)) || fetch(request)),
    );
  }
});
