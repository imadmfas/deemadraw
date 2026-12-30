// Keeps a copy of everything the app loads, so it also opens without internet.
// Online, the network always wins and updates appear at once.
const CACHE = 'dima-draw';
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', (e) => {
  const r = e.request;
  if (r.method !== 'GET' || new URL(r.url).origin !== location.origin || r.headers.has('range') || r.url.endsWith('.apk')) return;
  e.respondWith((async () => {
    const cache = await caches.open(CACHE);
    try {
      const res = await fetch(r);
      if (res.status === 200) e.waitUntil(cache.put(r, res.clone()));
      return res;
    } catch (err) {
      const hit = await cache.match(r, { ignoreSearch: true });
      if (hit) return hit;
      throw err;
    }
  })());
});
