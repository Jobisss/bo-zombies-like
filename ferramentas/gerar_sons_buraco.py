"""Faz os sons do buraco negro da BIATRIX (dados/sons/buraco_*.wav).
abre = a bola sai e suga por 1 s; longo = o Buraco Verde, 6,2 s; estoura = silêncio curto e pancada grave.
Uso: python3 ferramentas/gerar_sons_buraco.py
"""
from pathlib import Path
import wave

import numpy as np

SR = 22050
SAIDA = Path(__file__).resolve().parent.parent / "dados" / "sons"
sorte = np.random.default_rng(11)


def faixa(n, centro, largura):
    """Chiado com o centro (Hz) mudando no tempo: ressonador de dois polos."""
    ruido = sorte.standard_normal(n)
    r = np.exp(-np.pi * largura / SR)
    a = 2 * r * np.cos(2 * np.pi * centro / SR)
    y = np.zeros(n)
    y1 = y2 = 0.0
    for i in range(n):
        v = ruido[i] + a[i] * y1 - r[i] * r[i] * y2
        y[i] = v
        y2, y1 = y1, v
    return y * (1 - r)


def nota(f):
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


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


def sucao(dura, tranco):
    n = int(SR * dura)
    t = np.arange(n) / SR
    k = t / dura
    sobe = 0.25 + 0.75 * k**1.6
    vento = faixa(n, 260 + 1900 * k**2.2, np.full(n, 260.0)) * sobe * 7
    gira = 0.65 + 0.35 * np.sin(2 * np.pi * np.cumsum(5 + 16 * k**2) / SR)
    grave = nota(46 + 34 * k**2) * 0.9 + nota(69.5 + 52 * k**2) * 0.45
    uivo = nota(190 + 560 * k**3 + 14 * np.sin(2 * np.pi * 6 * t)) * 0.16 * k
    s = (vento * gira + grave * (0.5 + 0.5 * gira) * sobe + uivo) * np.minimum(t / 0.04, 1)
    if tranco:  # o disparo: pancada oca do canhão
        s += nota(150 * np.exp(-t * 14) + 48) * np.exp(-t / 0.10) * 2.2
        s += sorte.standard_normal(n) * np.exp(-t / 0.012) * 0.9
    corte = int(SR * 0.05)
    s[-corte:] *= np.linspace(1, 0, corte) ** 0.5
    return s


def estouro():
    n = int(SR * 1.25)
    t = np.arange(n) / SR
    estalo = sorte.standard_normal(n) * np.exp(-t / 0.018) * 1.1
    grave = nota(120 * np.exp(-t * 9) + 34) * np.exp(-t / 0.34) * 1.9
    cauda = faixa(n, 900 * np.exp(-t * 3.2) + 110, np.full(n, 380.0)) * np.exp(-t / 0.30) * 9
    brilho = nota(1500 * np.exp(-t * 5) + 260) * np.exp(-t / 0.09) * 0.30
    return estalo + grave + cauda + brilho


salvar("buraco_abre", sucao(0.95, True), 0.75)
salvar("buraco_longo", sucao(6.15, True), 0.80)
salvar("buraco_estoura", estouro(), 0.92)
for a in sorted(SAIDA.glob("buraco_*.wav")):
    print(a.name, a.stat().st_size)
