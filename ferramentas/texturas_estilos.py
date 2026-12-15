"""Gera conjuntos de texturas de mapa em 3 estilos (prévia das direções visuais).

Rodar da pasta do projeto:  python ferramentas/texturas_estilos.py [pasta_saida] [estilos...]
(sem estilos: só o cartum, que é o do jogo)
Cada textura cobre 2 m x 2 m do mundo (o jogo repete a cada 2 m) e emenda sem costura.
Estilos:
  suave  - escritório de verdade, macio (256 px, filtro linear)
  cartum - pintado à mão, contorno escuro e brilho na quina (256 px, filtro linear)
  ps1    - pixel art caprichada, rampa curta de cores e pontilhado (128 px, filtro nearest)
Precisa de numpy e Pillow.
"""
import colorsys
import os
import sys

import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


# ------------------------------------------------------------------ ruído sem emenda
def ruido_suave(n, celulas, semente):
    """Ruído de valor que emenda nas bordas (grade periódica, interpolação cosseno)."""
    rng = np.random.default_rng(semente)
    g = rng.random((celulas, celulas))
    t = np.arange(n) * celulas / n
    i0 = np.floor(t).astype(int) % celulas
    i1 = (i0 + 1) % celulas
    f = t - np.floor(t)
    f = (1 - np.cos(f * np.pi)) / 2
    a = g[i0][:, i0] * (1 - f)[None, :] + g[i0][:, i1] * f[None, :]
    b = g[i1][:, i0] * (1 - f)[None, :] + g[i1][:, i1] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]


def fbm(n, semente, oitavas=4, base=4):
    s, amp, tot = np.zeros((n, n)), 1.0, 0.0
    for o in range(oitavas):
        c = base * 2 ** o
        if c > n:
            break
        s += ruido_suave(n, c, semente + o * 17) * amp
        tot += amp
        amp *= 0.5
    return s / tot


def hexcor(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


# ------------------------------------------------------------------ layouts (o que é peça e o que é rejunte)
def grade(n, nx, ny, desloc=0.0, semente=0):
    """Placas retangulares. Devolve (id da placa, distância até a borda em px, u, v locais 0..1)."""
    y, x = np.mgrid[0:n, 0:n].astype(float) + 0.5
    ph = n / ny
    linha = np.floor(y / ph)
    xs = (x + linha * desloc * (n / nx)) % n
    pw = n / nx
    col = np.floor(xs / pw)
    u = (xs - col * pw) / pw
    v = (y - linha * ph) / ph
    dist = np.minimum.reduce([u * pw, (1 - u) * pw, v * ph, (1 - v) * ph])
    ident = (linha * 97 + col * 13 + semente) % 1009
    return ident, dist, u, v


def tabuas(n, colunas, semente):
    """Tábuas na vertical (tela) com emendas em alturas aleatórias."""
    rng = np.random.default_rng(semente)
    y, x = np.mgrid[0:n, 0:n].astype(float) + 0.5
    pw = n / colunas
    col = np.floor(x / pw)
    u = (x - col * pw) / pw
    ident = np.zeros((n, n))
    dist = np.zeros((n, n))
    v = np.zeros((n, n))
    for c in range(colunas):
        cortes = sorted(rng.choice(np.arange(2, 14), size=2, replace=False) * n / 16)
        cortes = [cortes[0], cortes[1]]
        m = col == c
        yy = y[m]
        seg = np.zeros_like(yy)
        lo = np.zeros_like(yy)
        hi = np.full_like(yy, n)
        # segmentos periódicos: [c1, c2), [c2, c1+n)
        a, b = cortes
        dentro = (yy >= a) & (yy < b)
        seg[dentro] = 1
        lo[dentro], hi[dentro] = a, b
        fora = ~dentro
        yf = np.where(yy[fora] < a, yy[fora] + n, yy[fora])
        lo[fora], hi[fora] = b, a + n
        yy2 = yy.copy()
        yy2[fora] = yf
        ident[m] = c * 7 + seg + 3
        du = np.minimum(u[m], 1 - u[m]) * pw
        dist[m] = np.minimum(du, np.minimum(yy2 - lo, hi - yy2))
        v[m] = (yy2 - lo) / (hi - lo)
    return ident, dist, u, v


def liso(n):
    z = np.zeros((n, n))
    return z, np.full((n, n), 1e9), z + 0.5, z + 0.5


# ------------------------------------------------------------------ superfícies (o desenho dentro da peça)
def sup(tipo, n, semente, u, v, ident):
    """Variação de tom de -1..1 dentro de cada peça."""
    if tipo == "pintura":
        return (fbm(n, semente, 4, 2) - 0.5) * 0.6 + (fbm(n, semente + 5, 2, 32) - 0.5) * 0.3
    if tipo == "reboco":
        return (fbm(n, semente, 5, 4) - 0.5) * 1.4
    if tipo == "carpete":
        rng = np.random.default_rng(semente)
        fio = rng.random((n, n))
        # placas alternam a direção da fibra (xadrez de carpete de escritório)
        y, x = np.mgrid[0:n, 0:n]
        lado = (ident.astype(int) % 2) == 0
        listra = np.where(lado, np.sin(x * 2.1), np.sin(y * 2.1))
        return (fio - 0.5) * 0.9 + listra * 0.25 + (fbm(n, semente + 3, 3, 4) - 0.5) * 0.6
    if tipo == "granilite":
        rng = np.random.default_rng(semente)
        s = (fbm(n, semente, 3, 4) - 0.5) * 0.4
        pontos = rng.random((n, n))
        s = s + np.where(pontos > 0.985, -2.2, 0) + np.where((pontos < 0.01), 1.4, 0)
        return s
    if tipo == "porcelanato":
        veio = np.sin((u * 2 + v * 1.1 + fbm(u.shape[0], semente, 4, 4) * 3) * 4.0)
        return (fbm(n, semente, 3, 4) - 0.5) * 0.5 + np.where(veio > 0.97, -0.25, 0)
    if tipo == "madeira":
        fase = (ident * 0.37) % 1.0
        anel = np.sin((u * 2.5 + fase * 6 + fbm(n, semente, 3, 8) * 1.5) * 9.0 + v * 2.0)
        return anel * 0.35 + (fbm(n, semente + 1, 2, 16) - 0.5) * 0.4
    if tipo == "forro":
        rng = np.random.default_rng(semente)
        poros = rng.random((n, n))
        return np.where(poros > 0.93, -0.9, 0) + (fbm(n, semente, 2, 4) - 0.5) * 0.3
    if tipo == "concreto":
        return (fbm(n, semente, 5, 4) - 0.5) * 1.2
    return np.zeros((n, n))


# ------------------------------------------------------------------ estilos
def ajusta(rgb, dl=0.0, ds=0.0):
    out = np.empty_like(rgb)
    flat = rgb.reshape(-1, 3) / 255.0
    o = out.reshape(-1, 3)
    for i, (r, g, b) in enumerate(flat):
        h, l, s = colorsys.rgb_to_hls(r, g, b)
        o[i] = colorsys.hls_to_rgb(h, min(max(l + dl, 0), 1), min(max(s + ds, 0), 1))
    return out * 255.0


def tons_das_pecas(ident, cores, variacao, semente):
    rng = np.random.default_rng(semente)
    ids = np.unique(ident)
    tabela_cor = {k: cores[rng.integers(len(cores))] for k in ids}
    tabela_v = {k: rng.uniform(-variacao, variacao) for k in ids}
    base = np.zeros(ident.shape + (3,))
    var = np.zeros(ident.shape)
    for k in ids:
        m = ident == k
        base[m] = hexcor(tabela_cor[k])
        var[m] = tabela_v[k]
    return base, var


TINTA = np.array([42.0, 27.0, 46.0])  # mesma cor do contorno de tela (scripts/contorno.gd)

BAYER4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16.0


def montar(estilo, n, layout, cores, rejunte, tipo, semente, larg_rej=1.0, forca=1.0, variacao=0.06, chanfro=True, escurece=0.7):
    ident, dist, u, v = layout
    base, var = tons_das_pecas(ident, cores, variacao, semente)
    s = sup(tipo, n, semente, u, v, ident) * forca
    rej = hexcor(rejunte)
    escala = n / 256.0
    lr = larg_rej * escala

    if estilo == "suave":
        lum = 1.0 + var + s * 0.07
        # chanfro: luz de cima/esquerda, sombra embaixo/direita, bem leve
        if chanfro:
            borda = np.clip(1 - (dist - lr) / (3 * escala), 0, 1)
            lado = np.where(u + v < 1.0, 0.05, -0.06)
            lum = lum + borda * lado * (dist > lr)
        rgb = base * lum[..., None]
        m_rej = dist <= lr
        rgb[m_rej] = rej
        # rejunte com borda suave (filtro linear)
        t = np.clip((dist - lr) / (0.8 * escala), 0, 1)[..., None]
        rgb = rgb * t + rej * (1 - t)
        return np.clip(rgb, 0, 255)

    if estilo == "cartum":
        # cor chapada + pinceladas grandes + contorno escuro + brilho na quina de cima
        # manchas de pincel: o ruído vira 3 degraus largos (parece tinta, não granulado)
        mancha = np.round(np.clip(fbm(n, semente + 40, 3, 2) - 0.5, -0.5, 0.5) * 4) / 4
        lum = 1.0 + var * 1.2 + mancha * 0.07 + np.round(s * 2) / 2 * 0.025
        rgb = base * lum[..., None]
        if chanfro:
            # risquinho de brilho só no canto de cima/esquerda de cada peça
            brilho = (dist > lr + 1.5 * escala) & (dist < lr + 4 * escala) & (u + v < 0.55)
            rgb[brilho] = rgb[brilho] * 0.45 + 255 * 0.55
            sombra = (dist > lr) & (dist < lr + 3 * escala) & (u + v > 1.45)
            rgb[sombra] = rgb[sombra] * 0.9
            # risquinhos de nanquim no canto de baixo/direita (o traço de HQ)
            canto = (u > 0.7) & (v > 0.55) & (dist > lr) & (dist < lr + 14 * escala)
            fase = ((u * 7 + v * 7) * 1.0 + (ident % 3) * 0.33) % 1.0
            risco = canto & (fase < 0.16) & (u + v > 1.45)
            rgb[risco] = rgb[risco] * 0.62
        contorno = dist <= lr
        # contorno de nanquim: a cor da peça misturada com a tinta (roxo quase preto)
        rgb[contorno] = base[contorno] * (1 - escurece) + TINTA * escurece
        return np.clip(rgb, 0, 255)

    if estilo == "ps1":
        lum = 1.0 + var + s * 0.12
        if chanfro:
            borda = (dist > lr) & (dist < lr + 1.5)
            lado = np.where(u + v < 1.0, 0.10, -0.12)
            lum = lum + borda * lado
        # quantiza em 5 tons com pontilhado (bayer 4x4)
        yy, xx = np.mgrid[0:n, 0:n]
        lim = BAYER4[yy % 4, xx % 4] - 0.5
        q = np.floor((lum - 0.80) / 0.08 + 0.5 + lim * 0.9)
        q = np.clip(q, 0, 5)
        lum = 0.80 + q * 0.08
        rgb = base * lum[..., None]
        rgb[dist <= lr] = rej
        return np.clip(rgb, 0, 255)
    raise ValueError(estilo)


# ------------------------------------------------------------------ catálogo por direção
def conjunto(estilo):
    N = 128 if estilo == "ps1" else 256
    rej_w = {"suave": 1.0, "cartum": 2.2, "ps1": 1.0}[estilo]
    pal = PALETAS[estilo]
    out = {}
    # paredes
    out["parede_pintada"] = montar(estilo, N, liso(N), [pal["branco_quente"]], pal["branco_quente"], "pintura", 3, forca=1.0 if estilo != "cartum" else 1.6, chanfro=False, variacao=0)
    out["parede_reboco"] = montar(estilo, N, liso(N), [pal["branco_quente"]], pal["branco_quente"], "reboco", 4, chanfro=False, variacao=0)
    out["parede_metro"] = montar(estilo, N, grade(N, 10, 20, 0.5, 1), [pal["azulejo"]], pal["rejunte_claro"], "pintura", 5, larg_rej=rej_w, variacao=0.03)
    out["parede_bloco"] = montar(estilo, N, grade(N, 5, 10, 0.5, 2), pal["blocos"], pal["rejunte_medio"], "concreto", 6, larg_rej=rej_w * 1.2, variacao=0.05, escurece=0.75)
    # pisos
    out["piso_carpete"] = montar(estilo, N, grade(N, 4, 4, 0, 3), pal["carpete"], pal["carpete"][0], "carpete", 7, larg_rej=0.3, variacao=0.05, chanfro=False)
    out["piso_porcelanato"] = montar(estilo, N, grade(N, 2, 2, 0, 4), [pal["porcelanato"]], pal["rejunte_claro"], "porcelanato", 8, larg_rej=rej_w, variacao=0.02)
    out["piso_ladrilho"] = montar(estilo, N, grade(N, 8, 8, 0, 5), pal["ladrilho"], pal["rejunte_claro"], "pintura", 9, larg_rej=rej_w, variacao=0.02)
    out["piso_elevado"] = montar(estilo, N, grade(N, 3, 3, 0, 6), [pal["elevado"]], pal["rejunte_medio"], "granilite", 10, larg_rej=rej_w * 1.5, variacao=0.03)
    out["piso_madeira"] = montar(estilo, N, tabuas(N, 8, 11), pal["madeira"], pal["madeira_rej"], "madeira", 11, larg_rej=rej_w, variacao=0.08)
    out["piso_concreto"] = montar(estilo, N, grade(N, 1, 1, 0, 7), [pal["concreto"]], pal["rejunte_medio"], "concreto", 12, larg_rej=rej_w * 0.8, variacao=0, chanfro=False)
    # teto
    out["forro"] = montar(estilo, N, grade(N, 3, 3, 0, 8), [pal["forro"]], pal["perfil_forro"], "forro", 13, larg_rej=rej_w * (0.7 if estilo == "cartum" else 1.6), variacao=0.015, escurece=0.25)
    return out


PALETAS = {
    "suave": {
        "branco_quente": "F6F1EA", "azulejo": "F7F6F2", "rejunte_claro": "C9C2BA", "rejunte_medio": "ABA39C",
        "blocos": ["E9E6E1", "E3DFDA", "EDEAE5"], "carpete": ["9C98AE", "A3A0B5"], "porcelanato": "EAE5DE",
        "ladrilho": ["F2EDE4", "E8E2D8"], "elevado": "DCDCDC", "madeira": ["C9A27E", "C29A76", "D0AA86"],
        "madeira_rej": "8F6E52", "concreto": "C9C4BE", "forro": "F5F4F0", "perfil_forro": "DCD9D3",
    },
    "cartum": {
        "branco_quente": "FFF3E4", "azulejo": "FFFDF6", "rejunte_claro": "C9BEDB", "rejunte_medio": "9C90B5",
        "blocos": ["FBF7F2", "F4EFE9", "FFFCF8"], "carpete": ["9C95D8", "A59EE0"], "porcelanato": "FFF5EA",
        "ladrilho": ["FFE9A8", "FFF6D6"], "elevado": "DDEFF0", "madeira": ["E8A86C", "F0B67C", "DE9C62"],
        "madeira_rej": "8A4F33", "concreto": "D8D2E4", "forro": "FFFFFF", "perfil_forro": "E6E1F2",
    },
    "ps1": {
        "branco_quente": "EEE6DA", "azulejo": "EEEDE6", "rejunte_claro": "A9A39B", "rejunte_medio": "8A827C",
        "blocos": ["D9D3CB", "CEC8BF", "E2DCD3"], "carpete": ["7F7A93", "878299"], "porcelanato": "DCD5CA",
        "ladrilho": ["E6DFD1", "D6CEBF"], "elevado": "C8C8C4", "madeira": ["B48660", "A97C58", "BF9068"],
        "madeira_rej": "5E4330", "concreto": "B7B1AA", "forro": "ECEAE4", "perfil_forro": "B9B5AD",
    },
}


def main():
    saida = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, "dados", "texturas")
    os.makedirs(saida, exist_ok=True)
    # o jogo usa o cartum (escolhido em 2026-12-15); os outros dois ficam para comparar
    estilos = sys.argv[2:] or ["cartum"]
    for estilo in estilos:
        for nome, rgb in conjunto(estilo).items():
            prefixo = {"suave": "sv_", "cartum": "ct_", "ps1": "ps1_v2_"}[estilo]
            Image.fromarray(rgb.astype(np.uint8)).save(os.path.join(saida, prefixo + nome + ".png"))
        print("ok", estilo)


if __name__ == "__main__":
    main()
