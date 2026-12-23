"""Desenha as gravuras da Metralhaping do 2º turbo (dados/armas_tex/metralhaping_turbo.png).
Vermelho = esmalte marinho, verde = creme, azul = sulco escuro, vermelho + verde = luz ciano.
Uso: python3 ferramentas/gerar_textura_metralhaping_turbo.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

L, A, S = 1024, 768, 3  # tamanho final e folga para suavizar
# (z na frente, z atrás, y de baixo, y de cima) em metros -> (x0, y0, x1, y1) na imagem.
# Precisa bater com ModeloMetralhapingTurbo.REGIOES.
LADO = ((-0.275, 0.080, -0.042, 0.030), (0, 0, 1024, 208))
LADO_D = ((-0.275, 0.080, -0.042, 0.030), (0, 214, 1024, 422))
BICO = ((-0.330, -0.230, -0.042, 0.038), (0, 430, 400, 750))
TAMBOR = ((-0.164, -0.064, -0.132, -0.032), (420, 430, 740, 750))
INCLINA = 0.38

vermelho, verde, azul = (Image.new("L", (L * S, A * S), 0) for _ in range(3))
dr, dg, db = (ImageDraw.Draw(c) for c in (vermelho, verde, azul))
# cada tinta diz o valor de cada canal: a última pintada cobre as outras
TINTAS = {"nada": (0, 0, 0), "marinho": (255, 0, 0), "creme": (0, 255, 0), "sulco": (0, 0, 255), "luz": (255, 255, 0)}


def ponto(reg, z, y):
    (z0, z1, y0, y1), (a, b, c, d) = reg
    return ((a + (z - z0) / (z1 - z0) * (c - a)) * S, (d - (y - y0) / (y1 - y0) * (d - b)) * S)


def px(reg, m):
    (z0, z1, _, _), (a, _, c, _) = reg
    return m / (z1 - z0) * (c - a) * S


def forma(tinta, reg, pts):
    p = [ponto(reg, *q) for q in pts]
    for d, v in zip((dr, dg, db), TINTAS[tinta]):
        d.polygon(p, fill=v)


def bola(tinta, reg, z, y, r):
    x, yy = ponto(reg, z, y)
    w = px(reg, r)
    for d, v in zip((dr, dg, db), TINTAS[tinta]):
        d.ellipse((x - w, yy - w, x + w, yy + w), fill=v)


def linha(tinta, reg, pts, m):
    p = [ponto(reg, *q) for q in pts]
    w = px(reg, m)
    for d, v in zip((dr, dg, db), TINTAS[tinta]):
        d.line(p, fill=v, width=round(w), joint="curve")
        for x, y in (p[0], p[-1]):
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=v)


def arco(tinta, reg, z, y, r, m, a0, a1):
    linha(tinta, reg, [(z + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a)))
                       for a in range(a0, a1 + 1, 4)], m)


def inclinado(z0, z1, y0, y1):
    d = (y1 - y0) * INCLINA
    return [(z0, y0), (z1 - d, y0), (z1, y1), (z0 + d, y1)]


# letras de cano grosso com canto cortado: riscos num quadro 0..1 (largura, altura)
LETRAS = {
    "M": (1.18, [[(0, 0), (0, 1), (.5, .42), (1, 1), (1, 0)]]),
    "E": (.86, [[(1, 1), (0, 1), (0, 0), (1, 0)], [(0, .5), (.82, .5)]]),
    "T": (.90, [[(0, 1), (1, 1)], [(.5, 1), (.5, 0)]]),
    "R": (.95, [[(0, 0), (0, 1), (.75, 1), (1, .78), (1, .62), (.75, .42), (0, .42)], [(.52, .42), (1, 0)]]),
    "A": (1.0, [[(0, 0), (0, .72), (.28, 1), (.72, 1), (1, .72), (1, 0)], [(0, .36), (1, .36)]]),
    "L": (.80, [[(0, 1), (0, 0), (1, 0)]]),
    "H": (.95, [[(0, 0), (0, 1)], [(1, 0), (1, 1)], [(0, .5), (1, .5)]]),
    "P": (.92, [[(0, 0), (0, 1), (.75, 1), (1, .78), (1, .60), (.75, .38), (0, .38)]]),
    "I": (.0, [[(0, 0), (0, 1)]]),
    "N": (1.0, [[(0, 0), (0, 1), (1, 0), (1, 1)]]),
    "G": (.98, [[(1, .82), (.75, 1), (.25, 1), (0, .75), (0, .25), (.25, 0), (1, 0), (1, .48), (.60, .48)]]),
}


def nome(reg, texto, z_meio, y0, altura, traco, espelho):
    """Escreve deitado para a direita de quem lê; espelho = lado direito da arma."""
    larg = altura * 0.60
    folga = traco + altura * 0.17
    total = sum(LETRAS[c][0] * larg for c in texto) + folga * (len(texto) - 1)
    for tinta, grosso in (("marinho", traco + 0.0052), ("creme", traco)):
        u = -total / 2
        for c in texto:
            w, riscos = LETRAS[c]
            for risco in riscos:
                pts = []
                for x, y in risco:
                    q = u + x * w * larg + (y - 0.5) * altura * 0.30
                    pts.append((z_meio + (-q if espelho else q), y0 + y * altura))
                linha(tinta, reg, pts, grosso)
            u += w * larg + folga


def olho(reg, z, y, e, m):
    """Olho bravo do Ping. e: -1 = o da frente, 1 = o de trás (a sobrancelha desce para o meio)."""
    alto, baixo = y + 0.0098 * m, y - 0.0088 * m
    dentro, fora = z - e * 0.0088 * m, z + e * 0.0108 * m
    branco = [(dentro, y + 0.0002 * m), (fora, alto), (fora + e * 0.0012 * m, y - 0.002 * m),
              (fora - e * 0.0035 * m, baixo), (dentro + e * 0.0035 * m, baixo), (dentro, y - 0.0045 * m)]
    forma("creme", reg, branco)
    bola("luz", reg, z - e * 0.0002 * m, y - 0.0022 * m, 0.0058 * m)
    bola("sulco", reg, z - e * 0.0006 * m, y - 0.0024 * m, 0.0031 * m)
    bola("creme", reg, z + 0.0018 * m, y + 0.0004 * m, 0.0014 * m)
    # sobrancelha por cima, corta o olho na diagonal
    forma("marinho", reg, [(dentro - e * 0.002 * m, y + 0.0006 * m), (fora + e * 0.003 * m, alto + 0.0012 * m),
                           (fora + e * 0.003 * m, 0.0195), (dentro - e * 0.002 * m, 0.0195)])


for reg, espelho in ((LADO, False), (LADO_D, True)):
    # máscara com os olhos, na frente
    fora = [(-0.2525, -0.0045), (-0.2460, 0.0135), (-0.2380, 0.0200), (-0.1800, 0.0200), (-0.1740, 0.0135),
            (-0.1805, -0.0080), (-0.1880, -0.0145), (-0.2460, -0.0145)]
    cz, cy = -0.2130, 0.0030
    forma("creme", reg, [(cz + (z - cz) * 1.06, cy + (y - cy) * 1.13) for z, y in fora])
    forma("marinho", reg, fora)
    for e in (-1, 1):
        olho(reg, cz + e * 0.0150, 0.0020, e, 1.05)
    # nome
    nome(reg, "METRALHAPING", -0.0660, -0.0065, 0.0182, 0.0040, espelho)
    # fio de luz com degrau, da coronha até a boca: por ele correm os pings
    fio = [(0.0640, -0.0190), (-0.0350, -0.0190), (-0.0460, -0.0262), (-0.2600, -0.0262)]
    linha("sulco", reg, fio, 0.0078)
    linha("luz", reg, fio, 0.0040)
    # respiros atrás
    for i in range(3):
        z = 0.0395 + i * 0.0095
        forma("sulco", reg, inclinado(z, z + 0.0120, -0.0065, 0.0120))

# bico creme: três rasgos inclinados com o fundo marinho
for i in range(3):
    z = -0.3125 + i * 0.0140
    forma("sulco", BICO, inclinado(z, z + 0.0250, -0.0230, 0.0195))
    forma("marinho", BICO, inclinado(z + 0.0018, z + 0.0232, -0.0208, 0.0173))

# tambor: tampa marinho com o sinal do ping (três ondas e o ponto)
z, y = -0.114, -0.082
bola("sulco", TAMBOR, z, y, 0.0375)
bola("marinho", TAMBOR, z, y, 0.0355)
for r in (0.0125, 0.0215, 0.0305):
    arco("luz", TAMBOR, z, y - 0.0145, r, 0.0052, 44, 136)
bola("luz", TAMBOR, z, y - 0.0145, 0.0048)

img = Image.merge("RGB", [q.resize((L, A), Image.LANCZOS) for q in (vermelho, verde, azul)])
saida = Path(__file__).resolve().parent.parent / "dados" / "armas_tex" / "metralhaping_turbo.png"
saida.parent.mkdir(exist_ok=True)
img.save(saida)
print(saida, saida.stat().st_size)
