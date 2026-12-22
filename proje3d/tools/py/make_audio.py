"""Üç Sancak 3D: ses efektleri ve müzik. Hepsi kodla üretilir (özgün)."""
import numpy as np, sys, os, subprocess, wave
from scipy.signal import lfilter, butter, sosfilt
R=44100
OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True)
rng=np.random.default_rng(12)
def T(d): return np.arange(int(R*d))/R
def noise(d): return rng.uniform(-1,1,int(R*d))
def bp(x,lo,hi,o=2): return sosfilt(butter(o,[lo,hi],'band',fs=R,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=R,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=R,output='sos'),x)
def env(n,a,d): 
    t=np.arange(n)/R; return np.minimum(1,t/max(a,1e-4))*np.exp(-np.maximum(0,t-a)/d)
def sweep(f0,f1,d,k=1.0):
    t=T(d); u=(t/d)**k; f=f0*(f1/f0)**u; return np.sin(2*np.pi*np.cumsum(f)/R)
def swbp(x,f0,f1,q=.35):
    """hareketli bant geçiren: parçalı"""
    n=len(x); m=24; y=np.zeros(n); w=n//m
    for i in range(m+1):
        c=i*w; a=max(0,c-w); b=min(n,c+w)
        if b-a<64: continue
        f=f0*(f1/f0)**(i/m); s=bp(x[max(0,a-800):b],f*(1-q),min(f*(1+q),R*.45))[-(b-a):]
        y[a:b]+=s*np.interp(np.arange(a,b),[c-w,c,c+w],[0,1,0])
    return y
def save(name,x,peak=.8,q=3):
    x=np.asarray(x,float)
    if x.ndim==1: x=x
    x=x/np.max(np.abs(x))*peak
    f=min(int(.004*R),x.shape[0]//4); x[-f:]=(x[-f:].T*np.linspace(1,0,f)).T
    p=os.path.join('/tmp',name+'.wav'); ch=1 if x.ndim==1 else 2
    w=wave.open(p,'wb'); w.setnchannels(ch); w.setsampwidth(2); w.setframerate(R)
    w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a',str(q),os.path.join(OUT,name+'.ogg')],check=True)
def pad(x,n): 
    y=np.zeros(n); m=min(n,len(x)); y[:m]=x[:m]; return y
def mix(d,*parts):
    y=np.zeros(int(R*d))
    for at,x in parts:
        i=int(at*R); m=min(len(x),len(y)-i); y[i:i+m]+=x[:m]
    return y
# savurma (3 çeşit)
for k,(a,b) in enumerate([(500,2600),(700,3400),(420,2100)]):
    x=noise(.26); y=swbp(x,a,b)*np.sin(np.pi*np.linspace(0,1,len(x)))**1.6; save('swing%d'%(k+1),y,.5)
# et/post darbesi
for k in range(2):
    n=noise(.22); y=lp(n,900)*env(len(n),.001,.035)*1.6+sweep(170-20*k,55,.22)*env(int(R*.22),.001,.06)*1.2+hp(n,2500)*env(len(n),.0005,.008)*.5
    save('hit%d'%(k+1),y,.8)
# kritik: metal çınlama + darbe
t=T(.5); ring=sum(np.sin(2*np.pi*f*t+i)*np.exp(-t/d) for i,(f,d) in enumerate([(1870,.12),(2790,.09),(4130,.06),(5210,.04)]))
save('crit',mix(.5,(0,ring*.35),(0,lp(noise(.2),1100)*env(int(R*.2),.001,.04)*1.6),(0,sweep(160,45,.25)*env(int(R*.25),.001,.07))),.85)
# ok atışı
y=mix(.35,(0,sweep(240,150,.12)*env(int(R*.12),.001,.03)),(0,hp(noise(.03),1500)*env(int(R*.03),.0005,.006)*.8),(.02,swbp(noise(.3),2600,900)*env(int(R*.3),.01,.08)*.8))
save('arrow',y,.6)
# büyü oku
t=T(.35); y=sweep(520,1250,.35,.5)*env(len(t),.01,.09)+.5*sweep(780,1900,.35,.5)*env(len(t),.01,.06)+bp(noise(.35),1500,5000)*env(len(t),.01,.06)*.4
save('magic',y,.5)
# ateş patlaması
n=noise(.9); y=lp(n,650)*env(len(n),.006,.2)*2+bp(n,900,3500)*env(len(n),.004,.09)*.7+sweep(120,34,.9)*env(len(n),.004,.2)*1.2
save('fire',y,.85)
# buz
t=T(.8); y=sum(np.sin(2*np.pi*f*t)*np.exp(-np.maximum(0,t-s)/.12)*(t>s) for f,s in [(2093,.0),(2637,.05),(3136,.1),(3951,.14),(4699,.19)])*.3+hp(noise(.8),4500)*env(len(t),.01,.18)*.5
save('ice',y,.55)
# şimşek
n=noise(1.0); cr=(rng.random(len(n))<.012)*rng.uniform(-1,1,len(n)); y=hp(n,1200)*env(len(n),.001,.05)*1.0+hp(cr,800)*env(len(n),.001,.16)*4+lp(n,220)*env(len(n),.01,.3)*3
save('thunder',y,.8)
# şifa
t=T(1.1); y=sum(np.sin(2*np.pi*f*t)*np.minimum(1,np.maximum(0,t-s)/.03)*np.exp(-np.maximum(0,t-s)/.28)*(t>s) for f,s in [(523.25,0),(659.25,.09),(783.99,.18),(1046.5,.27)])
save('heal',y,.5)
# kaçış
y=swbp(noise(.32),1800,350)*np.sin(np.pi*np.linspace(0,1,int(R*.32)))**1.2; save('dodge',y,.45)
# nara (boru)
t=T(1.0); f=np.interp(t,[0,.12,1],[150,196,196]); ph=2*np.pi*np.cumsum(f)/R; y=sum(np.sin(ph*k)/k**1.1 for k in range(1,9))*np.interp(t,[0,.06,.7,1],[0,1,.8,0]); save('horn',lp(y,1800),.55)
# altın
t=T(.35); y=np.sin(2*np.pi*2350*t)*np.exp(-t/.05)+np.roll(np.sin(2*np.pi*3140*t)*np.exp(-t/.09),int(.055*R))*np.r_[np.zeros(int(.055*R)),np.ones(len(t)-int(.055*R))]; save('coin',y,.35)
# eşya
t=T(.6); y=sum(np.sin(2*np.pi*f*t)*np.exp(-np.maximum(0,t-s)/.14)*(t>s) for f,s in [(659.25,0),(987.8,.07),(1318.5,.14)]); save('loot',y,.42)
# seviye
t=T(2.0); y=np.zeros(len(t))
for f,s in [(392,0),(493.9,.13),(587.3,.26),(784,.39),(987.8,.39),(1174.7,.39)]:
    e=np.minimum(1,np.maximum(0,t-s)/.01)*np.exp(-np.maximum(0,t-s)/.5)*(t>s); y+=e*(np.sin(2*np.pi*f*t)+.35*np.sin(4*np.pi*f*t)+.15*np.sin(6*np.pi*f*t))
save('level',y,.6)
# arayüz
t=T(.07); save('ui',np.sin(2*np.pi*820*t)*np.exp(-t/.012)+.4*np.sin(2*np.pi*1640*t)*np.exp(-t/.008),.3)
save('equip',mix(.35,(0,hp(noise(.1),1800)*env(int(R*.1),.001,.015)),(.05,np.sin(2*np.pi*1480*T(.3))*np.exp(-T(.3)/.06)*.5+np.sin(2*np.pi*2210*T(.3))*np.exp(-T(.3)/.04)*.3)),.45)
# kurt hırlaması ve can çekişmesi
def growl(d,f0,f1):
    t=T(d); f=np.interp(t,[0,d*.3,d],[f0,f0*1.15,f1]); ph=2*np.pi*np.cumsum(f*(1+.06*np.sin(2*np.pi*27*t)))/R
    s=2*((ph/(2*np.pi))%1)-1; x=s*(.65+.35*np.sin(2*np.pi*31*t))+noise(d)*.35
    return (bp(x,250,900)+.6*bp(x,1100,2200))*np.sin(np.pi*np.linspace(0,1,len(t)))**.6
save('growl',growl(.55,105,82),.55)
t=T(.45); f=np.interp(t,[0,.08,.45],[520,760,330]); ph=2*np.pi*np.cumsum(f)/R; y=(np.sin(ph)+.5*np.sin(2*ph)+.25*np.sin(3*ph)+noise(.45)*.12)*np.interp(t,[0,.03,.25,.45],[0,1,.6,0]); save('yelp',lp(y,3500),.42)
# yenilgi
t=T(1.8); y=np.zeros(len(t))
for f,s in [(293.7,0),(277.2,.35),(220,.7)]:
    e=np.minimum(1,np.maximum(0,t-s)/.02)*np.exp(-np.maximum(0,t-s)/.5)*(t>s); y+=e*(np.sin(2*np.pi*f*t)+.4*np.sin(np.pi*f*t))
save('dead',y,.55)
# adım
for k in range(2):
    n=noise(.09); save('step%d'%(k+1),lp(n,500+150*k)*env(len(n),.002,.018)+bp(n,1500,4000)*env(len(n),.002,.01)*.25,.3)

# ---------- müzik: kopuz tınısı (tel modeli), dem sesi, hafif davul ----------
def pluck(f,d,br=.5,dec=.996):
    N=R/f; n=int(N); fr=N-n; L=int(R*d); x=np.zeros(L); b=rng.uniform(-1,1,n); b=lp(np.tile(b,3),1200+4200*br)[n:2*n]; x[:n]=b
    a=np.zeros(n+2); a[0]=1; a[n]-=dec*(1-fr)*1.0*.5+dec*.0; a[n]-=dec*.5*(1-fr)*0; a[n+1]-=dec*.5
    a=np.zeros(n+2); a[0]=1; a[n]=-dec*(1-(.5+fr*.0)); a[n+1]=-dec*.5
    y=lfilter([1],a,x); return y*np.minimum(1,np.arange(L)/60)
BPM=84; b=60/BPM; bars=16; L=int(R*b*4*bars); mL=np.zeros(L); mR=np.zeros(L)
A=110.0
# Hüseyni benzeri dizi: la si(koma altı) do re mi fa# sol la
sc=[1,1.111,1.189,1.335,1.498,1.665,1.782,2.0,2.222,2.378,2.67,2.997]
def put(x,at,g,p):
    i=int(at*R); idx=(np.arange(len(x))+i)%L
    np.add.at(mL,idx,x*g*(1-p)); np.add.at(mR,idx,x*g*p)
ph=[ [(0,4,1),(1,3,.5),(1.5,4,.5),(2,5,1),(3,4,1)], [(0,3,1),(1,2,.5),(1.5,3,.5),(2,4,2)],
     [(0,7,1.5),(1.5,6,.5),(2,5,1),(3,4,1)], [(0,3,.5),(.5,2,.5),(1,1,1),(2,0,2)],
     [(0,4,.5),(.5,5,.5),(1,6,.5),(1.5,7,.5),(2,8,1),(3,7,1)], [(0,9,1),(1,8,.5),(1.5,7,.5),(2,6,1),(3,5,1)],
     [(0,4,1),(1,5,.5),(1.5,4,.5),(2,3,1),(3,2,1)], [(0,1,.5),(.5,2,.5),(1,1,.5),(1.5,0,2.5)] ]
order=[0,1,2,3,0,1,6,7,4,5,2,3,4,5,6,7]
for bar,pi in enumerate(order):
    t0=bar*4*b
    for (bt,dg,ln) in ph[pi]:
        f=A*2*sc[dg]; g=.5*(1 if bt==0 else .82)
        put(pluck(f,min(2.6,ln*b+1.2),.55),t0+bt*b+rng.uniform(0,.012),g,.42)
        put(pluck(f*1.003,min(2.2,ln*b+.9),.35),t0+bt*b+.014,g*.35,.68)
    for bt in (0,1.5,2,3,3.5):
        put(pluck(A*(1 if bt in(0,2) else 1.498),1.6,.25),t0+bt*b,.34 if bt==0 else .2,.6)
    for bt,g,lo in [(0,.5,1),(1.5,.2,0),(2,.34,1),(3,.18,0),(3.5,.14,0)]:
        d=sweep(110 if lo else 260,52 if lo else 180,.3)*env(int(R*.3),.002,.09 if lo else .03)+lp(noise(.3),1500)*env(int(R*.3),.001,.012)*.4
        put(d,t0+bt*b,g*.55,.5)
t=np.arange(L)/R; dr=np.zeros(L)
for f,g in [(A/2,.5),(A*.75,.28),(A,.3),(A*1.5,.12)]:
    k=round(f*L/R); dr+=g*np.sin(2*np.pi*k*t*R/L*1.0)*(1+.25*np.sin(2*np.pi*3*t*R/L))
mL+=dr*.12; mR+=dr*.12
def verb(x):
    y=x.copy()
    for d,g in [(.031,.22),(.047,.2),(.071,.17),(.113,.13),(.171,.1),(.253,.07)]:
        y+=np.roll(x,int(d*R))*g
    return y
mL,mR=verb(mL),np.roll(verb(np.roll(mR,-200)),320)
m=np.stack([mL,mR],1)
# döngü dikişsiz (dairesel karıştırma); save() sondaki kısa sönümü istemiyoruz
m=np.tanh(m/np.max(np.abs(m))*1.3); m=m/np.max(np.abs(m))*.7
w=wave.open('/tmp/music.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((m*32767).astype('<i2').tobytes()); w.close()
subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/music.wav','-c:a','libvorbis','-q:a','2',os.path.join(OUT,'music.ogg')],check=True)
print('müzik sn',L/R)
