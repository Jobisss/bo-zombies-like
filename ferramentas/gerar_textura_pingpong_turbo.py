"""Desenha as gravuras das pistolas de raio, a Ping & Pong do 2º turbo (dados/armas_tex/pingpong_turbo.png).
Vermelho = creme, verde = dourado, azul = sombra escura. Quatro laterais: Ping e Pong, esquerda e direita.
Uso: python3 ferramentas/gerar_textura_pingpong_turbo.py
"""
from pathlib import Path
import math

from PIL import Image, ImageDraw

S = 3  # folga para suavizar
PASTA = Path(__file__).resolve().parent.parent / "dados" / "armas_tex"

# letras de quina viva, cada traço um polígono: (largura, [polígonos]) com x da esquerda e y do pé, de 0 a 1
LETRAS = {
    "P": (.78, [[(0, 0), (0, 1), (.84, 1), (1, .84), (1, .46), (.84, .32), (.34, .32), (.34, 0)]], [[(.34, .54), (.34, .78), (.66, .78), (.66, .54)]]),
    "I": (.30, [[(.05, 0), (.05, 1), (.95, 1), (.95, 0)]], []),
    "N": (.86, [[(0, 0), (0, 1), (.32, 1), (.68, .48), (.68, 1), (1, 1), (1, 0), (.68, 0), (.32, .52), (.32, 0)]], []),
    "G": (.84, [[(.16, 0), (0, .16), (0, .84), (.16, 1), (1, 1), (1, .76), (.34, .76), (.34, .24), (.66, .24), (.66, .36), (.50, .36), (.50, .58), (1, .58), (1, 0)]], []),
    "O": (.86, [[(.16, 0), (0, .16), (0, .84), (.16, 1), (.84, 1), (1, .84), (1, .16), (.84, 0)]], []),
}
RAIO = [(.52, 1.0), (.10, .44), (.44, .44), (.26, 0), (.92, .60), (.56, .60), (.84, 1.0)]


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


CREME, OURO, SOMBRA, NADA = (255, 0, 0), (0, 255, 0), (0, 0, 255), (0, 0, 0)


def lateral(t, x0, y0, nome, espelho):
    """O nome em letras de quina viva cortadas por um raio dourado. A frente da arma fica em u = 0."""
    L, A = 508, 250

    def p(u, v):
        """u = da frente da arma para trás."""
        return x0 + u * L, y0 + v * A

    # moldura do painel: filete escuro com o canto cortado e rebites
    canto = [(.12, .20), (.70, .17), (.93, .34), (.93, .84), (.86, .90), (.16, .90), (.075, .56)]
    t.risco(SOMBRA, [p(u, v) for u, v in canto + canto[:1]], 6)
    for u, v in ((.90, .40), (.90, .82), (.17, .84)):
        t.bola(SOMBRA, *p(u, v), 8)
        t.bola(CREME, *p(u, v), 4)

    folga, base, alto = .13, .80, .46
    u0, u1 = .175, .855
    total = sum(LETRAS[c][0] for c in nome) + folga * (len(nome) - 1)

    def desenhar(soma, sombra):
        x = 0.0
        for c in nome:
            w, cheios, furos = LETRAS[c]

            def f(a, b):
                # do lado direito a frente da arma fica à direita: o nome começa atrás
                lido = u0 + (u1 - u0) * (x + a * w) / total + .035 * b
                u = 1 - lido if espelho else lido
                q = p(u, base - alto * b)
                return q[0] + soma[0], q[1] + soma[1]
            for poli in cheios:
                t.forma(SOMBRA if sombra else CREME, [f(a, b) for a, b in poli])
            if not sombra:
                for poli in furos:
                    t.forma(SOMBRA, [f(a, b) for a, b in poli])
            if c == "O":
                # no miolo do O fica o raio
                if not sombra:
                    t.forma(SOMBRA, [f(.22 + a * .56, .16 + b * .68) for a, b in ((0, 0), (0, 1), (1, 1), (1, 0))])
                    t.forma(OURO, [f(.18 + a * .64, .04 + b * .92) for a, b in RAIO])
            x += w + folga

    desenhar((6, 8), True)
    desenhar((0, 0), False)

    # risca de raio dourada por baixo do nome, até a frente
    zig = [(.03, .13), (.30, .10), (.27, .155), (.50, .075), (.47, .13), (.72, .06)]
    pts = [p(u, v) for u, v in zig]
    t.risco(SOMBRA, [(x + 3, y + 5) for x, y in pts], 11)
    t.risco(OURO, pts, 9)


g = Tela(1024, 512)
for i, n in enumerate(("PING", "PONG")):
    lateral(g, 0, i * 258, n, False)
    lateral(g, 516, i * 258, n, True)
g.salvar("pingpong_turbo.png")
