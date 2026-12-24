"""Faz os sons da Xícara Escaldante (dados/sons/cafe_*.wav): quebra = louça estilhaçando no café,
escorrega = apito de desenho animado com o baque da queda, ligou = a cafeína batendo, onda = a Onda de Café.
Uso: python3 ferramentas/gerar_sons_cafe.py
"""
from pathlib import Path
import wave

import numpy as np

SR = 22050
SAIDA = Path(__file__).resolve().parent.parent / "dados" / "sons"
sorte = np.random.default_rng(9)


def tempo(dura):
    return np.arange(int(SR * dura)) / SR


def abafado(x, n):
    return np.convolve(x, np.ones(n) / n, "same")


def ruido(t):
    return sorte.standard_normal(len(t))


def tom(freq):
    return np.sin(2 * np.pi * np.cumsum(freq) / SR)


def salvar(nome, s, volume):
    s = np.tanh(s / np.max(np.abs(s)) * 1.5)
    s *= volume / np.max(np.abs(s))
    fim = int(SR * 0.02)
    s[-fim:] *= np.linspace(1, 0, fim)
    with wave.open(str(SAIDA / f"{nome}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((s * 32767).astype("<i2").tobytes())


# louça: pancada seca, cacos tilintando em horas sorteadas e o chiado do café quente
t = tempo(0.75)
s = 1.1 * tom(150 + 260 * np.exp(-t * 60)) * np.exp(-t * 26)
r = ruido(t)
s += 0.9 * (r - abafado(r, 5)) * np.exp(-t * 55)
for k in range(13):
    i = int((0.004 + 0.34 * sorte.random() ** 1.7) * SR)
    q = t[: len(t) - i]
    f = 1900 + 4200 * sorte.random()
    s[i:] += (0.42 if k < 5 else 0.22) * (np.sin(2 * np.pi * f * q) + 0.5 * np.sin(2 * np.pi * f * 1.53 * q)) * np.exp(-q * (30 + 30 * sorte.random()))
s += 1.5 * abafado(ruido(t), 6) * np.exp(-((t - 0.09) * 11) ** 2)
s += 0.30 * (r - abafado(r, 3)) * np.minimum(t / 0.1, 1) * np.exp(-t * 5)
salvar("cafe_quebra", s, 0.78)

# escorregão: o apito sobe depressa, despenca e termina num baque
t = tempo(0.62)
f = np.where(t < 0.11, 620 + 9000 * t, 1610 * np.exp(-(t - 0.11) * 3.4))
s = 0.55 * tom(f * (1 + 0.012 * np.sin(2 * np.pi * 26 * t))) * np.minimum(t / 0.01, 1) * (t < 0.42) * np.clip((0.42 - t) / 0.03, 0, 1)
b = np.maximum(t - 0.40, 0)
s += (t > 0.40) * (1.5 * np.sin(2 * np.pi * (62 * b + 3.2 * (1 - np.exp(-b * 40)))) * np.exp(-b * 24) + 0.5 * abafado(ruido(t), 9) * np.exp(-b * 45))
salvar("cafe_escorrega", s, 0.62)

# cafeína: coração acelerando e um brilho subindo
t = tempo(0.70)
s = np.zeros(len(t))
for quando in (0.0, 0.14, 0.26, 0.36, 0.44):
    q = np.maximum(t - quando, 0)
    s += (t >= quando) * 1.2 * np.sin(2 * np.pi * (58 * q + 2.2 * (1 - np.exp(-q * 50)))) * np.exp(-q * 26)
for k, nota in enumerate((523, 659, 784, 1047, 1319)):
    q = np.maximum(t - 0.30 - 0.05 * k, 0)
    s += (q > 0) * 0.34 * (np.sin(2 * np.pi * nota * q) + 0.35 * np.sin(4 * np.pi * nota * q)) * np.exp(-q * 11)
salvar("cafe_ligou", s, 0.70)

# onda: rugido que cresce, passa e quebra
t = tempo(1.55)
corpo = np.minimum(t / 0.22, 1) * np.exp(-np.maximum(t - 1.0, 0) * 5)
s = 9.0 * abafado(ruido(t), 60) * corpo * (0.75 + 0.25 * np.sin(2 * np.pi * 5.5 * t))
s += 1.9 * abafado(ruido(t), 9) * corpo * (0.5 + 0.5 * t / t[-1])
s += 0.8 * tom(48 + 26 * np.exp(-t * 2)) * corpo
s += 1.6 * abafado(ruido(t), 4) * np.exp(-((t - 1.05) * 8) ** 2)
salvar("cafe_onda", s, 0.80)
