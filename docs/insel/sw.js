// Das Spiel ist nach /dollopelago/ umgezogen: alten Zwischenspeicher räumen und sich selbst abmelden
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil((async () => {
  for (const k of await caches.keys()) if (k.startsWith('rohbau-insel-')) await caches.delete(k);
  await self.registration.unregister();
})()));
