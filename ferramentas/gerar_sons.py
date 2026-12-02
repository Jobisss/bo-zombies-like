import numpy as np, wave, sys, os
SR=22050
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
rng=np.random.default_rng(7)
def t(d): return np.arange(int(SR*d))/SR
def lp(x,a):  # simple one-pole lowpass, a in (0,1)
    y=np.empty_like(x); s=0.0
    for i,v in enumerate(x): s+=a*(v-s); y[i]=s
    return y
def env(n,ataque,dec):
    tt=np.arange(n)/SR; e=np.exp(-tt/dec); k=int(SR*ataque)
    if k>0: e[:k]*=np.linspace(0,1,k)
    return e
def tiro(d,crack,corpo_f,corpo_dec,cauda,brilho):
    n=int(SR*d); tt=np.arange(n)/SR
    ru=rng.standard_normal(n)
    c=ru*np.exp(-tt/crack)
    f=corpo_f*np.exp(-tt*8)+corpo_f*0.4
    corpo=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-tt/corpo_dec)
    tail=lp(ru,0.08)*np.exp(-tt/cauda)*3
    s=lp(c,brilho)*1.0+corpo*0.9+tail*0.5
    return s
def salvar(nome,s,vol=0.9):
    s=s/ (np.max(np.abs(s))+1e-9)*vol
    fade=min(400,len(s)); s[-fade:]*=np.linspace(1,0,fade)
    with wave.open(os.path.join(out,nome+'.wav'),'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((s*32767).astype('<i2').tobytes())
salvar('pistola',tiro(0.35,0.012,160,0.05,0.09,0.5))
salvar('smg',tiro(0.22,0.008,190,0.035,0.05,0.6),0.8)
salvar('escopeta',tiro(0.7,0.03,90,0.12,0.25,0.25))
salvar('rifle',tiro(0.4,0.01,130,0.06,0.12,0.55))
cb=tiro(0.9,0.02,70,0.2,0.3,0.3); tt=np.arange(len(cb))/SR
cb+=0.5*np.sin(2*np.pi*(900-700*tt/tt[-1])*tt)*np.exp(-tt/0.15)
salvar('cacabug',cb)
tt=t(0.08); salvar('acerto',np.sin(2*np.pi*1400*tt)*np.exp(-tt/0.02)+0.3*rng.standard_normal(len(tt))*np.exp(-tt/0.01),0.6)
tt=t(0.14); salvar('cabeca',(np.sin(2*np.pi*2100*tt)+0.6*np.sin(2*np.pi*3150*tt))*np.exp(-tt/0.04),0.6)
tt=t(0.35); salvar('morte',np.sin(2*np.pi*(520-300*tt/0.35)*tt)*np.exp(-tt/0.12)+0.4*lp(rng.standard_normal(len(tt)),0.2)*np.exp(-tt/0.08),0.75)
def clique(d,f,dec,ru=0.6):
    tt=t(d); return np.sin(2*np.pi*f*tt)*np.exp(-tt/dec)+ru*rng.standard_normal(len(tt))*np.exp(-tt/(dec*0.5))
salvar('recarga_sai',np.concatenate([clique(0.06,700,0.012),np.zeros(800),clique(0.08,420,0.02)]),0.55)
salvar('recarga_entra',np.concatenate([clique(0.07,380,0.02),np.zeros(1500),clique(0.07,900,0.01)]),0.6)
salvar('vazio',clique(0.06,1800,0.006,0.3),0.4)
salvar('troca',np.concatenate([clique(0.05,600,0.01,0.8),np.zeros(1200),clique(0.05,800,0.01,0.5)]),0.45)
tt=t(0.22); fa=lp(rng.standard_normal(len(tt)),0.35)*np.sin(np.pi*np.clip(tt/0.22,0,1))**2
salvar('faca',fa,0.6)
n=int(SR*1.4); tt=np.arange(n)/SR; ex=lp(rng.standard_normal(n),0.05)*np.exp(-tt/0.35)*4+np.sin(2*np.pi*(60*np.exp(-tt*2))*tt)*np.exp(-tt/0.3)
salvar('explosao',ex)
print(sorted(os.listdir(out)))
