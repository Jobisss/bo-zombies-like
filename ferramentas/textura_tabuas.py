"""Textura das tábuas das janelas (scripts/barricadas.gd): 4 madeiras, uma por faixa.

Rodar da pasta do projeto:  python ferramentas/textura_tabuas.py
Cada faixa cobre 1,8 m x 14 cm de tábua e emenda no comprimento. Estilo Cartum pintado à mão: tons chapados em manchas, veio
de tinta que engrossa e afina com um risco claro embaixo, nós, rachas e quina gasta. Os pregos, o
relevo e as pontas quebradas são da malha, não da textura.
Precisa de numpy e Pillow.
"""
import os

import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LARG, ALT, MULT = 1024, 128, 2  # desenha no dobro e reduz: linha lisa
COMP, H = 180.0, 14.0  # cm
# sombra, meio, luz e tinta de cada madeira
MADEIRAS = [
    ("#A8643A", "#CC8448", "#E9AE68", "#5A2C28"),  # pinho mel
    ("#7E4A38", "#A2624A", "#C6845E", "#44222A"),  # avermelhada
    ("#8E7460", "#B2957A", "#D4BC9C", "#4E3A3E"),  # velha, acinzentada
    ("#94582C", "#B87438", "#DDA050", "#4C2A24"),  # carvalho
]


def cor(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


def macio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ruido(rng, nx, ny, w, h):
    """Ruído de valor macio (nx por ny células), que emenda no comprimento."""
    g = rng.random((ny + 1, nx + 1))
    g[:, -1] = g[:, 0]
    u, v = np.linspace(0, nx, w, endpoint=False), np.linspace(0, ny, h, endpoint=False)
    i, j = u.astype(int), v.astype(int)
    fu, fv = u - i, v - j
    fu, fv = fu * fu * (3 - 2 * fu), (fv * fv * (3 - 2 * fv))[:, None]
    a = g[j][:, i] * (1 - fu) + g[j][:, i + 1] * fu
    b = g[j + 1][:, i] * (1 - fu) + g[j + 1][:, i + 1] * fu
    return a * (1 - fv) + b * fv


def pintar(img, c, a):
    a = np.clip(a, 0, 1)[..., None]
    return img * (1 - a) + c * a


def tabua(k):
    rng = np.random.default_rng(40 + k)
    sombra, meio, luz, tinta = [cor(c) for c in MADEIRAS[k]]
    w, h = LARG * MULT, ALT * MULT
    y, x = np.mgrid[0:h, 0:w].astype(float) + 0.5
    cx, cy = x * COMP / w, y * H / h
    # o veio corre no comprimento, ondula e desvia dos nós
    v = cy + 1.5 * (ruido(rng, 5, 1, w, h) - 0.5) + 0.7 * (ruido(rng, 16, 2, w, h) - 0.5)
    nos = [(rng.uniform(22, 78), rng.uniform(4, 10), rng.uniform(1.3, 1.9)),
           (rng.uniform(100, 160), rng.uniform(4, 10), rng.uniform(0.9, 1.5))]
    perto = np.zeros_like(cx)
    for nx, ny, r in nos:
        e = np.exp(-(((cx - nx) / (r * 5)) ** 2 + ((cy - ny) / (r * 2.4)) ** 2))
        v -= np.sign(cy - ny) * np.minimum(np.abs(cy - ny), r) * 0.8 * e
        perto = np.maximum(perto, e)
    # manchas chapadas em 3 tons, esticadas no sentido do veio
    m = 0.55 * ruido(rng, 7, 5, w, h) + 0.3 * ruido(rng, 22, 11, w, h) + 0.15 * np.sin(v * 1.7) * 0.5 + 0.075
    img = np.ones((h, w, 3)) * meio
    img = pintar(img, sombra, 0.75 * macio(0.42, 0.37, m))
    img = pintar(img, luz, 0.7 * macio(0.56, 0.61, m))
    # veios: tinta que engrossa e afina, com risco claro logo abaixo (parece entalhado)
    ns = 9
    for q in range(ns):
        alvo = (q + 0.5) * H / ns + rng.uniform(-0.45, 0.45)
        g = ruido(rng, rng.integers(5, 11), 1, w, h)
        grosso = np.clip((g - 0.3) * 0.55, 0, 0.3) * (1.35 if q % 3 == 1 else 0.8)
        d = v - alvo
        img = pintar(img, luz, 0.55 * macio(0.1, 0.03, np.abs(d - grosso - 0.1)) * (grosso > 0.03))
        img = pintar(img, tinta, 0.8 * macio(grosso + 0.05, grosso - 0.03, np.abs(d)) * (grosso > 0.02))
    # risquinhos curtos entre os veios
    for _ in range(46):
        px, py, c = rng.uniform(0, COMP), rng.uniform(0.8, H - 0.8), rng.uniform(2, 8)
        dx = (cx - px + COMP / 2) % COMP - COMP / 2
        t = np.clip(1 - (dx / c) ** 2, 0, 1)
        img = pintar(img, sombra * 0.8, 0.75 * macio(0.1, 0.04, np.abs(cy - py - 0.1 * np.sin(dx * 0.4)) + 0.1 * (1 - t)) * (t > 0))
    # nós: miolo escuro, anel claro, anéis de tinta
    for nx, ny, r in nos:
        d = np.hypot((cx - nx) / 1.45, cy - ny) + 0.05 * np.sin(3 * np.arctan2(cy - ny, cx - nx) + k)
        img = pintar(img, meio, macio(r + 0.15, r, d))
        img = pintar(img, sombra * 0.85, macio(r * 0.74, r * 0.66, d))
        img = pintar(img, tinta, 0.95 * macio(r * 0.34, r * 0.24, d))
        for ra in (0.52, 1.0):
            img = pintar(img, tinta, 0.85 * macio(0.17, 0.07, np.abs(d - r * ra)))
        img = pintar(img, luz, 0.6 * macio(0.12, 0.05, np.abs(d - r * 1.15)) * (cy > ny))
    # rachas compridas
    for ini, fim in ((rng.uniform(4, 10), rng.uniform(24, 40)), (rng.uniform(66, 90), rng.uniform(98, 125)),
                     (rng.uniform(160, 174), rng.uniform(136, 150))):
        t = (cx - ini) / (fim - ini)
        dentro = (t > 0) & (t < 1)
        larg = 0.22 * np.sqrt(np.clip(4 * t * (1 - t), 0, 1))
        yc = rng.uniform(3.5, 10.5) + 0.35 * np.sin(cx * 0.32 + k) + 0.14 * np.sin(cx * 1.1)
        img = pintar(img, luz, 0.7 * macio(0.12, 0.04, np.abs(cy - yc - larg - 0.13)) * dentro)
        img = pintar(img, tinta * 0.75, macio(larg + 0.05, larg - 0.04, np.abs(cy - yc)) * dentro * (larg > 0.02))
    # quina gasta: lascas claras irregulares em cima, sombra embaixo
    lasca = 0.35 + 0.9 * np.clip(ruido(rng, 40, 1, w, h) - 0.35, 0, 1)
    img = pintar(img, luz * 1.06, 0.8 * macio(lasca, lasca - 0.12, cy))
    lasca = 0.5 + 1.0 * np.clip(ruido(rng, 34, 1, w, h) - 0.3, 0, 1)
    img = pintar(img, sombra * 0.8, 0.8 * macio(lasca, lasca - 0.15, H - cy))
    return img


if __name__ == "__main__":
    tudo = np.clip(np.concatenate([tabua(k) for k in range(len(MADEIRAS))]), 0, 255).astype(np.uint8)
    destino = os.path.join(RAIZ, "dados", "texturas_pecas", "tabuas_janela.png")
    Image.fromarray(tudo).resize((LARG, ALT * len(MADEIRAS)), Image.LANCZOS).save(destino)
    print(destino)
