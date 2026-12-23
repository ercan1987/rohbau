"""Komponiert drei kurze Radio-Schleifen (selbst erzeugt) als OGG."""
import numpy as np, wave, os, subprocess
R=32000; O=os.path.join(os.path.dirname(__file__),"../assets/sfx/"); rng=np.random.default_rng(8)
mt=lambda n:440*2**((n-69)/12)
def tt(d): return np.arange(int(R*d))/R
def flt(x,lo,hi):
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/R); X*=1/(1+(q/hi)**4)*(1-1/(1+(q/max(lo,1))**4)); return np.fft.irfft(X,len(x))
def saw(f,d,n=14): x=tt(d); return sum(np.sin(2*np.pi*f*k*x)/k for k in range(1,n) if f*k<R/2.2)
def adsr(d,a,r): x=tt(d); return np.minimum(1,x/a)*np.minimum(1,np.maximum(0,(d-x))/r)
def add(b,s,at):
    i=int(at*R)%len(b); n=min(len(s),len(b)-i); b[i:i+n]+=s[:n]
    if n<len(s): b[:len(s)-n]+=s[n:]     # nahtlos in den Anfang ausklingen
def kick(): x=tt(.32); return np.sin(2*np.pi*(48*x+26*(1-np.exp(-x*28))/6))*np.exp(-x*9)
def snare(): x=tt(.22); return flt(rng.standard_normal(len(x)),900,7000)*np.exp(-x*20)*.5+np.sin(2*np.pi*190*x)*np.exp(-x*26)*.5
def hat(k=60): x=tt(.09); return flt(rng.standard_normal(len(x)),6500,14000)*np.exp(-x*k)*.5
def pluck(f,d,k=5): x=tt(d); return (np.sin(2*np.pi*f*x)+.5*np.sin(4*np.pi*f*x)*np.exp(-x*6)+.2*np.sin(6*np.pi*f*x)*np.exp(-x*12))*np.exp(-x*k)*np.minimum(1,x/.004)
def echo(b,t,g,n=3):
    o=b.copy()
    for k in range(1,n+1): o+=np.roll(b,int(t*k*R))*g**k
    return o
def out(name,L,Rr):
    m=max(np.abs(L).max(),np.abs(Rr).max()); s=np.stack([np.tanh(L/m*1.25),np.tanh(Rr/m*1.25)],1)*.62; w=O+name+".wav"
    with wave.open(w,"wb") as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(R); f.writeframes((s*32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",w,"-c:a","libvorbis","-q:a","2",O+name+".ogg"],check=True); os.remove(w)
def song(name,bpm,chords,style):
    b=60/bpm; bars=len(chords); N=int(R*b*4*bars); dr,ba,pd,le=[np.zeros(N) for _ in range(4)]; K,Sn=kick(),snare()
    for i,(root,ch) in enumerate(chords):
        t0=i*4*b
        if style=="neon":
            for k in range(4): add(dr,K,t0+k*b)
            for k in(1,3): add(dr,Sn*.8,t0+k*b)
            for k in range(8): add(dr,hat()*(.5 if k%2 else .3),t0+k*b/2)
            for k in range(8): add(ba,flt(saw(mt(root+(12 if k%2 else 0)),b*.46),30,700)*adsr(b*.46,.005,.05)*.7,t0+k*b/2)
            for n in ch: add(pd,flt(saw(mt(n)*1.004,4*b)+saw(mt(n)*.996,4*b),120,1700)*adsr(4*b,.25,.4)*.16,t0)
            ar=ch+[ch[1]+12,ch[2],ch[1]]
            for k in range(16): add(le,pluck(mt(ar[k%len(ar)]+12),b*.6,7)*.32,t0+k*b/4)
        elif style=="beton":
            for k in(0,.75,2.5): add(dr,K*1.1,t0+k*b)
            for k in(1,3): add(dr,Sn,t0+k*b)
            for k in range(8): add(dr,hat(45)*(.5 if k%2==0 else .28),t0+(k/2+(.08 if k%2 else 0))*b)
            for k,n in((0,0),(1.5,0),(2.5,7),(3.25,5)): add(ba,np.sin(2*np.pi*mt(root+n)*tt(b*.8))*adsr(b*.8,.01,.12)*.9,t0+k*b)
            for k in(0,1.5,3):
                for n in ch: add(pd,pluck(mt(n),b*1.3,3.2)*.3,t0+k*b+.012*(n%5))
            mel=[ch[2]+12,None,ch[1]+12,ch[0]+12,None,ch[1]+12,None,None] if i%2==0 else [None,ch[2]+12,ch[2]+14,None,ch[1]+12,None,ch[0]+12,None]
            for k,n in enumerate(mel):
                if n: add(le,pluck(mt(n),b,4)*.4,t0+k*b/2)
        else:
            for k in(0,2): add(dr,K*.8,t0+k*b)
            for k in(1.5,3,3.5): add(dr,flt(rng.standard_normal(int(R*.05)),1500,5000)*np.exp(-tt(.05)*70)*.7,t0+k*b)
            for k in range(8): add(dr,hat(80)*.3,t0+k*b/2)
            for k,n in((0,0),(1.5,7),(2,12),(3.5,7)): add(ba,pluck(mt(root+n),b*1.2,3)*.9,t0+k*b)
            for k in(.5,1.5,2.5,3.5):
                for j,n in enumerate(ch): add(pd,pluck(mt(n),b*.5,9)*.35,t0+k*b+j*.008)
            pent=[0,2,4,7,9,12]; r=np.random.default_rng(i*7+3)
            for k in range(8):
                if r.random()<.6: add(le,pluck(mt(60+pent[r.integers(6)]+12),b*.9,5)*.4,t0+k*b/2)
    if style=="neon":
        g=np.ones(N); p=int(R*b)
        for k in range(0,N,p): m=min(int(R*.22),N-k); g[k:k+m]=.35+.65*np.linspace(0,1,m)
        pd*=g; ba*=.5+.5*g
    le=echo(le,b*.75,.42); w=np.roll(pd,int(.011*R))
    out(name,dr*.95+ba*.75+pd+le*.7,dr*.95+ba*.75+w+np.roll(le,int(.02*R))*.7)
song("radio_neon",104,[(33,[57,60,64]),(29,[57,60,65]),(36,[55,60,64]),(31,[55,59,62]),(33,[57,60,64]),(29,[57,60,65]),(38,[57,62,65]),(28,[56,59,64])],"neon")
song("radio_beton",84,[(38,[60,65,69]),(43,[58,62,65]),(36,[58,64,67]),(41,[57,60,65]),(38,[60,65,69]),(34,[58,62,65]),(43,[58,62,65]),(45,[57,61,64])],"beton")
song("radio_feierabend",96,[(36,[60,64,67]),(33,[57,60,64]),(41,[57,60,65]),(43,[59,62,67]),(36,[60,64,67]),(40,[59,64,67]),(41,[57,60,65]),(43,[59,62,65])],"insel")
