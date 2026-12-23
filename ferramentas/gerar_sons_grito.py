"""Faz os sons da EscoPTa do 2º turbo (dados/sons/grito_*.wav): escopeta com voz de megafone.
tiro = pancada curta com um "PÁ!" rouco por cima; liga = microfonia, clique e um "ÊÊÊ!" (tecla G).
Uso: python3 ferramentas/gerar_sons_grito.py
"""
from pathlib import Path
import wave

import numpy as np

SR = 22050
SAIDA = Path(__file__).resolve().parent.parent / "dados" / "sons"
sorte = np.random.default_rng(13)


def nota(f):
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def ressoa(x, centro, largura):
    """Ressonador de dois polos: um formante da voz."""
    r = np.exp(-np.pi * largura / SR)
    a, b = 2 * r * np.cos(2 * np.pi * centro / SR), r * r
    y = np.zeros(len(x))
    y1 = y2 = 0.0
    for i, v in enumerate(x):
        v = v * (1 - r) + a * y1 - b * y2
        y[i] = v
        y2, y1 = y1, v
    return y


def corneta(x):
    """Som de megafone: sem grave, estourado e com a ressonância do funil."""
    x = x - np.convolve(x, np.ones(45) / 45, "same")
    x = np.tanh(x / (np.max(np.abs(x)) + 1e-9) * 5)
    return 0.5 * x + 1.6 * ressoa(x, 1450, 700) + 0.9 * ressoa(x, 2600, 900)


def voz(t, tom, formantes, rouco=0.35):
    fase = np.cumsum(tom * (1 + 0.012 * np.sin(2 * np.pi * 31 * t))) / SR
    fonte = 2 * (fase % 1) - 1 + rouco * sorte.standard_normal(len(t))
    return sum(g * ressoa(fonte, f, larg) for f, larg, g in formantes)


def salvar(nome, s, volume):
    s = np.tanh(s / np.max(np.abs(s)) * 1.7)
    s *= volume / np.max(np.abs(s))
    fim = int(SR * 0.02)
    s[-fim:] *= np.linspace(1, 0, fim)
    with wave.open(str(SAIDA / f"{nome}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((s * 32767).astype("<i2").tobytes())


A = [(780, 110, 1.0), (1250, 130, 0.8), (2650, 220, 0.4)]
E = [(480, 90, 1.0), (1950, 150, 0.8), (2700, 220, 0.5)]

n = int(SR * 0.42)
t = np.arange(n) / SR
pancada = nota(170 * np.exp(-t * 22) + 52) * np.exp(-t / 0.085) * 1.9
estalo = sorte.standard_normal(n) * (np.exp(-t / 0.010) + 0.25 * np.exp(-t / 0.07))
grito = corneta(voz(t, 250 * np.exp(-t * 1.7), A)) * np.minimum(t / 0.012, 1) * np.exp(-np.maximum(t - 0.07, 0) / 0.075)
eco = np.concatenate([np.zeros(int(SR * 0.115)), grito])[:n] * 0.28
salvar("grito_tiro", pancada + estalo + (grito + eco) * 0.62, 0.88)

n = int(SR * 1.15)
t = np.arange(n) / SR
micro = nota(1900 + 900 * np.minimum(t / 0.30, 1) + 25 * np.sin(2 * np.pi * 7 * t)) * np.minimum(t / 0.22, 1) ** 2 * (t < 0.34) * 0.30
clique = sorte.standard_normal(n) * np.exp(-np.abs(t - 0.36) / 0.004) * 0.7
s0 = int(SR * 0.38)
tv = t[: n - s0]
# três vozes juntas, desafinadas: uma torcida
coro = sum(voz(tv, f * (1 + 0.10 * np.minimum(tv / 0.2, 1)) * np.exp(-np.maximum(tv - 0.45, 0) * 0.5), E) for f in (205, 262, 311))
coro = corneta(coro) * np.minimum(tv / 0.04, 1) * np.exp(-np.maximum(tv - 0.40, 0) / 0.14)
salvar("grito_liga", micro + clique + np.concatenate([np.zeros(s0), coro]) * 0.8, 0.80)
for a in sorted(SAIDA.glob("grito_*.wav")):
    print(a.name, a.stat().st_size)
