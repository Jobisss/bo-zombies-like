"""Desenha o relevo do fogo do lança-chamas (dados/efeitos/fogo.png). O shader (scripts/fogo.gd) corta
o relevo em faixas chapadas: miolo creme, amarelo, laranja, vermelho e a borda de nanquim.
Vermelho = 4 bolas de fogo (2 x 2); verde = ruído que emenda dos quatro lados, para as labaredas.
Uso: python3 ferramentas/gerar_textura_fogo.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

N = 128  # lado de cada bola
S = 3    # folga para suavizar
sorte = np.random.default_rng(12)


def ruido(lado, celulas):
    """Ruído de valor macio que emenda nas bordas, de 0 a 1."""
    g = sorte.random((celulas, celulas))
    x = np.arange(lado) / lado * celulas
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    j = (i + 1) % celulas
    linha = lambda a: a[:, i] * (1 - f) + a[:, j] * f
    return linha(g[i]) * (1 - f)[:, None] + linha(g[j]) * f[:, None]


def bola():
    """Bola de fogo de gibi: gomos redondos em volta e línguas que saem girando para um lado."""
    n = N * S
    y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    torce = ruido(n, 4) - 0.5
    r = np.hypot(x, y)
    a = np.arctan2(y, x) + r * 1.1 + torce * 0.9
    pontas = 7
    fase = sorte.random() * 6.28
    # dente de serra redondo: sobe devagar e volta de repente, como língua de fogo
    k = ((a + fase) / (2 * np.pi) * pontas) % 1.0
    lingua = np.where(k < 0.78, k / 0.78, (1 - k) / 0.22) ** 1.4
    peso = 0.75 + 0.5 * sorte.random(pontas)
    qual = (np.floor((a + fase) / (2 * np.pi) * pontas) % pontas).astype(int)
    beira = 0.60 + 0.30 * lingua * peso[qual]
    v = 1 - r / beira
    v += (ruido(n, 6) - 0.5) * 0.34 * np.clip(1 - r, 0, 1)
    v[r > 0.97] = 0
    return np.clip(v, 0, 1)


vermelho = np.block([[bola(), bola()], [bola(), bola()]])
verde = ruido(N * 2 * S, 5) * 0.62 + ruido(N * 2 * S, 11) * 0.38
canais = [vermelho, verde, np.zeros_like(verde)]
img = Image.merge("RGB", [Image.fromarray((c * 255).astype(np.uint8)).resize((N * 2, N * 2), Image.LANCZOS) for c in canais])
saida = Path(__file__).resolve().parent.parent / "dados" / "efeitos" / "fogo.png"
img.save(saida)
print(saida, saida.stat().st_size)
