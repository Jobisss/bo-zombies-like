"""Atlas das plantas (scripts/modelos_plantas.gd): folhas, flor, vaso, terra e madeira numa imagem só.

Rodar da pasta do projeto:  python ferramentas/textura_plantas.py
Estilo Cartum pintado à mão: um lado da folha claro e o outro na sombra, nervura clara com risco de
tinta e borda escura. O recorte da folha é da malha, não da textura (nada de transparência). O vaso
é cinza claro: o jogo multiplica pela cor da peça. Os retângulos são os mesmos de ModelosPlantas.
Precisa de numpy e Pillow.
"""
import os

import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LADO, MULT = 512, 3  # desenha no triplo e reduz: linha lisa
TINTA = "#1F3A35"


def cor(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


def macio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def pintar(img, c, a):
    a = np.clip(a, 0, 1)[..., None]
    return img * (1 - a) + (cor(c) if isinstance(c, str) else c) * a


def tela(w, h):
    """x de -1 a 1 (lado da folha), t de 0 (base) a 1 (ponta, em cima da imagem)."""
    y, x = np.mgrid[0:h * MULT, 0:w * MULT].astype(float) + 0.5
    return x / (w * MULT) * 2 - 1, 1 - y / (h * MULT)


def lisa(x, t, sombra, meio, luz):
    """Base comum: metade clara e metade escura, manchas de pincel e ponta mais clara."""
    img = np.ones(x.shape + (3,)) * cor(meio)
    img = pintar(img, sombra, macio(-0.02, 0.02, x) * 0.85)
    onda = 0.08 * np.sin(t * 23) + 0.05 * np.sin(t * 51 + 1)
    img = pintar(img, luz, 0.8 * macio(0.12, 0.04, np.abs(x + 0.42 + onda) - 0.16) * macio(0.1, 0.35, t))
    img = pintar(img, meio, 0.5 * macio(0.1, 0.03, np.abs(x - 0.45 + onda) - 0.1) * macio(0.2, 0.5, t))
    return pintar(img, sombra, 0.8 * macio(0.2, 0.0, t))  # perto do talo fica escuro (oclusão)


def nervura(img, x, larg, luz):
    img = pintar(img, TINTA, 0.8 * macio(larg + 0.05, larg + 0.02, np.abs(x - 0.03)))
    return pintar(img, luz, macio(larg + 0.01, larg - 0.02, np.abs(x)))


def samambaia(w, h):
    x, t = tela(w, h)
    img = lisa(x, t, "#2E8A5C", "#4DB56C", "#8FDC7E")
    # um risco de tinta entre um folíolo e outro, subindo para a ponta (8 pares, como na malha)
    f = (t - 0.075 * np.abs(x)) * 8
    d = np.abs(f - np.round(f)) / 8
    img = pintar(img, TINTA, 0.85 * macio(0.0095, 0.005, d) * macio(0.1, 0.25, np.abs(x)))
    m = np.abs(f - np.floor(f) - 0.5) / 8
    img = pintar(img, "#B9EE96", 0.7 * macio(0.007, 0.003, m) * macio(0.85, 0.6, np.abs(x)))
    return nervura(img, x, 0.06, "#C9F29E")


def espada(w, h):
    x, t = tela(w, h)
    img = lisa(x, t, "#2B7560", "#3F9670", "#6CBF86")
    # faixas onduladas atravessadas
    for k in range(15):
        c = 0.05 + k * 0.064
        y = t - c - 0.012 * np.sin(x * 5 + k * 1.7) - 0.006 * np.sin(x * 13 + k)
        g = 0.007 + 0.005 * np.sin(k * 2.3)
        img = pintar(img, "#235A50", 0.8 * macio(g + 0.004, g, np.abs(y)) * macio(0.95, 0.6, np.abs(x + 0.2 * np.sin(k * 4))))
    borda = 0.7 + 0.03 * np.sin(t * 40)
    img = pintar(img, TINTA, 0.7 * macio(borda - 0.07, borda - 0.02, np.abs(x)))
    return pintar(img, "#F2DC7C", macio(borda - 0.01, borda + 0.03, np.abs(x)))


def lirio(w, h):
    x, t = tela(w, h)
    img = lisa(x, t, "#256F56", "#3C9C67", "#7BCB79")
    f = (t - 0.16 * np.abs(x) ** 0.8) * 8
    d = np.abs(f - np.round(f)) / 8
    img = pintar(img, "#1F5E4B", 0.8 * macio(0.008, 0.003, d) * macio(0.95, 0.75, np.abs(x)))
    return nervura(img, x, 0.05, "#B4E890")


def costela(w, h):
    x, t = tela(w, h)
    img = lisa(x, t, "#23785A", "#38A06B", "#74CE80")
    f = (t - 0.2 * np.abs(x)) * 6
    d = np.abs(f - np.round(f)) / 6
    img = pintar(img, TINTA, 0.55 * macio(0.011, 0.007, np.abs(d - 0.004)) * macio(1.0, 0.8, np.abs(x)))
    img = pintar(img, "#A6E592", macio(0.0065, 0.003, d) * macio(0.95, 0.75, np.abs(x)))
    return nervura(img, x, 0.035, "#C2F0A0")


def vaso(w, h, desenho):
    x, t = tela(w, h)
    u = (x + 1) / 2
    img = np.ones(x.shape + (3,)) * 226.0
    img = pintar(img, "#B9B2C4", 0.85 * macio(0.42, 0.1, t + 0.03 * np.sin(u * TAU * 3)))
    img = pintar(img, "#FFFFFF", 0.9 * macio(0.03, 0.01, np.abs(t - 0.71 - 0.012 * np.sin(u * TAU * 4))) * macio(0.1, 0.4, np.sin(u * TAU * 2 + 1)))
    if desenho:
        # friso em zigue-zague pintado à mão no meio do vaso
        z = 0.47 + 0.09 * (np.abs(((u * 12) % 1) - 0.5) * 4 - 1)
        img = pintar(img, "#FFFFFF", macio(0.075, 0.06, np.abs(t - z)))
        img = pintar(img, "#8D7F9C", macio(0.04, 0.025, np.abs(t - z)))
    else:
        for k, c in enumerate((0.13, 0.37, 0.62, 0.86)):  # lascas e riscos de pincel
            r = np.hypot((u - c) * 2.2, t - 0.3 - 0.09 * (k % 3))
            img = pintar(img, "#A59CB4", 0.8 * macio(0.035, 0.022, r + 0.01 * np.sin(u * 190)))
        img = pintar(img, "#A59CB4", 0.6 * macio(0.012, 0.006, np.abs(t - 0.2 - 0.01 * np.sin(u * TAU * 5))) * macio(-0.2, 0.2, np.sin(u * TAU * 3)))
    img = pintar(img, "#6E6380", 0.85 * macio(0.79, 0.81, t) * macio(0.86, 0.84, t))  # sombra da borda
    return pintar(img, "#F6F3FA", macio(0.85, 0.87, t))


def terra(w, h):
    rng = np.random.default_rng(7)
    x, t = tela(w, h)
    y = t * 2 - 1
    img = np.ones(x.shape + (3,)) * cor("#6B4638")
    for k in range(60):
        r = np.hypot(x - rng.uniform(-1, 1), y - rng.uniform(-1, 1))
        g = rng.uniform(0.05, 0.13)
        img = pintar(img, "#3E2830", macio(g + 0.03, g, r))
        img = pintar(img, ("#8C5F48", "#7A5040", "#A87A58")[k % 3], macio(g, g - 0.03, r + 0.02))
    return img


def flor(w, h):
    x, t = tela(w, h)
    img = np.ones(x.shape + (3,)) * cor("#FFF8EC")
    img = pintar(img, "#E3D3E6", 0.9 * macio(-0.02, 0.05, x))
    img = pintar(img, "#BFE0A0", 0.9 * macio(0.25, 0.0, t))
    img = pintar(img, "#B79DBF", 0.7 * macio(0.05, 0.02, np.abs(np.abs(x) - 0.45 * np.sin(np.pi * t))))
    return pintar(img, "#8F7A9C", 0.7 * macio(0.05, 0.02, np.abs(x)))


def lisinha(w, h, a, b, listra):
    x, t = tela(w, h)
    img = pintar(np.ones(x.shape + (3,)) * cor(a), b, macio(-0.1, 0.1, x))
    return pintar(img, b, 0.8 * macio(0.06, 0.03, np.abs(((t * listra) % 1) - 0.5)))


TAU = 2 * np.pi
# (x, y, largura, altura) em px: iguais aos de scripts/modelos_plantas.gd
PEDACOS = [
    (0, 0, 128, 256, samambaia), (128, 0, 64, 256, espada), (192, 0, 128, 256, lirio), (320, 0, 192, 256, costela),
    (0, 256, 256, 128, lambda w, h: vaso(w, h, False)), (0, 384, 256, 128, lambda w, h: vaso(w, h, True)),
    (256, 256, 128, 128, terra), (384, 256, 64, 128, flor),
    (448, 256, 32, 64, lambda w, h: lisinha(w, h, "#FFE08A", "#E0A94E", 7)),
    (480, 256, 32, 64, lambda w, h: lisinha(w, h, "#6CC077", "#3A8A5E", 3)),
    (448, 320, 64, 64, lambda w, h: lisinha(w, h, "#D99A5E", "#A8683F", 2)),
]

if __name__ == "__main__":
    img = Image.new("RGB", (LADO, LADO), "#3C9C67")
    for px, py, w, h, f in PEDACOS:
        a = np.clip(f(w, h), 0, 255).astype(np.uint8)
        img.paste(Image.fromarray(a).resize((w, h), Image.LANCZOS), (px, py))
    destino = os.path.join(RAIZ, "dados", "texturas_pecas", "plantas.png")
    img.save(destino)
    print(destino)
