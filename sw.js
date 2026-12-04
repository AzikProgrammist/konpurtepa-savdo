// Network-only service worker: no offline app mode or cached marketplace data.
self.addEventListener('install', event => self.skipWaiting());
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));
self.addEventListener('fetch', event => {
  const url = new URL(event.request.url);
  if (url.origin !== self.location.origin) return;
  // Do not intercept/cache app routes; the marketplace requires an internet connection.
});
