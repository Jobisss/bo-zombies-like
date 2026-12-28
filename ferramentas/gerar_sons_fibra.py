"""Faz os sons da Fibra Laser (dados/sons).
laser_liga = a caneta acendendo; laser_corta = o Corte Real passando por uma criatura ou objeto;
fibra_chia = o feixe comum queimando a pele. O zumbido contínuo é o fibra_zumbido.wav, que já existia.
Uso: python3 ferramentas/gerar_sons_fibra.py
"""
from pathlib import Path
import wave

import numpy as np

SR = 22050
SAIDA = Path(__file__).resolve().parent.parent / "dados" / "sons"
sorte = np.random.default_rng(28)


def tempo(dura):
    return np.arange(int(SR * dura)) / SR


def abafado(x, n):
    return np.convolve(x, np.ones(n) / n, "same")


def agudo(x, n):
    return x - abafado(x, n)


def ruido(t):
    return sorte.standard_normal(len(t))


def tom(t, freq, harmonicos=5):
    fase = 2 * np.pi * np.cumsum(freq * np.ones(len(t))) / SR
    return sum(np.sin(fase * k) / k for k in range(1, harmonicos + 1))


def salvar(nome, s, volume):
    s = np.tanh(s / np.max(np.abs(s)) * 1.6)
    s *= volume / np.max(np.abs(s))
    fim = int(SR * 0.02)
    s[-fim:] *= np.linspace(1, 0, fim)
    with wave.open(str(SAIDA / f"{nome}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((s * 32767).astype("<i2").tobytes())


# acende: estalo, o tom sobe e assenta com um tremidinho
t = tempo(0.30)
sobe = 260 + 640 * (1 - np.exp(-t * 26)) + 14 * np.sin(2 * np.pi * 31 * t)
s = 0.7 * tom(t, sobe) * np.minimum(t / 0.004, 1) * np.exp(-t * 9)
s += 0.8 * agudo(ruido(t), 4) * np.exp(-t * 130)
s += 0.5 * np.sin(2 * np.pi * np.cumsum(90 + 160 * np.exp(-t * 40)) / SR) * np.exp(-t * 18)
salvar("laser_liga", s, 0.62)

# corta: lâmina de luz que desce rasgando, chiado de brasa e uma pancada mole no fim
t = tempo(0.42)
rasga = 0.75 * tom(t, 240 + 1900 * np.exp(-t * 17), 4) * np.exp(-t * 13)
brasa = agudo(ruido(t), 5) * (np.exp(-t * 32) + 0.34 * np.exp(-t * 7) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 43 * t + 3 * abafado(ruido(t), 80)))))
baque = 1.1 * np.sin(2 * np.pi * np.cumsum(55 + 120 * np.exp(-np.maximum(t - 0.05, 0) * 30)) / SR) * np.exp(-np.maximum(t - 0.05, 0) * 17) * (t > 0.05)
salvar("laser_corta", rasga + 1.1 * brasa + baque, 0.78)

# chia: óleo na frigideira
t = tempo(0.24)
bolhas = np.zeros(len(t))
for quando in sorte.random(26) * 0.2:
    i = int(quando * SR)
    n = min(int(SR * 0.008), len(t) - i)
    bolhas[i:i + n] += sorte.standard_normal(n) * np.exp(-np.arange(n) / SR * 600) * sorte.uniform(0.5, 1.5)
s = 0.5 * agudo(ruido(t), 6) * np.minimum(t / 0.02, 1) * np.exp(-t * 11) + agudo(bolhas, 5)
salvar("fibra_chia", s, 0.42)
