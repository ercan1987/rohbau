"""Erzeugt alle Geräusche als WAV (22 kHz mono)."""
import numpy as np, wave, os
R=22050; O=os.path.join(os.path.dirname(__file__),"../assets/sfx/"); rng=np.random.default_rng(3)
def t(d): return np.arange(int(R*d))/R
def nz(d): return rng.standard_normal(int(R*d))
def lp(x,f):
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X/(1+(q/f)**4),len(x))
def bp(x,a,b): return lp(x,b)-lp(x,a)
def env(d,a,k): x=t(d); return np.minimum(x/a,1)*np.exp(-x*k)
def sine(f,d): return np.sin(2*np.pi*np.cumsum(np.broadcast_to(f,(int(R*d),)))/R)
def save(n,x,g=.8):
    x=x/np.max(np.abs(x))*g; e=min(200,len(x)//4); x[-e:]*=np.linspace(1,0,e)
    with wave.open(O+n+".wav","wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype("<i2").tobytes())
def ring(fs,d,k): return sum(sine(f,d)*env(d,.001,k*(1+i*.4))/(1+i*.6) for i,f in enumerate(fs))
M={"stein":lambda d,k:bp(nz(d),300,2600)*env(d,.001,k)*.4+sine(110,d)*env(d,.001,k*1.4)*.12,
   "erde":lambda d,k:bp(nz(d),120,1100)*env(d,.004,k*.9)*.5,
   "holz":lambda d,k:ring([210,340,620],d,k*1.2)+bp(nz(d),400,1800)*env(d,.001,k*2)*.5,
   "metall":lambda d,k:ring([420,1130,1870,2950],d,k*.45)+bp(nz(d),900,5000)*env(d,.001,k*2)*.3,
   "glas":lambda d,k:ring([2300,3400,5100,6900],d,k*.8)+bp(nz(d),2500,9000)*env(d,.001,k*1.3)*.5,
   "wasser":lambda d,k:bp(nz(d),200,1200)*env(d,.02,k*.6)}
for m,f in M.items():
    save("schritt_"+m,f(.14,34),.45); save("hieb_"+m,f(.16,28),.6)
    brk=np.zeros(int(R*.42)); 
    for i in range(5): s=f(.2,20); o=int(R*(.012+i*.04)); brk[o:o+len(s)]+=s[:len(brk)-o]*(1-i*.16)
    save("weg_"+m,brk,.8); save("setz_"+m,f(.17,24)+sine(90,.17)*env(.17,.002,26)*.3,.7)
save("klick",ring([900,1500],.06,60)+bp(nz(.06),1500,6000)*env(.06,.001,120)*.3,.5)
save("plopp",sine(np.linspace(420,900,int(R*.09)),.09)*env(.09,.004,22),.5)
save("fertig",np.concatenate([ring([660,1320],.09,14),ring([990,1980],.24,12)]),.5)
save("auftrag",np.concatenate([ring([523,1046],.11,9),ring([659,1318],.11,9),ring([784,1568],.4,7)]),.6)
save("autsch",sine(np.linspace(320,130,int(R*.22)),.22)*env(.22,.003,12)+bp(nz(.22),200,900)*env(.22,.001,22)*.5,.7)
save("mampf",np.concatenate([bp(nz(.1),500,3000)*env(.1,.004,30),np.zeros(1200),bp(nz(.12),400,2400)*env(.12,.004,28)]),.5)
save("platsch",bp(nz(.2),180,900)*env(.2,.01,18)+sine(np.linspace(240,110,int(R*.2)),.2)*env(.2,.005,20)*.4,.6)
save("kiste",ring([260,410],.12,22)+np.pad(ring([1200,1900],.08,30)*.5,(int(R*.04),0)),.7)
save("hallo",np.concatenate([sine(np.linspace(a,b,int(R*.07)),.07)*np.hanning(int(R*.07)) for a,b in((260,330),(330,250),(290,360))]),.5)
x=t(1.2); save("sirene",np.tanh(1.6*np.concatenate([sine(435,.6),sine(580,.6)]))*np.hanning(int(R*1.2)*1)[:int(R*.6)*2]**.25,.32)
save("knack",ring([1700,2600],.05,70)+bp(nz(.05),2000,7000)*env(.05,.001,90)*.5,.6)
save("alarm",np.sign(np.concatenate([sine(880,.12),np.zeros(int(R*.06)),sine(880,.12),np.zeros(int(R*.06))]))*.5,.3)
save("kasse",np.concatenate([ring([1568,2093],.07,14),ring([2093,3136,4186],.45,8)]),.5)
save("spray",bp(nz(.9),2500,9000)*np.hanning(int(R*.9))**.3,.4)
def motor(d,f): x=t(d); return np.tanh(2.2*(np.sin(2*np.pi*f*x)+.6*np.sin(4*np.pi*f*x+.4)+.35*np.sin(2*np.pi*f*.5*x)))*(.8+.2*np.sin(2*np.pi*f/2*x))+lp(nz(d),700)*.35
w=np.hanning(int(R*1.1))**.4; save("brumm",lp(motor(1.1,46),900)*w,.45)
save("motor_an",np.concatenate([lp(motor(.12,18),900),np.zeros(1000),lp(motor(.12,20),900),np.zeros(800),lp(motor(.8,42),1000)*np.linspace(1,.2,int(R*.8))]),.6)
x=t(1.1); save("drohne",(np.sign(np.sin(2*np.pi*196*x))*.4+np.sin(2*np.pi*(392+6*np.sin(2*np.pi*7*x))*x)*.5)*w*(.8+.2*np.sin(2*np.pi*23*x)),.28)
save("hupe",(np.sign(sine(311,.34))+np.sign(sine(392,.34)))*.5*np.minimum(1,np.minimum(t(.34)/.01,(.34-t(.34))/.03)),.35)
sir=sine(330+120*np.minimum(1,t(2.2)/.9)-110*np.maximum(0,t(2.2)-1.3)/.9,2.2); save("schicht",np.tanh(2*sir)*np.hanning(int(R*2.2))**.5,.5)
save("fanfare",np.concatenate([ring([f,f*2,f*3],d,3.5) for f,d in((392,.16),(523,.16),(659,.16),(784,.3),(659,.14),(784,.7))]),.65)

# Loothattan: Schüsse, Explosionen, Reifen, Rotor
def knall(d,k,a,b,tief,g=1): return bp(nz(d),a,b)*env(d,.0006,k)*g+np.tanh(2*sine(np.linspace(tief,tief*.35,int(R*d)),d))*env(d,.001,k*.7)*.7+lp(nz(d),900)*env(d,.004,k*.28)*.22
save("schuss_pistole",np.tanh(1.8*knall(.4,30,500,6500,190)),.62); save("schuss_mp",np.tanh(1.6*knall(.26,44,700,7500,210)),.5); save("schuss_schrot",np.tanh(2.4*knall(.6,16,200,5200,120)),.8)
save("schuss_gewehr",np.tanh(2*knall(.42,26,400,7000,160)),.6); save("schuss_gross",np.tanh(2.6*knall(.9,11,200,6500,130)),.85)
save("rakete",bp(nz(.8),300,3500)*env(.8,.02,4)+sine(np.linspace(160,70,int(R*.8)),.8)*env(.8,.01,5)*.4,.6)
x=t(1.9); save("bumm",np.tanh(2.6*(lp(nz(1.9),420)*env(1.9,.003,2.6)*3+sine(np.linspace(85,26,int(R*1.9)),1.9)*env(1.9,.002,2.4)*1.1+bp(nz(1.9),600,5000)*env(1.9,.001,11)*.5+bp(nz(1.9),300,1800)*env(1.9,.12,2.2)*.35)),.95)
save("nachladen",np.concatenate([ring([800,1700],.07,60),np.zeros(int(R*.1)),bp(nz(.08),900,5000)*env(.08,.002,50)*.6,np.zeros(int(R*.06)),ring([620,1450,2600],.1,40)]),.55)
save("piep",sine(1760,.07)*env(.07,.002,12),.4); save("muenze",np.concatenate([ring([2093,3136],.05,18),ring([2794,4186],.18,14)]),.35)
save("crash",np.tanh(2*(ring([180,410,730,1240,2100],.55,9)*.5+bp(nz(.55),200,6000)*env(.55,.001,13)+np.pad(ring([2900,4300,6100],.3,14)*.4,(int(R*.06),0))[:int(R*.55)] if False else ring([180,410,730,1240,2100],.55,9)*.5+bp(nz(.55),200,6000)*env(.55,.001,13))),.75)
save("rums",lp(nz(.25),500)*env(.25,.002,16)*2+sine(np.linspace(130,50,int(R*.25)),.25)*env(.25,.002,14),.75)
save("reifen",bp(nz(.34),900,2400)*np.hanning(int(R*.34))**.5*(1+.4*np.sin(2*np.pi*58*t(.34)))+sine(780+40*np.sin(2*np.pi*31*t(.34)),.34)*np.hanning(int(R*.34))*.25,.4)
save("zisch",bp(nz(.9),1500,8000)*env(.9,.05,3),.5)
r=t(.5); save("rotor",lp(nz(.5),700)*(.15+np.clip(np.sin(2*np.pi*12*r),0,1)**3)*2+sine(62,.5)*(.2+np.clip(np.sin(2*np.pi*12*r),0,1)**2)*.6,.5)
m=np.hanning(int(R*.55))**.35; save("motor",lp(motor(.55,88),1500)*m,.4)
save("menge",bp(nz(1.4),350,1500)*np.hanning(int(R*1.4))*(1+.5*np.sin(2*np.pi*5*t(1.4))),.4)
save("treffer",ring([1900,2800],.05,60),.4)

x=nz(2.2); w2=np.minimum(1,np.minimum(t(2.2)/.4,(2.2-t(2.2))/.4)); save("regen",(bp(x,900,5200)*.8+lp(nz(2.2),500)*.6)*w2,.34)
