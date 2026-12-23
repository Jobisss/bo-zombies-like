"""Desenha a máscara das gravuras da Pistola RD de ouro (dados/armas_tex/pistola_ouro.png).
Vermelho = esmalte roxo, verde = filete de ouro claro (acende na Febre do Ouro), azul = sulco escuro.
Uso: python3 ferramentas/gerar_textura_pistola_ouro.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

L, A, S = 1024, 512, 3  # tamanho final e folga para suavizar
# (z mais na frente, z mais atrás, y de baixo, y de cima) em metros -> (x0, y0, x1, y1) na imagem.
# Precisa bater com ModeloPistolaOuro.REGIOES.
FERROLHO = ((-0.200, 0.080, -0.025, 0.050), (0, 0, 1024, 274))
CANO = ((-0.355, -0.155, -0.030, 0.045), (0, 280, 600, 505))
INCLINA = 0.38  # inclinação de tudo que é riscado: a mesma das três barras da pistola verde

camadas = [Image.new("L", (L * S, A * S), 0) for _ in range(3)]
lapis = [ImageDraw.Draw(c) for c in camadas]
ESMALTE, FILETE, SULCO = 0, 1, 2


def ponto(reg, z, y):
    (z0, z1, y0, y1), (a, b, c, d) = reg
    return ((a + (z - z0) / (z1 - z0) * (c - a)) * S, (d - (y - y0) / (y1 - y0) * (d - b)) * S)


def px(reg, m):
    (z0, z1, _, _), (a, _, c, _) = reg
    return m / (z1 - z0) * (c - a) * S


def forma(c, reg, pts, v=255):
    lapis[c].polygon([ponto(reg, *p) for p in pts], fill=v)


def linha(c, reg, pts, m, v=255):
    p = [ponto(reg, *q) for q in pts]
    w = px(reg, m)
    lapis[c].line(p, fill=v, width=round(w), joint="curve")
    for x, y in (p[0], p[-1]):
        lapis[c].ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=v)


def bola(c, reg, z, y, r, v=255):
    x, yy = ponto(reg, z, y)
    w = px(reg, r)
    lapis[c].ellipse((x - w, yy - w, x + w, yy + w), fill=v)


def no(reg, z, y, r=0.0030):
    """Ponta de fibra: bolinha de ouro com o miolo aberto."""
    bola(FILETE, reg, z, y, r)
    bola(FILETE, reg, z, y, r * 0.42, 0)


def inclinado(z0, z1, y0, y1, corte=0.0):
    """Paralelogramo com as pontas na inclinação da arma; corte = canto cortado."""
    d = (y1 - y0) * INCLINA
    p = [(z0, y0), (z1 - d, y0), (z1, y1), (z0 + d, y1)]
    if corte:
        p = [(z0, y0), (z1 - d - corte, y0), (z1 - d + corte * INCLINA, y0 + corte), (z1, y1),
             (z0 + d + corte, y1), (z0 + d - corte * INCLINA, y1 - corte)]
    return p


# ---------------------------------------------------------------- ferrolho
f = FERROLHO
painel = inclinado(-0.176, -0.004, -0.0115, 0.0300, 0.006)
linha(SULCO, f, painel + [painel[0], painel[1]], 0.0052)
forma(ESMALTE, f, painel)
dentro = inclinado(-0.1705, -0.0095, -0.0080, 0.0265, 0.005)
linha(FILETE, f, dentro + [dentro[0], dentro[1]], 0.0013)
# fibras saindo dos dois lados das letras RD e terminando em nós
for y, a, b in ((0.0185, -0.1460, -0.1290), (0.0092, -0.1520, -0.1330), (-0.0005, -0.1560, -0.1370)):
    linha(FILETE, f, [(b, y), (a, y)], 0.0017)
    no(f, a, y)
for y, a, b in ((0.0185, -0.0475, -0.0245), (0.0092, -0.0510, -0.0345), (-0.0005, -0.0545, -0.0300)):
    linha(FILETE, f, [(a, y), (b, y)], 0.0017)
    no(f, b, y)
# ranhuras de puxar, inclinadas
for i in range(4):
    z = 0.0045 + i * 0.0135
    forma(SULCO, f, inclinado(z, z + 0.0225, -0.0125, 0.0305))
    z += 0.0013
    forma(ESMALTE, f, inclinado(z, z + 0.0193, -0.0110, 0.0290))

# ---------------------------------------------------------------- cano
c = CANO
for i in range(3):
    z = -0.2275 + i * 0.0150
    forma(SULCO, c, inclinado(z, z + 0.0215, -0.0125, 0.0235))
    z += 0.0016
    forma(ESMALTE, c, inclinado(z, z + 0.0183, -0.0108, 0.0218))
# respiro do freio de boca
forma(SULCO, c, inclinado(-0.3385, -0.3085, -0.0130, 0.0290))
forma(ESMALTE, c, inclinado(-0.3368, -0.3102, -0.0112, 0.0272))
# fibras gravadas entre o respiro e o freio, com as pontas em nó
for y, z0, z1 in ((0.0190, -0.2745, -0.2330), (0.0055, -0.2835, -0.2380), (-0.0080, -0.2790, -0.2430)):
    linha(SULCO, c, [(z0, y), (z1, y)], 0.0030)
    linha(FILETE, c, [(z0, y), (z1, y)], 0.0013)
    bola(SULCO, c, z0, y, 0.0040)
    no(c, z0, y, 0.0030)

img = Image.merge("RGB", [q.resize((L, A), Image.LANCZOS) for q in camadas])
saida = Path(__file__).resolve().parent.parent / "dados" / "armas_tex" / "pistola_ouro.png"
saida.parent.mkdir(exist_ok=True)
img.save(saida)
print(saida, saida.stat().st_size)
