"""Desenho das luminárias e das rachaduras do vidro, no estilo Cartum do mapa.
Uso: python3 ferramentas/textura_luminaria.py  (grava em dados/texturas_pecas/)
  luminaria.png    difusor da luminária quadrada: dois tubos acesos, refletor e grade
  vidro_trinca.png rachadura em estrela (branca, com transparência)
  vista_rua.png    rua de noite atrás da porta de vidro da Recepção
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

PASTA = Path(__file__).resolve().parent.parent / "dados" / "texturas_pecas"
TINTA = (42, 27, 46)


def luminaria(t=256):
    e = 2
    im = Image.new("RGB", (t * e, t * e), (255, 226, 168))
    d = ImageDraw.Draw(im)
    # refletor: mais claro perto dos tubos
    brilho = Image.new("L", im.size, 0)
    b = ImageDraw.Draw(brilho)
    for x in (0.3, 0.7):
        b.rounded_rectangle([int((x - 0.16) * t * e), int(0.06 * t * e), int((x + 0.16) * t * e), int(0.94 * t * e)], 40, fill=255)
    brilho = brilho.filter(ImageFilter.GaussianBlur(26))
    im.paste(Image.new("RGB", im.size, (255, 246, 218)), mask=brilho)
    d = ImageDraw.Draw(im)
    for x in (0.3, 0.7):
        cx = x * t * e
        d.rounded_rectangle([cx - 26, 0.07 * t * e, cx + 26, 0.93 * t * e], 24, fill=(255, 255, 250), outline=(244, 190, 112), width=5)
        for y in (0.07, 0.93):  # soquetes
            d.rectangle([cx - 30, y * t * e - 14, cx + 30, y * t * e + 14], fill=(190, 160, 150), outline=TINTA, width=5)
    # grade do difusor e moldura de tinta
    for k in (1, 2, 3):
        p = k * t * e // 4
        d.line([0, p, t * e, p], fill=(226, 176, 120), width=5)
    d.line([t * e // 2, 0, t * e // 2, t * e], fill=(206, 150, 104), width=8)
    d.rectangle([0, 0, t * e - 1, t * e - 1], outline=TINTA, width=14)
    im.resize((t, t), Image.LANCZOS).save(PASTA / "luminaria.png")


def vista_rua(l=1024, a=512):
    """Calçada, rua molhada e predinhos do outro lado, no traço do céu do jogo."""
    sorte = random.Random(11)
    im = Image.new("RGB", (l, a))
    d = ImageDraw.Draw(im)
    chao = int(a * 0.66)
    faixas = [(58, 44, 128), (84, 54, 148), (122, 66, 158), (170, 84, 164), (222, 116, 158)]
    for k, cor in enumerate(faixas):  # céu em faixas, igual ao do pátio
        d.rectangle([0, chao * k // 5, l, chao], fill=cor)
    x = -10
    while x < l:  # prédios do fundo
        larg = sorte.randint(60, 120)
        d.rectangle([x, chao - sorte.randint(190, 300), x + larg, chao], fill=(74, 52, 124))
        x += larg + sorte.randint(-6, 14)
    x = -20
    fachadas = [(56, 62, 128), (92, 58, 122), (48, 76, 124), (112, 70, 112)]
    while x < l:  # lojas da frente
        larg = sorte.randint(130, 210)
        topo = chao - sorte.randint(120, 215)
        cor = sorte.choice(fachadas)
        d.rectangle([x, topo, x + larg, chao], fill=cor, outline=TINTA, width=5)
        d.rectangle([x - 5, topo - 10, x + larg + 5, topo + 6], fill=tuple(int(c * 0.7) for c in cor), outline=TINTA, width=4)
        for jy in range(topo + 24, chao - 88, 38):
            for jx in range(x + 18, x + larg - 26, 36):
                luz = sorte.random() < 0.45
                d.rectangle([jx, jy, jx + 20, jy + 24], fill=(255, 212, 122) if luz else (40, 36, 84), outline=TINTA, width=3)
        toldo = sorte.choice([(232, 96, 120), (108, 206, 180), (244, 178, 92)])
        d.rectangle([x + 16, chao - 54, x + larg - 16, chao], fill=(255, 226, 160), outline=TINTA, width=4)
        d.polygon([(x + 12, chao - 72), (x + larg - 12, chao - 72), (x + larg - 2, chao - 46), (x + 2, chao - 46)], fill=toldo, outline=TINTA)
        d.line([x + larg // 2, chao - 46, x + larg // 2, chao], fill=TINTA, width=4)
        x += larg
    d.rectangle([0, chao, l, a], fill=(66, 52, 104))
    d.rectangle([0, chao, l, chao + 14], fill=(150, 124, 178), outline=TINTA, width=3)  # calçada de lá
    for x in range(0, l, 120):
        d.rectangle([x, chao + 52, x + 62, chao + 60], fill=(240, 214, 140))
    for x in range(40, l, 230):  # reflexo das vitrines e postes
        d.polygon([(x, chao + 16), (x + 70, chao + 16), (x + 56, chao + 46), (x + 14, chao + 46)], fill=(120, 88, 126))
        d.line([x + 120, chao + 6, x + 120, chao - 170, x + 150, chao - 176], fill=TINTA, width=7)
        d.ellipse([x + 140, chao - 186, x + 168, chao - 164], fill=(255, 240, 190), outline=TINTA, width=4)
    im.save(PASTA / "vista_rua.png")


def trinca(t=256):
    e = 2
    sorte = random.Random(7)
    im = Image.new("RGBA", (t * e, t * e), (235, 250, 255, 0))
    d = ImageDraw.Draw(im)
    c = t * e / 2
    branco = (240, 252, 255, 255)
    raios = []
    n = 11
    for i in range(n):
        a = math.tau * (i + sorte.uniform(-0.3, 0.3)) / n
        pts = [(c, c)]
        r = 0
        fim = sorte.uniform(0.6, 0.98) * c
        while r < fim:
            r = min(r + sorte.uniform(0.1, 0.2) * c, fim)
            aa = a + sorte.uniform(-0.1, 0.1)
            pts.append((c + math.cos(aa) * r, c + math.sin(aa) * r))
        raios.append(pts)
        for k in range(len(pts) - 1):
            d.line([pts[k], pts[k + 1]], fill=branco, width=max(6, 17 - 3 * k))
    for nivel in (1, 2, 3):  # anéis quebrados ligando os raios
        for i in range(n):
            p, q = raios[i], raios[(i + 1) % n]
            if len(p) > nivel and len(q) > nivel and sorte.random() < 0.72:
                d.line([p[nivel], q[nivel]], fill=(240, 252, 255, 230), width=7)
    d.ellipse([c - 17, c - 17, c + 17, c + 17], fill=(28, 26, 44, 255), outline=branco, width=7)
    im.resize((t, t), Image.LANCZOS).save(PASTA / "vidro_trinca.png")


luminaria()
trinca()
vista_rua()
