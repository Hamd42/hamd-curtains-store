const CACHE="hamd-curtains-shell-v5",BASE="/hamd-curtains-store/";
self.addEventListener("install",event=>event.waitUntil(caches.open(CACHE).then(cache=>cache.addAll([
  BASE,
  BASE+"admin.html",
  BASE+"manifest.webmanifest",
  BASE+"admin-manifest.webmanifest",
  BASE+"app-icon.svg",
  BASE+"app-icon-192.svg",
  BASE+"app-icon-512.svg"
])).then(()=>self.skipWaiting())));
self.addEventListener("activate",event=>event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(key=>key!==CACHE).map(key=>caches.delete(key)))).then(()=>self.clients.claim())));
self.addEventListener("fetch",event=>{
  const request=event.request;
  if(request.method!=="GET"||new URL(request.url).origin!==location.origin)return;
  const url=new URL(request.url);
  if(url.pathname.includes("/rest/")||url.pathname.includes("/auth/")||url.pathname.includes("/functions/"))return;
  if(request.mode==="navigate"){
    event.respondWith(fetch(request).catch(()=>caches.match(request).then(response=>response||caches.match(BASE+"admin.html")||caches.match(BASE))));
    return;
  }
  event.respondWith(caches.match(request).then(response=>response||fetch(request).then(networkResponse=>{
    if(networkResponse.ok)caches.open(CACHE).then(cache=>cache.put(request,networkResponse.clone()));
    return networkResponse;
  })));
});