"""Desenha as gravuras da BIATRIX do 2º turbo (dados/armas_tex/biatrix_turbo.png).
Vermelho = verde escuro, verde = seiva acesa, azul = sulco escuro.
Uso: python3 ferramentas/gerar_textura_biatrix_turbo.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

L, A, S = 1024, 1024, 3  # tamanho final e folga para suavizar
# Pedaços da imagem (x0, y0, x1, y1). Precisam bater com ModeloBiatrixTurbo.
CABECA = (0, 0, 640, 512)       # u = da dobra à ponta da boca, v = de um lado ao outro da casca
FOLHA = (660, 0, 1000, 220)     # u = do cabo à ponta, v = largura
PLACA = (0, 530, 512, 760)
PLACA_D = (0, 780, 512, 1010)   # o mesmo letreiro, espelhado para o lado direito

canais = [Image.new("L", (L * S, A * S), 0) for _ in range(3)]
desenhos = [ImageDraw.Draw(c) for c in canais]
TINTAS = {"nada": (0, 0, 0), "escuro": (255, 0, 0), "seiva": (0, 255, 0), "sulco": (0, 0, 255)}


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


def mancha(tinta, reg, u, v, ru, rv, gira=0.0):
    """Pinta oval meio torta."""
    pts = []
    for k in range(40):
        a = math.tau * k / 40
        r = 1 + 0.10 * math.sin(a * 3 + u * 40) + 0.06 * math.sin(a * 5 + v * 30)
        x, y = math.cos(a) * ru * r, math.sin(a) * rv * r
        pts.append((u + x * math.cos(gira) - y * math.sin(gira), v + x * math.sin(gira) + y * math.cos(gira)))
    forma(tinta, reg, pts)


# ---------------------------------------------------------------- casca da cabeça
# faixas escuras que nascem na dobra e correm para a boca
for v, torto in ((0.13, -0.05), (0.30, -0.035), (0.50, 0.0), (0.70, 0.035), (0.87, 0.05)):
    risco("escuro", CABECA, [(0.02, 0.5 + (v - 0.5) * 0.55), (0.22, v), (0.52, v + torto), (0.80, v + torto * 0.6)], 26, 5)
# pintas de seiva, maiores no meio e menores na beira, com contorno
pintas = [(0.40, 0.40, 0.050, 0.050), (0.46, 0.61, 0.058, 0.056), (0.62, 0.49, 0.050, 0.050), (0.27, 0.50, 0.036, 0.040),
          (0.56, 0.24, 0.044, 0.042), (0.60, 0.77, 0.042, 0.042), (0.76, 0.37, 0.036, 0.036), (0.77, 0.63, 0.034, 0.036),
          (0.34, 0.22, 0.034, 0.030), (0.33, 0.79, 0.034, 0.030), (0.73, 0.14, 0.030, 0.026), (0.74, 0.88, 0.030, 0.026),
          (0.48, 0.10, 0.026, 0.022), (0.48, 0.90, 0.026, 0.022)]
for u, v, ru, rv in pintas:
    mancha("sulco", CABECA, u, v, ru + 0.009, rv + 0.011)
    mancha("seiva", CABECA, u, v, ru, rv)

# ---------------------------------------------------------------- folha: nervura acesa e lados riscados
risco("sulco", FOLHA, [(0.02, 0.5), (0.5, 0.49), (0.95, 0.5)], 15, 5)
for u in (0.20, 0.38, 0.56, 0.73):
    for lado in (-1, 1):
        risco("escuro", FOLHA, [(u, 0.5), (u + 0.09, 0.5 + lado * 0.17), (u + 0.13, 0.5 + lado * 0.36)], 11, 4)
risco("seiva", FOLHA, [(0.02, 0.5), (0.5, 0.49), (0.93, 0.5)], 8, 2)

# ---------------------------------------------------------------- plaquinha de jardim com o nome
LETRAS = {
    "B": (.80, [[(0, 0), (0, 1), (.62, 1), (.86, .86), (.86, .64), (.62, .52), (0, .52)], [(.62, .52), (1, .38), (1, .14), (.70, 0), (0, 0)]]),
    "I": (.10, [[(.5, 0), (.5, 1)]]),
    "A": (.90, [[(0, 0), (.5, 1), (1, 0)], [(.20, .34), (.80, .34)]]),
    "T": (.82, [[(0, 1), (1, 1)], [(.5, 1), (.5, 0)]]),
    "R": (.82, [[(0, 0), (0, 1), (.66, 1), (.95, .84), (.95, .60), (.66, .46), (0, .46)], [(.50, .46), (1, 0)]]),
    "X": (.86, [[(0, 0), (1, 1)], [(0, 1), (1, 0)]]),
}


def letreiro(reg, espelho):
    texto, folga = "BIATRIX", 0.42
    total = sum(LETRAS[c][0] for c in texto) + folga * (len(texto) - 1)
    x, u0, u1, v0, v1 = 0.0, 0.115, 0.885, 0.72, 0.27
    for c in texto:
        w, riscos = LETRAS[c]
        for r in riscos:
            pts = []
            for a, b in r:
                u = u0 + (u1 - u0) * (x + a * w) / total
                pts.append((1 - u if espelho else u, v0 + (v1 - v0) * b))
            risco("escuro", reg, pts, 21)
        x += w + folga
    # moldura e dois pregos
    q = [(0.045, 0.10), (0.955, 0.10), (0.955, 0.90), (0.045, 0.90), (0.045, 0.10)]
    risco("sulco", reg, q, 5)
    for u in (0.045, 0.955):
        mancha("sulco", reg, u, 0.5, 0.022, 0.050)


letreiro(PLACA, False)
letreiro(PLACA_D, True)

img = Image.merge("RGB", [q.resize((L, A), Image.LANCZOS) for q in canais])
saida = Path(__file__).resolve().parent.parent / "dados" / "armas_tex" / "biatrix_turbo.png"
img.save(saida)
print(saida, saida.stat().st_size)
