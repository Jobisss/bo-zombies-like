#!/usr/bin/env python3
"""Gera dados/hud/gosma_tela.png: a "altura" da gosma que suja a tela (HudGosma).
R = manchas coladas nas bordas; G = pingos compridos, que o shader faz escorrer.
Uso: python3 ferramentas/gerar_gosma_tela.py"""
import math
import os
import random

import numpy as np
from PIL import Image

L, A = 960, 540
random.seed(23)
yy, xx = np.mgrid[0:A, 0:L].astype(np.float32)


def bola(campo, x, y, r, forca=1.0):
    d2 = ((xx - x) ** 2 + (yy - y) ** 2) / (r * 1.9) ** 2
    campo += forca * np.clip(1.0 - d2, 0.0, None) ** 2


manchas = np.zeros((A, L), np.float32)
pingos = np.zeros((A, L), np.float32)
# (x, y, tamanho): cantos cheios, bordas com respingos soltos; o meio fica limpo
for cx, cy, tam in [(-10, -10, 92), (L, 0, 76), (L * 0.40, -26, 58), (L * 0.70, -20, 46), (-8, A * 0.60, 50),
                    (L + 8, A * 0.52, 56), (20, A + 10, 54), (L * 0.52, A + 24, 46), (L, A + 8, 66)]:
    bola(manchas, cx, cy, tam)
    for k in range(9):  # dedos irregulares em volta
        a = random.uniform(0, math.tau)
        d = tam * random.uniform(0.75, 1.25)
        bola(manchas, cx + math.cos(a) * d * 1.25, cy + math.sin(a) * d * 0.85, tam * random.uniform(0.22, 0.45), 0.9)
    for k in range(4):  # gotinhas que voaram
        a = random.uniform(0, math.tau)
        d = tam * random.uniform(1.7, 2.3)
        bola(manchas, cx + math.cos(a) * d * 1.2, cy + math.sin(a) * d * 0.8, random.uniform(5, 11), 1.1)
    if cy < A * 0.8:
        for k in range(3):  # pingos: linha fina que termina numa gota
            px = cx + random.uniform(-0.9, 0.9) * tam
            fim = max(cy, 0) + tam * random.uniform(0.55, 1.0)
            r = random.uniform(7, 12)
            topo = fim - tam * 1.5
            for s in np.linspace(0, 1, 26):
                bola(pingos, px, topo + (fim - topo) * s, r * (0.62 if s < 0.9 else 1.0), 0.34 if s < 0.9 else 0.6)

img = np.zeros((A, L, 3), np.uint8)
img[..., 0] = (1.0 - np.exp(-manchas * 0.75)) * 255
img[..., 1] = (1.0 - np.exp(-pingos * 0.75)) * 255
saida = os.path.join(os.path.dirname(__file__), "..", "dados", "hud", "gosma_tela.png")
# meia resolução: com 8 bits por ponto, o degrau entre vizinhos fica maior e a luz sai lisa
Image.fromarray(img[::2, ::2]).save(saida)
