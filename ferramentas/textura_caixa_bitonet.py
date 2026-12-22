"""Atlas pintado da Caixa da Bitonet (madeira lilás, ferragens, medalhão e gato).
    pip install pillow
    python ferramentas/textura_caixa_bitonet.py
Sai em dados/texturas_pecas/caixa_bitonet.png (1024x512). Os retângulos estão também em
scripts/modelo_caixa_bitonet.gd. Alfa 128 = parte que brilha (o shader da caixa acende); alfa 255 = pintura.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

DEST = Path(__file__).resolve().parent.parent / "dados" / "texturas_pecas" / "caixa_bitonet.png"
S = 3  # desenha maior e reduz no fim
TINTA = "#2A1B2E"
MENTA = "#7CF5C4"
rnd = random.Random(7)
cor = Image.new("RGB", (1024 * S, 512 * S), TINTA)
brilho = Image.new("L", cor.size, 0)
d = ImageDraw.Draw(cor)
b = ImageDraw.Draw(brilho)


def p(*v):
    return [x * S for x in v]


def tom(c, k):
    c = c.lstrip("#")
    r = [int(c[i:i + 2], 16) for i in (0, 2, 4)]
    return tuple(int(x + (255 - x) * k) if k > 0 else int(x * (1 + k)) for x in r)


def tabuas(x, y, w, h, n, base):
    """Tábuas deitadas: base chapada, luz em cima, sombra embaixo, veios, nós e lascas de nanquim."""
    alt = h / n
    for i in range(n):
        y0 = y + i * alt
        c = tom(base, [0.05, -0.06, 0.0, -0.1][i % 4])
        d.rectangle(p(x, y0, x + w, y0 + alt), fill=c)
        d.rectangle(p(x, y0 + 3, x + w, y0 + 9), fill=tom(base, 0.32))
        d.rectangle(p(x, y0 + alt - 13, x + w, y0 + alt), fill=tom(base, -0.28))
        for _ in range(9):  # veios: traços compridos que afinam
            vx, vy = x + rnd.uniform(0, w * 0.85), y0 + rnd.uniform(16, alt - 20)
            comp, fase = rnd.uniform(50, 170), rnd.uniform(0, 6)
            esc = tom(base, rnd.choice([-0.24, -0.2, 0.2]))
            for k in range(70):
                u = k / 70
                px = vx + u * comp
                if px > x + w - 4:
                    break
                g = 0.6 + 1.7 * math.sin(math.pi * u)
                py = vy + math.sin(u * 5 + fase) * 2
                d.ellipse(p(px - 4, py - g, px + 4, py + g), fill=esc)
        nx, ny = x + rnd.uniform(0.1, 0.9) * w, y0 + alt * 0.5
        for r, k in ((13, -0.26), (9, 0.08), (5, -0.42)):
            d.ellipse(p(nx - r * 1.6, ny - r * 0.7, nx + r * 1.6, ny + r * 0.7), fill=tom(base, k))
        for _ in range(3):  # lascas na beirada
            lx = x + rnd.uniform(0.04, 0.92) * w
            d.polygon(p(lx, y0 + alt, lx + rnd.uniform(14, 28), y0 + alt, lx + 9, y0 + alt - rnd.uniform(7, 14)), fill=TINTA)
        d.rectangle(p(x, y0 + alt - 2.5, x + w, y0 + alt + 2.5), fill=TINTA)
        d.rectangle(p(x, y0 - 0.5, x + w, y0 + 2.5), fill=TINTA)


# forro primeiro: as linhas vazam e o resto cobre (640,192,192,192): veludo com costura em losango
d.rectangle(p(640, 192, 832, 384), fill="#4A2F70")
for i in range(-4, 9):
    d.line(p(640 + i * 48, 192, 640 + i * 48 + 192, 384), fill="#35204F", width=4 * S)
    d.line(p(640 + i * 48 + 192, 192, 640 + i * 48, 384), fill="#35204F", width=4 * S)
for i in range(5):
    for j in range(5):
        for o in (0, 24):
            x, y = 640 + i * 48 + o, 192 + j * 48 + o
            d.ellipse(p(x - 4, y - 4, x + 4, y + 4), fill="#E9C46A")

tabuas(0, 0, 640, 256, 3, "#8D66D6")   # corpo
tabuas(0, 256, 640, 256, 5, "#B48AF0")  # tampa


def poli(c, raio, n, fase=0.0):
    return [(c[0] + math.cos(fase + math.tau * i / n) * raio, c[1] + math.sin(fase + math.tau * i / n) * raio) for i in range(n)]


def pts(l):
    return [(x * S, y * S) for x, y in l]


# medalhão (640,0,192,192): aro dourado, visor escuro e o sinal aceso
C = (736, 96)
d.rectangle(p(640, 0, 832, 192), fill="#E8B23E")
d.ellipse(p(C[0] - 95, C[1] - 95, C[0] + 95, C[1] + 95), fill="#F6CB5A")
d.pieslice(p(C[0] - 95, C[1] - 95, C[0] + 95, C[1] + 95), 10, 130, fill="#B9772C")
for i in range(8):
    x, y = poli(C, 84, 8, math.pi / 8)[i]
    d.ellipse(p(x - 6, y - 6, x + 6, y + 6), fill=TINTA)
    d.ellipse(p(x - 4, y - 5, x + 3, y + 2), fill="#FFE9A0")
d.ellipse(p(C[0] - 74, C[1] - 74, C[0] + 74, C[1] + 74), fill=TINTA)
d.ellipse(p(C[0] - 68, C[1] - 68, C[0] + 68, C[1] + 68), fill="#1F4A4C")
d.ellipse(p(C[0] - 62, C[1] - 56, C[0] + 62, C[1] + 68), fill="#2A6A62")
base = (C[0], C[1] + 38)
for im, c in ((d, MENTA), (b, 255)):
    for r in (30, 56, 82):
        im.arc(p(base[0] - r, base[1] - r, base[0] + r, base[1] + r), 225, 315, fill=c, width=13 * S)
        for a in (225, 315):  # ponta redonda
            q = (base[0] + math.cos(math.radians(a)) * (r - 6.5), base[1] + math.sin(math.radians(a)) * (r - 6.5))
            im.ellipse(p(q[0] - 6.5, q[1] - 6.5, q[0] + 6.5, q[1] + 6.5), fill=c)
    im.ellipse(p(base[0] - 11, base[1] - 11, base[0] + 11, base[1] + 11), fill=c)

# gato do fecho (832,0,192,192): mesma silhueta do modelo (GATO no .gd), olhos acesos
d.rectangle(p(832, 0, 1024, 192), fill="#F6CB5A")
d.rectangle(p(832, 140, 1024, 192), fill="#D9983A")
d.polygon(pts([(1024, 0), (1024, 192), (985, 192), (1000, 90)]), fill="#D9983A")
for m in (-1, 1):
    g = lambda x, y: (928 + m * x, y)
    d.polygon(pts([g(44, 58), g(80, 24), g(82, 74)]), fill="#EE8FB0")
    olho = [g(20, 100), g(38, 78), g(66, 80), g(62, 104), g(40, 112)]
    d.line(pts(olho + olho[:2]), fill=TINTA, width=9 * S, joint="curve")
    for im, c in ((d, MENTA), (b, 255)):
        im.polygon(pts(olho), fill=c)
    pup = [g(39, 84), g(48, 84), g(46, 108), g(41, 108)]
    d.polygon(pts(pup), fill=TINTA)
    b.polygon(pts(pup), fill=0)
    for yy in (126, 142):
        d.line(pts([g(52, yy), g(86, yy + (yy - 134) * 0.7)]), fill=TINTA, width=4 * S)
d.polygon(pts([(916, 116), (940, 116), (928, 129)]), fill="#7A3B4E")
d.ellipse(p(919, 134, 937, 152), fill=TINTA)  # boca = buraco da chave
d.polygon(pts([(928, 140), (938, 174), (918, 174)]), fill=TINTA)

# metal (832,192,192,64): fita com luz, sombra e riscos
d.rectangle(p(832, 192, 1024, 256), fill="#EDB945")
d.rectangle(p(832, 198, 1024, 212), fill="#FFE08A")
d.rectangle(p(832, 240, 1024, 256), fill="#B9772C")
for _ in range(9):
    x, y = rnd.uniform(836, 1000), rnd.uniform(214, 238)
    d.line(p(x, y, x + rnd.uniform(6, 20), y - 5), fill="#C98A33", width=2 * S)

# cores lisas (quadrados de 48 px a partir de 832,256), mesma ordem do .gd (LISAS)
LISAS = ["#EDB945", "#B9772C", "#FFF0D0", "#EE8FB0", "#8D66D6", "#5B3D96", "#35204F", "#3C3552", MENTA, "#FFD35A", "#FF7FA8", "#FFE9A0"]
for i, c in enumerate(LISAS):
    x, y = 832 + (i % 4) * 48, 256 + (i // 4) * 48
    d.rectangle(p(x, y, x + 48, y + 48), fill=c)
    if 8 <= i <= 10:
        b.rectangle(p(x, y, x + 48, y + 48), fill=255)

cor = cor.resize((1024, 512), Image.LANCZOS)
brilho = brilho.resize((1024, 512), Image.LANCZOS)
cor.putalpha(brilho.point(lambda v: 255 - v * 127 // 255))
cor.save(DEST)
print(DEST)
