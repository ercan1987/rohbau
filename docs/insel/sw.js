// Merkt sich das Spiel auf dem Gerät: ab dem zweiten Start ohne Download, auch offline.
// Dateien mit ?v=... ändern sich nie, neue Fassungen bekommen eine neue Nummer.
const W = new URL(self.location).searchParams.get('w') || '0', C = 'rohbau-insel-' + W;
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil((async () => {
  for (const k of await caches.keys()) if (k.startsWith('rohbau-insel-') && k !== C) await caches.delete(k);
  await self.clients.claim();
})()));
self.addEventListener('fetch', e => {
  const u = new URL(e.request.url);
  if (e.request.method !== 'GET' || u.origin !== location.origin || !u.pathname.startsWith(new URL('./', self.location).pathname)) return;
  const fest = u.pathname.endsWith('.wasm') || u.searchParams.has('v');
  e.respondWith((async () => {
    const c = await caches.open(C);
    if (fest) {
      const da = await c.match(e.request.url); if (da) return da;
      const r = await fetch(e.request);
      if (r.ok) { for (const k of await c.keys()) if (new URL(k.url).pathname === u.pathname) await c.delete(k); e.waitUntil(c.put(e.request.url, r.clone()).catch(() => 0)); }
      return r;
    }
    try { const r = await fetch(e.request); if (r.ok) e.waitUntil(c.put(u.origin + u.pathname, r.clone()).catch(() => 0)); return r; }
    catch (x) { const da = await c.match(u.origin + u.pathname) || (e.request.mode === 'navigate' && await c.match(new URL('./', self.location).href)); if (da) return da; throw x; }
  })());
});
