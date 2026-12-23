"""Zeichnet alle Blocktexturen (128px) und Icons (96px). Alpha = Leuchten (Würfel) bzw. Deckkraft (cut/blend/cross)."""
import json, os, math, random
import numpy as np, cv2, cairocffi as cairo
ROOT=os.path.join(os.path.dirname(__file__),".."); D=json.load(open(ROOT+"/data/game.json")); S=128
rng=np.random.default_rng(7); random.seed(7)
def hexc(h): h=h.lstrip("#"); return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def noise(sig, seed=None):
    r=np.random.default_rng(seed) if seed is not None else rng
    n=r.standard_normal((S,S)); fx=np.fft.fftfreq(S)[:,None]; fy=np.fft.fftfreq(S)[None,:]
    f=np.exp(-2*(math.pi**2)*(sig**2)*(fx**2+fy**2)); o=np.fft.ifft2(np.fft.fft2(n)*f).real
    return (o-o.mean())/(o.std()+1e-9)
def base(col, fine=.02, mid=.03, big=.02):
    c=np.array(hexc(col)); m=1+fine*noise(.6)+mid*noise(3)+big*noise(12)
    return np.dstack([np.clip(c[i]*m,0,1) for i in range(3)]+[np.zeros((S,S))])
class T:
    def __init__(s, col=None, **k):
        s.a = base(col,**k) if col else np.zeros((S,S,4))
    def draw(s, fn, alpha=None):
        """fn(ctx) zeichnet; alpha=None lässt Alpha unverändert, sonst wird Alpha dort gesetzt"""
        surf=cairo.ImageSurface(cairo.FORMAT_ARGB32,S,S); c=cairo.Context(surf); fn(c); surf.flush()
        b=np.frombuffer(bytes(surf.get_data()),np.uint8).reshape(S,S,4).astype(float)/255
        cov=b[...,3:4]; rgb=b[...,2::-1]
        s.a[...,:3]=s.a[...,:3]*(1-cov)+rgb
        if alpha is not None: s.a[...,3:]=s.a[...,3:]*(1-cov)+alpha*cov
        return s
    def mul(s,m): s.a[...,:3]=np.clip(s.a[...,:3]*m[...,None],0,1); return s
def rect(c,x,y,w,h,col,a=1,r=0):
    c.set_source_rgba(*hexc(col),a)
    if r:
        c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
    else: c.rectangle(x,y,w,h)
    c.fill()
def circ(c,x,y,r,col,a=1): c.set_source_rgba(*hexc(col),a); c.arc(x,y,r,0,7); c.fill()
def line(c,x1,y1,x2,y2,w,col,a=1): c.set_source_rgba(*hexc(col),a); c.set_line_width(w); c.move_to(x1,y1); c.line_to(x2,y2); c.stroke()
def wrapped(c,fn,x,y,r):
    for dx in(-S,0,S):
        for dy in(-S,0,S):
            if -r<x+dx<S+r and -r<y+dy<S+r: fn(x+dx,y+dy)
def pebbles(t,cols,n,r0,r1,shade=True):
    def f(c):
        for _ in range(n):
            x,y,r=random.random()*S,random.random()*S,random.uniform(r0,r1); col=random.choice(cols); q=random.uniform(.7,1); ang=random.random()*3
            def g(px,py):
                if shade: 
                    c.save(); c.translate(px+1,py+2); c.rotate(ang); c.scale(1,q); circ(c,0,0,r,"#000000",.28); c.restore()
                c.save(); c.translate(px,py); c.rotate(ang); c.scale(1,q); circ(c,0,0,r,col); circ(c,-r*.25,-r*.3,r*.45,"#ffffff",.16); c.restore()
            wrapped(c,g,x,y,r+3)
    return t.draw(f)
def bevel(t,a=.16,w=3):
    def f(c):
        rect(c,0,0,S,w,"#ffffff",a); rect(c,0,0,w,S,"#ffffff",a*.7); rect(c,0,S-w,S,w,"#000000",a); rect(c,S-w,0,w,S,"#000000",a*.7)
    return t.draw(f)
X={}
def tex(f): X[f.__name__[1:]]=f; return f
@tex
def _fels():
    t=T("#6f7078",fine=.03,mid=.06,big=.06)
    def f(c):
        for _ in range(9):
            x,y=random.random()*S,random.random()*S; pts=[(random.uniform(-16,16),random.uniform(-10,10)) for _ in range(4)]
            def g(px,py):
                for o,co,a in((1.5,"#ffffff",.12),(0,"#2c2d36",.45)):
                    c.set_source_rgba(*hexc(co),a); c.set_line_width(2); c.move_to(px,py+o); xx,yy=px,py+o
                    for dx,dy in pts: xx+=dx; yy+=dy; c.line_to(xx,yy)
                    c.stroke()
            wrapped(c,g,x,y,50)
    return t.draw(f)
@tex
def _grund():
    t=T("#26252e",fine=.05,mid=.1)
    def f(c):
        c.save(); c.rotate(-.785)
        for i in range(-8,12): rect(c,i*45.25-10,-10,22.6,400,"#f2b01e",.16)
        c.restore()
    return t.draw(f)
@tex
def _erde(): return pebbles(T("#80583a",fine=.05,mid=.07,big=.04),["#8f6746","#6b472d","#a08466"],26,1.5,4)
@tex
def _gras():
    t=T("#78a045",fine=.05,mid=.08,big=.06)
    def f(c):
        for _ in range(420):
            x,y=random.random()*S,random.random()*S; col=random.choice(["#8bb553","#668f3c","#9dc065","#5c8438"]); dx=random.uniform(-3,3)
            wrapped(c,lambda px,py:line(c,px,py,px+dx,py-random.uniform(4,8),1.6,col,.8),x,y,10)
    return t.draw(f)
@tex
def _gras_seite():
    t=_erde(); g=_gras().a; xs=np.arange(S); h=26+6*np.sin(xs*2*math.pi/32)+4*np.sin(xs*2*math.pi/18.3+1)+3*np.sin(xs*2*math.pi/64)
    for x in range(S):
        k=int(h[x]); t.a[:k,x]=g[:k,x]; t.a[k:k+4,x,:3]*=.72
    return t
@tex
def _kies(): return pebbles(T("#8d8780",fine=.05),["#a8a29a","#7c766f","#bdb6aa","#94877a","#6f6b69"],150,4,9)
@tex
def _sand(): return pebbles(T("#e4c98c",fine=.035,mid=.03,big=.03),["#d2b271","#f0dcab"],60,.8,1.8,False)
@tex
def _lehm():
    t=T("#bd7347",fine=.02,mid=.05,big=.05)
    def f(c):
        for y in range(8,S,24): 
            c.set_source_rgba(*hexc("#8e4f2e"),.4); c.set_line_width(3); c.move_to(0,y); c.curve_to(40,y+7,88,y-7,128,y); c.stroke()
    return t.draw(f)
@tex
def _asphalt(): return pebbles(T("#4b4d55",fine=.06,mid=.03,big=.03),["#5d5f68","#3a3b43","#74757c"],120,.9,2.2,False)
def mark(horizontal):
    t=_asphalt()
    def f(c):
        if horizontal: rect(c,0,54,S,20,"#f3f1e6",.93)
        else: rect(c,54,0,20,S,"#f3f1e6",.93)
    t.draw(f); return t.mul(1+.05*noise(1))
@tex
def _linie_x(): return mark(True)
@tex
def _linie_z(): return mark(False)
@tex
def _gehweg():
    t=T("#b3aea6",fine=.03,mid=.03)
    def f(c):
        for x,y in((0,0),(64,0),(0,64),(64,64)):
            rect(c,x,y,64,2.5,"#ffffff",.22); rect(c,x,y,2.5,64,"#ffffff",.15); rect(c,x,y+60,64,4,"#5d5a57",.6); rect(c,x+60,y,4,64,"#5d5a57",.6)
    return t.draw(f)
def betonbase(col):
    t=T(col,fine=.022,mid=.02,big=.045)
    def f(c):
        for _ in range(26):
            x,y,r=random.random()*S,random.random()*S,random.uniform(.8,2.4); wrapped(c,lambda px,py:(circ(c,px,py,r,"#000000",.22),circ(c,px+.6,py+.9,r*.7,"#ffffff",.12)),x,y,4)
    return t.draw(f)
@tex
def _beton():
    def f(c):
        for x in(32,96):
            for y in(32,96): circ(c,x,y,5.5,"#3b3b40",.55); circ(c,x+.8,y+1.4,4,"#8d8b88",.8)
        rect(c,0,0,S,2,"#ffffff",.25); rect(c,0,126,S,2,"#000000",.25); rect(c,0,0,1.5,S,"#ffffff",.12); rect(c,126,0,2,S,"#000000",.2)
    return betonbase("#b9b5ae").draw(f)
@tex
def _frischbeton():
    t=T("#77757a",fine=.02,mid=.05,big=.06)
    def f(c):
        for _ in range(12):
            x,y=random.random()*S,random.random()*S; r=random.uniform(5,14); wrapped(c,lambda px,py:(c.save(),c.translate(px,py),c.scale(1.7,.6),circ(c,0,0,r,"#ffffff",.12),c.restore()),x,y,30)
    return t.draw(f)
@tex
def _schalung():
    t=T("#f3b229",fine=.02,mid=.03)
    def f(c):
        for y in(0,43,86): rect(c,0,y,S,2,"#8f5f0a",.5)
        rect(c,0,0,S,9,"#d2402b"); rect(c,0,119,S,9,"#d2402b"); rect(c,0,0,9,S,"#d2402b"); rect(c,119,0,9,S,"#d2402b")
        rect(c,57,0,14,S,"#d2402b"); rect(c,0,0,S,2,"#ffffff",.3); rect(c,0,126,S,2,"#000000",.3); rect(c,57,0,2,S,"#ffffff",.25); rect(c,69,0,2,S,"#000000",.25)
        for x in(33,95): circ(c,x,64,7,"#7d4d08"); circ(c,x-1,63,4,"#e8e3d6")
    return t.draw(f)
@tex
def _schalung_rand(): return bevel(T("#d2402b",mid=.04),.25,4)
def bricks(t,cols,rows,cols_n,mortar,jitter=.05,gap=4):
    h=S/rows; w=S/cols_n
    def f(c):
        rect(c,0,0,S,S,mortar)
        for r in range(rows):
            for k in range(-1,cols_n+1):
                x=k*w+(w/2 if r%2 else 0); random.seed(r*31+(k%cols_n)); col=random.choice(cols)
                rect(c,x+gap/2,r*h+gap/2,w-gap,h-gap,col,1,2.5); rect(c,x+gap/2+2,r*h+gap/2,w-gap-4,2,"#ffffff",.2); rect(c,x+gap/2+2,r*h+h-gap/2-3,w-gap-4,3,"#000000",.2)
    t.draw(f); return t.mul(1+.04*noise(.7)+.04*noise(4))
@tex
def _ziegel(): return bricks(T("#000000"),["#c4553a","#b84a33","#d0664a","#a9432f"],4,2,"#d9cdbd")
@tex
def _porenbeton(): return bricks(T("#000000"),["#eceae0","#e4e1d5","#f3f1e9"],2,1,"#b9b6ab",gap=3)
@tex
def _stahl():
    t=T("#a03a2c",fine=.02,mid=.04)
    def f(c):
        rect(c,0,0,S,20,"#c04a36"); rect(c,0,108,S,20,"#c04a36"); rect(c,0,20,S,6,"#000000",.35); rect(c,0,104,S,4,"#000000",.25); rect(c,0,0,S,3,"#ffffff",.25)
        for x in range(16,S,32):
            for y in(10,118): circ(c,x,y+1,5,"#000000",.3); circ(c,x,y,4.5,"#e0765c")
    return t.draw(f)
def lattice(col,dark,braces):
    t=T()
    def f(c):
        for (x1,y1,x2,y2,w) in braces: line(c,x1+1.5,y1+2,x2+1.5,y2+2,w,dark)
        for (x1,y1,x2,y2,w) in braces: line(c,x1,y1,x2,y2,w-3,col)
    return t.draw(f,1)
@tex
def _kranstahl(): return lattice("#ffc02b","#b3700d",[(0,0,128,128,13),(128,0,0,128,13),(6,0,6,128,16),(122,0,122,128,16),(0,6,128,6,12),(0,122,128,122,12)])
@tex
def _geruest(): return lattice("#aeb9c4","#55626e",[(0,128,128,0,8),(6,0,6,128,14),(122,0,122,128,14),(0,8,128,8,12),(0,70,128,70,7)])
@tex
def _geruest_oben():
    t=T("#c08c4e",mid=.05); t.a[...,3]=1
    def f(c):
        for x in(0,42,85): rect(c,x,0,2.5,S,"#5a3a18",.8)
        rect(c,0,0,S,7,"#8492a0"); rect(c,0,121,S,7,"#6c7a88")
    return t.draw(f)
@tex
def _glas():
    t=T()
    def f(c):
        rect(c,0,0,S,S,"#a8dcea",.22)
        c.set_source_rgba(1,1,1,.35); c.move_to(22,86); c.line_to(86,22); c.line_to(102,22); c.line_to(22,102); c.fill()
        c.set_source_rgba(1,1,1,.22); c.move_to(60,106); c.line_to(106,60); c.line_to(106,68); c.line_to(68,106); c.fill()
        for a in((0,0,S,8),(0,120,S,8),(0,0,8,S),(120,0,8,S)): rect(c,*a,"#e9eef0",.95)
    surf=cairo.ImageSurface(cairo.FORMAT_ARGB32,S,S); f(cairo.Context(surf)); surf.flush()
    b=np.frombuffer(bytes(surf.get_data()),np.uint8).reshape(S,S,4).astype(float)/255; a=np.maximum(b[...,3:4],1e-3); t.a=np.dstack([np.clip(b[...,2::-1]/a,0,1),b[...,3]]); return t
def corr(col,per=16,depth=.17,horizontal=False):
    t=T(col,fine=.015,mid=.02,big=.03); w=np.cos(np.arange(S)*2*math.pi/per); m=np.tile(1+depth*w,(S,1))
    return t.mul(m.T if horizontal else m)
@tex
def _wellblech():
    def f(c):
        for x in(8,72): circ(c,x,10,3.2,"#41505a",.8); circ(c,x,118,3.2,"#41505a",.8)
    return corr("#9fb4bf").draw(f)
CC=dict(rot="#d8432f",blau="#2a73c4",gelb="#f2b11d",gruen="#3a9a5b")
for k,v in CC.items():
    def mk(v=v):
        t=corr(v,21.333,.2)
        return t.draw(lambda c:(rect(c,0,0,S,7,"#000000",.28),rect(c,0,0,S,2,"#ffffff",.3),rect(c,0,121,S,7,"#000000",.32)))
    X["cont_"+k]=mk; X["cont_dach_"+k]=(lambda v=v: bevel(corr(v,32,.08,True),.18,4))
@tex
def _daemmung():
    t=T("#f58fb0",fine=.03,mid=.02)
    def f(c):
        for x in range(0,S,16): line(c,x,0,x,S,1.2,"#c95f85",.4); line(c,0,x,S,x,1.2,"#c95f85",.4)
    return bevel(t.draw(f),.2,4)
def planks(col,n,dark="#5a3513",vert=False):
    t=T(col,fine=.02,mid=.02); g=noise(1,3); streak=cv2.blur(np.tile(g,(1,3)),(41,1))[:,S:2*S]; t.mul(1+.9*streak*.25)
    def f(c):
        if vert: c.translate(S,0); c.rotate(math.pi/2)
        h=S/n
        for i in range(n):
            rect(c,0,i*h,S,2,"#ffffff",.18); rect(c,0,(i+1)*h-3.5,S,3.5,dark,.75); q=[34,88,60,20][i%4]; rect(c,q,i*h,2.5,h-3,dark,.7)
            for s in(-8,10): circ(c,(q+s)%S,i*h+h/2,2.2,"#3d3d42",.75)
    return t.draw(f)
@tex
def _bretter(): return planks("#d39a55",4)
@tex
def _dielen(): return planks("#a5673a",6)
@tex
def _stamm():
    t=T("#7a5434",fine=.03,mid=.05); 
    def f(c):
        for x in range(4,S,13): 
            c.set_source_rgba(*hexc("#4a2e19"),.6); c.set_line_width(3); c.move_to(x,0); c.curve_to(x+5,40,x-5,90,x,S); c.stroke()
    return t.draw(f)
@tex
def _stamm_oben():
    t=T("#d9aa6b",mid=.03)
    def f(c):
        for r in range(8,60,9): c.set_source_rgba(*hexc("#a8753c"),.7); c.set_line_width(2.2); c.arc(64,64,r,0,7); c.stroke()
        c.set_source_rgba(*hexc("#5e3e23")); c.set_line_width(10); c.rectangle(4,4,120,120); c.stroke()
    return t.draw(f)
def leaves(cols,holes,extra=None):
    t=T()
    def f(c):
        for _ in range(230):
            x,y=random.random()*S,random.random()*S; ang=random.random()*6.3; col=random.choice(cols); q=random.uniform(6,11)
            def g(px,py):
                c.save(); c.translate(px,py); c.rotate(ang); c.scale(1,.55); circ(c,1,3,q,"#1d3312",.5); circ(c,0,0,q,col); circ(c,-q*.2,-q*.4,q*.4,"#ffffff",.13); c.restore()
            wrapped(c,g,x,y,14)
    t.draw(f,1); n=noise(4); t.a[...,3]=np.where(n>holes,0,t.a[...,3])
    if extra: t.draw(extra,1)
    return t
@tex
def _laub(): return leaves(["#4f9140","#3f7c36","#67a94c","#7dbb55"],1.15)
@tex
def _schrott():
    t=_erde()
    def f(c):
        for i,(x,y,w,h,a,col) in enumerate([(20,24,42,12,.4,"#a9b7c0"),(78,18,34,16,-.5,"#c96a3c"),(30,72,30,30,.2,"#8a9aa5"),(82,76,40,11,.9,"#d9dee0"),(70,104,36,12,-.2,"#b4552d")]):
            c.save(); c.translate(x+w/2,y+h/2); c.rotate(a); rect(c,-w/2+2,-h/2+3,w,h,"#000000",.4,2); rect(c,-w/2,-h/2,w,h,col,1,2); rect(c,-w/2,-h/2,w,3,"#ffffff",.4); circ(c,-w/2+7,0,2.6,"#333333",.7); circ(c,w/2-7,0,2.6,"#333333",.7); c.restore()
        c.set_source_rgba(*hexc("#dfe5e8")); c.set_line_width(5); c.arc(46,87,7,0,7); c.stroke()
    return t.draw(f)
@tex
def _kabelsalat():
    t=_erde(); random.seed(5)
    def f(c):
        for col in["#ef7f2d","#2f7fd0","#e9c12f","#ef7f2d","#d1432f"]:
            p=[(random.uniform(8,120),random.uniform(8,120)) for _ in range(4)]
            for w,cc,a,o in((10,"#000000",.4,2),(7.5,col,1,0),(2,"#ffffff",.35,-1.5)):
                c.set_source_rgba(*hexc(cc),a); c.set_line_width(w); c.set_line_cap(cairo.LINE_CAP_ROUND); c.move_to(p[0][0],p[0][1]+o); c.curve_to(p[1][0],p[1][1]+o,p[2][0],p[2][1]+o,p[3][0],p[3][1]+o); c.stroke()
            circ(c,*p[3],3.4,"#f0b27a")
    return t.draw(f)
@tex
def _quarz():
    t=_fels()
    def f(c):
        for x,y,s,a in((34,38,20,.2),(84,34,14,-.5),(62,82,24,.6),(104,92,13,0),(22,96,12,-.3)):
            c.save(); c.translate(x,y); c.rotate(a)
            for pts,col in(([(0,-s),(s*.5,-s*.2),(0,s)],"#c9b6ff"),([(0,-s),(-s*.5,-s*.2),(0,s)],"#f1e9ff"),([(s*.5,-s*.2),(s*.4,s*.5),(0,s)],"#9f86e8")):
                c.set_source_rgb(*hexc(col)); c.move_to(*pts[0]); [c.line_to(*q) for q in pts[1:]]; c.fill()
            c.restore()
    return t.draw(f)
@tex
def _rohr():
    t=T("#3f9c8f",mid=.02); y=np.arange(S); t.mul(np.tile((.62+.5*np.abs(np.sin(y*math.pi/64)))[:,None],(1,S)))
    def f(c):
        for y0 in(0,64): rect(c,0,y0,S,3,"#0c2e2a",.7); rect(c,50,y0+3,16,58,"#ffffff",.15); rect(c,50,y0+3,3,58,"#000000",.3); rect(c,64,y0+3,3,58,"#000000",.3)
    return t.draw(f)
@tex
def _fliese():
    t=T("#f0f4f2",fine=.006,mid=.01)
    def f(c):
        for x in range(0,S,32):
            for y in range(0,S,32): rect(c,x+29,y,3,32,"#8fa5a5"); rect(c,x,y+29,32,3,"#8fa5a5"); rect(c,x+3,y+3,12,3,"#ffffff",.9)
        rect(c,96,64,29,29,"#4fa9c9"); rect(c,32,0,29,29,"#4fa9c9")
    return t.draw(f)
@tex
def _absperrung():
    t=T("#f4f1ea",mid=.02); t.a[...,3]=1
    def f(c):
        for i in range(-2,8): c.set_source_rgb(*hexc("#dd3a2a")); c.move_to(i*32,S); c.line_to(i*32+16,S); c.line_to(i*32+80,0); c.line_to(i*32+64,0); c.fill()
    return t.draw(f)
@tex
def _dachziegel():
    t=T("#b5452f",mid=.04)
    def f(c):
        for r in range(4):
            for k in range(-1,5):
                x=k*32+(16 if r%2 else 0); y=r*32; col=random.choice(["#c65439","#b9482f","#d2654a"])
                c.set_source_rgba(0,0,0,.4); c.arc(x+16,y+18,17,0,math.pi); c.fill(); rect(c,x+1,y,30,16,col); c.set_source_rgb(*hexc(col)); c.arc(x+16,y+14,15,0,math.pi); c.fill(); rect(c,x+6,y+2,3,20,"#ffffff",.16)
    return t.draw(f)
@tex
def _putz(): return T("#f4efe4",fine=.03,mid=.012)
@tex
def _putz_gelb(): return T("#f7c95a",fine=.03,mid=.012)
@tex
def _putz_blau(): return T("#7cc0dc",fine=.03,mid=.012)
def panel(col): return bevel(T(col,fine=.008,mid=.01),.22,4)
@tex
def _weissblech(): return panel("#e8ebea")
@tex
def _dunkelblech(): return panel("#33363f")
@tex
def _graublech(): return panel("#a9b1b2")
@tex
def _kuehlschrank():
    def f(c):
        rect(c,4,44,120,4,"#7d8788"); rect(c,14,14,7,24,"#8d999b",1,3); rect(c,14,58,7,44,"#8d999b",1,3)
        rect(c,70,62,26,20,"#ffd84a",1,2); rect(c,76,18,20,16,"#e3543c",1,2); circ(c,104,30,5,"#3f86d8"); line(c,74,70,92,70,2,"#7d6410"); line(c,74,76,86,76,2,"#7d6410")
    return panel("#eef1ef").draw(f)
@tex
def _waschmaschine():
    def f(c):
        rect(c,6,6,116,20,"#d3dada"); rect(c,12,10,34,12,"#b7c2c3",1,2); circ(c,104,16,7,"#5f6d70"); circ(c,86,16,3.5,"#ef6a3a")
        circ(c,64,76,42,"#c5cdce"); circ(c,64,76,35,"#6d7c82"); circ(c,64,76,31,"#27455c"); c.set_source_rgb(*hexc("#5fb0d6")); c.arc(64,76,31,.25,math.pi-.1); c.fill(); circ(c,52,84,7,"#e3543c",.9); circ(c,74,90,8,"#f4c93e",.9); c.set_source_rgba(1,1,1,.5); c.set_line_width(5); c.arc(64,76,24,3.6,4.6); c.stroke()
    return panel("#eef1ef").draw(f)
@tex
def _automat():
    t=panel("#7a2f1d"); t.draw(lambda c:rect(c,10,8,76,52,"#ffd9a0",1,3),1)
    def cup(c): rect(c,34,24,26,26,"#5b2d17",1,4); c.set_source_rgb(*hexc("#5b2d17")); c.set_line_width(4); c.arc(62,36,7,-1.5,1.5); c.stroke(); line(c,42,20,42,12,2.5,"#5b2d17"); line(c,52,20,52,12,2.5,"#5b2d17")
    t.draw(cup,.6)
    for i in range(4): t.draw(lambda c,i=i:rect(c,94,12+i*12,22,8,["#7fe08a","#ffcf4a","#ff8a5c","#8ad2ff"][i],1,2),1)
    return t.draw(lambda c:(rect(c,28,72,42,38,"#1c0f0b",1,3),rect(c,42,92,14,16,"#f4f1ea",1,2),rect(c,92,78,24,8,"#1c0f0b",1,2)),0)
@tex
def _schaltschrank():
    def bolt(c): c.set_source_rgb(*hexc("#2a2a2a")); c.move_to(66,30); c.line_to(52,54); c.line_to(62,54); c.line_to(58,74); c.line_to(76,47); c.line_to(66,47); c.close_path(); c.fill()
    def f(c):
        rect(c,62,6,3,116,"#6d7677"); c.set_source_rgb(*hexc("#ffcf2e")); c.move_to(64,18); c.line_to(98,78); c.line_to(30,78); c.close_path(); c.fill(); bolt(c); rect(c,102,56,8,22,"#5c6566",1,3); [rect(c,18,92+i*8,34,3,"#6d7677") for i in range(3)]
    return panel("#b7bfbf").draw(f)
@tex
def _kiste():
    def f(c): rect(c,0,0,S,10,"#7d1f14",.8); rect(c,0,46,S,8,"#7d1f14",.8); rect(c,48,38,32,26,"#e6e2d4",1,3); rect(c,58,46,12,12,"#4c4c50",1,2); rect(c,0,118,S,10,"#7d1f14",.8); rect(c,14,74,100,30,"#f0502f",1,3); rect(c,14,74,100,3,"#ffffff",.3)
    return T("#d93d25",mid=.02).draw(f)
@tex
def _kiste_oben():
    return bevel(T("#d93d25",mid=.02),.25,6).draw(lambda c:(rect(c,30,52,68,24,"#3b3b40",1,8),rect(c,40,59,48,10,"#d93d25",1,3)))
@tex
def _generator():
    def f(c):
        rect(c,0,0,S,14,"#2b2d33"); rect(c,0,114,S,14,"#2b2d33"); [rect(c,14,28+i*11,52,6,"#20502f",1,2) for i in range(6)]; circ(c,94,46,16,"#1f2b25"); circ(c,94,46,12,"#f6f4e8"); line(c,94,46,102,38,3,"#d8432f")
        for x in(82,104): circ(c,x,86,8,"#1f2b25"); circ(c,x-2.5,86,1.8,"#c9c9c9"); circ(c,x+2.5,86,1.8,"#c9c9c9")
    return T("#35a05c",mid=.02).draw(f)
@tex
def _generator_oben(): return bevel(T("#35a05c",mid=.02),.2,5).draw(lambda c:(circ(c,40,40,15,"#22252b"),circ(c,40,40,9,"#d8432f"),rect(c,72,70,36,36,"#22252b",1,4),*[rect(c,76,76+i*8,28,4,"#5a5e66") for i in range(4)]))
@tex
def _solar():
    t=T("#1c3f86",fine=.01,mid=.04,big=.08)
    def f(c):
        for i in range(0,129,32): line(c,i,0,i,S,2.5,"#cfdcec",.9); line(c,0,i,S,i,2.5,"#cfdcec",.9)
        for i in range(16,129,32): line(c,i,0,i,S,1,"#8fb0dd",.7)
        c.set_source_rgba(1,1,1,.13); c.move_to(0,90); c.line_to(90,0); c.line_to(128,0); c.line_to(0,128); c.fill()
    return t.draw(f)
@tex
def _kabel(): 
    t=T("#ef7f2d",fine=.01,mid=.02); t.a[...,3]=1
    return t.draw(lambda c:[rect(c,x,0,4,S,"#a84d10",.6) for x in range(0,S,32)])
def lampf(on):
    t=panel("#3a3d45"); col="#fff3c4" if on else "#a3a08e"
    t.draw(lambda c:rect(c,14,14,100,100,"#f2b01e",1,8)); t.draw(lambda c:rect(c,22,22,84,84,col,1,5),1 if on else 0)
    t.draw(lambda c:[line(c,x,22,x,106,3,"#6b6b60",.45) for x in(50,78)]+[line(c,22,x,106,x,3,"#6b6b60",.45) for x in(50,78)]); return t
@tex
def _strahler(): return lampf(False)
@tex
def _strahler_an(): return lampf(True)
@tex
def _strahler_oben(): return bevel(T("#f2b01e",mid=.02),.25,6).draw(lambda c:rect(c,44,20,40,88,"#33363f",1,8))
def switch(on):
    t=panel("#c9cfce"); t.draw(lambda c:(rect(c,34,20,60,88,"#5c6566",1,8),rect(c,40,26 if on else 64,48,38,"#f7f5ee",1,5),rect(c,40,(26 if on else 64)+30,48,8,"#000000",.2,3)))
    return t.draw(lambda c:circ(c,64,82 if on else 46,8,"#6df08c" if on else "#e0452f"),1 if on else .35)
@tex
def _schalter(): return switch(False)
@tex
def _schalter_an(): return switch(True)
@tex
def _tor():
    t=corr("#7f8f9c",18.3,.1,True)
    def f(c):
        c.save(); c.rectangle(0,100,S,28); c.clip(); rect(c,0,100,S,28,"#f6c21f")
        for i in range(-1,6): c.set_source_rgb(*hexc("#26262a")); c.move_to(i*32,128); c.line_to(i*32+16,128); c.line_to(i*32+44,100); c.line_to(i*32+28,100); c.fill()
        c.restore(); rect(c,0,0,6,S,"#3f4a55"); rect(c,122,0,6,S,"#3f4a55")
    return t.draw(f)
@tex
def _sensor():
    t=panel("#e6e6df"); t.draw(lambda c:(circ(c,64,58,34,"#2c2f38"),circ(c,64,58,27,"#4b2430"))); t.draw(lambda c:circ(c,64,58,12,"#ff5a48"),1); return t.draw(lambda c:(circ(c,54,46,6,"#ffffff",.6),rect(c,30,104,68,6,"#9aa3a3",1,3)))
@tex
def _werkbank():
    def f(c):
        rect(c,0,0,S,18,"#efc387"); rect(c,0,18,S,5,"#000000",.35); rect(c,8,34,50,40,"#2f7fb8",1,3); rect(c,8,80,50,40,"#2f7fb8",1,3); rect(c,24,50,18,5,"#e9eef0",1,2); rect(c,24,96,18,5,"#e9eef0",1,2); rect(c,68,30,54,90,"#5b3a1c",.55,2)
        line(c,84,52,84,100,7,"#d8432f"); rect(c,74,40,22,14,"#c9d3d8",1,2); line(c,108,44,108,100,5,"#e9c12f"); circ(c,108,46,6,"#c9d3d8")
    return planks("#a86f38",4).draw(f)
@tex
def _werkbank_oben():
    def f(c): rect(c,14,18,58,42,"#dfeefa",1,2); [line(c,20,28+i*8,20+[44,30,38][i],28+i*8,2.5,"#3a78b5") for i in range(3)]; rect(c,86,20,14,60,"#e9c12f",1,2); [line(c,86,26+i*9,93,26+i*9,2,"#5a4708") for i in range(6)]; rect(c,26,82,40,16,"#d8432f",1,3); rect(c,66,86,26,8,"#c9d3d8")
    return bevel(planks("#d39a55",4),.2,5).draw(f)
@tex
def _wasser():
    t=T("#3f9fc4",fine=0,mid=.05,big=.06); t.a[...,3]=.72
    def f(c):
        for y in(20,60,102): c.set_source_rgba(1,1,1,.28); c.set_line_width(4); c.move_to(0,y); c.curve_to(32,y-12,32,y+12,64,y); c.curve_to(96,y-12,96,y+12,128,y); c.stroke()
    return t.draw(f)
@tex
def _richtkranz():
    t=T(); random.seed(4)
    def f(c):
        for i in range(150):
            a=random.random()*6.283; r=random.gauss(42,6); c.save(); c.translate(64+r*math.cos(a),60+r*math.sin(a)); c.rotate(a+random.uniform(-.6,.6)); c.scale(1,.45); circ(c,0,0,9,random.choice(["#2f6b33","#478a3f","#5da34a"])); c.restore()
        for i,col in enumerate(["#e3402d","#f7c21f","#2f7fd0","#f4f1ea","#e3402d","#f7c21f"]): x=20+i*17; rect(c,x,88,7,38-abs(i-2.5)*5,col)
        for i in range(10): a=i*.628; circ(c,64+42*math.cos(a),60+42*math.sin(a),4.5,["#e3402d","#f7c21f"][i%2])
    return t.draw(f,1)
@tex
def _bewehrung():
    t=T()
    def f(c):
        for x in(16,48,80,112): line(c,x,0,x,S,8,"#6e3a22"); line(c,x-1.5,0,x-1.5,S,3,"#b9683f")
        for y in(26,90): line(c,0,y,S,y,6,"#6e3a22"); line(c,0,y-1,S,y-1,2.4,"#b9683f")
    return t.draw(f,1)
@tex
def _notlicht():
    t=panel("#3c4a45"); t.draw(lambda c:rect(c,10,30,108,68,"#58e08a",1,5),1)
    def f(c):
        circ(c,44,46,6,"#f4fff6"); 
        for a in((44,54,40,72),(40,72,30,84),(40,72,52,84),(44,58,56,62),(44,58,32,64)): line(c,*a,5.5,"#f4fff6")
        line(c,68,64,102,64,7,"#f4fff6"); line(c,102,64,90,52,7,"#f4fff6"); line(c,102,64,90,76,7,"#f4fff6")
    return t.draw(f,1)
@tex
def _gleis():
    def f(c):
        for x in range(4,S,32): rect(c,x,6,18,116,"#6b4527",1,2); rect(c,x,6,18,3,"#ffffff",.15)
        for y in(28,92): rect(c,0,y,S,11,"#000000",.35); rect(c,0,y-2,S,9,"#b9c4cb"); rect(c,0,y-2,S,3,"#ffffff",.6)
    return _kies().draw(f)
@tex
def _bunker():
    def f(c): rect(c,0,0,S,3,"#ffffff",.1); rect(c,0,60,S,5,"#000000",.4); rect(c,0,65,S,2,"#ffffff",.1); [circ(c,x,y,5,"#1f2622",.7) for x in(16,112) for y in(16,78)]
    return betonbase("#5f6b62").draw(f)
@tex
def _server():
    t=panel("#23262f"); random.seed(9)
    for r in range(5):
        t.draw(lambda c:rect(c,10,10+r*22,108,17,"#3a3f4c",1,2))
        for i in range(7): t.draw(lambda c:rect(c,16+i*9,15+r*22,5,7,random.choice(["#5ff0b0","#5ff0b0","#ffcf4a","#ff6a50"])),1)
        t.draw(lambda c:rect(c,86,14+r*22,26,8,"#171a21",1,2))
    return t
def crosst(fn): 
    t=T(); return t.draw(fn,1)
@tex
def _unkraut():
    random.seed(2)
    def f(c):
        for i in range(16):
            x=random.uniform(28,100); dx=random.uniform(-26,26); h=random.uniform(50,104); c.set_source_rgb(*hexc(random.choice(["#6d9c3a","#86b648","#557f2f"]))); c.move_to(x-4,128); c.curve_to(x-3,128-h*.5,x+dx*.5,128-h*.8,x+dx,128-h); c.curve_to(x+dx*.6+3,128-h*.7,x+5,128-h*.4,x+4,128); c.fill()
    return crosst(f)
@tex
def _blume():
    def f(c):
        for x,h,col in((40,70,"#ff6b8a"),(68,96,"#ffd23f"),(94,60,"#ff8c42")):
            c.set_source_rgb(*hexc("#4f8a35")); c.set_line_width(5); c.move_to(64+(x-64)*.4,128); c.curve_to(x,110,x,100,x,128-h); c.stroke()
            for i in range(6): a=i*1.047; circ(c,x+10*math.cos(a),128-h+10*math.sin(a),7.5,col)
            circ(c,x,128-h,6.5,"#7a4a1e")
    return crosst(f)
@tex
def _schild():
    t=T("#f7f5ee",mid=.01)
    def f(c):
        rect(c,0,0,S,30,"#1f5fae"); rect(c,0,0,S,3,"#6b4527"); rect(c,0,125,S,3,"#6b4527")
        for i,(w,col) in enumerate(((94,"#1f5fae"),(70,"#8b949c"),(82,"#8b949c"))): rect(c,12,42+i*13,w,6,col)
        rect(c,14,88,20,28,"#e8a23c"); rect(c,38,78,20,38,"#d8432f"); rect(c,62,96,20,20,"#3a9a5b"); line(c,96,116,96,74,5,"#f2b01e"); line(c,84,78,122,78,5,"#f2b01e"); rect(c,10,8,60,12,"#f7f5ee",1,2)
    return t.draw(f)
def lat(on):
    t=panel("#33363f"); t.draw(lambda c:rect(c,14,18,100,92,"#ffe9ae" if on else "#7f8790",1,10),1 if on else 0)
    return t.draw(lambda c:(rect(c,60,18,8,92,"#33363f"),rect(c,14,60,100,6,"#33363f")))
@tex
def _laterne(): return lat(False)
@tex
def _laterne_an(): return lat(True)
@tex
def _mast():
    t=panel("#4b545c"); t.a[...,3]=1; return t
@tex
def _bett_oben(): return T("#2f7fb8",mid=.03).draw(lambda c:(rect(c,0,0,S,40,"#f7f5ee"),rect(c,10,6,108,28,"#ffffff",1,8),rect(c,0,40,S,8,"#1b5580"),[line(c,0,y,S,y,2,"#1b5580",.5) for y in(70,92,114)]))
@tex
def _bett(): return planks("#a86f38",4).draw(lambda c:(rect(c,0,0,S,48,"#2f7fb8"),rect(c,0,44,S,5,"#1b5580"),rect(c,0,80,S,48,"#000000",.45)))
@tex
def _kamera():
    t=panel("#c9cfce"); t.draw(lambda c:(rect(c,18,36,92,48,"#2f343c",1,8),circ(c,44,60,20,"#11151b"),circ(c,44,60,13,"#2a5f8c"),circ(c,39,54,4,"#ffffff",.9))); return t.draw(lambda c:circ(c,94,48,6,"#ff4030"),1)
@tex
def _koffer():
    def f(c): rect(c,0,0,S,8,"#1d3b2a"); rect(c,10,24,108,80,"#2f6b45",1,8); rect(c,10,60,108,5,"#1d3b2a"); circ(c,64,62,17,"#f2c14e"); c.set_source_rgb(*hexc("#7a5310")); c.set_line_width(5); c.arc(67,62,8,.8,5.5); c.stroke(); line(c,53,59,66,59,3.5,"#7a5310"); line(c,53,65,66,65,3.5,"#7a5310")
    return panel("#3c4a45").draw(f)
@tex
def _koffer_oben(): return panel("#2f6b45").draw(lambda c:(rect(c,44,52,40,24,"#1d3b2a",1,8),rect(c,50,58,28,12,"#2f6b45",1,4)))
@tex
def _spind():
    def f(c):
        rect(c,62,4,4,120,"#1d3f58"); [rect(c,x+14,18+i*9,32,4,"#1d3f58") for x in(2,64) for i in range(4)]; rect(c,50,62,7,16,"#e9eef0",1,2); rect(c,71,62,7,16,"#e9eef0",1,2); rect(c,14,92,32,20,"#e8632c",1,3)
    return panel("#3a7ca5").draw(f)
@tex
def _marmor():
    t=T("#ece8e0",fine=.008,mid=.02,big=.03)
    def f(c):
        for _ in range(7):
            x,y=random.random()*S,random.random()*S; dx,dy=random.uniform(30,70),random.uniform(-30,30); c.set_source_rgba(*hexc("#9a948c"),.45); c.set_line_width(random.uniform(1,2.6)); c.move_to(x,y); c.curve_to(x+dx*.3,y+dy*1.4,x+dx*.6,y-dy*.4,x+dx,y+dy); c.stroke()
        rect(c,0,0,S,2,"#ffffff",.6); rect(c,0,125,S,3,"#8d877f",.6); rect(c,125,0,3,S,"#8d877f",.5)
    return t.draw(f)
@tex
def _tresen(): return planks("#7a4a28",3).draw(lambda c:(rect(c,0,0,S,14,"#e9c12f"),rect(c,20,36,88,60,"#5a3519",1,4)))
arr=[]
for name in D["tex"]:
    random.seed(hash(name)%1 or len(name)*13); rng=np.random.default_rng(sum(map(ord,name))); arr.append(np.clip(X[name]().a,0,1))
# Farbe unter durchsichtigen Pixeln auffüllen (gegen dunkle Ränder)
for i,a in enumerate(arr):
    if any(D["tex"][i] in b["tex"] and b["kind"] in("cut","cross") for b in D["blocks"]):
        m=a[...,3]>.5
        if m.any(): a[~m,:3]=a[m,:3].mean(0)
strip=(np.vstack(arr)*255+.5).astype(np.uint8); cols=10
sheet=np.zeros((S*((len(arr)+cols-1)//cols),S*cols,4),np.uint8)
for i,a in enumerate(arr): y,x=divmod(i,cols); sheet[y*S:y*S+S,x*S:x*S+S]=(a*255+.5).astype(np.uint8)
cv2.imwrite(ROOT+"/assets/tex/blocks.png",sheet[...,[2,1,0,3]])
# ---------- Icons ----------
N=96; TI={n:i for i,n in enumerate(D["tex"])}
def icon_cube(b):
    out=np.zeros((N,N,4),np.float32); q=N/2
    cut=b["kind"] in("cut","blend"); 
    faces=[(b["tex"][0],[(48,6),(88,27),(48,48),(8,27)],1.08),(b["tex"][2],[(8,27),(48,48),(48,92),(8,70)],.88),(b["tex"][1],[(48,48),(88,27),(88,70),(48,92)],.68)]
    for tn,dst,sh in faces:
        t=arr[TI[tn]].astype(np.float32).copy()
        if not cut: t[...,3]=1
        t[...,:3]=np.clip(t[...,:3]*sh,0,1); t[...,:3]*=t[...,3:]
        M=cv2.getPerspectiveTransform(np.float32([(0,0),(S,0),(S,S),(0,S)]),np.float32(dst)); w=cv2.warpPerspective(t,M,(N,N),flags=cv2.INTER_AREA); out=out*(1-w[...,3:])+w
    a=np.maximum(out[...,3:],1e-4); return np.dstack([np.clip(out[...,:3]/a,0,1),out[...,3]])
def icon_flat(tn): return cv2.resize(arr[TI[tn]].astype(np.float32),(N,N),interpolation=cv2.INTER_AREA)
def icon_draw(fn):
    surf=cairo.ImageSurface(cairo.FORMAT_ARGB32,N,N); c=cairo.Context(surf); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); fn(c); surf.flush()
    b=np.frombuffer(bytes(surf.get_data()),np.uint8).reshape(N,N,4).astype(np.float32)/255; a=np.maximum(b[...,3:],1e-4); return np.dstack([np.clip(b[...,2::-1]/a,0,1),b[...,3]])
def i_hammer(c): line(c,30,76,58,34,11,"#5a3513"); line(c,30,76,58,34,7,"#d39a55"); c.save(); c.translate(61,30); c.rotate(.58); rect(c,-26,-11,50,22,"#2f343c",1,4); rect(c,-26,-11,50,7,"#8c99a5",1,3); c.restore()
def i_schrauber(c): rect(c,20,24,48,24,"#1f6f8c",1,8); rect(c,20,24,48,8,"#3fa6c9",1,5); rect(c,66,30,12,12,"#2f343c",1,2); line(c,78,36,90,36,4,"#c9d3d8"); rect(c,26,44,16,28,"#1f6f8c",1,4); rect(c,20,68,30,16,"#2f343c",1,4); rect(c,40,50,6,8,"#ef7f2d",1,2)
def i_press(c): rect(c,38,18,22,40,"#f2b01e",1,5); rect(c,38,18,7,40,"#ffd673",1,4); line(c,24,16,74,16,9,"#2f343c"); rect(c,42,58,14,8,"#2f343c"); line(c,49,66,49,88,7,"#8c99a5"); line(c,49,84,49,91,4,"#4c565f"); [rect(c,46,26+i*8,11,4,"#8a5d05",1,1) for i in range(3)]
def i_scanner(c): rect(c,26,10,44,76,"#2f343c",1,8); rect(c,32,18,32,44,"#7fd8f0",1,3); [line(c,32,18+i*11,64,18+i*11,1.5,"#2a7f9c") for i in range(1,4)]; [line(c,32+i*8,18,32+i*8,62,1.5,"#2a7f9c") for i in range(1,4)]; rect(c,40,28,16,22,"#ffffff",.75); circ(c,48,74,6,"#ef7f2d")
def i_sack(c): c.set_source_rgb(*hexc("#cbb792")); c.move_to(24,20); c.line_to(72,20); c.curve_to(82,40,82,66,76,86); c.line_to(20,86); c.curve_to(14,66,14,40,24,20); c.fill(); rect(c,22,14,52,10,"#a8926a",1,4); rect(c,26,38,44,30,"#d8432f",1,3); rect(c,32,46,32,5,"#f7f5ee"); rect(c,32,56,20,5,"#f7f5ee")
def i_hack(c): rect(c,18,26,60,44,"#1f8f62",1,5); rect(c,32,36,24,24,"#22252b",1,2); [line(c,34+i*7,70,34+i*7,82,4,"#f2c14e") for i in range(5)]; [line(c,56,40+i*7,72,40+i*7,2.5,"#f2c14e") for i in range(3)]; c.set_source_rgb(1,1,1); c.set_line_width(3); c.arc(44,48,6,.6,5.6); c.stroke()
def i_alt(c): 
    for x,y,w,h,a,col in((14,44,52,16,.3,"#8c99a5"),(34,26,48,14,-.5,"#c96a3c"),(24,60,50,14,-.1,"#c9d3d8")): c.save(); c.translate(x+w/2,y+h/2); c.rotate(a); rect(c,-w/2,-h/2+3,w,h,"#2f343c",.6,3); rect(c,-w/2,-h/2,w,h,col,1,3); circ(c,-w/2+8,0,2.5,"#2f343c"); circ(c,w/2-8,0,2.5,"#2f343c"); c.restore()
def i_schr(c):
    for x,y,a in((36,30,.3),(62,40,-.25)): c.save(); c.translate(x,y); c.rotate(a); rect(c,-13,-14,26,11,"#c9d3d8",1,3); rect(c,-10,-10,20,3,"#5f6d78"); rect(c,-5,-3,10,46,"#8c99a5"); [line(c,-6,4+i*8,6,1+i*8,3,"#4c565f") for i in range(5)]; c.restore()
def i_draht(c):
    for r in(30,24,18): c.set_source_rgb(*hexc("#8a4a1c")); c.set_line_width(7); c.arc(48,48,r,0,7); c.stroke(); c.set_source_rgb(*hexc("#ef8f4a")); c.set_line_width(4); c.arc(48,48,r,0,7); c.stroke()
    line(c,70,68,86,84,5,"#ef8f4a")
def i_blech(c):
    for i in range(3): c.set_source_rgb(*hexc(["#6f7d88","#94a3ae","#c3d0d8"][i])); y=58-i*12; c.move_to(10,y); c.line_to(52,y-18); c.line_to(88,y); c.line_to(46,y+20); c.close_path(); c.fill()
def i_quarz(c):
    for x,s,col1,col2 in((34,30,"#f1e9ff","#b79cf5"),(60,38,"#ffffff","#9f86e8")): c.set_source_rgb(*hexc(col1)); c.move_to(x,52-s); c.line_to(x-12,46); c.line_to(x-8,84); c.line_to(x,86); c.fill(); c.set_source_rgb(*hexc(col2)); c.move_to(x,52-s); c.line_to(x+12,46); c.line_to(x+8,84); c.line_to(x,86); c.fill()
def i_motor(c): rect(c,16,30,48,38,"#2f7fb8",1,6); [rect(c,22+i*9,30,4,38,"#1b5580") for i in range(5)]; rect(c,62,36,8,26,"#c9d3d8"); line(c,70,49,86,49,6,"#8c99a5"); rect(c,24,66,34,8,"#2f343c",1,2); rect(c,30,20,18,12,"#2f343c",1,2)
def i_platine(c): rect(c,16,20,64,56,"#1f8f62",1,4); rect(c,36,34,24,24,"#22252b",1,2); [line(c,*l,2.5,"#f2c14e") for l in((22,28,36,38),(22,66,40,58),(74,28,60,38),(74,66,58,58),(48,34,48,24))]; circ(c,24,48,4.5,"#ef7f2d"); rect(c,66,42,8,14,"#c9d3d8")
def i_benzin(c): rect(c,22,30,50,56,"#d8432f",1,6); rect(c,22,30,50,8,"#f06a52",1,5); rect(c,28,14,30,10,"#d8432f",1,4); rect(c,34,20,6,12,"#d8432f"); rect(c,48,20,6,12,"#d8432f"); line(c,66,28,78,14,8,"#f2b01e"); line(c,32,48,62,78,4,"#8d2114"); line(c,62,48,32,78,4,"#8d2114")
def i_ravioli(c): rect(c,22,18,52,64,"#c9d3d8",1,8); rect(c,22,30,52,40,"#d8432f"); c.save(); c.translate(48,50); c.scale(1,.75); circ(c,0,0,19,"#f7f0dc"); c.restore(); [rect(c,x,y,11,10,"#f2c14e",1,2) for x,y in((36,42),(50,44),(42,54))]; rect(c,24,22,48,3,"#ffffff",.6)
def i_kaffee(c): c.set_source_rgb(*hexc("#f7f5ee")); c.move_to(26,30); c.line_to(70,30); c.line_to(64,86); c.line_to(32,86); c.fill(); rect(c,22,22,52,11,"#5b2d17",1,4); c.set_source_rgb(*hexc("#b9794a")); c.move_to(28,46); c.line_to(68,46); c.line_to(66,68); c.line_to(30,68); c.fill(); line(c,40,14,40,8,3,"#bfc7ca"); line(c,54,14,54,6,3,"#bfc7ca")
def i_key(col):
    def f(c):
        c.set_source_rgb(*hexc("#8c99a5")); c.set_line_width(6); c.arc(28,26,12,0,7); c.stroke()
        c.save(); c.translate(40,38); c.rotate(.78); rect(c,-2,-14,36,28,"#17212c",1,8); rect(c,1,-11,30,22,col,1,6); circ(c,16,0,6,"#ffffff",.85); rect(c,34,-4,30,8,"#c9d3d8",1,2); [rect(c,42+i*8,3,4,5,"#c9d3d8") for i in range(3)]; c.restore()
    return f
def i_diet(c):
    for x,y,a,col in((30,18,.5,"#8c99a5"),(52,16,.12,"#c9d3d8")): c.save(); c.translate(x,y); c.rotate(a-.5); rect(c,0,0,8,46,col,1,2); rect(c,0,0,18,7,col,1,2); rect(c,-4,40,16,32,"#e8632c",1,5); c.restore()
def i_beute(c): c.set_source_rgb(*hexc("#cbb792")); c.move_to(34,26); c.curve_to(6,50,12,86,30,86); c.line_to(68,86); c.curve_to(86,86,90,50,62,26); c.fill(); rect(c,32,20,32,9,"#8a6b3f",1,4); circ(c,48,60,16,"#2f6b45"); c.set_source_rgb(*hexc("#f7f5ee")); c.set_line_width(4); c.arc(51,60,7,.8,5.5); c.stroke(); line(c,39,57,50,57,3,"#f7f5ee"); line(c,39,63,50,63,3,"#f7f5ee")
IF=dict(dietrich=i_diet,beute=i_beute,schluessel_rot=i_key("#d8432f"),schluessel_blau=i_key("#2a73c4"),schluessel_gelb=i_key("#f2b11d"),schluessel_gruen=i_key("#3a9a5b"),hammer=i_hammer,schrauber=i_schrauber,presslufthammer=i_press,scanner=i_scanner,betonsack=i_sack,hackmodul=i_hack,altmetall=i_alt,schrauben=i_schr,kupferdraht=i_draht,blech=i_blech,quarzsplitter=i_quarz,motor=i_motor,platine=i_platine,benzin=i_benzin,ravioli=i_ravioli,kaffee=i_kaffee)
ic=[]; keys=[]
for b in D["blocks"]:
    k=b["kind"]
    if k in("cube","cut","blend") and b["key"]!="richtkranz": im=icon_cube(b)
    elif b["key"]=="kabel": im=icon_draw(lambda c:[ (c.set_source_rgb(*hexc(col)),c.set_line_width(w),c.arc(48,46,r,.6,6.2),c.stroke()) for r in(30,19) for w,col in((11,"#8a3f0c"),(8,"#ef7f2d"))]+[rect(c,70,58,16,18,"#2f343c",1,3)])
    elif b["key"]=="absperrung": im=icon_draw(lambda c:(rect(c,18,40,8,44,"#8c99a5"),rect(c,70,40,8,44,"#8c99a5"),rect(c,6,24,84,24,"#f7f5ee",1,3),[ (c.set_source_rgb(*hexc("#dd3a2a")),c.move_to(10+i*22,48),c.line_to(21+i*22,48),c.line_to(31+i*22,24),c.line_to(20+i*22,24),c.fill()) for i in range(3)]))
    else: im=icon_flat(b["tex"][0])
    ic.append(im); keys.append(b["key"])
for i in D["items"]: ic.append(icon_draw(IF[i["key"]])); keys.append(i["key"])
cc=10; sh=np.zeros((N*((len(ic)+cc-1)//cc),N*cc,4),np.uint8)
for i,a in enumerate(ic): y,x=divmod(i,cc); sh[y*N:y*N+N,x*N:x*N+N]=(np.clip(a,0,1)*255+.5).astype(np.uint8)
cv2.imwrite(ROOT+"/assets/icons/icons.png",sh[...,[2,1,0,3]]); json.dump(keys,open(ROOT+"/data/icons.json","w"))
# Vorschau
def prev(img):
    a=img[...,3:].astype(float)/255; bg=np.full(img.shape[:2]+(3,),70.); return (img[...,:3]*a+bg*(1-a)).astype(np.uint8)
o=sheet.copy(); 
for i,n in enumerate(D["tex"]):
    if any(n in b["tex"] and b["opaque"] for b in D["blocks"]): y,x=divmod(i,cols); o[y*S:y*S+S,x*S:x*S+S,3]=255
cv2.imwrite("/tmp/tex.png",prev(o)[...,::-1]); cv2.imwrite("/tmp/icons.png",prev(sh)[...,::-1])
