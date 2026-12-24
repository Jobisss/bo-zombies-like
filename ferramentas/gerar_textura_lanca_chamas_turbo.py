"""Desenha as gravuras do Lança-Chamas do 2º turbo, o dragão (dados/armas_tex/lanca_chamas_turbo.png).
Vermelho = tinta creme, verde = amarelo, azul = traço escuro.
Escamas douradas no tanque e o rótulo BAFO.
Uso: python3 ferramentas/gerar_textura_lanca_chamas_turbo.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

L, A, S = 1024, 1024, 3  # tamanho final e folga para suavizar
# Pedaços da imagem (x0, y0, x1, y1). Precisam bater com ModeloLancaChamas.
TANQUE = (0, 0, 1024, 500)      # u = da frente para trás, v = de cima para baixo
TANQUE_D = (0, 510, 1024, 1010)  # espelhado: o rótulo fica legível dos dois lados

canais = [Image.new("L", (L * S, A * S), 0) for _ in range(3)]
desenhos = [ImageDraw.Draw(c) for c in canais]
TINTAS = {"creme": (255, 0, 0), "amarelo": (0, 255, 0), "escuro": (0, 0, 255), "nada": (0, 0, 0)}

LETRAS = {
    "A": (.90, [[(0, 0), (.5, 1), (1, 0)], [(.20, .32), (.80, .32)]]),
    "B": (.76, [[(0, 0), (0, 1), (.62, 1), (.92, .82), (.62, .54), (0, .54)], [(.62, .54), (1, .30), (.66, 0), (0, 0)]]),
    "F": (.70, [[(0, 0), (0, 1), (1, 1)], [(0, .52), (.78, .52)]]),
    "G": (.86, [[(1, .80), (.72, 1), (.30, 1), (0, .74), (0, .26), (.30, 0), (.72, 0), (1, .24), (1, .48), (.60, .48)]]),
    "O": (.86, [[(.30, 0), (0, .28), (0, .72), (.30, 1), (.70, 1), (1, .72), (1, .28), (.70, 0), (.30, 0)]]),
    "P": (.76, [[(0, 0), (0, 1), (.66, 1), (1, .78), (1, .62), (.66, .40), (0, .40)]]),
    "T": (.80, [[(0, 1), (1, 1)], [(.5, 1), (.5, 0)]]),
}


def folha(reg, espelho):
    def ponto(u, v):
        a, b, c, d = reg
        return (a + (1 - u if espelho else u) * (c - a)) * S, (b + v * (d - b)) * S

    def risco(tinta, pts, grossura):
        p = [ponto(*q) for q in pts]
        for i in range(len(p) - 1):
            n = max(2, round(math.dist(p[i], p[i + 1]) / (1.5 * S)))
            for k in range(n + 1):
                x, y = (p[i][j] + (p[i + 1][j] - p[i][j]) * k / n for j in (0, 1))
                w = grossura * S / 2
                for d, v in zip(desenhos, TINTAS[tinta]):
                    d.ellipse((x - w, y - w, x + w, y + w), fill=v)

    def placa(tinta, u0, v0, u1, v1, canto):
        (xa, ya), (xb, yb) = ponto(u0, v0), ponto(u1, v1)
        for d, v in zip(desenhos, TINTAS[tinta]):
            d.rounded_rectangle((min(xa, xb), ya, max(xa, xb), yb), canto * S, fill=v)

    def forma(tinta, pts):
        for d, v in zip(desenhos, TINTAS[tinta]):
            d.polygon([ponto(*q) for q in pts], fill=v)

    # tudo é desenhado para quem lê; na folha espelhada o ponto() já vira o lado
    def palavra(texto, u0, u1, v0, v1, cor, grossura, treme=0.0):
        folga = .34
        total = sum(LETRAS[c][0] for c in texto) + folga * (len(texto) - 1)
        x = 0.0
        for i, c in enumerate(texto):
            sobe = treme * (1 if i % 2 else -1)
            for r in LETRAS[c][1]:
                risco(cor, [(u0 + (u1 - u0) * (x + a * LETRAS[c][0]) / total, v0 + (v1 - v0) * b + sobe) for a, b in r], grossura)
            x += LETRAS[c][0] + folga

    return risco, placa, forma, palavra


for reg, espelho in ((TANQUE, False), (TANQUE_D, True)):
    risco, placa, forma, palavra = folha(reg, espelho)
    # escamas em meia lua no tanque todo; o rótulo entra por cima
    for linha in range(9):
        for i in range(17):
            u = .20 + i * .050 + (linha % 2) * .025
            v = -.02 + linha * .125
            arco = [(u + math.cos(q) * .026, v + math.sin(q) * .085) for q in [math.pi * k / 10 for k in range(11)]]
            risco("escuro" if linha % 2 else "amarelo", arco, 8)
    a, b = (.07, .70) if espelho else (.30, .93)
    placa("escuro", a - .014, .245, b + .014, .855, 40)
    placa("amarelo", a - .002, .270, b + .002, .830, 34)
    placa("creme", a + .014, .300, b - .014, .800, 26)
    e = lambda f: a + (b - a) * f
    palavra("BAFO", e(.10), e(.90), .720, .385, "escuro", 38)

img = Image.merge("RGB", [q.resize((L, A), Image.LANCZOS) for q in canais])
saida = Path(__file__).resolve().parent.parent / "dados" / "armas_tex" / "lanca_chamas_turbo.png"
img.save(saida)
print(saida, saida.stat().st_size)
