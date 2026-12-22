"""Textura das tábuas das janelas (scripts/barricadas.gd): 4 tábuas diferentes, uma por faixa.

Rodar da pasta do projeto:  python ferramentas/textura_tabuas.py
Cada faixa cobre a tábua inteira (cerca de 1,8 m x 7,5 cm), com veio, nó, racha e dois pregos em
cada ponta. Estilo Cartum: contorno escuro na borda e brilho na quina de cima.
Precisa de numpy e Pillow.
"""
import os

import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LARG, ALT, FAIXAS = 1024, 64, 4
CM_X, CM_Y = 180.0 / LARG, 7.5 / ALT  # tamanho de 1 pixel em cm (o pixel não é quadrado)
BASES = ["#C08A58", "#B07C4C", "#CB9A68", "#A87650"]
VEIO, TINTA = np.array([112, 70, 46.0]), np.array([58, 36, 40.0])


def cor(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


def macio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tabua(semente):
    rng = np.random.default_rng(semente)
    y, x = np.mgrid[0:ALT, 0:LARG].astype(float) + 0.5
    cx, cy = x * CM_X, y * CM_Y
    img = np.ones((ALT, LARG, 3)) * cor(BASES[semente % 4])
    # nós da madeira: os veios desviam em volta deles
    nos = [(rng.uniform(25, 155), rng.uniform(2.4, 5.1), rng.uniform(0.5, 0.8)) for _ in range(2)]
    desvio = np.zeros_like(cx)
    for nx, ny, r in nos:
        desvio += (cy - ny) * -0.75 * np.exp(-(((cx - nx) / (r * 6)) ** 2 + ((cy - ny) / (r * 2.2)) ** 2))
    onda = 0.25 * np.sin(cx * 0.06 + rng.uniform(0, 6)) + 0.12 * np.sin(cx * 0.17 + rng.uniform(0, 6))
    v = cy + desvio + onda
    # faixas largas claras e escuras, depois linhas finas de veio que somem e voltam
    img *= (1 + 0.07 * np.sin(v * 2.1 + rng.uniform(0, 6)))[..., None]
    for k in range(9):
        alvo = 0.5 + k * 0.82 + rng.uniform(-0.2, 0.2)
        forca = 0.35 + 0.35 * np.sin(cx * rng.uniform(0.04, 0.1) + rng.uniform(0, 6))
        a = (1 - macio(0.05, 0.16, np.abs(v - alvo))) * np.clip(forca, 0, 0.7)
        img = img * (1 - a[..., None]) + VEIO * a[..., None]
    for nx, ny, r in nos:
        d = np.hypot((cx - nx) / 1.5, cy - ny)
        a = 0.75 * (1 - macio(r * 0.55, r * 0.75, d)) + 0.55 * (1 - macio(0.05, 0.16, np.abs(d - r)))
        a = np.clip(a, 0, 0.85)[..., None]
        img = img * (1 - a) + VEIO * 0.8 * a
    # racha comprida saindo de uma das pontas
    lado = rng.choice([0, 1])
    fim = rng.uniform(16, 34)
    dist = cx if lado == 0 else 180 - cx
    linha = rng.uniform(2.6, 4.9) + 0.22 * np.sin(cx * 0.5) + 0.1 * np.sin(cx * 1.7)
    grossa = 0.2 * np.clip(1 - dist / fim, 0, 1)
    a = (1 - macio(grossa * 0.6, grossa + 0.06, np.abs(cy - linha))) * (dist < fim)
    img = img * (1 - a[..., None]) + TINTA * a[..., None]
    # quina: brilho em cima, sombra embaixo e contorno escuro na borda
    borda = np.minimum(np.minimum(cy, 7.5 - cy), np.minimum(cx, 180 - cx))
    a = 0.45 * macio(0.3, 0.45, cy) * (1 - macio(0.7, 0.95, cy))
    img = img * (1 - a[..., None]) + np.array([255, 226, 178.0]) * a[..., None]
    img *= (1 - 0.22 * macio(6.0, 7.1, cy))[..., None]
    a = 0.8 * (1 - macio(0.12, 0.26, borda))
    img = img * (1 - a[..., None]) + TINTA * a[..., None]
    # dois pregos em cada ponta: sombra, contorno, cabeça e brilho
    for px in (6.0, 174.0):
        for py, dx in ((2.1, -1.0), (5.3, 1.1)):
            qx, qy = px + dx, py + rng.uniform(-0.2, 0.2)
            for ox, oy, r, c, f in ((0.25, 0.4, 0.85, TINTA, 0.5), (0, 0, 0.8, TINTA, 1.0),
                                    (0, 0, 0.6, np.array([176, 172, 188.0]), 1.0),
                                    (-0.14, -0.16, 0.25, np.array([232, 230, 240.0]), 1.0)):
                d = np.hypot(cx - qx - ox, cy - qy - oy)
                a = f * (1 - macio(r - 0.09, r + 0.09, d))[..., None]
                img = img * (1 - a) + c * a
    return img


if __name__ == "__main__":
    tudo = np.concatenate([tabua(k) for k in range(FAIXAS)])
    destino = os.path.join(RAIZ, "dados", "texturas_pecas", "tabuas_janela.png")
    Image.fromarray(np.clip(tudo, 0, 255).astype(np.uint8)).save(destino)
    print(destino)
