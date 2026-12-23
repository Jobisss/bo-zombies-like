"""Desenha as gravuras da Katana Fibra do 2º turbo (dados/armas_tex/katana_turbo.png).
Vermelho = vinho, verde = ouro, azul = sulco escuro, vermelho + verde = luz de sangue.
Uso: python3 ferramentas/gerar_textura_katana_turbo.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

L, A, S = 2048, 1024, 3  # tamanho final e folga para suavizar
# (z na frente, z atrás, y de baixo, y de cima) em metros -> (x0, y0, x1, y1) na imagem.
# Precisa bater com ModeloKatanaTurbo.REGIOES.
LAMINA = ((-0.92, -0.03, -0.04, 0.10), (0, 0, 2048, 322))
CORPO = ((-0.92, -0.03, -0.04, 0.10), (0, 330, 2048, 652))
ASA = ((-0.075, 0.045, 0.0, 0.135), (0, 660, 324, 1024))

canais = [Image.new("L", (L * S, A * S), 0) for _ in range(3)]
desenhos = [ImageDraw.Draw(c) for c in canais]
TINTAS = {"nada": (0, 0, 0), "vinho": (255, 0, 0), "ouro": (0, 255, 0), "sulco": (0, 0, 255), "luz": (255, 255, 0)}


def curva(z):
    """Quanto a lâmina sobe em z (igual a ModeloKatanaTurbo._curva)."""
    t = (-z - 0.05) / 0.85
    return 0.046 * t * t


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


def linha(tinta, reg, pts, m, fim=None):
    """Risco que pode afinar de m até fim."""
    p = [ponto(reg, *q) for q in pts]
    for d, v in zip(desenhos, TINTAS[tinta]):
        for i in range(len(p) - 1):
            for k in range(17):
                u = (i + k / 16) / (len(p) - 1)
                x, y = (p[i][j] + (p[i + 1][j] - p[i][j]) * k / 16 for j in (0, 1))
                w = px(reg, m + ((m if fim is None else fim) - m) * u) / 2
                d.ellipse((x - w, y - w, x + w, y + w), fill=v)


def arco(a, b, barriga, n=10):
    """Do ponto a ao b fazendo barriga (m) para o lado."""
    dz, dy = b[0] - a[0], b[1] - a[1]
    c = math.hypot(dz, dy)
    return [(a[0] + dz * k / n - dy / c * barriga * math.sin(math.pi * k / n),
             a[1] + dy * k / n + dz / c * barriga * math.sin(math.pi * k / n)) for k in range(n + 1)]


# ---------------------------------------------------------------- fio: o vinho escorre em gotas
MEIO = -0.006  # onde o corpo termina e o fio aparece
gotas = [(-0.105, 0.009, 0.0060), (-0.150, 0.0045, 0.0045), (-0.205, 0.0125, 0.0065), (-0.262, 0.006, 0.0050),
         (-0.318, 0.0100, 0.0060), (-0.372, 0.0040, 0.0042), (-0.430, 0.0130, 0.0068), (-0.492, 0.0060, 0.0050),
         (-0.548, 0.0105, 0.0060), (-0.604, 0.0045, 0.0045), (-0.662, 0.0120, 0.0062), (-0.718, 0.0055, 0.0045)]


def beira(folga):
    """Linha de baixo do vinho: reta com gotas penduradas."""
    pts = []
    n = 900
    for k in range(n + 1):
        z = -0.06 + (-0.80 + 0.06) * k / n
        y = 0.0025
        for gz, alto, meia in gotas:
            d = abs(z - gz) / (meia + folga * 0.6)
            if d < 2.2:
                # corpo redondo na ponta e pescoço que abre em cima
                y = max(y, (alto + 0.0025) * (math.sqrt(1 - d * d * 0.55) if d < 1 else 0.67 * (1 - (d - 1) / 1.2) ** 2))
        pts.append((z, MEIO + curva(z) - y - folga))
    return pts


alto = [(-0.82, 0.10), (-0.04, 0.10)]
forma("sulco", LAMINA, beira(0.0016) + alto)
forma("vinho", LAMINA, beira(0.0) + alto)
# brilho do fio perto da ponta e nas curvas
for a, b, y in ((-0.10, -0.19, -0.0215), (-0.46, -0.60, -0.0215), (-0.70, -0.76, -0.0200)):
    linha("sulco", LAMINA, [(a + (b - a) * k / 8, y + curva(a + (b - a) * k / 8)) for k in range(9)], 0.0008, 0.0003)

# ---------------------------------------------------------------- corpo: nervuras de asa até cada espinho
ESPINHOS = [(-0.250, 0.046), (-0.415, 0.052), (-0.580, 0.056), (-0.735, 0.056)]
for z, y in ESPINHOS:
    y += curva(z) - 0.0065
    base = (z - 0.035, 0.012 + curva(z - 0.035))
    linha("ouro", CORPO, arco(base, (z + 0.001, y), 0.004), 0.0030, 0.0012)
    for k, m in ((0.045, 0.006), (0.075, 0.004)):
        b2 = (z - 0.030 - k * 0.55, 0.014 + curva(z - 0.030 - k * 0.55))
        linha("sulco", CORPO, arco(b2, (z - k * 0.42, y - 0.008 - k * 0.10), m), 0.0014, 0.0005)
# filete de ouro acompanhando o canal
for dy in (0.0128, -0.0028):
    linha("ouro", CORPO, [(-0.115 - 0.61 * k / 40, dy + curva(-0.115 - 0.61 * k / 40)) for k in range(41)], 0.0011)
# morceguinhos de ouro voando para a ponta, na base e no fim da lâmina
def morcego(reg, z, y, m, tinta="ouro"):
    meio = [(-1.0, 0.0), (-.72, .20), (-.80, .42), (-.52, .25), (-.42, .60), (-.18, 1.05), (.02, .62), (.10, .95), (.32, .30), (.42, 0.0)]
    pts = meio + [(a, -b) for a, b in reversed(meio)]
    forma(tinta, reg, [(z + a * m, y + b * m) for a, b in pts])


morcego(CORPO, -0.775, 0.018 + curva(-0.775), 0.0125)
morcego(CORPO, -0.812, 0.019 + curva(-0.812), 0.0080)

# ---------------------------------------------------------------- asa: dedos escuros e pele em gomos
OMBRO, PULSO = (0.004, 0.0), (-0.046, 0.046)
for ponta, m in (((0.006, 0.112), 0.010), ((0.028, 0.072), 0.008), ((0.032, 0.034), 0.005)):
    linha("sulco", ASA, arco(PULSO, ponta, -m), 0.0034, 0.0016)
for a, b, m in (((-0.022, 0.082), (0.004, 0.092), 0.003), ((-0.006, 0.052), (0.016, 0.056), 0.003), ((-0.030, 0.074), (-0.012, 0.080), 0.002)):
    linha("sulco", ASA, arco(a, b, m), 0.0013, 0.0004)

img = Image.merge("RGB", [q.resize((L, A), Image.LANCZOS) for q in canais])
saida = Path(__file__).resolve().parent.parent / "dados" / "armas_tex" / "katana_turbo.png"
img.save(saida)
print(saida, saida.stat().st_size)
