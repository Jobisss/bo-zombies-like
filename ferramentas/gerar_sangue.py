"""Gera o atlas das manchas de sangue: dados/sangue/manchas.png (4 x 4 células de 128 px).

Rodar da pasta do projeto:  python ferramentas/gerar_sangue.py
Precisa do Pillow e do numpy (pip install pillow numpy).

A cor de verdade vem do jogo (shader de scripts/sangue.gd). A imagem só guarda a forma:
  R = sombra (1 = miolo, mais escuro = borda de desenho)
  G = brilho molhado (a bolinha clara de desenho animado)
  A = forma (o shader corta em 0.5, por isso a borda é suave aqui)

Células (sempre com o "rastro" apontando para +X, o jogo gira para a direção do tiro):
  0 a 5   respingo direcional: poça na esquerda e jatos com gotas indo para a direita
  6 a 9   poça redonda e torta
  10 a 15 gotinhas soltas
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "dados", "sangue", "manchas.png")
CEL = 128
SS = 4  # desenha 4x maior e reduz: borda lisa
G = CEL * SS


def bolha(d, cx, cy, r, n=7, torto=0.28):
    """Uma bolha torta: um círculo no meio e vários em volta."""
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    for i in range(n):
        a = i / n * math.tau + random.uniform(-0.3, 0.3)
        rr = r * random.uniform(0.45, 0.75)
        dist = r * random.uniform(0.35, 0.35 + torto)
        x, y = cx + math.cos(a) * dist, cy + math.sin(a) * dist
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=255)


def jato(d, x0, y0, ang, comp, r0):
    """Jato afinando, terminando numa gota."""
    passos = 40
    x, y = x0, y0
    for i in range(passos):
        t = i / passos
        r = r0 * (1.0 - 0.75 * t)
        x = x0 + math.cos(ang) * comp * t
        y = y0 + math.sin(ang) * comp * t + math.sin(t * 5.0) * r0 * 0.15
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    rg = r0 * random.uniform(0.6, 0.95)
    d.ellipse([x - rg, y - rg, x + rg, y + rg], fill=255)
    return x, y, rg


def gota(d, x, y, r):
    d.ellipse([x - r, y - r, x + r, y + r], fill=255)


def direcional(d):
    cx, cy = G * random.uniform(0.27, 0.33), G * 0.5
    r = G * random.uniform(0.15, 0.19)
    bolha(d, cx, cy, r, n=8)
    brilhos = [(cx - r * 0.35, cy - r * 0.35, r * 0.22)]
    for _ in range(random.randint(4, 6)):
        ang = random.uniform(-0.42, 0.42)
        comp = G * random.uniform(0.25, 0.52)
        jato(d, cx + math.cos(ang) * r * 0.6, cy + math.sin(ang) * r * 0.6, ang, comp, G * random.uniform(0.025, 0.045))
    for _ in range(random.randint(8, 14)):
        ang = random.uniform(-0.55, 0.55)
        dist = r + G * random.uniform(0.1, 0.5)
        x = cx + math.cos(ang) * dist
        y = cy + math.sin(ang) * dist
        if x < G * 0.95:
            gota(d, x, y, G * random.uniform(0.008, 0.025))
    # algumas para trás (entrada da bala)
    for _ in range(random.randint(2, 4)):
        ang = math.pi + random.uniform(-0.8, 0.8)
        dist = r + G * random.uniform(0.02, 0.1)
        gota(d, cx + math.cos(ang) * dist, cy + math.sin(ang) * dist, G * random.uniform(0.008, 0.018))
    return brilhos


def redonda(d):
    cx, cy = G * 0.5, G * 0.5
    r = G * random.uniform(0.25, 0.3)
    bolha(d, cx, cy, r, n=random.randint(8, 11), torto=0.4)
    for _ in range(random.randint(5, 9)):
        a = random.uniform(0, math.tau)
        dist = r * random.uniform(1.25, 1.55)
        gota(d, cx + math.cos(a) * dist, cy + math.sin(a) * dist, G * random.uniform(0.01, 0.03))
    return [(cx - r * 0.4, cy - r * 0.4, r * 0.2), (cx - r * 0.1, cy - r * 0.6, r * 0.08)]


def gotinhas(d):
    brilhos = []
    for _ in range(random.randint(3, 7)):
        x = G * random.uniform(0.2, 0.8)
        y = G * random.uniform(0.25, 0.75)
        r = G * random.uniform(0.03, 0.09)
        gota(d, x, y, r)
        if random.random() < 0.6:
            jato(d, x, y, random.uniform(-0.3, 0.3), r * random.uniform(1.5, 3.0), r * 0.5)
        if r > G * 0.05:
            brilhos.append((x - r * 0.35, y - r * 0.35, r * 0.25))
    return brilhos


def celula(tipo):
    m = Image.new("L", (G, G), 0)
    d = ImageDraw.Draw(m)
    brilhos = {"dir": direcional, "red": redonda, "got": gotinhas}[tipo](d)
    # nada encosta na borda da célula (sem vazar para a vizinha)
    borda = Image.new("L", (G, G), 0)
    ImageDraw.Draw(borda).rectangle([G * 0.03, G * 0.03, G * 0.97, G * 0.97], fill=255)
    m = Image.fromarray(np.minimum(np.array(m), np.array(borda)))
    miolo = m.filter(ImageFilter.MinFilter(int(SS * 3) * 2 + 1))
    b = Image.new("L", (G, G), 0)
    db = ImageDraw.Draw(b)
    for x, y, r in brilhos:
        db.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=255)
    b = Image.fromarray(np.minimum(np.array(b), np.array(miolo)))
    pequeno = lambda im: im.resize((CEL, CEL), Image.LANCZOS)
    a = pequeno(m)
    mi = np.array(pequeno(miolo)).astype(np.float32) / 255.0
    sombra = (0.62 + 0.38 * mi) * 255.0
    return a, Image.fromarray(sombra.astype(np.uint8)), pequeno(b)


def main():
    random.seed(7)
    tipos = ["dir"] * 6 + ["red"] * 4 + ["got"] * 6
    atlas = Image.new("RGBA", (CEL * 4, CEL * 4), (0, 0, 0, 0))
    for i, t in enumerate(tipos):
        a, r, g = celula(t)
        cel = Image.merge("RGBA", (r, g, Image.new("L", (CEL, CEL), 0), a))
        atlas.paste(cel, ((i % 4) * CEL, (i // 4) * CEL))
    os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
    atlas.save(SAIDA, optimize=True)
    print("salvo", SAIDA)


if __name__ == "__main__":
    main()
