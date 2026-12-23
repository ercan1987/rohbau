"""Packt den Web-Export in eine einzige HTML-Datei, die ohne Server per Doppelklick läuft."""
import base64, gzip, os, re, sys
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),".."); B=R+"/docs/"
rd=lambda n: open(B+n,"rb").read()
h=rd("index.html").decode(); js=rd("index.js").decode().replace("</script","<\\/script")
z=lambda n: base64.b64encode(gzip.compress(rd(n),9)).decode()
files="".join(f'<script type="text/plain" data-f="{n}">{z(n)}</script>\n' for n in("index.wasm","index.pck","index.audio.worklet.js","index.audio.position.worklet.js"))
patch="""<script>
{
const load=async n=>{const el=document.querySelector('[data-f="'+n+'"]');const r=await fetch('data:application/octet-stream;base64,'+el.textContent);el.remove();return new Response(r.body.pipeThrough(new DecompressionStream('gzip'))).arrayBuffer()};
const cache={},get=n=>cache[n]??=load(n),name=u=>String(u&&u.url||u).split(/[\\\\/]/).pop().split('?')[0],real=window.fetch.bind(window);
window.fetch=async(u,o)=>{const n=name(u);if(!/^index\\.(wasm|pck)$/.test(n))return real(u,o);return new Response(await get(n),{headers:{'Content-Type':n.endsWith('wasm')?'application/wasm':'application/octet-stream'}})};
if(window.AudioWorklet){const add=AudioWorklet.prototype.addModule;AudioWorklet.prototype.addModule=async function(u,o){const n=name(u);if(!/worklet\\.js$/.test(n))return add.call(this,u,o);return add.call(this,'data:text/javascript;charset=utf-8,'+encodeURIComponent(new TextDecoder().decode(await get(n))),o)}}
}
</script>
"""
i=h.index('<script src="index.js"></script>'); h=h[:i]+files+patch+"<script>"+js+"</script>"+h[i+len('<script src="index.js"></script>'):]
open(sys.argv[1],"w").write(h); print(round(os.path.getsize(sys.argv[1])/1e6,1),"MB")
