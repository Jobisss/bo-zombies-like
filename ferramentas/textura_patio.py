"""Desenhos do Pátio e das telas dos monitores (dados/texturas_pecas e dados/texturas), no traço de quadrinho:
  patio.png            atlas 512 opaco (calçada, canteiro, bobina, cone, placas); retângulos iguais aos de scripts/modelos_estacionamento.gd
  patio_pintura.png    atlas 512 com recorte (setas, linhas, manchas, poça, folha de coqueiro)
  ct_piso_asfalto.png  piso do Pátio (2 m)
  ct_piso_carpete.png  carpete do Salão (2 m)
Uso: python3 ferramentas/textura_patio.py   (precisa de pillow e numpy)
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

DADOS = Path(__file__).resolve().parent.parent / "dados"
PASTA = DADOS / "texturas_pecas"
TINTA = (42, 27, 46)
BRANCO = (250, 246, 240)
AMARELO = (247, 204, 84)
E = 3
sorte = random.Random(8)
rng = np.random.default_rng(8)


def fonte(t):
    return ImageFont.truetype("DejaVuSans-Bold.ttf", int(t * E))


def m(*v):
    return [int(k * E) for k in v]


def pedaco(folha, modo, x, y, l, a, cor):
    im = Image.new(modo, (l * E, a * E), cor)
    return im, ImageDraw.Draw(im), lambda: folha.paste(im, (x * E, y * E))


def ruido(n, celulas):
    """Ruído macio que emenda nas bordas, 0 a 1."""
    g = rng.random((celulas, celulas))
    g = np.pad(g, 2, mode="wrap")
    k = Image.fromarray((g * 255).astype(np.uint8)).resize(((celulas + 4) * n // celulas,) * 2, Image.BICUBIC)
    s = 2 * n // celulas
    return np.asarray(k, dtype=float)[s:s + n, s:s + n] / 255


# ---------------------------------------------------------------- pisos (2 x 2 m, emendam)
def asfalto(n=512):
    lum = 1 + np.round((ruido(n, 4) - 0.5) * 4) / 4 * 0.10 + np.round((ruido(n, 11) - 0.5) * 3) / 3 * 0.05
    rgb = np.array([134, 126, 160.0]) * lum[..., None]
    im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for _ in range(420):  # pedrinhas: pontos claros e escuros
        x, y, r = sorte.randint(6, n - 7), sorte.randint(6, n - 7), sorte.choice([1, 1, 2, 2, 3])
        d.ellipse([x - r, y - r, x + r, y + r], fill=sorte.choice([(170, 162, 194), (104, 96, 132), (92, 84, 120)]))
    for _ in range(9):  # risquinhos de nanquim
        x, y = sorte.randint(30, n - 60), sorte.randint(30, n - 40)
        for k in range(sorte.randint(2, 4)):
            d.line([x + k * 7, y, x + k * 7 - 9, y + 13], fill=(84, 74, 112), width=2)
    im.save(DADOS / "texturas" / "ct_piso_asfalto.png")


def carpete(n=1024):
    """Placas de 50 cm com felpa em riscos (cada placa numa direção), tons vizinhos e placas de destaque."""
    im = Image.new("RGB", (n, n))
    p = n // 4
    tons = [(150, 141, 212), (163, 154, 224), (140, 130, 201), (156, 148, 219)]
    destaque = {(1, 0): (118, 104, 184), (2, 2): (118, 104, 184), (3, 1): (206, 148, 204), (0, 3): (118, 104, 184)}
    for j in range(4):
        for i in range(4):
            base = destaque.get((i, j), tons[(i * 2 + j * 3) % 4])
            t = Image.new("RGB", (p, p), base)
            d = ImageDraw.Draw(t)
            # manchas largas de pincel
            for _ in range(5):
                x, y, r = sorte.randint(0, p), sorte.randint(0, p), sorte.randint(30, 70)
                d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=tuple(int(c * sorte.choice([0.97, 1.03])) for c in base))
            # felpa: fileiras de risquinhos em zigue-zague
            for y in range(-4, p, 16):
                for x in range(-6, p, 12):
                    s = 5 if (y // 16) % 2 else -5
                    claro = sorte.random() < 0.5
                    c = tuple(min(255, int(v * (1.09 if claro else 0.9))) for v in base)
                    d.line([x, y, x + s, y + 11], fill=c, width=3)
            if (i, j) in destaque:  # listras finas nas placas de destaque
                for k in (0.3, 0.42, 0.7):
                    d.line([int(p * k), 0, int(p * k), p], fill=(232, 178, 214) if base[0] < 180 else (150, 122, 200), width=9)
            if (i + j) % 2:
                t = t.rotate(90)
            d = ImageDraw.Draw(t)
            # costura: sombra embaixo e à direita, luz em cima e à esquerda
            d.line([0, p - 2, p, p - 2], fill=(96, 84, 150), width=5)
            d.line([p - 2, 0, p - 2, p], fill=(96, 84, 150), width=5)
            d.line([4, 3, p - 8, 3], fill=tuple(min(255, int(c * 1.14)) for c in base), width=3)
            d.line([3, 4, 3, p - 8], fill=tuple(min(255, int(c * 1.14)) for c in base), width=3)
            im.paste(t, (i * p, j * p))
    im.resize((512, 512), Image.LANCZOS).save(DADOS / "texturas" / "ct_piso_carpete.png")


# ---------------------------------------------------------------- atlas opaco
def patio():
    f = Image.new("RGB", (512 * E, 512 * E), (90, 80, 110))
    # calçada: 2 placas de concreto claro com quina e trinca
    im, d, cola = pedaco(f, "RGB", 0, 0, 128, 128, (214, 206, 224))
    for x in (0, 64):
        d.rectangle(m(x + 1, 1, x + 62, 126), fill=(224, 216, 230), outline=(140, 126, 164), width=2 * E)
        d.line(m(x + 5, 6, x + 40, 6), fill=(246, 240, 248), width=2 * E)
        for k in range(3):
            d.line(m(x + 44 + k * 5, 112, x + 38 + k * 5, 121), fill=(150, 136, 172), width=E)
    d.line(m(70, 40, 84, 54, 82, 70, 98, 84), fill=(150, 136, 172), width=2 * E)
    cola()
    im, d, cola = pedaco(f, "RGB", 0, 128, 128, 32, (198, 188, 212))
    d.line(m(0, 3, 128, 3), fill=(240, 234, 246), width=3 * E)
    for x in (0, 64):
        d.line(m(x, 0, x, 32), fill=(130, 116, 154), width=2 * E)
    cola()
    im, d, cola = pedaco(f, "RGB", 0, 160, 128, 32, BRANCO)
    for x in range(-32, 128, 64):
        d.polygon(m(x, 32, x + 32, 32, x + 46, 0, x + 14, 0), fill=AMARELO)
    cola()
    # grama: tufos
    im, d, cola = pedaco(f, "RGB", 128, 0, 128, 128, (86, 158, 84))
    for _ in range(240):
        x, y = sorte.randint(0, 128), sorte.randint(0, 128)
        c = sorte.choice([(120, 196, 96), (66, 132, 78), (146, 214, 110)])
        d.polygon(m(x - 2, y, x + 2, y, x + sorte.randint(-5, 5), y - sorte.randint(7, 13)), fill=c)
    for _ in range(9):
        x, y = sorte.randint(6, 122), sorte.randint(6, 122)
        d.ellipse(m(x - 2, y - 2, x + 2, y + 2), fill=sorte.choice([(255, 236, 160), (250, 180, 210), BRANCO]))
    cola()
    im, d, cola = pedaco(f, "RGB", 256, 0, 64, 64, (122, 80, 76))
    for _ in range(40):
        x, y = sorte.randint(0, 64), sorte.randint(0, 64)
        d.ellipse(m(x - 2, y - 2, x + 2, y + 1), fill=sorte.choice([(150, 104, 90), (92, 58, 64)]))
    cola()
    # tronco de coqueiro: anéis
    im, d, cola = pedaco(f, "RGB", 256, 64, 64, 128, (176, 132, 104))
    for y in range(0, 128, 14):
        d.polygon(m(0, y, 64, y + 3, 64, y + 7, 0, y + 5), fill=(112, 76, 78))
        d.line(m(0, y + 7, 64, y + 9), fill=(214, 170, 132), width=2 * E)
    cola()
    # arbusto: folhas redondas e flores
    im, d, cola = pedaco(f, "RGB", 384, 0, 128, 128, (52, 118, 78))
    for _ in range(130):
        x, y, r = sorte.randint(0, 128), sorte.randint(0, 128), sorte.randint(6, 10)
        d.ellipse(m(x - r, y - r, x + r, y + r), fill=sorte.choice([(84, 168, 92), (112, 194, 100), (66, 142, 84)]), outline=(38, 88, 66), width=E)
    for _ in range(11):
        x, y = sorte.randint(8, 120), sorte.randint(8, 120)
        for k in range(5):
            a = k * math.tau / 5
            cx, cy = x + math.cos(a) * 4, y + math.sin(a) * 4
            d.ellipse(m(cx - 3, cy - 3, cx + 3, cy + 3), fill=(255, 150, 190))
        d.ellipse(m(x - 2, y - 2, x + 2, y + 2), fill=AMARELO)
    cola()
    # tábuas da bobina, cabo enrolado e o disco
    im, d, cola = pedaco(f, "RGB", 384, 128, 128, 64, (222, 164, 104))
    for x in range(0, 128, 16):
        d.line(m(x, 0, x, 64), fill=(124, 78, 62), width=2 * E)
        d.line(m(x + 5, 8, x + 5, 50), fill=(196, 136, 84), width=E)
    cola()
    im, d, cola = pedaco(f, "RGB", 384, 192, 128, 64, (54, 170, 196))
    for y in range(0, 64, 8):
        d.line(m(0, y, 128, y), fill=(24, 74, 112), width=2 * E)
        d.line(m(0, y + 3, 128, y + 3), fill=(130, 226, 236), width=E)
    cola()
    im, d, cola = pedaco(f, "RGB", 128, 128, 128, 128, (124, 78, 62))
    d.ellipse(m(1, 1, 127, 127), fill=(228, 170, 110))
    for k in range(-3, 4):
        d.line(m(64 + k * 17, 2, 64 + k * 17, 126), fill=(124, 78, 62), width=2 * E)
    d.ellipse(m(1, 1, 127, 127), outline=(124, 78, 62), width=5 * E)
    d.ellipse(m(46, 46, 82, 82), fill=(124, 78, 62), outline=TINTA, width=2 * E)
    d.ellipse(m(56, 56, 72, 72), fill=TINTA)
    d.text(m(64, 26), "FIBRA", font=fonte(17), fill=(150, 60, 80), anchor="mm")
    d.text(m(64, 104), "BITONET", font=fonte(13), fill=(150, 60, 80), anchor="mm")
    for k in range(8):
        a = k * math.tau / 8 + 0.39
        x, y = 64 + math.cos(a) * 52, 64 + math.sin(a) * 52
        d.ellipse(m(x - 3, y - 3, x + 3, y + 3), fill=(190, 194, 214), outline=TINTA, width=E)
    cola()
    im, d, cola = pedaco(f, "RGB", 0, 192, 64, 64, (250, 126, 62))
    d.rectangle(m(0, 18, 64, 36), fill=BRANCO)
    cola()
    im, d, cola = pedaco(f, "RGB", 64, 192, 64, 64, (120, 118, 150))
    d.rectangle(m(8, 0, 18, 64), fill=(168, 168, 198))
    cola()
    # placas de trânsito
    im, d, cola = pedaco(f, "RGB", 0, 256, 64, 64, (54, 110, 208))
    d.rectangle(m(4, 4, 60, 60), outline=BRANCO, width=3 * E)
    d.text(m(32, 33), "P", font=fonte(44), fill=BRANCO, anchor="mm")
    cola()
    im, d, cola = pedaco(f, "RGB", 64, 256, 64, 64, AMARELO)
    d.rectangle(m(4, 4, 60, 60), outline=TINTA, width=3 * E)
    d.text(m(32, 22), "CARGA", font=fonte(12), fill=TINTA, anchor="mm")
    d.rectangle(m(16, 34, 38, 48), fill=TINTA)
    d.rectangle(m(39, 39, 49, 48), fill=TINTA)
    for x in (23, 42):
        d.ellipse(m(x - 4, 45, x + 4, 53), fill=AMARELO, outline=TINTA, width=2 * E)
    cola()
    im, d, cola = pedaco(f, "RGB", 128, 256, 64, 64, (222, 60, 70))
    d.text(m(32, 33), "PARE", font=fonte(17), fill=BRANCO, anchor="mm")
    pts = [(32 + math.cos(math.pi / 8 + k * math.pi / 4) * 30, 32 + math.sin(math.pi / 8 + k * math.pi / 4) * 30) for k in range(8)]
    d.line([(x * E, y * E) for x, y in pts + pts[:1]], fill=BRANCO, width=3 * E)
    cola()
    im, d, cola = pedaco(f, "RGB", 192, 256, 64, 64, BRANCO)
    for x in range(0, 64, 32):
        d.rectangle(m(x, 0, x + 16, 64), fill=(236, 104, 140))
    cola()
    im, d, cola = pedaco(f, "RGB", 256, 256, 64, 64, (46, 38, 62))
    cola()
    # faróis e lanternas dos carros
    im, d, cola = pedaco(f, "RGB", 320, 256, 64, 32, (196, 200, 216))
    d.rounded_rectangle(m(1, 1, 63, 31), 5 * E, fill=(206, 210, 226), outline=TINTA, width=2 * E)
    d.rounded_rectangle(m(6, 6, 58, 26), 4 * E, fill=(226, 238, 250), outline=(120, 124, 150), width=2 * E)
    for x in range(13, 56, 7):
        d.line(m(x, 8, x, 24), fill=(176, 194, 222), width=E)
    d.ellipse(m(23, 7, 41, 25), fill=(255, 240, 190), outline=(196, 170, 120), width=E)
    d.polygon(m(10, 22, 18, 8, 23, 8, 15, 22), fill=BRANCO)
    cola()
    im, d, cola = pedaco(f, "RGB", 320, 288, 64, 64, (196, 200, 216))
    d.ellipse(m(2, 2, 62, 62), fill=(214, 218, 232), outline=TINTA, width=3 * E)
    d.ellipse(m(10, 10, 54, 54), fill=(226, 238, 250), outline=(120, 124, 150), width=2 * E)
    for x in range(18, 50, 7):
        d.line(m(x, 16, x, 48), fill=(176, 194, 222), width=E)
    d.ellipse(m(22, 22, 42, 42), fill=(255, 240, 190), outline=(196, 170, 120), width=E)
    d.arc(m(15, 15, 49, 49), 180, 260, fill=BRANCO, width=4 * E)
    cola()
    im, d, cola = pedaco(f, "RGB", 384, 256, 64, 32, (196, 46, 58))
    d.rectangle(m(0, 0, 63, 31), outline=TINTA, width=2 * E)
    d.rectangle(m(2, 20, 62, 30), fill=(250, 160, 70))
    for y in (6, 11, 16):
        d.line(m(4, y, 60, y), fill=(240, 100, 100), width=E)
    d.rectangle(m(24, 20, 38, 30), fill=(240, 240, 250))
    cola()
    f.resize((512, 512), Image.LANCZOS).save(PASTA / "patio.png")


# ---------------------------------------------------------------- atlas com recorte
def pintura():
    f = Image.new("RGBA", (512 * E, 512 * E), (240, 236, 240, 0))

    def nova(l, a, cor=BRANCO):
        im = Image.new("RGBA", (l * E, a * E), cor + (0,))
        return im, ImageDraw.Draw(im)

    def gasta(im, quanto):
        """Tinta velha: some em manchas pequenas."""
        l, a = im.size
        n = max(l, a)
        r = np.asarray(Image.fromarray((ruido(512, 32) * 0.5 * 255 + ruido(512, 128) * 0.5 * 255).astype(np.uint8)).resize((n, n)))[:a, :l] / 255
        v = np.asarray(im).copy()
        v[..., 3] = np.where(r < quanto, 0, v[..., 3])
        return Image.fromarray(v)

    def cola(im, x, y):
        f.paste(im, (x * E, y * E))

    im, d = nova(64, 192)  # seta
    d.polygon(m(32, 2, 62, 66, 42, 66, 42, 188, 22, 188, 22, 66, 2, 66), fill=BRANCO + (255,))
    cola(gasta(im, 0.29), 0, 0)
    im, d = nova(24, 192)  # linhas branca e amarela
    d.rectangle(m(3, 2, 21, 190), fill=BRANCO + (255,))
    cola(gasta(im, 0.29), 64, 0)
    im, d = nova(24, 192, AMARELO)
    d.rectangle(m(3, 2, 21, 190), fill=AMARELO + (255,))
    cola(gasta(im, 0.29), 96, 0)
    im, d = nova(256, 96, AMARELO)  # CARGA
    d.text(m(128, 48), "CARGA", font=fonte(66), fill=AMARELO + (255,), anchor="mm")
    cola(gasta(im, 0.29), 256, 0)
    im, d = nova(256, 128, AMARELO)  # zebrado
    d.rectangle(m(3, 3, 253, 125), outline=AMARELO + (255,), width=7 * E)
    for x in range(-128, 256, 34):
        d.polygon(m(x, 122, x + 13, 122, x + 129, 6, x + 116, 6), fill=AMARELO + (255,))
    apaga = Image.new("L", im.size, 0)
    ImageDraw.Draw(apaga).rectangle(m(3, 3, 253, 125), fill=255)
    im.putalpha(Image.fromarray(np.minimum(np.asarray(im)[..., 3], np.asarray(apaga))))
    cola(gasta(im, 0.29), 256, 96)
    im, d = nova(128, 128)  # faixa de pedestre
    for x in (4, 36, 68, 100):
        d.rectangle(m(x, 2, x + 20, 126), fill=BRANCO + (255,))
    cola(gasta(im, 0.29), 128, 0)
    im, d = nova(128, 96, (70, 58, 96))  # óleo
    for x, y, r in ((50, 48, 32), (78, 42, 26), (96, 58, 15), (26, 60, 14), (112, 34, 6), (16, 26, 5)):
        d.ellipse(m(x - r, y - r * 0.8, x + r, y + r * 0.8), fill=(76, 64, 102, 255))
    d.ellipse(m(40, 32, 76, 56), fill=(92, 84, 130, 255))
    d.arc(m(36, 28, 84, 62), 190, 280, fill=(150, 130, 190, 255), width=3 * E)
    cola(im, 0, 192)
    im, d = nova(128, 128, (66, 54, 92))  # trinca do asfalto
    for _ in range(5):
        x, y, a = 64.0, 64.0, sorte.uniform(0, 6.3)
        for k in range(11):
            a += sorte.uniform(-0.6, 0.6)
            nx, ny = x + math.cos(a) * 9, y + math.sin(a) * 9
            d.line(m(x, y, nx, ny), fill=(66, 54, 92, 255), width=int((4.2 - k * 0.28) * E))
            x, y = nx, ny
    cola(im, 128, 192)
    im, d = nova(96, 96, (120, 116, 148))  # tampa de bueiro
    d.ellipse(m(2, 2, 94, 94), fill=(118, 114, 148, 255), outline=TINTA + (255,), width=4 * E)
    d.ellipse(m(12, 12, 84, 84), outline=(80, 74, 108, 255), width=3 * E)
    for y in range(24, 76, 13):
        for x in range(24, 76, 13):
            if math.hypot(x - 48, y - 48) < 32:
                d.rounded_rectangle(m(x - 4, y - 4, x + 4, y + 4), 4, fill=(162, 160, 192, 255), outline=(80, 74, 108, 255), width=E)
    cola(im, 256, 224)
    im, d = nova(128, 96, (108, 98, 134))  # remendo de asfalto
    d.rounded_rectangle(m(3, 4, 124, 92), 20, fill=(112, 102, 138, 255), outline=(78, 66, 104, 255), width=3 * E)
    for _ in range(60):
        x, y = sorte.randint(8, 118), sorte.randint(10, 86)
        d.ellipse(m(x - 1, y - 1, x + 1, y + 1), fill=(140, 130, 168, 255))
    cola(im, 352, 224)
    im, d = nova(128, 96, (120, 150, 230))  # poça com o céu dentro
    formas = [(48, 50, 42, 26), (84, 44, 36, 22), (100, 62, 20, 12), (24, 66, 16, 9)]
    for cresce, cor in ((4, (84, 72, 116)), (0, (116, 128, 226))):
        for x, y, rx, ry in formas:
            d.ellipse(m(x - rx - cresce, y - ry - cresce, x + rx + cresce, y + ry + cresce), fill=cor + (255,))
    for x, y, rx, ry in ((62, 40, 30, 8), (90, 52, 18, 5)):
        d.ellipse(m(x - rx, y - ry, x + rx, y + ry), fill=(236, 150, 206, 255))
    d.line(m(26, 48, 44, 42), fill=BRANCO + (255,), width=3 * E)
    d.line(m(30, 56, 38, 53), fill=BRANCO + (255,), width=2 * E)
    cola(im, 0, 320)
    im, d = nova(96, 192, (84, 170, 92))  # folha de coqueiro (ponta em cima)
    for k in range(17):
        y = 180 - k * 10
        larg = 44 * math.sin(math.pi * min(1, (k + 2.5) / 19)) ** 0.7
        for s in (-1, 1):
            cor = (98, 188, 96) if (k + (s > 0)) % 2 else (68, 150, 88)
            d.polygon(m(48, y + 5, 48 + s * larg, y - 13, 48 + s * larg * 0.55, y - 12, 48, y - 5), fill=cor + (255,), outline=(34, 86, 66, 255))
    d.line(m(48, 190, 48, 8), fill=(190, 226, 120, 255), width=4 * E)
    cola(im, 160, 320)
    v = f.resize((512, 512), Image.LANCZOS)
    v.save(PASTA / "patio_pintura.png")


asfalto()
carpete()
patio()
pintura()
