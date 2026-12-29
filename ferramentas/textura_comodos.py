"""Desenhos dos cômodos do térreo (dados/texturas_pecas e dados/texturas), no traço de quadrinho:
  comodos.png        atlas 1024 opaco (murais, quadros, cartazes, máquina de lanche); retângulos iguais aos de scripts/modelos_comodos.gd
  comodos_chao.png   atlas 1024 com recorte (tapetes, pintura no piso, letreiros na parede, violões)
  ct_piso_porcelanato.png, ct_piso_concreto.png, ct_piso_elevado.png   pisos (2 m, emendam)
Uso: python3 ferramentas/textura_comodos.py   (precisa de pillow e numpy)
Rodar texturas_estilos.py depois apaga os três pisos novos.
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

DADOS = Path(__file__).resolve().parent.parent / "dados"
PASTA = DADOS / "texturas_pecas"
TINTA = (42, 27, 46)
BRANCO = (250, 246, 240)
CREME = (255, 236, 206)
AMARELO = (247, 204, 84)
ROSA = (240, 128, 168)
ROXO = (112, 84, 168)
MENTA = (132, 220, 186)
AZUL = (94, 146, 222)
CORAL = (244, 124, 104)
E = 2
N = 1024
sorte = random.Random(29)
rng = np.random.default_rng(29)


def fonte(t):
    return ImageFont.truetype("DejaVuSans-Bold.ttf", int(t * E))


def m(*v):
    return [int(k * E) for k in v]


def mistura(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def ruido(n, celulas):
    """Ruído macio que emenda nas bordas, 0 a 1."""
    g = np.pad(rng.random((celulas, celulas)), 2, mode="wrap")
    k = Image.fromarray((g * 255).astype(np.uint8)).resize(((celulas + 4) * n // celulas,) * 2, Image.BICUBIC)
    s = 2 * n // celulas
    return np.asarray(k, dtype=float)[s:s + n, s:s + n] / 255


class Folha:
    def __init__(self, modo):
        self.modo = modo
        self.im = Image.new(modo, (N * E, N * E), (240, 236, 240, 0) if modo == "RGBA" else (90, 80, 110))

    def novo(self, r, cor):
        x, y, l, a = r
        im = Image.new(self.modo, (l * E, a * E), cor + ((0,) if self.modo == "RGBA" else ()))
        return im, ImageDraw.Draw(im)

    def cola(self, im, r):
        assert im.size == (r[2] * E, r[3] * E), r
        self.im.paste(im, (r[0] * E, r[1] * E))

    def salva(self, nome):
        self.im.resize((N, N), Image.LANCZOS).save(PASTA / nome)


def centro(d, x, y, texto, t, cor, borda=0, cor_borda=TINTA):
    d.text(m(x, y), texto, font=fonte(t), fill=cor, anchor="mm", stroke_width=int(borda * E), stroke_fill=cor_borda)


def moldura(d, l, a, cor=TINTA, g=4, luz=None):
    d.rectangle(m(0, 0, l, a)[:2] + [l * E - 1, a * E - 1], outline=cor, width=int(g * E))
    if luz:
        d.line(m(g, g + 1, l - g, g + 1), fill=luz, width=E)
        d.line(m(g + 1, g, g + 1, a - g), fill=luz, width=E)


def brilho(im, l, a, forca=22):
    """Dois riscos de vidro na diagonal."""
    v = Image.new("L", im.size, 0)
    d = ImageDraw.Draw(v)
    for x, w in ((0.12, 0.12), (0.3, 0.04)):
        d.polygon(m(l * x + a * 0.5, 0, l * (x + w) + a * 0.5, 0, l * (x + w), a, l * x, a), fill=forca)
    im.paste(Image.new("RGB", im.size, (255, 255, 255)), (0, 0), v)


# ---------------------------------------------------------------- pisos (2 x 2 m, emendam)
def risquinhos(d, x, y, n, cor, w=3):
    for k in range(n):
        d.line([x + k * 14, y, x + k * 14 - 18, y + 24], fill=cor, width=w)


def porcelanato(n=1024):
    """4 placas de 1 m com lasquinhas de granito, veio leve e um losango escuro em cada encontro."""
    im = Image.new("RGB", (n, n))
    d = ImageDraw.Draw(im)
    p = n // 2
    tons = [(252, 241, 230), (246, 233, 224), (244, 231, 226), (253, 243, 233)]
    for j in range(2):
        for i in range(2):
            b = tons[i + j * 2]
            x0, y0 = i * p, j * p
            d.rectangle([x0, y0, x0 + p, y0 + p], fill=b)
            for _ in range(4):   # nuvens largas
                x, y, r = x0 + sorte.randint(90, p - 90), y0 + sorte.randint(90, p - 90), sorte.randint(40, 84)
                k = sorte.choice([0.97, 0.98, 1.012])
                d.ellipse([x - r, y - r * 0.55, x + r, y + r * 0.55], fill=tuple(min(255, int(c * k)) for c in b))
            for _ in range(70):   # granito: lascas pequenas em 4 cores
                x, y = x0 + sorte.randint(22, p - 22), y0 + sorte.randint(22, p - 22)
                r, a = sorte.uniform(4, 10), sorte.uniform(0, 3.1)
                cor = mistura(b, sorte.choice([(208, 166, 178), (170, 158, 200), (226, 186, 140), (150, 132, 160)]), 0.6)
                pts = [(x + math.cos(a + k * 2.1) * r * sorte.uniform(0.6, 1), y + math.sin(a + k * 2.1) * r * sorte.uniform(0.5, 0.9)) for k in range(3)]
                d.polygon(pts, fill=cor)
            d.line([x0 + 16, y0 + 14, x0 + p - 40, y0 + 14], fill=(255, 252, 246), width=6)
            d.line([x0 + 14, y0 + 16, x0 + 14, y0 + p - 60], fill=(255, 252, 246), width=6)
            risquinhos(d, x0 + p - 74, y0 + p - 44, 3, mistura(b, TINTA, 0.35))
    for k in (0, p, n):
        d.rectangle([k - 5, 0, k + 5, n], fill=(122, 100, 124))
        d.rectangle([0, k - 5, n, k + 5], fill=(122, 100, 124))
    for x in (0, p, n):
        for y in (0, p, n):
            for r, cor in ((62, (122, 100, 124)), (50, (146, 120, 176)), (24, (176, 152, 204))):
                d.polygon([(x - r, y), (x, y - r), (x + r, y), (x, y + r)], fill=cor)
    im.resize((512, 512), Image.LANCZOS).save(DADOS / "texturas" / "ct_piso_porcelanato.png")


def concreto(n=1024):
    """Laje polida: manchas em degraus, pedrinhas, trinca fina, junta com sombra e parafusos nos cantos."""
    r = np.round((ruido(n, 4) - 0.5) * 5) / 5 * 0.11 + np.round((ruido(n, 9) - 0.5) * 3) / 3 * 0.05
    rgb = np.array([214, 206, 224.0]) * (1 + r)[..., None]
    im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for _ in range(260):
        x, y, q = sorte.randint(20, n - 20), sorte.randint(20, n - 20), sorte.choice([2, 3, 3, 4])
        d.ellipse([x - q, y - q, x + q, y + q], fill=sorte.choice([(236, 229, 242), (176, 166, 196), (188, 178, 206)]))
    for x, y, a in ((250, 330, 0.5), (760, 720, 3.4)):   # trincas finas
        for k in range(9):
            a += sorte.uniform(-0.7, 0.7)
            nx, ny = x + math.cos(a) * 26, y + math.sin(a) * 26
            d.line([x, y, nx, ny], fill=(150, 138, 172), width=max(2, 6 - k // 2))
            x, y = nx, ny
    for x, y in ((180, 800), (640, 210), (820, 420), (420, 600)):
        risquinhos(d, x, y, sorte.randint(2, 4), (172, 160, 192))
    for a, b, cor in ((0, 7, (112, 98, 134)), (7, 12, (240, 234, 246))):   # junta e luz da quina
        d.rectangle([a, 0, b, n], fill=cor)
        d.rectangle([0, a, n, b], fill=cor)
    d.rectangle([n - 7, 0, n, n], fill=(112, 98, 134))
    d.rectangle([0, n - 7, n, n], fill=(112, 98, 134))
    im.resize((512, 512), Image.LANCZOS).save(DADOS / "texturas" / "ct_piso_concreto.png")


def elevado(n=1024):
    """Piso técnico: placas de 50 cm, duas furadas (ar frio) e uma com ventosa, parafuso em cada canto."""
    im = Image.new("RGB", (n, n))
    p = n // 4
    furadas = {(1, 1), (3, 2)}
    escuras = {(0, 2), (2, 0), (2, 3)}
    for j in range(4):
        for i in range(4):
            b = (198, 214, 218) if (i, j) in escuras else sorte.choice([(224, 236, 238), (216, 230, 233), (230, 241, 242)])
            t = Image.new("RGB", (p, p), b)
            d = ImageDraw.Draw(t)
            for _ in range(3):
                x, y, r = sorte.randint(40, p - 40), sorte.randint(40, p - 40), sorte.randint(24, 60)
                d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=tuple(int(c * 0.975) for c in b))
            if (i, j) in furadas:
                d.rounded_rectangle([34, 34, p - 34, p - 34], 12, fill=(150, 168, 180))
                for y in range(54, p - 44, 24):
                    for x in range(54, p - 44, 24):
                        d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(66, 60, 92))
            elif (i, j) == (2, 3):
                d.ellipse([p // 2 - 34, p // 2 - 34, p // 2 + 34, p // 2 + 34], fill=(164, 180, 190), outline=(96, 88, 116), width=6)
                d.rounded_rectangle([p // 2 - 20, p // 2 - 7, p // 2 + 20, p // 2 + 7], 6, fill=(72, 64, 96))
            else:
                risquinhos(d, p - 62, p - 46, 3, mistura(b, TINTA, 0.35))
            d.line([10, 9, p - 24, 9], fill=(250, 254, 254), width=5)
            d.line([9, 10, 9, p - 24], fill=(250, 254, 254), width=5)
            for x, y in ((24, 24), (p - 24, 24), (24, p - 24), (p - 24, p - 24)):
                d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=(134, 128, 156))
            d.rectangle([0, 0, p - 1, p - 1], outline=(104, 92, 122), width=5)
            im.paste(t, (i * p, j * p))
    im.resize((512, 512), Image.LANCZOS).save(DADOS / "texturas" / "ct_piso_elevado.png")


# ---------------------------------------------------------------- atlas opaco
MURAL_REC = (0, 0, 448, 160)
TOPOLOGIA = (448, 0, 320, 160)
CARDAPIO = (768, 0, 160, 128)
DISCO = (928, 0, 96, 96)
ESCURO = (928, 96, 32, 32)
MADEIRA = (960, 96, 64, 32)
DIAS = (768, 128, 160, 64)
CARTAZES = [(k * 96, 164, 96, 136) for k in range(8)]
KANBAN = (768, 196, 256, 136)
LANCHE = (0, 304, 160, 304)
EXTINTOR = (160, 304, 80, 120)
DISJUNTOR = (240, 304, 120, 160)
RELOGIO = (360, 304, 96, 96)
QUADRO_A = (464, 336, 160, 112)
QUADRO_B = (624, 336, 160, 112)
PREDIO = (784, 336, 232, 152)
MURAL_RET = (464, 496, 448, 160)
ARMARIO = (160, 496, 256, 96)
LATERAL = (916, 496, 48, 160)


def ceu(d, l, a, cima, baixo, faixas=7):
    for k in range(faixas):
        d.rectangle(m(0, a * k / faixas, l, a * (k + 1) / faixas + 1), fill=mistura(cima, baixo, k / (faixas - 1)))


def cartaz(f, r, fundo, titulo, rodape, desenho, cor_t=TINTA):
    im, d = f.novo(r, fundo)
    l, a = r[2], r[3]
    desenho(d)
    for k, t in enumerate(titulo):
        centro(d, l / 2, 15 + k * 13, t, 11, cor_t)
    if rodape:
        d.rectangle(m(0, a - 19, l, a), fill=TINTA)
        centro(d, l / 2, a - 11, rodape, 7, BRANCO)
    moldura(d, l, a, TINTA, 2.5)
    f.cola(im, r)


def raios(d, cx, cy, raio, cor, n=16):
    for k in range(0, n, 2):
        a0, a1 = k * math.tau / n, (k + 1) * math.tau / n
        d.polygon(m(cx, cy, cx + math.cos(a0) * raio, cy + math.sin(a0) * raio, cx + math.cos(a1) * raio, cy + math.sin(a1) * raio), fill=cor)


def comodos():
    f = Folha("RGB")
    # mural da Recepção: a cidade ligada pelos cabos
    im, d = f.novo(MURAL_REC, (0, 0, 0))
    ceu(d, 448, 160, (98, 76, 172), (250, 158, 150))
    d.ellipse(m(196, 46, 268, 118), fill=(255, 216, 140))
    x = -6
    alturas = []
    while x < 448:
        l, a = sorte.randint(24, 44), sorte.randint(34, 82)
        cor = sorte.choice([(74, 62, 134), (90, 72, 150), (62, 80, 146)])
        d.rectangle(m(x, 142 - a, x + l, 160), fill=cor, outline=TINTA, width=2 * E)
        for yy in range(int(148 - a), 132, 11):
            for xx in range(int(x + 6), int(x + l - 6), 9):
                if sorte.random() < 0.55:
                    d.rectangle(m(xx, yy, xx + 4, yy + 5), fill=sorte.choice([AMARELO, (255, 226, 160), (146, 214, 236)]))
        alturas.append((x + l / 2, 142 - a))
        x += l + sorte.randint(0, 5)
    for (x0, y0), (x1, y1) in zip(alturas[::2], alturas[2::2]):   # cabos com barriga
        pts = [(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + math.sin(math.pi * t) * 13) for t in np.linspace(0, 1, 14)]
        d.line([v * E for p in pts for v in p], fill=TINTA, width=5 * E)
        d.line([v * E for p in pts for v in p], fill=MENTA, width=2 * E)
    for xx, y in alturas[::2]:
        d.ellipse(m(xx - 5, y - 5, xx + 5, y + 5), fill=MENTA, outline=TINTA, width=2 * E)
    centro(d, 224, 20, "CONECTANDO TODO MUNDO", 21, BRANCO, 3)
    moldura(d, 448, 160, TINTA, 4)
    f.cola(im, MURAL_REC)

    # topologia da rede
    im, d = f.novo(TOPOLOGIA, (36, 44, 84))
    for k in range(0, 320, 20):
        d.line(m(k, 0, k, 160), fill=(48, 58, 104), width=E)
    for k in range(0, 160, 20):
        d.line(m(0, k, 320, k), fill=(48, 58, 104), width=E)
    nos = [(160, 70, "NÚCLEO", AMARELO, 17), (56, 50, "SALÃO", ROSA, 12), (62, 122, "COPA", AMARELO, 12), (262, 48, "GALPÃO", CORAL, 12),
           (258, 122, "ARENA", MENTA, 12), (160, 134, "ESTÚDIO", (190, 160, 250), 12)]
    for x, y, _t, cor, _r in nos[1:]:
        d.line(m(160, 70, x, y), fill=TINTA, width=6 * E)
        d.line(m(160, 70, x, y), fill=cor, width=2 * E)
    for x, y, t, cor, r in nos:
        d.rounded_rectangle(m(x - r * 1.5, y - r * 0.8, x + r * 1.5, y + r * 0.8), 4 * E, fill=cor, outline=TINTA, width=2 * E)
        for k in range(3):
            d.ellipse(m(x - r + k * r * 0.7, y - 2, x - r + k * r * 0.7 + 4, y + 2), fill=TINTA)
        centro(d, x, y + r * 0.8 + 7, t, 8, BRANCO)
    centro(d, 160, 17, "TOPOLOGIA DA REDE", 13, BRANCO)
    moldura(d, 320, 160, (196, 200, 220), 5)
    moldura(d, 320, 160, TINTA, 2)
    f.cola(im, TOPOLOGIA)

    # cardápio da Copa (lousa)
    im, d = f.novo(CARDAPIO, (52, 66, 66))
    for _ in range(12):
        x, y = sorte.randint(6, 120), sorte.randint(10, 118)
        d.line(m(x, y, x + 30, y - 8), fill=(60, 76, 76), width=5 * E)
    centro(d, 80, 21, "CARDÁPIO", 17, AMARELO)
    d.line(m(24, 34, 136, 34), fill=BRANCO, width=2 * E)
    for k, (t, p) in enumerate([("café", "R$ 2"), ("café duplo", "R$ 3"), ("pão de queijo", "R$ 4"), ("coxinha", "acabou")]):
        d.text(m(14, 49 + k * 17), t, font=fonte(10), fill=BRANCO, anchor="lm")
        d.text(m(146, 49 + k * 17), p, font=fonte(10), fill=ROSA if p == "acabou" else MENTA, anchor="rm")
    moldura(d, 160, 128, (196, 134, 84), 6)
    moldura(d, 160, 128, TINTA, 2)
    f.cola(im, CARDAPIO)

    # disco de ouro
    im, d = f.novo(DISCO, (72, 52, 110))
    d.ellipse(m(16, 9, 80, 73), fill=AMARELO, outline=TINTA, width=2 * E)
    for r in (27, 22, 17):
        d.ellipse(m(48 - r, 41 - r, 48 + r, 41 + r), outline=(204, 152, 54), width=E)
    d.pieslice(m(20, 13, 76, 69), 205, 235, fill=(255, 238, 170))
    d.ellipse(m(38, 31, 58, 51), fill=CORAL, outline=TINTA, width=2 * E)
    d.ellipse(m(46, 39, 50, 43), fill=TINTA)
    d.rectangle(m(28, 78, 68, 86), fill=CREME, outline=TINTA, width=E)
    moldura(d, 96, 96, (232, 190, 110), 5)
    moldura(d, 96, 96, TINTA, 2)
    f.cola(im, DISCO)
    im, d = f.novo(ESCURO, (70, 54, 92))
    f.cola(im, ESCURO)
    im, d = f.novo(MADEIRA, (222, 164, 104))
    for y in (8, 17, 26):
        d.line(m(0, y, 64, y + 1), fill=(190, 130, 82), width=E)
    f.cola(im, MADEIRA)

    # dias sem cair a rede
    im, d = f.novo(DIAS, AMARELO)
    centro(d, 58, 21, "DIAS SEM", 14, TINTA)
    centro(d, 58, 42, "CAIR A REDE", 13, TINTA)
    d.rounded_rectangle(m(114, 9, 150, 55), 4 * E, fill=(40, 30, 50))
    centro(d, 132, 33, "0", 34, CORAL)
    moldura(d, 160, 64, TINTA, 3)
    f.cola(im, DIAS)

    # cartazes
    def fibra(d):
        raios(d, 48, 74, 90, (122, 172, 240))
        d.polygon(m(30, 104, 48, 40, 66, 104), fill=BRANCO, outline=TINTA)
        d.polygon(m(39, 72, 48, 40, 57, 72), fill=CORAL)
        d.ellipse(m(41, 74, 55, 88), fill=(94, 200, 226), outline=TINTA, width=2 * E)
        d.polygon(m(36, 104, 48, 118, 60, 104), fill=AMARELO)
        d.line(m(30, 104, 48, 40, 66, 104, 30, 104), fill=TINTA, width=2 * E)
    cartaz(f, CARTAZES[0], (150, 194, 250), ["FIBRA"], "BITONET", fibra)

    def funcionario(d):
        d.rectangle(m(14, 38, 82, 108), fill=(170, 220, 240), outline=TINTA, width=2 * E)
        d.rounded_rectangle(m(24, 66, 72, 98), 4 * E, fill=(206, 204, 226), outline=TINTA, width=2 * E)
        d.rectangle(m(32, 52, 64, 68), fill=BRANCO, outline=TINTA, width=2 * E)
        d.rectangle(m(32, 84, 64, 104), fill=BRANCO, outline=TINTA, width=2 * E)
        for x in (38, 56):
            d.ellipse(m(x - 3, 72, x + 3, 79), fill=TINTA)
        d.arc(m(42, 72, 53, 82), 10, 170, fill=TINTA, width=2 * E)
    cartaz(f, CARTAZES[1], AMARELO, ["FUNCIONÁRIO", "DO MÊS"], "IMPRESSORA", funcionario)

    def caneca(d):
        d.ellipse(m(58, 58, 84, 90), outline=TINTA, width=8 * E)
        d.ellipse(m(60, 60, 82, 88), outline=BRANCO, width=4 * E)
        d.rounded_rectangle(m(22, 50, 68, 100), 7 * E, fill=BRANCO, outline=TINTA, width=2 * E)
        for x, y, r in ((30, 46, 8), (44, 42, 10), (60, 47, 7), (76, 40, 5)):
            d.ellipse(m(x - r, y - r, x + r, y + r), fill=(200, 236, 250), outline=TINTA, width=E)
        centro(d, 45, 76, ":)", 18, TINTA)
    cartaz(f, CARTAZES[2], MENTA, ["LAVE"], "A SUA CANECA", caneca)

    def show(d):
        raios(d, 48, 78, 90, (250, 150, 180), 20)
        for x, cor in ((32, (120, 170, 240)), (64, (255, 214, 120))):
            d.ellipse(m(x - 15, 56, x + 15, 86), fill=cor, outline=TINTA, width=2 * E)
            d.rectangle(m(x - 3, 84, x + 3, 108), fill=(150, 96, 70), outline=TINTA, width=E)
        d.ellipse(m(43, 44, 53, 54), fill=BRANCO, outline=TINTA, width=2 * E)
    cartaz(f, CARTAZES[3], ROSA, ["PING & PONG"], "AO VIVO NO ESTÚDIO", show)

    def modem(d):
        for k in range(5):
            r = 10 + k * 8
            d.arc(m(48 - r, 72 - r, 48 + r, 72 + r), 200, 340, fill=mistura(CORAL, AMARELO, k / 4), width=5 * E)
        d.rounded_rectangle(m(16, 74, 80, 98), 4 * E, fill=(226, 218, 236), outline=TINTA, width=2 * E)
        for k in range(5):
            d.ellipse(m(23 + k * 10, 83, 29 + k * 10, 89), fill=(MENTA if k % 2 else CORAL), outline=TINTA, width=E)
    cartaz(f, CARTAZES[4], (76, 58, 128), ["MODEM 56K"], "TURNÊ DISCADA", modem, BRANCO)

    def capacete(d):
        d.pieslice(m(18, 42, 78, 112), 180, 360, fill=AMARELO, outline=TINTA, width=2 * E)
        d.rounded_rectangle(m(12, 74, 84, 84), 4 * E, fill=(255, 226, 130), outline=TINTA, width=2 * E)
        d.rectangle(m(43, 44, 53, 74), fill=(255, 226, 130), outline=TINTA, width=E)
        d.arc(m(30, 88, 66, 110), 20, 160, fill=TINTA, width=3 * E)
    cartaz(f, CARTAZES[5], (110, 160, 226), ["USE", "CAPACETE"], "ÁREA DE CARGA", capacete, BRANCO)

    def roteador(d):
        d.rounded_rectangle(m(18, 78, 78, 102), 5 * E, fill=BRANCO, outline=TINTA, width=2 * E)
        for x in (28, 68):
            d.line(m(x, 78, x + (-6 if x < 48 else 6), 44), fill=TINTA, width=4 * E)
        for k in range(4):
            d.ellipse(m(28 + k * 11, 87, 34 + k * 11, 93), fill=CORAL if k == 0 else MENTA, outline=TINTA, width=E)
        centro(d, 48, 62, "?", 26, AMARELO, 2)
    cartaz(f, CARTAZES[6], (170, 138, 230), ["JÁ REINICIOU"], "O ROTEADOR?", roteador)

    def volte(d):
        d.ellipse(m(20, 44, 76, 100), fill=AMARELO, outline=TINTA, width=2 * E)
        for x in (38, 58):
            d.ellipse(m(x - 4, 60, x + 4, 72), fill=TINTA)
        d.chord(m(32, 66, 64, 92), 10, 170, fill=CORAL, outline=TINTA, width=2 * E)
    cartaz(f, CARTAZES[7], (150, 222, 190), ["VOLTE"], "SEMPRE", volte)

    # quadro de tarefas (papéis colados)
    im, d = f.novo(KANBAN, BRANCO)
    for k, t in enumerate(("FAZER", "FAZENDO", "FEITO")):
        x = 8 + k * 82
        d.rectangle(m(x, 8, x + 76, 24), fill=(CORAL, AMARELO, MENTA)[k], outline=TINTA, width=E)
        centro(d, x + 38, 16, t, 9, TINTA)
        for q in range((7, 3, 1)[k]):
            px, py = x + 3 + (q % 3) * 25, 30 + (q // 3) * 32 + sorte.randint(-1, 2)
            d.rectangle(m(px, py, px + 21, py + 24), fill=sorte.choice([(255, 236, 140), (255, 190, 214), (176, 224, 250), (196, 240, 200)]), outline=TINTA, width=E)
            for y in (6, 11, 16):
                d.line(m(px + 4, py + y, px + sorte.randint(12, 18), py + y), fill=(130, 110, 150), width=E)
    d.line(m(86, 8, 86, 128), fill=(200, 190, 210), width=E)
    d.line(m(168, 8, 168, 128), fill=(200, 190, 210), width=E)
    moldura(d, 256, 136, (150, 140, 180), 5)
    moldura(d, 256, 136, TINTA, 2)
    f.cola(im, KANBAN)

    # frente da máquina de lanche
    im, d = f.novo(LANCHE, (226, 92, 120))
    d.rectangle(m(0, 0, 160, 40), fill=(255, 214, 104))
    centro(d, 80, 21, "LANCHES", 24, TINTA)
    d.rounded_rectangle(m(10, 48, 116, 236), 5 * E, fill=(70, 60, 110), outline=TINTA, width=3 * E)
    cores = [CORAL, AMARELO, MENTA, AZUL, ROSA, (250, 170, 90), (190, 150, 240)]
    for j in range(5):
        y = 82 + j * 36
        d.rectangle(m(14, y, 112, y + 5), fill=(206, 204, 226))
        for i in range(4):
            x, c = 18 + i * 24, cores[(i * 3 + j * 2) % 7]
            if (i, j) in ((2, 1), (0, 3)):
                continue   # vendido
            if j % 2:
                d.rounded_rectangle(m(x + 3, y - 24, x + 17, y), 3 * E, fill=c, outline=TINTA, width=E)
                d.rectangle(m(x + 5, y - 15, x + 15, y - 8), fill=BRANCO)
            else:
                d.polygon(m(x, y - 26, x + 20, y - 26, x + 18, y - 22, x + 20, y, x, y, x + 2, y - 22), fill=c, outline=TINTA)
                d.ellipse(m(x + 5, y - 18, x + 15, y - 8), fill=CREME)
    d.rounded_rectangle(m(124, 60, 152, 84), 2 * E, fill=(40, 30, 50), outline=TINTA, width=E)
    centro(d, 138, 72, "R$ 5", 8, MENTA)
    for j in range(4):
        for i in range(2):
            d.rounded_rectangle(m(126 + i * 14, 92 + j * 13, 136 + i * 14, 102 + j * 13), 2 * E, fill=CREME, outline=TINTA, width=E)
    d.rectangle(m(134, 152, 142, 172), fill=TINTA)
    d.rounded_rectangle(m(14, 248, 112, 284), 4 * E, fill=(52, 42, 78), outline=TINTA, width=3 * E)
    centro(d, 63, 266, "EMPURRE", 11, (170, 160, 200))
    d.rectangle(m(0, 292, 160, 304), fill=(110, 48, 82))
    brilho(im, 116, 236, 34)
    moldura(d, 160, 304, TINTA, 2.5)
    f.cola(im, LANCHE)
    im, d = f.novo(LATERAL, (206, 76, 108))
    d.rectangle(m(0, 0, 48, 21), fill=(240, 190, 90))
    d.line(m(8, 30, 8, 150), fill=(232, 110, 136), width=3 * E)
    f.cola(im, LATERAL)

    # caixa do extintor
    im, d = f.novo(EXTINTOR, (214, 58, 66))
    d.rectangle(m(8, 26, 72, 112), fill=(250, 238, 226), outline=TINTA, width=2 * E)
    d.rounded_rectangle(m(27, 46, 53, 106), 8 * E, fill=(226, 62, 62), outline=TINTA, width=2 * E)
    d.rectangle(m(34, 36, 46, 48), fill=(60, 50, 76))
    d.line(m(46, 40, 60, 48, 60, 78), fill=TINTA, width=4 * E)
    d.rectangle(m(30, 66, 50, 84), fill=BRANCO, outline=TINTA, width=E)
    centro(d, 40, 14, "EXTINTOR", 11, BRANCO)
    d.line(m(12, 60, 22, 30), fill=(255, 255, 255), width=3 * E)
    moldura(d, 80, 120, TINTA, 2.5)
    f.cola(im, EXTINTOR)

    # quadro de disjuntores
    im, d = f.novo(DISJUNTOR, (176, 178, 202))
    d.rectangle(m(12, 34, 108, 150), fill=(120, 118, 150), outline=TINTA, width=2 * E)
    for j in range(5):
        for i in range(4):
            x, y = 19 + i * 22, 41 + j * 21
            d.rectangle(m(x, y, x + 15, y + 16), fill=(48, 40, 64), outline=TINTA, width=E)
            lig = (i, j) != (2, 3)
            d.rectangle(m(x + 4, y + (2 if lig else 8), x + 11, y + (8 if lig else 14)), fill=MENTA if lig else CORAL)
    d.polygon(m(18, 28, 28, 8, 38, 28), fill=AMARELO, outline=TINTA)
    centro(d, 28, 22, "!", 12, TINTA)
    centro(d, 74, 19, "FORÇA", 13, TINTA)
    moldura(d, 120, 160, TINTA, 2.5, (220, 222, 238))
    f.cola(im, DISJUNTOR)

    # relógio de parede (moldura quadrada arredondada)
    im, d = f.novo(RELOGIO, (120, 92, 170))
    d.ellipse(m(8, 8, 88, 88), fill=BRANCO, outline=TINTA, width=3 * E)
    for k in range(12):
        a = k * math.tau / 12
        r0 = 28 if k % 3 == 0 else 32
        d.line(m(48 + math.cos(a) * r0, 48 + math.sin(a) * r0, 48 + math.cos(a) * 35, 48 + math.sin(a) * 35), fill=TINTA, width=(3 if k % 3 == 0 else 2) * E)
    d.line(m(48, 48, 34, 34), fill=TINTA, width=5 * E)
    d.line(m(48, 48, 66, 26), fill=TINTA, width=3 * E)
    d.line(m(48, 48, 50, 80), fill=CORAL, width=E)
    d.ellipse(m(44, 44, 52, 52), fill=CORAL, outline=TINTA, width=E)
    moldura(d, 96, 96, TINTA, 2.5)
    f.cola(im, RELOGIO)

    # dois quadros
    im, d = f.novo(QUADRO_A, (0, 0, 0))
    ceu(d, 160, 112, (90, 150, 220), (255, 200, 170), 6)
    d.ellipse(m(92, 26, 124, 58), fill=(255, 240, 180))
    d.polygon(m(0, 112, 0, 66, 34, 40, 70, 78, 100, 56, 160, 90, 160, 112), fill=(116, 92, 176), outline=TINTA)
    d.polygon(m(0, 112, 0, 90, 60, 80, 160, 104, 160, 112), fill=(92, 180, 150), outline=TINTA)
    moldura(d, 160, 112, CREME, 8)
    moldura(d, 160, 112, (170, 112, 78), 5)
    moldura(d, 160, 112, TINTA, 2)
    f.cola(im, QUADRO_A)
    im, d = f.novo(QUADRO_B, (255, 232, 200))
    d.pieslice(m(16, 20, 92, 96), 90, 270, fill=CORAL, outline=TINTA, width=2 * E)
    d.rectangle(m(56, 40, 100, 94), fill=(110, 160, 226), outline=TINTA, width=2 * E)
    d.ellipse(m(84, 16, 136, 68), fill=AMARELO, outline=TINTA, width=2 * E)
    for k in range(4):
        d.line(m(98 + k * 11, 74, 108 + k * 11, 96), fill=TINTA, width=2 * E)
    moldura(d, 160, 112, (112, 84, 168), 5)
    moldura(d, 160, 112, TINTA, 2)
    f.cola(im, QUADRO_B)

    # mapa do prédio, igual à planta do jogo (88 x 56 m)
    im, d = f.novo(PREDIO, (246, 240, 226))
    k = 2.05
    ox, oz = 26, 28
    salas = [("COPA", 0, 0, 14, 12, AMARELO), ("ESTÚDIO", 14, 0, 18, 12, (190, 166, 250)), ("NOC", 32, 0, 32, 12, (170, 216, 236)),
             ("RECEP.", 0, 12, 14, 20, (150, 194, 246)), ("SALÃO", 14, 12, 26, 20, (248, 168, 196)), ("GALPÃO", 40, 12, 24, 20, (250, 190, 130)),
             ("PÁTIO", 0, 32, 64, 24, (190, 184, 214)), ("ARENA", 64, 12, 24, 28, (210, 200, 230)), ("SAÍDA", 64, 40, 24, 16, MENTA)]
    for t, x, z, l, a, cor in salas:
        d.rectangle(m(ox + x * k, oz + z * k, ox + (x + l) * k, oz + (z + a) * k), fill=cor, outline=TINTA, width=2 * E)
        centro(d, ox + (x + l / 2) * k, oz + (z + a / 2) * k, t, 6.5 if l < 20 else 9, TINTA)
    centro(d, 116, 15, "VOCÊ ESTÁ AQUI", 13, CORAL)
    cx, cz = ox + 85 * k, oz + 45 * k
    d.polygon(m(cx, cz + 1, cx - 5, cz - 9, cx + 5, cz - 9), fill=CORAL, outline=TINTA)
    d.ellipse(m(cx - 6, cz - 17, cx + 6, cz - 5), fill=CORAL, outline=TINTA, width=E)
    moldura(d, 232, 152, (92, 160, 134), 5)
    moldura(d, 232, 152, TINTA, 2)
    f.cola(im, PREDIO)

    # mural do Retorno: estrada para casa
    im, d = f.novo(MURAL_RET, (0, 0, 0))
    ceu(d, 448, 160, (110, 196, 214), (255, 232, 176))
    d.ellipse(m(290, 34, 350, 94), fill=(255, 246, 200))
    d.polygon(m(0, 160, 0, 84, 70, 56, 150, 98, 230, 60, 320, 104, 400, 70, 448, 92, 448, 160), fill=(126, 190, 190), outline=TINTA)
    d.polygon(m(0, 160, 0, 118, 110, 96, 250, 122, 448, 106, 448, 160), fill=(98, 184, 138), outline=TINTA)
    d.polygon(m(150, 160, 262, 160, 306, 108, 298, 108), fill=(120, 104, 150), outline=TINTA)
    for t in (0.1, 0.4, 0.65, 0.84):
        x, y = 206 + 96 * t, 160 - 52 * t
        d.line(m(x, y, x + 11 * (1 - t), y - 8 * (1 - t) - 1), fill=AMARELO, width=int((4 - 3 * t) * E))
    for x, y, r in ((48, 116, 15), (84, 110, 12), (388, 112, 16), (420, 118, 12), (352, 108, 9)):
        d.rectangle(m(x - 2, y, x + 2, y + r + 6), fill=(120, 78, 80))
        d.ellipse(m(x - r, y - r, x + r, y + r), fill=(66, 146, 110), outline=TINTA, width=2 * E)
    for x, y in ((120, 32), (146, 42), (190, 28)):
        for s in (-1, 1):
            d.arc(m(x + (s - 1) * 6, y, x + (s + 1) * 6, y + 9), 190, 350, fill=TINTA, width=2 * E)
    centro(d, 224, 24, "ATÉ LOGO!", 25, BRANCO, 3)
    moldura(d, 448, 160, TINTA, 4)
    f.cola(im, MURAL_RET)

    # portas do armário aéreo da Copa
    im, d = f.novo(ARMARIO, (238, 152, 92))
    for k in range(4):
        x = k * 64
        d.rectangle(m(x + 1, 1, x + 63, 95), fill=(246, 172, 108), outline=TINTA, width=2 * E)
        d.rectangle(m(x + 10, 11, x + 54, 84), fill=(255, 196, 134), outline=(190, 104, 70), width=2 * E)
        h = x + (49 if k % 2 == 0 else 13)
        d.rounded_rectangle(m(h - 2, 64, h + 2, 80), 2 * E, fill=CREME, outline=TINTA, width=E)
        d.line(m(x + 14, 16, x + 40, 16), fill=(255, 226, 180), width=2 * E)
    f.cola(im, ARMARIO)
    f.salva("comodos.png")


# ---------------------------------------------------------------- atlas com recorte
TAPETE_VINIL = (0, 0, 384, 384)
TAPETE_GEO = (384, 0, 384, 256)
MEDALHAO = (768, 0, 256, 256)
LADRILHO = (384, 256, 256, 256)
PASSADEIRA = (640, 256, 96, 192)
PONTA = (640, 448, 96, 24)
VIOLAO = (768, 256, 96, 256)
GUITARRA = (864, 256, 96, 256)
VAGA = (0, 384, 192, 192)
GRELHA = (192, 384, 192, 64)
ZEBRA = (192, 448, 192, 128)
L_GALPAO = (0, 576, 512, 128)
L_CONNECT = (512, 576, 512, 128)
L_BITONET = (0, 704, 384, 128)
DOCA = (384, 704, 256, 96)
PNEU = (640, 704, 256, 128)
MANCHA = (896, 704, 128, 128)
GUIA = (0, 832, 256, 64)


def gasta(im, quanto):
    """Tinta velha: some em manchas pequenas."""
    l, a = im.size
    n = max(l, a)
    r = np.asarray(Image.fromarray(((ruido(512, 32) + ruido(512, 128)) * 127).astype(np.uint8)).resize((n, n)))[:a, :l] / 255
    v = np.asarray(im).copy()
    v[..., 3] = np.where(r < quanto, 0, v[..., 3])
    return Image.fromarray(v)


def op(cor):
    return cor + (255,)


def chao():
    f = Folha("RGBA")
    # tapete redondo do Estúdio: um disco de vinil
    im, d = f.novo(TAPETE_VINIL, (60, 44, 88))
    for r, cor in ((190, TINTA), (185, (86, 64, 134)), (172, (232, 178, 96)), (165, (66, 48, 104)), (150, (76, 56, 118)), (136, (66, 48, 104)),
                   (122, (76, 56, 118)), (108, (66, 48, 104)), (94, (76, 56, 118)), (78, TINTA), (74, CORAL), (56, (255, 206, 130)), (22, CORAL), (9, TINTA)):
        d.ellipse(m(192 - r, 192 - r, 192 + r, 192 + r), fill=op(cor))
    for a in (215, 35):
        d.arc(m(192 - 157, 192 - 157, 192 + 157, 192 + 157), a, a + 34, fill=op((132, 106, 186)), width=9 * E)
        d.arc(m(192 - 128, 192 - 128, 192 + 128, 192 + 128), a + 4, a + 28, fill=op((132, 106, 186)), width=7 * E)
    f.cola(im, TAPETE_VINIL)

    # tapete geométrico do Estúdio
    im, d = f.novo(TAPETE_GEO, (240, 200, 150))
    for y in range(12, 250, 9):   # franja
        for x in (2, 372):
            d.line(m(x, y, x + 10, y), fill=op(CREME), width=3 * E)
    d.rectangle(m(12, 4, 372, 252), fill=op((214, 92, 110)), outline=op(TINTA), width=3 * E)
    d.rectangle(m(24, 16, 360, 240), fill=op((250, 206, 140)), outline=op((130, 50, 84)), width=3 * E)
    d.rectangle(m(34, 26, 350, 230), fill=op((98, 74, 156)))
    for k in range(4):
        cx = 73.5 + k * 79
        for r, cor in ((1.0, (250, 206, 140)), (0.76, (214, 92, 110)), (0.5, (98, 74, 156)), (0.26, (250, 206, 140))):
            d.polygon(m(cx - 39 * r, 128, cx, 128 - 92 * r, cx + 39 * r, 128, cx, 128 + 92 * r), fill=op(cor))
    for k in range(5):
        for y in (26, 230):
            cx, s = 34 + k * 79, 1 if y < 100 else -1
            d.polygon(m(max(34, cx - 20), y, min(350, cx + 20), y, max(35, min(349, cx)), y + s * 44), fill=op(MENTA))
    f.cola(im, TAPETE_GEO)

    # medalhão de granito: antena com ondas
    im, d = f.novo(MEDALHAO, (120, 100, 150))
    for r, cor in ((126, (110, 88, 128)), (121, (150, 126, 190)), (106, (250, 226, 200)), (100, (110, 88, 128)), (96, (196, 176, 222))):
        d.ellipse(m(128 - r, 128 - r, 128 + r, 128 + r), fill=op(cor))
    for k in range(8):   # rosa dos ventos
        a = k * math.tau / 8
        r = 92 if k % 2 == 0 else 62
        for s, cor in ((-1, (112, 88, 160)), (1, (246, 206, 150))):
            b = a + s * math.tau / 16
            d.polygon(m(128, 128, 128 + math.cos(b) * 30, 128 + math.sin(b) * 30, 128 + math.cos(a) * r, 128 + math.sin(a) * r), fill=op(cor))
    d.ellipse(m(102, 102, 154, 154), fill=op((250, 226, 200)), outline=op((110, 88, 128)), width=3 * E)
    for r in (20, 13):
        d.arc(m(128 - r, 134 - r, 128 + r, 134 + r), 215, 325, fill=op((94, 134, 194)), width=4 * E)
    d.ellipse(m(124, 130, 132, 138), fill=op((94, 134, 194)))
    f.cola(im, MEDALHAO)

    # tapete de ladrilho hidráulico da Copa (6 x 6 peças)
    im, d = f.novo(LADRILHO, (120, 70, 60))
    d.rectangle(m(2, 2, 254, 254), fill=op((110, 66, 66)))
    p = 42
    for j in range(6):
        for i in range(6):
            x, y = 2 + i * p, 2 + j * p
            borda = i in (0, 5) or j in (0, 5)
            d.rectangle(m(x + 1, y + 1, x + p - 1, y + p - 1), fill=op((236, 116, 84) if borda else (255, 236, 200)))
            cx, cy = x + p / 2, y + p / 2
            if borda:
                d.polygon(m(cx - 13, cy, cx, cy - 13, cx + 13, cy, cx, cy + 13), fill=op((255, 214, 120)))
                d.ellipse(m(cx - 4, cy - 4, cx + 4, cy + 4), fill=op((110, 66, 66)))
            else:
                for qx, qy in ((x + 1, y + 1), (x + p - 1, y + 1), (x + 1, y + p - 1), (x + p - 1, y + p - 1)):
                    caixa = (qx - 15, qy - 15, qx + 15, qy + 15)
                    a0 = {(0, 0): 0, (1, 0): 90, (1, 1): 180, (0, 1): 270}[(int(qx > cx), int(qy > cy))]
                    d.pieslice(m(*caixa), a0, a0 + 90, fill=op((90, 160, 170)))
                for k in range(4):
                    a = k * math.tau / 4 + math.tau / 8
                    ex, ey = cx + math.cos(a) * 7, cy + math.sin(a) * 7
                    d.ellipse(m(ex - 5, ey - 5, ex + 5, ey + 5), fill=op((236, 116, 84)))
                d.ellipse(m(cx - 3, cy - 3, cx + 3, cy + 3), fill=op((255, 214, 120)))
    f.cola(im, LADRILHO)

    # passadeira (repete ao comprido) e a ponta com franja; em cinza claro: a cor vem da peça
    im, d = f.novo(PASSADEIRA, (200, 190, 210))
    d.rectangle(m(0, 0, 96, 192), fill=op((150, 138, 166)))
    d.rectangle(m(7, 0, 89, 192), fill=op((255, 236, 196)))
    d.rectangle(m(11, 0, 85, 192), fill=op((206, 192, 218)))
    for y in range(0, 192, 48):
        d.polygon(m(48, y + 4, 72, y + 24, 48, y + 44, 24, y + 24), fill=op((236, 222, 240)))
        d.polygon(m(48, y + 13, 61, y + 24, 48, y + 35, 35, y + 24), fill=op((166, 150, 186)))
        for x in (11, 85):
            s = 1 if x < 48 else -1
            d.polygon(m(x, y - 9, x + s * 11, y, x, y + 9), fill=op((166, 150, 186)))
            d.polygon(m(x, y + 39, x + s * 11, y + 48, x, y + 57), fill=op((166, 150, 186)))
    f.cola(im, PASSADEIRA)
    im, d = f.novo(PONTA, (200, 190, 210))
    d.rectangle(m(0, 0, 96, 14), fill=op((150, 138, 166)))
    d.rectangle(m(7, 0, 89, 5), fill=op((255, 236, 196)))
    for x in range(3, 96, 6):
        d.line(m(x, 14, x, 23), fill=op((255, 236, 196)), width=3 * E)
    f.cola(im, PONTA)

    # violão e guitarra pendurados (a parede aparece em volta)
    def braco(d, cor, topo):
        d.rectangle(m(41, 40, 55, 150), fill=op((110, 66, 66)), outline=op(TINTA), width=2 * E)
        for y in range(52, 148, 12):
            d.line(m(43, y, 53, y), fill=op((206, 190, 170)), width=E)
        d.rounded_rectangle(m(36, 10, 60, 42), 5 * E, fill=op(cor), outline=op(TINTA), width=2 * E)
        for y in (17, 26, 35):
            for x in (33, 63):
                d.ellipse(m(x - 3, y - 3, x + 3, y + 3), fill=op(topo), outline=op(TINTA), width=E)
    im, d = f.novo(VIOLAO, (222, 150, 80))
    for g, cor in ((3, TINTA), (0, (236, 160, 84))):
        d.ellipse(m(18 - g, 128 - g, 78 + g, 184 + g), fill=op(cor))
        d.ellipse(m(6 - g, 166 - g, 90 + g, 246 + g), fill=op(cor))
    d.arc(m(12, 172, 84, 240), 100, 170, fill=op((255, 206, 130)), width=4 * E)
    d.ellipse(m(33, 156, 63, 186), fill=op((92, 50, 60)), outline=op((255, 214, 140)), width=3 * E)
    d.rounded_rectangle(m(30, 212, 66, 221), 2 * E, fill=op((92, 50, 60)))
    braco(d, (150, 90, 70), CREME)
    for x in (45, 48, 51):
        d.line(m(x, 20, x, 214), fill=op((250, 240, 220)), width=max(1, E // 2))
    f.cola(im, VIOLAO)
    im, d = f.novo(GUITARRA, (94, 200, 196))
    corpo = [(40, 150), (20, 126), (8, 140), (16, 172), (6, 214), (22, 244), (50, 246), (80, 240), (90, 210), (78, 180), (86, 150), (74, 136), (58, 152)]
    d.polygon(m(*[v for p in corpo for v in p]), fill=op((86, 206, 200)))
    d.line(m(*[v for p in corpo + corpo[:2] for v in p]), fill=op(TINTA), width=4 * E, joint="curve")
    d.polygon(m(34, 170, 62, 168, 74, 216, 30, 222), fill=op(BRANCO), outline=op(TINTA))
    for y in (178, 194):
        d.rounded_rectangle(m(36, y, 62, y + 8), 2 * E, fill=op(TINTA))
    d.rectangle(m(36, 212, 62, 218), fill=op((206, 204, 226)), outline=op(TINTA), width=E)
    for x, y in ((74, 206), (78, 218)):
        d.ellipse(m(x - 4, y - 4, x + 4, y + 4), fill=op(AMARELO), outline=op(TINTA), width=E)
    braco(d, (255, 226, 170), (206, 204, 226))
    for x in (45, 48, 51):
        d.line(m(x, 20, x, 212), fill=op((250, 240, 220)), width=max(1, E // 2))
    f.cola(im, GUITARRA)

    # pintura do Galpão: canto de vaga, zebra em moldura, DOCA, marca de pneu, mancha
    im, d = f.novo(VAGA, AMARELO)
    for sx in (0, 1):
        for sy in (0, 1):
            q = [(4, 4), (62, 4), (62, 18), (18, 18), (18, 62), (4, 62)]
            d.polygon(m(*[v for (x, y) in q for v in ((192 - x) if sx else x, (192 - y) if sy else y)]), fill=op(AMARELO))
    f.cola(gasta(im, 0.27), VAGA)
    im, d = f.novo(ZEBRA, AMARELO)
    d.rectangle(m(0, 0, 192, 128), fill=op((74, 60, 96)))
    for x in range(-128, 192, 24):
        d.polygon(m(x, 128, x + 12, 128, x + 140, 0, x + 128, 0), fill=op(AMARELO))
    im = gasta(im, 0.25)
    ImageDraw.Draw(im).rectangle(m(14, 14, 178, 114), fill=AMARELO + (0,))
    f.cola(im, ZEBRA)
    im, d = f.novo(DOCA, AMARELO)
    centro(d, 128, 46, "DOCA 1", 54, op(AMARELO))
    f.cola(gasta(im, 0.27), DOCA)
    im, d = f.novo(PNEU, (120, 104, 146))
    for y0 in (22, 90):
        for x in range(0, 252, 8):
            y = y0 + math.sin(x / 256 * math.pi) * 14
            d.polygon(m(x, y - 8, x + 5, y - 8, x + 7, y, x + 5, y + 8, x, y + 8, x + 2, y), fill=op((164, 152, 186)))
    f.cola(gasta(im, 0.36), PNEU)
    im, d = f.novo(MANCHA, (150, 138, 170))
    for x, y, r in ((52, 60, 40), (86, 70, 30), (30, 90, 18), (102, 34, 13), (20, 30, 7), (114, 104, 6)):
        d.ellipse(m(x - r, y - r * 0.85, x + r, y + r * 0.85), fill=op((186, 176, 204)))
    d.ellipse(m(34, 46, 78, 78), fill=op((170, 158, 190)))
    f.cola(im, MANCHA)

    # canaleta com grelha e a guia verde do NOC
    im, d = f.novo(GRELHA, (120, 118, 150))
    d.rectangle(m(0, 2, 192, 62), fill=op((168, 174, 196)), outline=op(TINTA), width=2 * E)
    d.rectangle(m(0, 10, 192, 54), fill=op((56, 48, 80)))
    for y, cor in ((22, MENTA), (33, CORAL), (43, AZUL)):   # cabos que aparecem pela grelha
        d.line(m(0, y, 192, y), fill=op(cor), width=5 * E)
    for x in range(0, 192, 12):
        d.rectangle(m(x, 10, x + 5, 54), fill=op((150, 156, 182)))
    f.cola(im, GRELHA)
    im, d = f.novo(GUIA, (94, 206, 160))
    d.rectangle(m(0, 6, 256, 16), fill=op((94, 206, 160)))
    d.rectangle(m(0, 48, 256, 58), fill=op((94, 206, 160)))
    for x in range(16, 256, 64):
        d.polygon(m(x, 23, x + 18, 23, x + 30, 32, x + 18, 41, x, 41, x + 11, 32), fill=op((94, 206, 160)))
    f.cola(gasta(im, 0.2), GUIA)

    # letreiros pintados na parede
    for r, t, tam, cor in ((L_GALPAO, "GALPÃO 01", 76, BRANCO), (L_CONNECT, "BR CONNECT", 68, (255, 190, 90)), (L_BITONET, "BITONET", 70, (140, 226, 236))):
        im, d = f.novo(r, cor)
        centro(d, r[2] / 2, r[3] / 2 - 2, t, tam, op(cor), 5, op((92, 66, 124)))
        f.cola(gasta(im, 0.27), r)
    f.salva("comodos_chao.png")


porcelanato()
concreto()
elevado()
comodos()
chao()
