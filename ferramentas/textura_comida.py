"""Desenhos da geladeira e do vapor (dados/texturas_pecas), no traço de quadrinho do jogo:
  comida.png  atlas 512 dos rótulos e das comidas; os retângulos são os mesmos de scripts/modelos_comida.gd
  vapor.png   4 nuvenzinhas (2 x 2); a transparência cai do meio para a borda, então elas se desfazem ao sumir
Uso: python3 ferramentas/textura_comida.py   (precisa de pillow)
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

PASTA = Path(__file__).resolve().parent.parent / "dados" / "texturas_pecas"
TINTA = (42, 27, 46)
BRANCO = (252, 248, 244)
E = 3  # desenha maior e reduz: borda lisa
sorte = random.Random(5)


def fonte(t):
    try:
        return ImageFont.truetype("DejaVuSans-Bold.ttf", t * E)
    except OSError:
        return ImageFont.load_default(t * E)


atlas = Image.new("RGB", (512 * E, 512 * E), (230, 220, 235))


def quadro(x, y, l, a, cor):
    """Um pedaço do atlas: devolve o desenho e a função que cola no lugar."""
    im = Image.new("RGB", (l * E, a * E), cor)
    return im, ImageDraw.Draw(im), lambda: atlas.paste(im, (x * E, y * E))


def m(*v):
    return [k * E for k in v]


def texto(d, cx, cy, s, t, cor, contorno=None):
    d.text((cx * E, cy * E), s, font=fonte(t), fill=cor, anchor="mm", stroke_width=2 * E if contorno else 0, stroke_fill=contorno)


# leite: faixa azul, gota e vaquinha
im, d, cola = quadro(0, 0, 64, 128, BRANCO)
d.rectangle(m(0, 0, 64, 34), fill=(92, 156, 232))
d.polygon(m(0, 34, 0, 46, 16, 38, 32, 48, 48, 38, 64, 46, 64, 34), fill=(92, 156, 232))
texto(d, 32, 20, "LEITE", 14, BRANCO, TINTA)
d.ellipse(m(14, 62, 50, 100), fill=(255, 255, 255), outline=TINTA, width=2 * E)
d.ellipse(m(16, 64, 30, 78), fill=TINTA)
d.ellipse(m(20, 82, 44, 98), fill=(250, 170, 180), outline=TINTA, width=E)
d.ellipse(m(36, 72, 41, 78), fill=TINTA)
d.rectangle(m(0, 114, 64, 128), fill=(92, 156, 232))
cola()

# latas (dão a volta): refri de cola e refri de limão
for x, cor, claro, nome in ((64, (222, 62, 84), (255, 150, 150), "BIT"), (192, (44, 168, 150), (170, 240, 190), "LIMÃO")):
    im, d, cola = quadro(x, 0, 128, 128, cor)
    d.polygon(m(0, 84, 32, 62, 64, 84, 96, 62, 128, 84, 128, 104, 96, 82, 64, 104, 32, 82, 0, 104), fill=claro)
    for cx in (32, 96):
        texto(d, cx, 44, nome, 21 if len(nome) == 3 else 13, BRANCO, TINTA)
    d.rectangle(m(0, 0, 128, 10), fill=(206, 210, 226))
    d.rectangle(m(0, 118, 128, 128), fill=(206, 210, 226))
    d.line(m(0, 11, 128, 11), fill=TINTA, width=2 * E)
    d.line(m(0, 117, 128, 117), fill=TINTA, width=2 * E)
    cola()

# ketchup, mostarda e geleia (dão a volta)
for x, cor, etq in ((320, (214, 48, 52), (255, 236, 200)), (384, (246, 190, 40), (255, 250, 226)), (448, (150, 40, 96), (255, 226, 232))):
    im, d, cola = quadro(x, 0, 64, 128, cor)
    d.rectangle(m(0, 0, 64, 22), fill=BRANCO if x != 448 else (240, 130, 150))
    d.line(m(0, 23, 64, 23), fill=TINTA, width=2 * E)
    d.rectangle(m(-4, 58, 68, 100), fill=etq, outline=TINTA, width=2 * E)
    for cx in (16, 48):
        d.ellipse(m(cx - 9, 70, cx + 9, 88), fill=cor, outline=TINTA, width=E)
        d.polygon(m(cx - 5, 70, cx, 63, cx + 5, 70), fill=(70, 160, 80))
    cola()

# melancia: miolo e casca
im, d, cola = quadro(0, 128, 128, 128, (60, 140, 76))
d.ellipse(m(3, 3, 125, 125), fill=(196, 236, 160))
d.ellipse(m(11, 11, 117, 117), fill=(248, 86, 98))
d.ellipse(m(34, 34, 94, 94), fill=(255, 122, 126))
for k in range(13):
    a = math.tau * k / 13
    r = 38 if k % 2 else 27
    cx, cy = 64 + math.cos(a) * r, 64 + math.sin(a) * r
    d.ellipse(m(cx - 3, cy - 4, cx + 3, cy + 4), fill=TINTA)
cola()
im, d, cola = quadro(128, 128, 128, 128, (74, 164, 84))
for x in range(0, 128, 21):
    d.line([(x * E + 10 + math.sin(y / 9) * 9, y * E) for y in range(0, 129, 3)], fill=(34, 100, 62), width=8 * E)
cola()

# alface: camadas de folha crespa
im, d, cola = quadro(256, 128, 128, 128, (92, 176, 74))
for y in range(-10, 130, 22):
    for x in range(-12, 130, 24):
        dx = 12 if (y // 22) % 2 else 0
        d.ellipse(m(x + dx, y, x + dx + 27, y + 32), fill=sorte.choice([(140, 212, 96), (170, 228, 116), (116, 196, 86)]), outline=(50, 122, 58), width=2 * E)
        d.line(m(x + dx + 13, y + 6, x + dx + 13, y + 26), fill=(214, 244, 170), width=2 * E)
cola()

# queijo, ovo, bandeja de ovo, cenoura
im, d, cola = quadro(384, 128, 64, 64, (255, 206, 82))
for cx, cy, r in ((18, 20, 8), (44, 34, 10), (20, 48, 6), (50, 10, 5)):
    d.ellipse(m(cx - r, cy - r, cx + r, cy + r), fill=(226, 158, 46), outline=(168, 104, 40), width=E)
cola()
im, d, cola = quadro(448, 128, 64, 64, (246, 214, 186))
d.rectangle(m(0, 0, 64, 26), fill=(255, 236, 214))
cola()
im, d, cola = quadro(384, 192, 64, 64, (150, 140, 178))
for x in range(4, 64, 20):
    d.arc(m(x - 2, 6, x + 16, 40), 0, 180, fill=(100, 90, 130), width=3 * E)
cola()
im, d, cola = quadro(448, 192, 64, 64, (244, 134, 52))
for y in (12, 28, 44, 56):
    d.line(m(6, y, 34, y + 3), fill=(202, 92, 34), width=2 * E)
cola()

# caixa de pizza
im, d, cola = quadro(0, 256, 128, 128, (238, 208, 166))
d.ellipse(m(16, 16, 112, 112), fill=(226, 72, 72), outline=TINTA, width=2 * E)
d.polygon(m(38, 38, 92, 44, 62, 98), fill=(255, 212, 96), outline=TINTA)
d.line(m(36, 38, 94, 44), fill=(200, 128, 60), width=7 * E)
for cx, cy in ((56, 54), (74, 58), (63, 76)):
    d.ellipse(m(cx - 5, cy - 5, cx + 5, cy + 5), fill=(206, 60, 60), outline=TINTA, width=E)
cola()

# pote de sorvete (dá a volta) e saco de ervilha
im, d, cola = quadro(128, 256, 128, 128, (250, 176, 200))
d.rectangle(m(0, 0, 128, 26), fill=(124, 78, 150))
for cx in (32, 96):
    d.polygon(m(cx - 12, 78, cx + 12, 78, cx, 112), fill=(232, 176, 104), outline=TINTA)
    d.ellipse(m(cx - 15, 52, cx + 15, 82), fill=BRANCO, outline=TINTA, width=2 * E)
    d.ellipse(m(cx - 4, 44, cx + 5, 53), fill=(222, 50, 70), outline=TINTA, width=E)
d.line(m(0, 27, 128, 27), fill=TINTA, width=2 * E)
cola()
im, d, cola = quadro(256, 256, 128, 128, (72, 170, 110))
d.rectangle(m(0, 10, 128, 44), fill=BRANCO)
texto(d, 64, 27, "ERVILHA", 20, (40, 120, 76))
for k in range(26):
    cx, cy = sorte.randint(10, 118), sorte.randint(58, 118)
    d.ellipse(m(cx - 7, cy - 7, cx + 7, cy + 7), fill=(164, 226, 96), outline=(40, 104, 56), width=E)
cola()

# gelo, neve do congelador, metal, picolé
im, d, cola = quadro(384, 256, 64, 64, (156, 216, 250))
d.polygon(m(0, 0, 64, 0, 0, 64), fill=(198, 236, 255))
d.polygon(m(10, 38, 38, 10, 46, 10, 10, 46), fill=BRANCO)
d.polygon(m(10, 54, 54, 10, 57, 10, 10, 57), fill=BRANCO)
d.rectangle(m(0, 0, 64, 64), outline=(238, 252, 255), width=4 * E)
cola()
im, d, cola = quadro(448, 256, 64, 64, (226, 244, 255))
for k in range(20):
    cx, cy, r = sorte.randint(0, 64), sorte.randint(0, 64), sorte.randint(2, 6)
    d.ellipse(m(cx - r, cy - r, cx + r, cy + r), fill=sorte.choice([(255, 255, 255), (196, 226, 250)]))
cola()
im, d, cola = quadro(384, 320, 64, 64, (196, 200, 220))
d.rectangle(m(0, 0, 64, 20), fill=(232, 236, 248))
cola()
im, d, cola = quadro(448, 320, 64, 64, (255, 142, 88))
d.rectangle(m(0, 0, 64, 22), fill=(255, 92, 128))
d.rectangle(m(0, 44, 64, 64), fill=(255, 214, 92))
cola()

# bolo: lado (massa e recheio) e cobertura
im, d, cola = quadro(0, 384, 128, 64, (240, 190, 118))
d.rectangle(m(0, 28, 128, 40), fill=(250, 120, 150))
d.rectangle(m(0, 0, 128, 12), fill=(255, 176, 204))
for x in range(0, 128, 16):
    d.ellipse(m(x, 2, x + 15, sorte.randint(18, 26)), fill=(255, 176, 204))
cola()
im, d, cola = quadro(128, 384, 64, 64, (255, 176, 204))
for k in range(18):
    cx, cy = sorte.randint(6, 58), sorte.randint(6, 58)
    d.line(m(cx, cy, cx + 5, cy + sorte.randint(-3, 3)), fill=sorte.choice([BRANCO, (120, 200, 230), (255, 230, 110), (240, 80, 120)]), width=2 * E)
cola()

# garrafa de água, plástico branco, panela de ágata, limão, tomate
im, d, cola = quadro(192, 384, 64, 128, (150, 212, 244))
d.rectangle(m(0, 0, 64, 14), fill=(60, 110, 210))
d.rectangle(m(8, 20, 15, 122), fill=(222, 244, 255))
d.rectangle(m(-4, 56, 68, 88), fill=(60, 110, 210), outline=TINTA, width=2 * E)
texto(d, 32, 72, "ÁGUA", 14, BRANCO)
cola()
im, d, cola = quadro(256, 384, 64, 64, (244, 240, 250))
cola()
im, d, cola = quadro(320, 384, 128, 64, (66, 104, 196))
d.rectangle(m(0, 0, 128, 8), fill=BRANCO)
for k in range(34):
    cx, cy = sorte.randint(0, 128), sorte.randint(14, 62)
    d.ellipse(m(cx - 2, cy - 2, cx + 2, cy + 2), fill=(170, 196, 246))
cola()
im, d, cola = quadro(256, 448, 64, 64, (250, 222, 70))
d.rectangle(m(0, 0, 64, 20), fill=(255, 240, 130))
cola()
im, d, cola = quadro(0, 448, 64, 64, (226, 60, 56))
d.rectangle(m(0, 0, 64, 10), fill=(80, 160, 70))
d.rectangle(m(0, 14, 64, 26), fill=(246, 108, 92))
cola()
atlas.resize((512, 512), Image.LANCZOS).save(PASTA / "comida.png")


def nuvem(t):
    """Bolotas juntas: brancas em cima, sombra lilás embaixo e um risco de caracol."""
    g = t * E
    forma = Image.new("L", (g, g), 0)
    f = ImageDraw.Draw(forma)
    bolas = [(0.5, 0.52, 0.25)]
    n = 7
    giro = sorte.uniform(0, 6)
    for k in range(n):
        a = giro + math.tau * k / n
        bolas.append((0.5 + math.cos(a) * 0.21, 0.52 + math.sin(a) * 0.18, sorte.uniform(0.12, 0.18)))
    for x, y, r in bolas:
        f.ellipse([(x - r) * g, (y - r) * g, (x + r) * g, (y + r) * g], fill=255)
    cor = Image.new("RGB", (g, g), (196, 190, 232))
    luz = Image.new("L", (g, g), 0)
    lu = ImageDraw.Draw(luz)
    for x, y, r in bolas:  # a mesma forma, um pouco para cima: sobra a sombra embaixo
        lu.ellipse([(x - r - 0.02) * g, (y - r - 0.075) * g, (x + r * 0.86 - 0.02) * g, (y + r * 0.86 - 0.075) * g], fill=255)
    cor.paste(Image.new("RGB", (g, g), (255, 253, 250)), mask=luz)
    c = ImageDraw.Draw(cor)
    pts = []
    for k in range(40):  # caracol
        a = giro + k * 0.2
        r = 0.02 + k * 0.0031
        pts.append(((0.47 + math.cos(a) * r) * g, (0.46 + math.sin(a) * r) * g))
    c.line(pts, fill=(172, 162, 218), width=int(0.024 * g), joint="curve")
    # quanto mais no meio, mais opaco: com o corte por alfa a nuvem encolhe e se rasga ao sumir
    alfa = forma.filter(ImageFilter.GaussianBlur(0.07 * g))
    alfa = Image.composite(alfa.point(lambda v: min(255, int(110 + v * 0.6))), Image.new("L", (g, g), 0), forma)
    im = cor.convert("RGBA")
    im.putalpha(alfa)
    return im.resize((t, t), Image.LANCZOS)


folha = Image.new("RGBA", (256, 256), (225, 220, 245, 0))
for k in range(4):
    folha.paste(nuvem(128), (k % 2 * 128, k // 2 * 128))
folha.save(PASTA / "vapor.png")
