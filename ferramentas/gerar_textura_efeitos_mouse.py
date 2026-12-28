"""Figuras dos efeitos do Mouse Bumerangue do 2º turbo (scripts/selecao_mouse.gd).

dados/armas_tex/mouse_efeitos.png, 512x320: em cima, a janela "Excluir seleção?" (512x256);
embaixo, quatro quadrinhos de 64: ponteiro, arquivo, pixel e lixeira.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SAIDA = Path(__file__).resolve().parent.parent / "dados" / "armas_tex" / "mouse_efeitos.png"
S = 4
TINTA = (31, 20, 51, 255)
ANIL = (74, 47, 158, 255)
ROSA = (255, 86, 170, 255)
CREME = (255, 246, 226, 255)
CIANO = (84, 226, 250, 255)
NEGRITO = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def e(*v):
    return [round(x * S) for x in v]


def escreve(d, meio, texto, tam, cor):
    d.text(e(*meio), texto, font=ImageFont.truetype(NEGRITO, tam * S), fill=cor, anchor="mm")


img = Image.new("RGBA", (512 * S, 320 * S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

# janela
d.rounded_rectangle(e(6, 6, 506, 250), 26 * S, TINTA)
d.rounded_rectangle(e(16, 16, 496, 240), 18 * S, CREME)
d.rounded_rectangle(e(16, 16, 496, 72), 18 * S, ANIL)
d.rectangle(e(16, 46, 496, 72), ANIL)
d.rectangle(e(16, 72, 496, 79), TINTA)
escreve(d, (96, 44), "Excluir", 30, CREME)
d.rounded_rectangle(e(442, 24, 484, 64), 9 * S, TINTA)
d.rounded_rectangle(e(446, 28, 480, 60), 6 * S, ROSA)
for a, b in (((455, 36), (471, 52)), ((471, 36), (455, 52))):
    d.line(e(*a, *b), fill=CREME, width=5 * S)
escreve(d, (256, 118), "Excluir seleção?", 43, TINTA)
for x, cor, texto, letra in ((62, ROSA, "Sim", CREME), (274, (214, 202, 240, 255), "Não", TINTA)):
    d.rounded_rectangle(e(x, 158, x + 176, 226), 16 * S, TINTA)
    d.rounded_rectangle(e(x + 7, 165, x + 169, 215), 10 * S, cor)
    escreve(d, (x + 88, 189), texto, 34, letra)

# ponteiro: a ponta fica em (5, 4) do quadrinho
y0 = 256
PONTA = [(5, 4), (5, 49), (16, 39), (24, 58), (35, 53), (27, 35), (42, 35)]
p = [(x * S, (y + y0) * S) for x, y in PONTA]
d.polygon(p, TINTA)
d.line(p + p[:2], fill=TINTA, width=5 * S, joint="curve")
DENTRO = [(10, 15), (10, 39), (18, 32), (27, 51), (29, 50), (21, 31), (30, 31)]
d.polygon([(x * S, (y + y0) * S) for x, y in DENTRO], (255, 255, 255, 255))

# arquivo com a orelha dobrada
f = [(74, 4), (102, 4), (118, 20), (118, 60), (74, 60)]
d.polygon([(x * S, (y + y0) * S) for x, y in f], TINTA)
f = [(79, 9), (99, 9), (113, 23), (113, 55), (79, 55)]
d.polygon([(x * S, (y + y0) * S) for x, y in f], CREME)
d.polygon([(x * S, (y + y0) * S) for x, y in [(99, 9), (113, 23), (99, 23)]], CIANO)
for i, larg in enumerate((22, 26, 16)):
    d.rectangle(e(84, y0 + 29 + i * 8, 84 + larg, y0 + 33 + i * 8), ANIL if i < 2 else ROSA)

# pixel (branco: a pintura dá a cor)
d.rectangle(e(134, y0 + 6, 186, y0 + 58), TINTA)
d.rectangle(e(141, y0 + 13, 179, y0 + 51), (255, 255, 255, 255))

# lixeira
d.polygon([(x * S, (y + y0) * S) for x, y in [(200, 16), (248, 16), (243, 61), (205, 61)]], TINTA)
d.polygon([(x * S, (y + y0) * S) for x, y in [(206, 21), (242, 21), (238, 56), (210, 56)]], CIANO)
d.rounded_rectangle(e(197, y0 + 8, 251, y0 + 21), 4 * S, TINTA)
d.rectangle(e(202, y0 + 12, 246, y0 + 17), ROSA)
d.rectangle(e(216, y0 + 3, 232, y0 + 10), TINTA)
for x in (216, 224, 232):
    d.line(e(x, y0 + 28, x, y0 + 50), fill=ANIL, width=4 * S)

# por fora, a cor da borda continua sem opacidade: o corte não ganha franja escura
img = img.resize((512, 320), Image.LANCZOS)
img = Image.merge("RGBA", (*Image.alpha_composite(Image.new("RGBA", img.size, TINTA), img).convert("RGB").split(), img.getchannel("A")))
img.save(SAIDA)
print(SAIDA)
