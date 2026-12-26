// Loothattan: große Dateien nur einmal laden, neue Versionen trotzdem sofort zeigen.
// Dateien mit ?v=… ändern sich nie und kommen aus dem Speicher; die Seite selbst wird immer frisch geholt.
const LAGER='loothattan-1', HIER=new URL('./',self.location).pathname;
self.addEventListener('install',()=>self.skipWaiting());
self.addEventListener('activate',e=>e.waitUntil(self.clients.claim()));
self.addEventListener('fetch',e=>{
  const u=new URL(e.request.url);
  if(e.request.method!=='GET'||u.origin!==location.origin||!u.pathname.startsWith(HIER)) return;
  const name=u.pathname.slice(HIER.length);
  if(name.includes('/')) return;            // Unterordner sind andere Spiele
  if(u.searchParams.has('v')) e.respondWith(fest(e,u));
  else if(e.request.mode==='navigate'||/\.(js|json|png|html)$/.test(name)) e.respondWith(frisch(e,u));
});
async function fest(e,u){
  let l; try{l=await caches.open(LAGER);const da=await l.match(u.href);if(da) return da}catch(_){}
  const r=await fetch(e.request);
  if(l&&r.ok&&r.status===200) e.waitUntil(ablegen(l,u,r.clone()).catch(()=>{}));
  return r;
}
async function ablegen(l,u,r){
  await l.put(u.href,r);
  for(const k of await l.keys()){const x=new URL(k.url);if(x.pathname===u.pathname&&x.search!==u.search&&x.searchParams.has('v')) await l.delete(k)}
}
async function frisch(e,u){
  const key=u.origin+u.pathname;
  try{
    const r=await fetch(e.request.mode==='navigate'?new Request(u.href,{cache:'no-cache',credentials:'same-origin'}):e.request);
    if(r.ok){const k=r.clone();e.waitUntil(caches.open(LAGER).then(l=>l.put(key,k)).catch(()=>{}))}
    return r;
  }catch(f){const da=await caches.match(key);if(da) return da;throw f}
}
