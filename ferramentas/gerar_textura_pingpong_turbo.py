"""Desenha as gravuras da Ping & Pong do 2º turbo (dados/armas_tex/pingpong_turbo.png) e os letreiros
que saltam nos golpes (dados/armas_tex/pingpong_letras.png).
Gravuras: vermelho = creme, verde = laranja da bolinha, azul = sombra escura.
Letreiros: vermelho = letra, verde = contorno.
Uso: python3 ferramentas/gerar_textura_pingpong_turbo.py
"""
from pathlib import Path
import math

from PIL import Image, ImageDraw

S = 3  # folga para suavizar
PASTA = Path(__file__).resolve().parent.parent / "dados" / "armas_tex"

LETRAS = {
    "P": (.80, [[(0, 0), (0, 1)], [(0, 1), (.62, 1), (1, .92), (1, .50), (.62, .42), (0, .42)]]),
    "I": (.10, [[(.5, 0), (.5, .56)]]),
    "I!": (.10, [[(.5, 0), (.5, 1)]]),
    "N": (.86, [[(0, 0), (0, 1), (1, 0), (1, 1)]]),
    "G": (.88, [[(1, .82), (.74, 1), (.28, 1), (0, .76), (0, .24), (.28, 0), (.74, 0), (1, .20), (1, .46), (.62, .46)]]),
    "O": (.92, [[(.30, 0), (0, .26), (0, .74), (.30, 1), (.70, 1), (1, .74), (1, .26), (.70, 0), (.30, 0)]]),
    "T": (.80, [[(0, 1), (1, 1)], [(.5, 1), (.5, 0)]]),
    "!": (.06, [[(.5, 1), (.5, .40)], [(.5, .03), (.5, 0)]]),
}
NUMEROS = {
    "0": [[(.30, 0), (0, .24), (0, .76), (.30, 1), (.70, 1), (1, .76), (1, .24), (.70, 0), (.30, 0)]],
    "1": [[(.16, .74), (.56, 1), (.56, 0)], [(.16, 0), (.94, 0)]],
    "2": [[(0, .78), (.28, 1), (.72, 1), (1, .78), (1, .60), (0, 0), (1, 0)]],
    "3": [[(0, .86), (.28, 1), (.72, 1), (1, .80), (.90, .58), (.45, .53), (.90, .46), (1, .22), (.72, 0), (.28, 0), (0, .14)]],
    "4": [[(.74, 0), (.74, 1)], [(.74, 1), (0, .32)], [(0, .32), (1, .32)]],
    "5": [[(.94, 1), (.08, 1), (.02, .56), (.66, .62), (1, .42), (1, .20), (.70, 0), (.26, 0), (0, .14)]],
    "6": [[(.90, .92), (.60, 1), (.28, .94), (0, .56), (0, .24), (.30, 0), (.70, 0), (1, .22), (1, .40), (.70, .58), (.30, .56), (.02, .34)]],
    "7": [[(0, 1), (1, 1), (.36, 0)]],
    "8": [[(.30, .54), (.04, .74), (.30, 1), (.70, 1), (.96, .74), (.70, .54), (.30, .54), (0, .26), (.30, 0), (.70, 0), (1, .26), (.70, .54)]],
    "9": [[(.10, .08), (.40, 0), (.72, .06), (1, .44), (1, .76), (.70, 1), (.30, 1), (0, .78), (0, .60), (.30, .42), (.70, .44), (.98, .66)]],
}


def redondo(pts):
    """Corta os cantos duas vezes: a letra de quinas vira letra de cartum."""
    if len(pts) < 4:
        return pts
    fechado = pts[0] == pts[-1]
    for _ in range(2):
        novo = [] if fechado else [pts[0]]
        for a, b in zip(pts, pts[1:]):
            novo += [tuple(a[i] + (b[i] - a[i]) * k for i in (0, 1)) for k in (.25, .75)]
        pts = novo + [novo[0] if fechado else pts[-1]]
    return pts


for _tabela in (NUMEROS, {c: r for c, (_, r) in LETRAS.items() if c != "N"}):
    for _riscos in _tabela.values():
        _riscos[:] = [redondo(r) for r in _riscos]


class Tela:
    def __init__(self, larg, alt):
        self.larg, self.alt = larg, alt
        self.canais = [Image.new("L", (larg * S, alt * S), 0) for _ in range(3)]
        self.desenhos = [ImageDraw.Draw(c) for c in self.canais]

    def forma(self, cor, pts):
        for d, v in zip(self.desenhos, cor):
            d.polygon([(x * S, y * S) for x, y in pts], fill=v)

    def bola(self, cor, x, y, r):
        for d, v in zip(self.desenhos, cor):
            d.ellipse(((x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S), fill=v)

    def risco(self, cor, pts, grossura):
        for a, b in zip(pts, pts[1:]):
            n = max(2, round(math.dist(a, b) / 1.5))
            for k in range(n + 1):
                self.bola(cor, a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n, grossura / 2)

    def salvar(self, nome):
        img = Image.merge("RGB", [c.resize((self.larg, self.alt), Image.LANCZOS) for c in self.canais])
        img.save(PASTA / nome)
        print(PASTA / nome, (PASTA / nome).stat().st_size)


CREME, LARANJA, SOMBRA = (255, 0, 0), (0, 255, 0), (0, 0, 255)


def lateral(t, x0, y0, nome, espelho):
    """Lateral de uma pistola: o nome inclinado, com a bolinha no pingo do I ou no lugar do O, e o
    caminho da bola quicando por baixo. A frente da arma fica em u = 0."""
    L, A = 508, 154

    def p(u, v):
        """u = da frente da arma para trás."""
        return x0 + u * L, y0 + v * A

    itens = list(nome)
    folga, alto, grossura = .40, .50, 20
    larg = [LETRAS[c][0] for c in itens]
    total = sum(larg) + folga * (len(itens) - 1)
    u0, u1, base = .17, .80, .74
    for soma, sombra in (((-5 if espelho else 5, 7), True), ((0, 0), False)):
        x = 0.0
        for c, w in zip(itens, larg):
            def f(a, b):
                # do lado direito a frente da arma fica à direita: o nome começa atrás
                lido = (x + a * w) / total
                q = p(1 - u0 - (u1 - u0) * lido if espelho else u0 + (u1 - u0) * lido, base - alto * b)
                return q[0] + soma[0] + (-7 if espelho else 7) * b, q[1] + soma[1]
            cor = SOMBRA if sombra else CREME
            if c == "O":
                centro = f(.5, .5)
                t.bola(SOMBRA if sombra else LARANJA, *centro, 42)
                if not sombra:
                    t.risco(CREME, [(centro[0] + (-27 if espelho else 27) * math.cos(a / 10), centro[1] + 27 * math.sin(a / 10)) for a in range(33, 45)], 9)
            else:
                for r in LETRAS[c][1]:
                    t.risco(cor, [f(a, b) for a, b in r], grossura)
                if c == "I":
                    t.bola(SOMBRA if sombra else LARANJA, *f(.5, .98), 17)
            x += w + folga
    # a bola quicando até a boca: arcos de pontinhos que diminuem
    for i in range(26):
        u = .90 - i * .034
        arco = abs(math.sin(i * math.pi / 8.0)) * .13
        if .03 < u:
            t.bola(CREME, *p(u, .93 - arco * .55), 2.6)
    # ondas do sinal na frente, o símbolo da dupla
    c = p(.075, .52)
    para = 0 if nome == "PING" else math.pi
    t.bola(LARANJA, *c, 7)
    for r in (17, 28):
        t.risco(CREME, [(c[0] + r * math.cos(para + a / 20), c[1] + r * math.sin(para + a / 20)) for a in range(-16, 17)], 6)


g = Tela(1024, 512)
lateral(g, 0, 0, "PING", False)
lateral(g, 516, 0, "PING", True)
lateral(g, 0, 162, "PONG", False)
lateral(g, 516, 162, "PONG", True)
for i, n in enumerate("0123456789"):
    for r in NUMEROS[n]:
        g.risco(CREME, [(i * 102.4 + 24 + a * 54, 336 + 140 - 16 - b * 108) for a, b in r], 19)
g.salvar("pingpong_turbo.png")


# ------------------------------------------------------------------ letreiros dos golpes
def palavra(t, quadro, texto, tam=1.0):
    """Uma célula de 256 x 128: letra gorda inclinada para cima com contorno de tinta."""
    cx, cy = quadro % 4 * 256 + 128, quadro // 4 * 128 + 64
    itens = ["I!" if c == "I" else c for c in texto]
    larg = [LETRAS[c][0] if c in LETRAS else .72 for c in itens]
    folga = .50
    total = sum(larg) + folga * (len(itens) - 1)
    alto = 60 * tam
    passo = min(alto * 1.02, 204 / total)
    for cor, grossura in (((0, 255, 0), 31 * tam), ((255, 255, 0), 15 * tam)):
        x = -total / 2
        for i, (c, w) in enumerate(zip(itens, larg)):
            for r in (LETRAS[c][1] if c in LETRAS else NUMEROS[c]):
                pts = [((x + a * w) * passo + 8 * (b - .5), (.5 - b) * alto - (x + a * w) * 5) for a, b in r]
                t.risco(cor, [(cx + a, cy + b) for a, b in pts], grossura)
            x += w + folga


# 0 PING! 1 PONG! 2 PONTO! e, do 3 em diante, a contagem da troca de bolas (1 a 14)
q = Tela(1024, 640)
for i, texto in enumerate(["PING!", "PONG!", "PONTO!"] + [str(n) for n in range(1, 15)]):
    palavra(q, i, texto, 1.0 if i < 3 else 1.12)
q.salvar("pingpong_letras.png")
