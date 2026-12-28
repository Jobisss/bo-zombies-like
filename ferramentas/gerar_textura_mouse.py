"""Desenha as gravuras do Mouse Bumerangue, vistas de cima (dados/armas_tex/mouse_bumerangue.png e a do 2º turbo).
A frente do mouse fica em cima da imagem. Uso: python3 ferramentas/gerar_textura_mouse.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

S = 4
PASTA = Path(__file__).resolve().parent.parent / "dados" / "armas_tex"
LARG, ALT = 256, 307  # 0,20 x 0,24 m
SETA = [(0, 0), (0, 16.4), (3.9, 12.8), (6.5, 18.8), (9.4, 17.5), (6.8, 11.7), (12, 11.7)]  # ponteiro clássico


def p(x, z):
    """Metros para pontos da imagem grande."""
    return (x + .10) / .20 * LARG * S, (z + .12) / .24 * ALT * S


class Tela:
    def __init__(self):
        self.canais = [Image.new("L", (LARG * S, ALT * S), 0) for _ in range(3)]
        self.d = [ImageDraw.Draw(c) for c in self.canais]

    def forma(self, canal, pts):
        for i, d in enumerate(self.d):
            d.polygon([p(*q) for q in pts], fill=255 if i == canal else 0)

    def contorno(self, canal, pts, largura):
        linha = [p(*q) for q in pts] + [p(*pts[0])]
        w = largura / .20 * LARG * S
        for i, d in enumerate(self.d):
            d.line(linha, fill=255 if i == canal else 0, width=round(w))
            for x, y in linha:
                d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255 if i == canal else 0)

    def salvar(self, nome):
        img = Image.merge("RGB", [c.resize((LARG, ALT), Image.LANCZOS) for c in self.canais])
        img.save(PASTA / nome)
        print(PASTA / nome)


def seta(t, x, z, tam):
    pts = [(x + (a - 5) / 19 * tam, z + (b - 9) / 19 * tam) for a, b in SETA]
    t.contorno(2, pts, .0062)
    t.forma(0, pts)


t = Tela()
seta(t, 0.0, .062, .046)
t.salvar("mouse_bumerangue.png")


def trilha(t, pts, largura=.0030):
    """Trilha de circuito, dos dois lados, com um ponto na ponta."""
    for lado in (-1, 1):
        linha = [p(x * lado, z) for x, z in pts]
        w = largura / .20 * LARG * S
        d = t.d[0]
        d.line(linha, fill=255, width=round(w), joint="curve")
        x, y = linha[-1]
        d.ellipse((x - w * 1.5, y - w * 1.5, x + w * 1.5, y + w * 1.5), fill=255)


# rato: circuito aceso nas costas (vermelho = neon) e o ponteiro branco no meio (verde)
t = Tela()
trilha(t, [(.012, .016), (.012, .030), (.034, .050), (.034, .074)])
trilha(t, [(.026, .014), (.026, .026), (.052, .048), (.052, .062)])
trilha(t, [(.042, .012), (.066, .032), (.066, .044)])
trilha(t, [(.010, .104), (.010, .092), (.024, .084)])
pts = [((a - 5) / 19 * .044, .062 + (b - 9) / 19 * .044) for a, b in SETA]
t.contorno(2, pts, .0085)
t.forma(1, pts)
# marcas de unha no botão esquerdo
for k in range(3):
    x = -.062 + k * .0115
    t.forma(2, [(x, -.070 + k * .004), (x + .0032, -.068 + k * .004), (x + .0125, -.030 + k * .004), (x + .0095, -.028 + k * .004)])
t.salvar("mouse_turbo.png")
