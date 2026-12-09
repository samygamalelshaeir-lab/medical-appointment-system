// Kill switch for service workers left behind by earlier builds.
// It clears every cache, unregisters itself, and reloads open pages so a
// visitor who cached a broken build is pulled back onto the live one.
self.addEventListener('install', function () { self.skipWaiting(); });
self.addEventListener('activate', function (event) {
  event.waitUntil((async function () {
    var keys = await caches.keys();
    await Promise.all(keys.map(function (k) { return caches.delete(k); }));
    await self.registration.unregister();
    var clients = await self.clients.matchAll({ type: 'window' });
    clients.forEach(function (c) { c.navigate(c.url); });
  })());
});
self.addEventListener('fetch', function () { /* network only */ });
