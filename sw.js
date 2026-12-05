// Internet talab qilinadi. Bu service worker offline marketplace rejimini yoqmaydi.
self.addEventListener('install', e => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));
