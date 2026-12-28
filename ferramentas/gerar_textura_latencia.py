"""Gravuras da Latência Zero (dados/armas_tex/latencia_zero.png): a lateral do corpo do rifle.

Vermelho = luz acesa, verde = creme, azul = traço escuro. Em cima o lado esquerdo, embaixo o direito.
Os cantos batem com ModeloLatencia.REGIOES: z de -0,42 a 0,08 e y de -0,045 a 0,095.
Uso: python3 ferramentas/gerar_textura_latencia.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

PASTA = Path(__file__).resolve().parent.parent / "dados" / "armas_tex"
L, A, S = 1024, 584, 4
Z0, Z1, Y0, Y1 = -0.42, 0.08, -0.045, 0.095
FOLHA = 287  # altura de cada lado
NEGRITO = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
LUZ, CREME, TINTA = 0, 1, 2

canais = [Image.new("L", (L * S, A * S), 0) for _ in range(3)]
d = [ImageDraw.Draw(c) for c in canais]


def lado(topo, espelha):
    def p(z, y):
        u = (z - Z0) / (Z1 - Z0)
        return u * L * S, (topo + (Y1 - y) / (Y1 - Y0) * FOLHA) * S

    def linha(canal, pts, w):
        q = [p(*k) for k in pts]
        d[canal].line(q, fill=255, width=round(w * S), joint="curve")
        for x, y in (q[0], q[-1]):
            d[canal].ellipse((x - w * S / 2, y - w * S / 2, x + w * S / 2, y + w * S / 2), fill=255)

    def placa(canal, z0, y0, z1, y1, raio):
        (a, b), (c, e) = p(z0, y1), p(z1, y0)
        d[canal].rounded_rectangle((a, b, c, e), raio * S, fill=255)

    # respiros claros, com contorno, perto do cano
    for i in range(3):
        z = -0.348 + i * 0.030
        linha(TINTA, [(z, 0.016), (z + 0.010, 0.054)], 40)
        linha(CREME, [(z, 0.016), (z + 0.010, 0.054)], 26)
    # emenda da carcaça e parafusos
    linha(TINTA, [(-0.40, -0.004), (-0.262, -0.006), (-0.236, 0.022), (-0.226, 0.072), (-0.212, 0.080), (-0.066, 0.074), (-0.056, 0.066), (-0.050, 0.014), (-0.066, 0.002), (-0.226, 0.002)], 5)
    for z, y in ((-0.392, 0.030), (-0.040, 0.060)):
        placa(TINTA, z - .0045, y - .0045, z + .0045, y + .0045, 9)
    # luzes do roteador: três acesas, uma apagada
    for i in range(4):
        z = -0.034 + i * 0.0175
        placa(TINTA, z - .0066, -.0035, z + .0066, .0105, 14)
        placa(LUZ if i < 3 else CREME, z - .0042, -.0010, z + .0042, .0080, 9)
    if espelha:  # do lado direito, o nome (o esquerdo tem o chip)
        placa(TINTA, -0.208, .014, -0.074, .064, 18)
        placa(CREME, -0.204, .018, -0.078, .060, 13)
        x0, y0 = p(-0.204, .060)
        x1, y1 = p(-0.078, .018)
        t = Image.new("L", (round(x1 - x0), round(y1 - y0)), 0)
        ImageDraw.Draw(t).text((t.width / 2, t.height / 2), "0 ms", font=ImageFont.truetype(NEGRITO, 78 * S), fill=255, anchor="mm")
        t = t.transpose(Image.FLIP_LEFT_RIGHT)
        cheio = Image.new("L", t.size, 255)
        canais[TINTA].paste(cheio, (round(x0), round(y0)), t)
        canais[CREME].paste(Image.new("L", t.size, 0), (round(x0), round(y0)), t)


lado(2, False)
lado(294, True)
Image.merge("RGB", [c.resize((L, A), Image.LANCZOS) for c in canais]).save(PASTA / "latencia_zero.png")
print(PASTA / "latencia_zero.png")
