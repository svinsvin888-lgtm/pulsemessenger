// Service worker: показывает push-уведомления, даже когда мессенджер закрыт
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(clients.claim()));

self.addEventListener('push', e => {
  e.waitUntil((async () => {
    let d = {};
    try { d = e.data.json(); } catch (_) {}
    const wins = await clients.matchAll({ type: 'window', includeUncontrolled: true });
    if (wins.some(w => w.visibilityState === 'visible' && w.focused)) return;
    await self.registration.showNotification(d.title || 'Pulse', {
      body: d.body || '', tag: d.tag, renotify: true,
      icon: 'icon-192.png', badge: 'icon-192.png', data: { from: d.from }
    });
  })());
});

self.addEventListener('notificationclick', e => {
  e.notification.close();
  const from = e.notification.data && e.notification.data.from;
  e.waitUntil((async () => {
    const wins = await clients.matchAll({ type: 'window', includeUncontrolled: true });
    if (wins.length) { wins[0].postMessage({ open: from }); return wins[0].focus(); }
    return clients.openWindow('./');
  })());
});
