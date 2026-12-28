# Aset orisinal prosedural: tekstur HUD kayu-emas, ikon, musik gamelan, efek kerja
import numpy as np, wave, os
from PIL import Image, ImageDraw
os.makedirs("art/ui",exist_ok=True)
g=np.random.default_rng(20)

def wood(n,base):
    y,x=np.mgrid[0:n,0:n]; p=2*np.pi/96
    v=np.sin(p*(y*7+9*np.sin(p*x)+3*np.sin(p*(3*x+y))))*.09+np.sin(p*(y*19+5*np.sin(p*2*x)))*.05
    v+=g.normal(0,.025,(n,n)); v[((y-16)%32)<2]-=.28; v[((y-16)%32)==2]+=.12
    return Image.fromarray((np.clip(np.array(base)*(1+v[...,None]),0,255)).astype(np.uint8)).convert("RGBA")
def frame(name,base,n,cols,rivet=True,shade=0):
    im=wood(n,base); d=ImageDraw.Draw(im)
    for i,c in enumerate(cols): d.rectangle([i,i,n-1-i,n-1-i],outline=c)
    k=len(cols)
    if shade:
        for i in range(5):
            top=(0,0,0,110-i*20) if shade<0 else (255,225,150,90-i*17)
            o=Image.new("RGBA",im.size); ImageDraw.Draw(o).line([k,k+i,n-k,k+i],fill=top); im=Image.alpha_composite(im,o)
        d=ImageDraw.Draw(im)
    if rivet:
        for cx in (8,n-9):
            for cy in (8,n-9):
                d.polygon([(cx,cy-7),(cx+7,cy),(cx,cy+7),(cx-7,cy)],fill=(190,142,48),outline=(50,30,8))
                d.ellipse([cx-3,cy-3,cx+1,cy+1],fill=(255,233,150))
    im.save(f"art/ui/{name}.png")
O=(30,17,6);L=(255,224,130);M=(206,158,56);D=(128,90,28)
gold=[O,O,L,M,M,M,D,O]
frame("panel",(92,56,28),128,gold)
frame("inset",(54,33,18),128,[D,M,O,O],False,-1)
thin=[O,L,M,D,O]
frame("btn_normal",(128,79,36),128,thin,False,1)
frame("btn_hover",(156,100,46),128,thin,False,1)
frame("btn_pressed",(74,45,22),128,thin,False,-1)
frame("btn_disabled",(78,68,58),128,[O,(125,112,88),(90,80,62),O],False)

def icon(name,paint):
    im=Image.new("RGBA",(192,192)); paint(ImageDraw.Draw(im)); im.resize((48,48),Image.LANCZOS).save(f"art/ui/{name}.png")
W=10
def poly(d,pts,c): d.polygon(pts,fill=c,outline=O,width=W)
def oval(d,b,c): d.ellipse(b,fill=c,outline=O,width=W)
def food(d):
    oval(d,[30,58,162,178],(200,48,34)); poly(d,[(94,62),(112,16),(160,20),(132,58)],(86,150,50)); d.ellipse([58,82,88,112],fill=(255,150,120))
def logs(d):
    for cx,cy in ((60,128),(132,128),(96,66)):
        oval(d,[cx-42,cy-42,cx+42,cy+42],(122,72,32)); oval(d,[cx-28,cy-28,cx+28,cy+28],(219,170,104)); d.ellipse([cx-12,cy-12,cx+12,cy+12],outline=(122,72,32),width=6)
def stone(d):
    poly(d,[(20,150),(44,70),(100,34),(160,66),(176,150),(110,176)],(140,142,148)); poly(d,[(44,70),(100,34),(160,66),(96,94)],(196,198,204))
def emas(d):
    for x,y in ((14,116),(98,116),(56,58)):
        poly(d,[(x,y+52),(x+16,y),(x+66,y),(x+82,y+52)],(246,190,40)); d.line([x+24,y+13,x+58,y+13],fill=(255,240,160),width=10)
def warga(d):
    oval(d,[60,18,132,90],(214,160,112)); poly(d,[(28,178),(48,104),(144,104),(164,178)],(52,116,190)); poly(d,[(56,44),(96,8),(136,44)],(232,196,100))
def bangun(d):
    poly(d,[(82,70),(114,70),(122,180),(74,180)],(150,96,44)); poly(d,[(28,26),(160,26),(170,80),(28,80)],(170,174,182))
def angkut(d): poly(d,[(30,176),(48,82),(80,62),(68,24),(124,24),(112,62),(144,82),(162,176)],(184,140,82))
def serang(d):
    poly(d,[(150,14),(180,42),(78,144),(48,114)],(214,220,230)); poly(d,[(30,104),(96,170),(76,184),(16,124)],(214,166,52)); poly(d,[(36,138),(58,160),(32,184),(10,162)],(120,70,30))
def bertahan(d):
    poly(d,[(26,26),(96,10),(166,26),(154,128),(96,184),(38,128)],(176,44,34)); poly(d,[(96,48),(132,92),(96,136),(60,92)],(246,190,40))
for n,f in {"makanan":food,"kayu":logs,"batu":stone,"emas":emas,"warga":warga,"bangun":bangun,"angkut":angkut,"serang":serang,"bertahan":bertahan}.items(): icon(n,f)

R=22050
t=lambda s:np.arange(int(R*s))/R
def save(n,x):
    with wave.open(f"audio/{n}.wav","wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x/np.abs(x).max()*24000).astype(np.int16).tobytes())
def add(b,x,at,v=1.): np.add.at(b,(int(at*R)+np.arange(len(x)))%len(b),x*v)
def env(x,s,d): return np.minimum(1,x*300)*np.minimum(1,(s-x)*40)*np.exp(-x*d)
def bell(f,s,d):
    x=t(s); return env(x,s,d)*sum(a*np.sin(2*np.pi*f*h*x) for h,a in ((1,1),(2.76,.3),(5.4,.1)))
def flute(f,s):
    x=t(s); ph=2*np.pi*f*x+.012*f/5*np.sin(2*np.pi*5*x)
    return np.minimum(1,x*9)*np.minimum(1,(s-x)*7)*(np.sin(ph)+.22*np.sin(2*ph)+.05*np.sin(3*ph)+g.normal(0,.015,len(x)))
def drum(f,s=.3):
    x=t(s); return env(x,s,14)*(np.sin(2*np.pi*f*x*(1+np.exp(-x*30)))+g.normal(0,.12,len(x))*np.exp(-x*40))
noise=lambda s,k:np.convolve(g.standard_normal(int(R*s)),np.ones(k)/k,"same")
scale=[294,330,370,440,494,587,659,740]
def music(name,beat,bars,war):
    m=np.zeros(int(R*beat*4*bars)); i=3
    phrase=[[0,2,3,4],[3,2,1,0],[4,5,4,2],[3,1,2,0]]
    for b in range(bars):
        at=b*4*beat; p=phrase[b%4]
        add(m,bell(73.4,4,.7),at,.55 if b%2==0 else .25)
        for k in range(8):
            add(m,bell(scale[p[k//2]+(k%2)*2],1.1,4),at+k*beat/2,.16)
        for k,hit in enumerate([1,0,1,1,1,0,1,1] if war else [1,0,0,1,0,0,1,0]):
            if hit: add(m,drum(72 if k%4==0 else 140),at+k*beat/2,.8 if war else .3)
        if war or b%8>=2:
            pos=0
            while pos<4:
                L=int(g.choice([1,2] if not war else [1,1,2])); L=min(L,4-pos)
                i=int(np.clip(i+g.choice([-2,-1,1,2]),0,7))
                add(m,flute(scale[i]*(1 if war else 2),L*beat),at+pos*beat,.2); pos+=L
    save(name,m)
music("musik_desa",.75,16,False); music("musik_perang",.42,16,True)
x=t(.28); save("tebang",drum(150,.28)+noise(.28,3)*np.exp(-x*45)*1.4)
save("pahat",bell(1250,.25,22)+noise(.25,2)*np.exp(-t(.25)*60))
x=t(.35); save("cangkul",drum(95,.35)*.7+noise(.35,9)*np.sin(np.pi*x/.35)*np.exp(-x*8)*2)
def seq(name,notes):  # kentongan untuk warga, gong kecil untuk pasukan
    b=np.zeros(int(R*.6))
    for at,f,d,dec in notes: add(b,bell(f,d,dec),at)
    save(name,b)
seq("warga_pilih",[(0,660,.2,18)]); seq("warga_perintah",[(0,660,.18,18),(.13,880,.25,16)])
seq("pasukan_pilih",[(0,220,.55,7),(0,110,.55,8)]); seq("pasukan_perintah",[(0,196,.3,9),(.16,294,.4,8)])
