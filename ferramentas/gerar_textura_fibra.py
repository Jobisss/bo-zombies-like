"""Gravuras da Fibra Laser (dados/armas_tex/fibra_laser.png): os adesivos das almofadas do punho.

Vermelho = rosa aceso, verde = creme, azul = traço escuro. Quatro quadros de 256: em cima, o aviso de
laser e "500 MEGA" (versão normal); embaixo, "NÃO OLHE" e o prisma (2º turbo).
Uso: python3 ferramentas/gerar_textura_fibra.py
"""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SAIDA = Path(__file__).resolve().parent.parent / "dados" / "armas_tex" / "fibra_laser.png"
Q, S = 256, 4
NEGRITO = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
LUZ, CREME, TINTA = 0, 1, 2
canais = [Image.new("L", (Q * 2 * S, Q * 2 * S), 0) for _ in range(3)]
d = [ImageDraw.Draw(c) for c in canais]


def pinta(canal, desenha):
    """Um canal de cada vez: onde este pinta, os outros apagam."""
    for i in range(3):
        desenha(d[i], 255 if i == canal else 0)


def placa(x, y, l, a, raio, canal):
    pinta(canal, lambda t, v: t.rounded_rectangle((x * S, y * S, (x + l) * S, (y + a) * S), raio * S, fill=v))


def texto(x, y, s, tam, canal):
    fonte = ImageFont.truetype(NEGRITO, tam * S)
    pinta(canal, lambda t, v: t.text((x * S, y * S), s, font=fonte, fill=v, anchor="mm", align="center"))


def poli(pts, canal):
    pinta(canal, lambda t, v: t.polygon([(x * S, y * S) for x, y in pts], fill=v))


def linha(pts, w, canal):
    pinta(canal, lambda t, v: t.line([(x * S, y * S) for x, y in pts], fill=v, width=w * S, joint="curve"))


# aviso de laser: triângulo com a estrela
def aviso(ox, oy):
    c = (ox + 128, oy + 140)
    poli([(c[0] + 112 * cos(a), c[1] + 112 * sin(a)) for a in (-pi / 2, pi / 6, 5 * pi / 6)], TINTA)
    poli([(c[0] + 84 * cos(a), c[1] + 84 * sin(a)) for a in (-pi / 2, pi / 6, 5 * pi / 6)], CREME)
    for k in range(12):
        a = k * pi / 6
        r = 34 if k % 3 else 46
        linha([c, (c[0] + r * cos(a), c[1] + r * sin(a) * .9)], 5, TINTA)
    linha([(c[0] - 92, c[1] + 2), (c[0] + 4, c[1] + 2)], 8, LUZ)
    pinta(LUZ, lambda t, v: t.ellipse([(c[0] - 13) * S, (c[1] - 13) * S, (c[0] + 13) * S, (c[1] + 13) * S], fill=v))


aviso(0, 0)
placa(270, 40, 228, 176, 26, TINTA)
placa(280, 50, 208, 156, 18, CREME)
texto(384, 106, "500", 84, TINTA)
texto(384, 176, "MEGA", 46, LUZ)
# 2º turbo
placa(14, 296, 228, 176, 26, LUZ)
placa(24, 306, 208, 156, 18, TINTA)
texto(128, 356, "NÃO", 62, CREME)
texto(128, 422, "OLHE", 56, LUZ)
poli([(384, 276), (490, 462), (278, 462)], CREME)
poli([(384, 316), (456, 442), (312, 442)], TINTA)
linha([(262, 404), (352, 372)], 9, CREME)
for k, canal in enumerate((LUZ, CREME, LUZ)):
    linha([(412, 366 + k * 6), (506, 372 + k * 26)], 9, canal)

Image.merge("RGB", [c.resize((Q * 2, Q * 2), Image.LANCZOS) for c in canais]).save(SAIDA)
print(SAIDA)
