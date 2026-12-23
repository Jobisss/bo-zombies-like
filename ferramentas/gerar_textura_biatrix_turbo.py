"""Desenha as gravuras da BIATRIX do 2º turbo (dados/armas_tex/biatrix_turbo.png).
Vermelho = tinta creme do letreiro, verde = luz, azul = sulco escuro.
Uso: python3 ferramentas/gerar_textura_biatrix_turbo.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

L, A, S = 1024, 1024, 3  # tamanho final e folga para suavizar
# Pedaços da imagem (x0, y0, x1, y1). Precisam bater com ModeloBiatrixTurbo.
LADO = (0, 0, 1024, 430)        # culatra: u = da frente para trás, v = de cima para baixo
LADO_D = (0, 450, 1024, 880)    # o mesmo desenho, espelhado para o lado direito
GARRA = (0, 900, 260, 1020)

canais = [Image.new("L", (L * S, A * S), 0) for _ in range(3)]
desenhos = [ImageDraw.Draw(c) for c in canais]
TINTAS = {"nada": (0, 0, 0), "osso": (255, 0, 0), "luz": (0, 255, 0), "sulco": (0, 0, 255)}


def ponto(reg, u, v):
    a, b, c, d = reg
    return (a + u * (c - a)) * S, (b + v * (d - b)) * S


def forma(tinta, reg, pts):
    p = [ponto(reg, *q) for q in pts]
    for d, v in zip(desenhos, TINTAS[tinta]):
        d.polygon(p, fill=v)


def risco(tinta, reg, pts, m0, m1=None):
    """Risco de grossura m0 a m1 (em pixels da imagem final)."""
    p = [ponto(reg, *q) for q in pts]
    m1 = m0 if m1 is None else m1
    for i in range(len(p) - 1):
        n = max(2, round(math.dist(p[i], p[i + 1]) / (1.5 * S)))
        for k in range(n + 1):
            f = k / n
            x, y = (p[i][j] + (p[i + 1][j] - p[i][j]) * f for j in (0, 1))
            w = (m0 + (m1 - m0) * (i + f) / (len(p) - 1)) * S / 2
            for d, v in zip(desenhos, TINTAS[tinta]):
                d.ellipse((x - w, y - w, x + w, y + w), fill=v)


LETRAS = {
    "B": (.80, [[(0, 0), (0, 1), (.62, 1), (.86, .86), (.86, .64), (.62, .52), (0, .52)], [(.62, .52), (1, .38), (1, .14), (.70, 0), (0, 0)]]),
    "I": (.10, [[(.5, 0), (.5, 1)]]),
    "A": (.90, [[(0, 0), (.5, 1), (1, 0)], [(.20, .34), (.80, .34)]]),
    "T": (.82, [[(0, 1), (1, 1)], [(.5, 1), (.5, 0)]]),
    "R": (.82, [[(0, 0), (0, 1), (.66, 1), (.95, .84), (.95, .60), (.66, .46), (0, .46)], [(.50, .46), (1, 0)]]),
    "X": (.86, [[(0, 0), (1, 1)], [(0, 1), (1, 0)]]),
}


def lado(reg, espelho):
    """A culatra inteira. u e v em fração do pedaço; o espelho deixa o nome legível do lado direito."""
    def m(pts):
        return [(1 - u if espelho else u, v) for u, v in pts]

    # letreiro de estêncil: traço grosso com o corte da máscara
    texto, folga = "BIATRIX", 0.46
    total = sum(LETRAS[c][0] for c in texto) + folga * (len(texto) - 1)
    x, u0, u1, v0, v1 = 0.0, 0.130, 0.790, 0.660, 0.335
    for c in texto:
        w, riscos = LETRAS[c]
        for r in riscos:
            risco("osso", reg, m([(u0 + (u1 - u0) * (x + a * w) / total, v0 + (v1 - v0) * b) for a, b in r]), 31)
        meio = u0 + (u1 - u0) * (x + w / 2) / total
        if c != "I":
            apaga(reg, m([(meio - 0.004, 0.26), (meio + 0.004, 0.26), (meio + 0.004, 0.75), (meio - 0.004, 0.75)]))
        else:
            apaga(reg, m([(meio - 0.03, 0.488), (meio + 0.03, 0.488), (meio + 0.03, 0.508), (meio - 0.03, 0.508)]))
        x += w + folga
    # friso aceso em cima e embaixo do nome, com um degrau
    for y, s in ((0.215, 1), (0.785, -1)):
        risco("sulco", reg, m([(0.075, y), (0.55, y), (0.585, y + 0.035 * s), (0.80, y + 0.035 * s)]), 13)
        risco("luz", reg, m([(0.085, y), (0.548, y), (0.583, y + 0.035 * s), (0.79, y + 0.035 * s)]), 6)
    # grelha de respiro atrás do nome
    for k in range(4):
        u = 0.838 + 0.026 * k
        forma("sulco", reg, m([(u, 0.64), (u + 0.022, 0.36), (u + 0.034, 0.36), (u + 0.012, 0.64)]))
    # parafusos nos cantos
    for u, v in ((0.055, 0.30), (0.055, 0.70), (0.90, 0.235), (0.90, 0.755)):
        bola("sulco", reg, m([(u, v)])[0], 11)
        bola("osso", reg, m([(u, v)])[0], 5)


def bola(tinta, reg, onde, r):
    x, y = ponto(reg, *onde)
    for d, v in zip(desenhos, TINTAS[tinta]):
        d.ellipse((x - r * S, y - r * S, x + r * S, y + r * S), fill=v)


def apaga(reg, pts):
    forma("nada", reg, pts)


lado(LADO, False)
lado(LADO_D, True)
# garra: duas listras de aviso
for u in (0.52, 0.66):
    forma("osso", GARRA, [(u, 0.0), (u + 0.07, 0.0), (u + 0.02, 1.0), (u - 0.05, 1.0)])

img = Image.merge("RGB", [q.resize((L, A), Image.LANCZOS) for q in canais])
saida = Path(__file__).resolve().parent.parent / "dados" / "armas_tex" / "biatrix_turbo.png"
img.save(saida)
print(saida, saida.stat().st_size)
