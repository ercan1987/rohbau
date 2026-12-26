"""Zeichnet alle Blocktexturen: 256 px je Kachel, dazu Relief (Normalen). Ausgabe: assets/tex/farbe.bin und relief.bin (WebP)."""
import json, os, math, sys
import numpy as np, cv2, cairocffi as cairo
from PIL import Image
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),".."); D=json.load(open(ROOT+"/data/game.json")); S=256
rng=np.random.default_rng(11)
yy,xx=np.mgrid[0:S,0:S].astype(np.float32); U=(xx+.5)/S; V=(yy+.5)/S
def hexc(h): h=h.lstrip("#"); return np.array([int(h[i:i+2],16)/255 for i in (0,2,4)],np.float32)
def noise(sig):
    n=rng.standard_normal((S,S)); fx=np.fft.fftfreq(S)[:,None]; fy=np.fft.fftfreq(S)[None,:]
    s=(sig,sig) if np.isscalar(sig) else sig
    f=np.exp(-2*math.pi**2*((s[0]*fx)**2+(s[1]*fy)**2)); o=np.fft.ifft2(np.fft.fft2(n)*f).real
    return ((o-o.mean())/(o.std()+1e-9)).astype(np.float32)
def fbm(a=2,n=5): 
    o=0; w=1; t=0
    for i in range(n): o=o+noise(a*2**i)*w**1; t+=w; w*=1.15
    return o/np.std(o)
class T:
    def __init__(s,col,fine=.012,mid=.02,big=.03):
        m=1+fine*noise(.6)+mid*noise(4)+big*noise(28); s.c=hexc(col)[None,None]*m[...,None]; s.a=np.zeros((S,S),np.float32); s.h=np.zeros((S,S),np.float32)
    def mix(s,mask,col): col=hexc(col) if isinstance(col,str) else col; m=np.clip(mask,0,1)[...,None]; s.c=s.c*(1-m)+col*m; return s
    def mul(s,m): s.c=s.c*(m[...,None] if m.ndim==2 else m); return s
    def draw(s,fn,alpha=None,height=None):
        surf=cairo.ImageSurface(cairo.FORMAT_ARGB32,S,S); c=cairo.Context(surf); fn(c); surf.flush()
        b=np.frombuffer(bytes(surf.get_data()),np.uint8).reshape(S,S,4).astype(np.float32)/255; cov=b[...,3]; rgb=b[...,2::-1]
        s.c=s.c*(1-cov[...,None])+rgb
        if alpha is not None: s.a=s.a*(1-cov)+alpha*cov
        if height is not None: s.h=s.h*(1-cov)+height*cov
        return s
def rc(c,x,y,w,h,col,a=1,r=0):
    c.set_source_rgba(*[float(v) for v in hexc(col)],a)
    if r: c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
    else: c.rectangle(x,y,w,h)
    c.fill()
def ci(c,x,y,r,col,a=1): c.set_source_rgba(*[float(v) for v in hexc(col)],a); c.new_path(); c.arc(x,y,r,0,7); c.fill()
def ln(c,x1,y1,x2,y2,w,col,a=1): c.set_source_rgba(*[float(v) for v in hexc(col)],a); c.set_line_width(w); c.move_to(x1,y1); c.line_to(x2,y2); c.stroke()
FONT=[None]
def tx(c,t,x,y,size,col,a=1,w=None,face="Titan One"):
    c.select_font_face("DejaVu Sans",cairo.FONT_SLANT_NORMAL,cairo.FONT_WEIGHT_BOLD); c.set_font_size(size); e=c.text_extents(t)
    if w: c.set_font_size(size*min(1,w/e[2])); e=c.text_extents(t)
    c.set_source_rgba(*[float(v) for v in hexc(col)],a); c.move_to(x-e[2]/2-e[0],y-e[1]-e[3]/2); c.show_text(t)
def sm(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def cells(nx,ny,off=0.,gap=.06,aspect=1.):
    """Mauerwerk: liefert Abstand zur Fuge 0..1 (weich), Steinnummer"""
    r=np.floor(V*ny); u=U*nx+(r%2)*off; i=np.floor(u)%nx; fu=u-np.floor(u); fv=V*ny-r
    ex=np.minimum(fu,1-fu)*S/nx; ey=np.minimum(fv,1-fv)*S/ny; return np.minimum(ex,ey), (i*37+r*101).astype(int)
def tint(ids,amp,seed=1): r=np.random.default_rng(seed); t=r.standard_normal(100003).astype(np.float32); return 1+amp*t[(ids*7919+13)%100003]
X={}
def t(f): X[f.__name__[1:]]=f; return f
# ---------- Boden ----------
@t
def _fels():
    t=T("#77787f",.03,.05,.06); n=fbm(3); t.h=n*.5; t.mul(1+.09*n); r=np.abs(noise((10,18))); t.mix(sm(.12-r,0,.1)*.5,"#3a3b43"); t.h-=sm(.12-r,0,.1); return t
@t
def _grund(): t=T("#23222b",.04,.08,.05); t.h=fbm(3); return t
@t
def _erde(): t=T("#6d4c33",.06,.09,.06); n=fbm(1.5); t.h=n*.4; t.mul(1+.08*n); s=noise(2.2); t.mix(sm(s,1.7,2.1)*.7,"#a08a70"); t.h+=sm(s,1.7,2.2); return t
@t
def _gras():
    t=T("#5f8f3c",.05,.05,.07); b=noise((3.2,.55)); d=noise((2.4,.7)); t.mul(1+.13*b+.07*d); t.mix(sm(noise(30),.3,1.6)*.35,"#7fa648"); t.mix(sm(noise(22),.8,2)*.25,"#47752f"); t.h=b*.5+d*.3; return t
@t
def _gras_seite():
    t=X["erde"](); g=X["gras"](); k=30+7*np.sin(U*2*math.pi*5)+5*np.sin(U*2*math.pi*9+1)+noise((.01,2))*4; m=(yy<k).astype(np.float32); t.c=t.c*(1-m[...,None])+g.c*m[...,None]; t.mul(1-.35*sm(yy-k,0,1)*sm(k+16-yy,0,16)); t.h=t.h*(1-m)+m*(g.h+1.5); return t
@t
def _sand(): t=T("#e6d1a0",.025,.018,.02); w=np.sin((V*9+.05*noise(18))*2*math.pi); t.mul(1+.025*w+.015*noise(1.2)); t.h=w*.6+noise(1)*.12; return t
@t
def _asphalt():
    t=T("#3f4249",.05,.03,.05); g=noise(.9); t.mix(sm(g,1.5,2.2)*.45,"#7b7e85"); t.mix(sm(-g,1.5,2.2)*.4,"#24262b"); r=np.abs(noise((26,40))); t.mix(sm(.018-r,0,.012)*.5*sm(noise(40),0,1),"#1d1f24"); t.h=g*.35; return t
def strip(horiz,first):
    t=X["asphalt"](); p=V if horiz else U; m=sm(p,.70,.72)*(1-sm(p,.86,.88)) if first else sm(p,.12,.14)*(1-sm(p,.28,.30)); t.mix(m*(.93+.06*np.clip(noise(3),-1,1)),"#f0b92c"); return t
@t
def _linie_xa(): return strip(True,True)
@t
def _linie_xb(): return strip(True,False)
@t
def _linie_za(): return strip(False,True)
@t
def _linie_zb(): return strip(False,False)
def zebra(horiz): t=X["asphalt"](); p=U if horiz else V; m=sm(p,.22,.24)*(1-sm(p,.76,.78)); t.mix(m*(.93+.05*np.clip(noise(3),-1,1)),"#eceae2"); return t
@t
def _zebra_x(): return zebra(False)
@t
def _zebra_z(): return zebra(True)
@t
def _gehweg():
    t=T("#a9a8a5",.022,.02,.03); e,i=cells(4,4); t.mul(tint(i,.03)); j=sm(2.6-e,0,2); t.mix(j*.7,"#5f5f60"); t.h=-j*2+noise(1)*.1; return t
@t
def _dachkies(): t=T("#8d8a86",.02,.02,.05); g=noise(1.4); t.mul(1+.05*g); t.h=g*.8; return t
def beton(col,joints=True):
    t=T(col,.014,.018,.035); t.mix(sm(noise((30,3)),.9,2.4)*.1,"#4a4a4c"); p=noise(1.3); t.mix(sm(p,2.3,2.8)*.4,"#55565a"); t.h=-sm(p,2.3,2.8)*.8
    if joints:
        e,i=cells(2,2); t.mul(tint(i,.018)); j=sm(2.2-e,0,1.8); t.mix(j*.55,"#58595c"); t.h-=j*2
        for a in(.25,.75):
            for b in(.06,.44,.56,.94):
                d=np.hypot(U-a+.0,V-b)*S; t.mix(sm(4.2-d,0,1.5)*.5,"#515255"); t.h-=sm(4.2-d,0,1.5)*1.4
    return t
@t
def _beton(): return beton("#b4b3b0")
@t
def _kern(): return beton("#8f8f90")
@t
def _beton_dunkel(): return beton("#55585f")
@t
def _bunker(): t=beton("#6b6f68"); s=np.sin(V*2*math.pi*8); t.mul(1+.04*s); t.h+=s*.7; return t
def ziegel(cols,fuge,nx=8,ny=24,var=.09):
    t=T(cols[0],.03,.03,.02); e,i=cells(nx,ny,.5); r=np.random.default_rng(5); k=r.integers(0,len(cols),100003)[(i*7919+13)%100003]
    pal=np.stack([hexc(c) for c in cols]); t.c=pal[k]*(1+.03*noise(.7)+.05*noise(5))[...,None]; t.mul(tint(i,var)); j=sm(1.7-e,0,1.2); t.mix(j,fuge); t.h=-j*1.6+noise(1)*.12; return t
@t
def _ziegel(): return ziegel(["#a4503a","#97452f","#b05c43","#8b3e2c"],"#b9ad9f")
@t
def _ziegel_weiss(): return ziegel(["#e9e6df","#dedad1","#f1efe9"],"#c4c0b8",var=.03)
@t
def _klinker(): return ziegel(["#4a3a38","#3c3233","#57413c","#33303a"],"#25242a")
def putz(col): t=T(col,.012,.012,.02); n=noise(1.4)+.6*noise(3); t.mul(1+.012*n); t.mix(sm(noise((34,2.2)),1.2,2.8)*.06,"#5a5550"); t.h=n*.35; return t
for k,c in dict(creme="#ecdcc0",rosa="#f0a9a6",mint="#a3d8c4",weiss="#f1eee8",gelb="#f3ca72").items(): X["putz_"+k]=(lambda c=c: putz(c))
# ---------- Holz, Stein, Metall ----------
def bohlen(col,n,horiz=True,dark="#2e2018",var=.08,gap=1.6,schnitt=True):
    t=T(col,.02,.0,.0); P=V if horiz else U; Q=U if horiz else V; r=np.floor(P*n); f=P*n-r; g=noise((1.1,26)) if horiz else noise((26,1.1)); g2=noise((3,50)) if horiz else noise((50,3)); sh=(r*61)%7/7
    seg=np.floor(Q*2+sh*2); ids=(r*131+(seg%2)*17).astype(int); t.mul(tint(ids,var,3)); t.mul(1+.07*g+.06*g2); e=np.minimum(f,1-f)*S/n
    if schnitt: q=(Q*2+sh*2)%1; e=np.minimum(e,np.minimum(q,1-q)*S/2)
    j=sm(gap-e,0,gap*.7); t.mix(j*.85,dark); t.h=-j*1.6+g*.12; return t
@t
def _holz(): return bohlen("#a87546",8)
@t
def _dielen(): return bohlen("#c4a47c",10,var=.06)
@t
def _parkett():
    t=bohlen("#9a6236",16,var=.13,gap=.9); return t
def marmor(col,ader,a=.55):
    t=T(col,.004,.012,.035); w=noise(34)*.05+noise(12)*.018; p=np.abs(np.sin((U+V*1.0+w*3)*2*math.pi)); q=np.abs(np.sin((U*2-V+w*4+.3)*2*math.pi)); m=sm(noise(26),-.6,1.4)
    t.mix(np.clip(sm(.10-p,0,.1)*m*a+sm(.05-q,0,.05)*m*a*.7,0,1),ader); t.mix(sm(.3-p,0,.3)*.12*m,ader); e,i=cells(2,2); t.mix(sm(1.0-e,0,.8)*.35,ader); return t
@t
def _marmor(): return marmor("#efedea","#7d7f88",.6)
@t
def _marmor_schwarz(): return marmor("#16171c","#d8b778",.75)
@t
def _gold():
    t=T("#e7ae35",.008,.02,.03); e,i=cells(4,4); t.mul(tint(i,.05)); b=sm(e,1,9); t.mul(.8+.24*b); t.mix(sm(1.4-e,0,1.2)*.8,"#7a5210"); t.h=b*2.2; t.mul(1+.03*noise((1,20))); return t
@t
def _stahl():
    t=T("#8b929a",.01,.0,.03); t.mul(1+.035*noise((.7,30))); e,i=cells(2,2); j=sm(2.2-e,0,1.6); t.mix(j*.8,"#33373d"); t.h=-j*2
    for a in np.arange(.06,1,.126):
        for b in(.045,.455,.545,.955):
            for p,q in((a,b),(b,a)): d=np.hypot(U-p,V-q)*S; m=sm(3.1-d,0,1.4); t.mix(m*.5,"#c3c9cf"); t.h+=m*1.6
    return t
@t
def _blech(): t=T("#d9dcdf",.006,.006,.02); e,i=cells(1,1); t.mix(sm(3-e,0,2)*.4,"#6c7278"); return t
@t
def _dunkelblech(): t=T("#2c3037",.01,.01,.03); t.mul(1+.03*noise((.7,26))); e,i=cells(2,2); j=sm(1.8-e,0,1.4); t.mix(j*.7,"#14161a"); t.h=-j; return t
def welle(col,n,rost=.25): t=T(col,.01,.015,.03); w=np.sin(U*2*math.pi*n); t.mul(1+.12*w); t.h=w*3.2; t.mix(sm(noise((24,5)),1.2,2.6)*rost,"#6b3f28"); return t
@t
def _wellblech(): return welle("#a9b0b5",16)
def cont(col):
    t=T(col,.01,.015,.035); w=(U*10)%1; p=sm(w,.05,.2)*(1-sm(w,.55,.7)); t.mul(.84+.18*p); t.h=p*3.5; t.mix(sm(noise((22,4)),1.6,2.8)*.3,"#5e3a28"); t.mix(sm(5-np.minimum(yy,S-1-yy),0,2)*.5,"#26282c"); return t
for k,c in dict(rot="#c23b2c",blau="#1f5f9e",gelb="#e3a51c",gruen="#2c8057").items(): X["cont_"+k]=(lambda c=c: cont(c))
# ---------- Fassaden: 4 m Kachel, 2 Fenster breit, 1 Geschoss hoch ----------
def fassade(rahmen,glas,x0,y0,w,h,sims=None,struktur=None,kreuz=(1,1),brust=None):
    t=struktur() if struktur else T(rahmen,.012,.012,.02); fx=(U*2)%1; ins=sm(np.minimum(fx-x0,x0+w-fx)*S/2,0,1.2)*sm(np.minimum(V-y0,y0+h-V)*S,0,1.2)
    out=sm(np.minimum(fx-x0+.03,x0+w+.03-fx)*S/2,0,1.2)*sm(np.minimum(V-y0+.018,y0+h+.018-V)*S,0,1.2); t.mix(out*.9,rahmen if struktur else "#1d2126"); t.h=t.h*(1-out)-out*1.2
    g=hexc(glas)[None,None]*(1.12-.35*((V-y0)/h))[...,None]*(1+.02*noise(20))[...,None]; t.c=t.c*(1-ins[...,None])+g*ins[...,None]; t.a=ins.copy(); t.h=t.h*(1-ins)-ins*2.6
    kx=((fx-x0)/w*kreuz[0])%1; ky=((V-y0)/h*kreuz[1])%1; ex=np.minimum(kx,1-kx)*w*S/2/kreuz[0]; ey=np.minimum(ky,1-ky)*h*S/kreuz[1]; m=np.maximum(sm(1.7-ex,0,1),sm(1.7-ey,0,1))*ins; t.mix(m,rahmen); t.a*=1-m; t.h+=m*1.4
    if sims: q=sm((V-(y0+h+.018))*S,0,1)*sm(((y0+h+.06)-V)*S,0,1)*sm(np.minimum(fx-x0+.06,x0+w+.06-fx)*S/2,0,1.5); t.mix(q,sims); t.h+=q*2.5
    if brust: q=sm((V-.0)*S,0,1)*sm((.055-V)*S,0,1.5); t.mix(q,brust); t.h+=q*2
    return t
@t
def _fassade_glas(): return fassade("#aeb8c2","#3f7396",.012,.02,.976,.96,kreuz=(1,2))
@t
def _fassade_dunkel(): return fassade("#15181d","#1c2a3c",.014,.02,.972,.96,kreuz=(2,1))
@t
def _fassade_gold(): return fassade("#5d3f12","#b8862c",.014,.03,.972,.94,kreuz=(2,1))
@t
def _fassade_stein(): return fassade("#2b2f35","#35566d",.2,.16,.6,.62,sims="#d9d2c4",struktur=lambda: steinplatten("#cfc7b6"),kreuz=(2,1),brust="#dcd5c7")
def steinplatten(col): t=T(col,.012,.02,.03); e,i=cells(4,4,.5); t.mul(tint(i,.025)); j=sm(1.8-e,0,1.4); t.mix(j*.6,"#7d776c"); t.h=-j*1.4; return t
@t
def _fassade_ziegel(): return fassade("#efeae0","#35505f",.24,.2,.52,.58,sims="#e4ddcf",struktur=lambda: ziegel(["#94452f","#883d2a","#a04e38"],"#a89c8f",16,48),kreuz=(2,2))
@t
def _fassade_hotel(): return fassade("#ffffff","#3a7d92",.08,.14,.84,.7,sims="#ffffff",struktur=lambda: putz("#f7e3cf"),kreuz=(3,1),brust="#ff8f7d")
@t
def _glas(): t=T("#cfe9ee",.0,.0,.0); t.a[:]=.16; e,i=cells(1,1); m=sm(5-e,0,1.5); t.mix(m,"#dfe6ea"); t.a=t.a*(1-m)+m*.95; s=sm(np.sin((U+V)*2*math.pi),.75,.95); t.a+=s*.10*(1-m); return t
# ---------- Licht ----------
def neon(col,kern):
    t=T("#17171f",.01,.01,.02); d=np.abs(V-.5)*S; k=sm(30-d,0,8); t.mix(k,kern); t.a=k.copy(); g=sm(86-d,0,70)*(1-k)*.75; t.mix(g,col); t.a=np.maximum(t.a,g*.8); t.h=k*2; return t
@t
def _neon_pink(): return neon("#ff2f92","#ffd3ea")
@t
def _neon_cyan(): return neon("#12c8ff","#d5f7ff")
@t
def _neon_gelb(): return neon("#ffb515","#fff1c2")
@t
def _lampe(): t=T("#d6d9dc",.005,.005,.01); e,i=cells(1,1); m=sm(e,16,24); t.mix(m,"#fff4d9"); t.a=m; return t
@t
def _laterne(): t=T("#23262c",.01,.01,.01); e,i=cells(1,1); m=sm(e,18,28); t.mix(m,"#ffe6b0"); t.a[:]=1; return t
@t
def _mast(): t=T("#3b4048",.01,.01,.02); t.mul(.86+.2*np.sin(U*math.pi)); t.a[:]=1; return t
# ---------- Pflanzen ----------
@t
def _stamm(): t=T("#6e5239",.04,.03,.03); n=noise((16,1.6)); t.mul(1+.14*n); t.h=n; return t
@t
def _palme(): t=T("#9c7e5c",.03,.03,.03); w=(V*5+.06*np.sin(U*2*math.pi))%1; t.mul(.72+.36*w); t.h=w*2; t.a[:]=1; return t
@t
def _stamm_oben(): t=T("#b08a5c",.02,.02,.02); r=np.hypot(U-.5,V-.5)*S; w=np.sin(r*.35+noise(14)*1.2); t.mul(1+.07*w); t.mix(sm(r,112,120),"#6e5239"); t.h=w*.3; return t
def blattwerk(cols,n,r0,r1,bg):
    def f(c):
        for k in range(n):
            x,y=rng.random()*S,rng.random()*S; a=rng.random()*6.3; r=rng.uniform(r0,r1); col=cols[int(k/n*len(cols))]
            for dx in(-S,0,S):
                for dy in(-S,0,S):
                    if not(-r<x+dx<S+r and -r<y+dy<S+r): continue
                    c.save(); c.translate(x+dx,y+dy); c.rotate(a); c.set_source_rgba(*[float(v) for v in hexc(col)],1); c.move_to(-r,0); c.curve_to(-r*.3,-r*.62,r*.5,-r*.5,r,0); c.curve_to(r*.5,r*.5,-r*.3,r*.62,-r,0); c.fill(); c.set_source_rgba(1,1,1,.12); c.set_line_width(1.2); c.move_to(-r*.8,0); c.line_to(r*.85,0); c.stroke(); c.restore()
    return f
@t
def _laub(): t=T("#2c5526",.02,.03,.03); t.draw(blattwerk(["#2f5c29","#3c7431","#4c8b3a","#61a146"],300,13,22,None),alpha=1); return t
@t
def _hecke(): t=T("#23481f",.02,.03,.03); t.draw(blattwerk(["#2a5525","#356a2c","#437f35","#559440"],900,7,11,None)); t.h=noise(3)*1.2+noise(1)*.5; return t
@t
def _palmblatt():
    t=T("#3f8a3b",0,0,0); 
    def f(c):
        for k in range(26):
            y=10+k*9.4; l=118*math.sin(math.pi*min(1,.18+k/30))**.7
            for sg in(-1,1): c.set_source_rgba(*[float(v) for v in hexc(["#357a34","#4b9a42","#5fae4c"][k%3])],1); c.move_to(128,y); c.curve_to(128+sg*l*.5,y-4,128+sg*l*.9,y+14,128+sg*l,y+30); c.curve_to(128+sg*l*.8,y+18,128+sg*l*.4,y+9,128,y+8); c.fill()
        ln(c,128,4,128,252,5,"#a7b65c")
    t.draw(f,alpha=1); return t
def kraut(fn): t=T("#4f8a3a",0,0,0); t.draw(fn,alpha=1); return t
@t
def _blume():
    def f(c):
        for x,h,col in((60,150,"#ff5d8f"),(128,196,"#ffd23f"),(196,140,"#ff8a3d"),(94,96,"#f4f1ff"),(166,100,"#ff5d8f")):
            c.set_source_rgba(*[float(v) for v in hexc("#4b8a3a")],1); c.set_line_width(6); c.move_to(128+(x-128)*.4,256); c.curve_to(x,220,x,200,x,256-h); c.stroke()
            for k in range(6): a=k*math.pi/3; ci(c,x+13*math.cos(a),256-h+13*math.sin(a),10,col)
            ci(c,x,256-h,8,"#fff6cf")
    return kraut(f)
@t
def _farn():
    def f(c):
        for k in range(9):
            a=(k-4)*.24; L=220-abs(k-4)*22; c.save(); c.translate(128,256); c.rotate(a); c.set_source_rgba(*[float(v) for v in hexc(["#3f8237","#549a42","#6db04e"][k%3])],1); c.move_to(-8,0); c.curve_to(-20,-L*.5,-10,-L*.8,0,-L); c.curve_to(10,-L*.8,20,-L*.5,8,0); c.fill(); ln(c,0,0,0,-L*.9,2,"#d5e6a0",.5); c.restore()
    return kraut(f)
@t
def _wasser(): t=T("#1f86a8",0,.01,.03); n=noise(9)+.6*noise(4); t.mul(1+.05*n); t.h=n; t.a[:]=.72; return t
@t
def _poolfliese(): t=T("#59c5dd",.01,.01,.02); e,i=cells(8,8); t.mul(tint(i,.07)); j=sm(2-e,0,1.5); t.mix(j*.85,"#e6f6f8"); t.h=-j*1.4; return t
# ---------- Einrichtung ----------
@t
def _teppich(): t=T("#a3182b",.05,.03,.03); e,i=cells(4,4); d=np.abs((U*4)%1-.5)+np.abs((V*4)%1-.5); t.mix(sm(.03-np.abs(d-.36),0,.02)*.8,"#e2b04a"); t.h=noise(.8)*.5; return t
@t
def _tanzflaeche(): t=T("#ffffff",0,0,.0); e,i=cells(2,2); j=sm(5-e,0,2); t.mix(j,"#101218"); t.a=1-j; t.h=-j*2; return t
def tuer(t,fn): t.draw(fn); return t
@t
def _tresor():
    t=T("#5d646d",.01,.015,.03)
    def f(c):
        rc(c,8,8,240,240,"#2a2e34",1,14); rc(c,18,18,220,220,"#6f7883",1,10); rc(c,24,24,208,208,"#4b525b",1,8)
        ci(c,128,128,62,"#2a2e34"); ci(c,128,128,55,"#9aa3ad"); ci(c,128,128,44,"#3b4149")
        for k in range(8): a=k*math.pi/4; ln(c,128+20*math.cos(a),128+20*math.sin(a),128+74*math.cos(a),128+74*math.sin(a),9,"#c5ccd3"); ci(c,128+76*math.cos(a),128+76*math.sin(a),8,"#e2b04a")
        ci(c,128,128,20,"#d7dce1"); ci(c,128,128,8,"#2a2e34")
        for x in(34,222):
            for y in(34,222): ci(c,x,y,6,"#a7afb8")
    t.draw(f); L=t.c.mean(2); t.h=cv2.GaussianBlur(L,(0,0),1.5)*7; return t
@t
def _tresor_seite(): t=T("#555c65",.01,.015,.03); e,i=cells(1,1); t.mix(sm(10-e,0,3)*.8,"#2a2e34"); t.h=sm(e,8,14)*3; return t
def schirm(t,x,y,w,h,col,fn=None): 
    def f(c): rc(c,x,y,w,h,col,1,6); fn and fn(c)
    return t.draw(f,alpha=.9)
@t
def _automat():
    t=T("#1b4f8f",.01,.01,.02); t.draw(lambda c:(rc(c,14,14,228,228,"#0f2d55",1,12),rc(c,40,150,176,66,"#c9ced4",1,6),[rc(c,52+k%3*24,160+k//3*17,18,12,"#5b636c",1,2) for k in range(9)],rc(c,136,164,68,8,"#17191d"),rc(c,136,186,68,18,"#17191d",1,3)))
    schirm(t,40,60,176,78,"#0b2a3f",lambda c:(tx(c,"$",128,100,56,"#5dffb0"),rc(c,56,72,40,6,"#5dffb0",.6),rc(c,160,122,40,6,"#5dffb0",.6))); t.draw(lambda c:(rc(c,30,22,196,28,"#ffc533",1,6),tx(c,"CASHPUNKT",128,36,22,"#0f2d55",1,180)),alpha=.7); return t
@t
def _kiste():
    t=X["holz"](); t.mul(np.full((S,S),.82,np.float32))
    def f(c):
        rc(c,0,0,256,30,"#3a3f47"); rc(c,0,226,256,30,"#3a3f47"); rc(c,0,0,26,256,"#3a3f47"); rc(c,230,0,26,256,"#3a3f47"); rc(c,96,84,64,72,"#e2b04a",1,8); rc(c,116,108,24,30,"#3a2a10",1,6)
        for x in(13,243):
            for y in(15,64,192,241): ci(c,x,y,5,"#9aa3ad")
    t.draw(f); t.h=t.h+sm(28-np.minimum.reduce([xx,yy,S-xx,S-yy]),0,3)*3; return t
@t
def _kiste_oben(): t=X["holz"](); t.mul(np.full((S,S),.82,np.float32)); e,i=cells(1,1); m=sm(28-e,0,2); t.mix(m,"#3a3f47"); t.h+=m*3; return t
@t
def _werkbank(): t=X["holz"](); t.draw(lambda c:(rc(c,0,0,256,44,"#4a525c"),rc(c,22,64,212,80,"#7a4a2a",1,6),rc(c,22,154,212,80,"#7a4a2a",1,6),rc(c,104,96,48,12,"#d7dce1",1,5),rc(c,104,186,48,12,"#d7dce1",1,5))); return t
@t
def _werkbank_oben(): t=T("#5b636d",.01,.02,.03); t.draw(lambda c:(rc(c,10,10,236,236,"#6d7782",1,6),rc(c,30,40,90,20,"#e8632c",1,8),rc(c,116,34,40,32,"#d7dce1",1,5),ln(c,60,200,190,120,14,"#c98f45"),rc(c,176,96,46,30,"#3a3f47",1,5),ci(c,60,130,22,"#2a2e34"),ci(c,60,130,12,"#ffc533"))); return t
@t
def _kamera(): t=X["dunkelblech"](); t.draw(lambda c:(ci(c,128,128,82,"#0c0e12"),ci(c,128,128,62,"#1f3a52"),ci(c,128,128,34,"#0a141d"),ci(c,108,106,12,"#cfe9ff",.9))); t.draw(lambda c:ci(c,214,40,14,"#ff3b30"),alpha=1); return t
@t
def _dynamit():
    t=T("#c4281c",.01,.02,.02); w=(U*4)%1; t.mul(.7+.42*np.sin(w*math.pi)); t.h=np.sin(w*math.pi)*3; t.draw(lambda c:(rc(c,0,88,256,82,"#f3efe4"),tx(c,"BUMM",128,128,64,"#1b1b1f",1,220))); t.draw(lambda c:(rc(c,150,190,84,44,"#111111",1,6),tx(c,"0:03",192,212,26,"#ff4d3d",1,70)),alpha=.9); return t
@t
def _dynamit_oben(): t=T("#8f1d14",.01,.02,.02); t.draw(lambda c:[(ci(c,32+64*x,32+64*y,28,"#d8483a"),ci(c,32+64*x,32+64*y,9,"#2a2a2a")) for x in range(4) for y in range(4)]); return t
@t
def _tresen(): t=bohlen("#5c2f22",4,False,schnitt=False,var=.03); t.draw(lambda c:(rc(c,0,0,256,30,"#e2b04a"),rc(c,0,222,256,34,"#1e1a1c"),rc(c,22,52,92,146,"#74402e",1,8),rc(c,142,52,92,146,"#74402e",1,8))); return t
@t
def _tresen_oben(): return marmor("#1a1a20","#7e7f8c",.5)
@t
def _dj(): t=T("#15161b",.01,.01,.02); t.draw(lambda c:[rc(c,16+k*29,60+70*abs(math.sin(k*1.7)),20,150-70*abs(math.sin(k*1.7)),["#ff2f92","#b44dff","#12c8ff","#3dffb0"][k%4],1,3) for k in range(8)],alpha=1); return t
@t
def _dj_oben(): t=T("#1c1e24",.01,.01,.02); t.draw(lambda c:[(ci(c,x,128,56,"#0a0a0d"),ci(c,x,128,40,"#2a2d35"),ci(c,x,128,16,"#ff2f92")) for x in(66,190)]); t.draw(lambda c:[ci(c,104+k*16,40,5,["#3dffb0","#ffc533","#ff4d3d"][k%3]) for k in range(4)],alpha=1); return t
@t
def _kasse(): t=T("#2a2e35",.01,.01,.02); t.draw(lambda c:(rc(c,24,150,208,84,"#4b525b",1,8),[rc(c,40+k%6*30,162+k//6*22,22,15,"#e9ecef",1,3) for k in range(18)])); return schirm(t,40,28,176,96,"#0e3b2c",lambda c:tx(c,"$ 9.99",128,76,46,"#74ffbe",1,150))
@t
def _drucker(): t=T("#3b424c",.01,.01,.02); t.draw(lambda c:(rc(c,24,120,208,24,"#111317",1,4),[ (rc(c,52,130+k*22,152,40,"#8ccf9a",1,3),rc(c,60,136+k*22,136,28,"#5da86f",1,3),tx(c,"$",128,150+k*22,24,"#e9ffe9")) for k in range(4)])); return schirm(t,40,30,120,60,"#142a3a",lambda c:tx(c,"PRINT",100,60,28,"#7fe0ff",1,100))
@t
def _server(): t=T("#17191f",.01,.01,.02); t.draw(lambda c:[(rc(c,14,14+k*40,228,32,"#2a2e36",1,4),rc(c,24,24+k*40,90,12,"#0c0d10",1,3)) for k in range(6)]); r=np.random.default_rng(3); t.draw(lambda c:[ci(c,140+j*18,30+k*40,5,["#3dffb0","#12c8ff","#3dffb0","#ffc533"][int(r.integers(4))]) for k in range(6) for j in range(5)],alpha=1); return t
@t
def _roulette():
    t=T("#0f5c3a",.02,.02,.02)
    def f(c):
        ci(c,128,128,112,"#5c2f22"); ci(c,128,128,100,"#e2b04a")
        for k in range(24): c.set_source_rgba(*[float(v) for v in hexc(["#b01722","#141416"][k%2] if k else "#148a4b")],1); c.move_to(128,128); c.arc(128,128,95,k*math.pi/12,(k+1)*math.pi/12); c.fill()
        ci(c,128,128,58,"#5c2f22"); ci(c,128,128,24,"#e2b04a"); ci(c,188,86,7,"#ffffff")
    return t.draw(f)
@t
def _zaun(): t=T("#9aa3ab",0,0,0); p=(U*6+V*6)%1; q=(U*6-V*6)%1; m=np.maximum(sm(.1-np.minimum(p,1-p),0,.03),sm(.1-np.minimum(q,1-q),0,.03)); e=np.minimum(yy,S-yy); t.a=np.clip(np.maximum(m,sm(12-e,0,2)),0,1); return t
def gitter(col): t=T(col,.01,.01,.02); e,i=cells(1,1); d1=np.abs(U-V)*S; d2=np.abs(U+V-1)*S; m=np.maximum(sm(26-e,0,2),np.maximum(sm(15-d1,0,2),sm(15-d2,0,2))); t.a=m; t.mul(1-.25*sm(d1,8,15)*sm(e,14,26)); return t
@t
def _geruest(): t=T("#aab2ba",.01,.01,.02); m=np.maximum(sm(18-np.minimum(xx,S-xx),0,2),np.maximum(sm(12-np.abs(yy-64),0,2),sm(12-np.abs(yy-192),0,2))); t.a=m; return t
@t
def _kran(): return gitter("#f0a818")
@t
def _fahne(): t=T("#ffc533",0,0,0); return t
@t
def _dachziegel(): t=T("#b5532f",.02,.03,.04); r=np.floor(V*8); w=((U*8+(r%2)*.5)%1); f=V*8-r; t.mul(tint(((r*17+np.floor(U*8+(r%2)*.5))).astype(int),.07)); t.mul(.62+.42*f); t.mul(.88+.14*np.sin(w*math.pi)); t.h=f*2.4+np.sin(w*math.pi)*1.6; return t
@t
def _solar(): t=T("#12264a",.01,.01,.03); e,i=cells(8,8); t.mix(sm(1.6-e,0,1)*.6,"#7f93b5"); e2,_=cells(2,2); t.mix(sm(4-e2,0,2),"#c9ced4"); return t
@t
def _polster(): t=T("#6a1f4d",.02,.02,.03); u=(U*4+V*4)%1; v=(U*4-V*4)%1; d=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v)); h=sm(d,0,.45); t.mul(.6+.55*h); t.h=h*4; return t
@t
def _rampe(): t=T("#f0a818",.01,.01,.02); m=((U+V)*3)%1; t.mix(sm(m,.48,.5)*(1-sm(m,.98,1)),"#1b1b1f"); t.a[:]=1; return t
@t
def _aufzug(): t=T("#aab1b8",.01,.01,.02); t.mul(1+.03*noise((30,.8))); t.draw(lambda c:(rc(c,16,40,224,216,"#3a3f47",1,4),rc(c,24,48,100,208,"#c3c9cf"),rc(c,132,48,100,208,"#c3c9cf"))); t.draw(lambda c:(c.set_source_rgba(1,.75,.2,1),c.move_to(112,30),c.line_to(128,10),c.line_to(144,30),c.fill()),alpha=1); return t
@t
def _schild(): t=T("#1a1c22",.01,.01,.01); return schirm(t,16,16,224,224,"#ffc533",lambda c:(tx(c,"!",128,128,150,"#1a1c22")))
@t
def _beutetresor(): t=X["tresor"](); t.draw(lambda c:(ci(c,128,128,30,"#ffc533"),tx(c,"LH",128,130,34,"#1a1c22"))); t.draw(lambda c:[ci(c,30+k*18,28,5,"#3dffb0") for k in range(3)],alpha=1); return t
@t
def _waffenschrank(): t=T("#2b3038",.01,.01,.02); t.draw(lambda c:(rc(c,14,14,228,228,"#171a1f",1,6),[(rc(c,40+k*44,40,12,150,"#5d6772",1,3),rc(c,34+k*44,130,24,58,"#8a5734",1,5),rc(c,36+k*44,92,20,34,"#3a4049",1,3)) for k in range(5)],rc(c,14,196,228,10,"#4a525c"))); t.draw(lambda c:rc(c,24,22,208,7,"#ffe9b8",1,3),alpha=1); return t
@t
def _bett(): t=T("#3a4049",.01,.01,.02); t.draw(lambda c:(rc(c,0,0,256,256,"#20242b"),[ (rc(c,10,40+k*116,236,34,"#e9e4d8",1,8),rc(c,10,56+k*116,236,30,["#c43f56","#2f6fb8"][k],1,6),rc(c,16,34+k*116,60,26,"#ffffff",1,8)) for k in range(2)],rc(c,0,0,14,256,"#7b858f"),rc(c,242,0,14,256,"#7b858f"),rc(c,0,86,256,10,"#7b858f"),rc(c,0,202,256,10,"#7b858f"))); return t
@t
def _bett_oben(): t=T("#c43f56",.02,.02,.03); t.draw(lambda c:(rc(c,16,16,224,70,"#ffffff",1,14),rc(c,0,0,256,8,"#7b858f"),rc(c,0,248,256,8,"#7b858f"),[ln(c,0,110+k*30,256,110+k*30,5,"#a8304a") for k in range(5)])); return t
@t
def _plan():
    t=T("#17457a",.01,.01,.02); t.draw(lambda c:([ln(c,k*32,0,k*32,256,1.5,"#4f86bd") for k in range(9)],[ln(c,0,k*32,256,k*32,1.5,"#4f86bd") for k in range(9)],rc(c,54,60,110,90,"#ffffff",.2),ln(c,54,60,164,60,5,"#ffffff"),ln(c,164,60,164,150,5,"#ffffff"),ln(c,54,150,164,150,5,"#ffffff"),ln(c,54,60,54,150,5,"#ffffff"),rc(c,186,176,54,60,"#f3efe4",1,3)))
    t.draw(lambda c:(ln(c,20,226,96,176,7,"#ff4d3d"),ln(c,96,176,110,112,7,"#ff4d3d"),ln(c,98,100,122,124,8,"#ff4d3d"),ln(c,122,100,98,124,8,"#ff4d3d")),alpha=1); return t
@t
def _geschuetz(): t=T("#4d5a45",.01,.01,.02); t.draw(lambda c:(rc(c,18,18,220,90,"#38432f",1,10),rc(c,100,34,56,56,"#15181c",1,28),rc(c,30,130,196,110,"#5d6b52",1,8),[rc(c,40+k*46,150,30,70,"#ffc533",1,3) for k in range(4)])); t.draw(lambda c:(ci(c,128,62,12,"#ff3b30"),ci(c,212,40,7,"#ff3b30")),alpha=1); return t
@t
def _geschuetz_oben(): t=T("#4d5a45",.01,.01,.02); t.draw(lambda c:(ci(c,128,128,86,"#38432f"),rc(c,112,0,32,150,"#15181c",1,6),ci(c,128,140,36,"#5d6b52"))); t.draw(lambda c:ci(c,128,140,9,"#ff3b30"),alpha=1); return t
@t
def _stahltuer(): t=T("#6d7883",.01,.02,.03); t.draw(lambda c:(rc(c,0,0,256,14,"#3a4049"),rc(c,0,242,256,14,"#3a4049"),rc(c,0,0,14,256,"#3a4049"),rc(c,242,0,14,256,"#3a4049"),rc(c,34,40,188,70,"#7d8893",1,6),rc(c,34,146,188,70,"#7d8893",1,6),rc(c,176,116,50,24,"#ffc533",1,5),[ci(c,x,y,6,"#9aa5b0") for x in(24,232) for y in(24,128,232)])); return t
@t
def _tuer_auf(): t=T("#59626c",.01,.01,.02); e=np.minimum(np.minimum(xx,S-xx),yy); t.a=sm(20-e,0,1.5); return t
@t
def _stachel():
    t=T("#aab4be",.01,.01,.03); a=np.zeros((S,S),np.float32)
    for k in range(5): x0=26+k*51; h=70+(k%2)*46; w=np.clip((yy-(S-h))/h,0,1)*17; a=np.maximum(a,sm(w-np.abs(xx-x0),0,1.5)*(yy>S-h))
    t.a=a; t.mul(.65+.6*sm(yy,130,200)*0+.35*(1-V)); return t
@t
def _lager(): t=X["holz"](); t.draw(lambda c:(rc(c,0,0,256,256,"#5b3a22",.25),[(rc(c,18+x*78,22+y*78,66,60,["#e0b070","#c98f45","#d8a35a"][(x+y)%3],1,4),rc(c,44+x*78,22+y*78,14,60,"#8a5734"),tx(c,"KÄSE",51+x*78,66+y*78,18,"#3a2414",1,60)) for x in range(3) for y in range(3)])); return t
@t
def _fabrik(): t=T("#6f7a86",.01,.01,.03); t.draw(lambda c:(rc(c,16,130,224,110,"#4a535d",1,8),ci(c,72,186,36,"#ffcf4d"),ci(c,60,176,7,"#d99a20"),ci(c,84,196,9,"#d99a20"),ci(c,76,170,5,"#d99a20"),rc(c,140,150,80,70,"#2b3038",1,6),ln(c,156,170,204,170,6,"#9aa5b0"),ln(c,156,200,204,200,6,"#9aa5b0"))); return schirm(t,36,26,184,84,"#1d3a2a",lambda c:tx(c,"REIFT",128,68,46,"#8effb0",1,150))
@t
def _generator(): t=T("#ffc533",.01,.01,.03); t.draw(lambda c:(rc(c,18,18,220,220,"#2b3038",1,12),[rc(c,34,150+k*20,188,9,"#4a525c",1,3) for k in range(4)])); t.draw(lambda c:(ci(c,128,84,50,"#12c8ff"),ci(c,128,84,34,"#d8f8ff")),alpha=1); return t
@t
def _regal():
    t=X["holz"](); r=np.random.default_rng(5)
    def f(c):
        rc(c,10,10,236,236,"#2a1a10",1,4)
        for y in range(3):
            x=16
            while x<232: w=int(r.integers(10,22)); h=int(r.integers(44,64)); w=min(w,240-x); rc(c,x,18+y*76+66-h,w-2,h,["#b8433a","#2f6fb8","#e0b84a","#3a8a5a","#7a4fb0","#d9cfb8"][int(r.integers(6))],1,2); x+=w
            rc(c,10,18+y*76+66,236,8,"#8a5734")
    return t.draw(f) or t
@t
def _sandsack():
    t=T("#b59a68",.03,.03,.04); r=np.floor(V*4); u=(U*2+(r%2)*.5)%1; f=V*4-r; d=np.minimum(np.minimum(u,1-u)*2,np.minimum(f,1-f)); h=np.sqrt(np.clip(sm(d,0,.42),0,1)); t.mul(.45+.62*h); t.mul(tint((r*7+np.floor(U*2+(r%2)*.5)).astype(int),.05)); t.h=h*6; return t
@t
def _ware(): t=X["kiste"](); t.draw(lambda c:(rc(c,60,88,136,80,"#f3efe4",1,6),tx(c,"ZOLL?",128,118,36,"#c4281c",1,120),tx(c,"Nie gehört",128,148,20,"#1b1b1f",1,120))); return t
@t
def _rezeption(): t=X["tresen"](); t.draw(lambda c:(rc(c,40,70,176,90,"#1a1c22",1,10),tx(c,"HOTEL",128,116,50,"#ffc533",1,160))); t.draw(lambda c:rc(c,40,60,176,5,"#ffe9b8",1,2),alpha=1); return t
@t
def _klingel(): t=T("#8d99a5",.01,.01,.02); t.draw(lambda c:(rc(c,36,20,184,216,"#5a646e",1,8),[(rc(c,50,34+k*33,110,22,"#f3efe4",1,3),ci(c,190,45+k*33,10,"#ffc533")) for k in range(6)])); t.draw(lambda c:ci(c,190,45,5,"#fff3c4"),alpha=1); return t
@t
def _vitrine(): t=T("#cfe6ee",.0,.0,.01); t.draw(lambda c:(rc(c,0,0,256,256,"#3a3f47"),rc(c,14,14,228,228,"#17212c"),rc(c,14,176,228,66,"#5a1f3a",1,4),ci(c,80,150,24,"#ffc533"),ci(c,80,150,15,"#17212c"),ln(c,150,176,176,120,5,"#e9f6ff"),ln(c,176,120,202,176,5,"#e9f6ff"),ci(c,176,128,17,"#7fe6ff"))); t.draw(lambda c:(ci(c,176,128,8,"#ffffff"),rc(c,24,22,208,6,"#ffffff",1,3)),alpha=1); return t
# ---------- Reklame, eigene Marken ----------
def reklame(bg,fn): 
    t=T(bg,.0,.0,.03); t.draw(fn); t.a[:]=.42; e,i=cells(1,1); m=sm(5-e,0,2); t.mix(m,"#1b1d22"); t.a*=1-m; return t
def sun(c,x,y,r,col): ci(c,x,y,r,col); [rc(c,x-r,y+r*.1+k*r*.2,2*r,r*.07,"#ff5b8f") for k in range(5)]
@t
def _reklame1(): return reklame("#ff5b8f",lambda c:(sun(c,128,104,66,"#ffd23f"),rc(c,0,170,256,86,"#3a1f6b"),tx(c,"KOKOLORES",128,196,44,"#ffffff",1,226),tx(c,"Cola ohne Sinn",128,232,24,"#ffd23f",1,200)))
@t
def _reklame2(): return reklame("#10202f",lambda c:(tx(c,"PROTZ",128,84,84,"#ffc533",1,220),ln(c,30,140,226,140,4,"#ffc533"),tx(c,"Autos für Leute,",128,172,24,"#ffffff",1,220),tx(c,"die sonst nichts haben",128,204,24,"#ffffff",1,220)))
@t
def _reklame3(): return reklame("#19c5b5",lambda c:(ci(c,128,96,64,"#0c4a52"),tx(c,"%",128,98,92,"#ffffff"),tx(c,"KREDIT-KARL",128,192,38,"#0c2f38",1,226),tx(c,"Zahl nie wieder. Zahl ewig.",128,228,20,"#ffffff",1,226)))
@t
def _reklame4(): return reklame("#5b2bd1",lambda c:([ci(c,40+k*44,60+16*math.sin(k*2.),16,["#ff2f92","#12c8ff","#ffc533"][k%3]) for k in range(5)],tx(c,"CLUB",128,128,60,"#ffffff",1,220),tx(c,"SCHNAPPATMUNG",128,184,40,"#3dffb0",1,226),tx(c,"Einlass ab 5.000 Followern",128,226,18,"#ffffff",1,226)))
if __name__=="__main__":
    n=len(D["tex"]); cols=10; rows=-(-n//cols); A=np.zeros((rows*S,cols*S,4),np.uint8); N=np.zeros((rows*S,cols*S,3),np.uint8); mean=[]
    kinds={}
    for b in D["blocks"]:
        for k in b["tex"]: kinds.setdefault(k,b["kind"])
    for i,k in enumerate(D["tex"]):
        t=X[k](); y,x=divmod(i,cols); c=np.clip(t.c,0,1); a=np.clip(t.a,0,1); mean.append([round(float(v),3) for v in (c*(a[...,None] if kinds.get(k) in("cut","cross","blatt") else 1)).sum((0,1))/max(1,(a.sum() if kinds.get(k) in("cut","cross","blatt") else S*S))])
        if kinds.get(k) in("cut","cross","blatt"):   # Farbe unter durchsichtigen Stellen fortsetzen, sonst dunkle Ränder
            m=(a>.5).astype(np.float32); c=np.where(m[...,None]>0,c,np.array(mean[-1])[None,None])
        st=D["texp"][i][3]*1.15; g=t.h; dx=(np.roll(g,-1,1)-np.roll(g,1,1))*.5*st*.55; dy=(np.roll(g,-1,0)-np.roll(g,1,0))*.5*st*.55; ln_=np.sqrt(dx*dx+dy*dy+1)
        A[y*S:y*S+S,x*S:x*S+S,:3]=(c*255+.5).astype(np.uint8); A[y*S:y*S+S,x*S:x*S+S,3]=(a*255+.5).astype(np.uint8)
        N[y*S:y*S+S,x*S:x*S+S,0]=np.clip(127.5-dx/ln_*127.5,0,255); N[y*S:y*S+S,x*S:x*S+S,1]=np.clip(127.5-dy/ln_*127.5,0,255); N[y*S:y*S+S,x*S:x*S+S,2]=128
    # Alpha getrennt ablegen: Bei Deckkraft 0 würde WebP die Farbe verwerfen
    os.makedirs(ROOT+"/assets/tex",exist_ok=True)
    Image.fromarray(A,"RGBA").save(ROOT+"/assets/tex/farbe.bin","WEBP",quality=90,alpha_quality=80,exact=True,method=6)
    Image.fromarray(N,"RGB").save(ROOT+"/assets/tex/relief.bin","WEBP",quality=86,method=6)
    D["texc"]=mean; json.dump(D,open(ROOT+"/data/game.json","w"),ensure_ascii=False,indent=1)
    Image.fromarray(A[...,:3]).resize((cols*128,rows*128),Image.LANCZOS).save("/tmp/tex.png"); Image.fromarray(A[...,3]).resize((cols*64,rows*64)).save("/tmp/texa.png")
    print([ (f,os.path.getsize(ROOT+"/assets/tex/"+f)//1024) for f in("farbe.bin","relief.bin")],"KB")
