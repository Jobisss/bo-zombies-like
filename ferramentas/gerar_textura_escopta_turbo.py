"""Desenha as gravuras da EscoPTa do 2º turbo (dados/armas_tex/escopta_turbo.png).
Vermelho = tinta creme, verde = ouro, azul = sombra do letreiro.
Uso: python3 ferramentas/gerar_textura_escopta_turbo.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

L, A, S = 1024, 1024, 3  # tamanho final e folga para suavizar
# Pedaços da imagem (x0, y0, x1, y1). Precisam bater com ModeloEscoptaTurbo.
LADO = (0, 0, 1024, 470)       # u = da frente para trás, v = de cima para baixo
LADO_D = (0, 480, 1024, 950)   # espelhado: o nome fica legível dos dois lados

canais = [Image.new("L", (L * S, A * S), 0) for _ in range(3)]
desenhos = [ImageDraw.Draw(c) for c in canais]
TINTAS = {"nada": (0, 0, 0), "creme": (255, 0, 0), "ouro": (0, 255, 0), "sombra": (0, 0, 255)}

LETRAS = {
    "E": (.72, [[(1, 1), (0, 1), (0, 0), (1, 0)], [(0, .5), (.82, .5)]]),
    "S": (.80, [[(1, .84), (.70, 1), (.28, 1), (0, .80), (.10, .60), (.88, .42), (1, .20), (.72, 0), (.28, 0), (0, .16)]]),
    "C": (.80, [[(1, .80), (.72, 1), (.30, 1), (0, .74), (0, .26), (.30, 0), (.72, 0), (1, .20)]]),
    "P": (.80, [[(0, 0), (0, 1), (.64, 1), (1, .82), (1, .56), (.64, .40), (0, .40)]]),
    "T": (.84, [[(0, 1), (1, 1)], [(.5, 1), (.5, 0)]]),
    "A": (.90, [[(0, 0), (.5, 1), (1, 0)], [(.20, .32), (.80, .32)]]),
}


def lado(reg, espelho):
    def ponto(u, v):
        a, b, c, d = reg
        return (a + (1 - u if espelho else u) * (c - a)) * S, (b + v * (d - b)) * S

    def forma(tinta, pts):
        for d, v in zip(desenhos, TINTAS[tinta]):
            d.polygon([ponto(*q) for q in pts], fill=v)

    def risco(tinta, pts, grossura, soma=(0, 0)):
        p = [ponto(*q) for q in pts]
        p = [(x + soma[0] * S, y + soma[1] * S) for x, y in p]
        for i in range(len(p) - 1):
            n = max(2, round(math.dist(p[i], p[i + 1]) / (1.5 * S)))
            for k in range(n + 1):
                x, y = (p[i][j] + (p[i + 1][j] - p[i][j]) * k / n for j in (0, 1))
                w = grossura * S / 2
                for d, v in zip(desenhos, TINTAS[tinta]):
                    d.ellipse((x - w, y - w, x + w, y + w), fill=v)

    def estrela(tinta, u, v, raio, soma=(0, 0)):
        x, y = ponto(u, v)
        pts = []
        for i in range(10):
            a = -math.pi / 2 + math.pi * i / 5
            r = raio * S * (1 if i % 2 == 0 else 0.46)
            pts.append((x + math.cos(a) * r + soma[0] * S, y + math.sin(a) * r + soma[1] * S))
        for d, c in zip(desenhos, TINTAS[tinta]):
            d.polygon(pts, fill=c)

    # letreiro de cartaz: ESC, estrela no lugar do O, PT maior em ouro, A; sombra dura por baixo
    itens = [("E", 0), ("S", 0), ("C", 0), ("*", 0), ("P", 1), ("T", 1), ("A", 0)]
    folga = 0.34
    larg = [1.02 if c == "*" else LETRAS[c][0] * (1.16 if g else 1.0) for c, g in itens]
    total = sum(larg) + folga * (len(itens) - 1)
    u0, u1 = 0.085, 0.885
    for passo in ("sombra", "tinta"):
        x = 0.0
        for (c, grande), w in zip(itens, larg):
            v0, v1 = (0.735, 0.245) if grande else (0.700, 0.330)
            f = lambda a, b: (u0 + (u1 - u0) * (x + a * w) / total, v0 + (v1 - v0) * b)
            cor = passo if passo == "sombra" else ("ouro" if grande or c == "*" else "creme")
            soma = (-7 if espelho else 7, 9) if passo == "sombra" else (0, 0)
            grossura = 39 if grande else 33
            if c == "*":
                estrela(cor, *f(0.5, 0.47), 84, soma)
            else:
                for r in LETRAS[c][1]:
                    risco(cor, [f(a, b) for a, b in r], grossura, soma)
            x += w + folga
    # filete de ouro embaixo e rebites
    risco("ouro", [(0.05, 0.875), (0.80, 0.875)], 9)
    risco("creme", [(0.05, 0.915), (0.76, 0.915)], 5)


lado(LADO, False)
lado(LADO_D, True)
img = Image.merge("RGB", [q.resize((L, A), Image.LANCZOS) for q in canais])
saida = Path(__file__).resolve().parent.parent / "dados" / "armas_tex" / "escopta_turbo.png"
img.save(saida)
print(saida, saida.stat().st_size)
