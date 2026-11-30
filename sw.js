self.addEventListener("push", event => {
 let payload = {};
 try { payload = event.data ? event.data.json() : {}; } catch (_) {}
 const title = payload.title || "Incoming EL JEFE call 👑";
 const options = {
  body: payload.body || "Someone is calling you on EL JEFE.",
  icon: "./jefe-icon.svg",
  tag: payload.tag || "jefe-incoming-call",
  renotify: true,
  requireInteraction: true,
  data: { url: payload.url || "./", inviteId: payload.inviteId || null },
  vibrate: [350, 180, 350, 700]
 };
 event.waitUntil(self.registration.showNotification(title, options));
});
self.addEventListener("notificationclick", event => {
 event.notification.close();
 const target = new URL(event.notification.data?.url || "./", self.registration.scope).href;
 event.waitUntil((async () => {
  const windows = await self.clients.matchAll({ type: "window", includeUncontrolled: true });
  for (const client of windows) {
   if ("focus" in client) {
    await client.navigate(target);
    return client.focus();
   }
  }
  if (self.clients.openWindow) return self.clients.openWindow(target);
 })());
});
