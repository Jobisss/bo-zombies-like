"""Sons do térreo expandido (etapa 5), todos sintetizados aqui (sem gravação de fora). Uso:
    python ferramentas/gerar_sons_terreo.py
Saem em dados/sons/cenas/*.ogg (o SonsCenas toca pelo nome). Precisa de numpy, scipy e ffmpeg.
  amb_interno     zumbido de prédio (ar-condicionado + fluorescente), repete
  amb_externo     vento com grilos, repete (Pátio e Arena)
  gerador_liga    motor engasga duas vezes e pega
  gerador         motor ligado, repete (3D perto do gerador do NOC)
  cafe            máquina de café: borbulha + vapor (Café Coado)
  perk            arpejo curto do roteador da Bitonet (comprar vantagem)
  retransmissor   carga subindo + estalo (Pack-a-Punch do Estúdio)
  pulso_aviso     "ping" subindo (o Nó Fantasma vai pulsar)
  pulso           "pong" grave com chiado (o anel sai)
  pisada          pancada grave (o Encarregado bate o pé antes da investida)
  portao_enrolar  lâminas de metal chacoalhando enquanto enrola
  ping_tiro       bip curto do pacote do Ping
"""
import subprocess
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

DEST = Path(__file__).resolve().parent.parent / "dados" / "sons" / "cenas"
DEST.mkdir(parents=True, exist_ok=True)
SR = 32000
rng = np.random.default_rng(23)


def gravar(nome, s, pico=0.7, ponta=True, ciclo=False):
    s = s / (np.abs(s).max() + 1e-9) * pico
    if ciclo:
        # repete sem estalo: as pontas se misturam (0,4 s)
        k = int(SR * 0.4)
        f = np.linspace(0, 1, k)
        s[:k] = s[:k] * f + s[-k:] * (1 - f)
        s = s[:-k]
    elif ponta:
        k = min(200, len(s) // 20)
        s[:k] *= np.linspace(0, 1, k)
        s[-k:] *= np.linspace(1, 0, k)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", str(DEST / (nome + ".ogg"))], input=s.astype("<f4").tobytes(), check=True)
    print(nome, round(len(s) / SR, 2), "s")


def tempo(seg):
    return np.arange(int(SR * seg)) / SR


def ruido(seg):
    return rng.standard_normal(int(SR * seg))


def passa(x, a, b=None):
    if b is None:
        return sosfilt(butter(2, a, "lowpass", fs=SR, output="sos"), x)
    return sosfilt(butter(2, [a, b], "bandpass", fs=SR, output="sos"), x)


def env(n, ataque, queda):
    t = np.arange(n) / SR
    return np.minimum(1, t / max(ataque, 1e-4)) * np.exp(-t / queda)


# ------------------------------------------------------------------ ambientes
t = tempo(9.4)
hum = 0.5 * np.sin(2 * np.pi * 60 * t) + 0.25 * np.sin(2 * np.pi * 120 * t) + 0.08 * np.sin(2 * np.pi * 180 * t)
ar = passa(ruido(9.4), 120, 900) * (1 + 0.15 * np.sin(2 * np.pi * 0.21 * t))
gravar("amb_interno", 0.35 * hum + 1.6 * ar, pico=0.5, ciclo=True)

t = tempo(12.4)
vento = passa(ruido(12.4), 200, 1200) * (0.55 + 0.45 * np.sin(2 * np.pi * 0.13 * t + 1) ** 2)
grilos = np.zeros_like(t)
for k in range(34):
    ini = rng.uniform(0, 11.6)
    f = rng.choice([4300, 4700, 5100])
    tt = tempo(0.32)
    trinado = np.sin(2 * np.pi * f * tt) * (np.sin(2 * np.pi * 38 * tt) > 0) * np.hanning(len(tt))
    i = int(ini * SR)
    grilos[i:i + len(tt)] += trinado * rng.uniform(0.15, 0.4)
gravar("amb_externo", vento + 0.5 * grilos, pico=0.5, ciclo=True)


# ------------------------------------------------------------------ gerador do NOC
def motor(seg, rpm_ini, rpm_fim):
    n = int(SR * seg)
    rpm = np.linspace(rpm_ini, rpm_fim, n)
    fase = np.cumsum(rpm / 60.0) / SR
    pulso = np.sin(2 * np.pi * fase) ** 16  # explosões do pistão
    corpo = passa(pulso + 0.15 * rng.standard_normal(n), 900)
    return corpo + 0.3 * np.sin(2 * np.pi * fase * 0.5)


partes = []
for (a, b, s) in [(240, 420, 0.5), (420, 120, 0.35), (260, 500, 0.5), (500, 150, 0.4), (300, 1450, 1.1), (1450, 1500, 0.9)]:
    partes.append(motor(s, a, b))
liga = np.concatenate(partes)
liga *= np.concatenate([np.full(int(SR * 1.75), 0.7), np.ones(len(liga) - int(SR * 1.75))])
gravar("gerador_liga", liga, pico=0.75)
gravar("gerador", motor(4.4, 1500, 1500), pico=0.6, ciclo=True)

# ------------------------------------------------------------------ vantagens
t = tempo(2.6)
bolhas = np.zeros_like(t)
for k in range(40):
    i = int(rng.uniform(0, 2.2) * SR)
    tt = tempo(0.06)
    f = rng.uniform(300, 700)
    bolhas[i:i + len(tt)] += np.sin(2 * np.pi * f * (1 + 4 * tt) * tt) * np.hanning(len(tt))
vapor = passa(ruido(2.6), 2500, 9000) * np.clip((t - 1.2) * 1.5, 0, 1) * np.exp(-np.clip(t - 2.0, 0, 9) * 4)
gravar("cafe", bolhas + 0.6 * vapor, pico=0.6)

notas = [523.25, 659.25, 783.99, 1046.5]
s = np.zeros(int(SR * 0.9))
for k, f in enumerate(notas):
    tt = tempo(0.5)
    v = (np.sign(np.sin(2 * np.pi * f * tt)) * 0.3 + np.sin(2 * np.pi * f * tt)) * env(len(tt), 0.005, 0.12)
    i = int(k * 0.09 * SR)
    s[i:i + len(tt)] += v
gravar("perk", s, pico=0.55)

t = tempo(1.8)
sobe = np.sin(2 * np.pi * np.cumsum(180 + 900 * (t / 1.8) ** 2) / SR) * np.clip(t / 1.4, 0, 1)
sobe *= (t < 1.45)
estalo = np.zeros_like(t)
i = int(1.45 * SR)
estalo[i:] = passa(ruido(1.8)[i:], 3000) * env(len(t) - i, 0.001, 0.08) * 2.0
gravar("retransmissor", sobe + estalo, pico=0.6)

# ------------------------------------------------------------------ chefes
t = tempo(1.2)
f = 600 + 900 * (t / 1.2) ** 1.5
gravar("pulso_aviso", np.sin(2 * np.pi * np.cumsum(f) / SR) * np.clip(t / 0.15, 0, 1)
       * (0.5 + 0.5 * (np.sin(2 * np.pi * 9 * t) > 0)), pico=0.45)

t = tempo(1.4)
pong = np.sin(2 * np.pi * np.cumsum(220 * np.exp(-t * 1.2)) / SR) * env(len(t), 0.003, 0.5)
chiado = passa(ruido(1.4), 1500, 6000) * env(len(t), 0.01, 0.3)
gravar("pulso", pong + 0.35 * chiado, pico=0.75)

t = tempo(0.7)
gravar("pisada", np.sin(2 * np.pi * np.cumsum(90 * np.exp(-t * 3)) / SR) * env(len(t), 0.002, 0.18)
       + 0.6 * passa(ruido(0.7), 400) * env(len(t), 0.001, 0.05), pico=0.85)

# ------------------------------------------------------------------ portão de enrolar
t = tempo(2.6)
s = np.zeros_like(t)
for k in range(60):
    i = int((k * 0.04 + rng.uniform(0, 0.02)) * SR)
    tt = tempo(0.05)
    v = passa(rng.standard_normal(len(tt)), 1200, 5000) * env(len(tt), 0.0005, 0.012)
    s[i:i + len(tt)] += v * rng.uniform(0.5, 1)
motorzinho = 0.3 * np.sin(2 * np.pi * 95 * t) * (1 + 0.3 * np.sin(2 * np.pi * 7 * t))
gravar("portao_enrolar", s + motorzinho * np.clip(t * 5, 0, 1) * np.clip((2.6 - t) * 5, 0, 1), pico=0.6)

# ------------------------------------------------------------------ Ping
t = tempo(0.16)
gravar("ping_tiro", np.sin(2 * np.pi * np.cumsum(1500 + 900 * t / 0.16) / SR) * env(len(t), 0.002, 0.05), pico=0.5)
