"""Atlas pintado dos postos de parede (munição e cura).
    pip install pillow
    python ferramentas/textura_postos.py
Sai em dados/texturas_pecas/postos_parede.png (1024x512). Os retângulos estão também em
scripts/modelo_postos.gd. Alfa 128 = parte que brilha (o shader acende); alfa 255 = pintura.
As cores lisas ficam no mesmo lugar do atlas da Caixa da Bitonet (832,256; 4 por linha, 48 px).
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

DEST = Path(__file__).resolve().parent.parent / "dados" / "texturas_pecas" / "postos_parede.png"
S = 3  # desenha maior e reduz no fim
TINTA = "#2A1B2E"
VERDE, VERDE_ESCURO, CREME, VERMELHO = "#6E9A5E", "#3F6242", "#F6ECD6", "#E2475C"
AMARELO, LATAO, COBRE, MENTA, ROSA = "#FFC93C", "#E3B04B", "#C9713F", "#7CF5C4", "#FF7FA3"
METAL, GRAFITE, BRANCO = "#A9B3B8", "#3B3A48", "#FFFFFF"
rnd = random.Random(11)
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


def fonte(tam):
    return ImageFont.truetype("DejaVuSans-Bold.ttf", tam * S)


def texto(cx, cy, t, tam, c, brilha=False, borda=4):
    d.text((cx * S, cy * S), t, font=fonte(tam), fill=c, anchor="mm", stroke_width=borda * S, stroke_fill=TINTA)
    if brilha:
        b.text((cx * S, cy * S), t, font=fonte(tam), fill=255, anchor="mm")


def cruz(cx, cy, r, c, borda=0, brilha=False):
    e = r * 0.36
    for extra, tinta in ((borda, TINTA), (0, c)):
        for x, y in ((r, e), (e, r)):
            d.rectangle(p(cx - x - extra, cy - y - extra, cx + x + extra, cy + y + extra), fill=tinta)
    if brilha:
        for x, y in ((r, e), (e, r)):
            b.rectangle(p(cx - x, cy - y, cx + x, cy + y), fill=255)


def bala(cx, y0, larg, alt, borda=4, brilha=False):
    """Cartucho em pé: latão embaixo e ponta de cobre."""
    m = larg / 2
    corpo = y0 + alt * 0.42

    def ogiva(e):
        pts = [(cx - m - e, corpo)]
        pts += [(cx - (m + e) * math.cos(a), corpo - (alt * 0.42 + e) * math.sin(a)) for a in [k * math.pi / 16 for k in range(17)]]
        return [v * S for q in pts for v in q]

    d.polygon(ogiva(borda), fill=TINTA)
    d.rectangle(p(cx - m - borda, corpo - 1, cx + m + borda, y0 + alt + borda), fill=TINTA)
    d.polygon(ogiva(0), fill=COBRE)
    d.rectangle(p(cx - m, corpo, cx + m, y0 + alt), fill=LATAO)
    d.rectangle(p(cx - m, corpo, cx - m * 0.35, y0 + alt), fill=tom(LATAO, 0.45))
    d.rectangle(p(cx - m, corpo - 1, cx + m, corpo + 3), fill=TINTA)
    d.rectangle(p(cx - m, y0 + alt * 0.86, cx + m, y0 + alt * 0.9), fill=tom(LATAO, -0.4))
    if brilha:
        b.polygon(ogiva(-1), fill=255)
        b.rectangle(p(cx - m, corpo + 3, cx + m, y0 + alt), fill=255)


def chapa(x, y, w, h, c, borda=5):
    """Chapa pintada: contorno de nanquim, luz em cima, sombra embaixo e lascas."""
    d.rectangle(p(x, y, x + w, y + h), fill=TINTA)
    d.rectangle(p(x + borda, y + borda, x + w - borda, y + h - borda), fill=c)
    d.rectangle(p(x + borda, y + borda, x + w - borda, y + borda + 5), fill=tom(c, 0.35))
    d.rectangle(p(x + borda, y + h - borda - 7, x + w - borda, y + h - borda), fill=tom(c, -0.25))


def riscos(x, y, w, h, c, n):
    for _ in range(n):
        rx, ry, t = x + rnd.uniform(12, w - 40), y + rnd.uniform(14, h - 16), rnd.uniform(8, 24)
        d.line(p(rx, ry, rx + t, ry - t * 0.4), fill=c, width=2 * S)


def zebra(x, y, w, h, passo=32):
    quadro = Image.new("RGB", (w * S, h * S), AMARELO)
    q = ImageDraw.Draw(quadro)
    for i in range(-4, w // passo + 4):
        q.polygon(p(i * passo, h, i * passo + passo / 2, h, i * passo + passo / 2 + h, 0, i * passo + h, 0), fill=TINTA)
    cor.paste(quadro, (x * S, y * S))


# ---- letreiros: munição (0,0,416,96) e cura (0,96,416,96)
chapa(0, 0, 416, 96, GRAFITE)
texto(208, 48, "MUNIÇÃO", 50, AMARELO, True)
for x in (36, 380):
    bala(x, 18, 24, 58, 4, True)
chapa(0, 96, 416, 96, VERMELHO)
texto(208, 144, "CURA", 58, BRANCO, True)
for x in (62, 354):
    cruz(x, 144, 28, BRANCO, 5, True)

# ---- fundo do posto de munição (0,192,416,320): painel furado
d.rectangle(p(0, 192, 416, 512), fill="#4C5B45")
for i in range(13):
    for j in range(10):
        x, y = 16 + i * 32, 208 + j * 32
        d.ellipse(p(x - 5, y - 5, x + 5, y + 5), fill="#2C372B")
        d.arc(p(x - 5, y - 5, x + 5, y + 5), 20, 160, fill="#74886A", width=2 * S)

# ---- porta de enrolar (416,0,416,256)
for k in range(8):
    y = k * 32
    d.rectangle(p(416, y, 832, y + 32), fill=METAL)
    d.rectangle(p(416, y + 3, 832, y + 10), fill=tom(METAL, 0.45))
    d.rectangle(p(416, y + 22, 832, y + 32), fill=tom(METAL, -0.3))
    d.rectangle(p(416, y + 29, 832, y + 32), fill=TINTA)
zebra(416, 208, 416, 48)
d.rectangle(p(416, 204, 832, 209), fill=TINTA)
chapa(490, 66, 268, 76, AMARELO)
d.text((624 * S, 104 * S), "REPONDO", font=fonte(42), fill=TINTA, anchor="mm")

# ---- fundo do posto de cura (416,256,416,256): azulejo claro e linha do batimento
d.rectangle(p(416, 256, 832, 512), fill="#CFEDE6")
for i in range(9):
    d.line(p(416 + i * 52, 256, 416 + i * 52, 512), fill="#A5D3CB", width=4 * S)
for j in range(6):
    d.line(p(416, 256 + j * 52, 832, 256 + j * 52), fill="#A5D3CB", width=4 * S)
pulso = [(416, 330), (520, 330), (545, 330), (562, 300), (590, 385), (618, 275), (642, 345), (660, 330), (832, 330)]
d.line([v * S for q in pulso for v in q], fill=TINTA, width=15 * S, joint="curve")
d.line([v * S for q in pulso for v in q], fill=VERMELHO, width=8 * S, joint="curve")

# ---- zebra (832,0,192,48), rótulo da caixa de balas (832,48,192,96), maleta (832,144,96,96), rosto do pente (928,144,96,96)
zebra(832, 0, 192, 48, 48)
chapa(832, 48, 192, 96, "#B5713C", 5)
d.rectangle(p(840, 70, 1016, 122), fill=CREME)
for k in range(5):
    bala(860 + k * 34, 76, 15, 38, 3)
chapa(832, 144, 96, 96, VERMELHO, 5)
cruz(880, 192, 28, BRANCO, 5)
chapa(928, 144, 96, 96, GRAFITE, 5)
for k in range(4):
    d.rectangle(p(946, 160 + k * 18, 1006, 168 + k * 18), fill=tom(GRAFITE, 0.3))

# ---- cores lisas, na ordem de ModeloPostos (4 por linha)
LISAS = [(VERDE, 0), (VERDE_ESCURO, 0), (CREME, 0), (VERMELHO, 0), (AMARELO, 0), (LATAO, 0), (COBRE, 0), (GRAFITE, 0),
         (METAL, 0), (ROSA, 255), (MENTA, 255), (BRANCO, 0)]
for i, (c, luz) in enumerate(LISAS):
    x, y = 832 + (i % 4) * 48, 256 + (i // 4) * 48
    d.rectangle(p(x, y, x + 48, y + 48), fill=c)
    b.rectangle(p(x, y, x + 48, y + 48), fill=luz)

# ---- chapa verde (832,400,96,112) e chapa creme (928,400,96,112), com gasto na beirada
for x, c in ((832, VERDE), (928, CREME)):
    d.rectangle(p(x, 400, x + 96, 512), fill=c)
    d.rectangle(p(x, 400, x + 96, 405), fill=tom(c, 0.4))
    d.rectangle(p(x, 500, x + 96, 512), fill=tom(c, -0.22))
    riscos(x, 404, 96, 96, tom(c, -0.3), 5)
    riscos(x, 404, 96, 96, tom(c, 0.4), 4)

cor = cor.resize((1024, 512), Image.LANCZOS)
brilho = brilho.resize((1024, 512), Image.LANCZOS)
cor.putalpha(brilho.point(lambda v: 255 - v * 127 // 255))
cor.save(DEST, optimize=True)
print(DEST, DEST.stat().st_size // 1024, "KB")
