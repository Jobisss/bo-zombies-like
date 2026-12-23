"""Desenha as gravuras da LutoGun do 2º turbo (dados/armas_tex/lutogun_turbo.png).
Vermelho = rosa, verde = osso, azul = sulco escuro, vermelho + verde = luz de alma.
Uso: python3 ferramentas/gerar_textura_lutogun_turbo.py
"""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw
import math

L, A, S = 1024, 1024, 3  # tamanho final e folga para suavizar
# (z na frente, z atrás, y de baixo, y de cima) em metros -> (x0, y0, x1, y1) na imagem.
# Precisa bater com ModeloLutogunTurbo.REGIOES.
TAMPA = ((-0.245, 0.135, -0.075, 0.070), (0, 0, 1024, 390))
TAMPA_D = ((-0.245, 0.135, -0.075, 0.070), (0, 394, 1024, 784))
DENTRO = ((-0.245, 0.135, -0.075, 0.070), (0, 790, 610, 1022))
LAPIDE = ((-0.045, 0.045, -0.075, 0.045), (640, 790, 814, 1022))
# caixão visto de lado (igual a ModeloLutogunTurbo.CAIXAO, sem os raios)
CAIXAO = [(-0.235, -0.036), (-0.235, 0.030), (0.030, 0.062), (0.125, 0.036), (0.125, -0.046), (0.030, -0.066)]

vermelho, verde, azul = (Image.new("L", (L * S, A * S), 0) for _ in range(3))
desenhos = [ImageDraw.Draw(c) for c in (vermelho, verde, azul)]
TINTAS = {"nada": (0, 0, 0), "rosa": (255, 0, 0), "osso": (0, 255, 0), "sulco": (0, 0, 255), "luz": (255, 255, 0)}


def ponto(reg, z, y):
    (z0, z1, y0, y1), (a, b, c, d) = reg
    return ((a + (z - z0) / (z1 - z0) * (c - a)) * S, (d - (y - y0) / (y1 - y0) * (d - b)) * S)


def px(reg, m):
    (z0, z1, _, _), (a, _, c, _) = reg
    return m / (z1 - z0) * (c - a) * S


def forma(tinta, reg, pts):
    p = [ponto(reg, *q) for q in pts]
    for d, v in zip(desenhos, TINTAS[tinta]):
        d.polygon(p, fill=v)


def bola(tinta, reg, z, y, r, ry=None):
    x, yy = ponto(reg, z, y)
    w, h = px(reg, r), px(reg, ry or r)
    for d, v in zip(desenhos, TINTAS[tinta]):
        d.ellipse((x - w, yy - h, x + w, yy + h), fill=v)


def linha(tinta, reg, pts, m):
    p = [ponto(reg, *q) for q in pts]
    w = px(reg, m)
    for d, v in zip(desenhos, TINTAS[tinta]):
        d.line(p, fill=v, width=round(w), joint="curve")
        for x, y in p:
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=v)


def encolhe(pts, m):
    """Contorno paralelo, m para dentro."""
    n, sai = len(pts), []
    for i in range(n):
        (ax, ay), (bx, by), (cx, cy) = pts[i - 1], pts[i], pts[(i + 1) % n]
        a, b = math.hypot(bx - ax, by - ay), math.hypot(cx - bx, cy - by)
        d0, d1 = ((bx - ax) / a, (by - ay) / a), ((cx - bx) / b, (cy - by) / b)
        # o contorno roda no sentido do relógio: para dentro é a normal da direita
        n0, n1 = (d0[1], -d0[0]), (d1[1], -d1[0])
        k = m / (1 + n0[0] * n1[0] + n0[1] * n1[1])
        sai.append((bx + (n0[0] + n1[0]) * k, by + (n0[1] + n1[1]) * k))
    return sai


# letras de lápide: riscos grossos com serifa curta, num quadro 0..1
LETRAS = {
    "L": (.72, [[(0, 1), (0, 0), (1, 0), (1, .22)]]),
    "U": (.86, [[(0, 1), (0, .24), (.24, 0), (.76, 0), (1, .24), (1, 1)]]),
    "T": (.86, [[(0, .86), (0, 1), (1, 1), (1, .86)], [(.5, 1), (.5, 0)]]),
    "O": (.92, [[(.24, 0), (.76, 0), (1, .24), (1, .76), (.76, 1), (.24, 1), (0, .76), (0, .24), (.24, 0)]]),
    "G": (.92, [[(1, .78), (.76, 1), (.24, 1), (0, .76), (0, .24), (.24, 0), (1, 0), (1, .46), (.60, .46)]]),
    "N": (.92, [[(0, 0), (0, 1), (1, 0), (1, 1)]]),
}


def nome(reg, texto, z0, z1, alto0, alto1, y_meio, traco, espelho):
    """O nome cresce junto com o caixão, da ponta para os ombros. espelho = lado direito."""
    folga = 0.30
    total = sum(LETRAS[c][0] for c in texto) + folga * (len(texto) - 1)

    def lugar(u, v):
        t = u / total
        z = z1 + (z0 - z1) * t if espelho else z0 + (z1 - z0) * t
        k = (z - z0) / (z1 - z0)
        return z, y_meio(z) + (v - 0.5) * (alto0 + (alto1 - alto0) * k)

    for tinta, grosso in (("sulco", traco + 0.0062), ("osso", traco)):
        u = 0.0
        for c in texto:
            w, riscos = LETRAS[c]
            for r in riscos:
                linha(tinta, reg, [lugar(u + x * w, v) for x, v in r], grosso)
            u += w + folga


def ramo(tinta, reg, z, y, m, vira=1):
    """Raminho da lápide da arma original."""
    def q(a, b):
        return z + vira * a * m, y + b * m
    linha(tinta, reg, [q(-.55, -1), q(-.15, -.35), q(.12, .25), q(.42, .95)], 0.10 * m)
    for a, b, g in ((-.30, -.55, 1), (-.22, -.42, -1), (0, .02, 1), (.02, .12, -1), (.24, .50, 1), (.28, .62, -1)):
        ang = math.radians(20 if g > 0 else 128)
        ca, sa = math.cos(ang), math.sin(ang)
        folha = [(0, 0), (.22, .17), (.50, .13), (.66, 0), (.50, -.13), (.22, -.17)]
        forma(tinta, reg, [q(a + (x * ca - v * sa), b + (x * sa + v * ca)) for x, v in folha])


for reg, espelho in ((TAMPA, False), (TAMPA_D, True)):
    # moldura: sulco, filete rosa e cravos de osso nos cantos
    fora = encolhe(CAIXAO, 0.0115)
    linha("sulco", reg, fora + [fora[0]], 0.0062)
    linha("rosa", reg, fora + [fora[0]], 0.0034)
    # veios da madeira envernizada
    for i, (a, b, y) in enumerate(((-0.205, -0.150, 0.0165), (-0.120, -0.040, 0.0310), (-0.190, -0.120, -0.0245),
                                   (-0.080, -0.010, -0.0400), (0.030, 0.075, -0.0465), (0.020, 0.090, 0.0385))):
        linha("sulco", reg, [(a, y), ((a + b) / 2, y + (0.0022 if i % 2 else -0.0022)), (b, y)], 0.0013)
    for z, y in encolhe(CAIXAO, 0.0115):
        bola("sulco", reg, z, y, 0.0058)
        bola("osso", reg, z, y, 0.0040)
    nome(reg, "LUTOGUN", -0.2085, -0.0190, 0.0180, 0.0400, lambda z: -0.0025, 0.0052, espelho)
    # plaquinha com o nome de quem se foi (o texto é um Label3D)
    placa = [(0.0060, -0.0230), (0.0010, -0.0170), (0.0010, 0.0130), (0.0060, 0.0190),
             (0.1000, 0.0190), (0.1050, 0.0130), (0.1050, -0.0170), (0.1000, -0.0230)]
    linha("sulco", reg, placa + [placa[0]], 0.0085)
    linha("osso", reg, placa + [placa[0]], 0.0045)
    forma("sulco", reg, placa)

# forro de cetim rosa, em losangos com botões, e as almas esperando a vez
forro = encolhe(CAIXAO, 0.005)
forma("rosa", DENTRO, forro)
risco, dentro_do_forro = Image.new("L", azul.size, 0), Image.new("L", azul.size, 0)
ImageDraw.Draw(dentro_do_forro).polygon([ponto(DENTRO, *q) for q in forro], fill=255)
for i in range(-14, 20):
    z = i * 0.024
    for s in (1, -1):
        ImageDraw.Draw(risco).line([ponto(DENTRO, z - 0.09 * s, -0.09), ponto(DENTRO, z + 0.09 * s, 0.09)], fill=255, width=round(px(DENTRO, 0.0014)))
azul.paste(ImageChops.lighter(azul, ImageChops.multiply(risco, dentro_do_forro)))
for z, y, r in ((-0.175, -0.004, 0.0165), (-0.105, 0.006, 0.0215), (-0.025, -0.006, 0.0270), (0.060, 0.004, 0.0300)):
    bola("luz", DENTRO, z, y + r * 0.10, r * 0.86, r)
    saia = [(z - r * 0.86, y + r * 0.1)] + [(z + r * 0.86 * (-1 + 2 * k / 6), y - r * (1.25 if k % 2 else 0.90)) for k in range(7)]
    forma("luz", DENTRO, saia + [(z + r * 0.86, y + r * 0.1)])
    for e in (-1, 1):
        bola("sulco", DENTRO, z + e * r * 0.32, y + r * 0.28, r * 0.13, r * 0.21)
    bola("sulco", DENTRO, z, y - r * 0.16, r * 0.16, r * 0.20)
linha("sulco", DENTRO, forro + [forro[0]], 0.005)

# lápide na soleira: moldura e raminho em cima (o nome vai embaixo, num Label3D)
arco = [(0.029 * math.cos(math.radians(a)), 0.010 + 0.027 * math.sin(math.radians(a))) for a in range(0, 181, 12)]
moldura = [(0.029, -0.066)] + arco + [(-0.029, -0.066)]
linha("sulco", LAPIDE, moldura + [moldura[0]], 0.0028)
ramo("sulco", LAPIDE, 0.0, 0.0085, 0.0180)
linha("sulco", LAPIDE, [(-0.018, -0.052), (0.018, -0.052)], 0.0024)

img = Image.merge("RGB", [q.resize((L, A), Image.LANCZOS) for q in (vermelho, verde, azul)])
saida = Path(__file__).resolve().parent.parent / "dados" / "armas_tex" / "lutogun_turbo.png"
saida.parent.mkdir(exist_ok=True)
img.save(saida)
print(saida, saida.stat().st_size)
