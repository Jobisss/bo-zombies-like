"""Sons da compra das vantagens (perks), sintetizados aqui (sem gravação de fora). Uso:
    python ferramentas/gerar_sons_perks.py
Saem em dados/sons/cenas/*.ogg (SonsCenas toca pelo nome). Precisa de numpy, scipy e ffmpeg.
  perk_baixa    a máquina "baixa" o item: bipes de modem subindo e um tump quando ele sai
  perk_gole     três goles (Café Coado)
  perk_lata     lata abrindo com gás e dois goles (Banda Larga)
  perk_escudo   placa batendo no peito, com brilho metálico (Fibra Blindada)
  perk_relogio  dois cliques e um tinido (Ping Baixo)
  perk_cola     tapa do adesivo colando no HUD
"""
import subprocess
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

DEST = Path(__file__).resolve().parent.parent / "dados" / "sons" / "cenas"
SR = 32000
rng = np.random.default_rng(41)


def tempo(seg):
    return np.arange(int(SR * seg)) / SR


def faixa(x, a, b):
    return sosfilt(butter(2, [a, b], "bandpass", fs=SR, output="sos"), x)


def queda(t, ataque, tau):
    return np.minimum(1, t / ataque) * np.exp(-t / tau)


def por(s, onde, x):
    i = int(onde * SR)
    n = min(len(x), len(s) - i)
    s[i:i + n] += x[:n]


def gravar(nome, s, pico):
    s = s / np.abs(s).max() * pico
    s[-200:] *= np.linspace(1, 0, 200)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", str(DEST / f"{nome}.ogg")], input=s.astype("<f4").tobytes(), check=True)
    print(nome, round(len(s) / SR, 2), "s")


def gole():
    t = tempo(0.16)
    f = 190 + 260 * (t / 0.16) ** 2
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.hanning(len(t)) + 0.15 * faixa(rng.standard_normal(len(t)), 300, 1200) * np.hanning(len(t))


def clique(f=2600):
    t = tempo(0.05)
    return np.sin(2 * np.pi * f * t) * queda(t, 0.0005, 0.006) + 0.6 * faixa(rng.standard_normal(len(t)), 1500, 7000) * queda(t, 0.0005, 0.005)


s = np.zeros(int(SR * 0.75))
for k, f in enumerate([520, 660, 590, 780, 700, 930, 1180]):
    t = tempo(0.055)
    por(s, k * 0.062, np.sign(np.sin(2 * np.pi * f * t)) * 0.25 * np.hanning(len(t)) + 0.4 * np.sin(2 * np.pi * f * t) * np.hanning(len(t)))
t = tempo(0.25)
por(s, 0.45, 1.1 * np.sin(2 * np.pi * np.cumsum(240 * np.exp(-t * 9) + 70) / SR) * queda(t, 0.002, 0.06))
gravar("perk_baixa", s, 0.5)

s = np.zeros(int(SR * 0.75))
for k in range(3):
    por(s, 0.05 + k * 0.2, gole() * (1 - 0.15 * k))
gravar("perk_gole", s, 0.75)

s = np.zeros(int(SR * 0.8))
por(s, 0.0, 1.2 * clique(1900))
t = tempo(0.3)
por(s, 0.02, 0.8 * faixa(rng.standard_normal(len(t)), 3000, 11000) * queda(t, 0.004, 0.07))
por(s, 0.3, gole())
por(s, 0.5, gole() * 0.85)
gravar("perk_lata", s, 0.7)

s = np.zeros(int(SR * 0.95))
t = tempo(0.55)
batida = np.sin(2 * np.pi * np.cumsum(150 * np.exp(-t * 14) + 60) / SR) * queda(t, 0.002, 0.08)
metal = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in [(840, .35, .16), (1420, .25, .12), (2310, .18, .09), (3370, .1, .06)])
por(s, 0.33, batida + 0.7 * metal)
gravar("perk_escudo", s, 0.75)

s = np.zeros(int(SR * 0.95))
por(s, 0.10, clique())
por(s, 0.30, clique(3000))
t = tempo(0.5)
por(s, 0.42, 0.5 * (np.sin(2 * np.pi * 2093 * t) + 0.5 * np.sin(2 * np.pi * 4186 * t)) * queda(t, 0.002, 0.13))
gravar("perk_relogio", s, 0.6)

t = tempo(0.16)
gravar("perk_cola", faixa(rng.standard_normal(len(t)), 500, 5000) * queda(t, 0.001, 0.014)
       + 0.8 * np.sin(2 * np.pi * 170 * t) * queda(t, 0.001, 0.03), 0.65)
