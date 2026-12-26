"""Symbole (96 px) für Blöcke und Gegenstände -> assets/icons/icons.png"""
import json, os, math, numpy as np, cv2, cairocffi as cairo
from PIL import Image
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),".."); D=json.load(open(ROOT+"/data/game.json")); N=96; Q=3; S=256
sheet=np.array(Image.open(ROOT+"/assets/tex/farbe.bin").convert("RGBA")).astype(np.float32)/255; TN=D["tex"]; TP=D["texp"]
def tex(k,m=1.0):
    i=TN.index(k); y,x=divmod(i,10); t=sheet[y*S:y*S+S,x*S:x*S+S].copy(); s=max(1,TP[i][0]/2) if TP[i][0]>1 else 1
    if k.startswith("reklame"): s=1
    w=int(S/s); return cv2.resize(t[:w,:w],(S,S),interpolation=cv2.INTER_AREA if w>=S else cv2.INTER_LINEAR)
def warp(img,pts,shade,op):
    im=img.copy(); 
    if op: im[...,3]=1
    im[...,:3]*=shade; im[...,:3]*=im[...,3:]; M=cv2.getPerspectiveTransform(np.float32([[0,0],[S,0],[S,S],[0,S]]),np.float32(pts)*Q); return cv2.warpPerspective(im,M,(N*Q,N*Q),flags=cv2.INTER_AREA)
def over(a,b): return b+a*(1-b[...,3:])
def fin(a): a=cv2.resize(a,(N,N),interpolation=cv2.INTER_AREA); al=a[...,3:]; a=a.copy(); a[...,:3]=np.where(al>0,a[...,:3]/np.maximum(al,1e-6),0); return a
def cube(b):
    c=48; t,m,bo,l,r=8,29,88,9,87; h=50; op=b["opaque"] or b["kind"] in("keil","model"); a=np.zeros((N*Q,N*Q,4),np.float32)
    a=over(a,warp(tex(b["tex"][2]),[(l,m),(c,m+21),(c,bo+2),(l,bo-19)],.86,op)); a=over(a,warp(tex(b["tex"][1]),[(c,m+21),(r,m),(r,bo-19),(c,bo+2)],.62,op)); return fin(over(a,warp(tex(b["tex"][0]),[(c,t),(r,m),(c,m+21),(l,m)],1.08,op)))
def flat(k): t=tex(k); t[...,:3]*=t[...,3:]; a=np.zeros((N*Q,N*Q,4),np.float32); a[6*Q:90*Q,6*Q:90*Q]=cv2.resize(t,(84*Q,84*Q)); return fin(a)
def hexc(h): h=h.lstrip("#"); return [int(h[i:i+2],16)/255 for i in (0,2,4)]
def draw(fn):
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,N*Q,N*Q); c=cairo.Context(s); c.scale(Q,Q); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); fn(c); s.flush(); b=np.frombuffer(bytes(s.get_data()),np.uint8).reshape(N*Q,N*Q,4).astype(np.float32)/255; return fin(np.dstack([b[...,2],b[...,1],b[...,0],b[...,3]]))
def rc(c,x,y,w,h,col,r=0,a=1):
    c.set_source_rgba(*hexc(col),a); c.new_path()
    if r: c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
    else: c.rectangle(x,y,w,h)
    c.fill()
def ci(c,x,y,r,col,a=1): c.set_source_rgba(*hexc(col),a); c.new_path(); c.arc(x,y,r,0,7); c.fill()
def ln(c,x1,y1,x2,y2,w,col,a=1): c.set_source_rgba(*hexc(col),a); c.set_line_width(w); c.move_to(x1,y1); c.line_to(x2,y2); c.stroke()
def po(c,p,col,a=1): c.set_source_rgba(*hexc(col),a); c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.close_path(); c.fill()
def dreh(c,a,x=48,y=48): c.translate(x,y); c.rotate(a); c.translate(-x,-y)
D1,D2,D3,HO,GO="#22252c","#4a525d","#8f99a5","#a8683a","#ffc533"
def gun(fn): return lambda c:(dreh(c,-.42),fn(c))
F=dict(
 vorschlag=lambda c:(dreh(c,.7),rc(c,45,26,8,64,HO,4),rc(c,24,10,50,24,D2,5),rc(c,24,10,50,8,D3,4)),
 bohrhammer=lambda c:(rc(c,34,14,30,44,GO,7),rc(c,20,14,58,9,D1,4),rc(c,42,58,14,10,D1,2),ln(c,49,66,49,90,7,D3)),
 schlaeger=lambda c:(dreh(c,.75),ln(c,48,86,48,60,7,"#7a4a2a"),po(c,[(44,62),(52,62),(57,14),(39,14)],HO),ci(c,48,14,9,HO),ln(c,48,86,48,72,8,D1)),
 pistole=gun(lambda c:(rc(c,18,34,58,15,D2,3),rc(c,18,34,58,6,D3,3),po(c,[(54,48),(72,48),(78,80),(60,80)],D1),ln(c,46,50,50,60,3,D1),ln(c,50,60,58,58,3,D1))),
 mp=gun(lambda c:(rc(c,14,34,60,16,D2,3),rc(c,6,38,12,6,D1,2),rc(c,40,48,11,34,D1,2),po(c,[(58,48),(70,48),(74,70),(62,70)],D2),rc(c,74,36,16,6,D1,2),rc(c,30,28,22,6,D1,2))),
 schrotflinte=gun(lambda c:(rc(c,4,38,58,7,D3,2),rc(c,4,46,52,7,D2,2),rc(c,18,45,24,10,HO,3),rc(c,56,37,16,15,D1,2),po(c,[(70,38),(94,46),(94,64),(70,52)],HO))),
 sturmgewehr=gun(lambda c:(rc(c,2,41,22,5,D1,2),rc(c,20,36,52,14,D2,3),po(c,[(40,48),(52,48),(48,74),(36,72)],D1),po(c,[(58,48),(68,48),(72,66),(62,66)],D1),po(c,[(72,38),(94,38),(94,58),(72,48)],D1),rc(c,34,28,24,6,D1,2))),
 scharfschuetze=gun(lambda c:(rc(c,0,42,40,4,D1,2),rc(c,30,38,34,10,D2,2),rc(c,34,24,28,9,D1,4),ci(c,34,28,5,"#12c8ff"),po(c,[(62,38),(94,42),(94,62),(66,48)],HO))),
 raketenwerfer=gun(lambda c:(rc(c,6,34,78,18,"#5d6b3a",6),rc(c,2,31,14,24,D1,4),po(c,[(16,43),(2,35),(2,51)],"#e8552d"),rc(c,44,52,9,20,D1,2),rc(c,62,52,9,16,D1,2),rc(c,38,26,16,8,D1,2))),
 munition=lambda c:[(rc(c,16+i*22,34,16,46,GO,3),po(c,[(16+i*22,34),(32+i*22,34),(24+i*22,14)],"#c96a3c"),rc(c,16+i*22,74,16,6,"#a8741a",2)) for i in range(3)],
 schrot=lambda c:[(rc(c,16+i*22,22,16,42,"#d8362c",3),rc(c,16+i*22,62,16,18,GO,2)) for i in range(3)],
 rakete=lambda c:(dreh(c,.7),rc(c,38,28,20,46,"#5d6b3a",3),po(c,[(38,30),(58,30),(48,6)],"#e8552d"),po(c,[(38,60),(24,82),(38,78)],D1),po(c,[(58,60),(72,82),(58,78)],D1),ci(c,48,82,7,GO)),
 granate=lambda c:(ci(c,48,56,27,"#4f6338"),[ln(c,26,46+i*11,70,46+i*11,2.5,"#36452a") for i in range(3)],[ln(c,38+i*10,31,38+i*10,81,2.5,"#36452a") for i in range(3)],rc(c,38,16,20,16,D2,3),ln(c,56,20,74,38,6,D3),ci(c,30,20,8,GO),ci(c,30,20,4,"#17171f")),
 weste=lambda c:(po(c,[(22,16),(36,12),(40,26),(56,26),(60,12),(74,16),(78,40),(76,84),(20,84),(18,40)],"#2c4a6b"),rc(c,26,42,44,16,"#1d3148",3),rc(c,26,62,20,16,"#1d3148",3),rc(c,50,62,20,16,"#1d3148",3)),
 verband=lambda c:(rc(c,14,28,68,52,"#f4f1ea",8),rc(c,36,18,24,12,D2,4),rc(c,42,38,12,32,"#e23b3b",2),rc(c,32,48,32,12,"#e23b3b",2)),
 doener=lambda c:(po(c,[(12,46),(84,30),(78,62),(30,84)],"#e0b070"),[ci(c,22+i*11,48-i*2.6,8,["#8ac24a","#e2503f","#7a4a2a","#f4ead2"][i%4]) for i in range(6)],po(c,[(12,52),(84,40),(74,68),(32,86)],"#d39a55")),
 dietrich=lambda c:[(c.save(),dreh(c,a,48,20),rc(c,44,18,7,44,D3,2),rc(c,44,18,17,7,D3,2),rc(c,40,58,15,30,"#ff2f92",5),c.restore()) for a in(-.35,.3)],
 spraydose=lambda c:(rc(c,32,32,32,54,"#ff2f92",6),rc(c,32,44,32,18,"#ffffff"),rc(c,38,22,20,12,D3,4),rc(c,43,14,10,10,D1,2),[ci(c,70+i*7,18+((i*13)%12)-4,3+i*.8,"#ff2f92",.75) for i in range(3)]),
 schrott=lambda c:[(c.save(),dreh(c,a,x+w/2,y+h/2),rc(c,x,y,w,h,col,3),ci(c,x+8,y+h/2,3,D1),ci(c,x+w-8,y+h/2,3,D1),c.restore()) for x,y,w,h,a,col in((14,46,54,16,.3,D3),(34,26,48,14,-.5,"#c96a3c"),(22,62,50,14,-.1,"#c9d3d8"))],
 elektronik=lambda c:(rc(c,16,20,64,56,"#1f8f62",4),rc(c,36,34,24,24,D1,2),[ln(c,*l,2.5,GO) for l in((22,28,36,38),(22,66,40,58),(74,28,60,38),(74,66,58,58),(48,34,48,24))],ci(c,24,48,4.5,"#ff5a3d")),
 schwarzpulver=lambda c:(po(c,[(24,40),(72,40),(82,84),(14,84)],"#b99a6a"),rc(c,28,30,40,12,"#8a6b3f",4),ci(c,48,62,14,D1),po(c,[(48,50),(54,62),(48,72),(42,62)],"#ff8a2d")),
 tuch=lambda c:(rc(c,16,26,64,18,"#6a4fd1",5),rc(c,16,44,64,18,"#8468ea",5),rc(c,16,62,64,18,"#6a4fd1",5),ci(c,24,53,5,"#d9d0ff")),
 beutesack=lambda c:(ci(c,48,62,28,"#b99a6a"),po(c,[(34,38),(62,38),(70,16),(56,24),(48,14),(40,24),(26,16)],"#a08050"),rc(c,32,34,32,7,"#6b4326",3),ci(c,48,62,15,"#4da565"),ln(c,48,52,48,72,4,"#e9ffe9"),ln(c,42,58,54,66,4,"#e9ffe9")),
 kaese=lambda c:(po(c,[(8,66),(86,40),(86,72),(8,80)],"#f0b42a"),po(c,[(8,66),(52,26),(86,40)],"#ffd35a"),ci(c,34,72,5,"#c98a14"),ci(c,64,62,7,"#c98a14"),ci(c,52,42,5,"#e0a020")),
 trueffel=lambda c:(ci(c,48,52,34,"#2b2024"),ci(c,48,48,32,"#4a3a34"),po(c,[(48,48),(86,34),(82,66)],"#ffe9a8"),ci(c,70,48,3,"#2b2024"),ci(c,76,56,2.5,"#2b2024"),rc(c,20,40,26,16,"#ffc533",3)),
 koffer=lambda c:(rc(c,12,32,72,48,"#8a5734",6),rc(c,34,20,28,16,"#5c3a20",5),rc(c,40,25,16,9,"#22252c",3),rc(c,24,32,7,48,GO),rc(c,65,32,7,48,GO)),
 bargeld=lambda c:[(c.save(),dreh(c,-.12+i*.1),rc(c,12,30+i*10,72,32,["#3f8f55","#4da565","#62bd7a"][i],4),ci(c,48,46+i*10,10,"#e9ffe9"),c.restore()) for i in range(3)],
 schmuck=lambda c:(c.set_source_rgba(*hexc(GO)),c.set_line_width(7),c.arc(48,58,24,0,7),c.stroke(),po(c,[(48,8),(66,22),(48,42),(30,22)],"#7fe6ff"),po(c,[(48,8),(56,22),(48,42),(40,22)],"#d6f8ff")),
 goldbarren=lambda c:[po(c,[(x,y+20),(x+10,y),(x+44,y),(x+54,y+20)],col) or po(c,[(x+10,y),(x+44,y),(x+40,y+5),(x+14,y+5)],"#fff0b0") for x,y,col in((4,58,"#e0a020"),(40,60,"#e0a020"),(22,34,"#ffc533"))],
 fahne=lambda c:(ln(c,24,10,24,90,6,D3),po(c,[(27,14),(84,22),(70,36),(84,54),(27,50)],GO),po(c,[(40,40),(38,26),(45,32),(50,23),(55,33),(62,28),(60,43)],D1)),
 schluessel=lambda c:(c.set_source_rgba(*hexc(D3)),c.set_line_width(6),c.arc(28,26,12,0,7),c.stroke(),dreh(c,.78,40,38),rc(c,38,24,36,28,D1,8),rc(c,41,27,30,22,"#ff2f92",6),ci(c,56,38,6,"#ffffff",.85),rc(c,74,34,28,8,"#c9d3d8",2)))
# Blöcke, deren Textur als Symbol nicht zu erkennen ist
B=dict(
 geschuetz=lambda c:(po(c,[(48,58),(20,88),(30,88),(48,70),(66,88),(76,88)],D1),rc(c,43,56,10,30,D2,3),rc(c,28,30,40,28,D2,7),rc(c,28,30,40,9,D3,5),rc(c,2,36,30,6,D1,2),rc(c,2,47,30,6,D1,2),ci(c,56,48,6,"#ff3b30"),rc(c,66,36,16,18,GO,3)))
ic=[];keys=[]
for b in D["blocks"]:
    im=draw(B[b["key"]]) if b["key"] in B else cube(b) if b["kind"] in("cube","cut","blend","keil") or b["key"] in("laterne",) else flat(b["tex"][1])
    ic.append(im); keys.append(b["key"])
for i in D["items"]:
    if i["key"]=="fahne": pass
    ic.append(draw(F[i["key"]])); keys.append(i["key"])
cc=10; sh=np.zeros((N*(-(-len(ic)//cc)),N*cc,4),np.uint8)
for i,a in enumerate(ic): y,x=divmod(i,cc); sh[y*N:y*N+N,x*N:x*N+N]=(np.clip(a,0,1)*255+.5).astype(np.uint8)
os.makedirs(ROOT+"/assets/icons",exist_ok=True); Image.fromarray(sh,"RGBA").save(ROOT+"/assets/icons/icons.bin","WEBP",quality=90,method=6); json.dump(keys,open(ROOT+"/data/icons.json","w"))
bg=np.full(sh.shape[:2]+(3,),60.); a=sh[...,3:]/255.; Image.fromarray((sh[...,:3]*a+bg*(1-a)).astype(np.uint8)).save("/tmp/icons.png"); print(len(ic),os.path.getsize(ROOT+"/assets/icons/icons.bin")//1024,"KB")
