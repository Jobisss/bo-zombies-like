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
