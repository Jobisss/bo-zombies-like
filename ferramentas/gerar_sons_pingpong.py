"""Faz os sons da Ping & Pong do 2º turbo (dados/sons/pp_*.wav).
ping / pong = raquetada com a bolinha oca, uma aguda e uma grave; quica = a bolinha batendo na
criatura; apito = o juiz começa a Partida Relâmpago; ponto = fim da partida (sino e plateia).
Uso: python3 ferramentas/gerar_sons_pingpong.py
"""
from pathlib import Path
import wave

import numpy as np

SR = 22050
SAIDA = Path(__file__).resolve().parent.parent / "dados" / "sons"
sorte = np.random.default_rng(21)


def tempo(dura):
    return np.arange(int(SR * dura)) / SR


def grave_fora(x, n):
    return x - np.convolve(x, np.ones(n) / n, "same")


def bolinha(dura, tom, cai):
    """Casca oca: três modos que somem rápido, o tom desce um fio no começo."""
    t = tempo(dura)
    f = tom * (1 + 0.10 * np.exp(-t * 140))
    s = np.zeros(len(t))
    for vezes, forca, some in ((1.0, 1.0, 1.0), (1.63, 0.45, 1.6), (2.42, 0.22, 2.4)):
        s += forca * np.sin(2 * np.pi * np.cumsum(f * vezes) / SR) * np.exp(-t * cai * some)
    return s


def raquetada(tom):
    """Pancada da arma por baixo, madeira e borracha no meio e o "toc" da bolinha por cima."""
    t = tempo(0.26)
    s = 1.0 * bolinha(0.26, tom, 34)
    s += 0.9 * np.sin(2 * np.pi * np.cumsum(95 + 190 * np.exp(-t * 42)) / SR) * np.exp(-t * 21)
    s += 0.5 * np.sin(2 * np.pi * 430 * t) * np.exp(-t * 60)
    estalo = grave_fora(sorte.standard_normal(len(t)), 9)
    s += 0.75 * estalo * np.exp(-t * 190) + 0.14 * estalo * np.exp(-t * 26)
    return s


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


salvar("pp_ping", raquetada(1180), 0.80)
salvar("pp_pong", raquetada(820), 0.80)
t = tempo(0.13)
salvar("pp_quica", bolinha(0.13, 1420, 46) + 0.35 * grave_fora(sorte.standard_normal(len(t)), 7) * np.exp(-t * 160), 0.62)

# apito com a bolinha de cortiça tremendo dentro, e a plateia respirando junto
t = tempo(0.62)
abre = np.minimum(t / 0.012, 1) * np.where(t < 0.13, 1, np.where(t < 0.19, 0, np.minimum((t - 0.19) / 0.012, 1))) * np.clip((0.60 - t) / 0.05, 0, 1)
treme = 0.62 + 0.38 * np.sign(np.sin(2 * np.pi * 34 * t))
f = 2350 + 90 * np.sin(2 * np.pi * 34 * t)
s = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.6 * np.sin(2 * np.pi * np.cumsum(f * 1.19) / SR)) * treme
s += 0.35 * grave_fora(sorte.standard_normal(len(t)), 5)
salvar("pp_apito", s * abre, 0.55)

# ponto: pancada, duas batidas de sino e a plateia
t = tempo(1.25)
s = 1.2 * np.sin(2 * np.pi * np.cumsum(60 + 170 * np.exp(-t * 18)) / SR) * np.exp(-t * 8)
for quando in (0.0, 0.16):
    a = np.clip(t - quando, 0, None)
    vivo = t >= quando
    for f, g in ((1046.5, 0.7), (1318.5, 0.5), (1568.0, 0.45), (2790.0, 0.18)):
        s += vivo * g * np.sin(2 * np.pi * f * a) * np.exp(-a * 6.5)
ruido = np.convolve(grave_fora(sorte.standard_normal(len(t)), 25), np.ones(4) / 4, "same")
palmas = 0.55 + 0.45 * np.convolve(sorte.random(len(t)) > 0.996, np.exp(-tempo(0.02) * 220), "same").clip(0, 1)
s += 0.9 * ruido * palmas * np.minimum(t / 0.12, 1) * np.clip((1.22 - t) / 0.7, 0, 1)
salvar("pp_ponto", s, 0.70)
