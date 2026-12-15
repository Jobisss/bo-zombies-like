"""Gera as texturas PS1 de piso e parede (128 x 128, repetem sem emenda a cada 2 m no jogo).
python3 tests/_gerar_texturas_ps1.py   (grava em dados/texturas)
Estilo PS1: pouca resolução, poucas cores, um pouco de "dither" e filtro nearest (prefixo ps1_).
"""
import os
import numpy as np
from PIL import Image

N = 128
PASTA = os.path.join(os.path.dirname(__file__), "..", "dados", "texturas")
rng = np.random.default_rng(7)


def ruido(escala, sem=0):
    """Ruído suave que emenda nas bordas (grade aleatória repetida + interpolação)."""
    r = np.random.default_rng(sem)
    g = r.random((escala, escala))
    x = np.arange(N) * escala / N
    i0 = np.floor(x).astype(int) % escala
    i1 = (i0 + 1) % escala
    t = x - np.floor(x)
    t = t * t * (3 - 2 * t)
    a = g[i0][:, i0] * (1 - t)[None, :] + g[i0][:, i1] * t[None, :]
    b = g[i1][:, i0] * (1 - t)[None, :] + g[i1][:, i1] * t[None, :]
    return a * (1 - t)[:, None] + b * t[:, None]


def fbm(sem, oitavas=((4, 0.5), (8, 0.3), (16, 0.2))):
    s = np.zeros((N, N))
    for k, (e, p) in enumerate(oitavas):
        s += ruido(e, sem * 10 + k) * p
    return s


def cor(hexa):
    hexa = hexa.lstrip("#")
    return np.array([int(hexa[i:i + 2], 16) for i in (0, 2, 4)], float)


def quantizar(img, niveis=24):
    """Poucas cores + dither ordenado 4x4 (cara de PS1)."""
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.5
    d = np.tile(bayer, (N // 4, N // 4))[:, :, None]
    passo = 256.0 / niveis
    return np.clip(np.floor(img / passo + 0.5 + d * 0.9) * passo, 0, 255)


def salvar(nome, img):
    img = quantizar(img)
    Image.fromarray(img.astype(np.uint8), "RGB").save(os.path.join(PASTA, nome + ".png"))
    print("ok", nome)


def misturar(base, sombra, t):
    return base[None, None, :] * (1 - t[:, :, None]) + sombra[None, None, :] * t[:, :, None]


def rachadura(img, sem, n, escuro):
    r = np.random.default_rng(sem)
    for _ in range(n):
        x, y = r.random() * N, r.random() * N
        ang = r.random() * 6.28
        for _ in range(int(r.integers(25, 60))):
            ang += r.normal(0, 0.25)
            x = (x + np.cos(ang)) % N
            y = (y + np.sin(ang)) % N
            img[int(y), int(x)] = img[int(y), int(x)] * 0.35 + escuro * 0.65


def pedrinhas(img, sem, n, cores):
    r = np.random.default_rng(sem)
    for _ in range(n):
        x, y = r.integers(0, N, 2)
        c = cores[r.integers(len(cores))]
        img[y, x] = c
        if r.random() < 0.3:
            img[y, (x + 1) % N] = c


# ------------------------------------------------------------------ pisos
def cimento_batido():
    t = fbm(1)
    img = misturar(cor("#A29D94"), cor("#6E6A64"), np.clip((t - 0.25) * 1.3, 0, 1))
    manchas = ruido(3, 99)
    img *= (0.92 + 0.14 * manchas)[:, :, None]
    img += (rng.random((N, N, 1)) - 0.5) * 18  # grão
    pedrinhas(img, 3, 160, [cor("#5E5A55"), cor("#B9B4AA"), cor("#7D776E")])
    rachadura(img, 4, 2, cor("#55524D"))
    salvar("ps1_cimento_batido", img)


def cimento_queimado():
    t = fbm(2, ((2, 0.5), (4, 0.35), (8, 0.15)))
    img = misturar(cor("#A7A9A6"), cor("#7B7F7D"), np.clip((t - 0.3) * 1.4, 0, 1))
    img += (rng.random((N, N, 1)) - 0.5) * 6
    for p in (0, 64):  # junta a cada 1 m
        img[p, :] = cor("#5C5F5E")
        img[:, p] = cor("#5C5F5E")
    salvar("ps1_cimento_queimado", img)


def taco_madeira():
    img = np.zeros((N, N, 3))
    tons = [cor("#9C6A3C"), cor("#B07B47"), cor("#8A5B33"), cor("#A87444"), cor("#C08A55")]
    veio = fbm(6, ((16, 0.6), (32, 0.4)))
    r = np.random.default_rng(11)
    for cy in range(4):
        for cx in range(4):
            deitado = (cx + cy) % 2 == 0
            for k in range(4):
                c = tons[r.integers(len(tons))]
                if deitado:
                    ys, xs = slice(cy * 32 + k * 8, cy * 32 + k * 8 + 8), slice(cx * 32, cx * 32 + 32)
                else:
                    ys, xs = slice(cy * 32, cy * 32 + 32), slice(cx * 32 + k * 8, cx * 32 + k * 8 + 8)
                img[ys, xs] = c
    lin = np.sin((np.arange(N)[:, None] * 0.9 + veio * 18)) * 0.5 + 0.5
    col = np.sin((np.arange(N)[None, :] * 0.9 + veio * 18)) * 0.5 + 0.5
    mask = np.zeros((N, N))
    for cy in range(4):
        for cx in range(4):
            ys, xs = slice(cy * 32, cy * 32 + 32), slice(cx * 32, cx * 32 + 32)
            mask[ys, xs] = lin[ys, xs] if (cx + cy) % 2 == 0 else col[ys, xs]
    img *= (0.88 + 0.12 * mask)[:, :, None]
    escuro = cor("#4A3020")
    for cy in range(4):
        for cx in range(4):
            deitado = (cx + cy) % 2 == 0
            for k in range(4):
                if deitado:
                    img[cy * 32 + k * 8, cx * 32:cx * 32 + 32] = escuro
                else:
                    img[cy * 32:cy * 32 + 32, cx * 32 + k * 8] = escuro
    salvar("ps1_taco_madeira", img)


def ladrilho_hidraulico():
    T = 16
    y, x = np.mgrid[0:T, 0:T] + 0.5
    creme, terra, cinza, preto = cor("#E9DFC8"), cor("#B5523B"), cor("#6E8A7E"), cor("#3A3633")
    tile = np.zeros((T, T, 3)) + creme
    d_canto = np.minimum.reduce([np.hypot(x - a, y - b) for a in (0, T) for b in (0, T)])
    tile[d_canto < 6.5] = terra
    tile[d_canto < 3.5] = cinza
    d_meio = np.abs(x - T / 2) + np.abs(y - T / 2)
    tile[d_meio < 4] = preto
    tile[d_meio < 2.5] = terra
    img = np.tile(tile, (N // T, N // T, 1))
    img *= (0.93 + 0.1 * ruido(8, 21))[:, :, None]
    img[::T, :] = img[::T, :] * 0.75
    img[:, ::T] = img[:, ::T] * 0.75
    salvar("ps1_ladrilho_hidraulico", img)


def caquinho_vermelho():
    r = np.random.default_rng(31)
    pts = r.random((190, 2)) * N
    tons = [cor("#B23B2E"), cor("#C4483A"), cor("#A2352A"), cor("#B8402F")] * 4 + [cor("#D9B54A"), cor("#2E2B2A")]
    cores = np.array([tons[r.integers(len(tons))] for _ in pts])
    y, x = np.mgrid[0:N, 0:N]
    d1 = np.full((N, N), 1e9)
    d2 = np.full((N, N), 1e9)
    idx = np.zeros((N, N), int)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(x - px)
        dx = np.minimum(dx, N - dx)
        dy = np.abs(y - py)
        dy = np.minimum(dy, N - dy)
        d = np.hypot(dx, dy)
        menor = d < d1
        d2 = np.where(menor, d1, np.minimum(d2, d))
        idx = np.where(menor, i, idx)
        d1 = np.where(menor, d, d1)
    img = cores[idx].astype(float)
    img *= (0.9 + 0.15 * ruido(16, 32))[:, :, None]
    junta = (d2 - d1) < 1.2
    img[junta] = cor("#8E8A84")
    salvar("ps1_caquinho_vermelho", img)


def azulejo_branco():
    T = 16
    img = np.zeros((N, N, 3)) + cor("#E6E8E6")
    r = np.random.default_rng(41)
    for ty in range(N // T):
        for tx in range(N // T):
            img[ty * T:(ty + 1) * T, tx * T:(tx + 1) * T] *= 0.96 + r.random() * 0.05
    img *= (0.97 + 0.04 * ruido(4, 42))[:, :, None]
    img[::T, :] = cor("#A8ABAA")
    img[:, ::T] = cor("#A8ABAA")
    salvar("ps1_azulejo_branco", img)


def terra_batida():
    t = fbm(51)
    img = misturar(cor("#9A7652"), cor("#6B4F35"), np.clip((t - 0.2) * 1.4, 0, 1))
    img += (rng.random((N, N, 1)) - 0.5) * 22
    pedrinhas(img, 52, 220, [cor("#B9A58A"), cor("#5A4532"), cor("#8E8170")])
    salvar("ps1_terra_batida", img)


# ------------------------------------------------------------------ paredes de madeira
def tabuas(nome, vertical, larg, tons, gap, sem):
    r = np.random.default_rng(sem)
    img = np.zeros((N, N, 3))
    veio = fbm(sem, ((8, 0.5), (32, 0.5)))
    n = N // larg
    for k in range(n):
        c = tons[r.integers(len(tons))]
        a, b = k * larg, (k + 1) * larg
        corte = int(r.integers(0, N))  # emenda da tábua numa altura qualquer
        if vertical:
            img[:, a:b] = c
            img[corte, a:b] = gap
            img[(corte + 1) % N, a:b] *= 1.08
        else:
            img[a:b, :] = c
            img[a:b, corte] = gap
    eixo = np.arange(N)
    if vertical:
        listra = np.sin(eixo[None, :] * 1.7 + veio * 25) * 0.5 + 0.5
    else:
        listra = np.sin(eixo[:, None] * 1.7 + veio * 25) * 0.5 + 0.5
    img *= (0.86 + 0.14 * listra)[:, :, None]
    for k in range(n):
        a = k * larg
        if vertical:
            img[:, a] = gap
            img[:, (a + 1) % N] *= 0.85
            img[:, a + larg - 1] *= 1.1
            for yy in (6, 70):  # pregos
                img[yy, a + larg // 2] = cor("#3A3530")
        else:
            img[a, :] = gap
            img[(a + larg - 1), :] *= 0.72  # sombra embaixo da tábua de cima (lambri sobreposto)
            img[(a + larg - 2), :] *= 0.85
    salvar(nome, img)


def reboco():
    t = fbm(61, ((8, 0.4), (16, 0.35), (32, 0.25)))
    img = misturar(cor("#E2D6BC"), cor("#B9AC92"), np.clip((t - 0.3) * 1.5, 0, 1))
    img += (rng.random((N, N, 1)) - 0.5) * 14
    rachadura(img, 62, 2, cor("#9C907A"))
    salvar("ps1_reboco", img)


if __name__ == "__main__":
    cimento_batido()
    cimento_queimado()
    taco_madeira()
    ladrilho_hidraulico()
    caquinho_vermelho()
    azulejo_branco()
    terra_batida()
    tabuas("ps1_madeira_tabuas", True, 16, [cor("#A9784A"), cor("#9A6B40"), cor("#B5875A"), cor("#8E6039")], cor("#3E2A1C"), 71)
    tabuas("ps1_madeira_lambri", False, 16, [cor("#C29462"), cor("#B5875A"), cor("#CC9F6E")], cor("#5A3E28"), 72)
    tabuas("ps1_madeira_velha", True, 16, [cor("#7C6A57"), cor("#6D5C4B"), cor("#86735E"), cor("#5E4F41")], cor("#2E251D"), 73)
    reboco()
