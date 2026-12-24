"""Faz os sons das pistolas de raio, a Ping & Pong do 2º turbo (dados/sons/pp_*.wav).
raio_ping / raio_pong = estalo do tiro, um agudo e um grave; salto = o raio pulando para outra criatura;
carga = as bobinas enchendo antes da Partida Relâmpago; trovao = cada raio que cai.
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


def abafado(x, n):
    return np.convolve(x, np.ones(n) / n, "same")


def ruido(t):
    return sorte.standard_normal(len(t))


def estalos(t, por_segundo, cai):
    """Faíscas soltas: pancadinhas de chiado em horas sorteadas, cada vez mais fracas."""
    s = np.zeros(len(t))
    curto = tempo(0.006)
    for quando in sorte.random(int(por_segundo * t[-1])) * t[-1]:
        i = int(quando * SR)
        n = min(len(curto), len(t) - i)
        s[i:i + n] += sorte.standard_normal(n) * np.exp(-curto[:n] * 700) * np.exp(-quando * cai)
    return grave_fora(s, 7)


def zumbido(t, tom, dentes=9):
    """Onda de arco elétrico: dente de serra áspero em volta de um tom que cai."""
    fase = np.cumsum(tom) / SR
    return sum(np.sin(2 * np.pi * fase * k) / k for k in range(1, dentes))


def raio(tom):
    """Pancada seca no peito, chicote elétrico que desce e faíscas no fim."""
    t = tempo(0.34)
    s = 1.3 * np.sin(2 * np.pi * np.cumsum(70 + 210 * np.exp(-t * 38)) / SR) * np.exp(-t * 19)
    s += 0.9 * grave_fora(ruido(t), 5) * np.exp(-t * 120)
    treme = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 95 * t + 3 * abafado(ruido(t), 60)))
    s += 0.55 * zumbido(t, tom * (0.30 + 1.5 * np.exp(-t * 26))) * np.exp(-t * 15) * treme
    s += 0.9 * estalos(t, 150, 9)
    return s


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


salvar("pp_raio_ping", raio(620), 0.80)
salvar("pp_raio_pong", raio(400), 0.80)

t = tempo(0.20)
s = 0.8 * zumbido(t, 500 + 900 * np.exp(-((t - 0.05) * 40) ** 2)) * np.exp(-t * 20)
salvar("pp_salto", s + 0.8 * grave_fora(ruido(t), 5) * np.exp(-t * 90) + 0.9 * estalos(t, 160, 10), 0.62)

# carga: o zumbido sobe, as faíscas apertam
t = tempo(0.42)
sobe = t / t[-1]
s = zumbido(t, 110 + 760 * sobe ** 2) * (0.25 + 0.75 * sobe) * np.minimum(t / 0.02, 1)
salvar("pp_carga", s + 1.1 * estalos(t, 190, 0) * sobe, 0.60)

# trovão: estalo rasgado e o corpo grave rolando
t = tempo(0.85)
rasga = grave_fora(ruido(t), 4) * np.exp(-t * 34) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 62 * t + 4 * abafado(ruido(t), 90))))
rola = abafado(ruido(t), 70) * 7.0 * np.exp(-t * 5.0) * (0.7 + 0.3 * np.sin(2 * np.pi * 11 * t))
corpo = 1.3 * np.sin(2 * np.pi * np.cumsum(46 + 120 * np.exp(-t * 14)) / SR) * np.exp(-t * 7)
salvar("pp_trovao", 1.3 * rasga + rola + corpo, 0.80)
