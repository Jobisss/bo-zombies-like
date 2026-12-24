"""Sons dos objetos que reagem (dados/sons/props): vidro, lâmpada, faísca, geladeira, impressora, alarme...
Uso: python3 ferramentas/gerar_sons_props.py   (precisa de numpy)
"""
import wave
from pathlib import Path

import numpy as np

TAXA = 22050
PASTA = Path(__file__).resolve().parent.parent / "dados" / "sons" / "props"
sorte = np.random.default_rng(24)


def tempo(s):
    return np.arange(int(TAXA * s)) / TAXA


def ruido(s, baixo, alto):
    """Chiado só entre as frequências baixo e alto."""
    n = int(TAXA * s)
    f = np.fft.rfft(sorte.standard_normal(n))
    hz = np.fft.rfftfreq(n, 1 / TAXA)
    f[(hz < baixo) | (hz > alto)] = 0
    x = np.fft.irfft(f, n)
    return x / np.abs(x).max()


def tinido(som, t0, nota, vol, queda):
    """Caquinho de vidro ou metal: três parciais que somem rápido."""
    t = tempo(len(som) / TAXA - t0)
    x = sum(v * np.exp(-queda * k * t) * np.sin(2 * np.pi * nota * k * t) for k, v in ((1, 0.6), (2.32, 0.3), (4.1, 0.15)))
    som[len(som) - len(x):] += vol * x


def gravar(nome, som, pico=0.7):
    som = som / np.abs(som).max() * pico
    fim = int(TAXA * 0.02)
    som[-fim:] *= np.linspace(1, 0, fim)
    with wave.open(str(PASTA / f"{nome}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes((som * 32767).astype("<i2").tobytes())


PASTA.mkdir(parents=True, exist_ok=True)

s = ruido(0.28, 2500, 9500) * np.exp(-tempo(0.28) * 38)
for k in range(4):
    tinido(s, 0.012 * k, sorte.uniform(2600, 4600), 0.35, 26)
gravar("vidro_trinca", s, 0.55)

s = ruido(1.1, 1500, 10000) * np.exp(-tempo(1.1) * 9)
s += 0.6 * ruido(1.1, 80, 500) * np.exp(-tempo(1.1) * 26)
for k in range(26):
    tinido(s, 0.03 + sorte.uniform(0, 1) ** 1.6 * 0.8, sorte.uniform(1900, 5600), sorte.uniform(0.12, 0.4), 20)
gravar("vidro_quebra", s, 0.8)

s = ruido(0.5, 2000, 10000) * np.exp(-tempo(0.5) * 30)
t = tempo(0.5)
s += 0.7 * np.sin(2 * np.pi * (190 * t - 160 * t * t)) * np.exp(-t * 24)
for k in range(7):
    tinido(s, 0.04 + k * 0.035, sorte.uniform(3000, 6000), 0.22, 30)
gravar("lampada_quebra", s, 0.7)

t = tempo(0.32)
estalos = (sorte.random(len(t)) > 0.985) * sorte.uniform(0.4, 1, len(t))
s = np.convolve(estalos, np.exp(-tempo(0.006) * 700), "same") * ruido(0.32, 1200, 9000)
s += 0.35 * np.sign(np.sin(2 * np.pi * 120 * t)) * (np.sin(2 * np.pi * 17 * t) > 0.1) * ruido(0.32, 300, 5000)
gravar("faisca", s * np.exp(-t * 5), 0.5)

t = tempo(0.5)
s = 0.9 * ruido(0.5, 60, 700) * np.exp(-((t - 0.05) / 0.035) ** 2) + 0.35 * ruido(0.5, 900, 4000) * np.exp(-t * 11)
s += 0.12 * np.sin(2 * np.pi * 118 * t) * np.minimum(t * 5, 1)
gravar("geladeira_abre", s, 0.55)
t = tempo(0.28)
gravar("geladeira_fecha", np.sin(2 * np.pi * 95 * t) * np.exp(-t * 26) + 0.6 * ruido(0.28, 100, 1200) * np.exp(-t * 32), 0.6)

t = tempo(1.1)
s = 0.4 * np.sin(2 * np.pi * (240 + 60 * np.sign(np.sin(2 * np.pi * 5.5 * t))) * t) * (np.sin(2 * np.pi * 5.5 * t) > -0.6)
s += 0.8 * ruido(1.1, 900, 7000) * (np.sin(2 * np.pi * 5.5 * t) ** 8)
gravar("impressora", s, 0.45)

t = tempo(1.3)
gravar("vapor", ruido(1.3, 2200, 9500) * np.minimum(t * 14, 1) * np.exp(-t * 2.2), 0.45)

t = tempo(0.42)
s = sum(v * np.sin(2 * np.pi * f * t) * np.exp(-q * t) for f, v, q in ((172, 0.8, 11), (411, 0.5, 15), (733, 0.35, 19), (1290, 0.2, 28)))
gravar("lata", s + 0.5 * ruido(0.42, 300, 5000) * np.exp(-t * 55), 0.6)
t = tempo(0.22)
gravar("papelao", ruido(0.22, 90, 1500) * np.exp(-t * 30) + 0.7 * np.sin(2 * np.pi * 130 * t) * np.exp(-t * 34), 0.55)

t = tempo(0.9)
tom = np.where(t < 0.45, 620.0, 820.0)
s = np.sign(np.sin(2 * np.pi * np.cumsum(tom) / TAXA)) * 0.4 + 0.6 * np.sin(2 * np.pi * np.cumsum(tom) / TAXA)
s *= np.minimum(np.minimum(t % 0.45, 0.45 - t % 0.45) * 60, 1)
gravar("alarme", s, 0.4)

# vaso de barro: baque oco, cacos graves e terra caindo
t = tempo(0.8)
s = 0.9 * np.sin(2 * np.pi * (210 * t - 90 * t * t)) * np.exp(-t * 26) + 0.8 * ruido(0.8, 500, 6000) * np.exp(-t * 34)
for k in range(12):
    tinido(s, 0.03 + sorte.uniform(0, 1) ** 1.5 * 0.42, sorte.uniform(700, 1900), sorte.uniform(0.15, 0.4), 34)
s += 0.18 * ruido(0.8, 1500, 7000) * np.exp(-((t - 0.3) / 0.16) ** 2)
gravar("vaso_quebra", s, 0.7)
print(sorted(p.name for p in PASTA.glob("*.wav")))
