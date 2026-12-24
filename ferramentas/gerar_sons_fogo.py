"""Faz os sons do Lança-Chamas (dados/sons/fogo_*.wav e dragao_ruge.wav).
fogo_acende = o jato pegando; fogo_ronco = o jato ligado, emenda do fim para o começo; fogo_apaga = o gás
cortado; fogo_pega = alguém pegou fogo; fogo_estoura = quem morre em chamas com o dragão; dragao_ruge = a tecla G.
Uso: python3 ferramentas/gerar_sons_fogo.py
"""
from pathlib import Path
import wave

import numpy as np

SR = 22050
SAIDA = Path(__file__).resolve().parent.parent / "dados" / "sons"
sorte = np.random.default_rng(33)


def tempo(dura):
    return np.arange(int(SR * dura)) / SR


def faixa(n, baixo, alto, cor=0.5):
    """Chiado só entre duas frequências; por ser feito em ciclos inteiros, emenda no fim."""
    f = np.fft.rfftfreq(n, 1 / SR)
    peso = 1 / np.maximum(f, 20) ** cor
    peso *= 1 / (1 + (baixo / np.maximum(f, 1)) ** 4) / (1 + (f / alto) ** 4)
    s = np.fft.irfft(peso * np.exp(2j * np.pi * sorte.random(len(f))), n)
    return s / np.std(s)


def estalos(n, quantos, forca=1.0):
    """Estalinhos de lenha espalhados; dão a volta no fim, para o ronco emendar."""
    s = np.zeros(n)
    m = int(SR * 0.012)
    cai = np.exp(-np.arange(m) / SR * 420)
    for i in sorte.integers(0, n, quantos):
        s[(i + np.arange(m)) % n] += sorte.standard_normal(m) * cai * sorte.uniform(0.3, 1.0)
    return s * forca


def salvar(nome, s, volume, emenda=False):
    s = np.tanh(s / np.max(np.abs(s)) * 1.6)
    s *= volume / np.max(np.abs(s))
    if not emenda:
        fim = int(SR * 0.03)
        s[-fim:] *= np.linspace(1, 0, fim)
    with wave.open(str(SAIDA / f"{nome}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((s * 32767).astype("<i2").tobytes())


# acende: faísca, a baforada grave e o chiado abrindo
t = tempo(0.42)
n = len(t)
s = 1.6 * np.sin(2 * np.pi * np.cumsum(48 + 120 * np.exp(-t * 16)) / SR) * np.exp(-t * 9) * np.minimum(t / 0.012, 1)
s += 0.9 * faixa(n, 90, 900) * np.minimum(t / 0.05, 1) * np.exp(-t * 6)
s += 0.5 * faixa(n, 1200, 5000) * np.exp(-((t - 0.05) * 14) ** 2)
s += 1.4 * faixa(n, 2500, 9000, 0) * np.exp(-t * 220)
salvar("fogo_acende", s, 0.80)

# ronco: grave que treme, sopro no meio, chiado do gás e estalos; tudo em ciclos inteiros de 1,6 s
t = tempo(1.6)
n = len(t)
volta = 2 * np.pi * t / 1.6
treme = 1 + 0.16 * np.sin(volta * 11) + 0.12 * np.sin(volta * 19 + 1.1) + 0.10 * np.sin(volta * 29 + 2.0)
s = 1.0 * faixa(n, 60, 260) * treme + 0.75 * faixa(n, 220, 1100) * (2 - treme) + 0.28 * faixa(n, 1800, 6000, 0.2)
salvar("fogo_ronco", s + estalos(n, 26, 1.5), 0.62, True)

# apaga: o sopro murcha e o bico cospe
t = tempo(0.36)
n = len(t)
s = 0.9 * faixa(n, 120, 900) * np.exp(-t * 15) + 0.7 * faixa(n, 1500, 5500, 0.2) * np.exp(-t * 11)
s += 0.8 * faixa(n, 300, 1600) * np.exp(-((t - 0.17) * 42) ** 2) + 0.5 * faixa(n, 300, 1600) * np.exp(-((t - 0.26) * 55) ** 2)
salvar("fogo_apaga", s, 0.60)

# pega: um "fuf" curto com crepitar
t = tempo(0.34)
n = len(t)
s = 1.1 * faixa(n, 140, 900) * np.exp(-((t - 0.05) * 22) ** 2) + 0.4 * faixa(n, 1500, 5000) * np.exp(-t * 13)
salvar("fogo_pega", s + estalos(n, 16, 1.6) * np.exp(-t * 4), 0.62)

# estoura: pancada no peito, bola de fogo subindo e brasas
t = tempo(0.80)
n = len(t)
s = 2.0 * np.sin(2 * np.pi * np.cumsum(38 + 150 * np.exp(-t * 20)) / SR) * np.exp(-t * 7)
s += 1.5 * faixa(n, 60, 700) * np.exp(-t * 6.5) * np.minimum(t / 0.01, 1)
s += 0.8 * faixa(n, 1500, 7000, 0.2) * np.exp(-t * 28)
salvar("fogo_estoura", s + estalos(n, 44, 1.3) * np.exp(-t * 3), 0.80)

# ruge: garganta de bicho grande (pulsos graves tremidos por três formantes) com o fogo junto no fim
t = tempo(1.25)
n = len(t)
tom = 62 + 46 * np.exp(-((t - 0.30) * 3.6) ** 2) - 14 * t
tom *= 1 + 0.05 * faixa(n, 1, 24)
fase = np.cumsum(tom) / SR
garganta = sum(np.sin(2 * np.pi * fase * k + k * k) / k ** 0.6 for k in range(1, 34))
garganta *= 0.60 + 0.40 * np.sin(2 * np.pi * np.cumsum(27 + 9 * np.sin(t * 7)) / SR)
garganta += 5.0 * faixa(n, 150, 2200) * 0.6
esp = np.fft.rfft(garganta)
f = np.fft.rfftfreq(n, 1 / SR)
esp *= 0.25 + sum(g * np.exp(-((f - c) / l) ** 2) for c, l, g in ((210, 110, 1.7), (640, 180, 1.5), (1450, 360, 0.8)))
s = np.fft.irfft(esp, n)
s /= np.std(s)
abre = np.minimum(t / 0.09, 1) * np.where(t < 0.62, 1, np.exp(-(t - 0.62) * 5.0))
s = s * abre + 0.7 * faixa(n, 90, 900) * np.minimum(t / 0.5, 1) ** 2 * np.exp(-np.maximum(t - 0.7, 0) * 5)
salvar("dragao_ruge", s, 0.80)
