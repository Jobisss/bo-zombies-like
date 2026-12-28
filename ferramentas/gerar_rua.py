"""Desenha o chão do lado de fora do mapa (scripts/chao_rua.gd), estilo HQ/Cartum.
Uso: python3 ferramentas/gerar_rua.py   (precisa de Pillow e numpy)
Sai em dados/ceu/: rua_faixa.png, rua_esquina.png, rua_quintal.png e rua_grama.png (1024 x 1024), e o
arbusto e o capim entram no pedaço livre de predios.png (rode depois de gerar_ceu.py).

rua_faixa: 16 m ao longo da rua (emenda nas pontas) por 20 m do mapa para fora: grama, calçada de
ondas, meio-fio, asfalto, meio-fio e calçada. rua_esquina: a mesma rua fazendo a curva (20 x 20 m).
O alfa é a luz do poste: 0 = só a cor do clima, 1 = poça de luz acesa."""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from gerar_ceu import NANQUIM, SAIDA, cor, mistura

N = 1024
SS = 2
PX = N * SS
FUNDO = 20.0  # metros do mapa até os prédios
VOLTA = 16.0  # metros de rua por imagem
# distância do mapa, em metros (iguais em chao_rua.gd)
CALCADA, MEIO_FIO, RUA, FIM_RUA, CALCADA2 = 5.0, 9.6, 10.0, 17.0, 17.4
POSTE = 9.0

GRAMA, GRAMA_ESCURA, GRAMA_CLARA = cor("7FB08C"), cor("64957F"), cor("A3CC98")
ASFALTO, ASFALTO_ESCURO, ASFALTO_CLARO = cor("81769C"), cor("70658C"), cor("9388AC")
PEDRA, PEDRA_ESCURA = cor("DCCBD2"), cor("9A83AC")
MEIO, MEIO_CLARO = cor("C3B3C6"), cor("F1E4DC")
AMARELO_RUA = cor("FFD15C")
QUINTAL, QUINTAL_ESCURO = cor("A795B4"), cor("9383A5")


def moitinha(d, x, y, t, q, rng, cores):
    """Folhinhas soltas vistas de cima (nada de lado certo: dá para olhar de qualquer ponta da rua)."""
    for _ in range(rng.randint(4, 6)):
        a, e = rng.uniform(0, math.tau), t * rng.uniform(0.7, 1.2)
        px, py = x + rng.uniform(-t, t) * 0.7, y + rng.uniform(-t, t) * 0.7
        ux, uy = math.cos(a), math.sin(a)
        pts = [(px - ux * e * 0.5, py - uy * e * 0.5), (px - uy * 0.028, py + ux * 0.028),
               (px + ux * e * 0.5, py + uy * e * 0.5), (px + uy * 0.028, py - ux * 0.028)]
        d.polygon([(m * q, n * q) for m, n in pts], fill=rng.choice(cores))


def tufos_de_grama(d, larg, alt, px_m, n, rng, voltas, topo=0.0, base=None):
    """Moitinhas espalhadas, repetidas nas voltas para a imagem emendar."""
    base = alt if base is None else base
    for _ in range(n):
        x, y = rng.uniform(0, larg), rng.uniform(topo + 0.3, base - 0.3)
        t = rng.uniform(0.10, 0.24)
        c = GRAMA_ESCURA if rng.random() < 0.6 else GRAMA_CLARA
        semente = rng.random()
        for ox in voltas[0]:
            for oy in voltas[1]:
                moitinha(d, x + ox, y + oy, t, px_m, random.Random(semente), (c,))


def florzinhas(d, larg, px_m, n, rng, voltas, topo, base):
    for _ in range(n):
        x, y = rng.uniform(0, larg), rng.uniform(topo + 0.3, base - 0.3)
        c = rng.choice([cor("FFE9A8"), cor("F3A6C0"), cor("FFF3E2")])
        for ox in voltas[0]:
            for oy in voltas[1]:
                for k in range(5):
                    a = k * math.tau / 5
                    cx, cy = (x + ox + math.cos(a) * 0.055) * px_m, (y + oy + math.sin(a) * 0.055) * px_m
                    r = 0.042 * px_m
                    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=c)
                cx, cy, r = (x + ox) * px_m, (y + oy) * px_m, 0.035 * px_m
                d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=cor("F2A65A"))


def rachadura(d, x, y, px_m, rng, compr, c):
    a = rng.uniform(0, math.tau)
    pts = [(x, y)]
    for _ in range(int(compr / 0.22)):
        a += rng.uniform(-0.8, 0.8)
        x, y = x + math.cos(a) * 0.22, y + math.sin(a) * 0.22
        pts.append((x, y))
    d.line([(p * px_m, q * px_m) for p, q in pts], fill=c, width=max(2, int(0.035 * px_m)), joint="curve")


def manchas(rng, h, w, tam, limite):
    """Máscara de manchas redondas que emendam nos quatro lados (0 a 1, quase dura)."""
    m = np.zeros((h // 4, w // 4), np.float32)
    k = tam // 4
    ys, xs = np.mgrid[0:h // 4, 0:w // 4]
    for _ in range(limite):
        cx, cy, r = rng.uniform(0, w // 4), rng.uniform(0, h // 4), k * rng.uniform(0.5, 1.2)
        dx = np.abs(xs - cx)
        dy = np.abs(ys - cy)
        dx, dy = np.minimum(dx, w // 4 - dx), np.minimum(dy, h // 4 - dy)
        ang = np.arctan2(dy, dx)
        m = np.maximum(m, (np.hypot(dx, dy * 1.5) < r * (1 + 0.16 * np.sin(ang * 5 + cx))).astype(np.float32))
    return np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((w, h), Image.BILINEAR)) > 127


def perfil(dist, s, rng):
    """Cor da rua pela distância do mapa e pela posição ao longo dela (metros)."""
    img = np.empty(dist.shape + (3,), np.uint8)
    img[:] = GRAMA

    def pinta(m, c):
        img[m] = c
    h, w = dist.shape
    pinta(manchas(rng, h, w, 230, 16) & (dist < CALCADA), mistura(GRAMA, GRAMA_ESCURA, 0.45))
    # calçadas: pedra portuguesa em ondas do lado do mapa, placas do lado dos prédios
    m = (dist >= CALCADA) & (dist < MEIO_FIO)
    pinta(m, PEDRA)
    onda = np.sin(s * math.tau / 4.0)
    for k in range(3):
        c = CALCADA + 0.95 + k * 1.32
        pinta(m & (np.abs(dist - c - onda * 0.42) < 0.33), PEDRA_ESCURA)
    m = dist >= CALCADA2
    pinta(m, cor("B9A7BF"))
    placa = (np.floor(s / 2.0) + np.floor((dist - CALCADA2) / 1.3)).astype(int) % 2 == 0
    pinta(m & placa, cor("AE9BB8"))
    junta = (np.abs((s + 1.0) % 2.0 - 1.0) < 0.03) | (np.abs((dist - CALCADA2 + 0.65) % 1.3 - 0.65) < 0.03)
    pinta(m & junta, cor("7E6C94"))
    # asfalto
    m = (dist >= RUA) & (dist < FIM_RUA)
    pinta(m, ASFALTO)
    pinta(m & manchas(rng, h, w, 260, 14), mistura(ASFALTO, ASFALTO_ESCURO, 0.6))
    for c in (11.6, 13.0, 14.6, 15.9):  # trilho mais claro de tanto carro passar
        pinta(m & (np.abs(dist - c) < 0.17 + 0.06 * np.sin(s * math.tau / 8.0 + c)), mistura(ASFALTO, ASFALTO_CLARO, 0.55))
    pinta((dist >= RUA) & (dist < RUA + 0.45), ASFALTO_ESCURO)
    pinta((dist >= FIM_RUA - 0.45) & (dist < FIM_RUA), ASFALTO_ESCURO)
    pinta((np.abs(dist - 13.5) < 0.09) & (s % 4.0 > 1.0) & (s % 4.0 < 3.2), AMARELO_RUA)
    # meio-fio: topo claro, face escura para a rua, contorno
    for a, b, claro in ((MEIO_FIO, RUA, MEIO_FIO), (FIM_RUA, CALCADA2, CALCADA2 - 0.14)):
        pinta((dist >= a) & (dist < b), MEIO)
        pinta((dist >= claro) & (dist < claro + 0.14), MEIO_CLARO)
        pinta((dist >= a) & (dist < b) & (np.abs((s + 0.5) % 1.0 - 0.5) < 0.025), NANQUIM)
    for c, e in ((CALCADA, 0.05), (MEIO_FIO, 0.035), (RUA, 0.07), (FIM_RUA, 0.07), (CALCADA2, 0.035)):
        pinta(np.abs(dist - c) < e, NANQUIM)
    return img


def poca(x, y, cx, cy):
    """Luz do poste no chão: miolo forte e dois degraus macios."""
    r = np.hypot(x - cx, y - cy)
    s1 = np.clip((3.6 - r) / 1.0, 0, 1)
    s2 = np.clip((5.8 - r) / 1.6, 0, 1)
    return np.clip(0.45 * s1 + 0.40 * s2, 0, 1)


def guarda(img, luz, nome):
    """img RGB no dobro do tamanho; luz (N x N, 0 a 1) vai no alfa."""
    pequena = np.asarray(img.convert("RGB").resize((N, N), Image.BOX))
    a = (luz * 255 + 0.5).astype(np.uint8)
    Image.fromarray(np.dstack([pequena, a]), "RGBA").save(os.path.join(SAIDA, nome))
    print(nome)


def malha(m, n, w, h):
    """Metros no centro de cada pixel."""
    return np.meshgrid((np.arange(n) + 0.5) * w / n, (np.arange(m) + 0.5) * h / m)


def faixa():
    rng = random.Random(71)
    s, dist = malha(PX, PX, VOLTA, FUNDO)
    s, dist = s.astype(np.float32), dist.astype(np.float32)
    img = Image.fromarray(perfil(dist, s, rng))
    # o desenho por cima usa metros quadrados iguais: estica só no fim
    q = PX / FUNDO
    solto = img.resize((int(VOLTA * q), PX), Image.NEAREST)
    d = ImageDraw.Draw(solto)
    v = ((-VOLTA, 0, VOLTA), (0,))
    tufos_de_grama(d, VOLTA, FUNDO, q, 120, rng, v, 0.0, CALCADA)
    florzinhas(d, VOLTA, q, 16, rng, v, 0.4, CALCADA)
    for _ in range(5):
        rachadura(d, rng.uniform(2, 14), rng.uniform(11, 16), q, rng, 1.6, mistura(ASFALTO, NANQUIM, 0.55))
    # remendo e bueiro
    d.rectangle([3.1 * q, 14.3 * q, 5.4 * q, 16.0 * q], fill=ASFALTO_ESCURO, outline=mistura(ASFALTO, NANQUIM, 0.6), width=int(0.05 * q))
    d.ellipse([10.6 * q, 11.7 * q, 11.7 * q, 12.8 * q], fill=NANQUIM)
    d.ellipse([10.7 * q, 11.8 * q, 11.6 * q, 12.7 * q], fill=cor("6C5F86"))
    for k in range(4):
        d.rectangle([(10.85 + k * 0.17) * q, 12.0 * q, (10.92 + k * 0.17) * q, 12.5 * q], fill=NANQUIM)
    # boca de lobo no meio-fio
    d.rectangle([7.4 * q, 9.78 * q, 8.6 * q, 10.3 * q], fill=NANQUIM)
    for k in range(6):
        d.rectangle([(7.5 + k * 0.18) * q, 10.04 * q, (7.58 + k * 0.18) * q, 10.24 * q], fill=MEIO)
    # poste em s = 0: a poça passa de uma ponta para a outra
    x, y = malha(N, N, VOLTA, FUNDO)
    guarda(solto.resize((PX, PX), Image.LANCZOS), np.maximum(poca(x, y, 0, POSTE), poca(x, y, VOLTA, POSTE)), "rua_faixa.png")


def esquina():
    rng = random.Random(72)
    x, y = malha(PX, PX, FUNDO, FUNDO)
    dist = ((x ** 4 + y ** 4) ** 0.25).astype(np.float32)
    # ao longo da curva dá uma volta inteira: as ondas emendam com as das duas ruas
    s = (np.arctan2(x, y) / (math.pi / 2) * VOLTA).astype(np.float32)
    arr = perfil(dist, s, rng)
    # faixa de pedestre nas duas entradas da curva
    asf = (dist > RUA + 0.5) & (dist < FIM_RUA - 0.5)
    for a in (x, y):
        arr[asf & (a < 4.6)] = ASFALTO  # sem o tracinho amarelo sobrando no meio da faixa
        arr[asf & (a > 0.8) & (a < 3.4)] = ASFALTO
        arr[asf & (a > 0.8) & (a < 3.4) & ((dist - RUA - 0.5) % 1.0 < 0.55)] = MEIO_CLARO
        arr[asf & (np.abs(a - 4.0) < 0.16)] = MEIO_CLARO
    img = Image.fromarray(arr)
    d = ImageDraw.Draw(img)
    q = PX / FUNDO
    for _ in range(26):
        tx, ty = rng.uniform(0.3, 4.3), rng.uniform(0.5, 4.3)
        moitinha(d, tx, ty, 0.17, q, rng, (GRAMA_ESCURA if rng.random() < 0.6 else GRAMA_CLARA,))
    rachadura(d, 12.5, 8.0, q, rng, 2.0, mistura(ASFALTO, NANQUIM, 0.55))
    rachadura(d, 7.0, 13.0, q, rng, 1.6, mistura(ASFALTO, NANQUIM, 0.55))
    px, py = malha(N, N, FUNDO, FUNDO)
    guarda(img, np.maximum(poca(px, py, 0, POSTE), poca(px, py, POSTE, 0)), "rua_esquina.png")


def quintal():
    """Chão entre os prédios (16 x 16 m, emenda nos quatro lados): cimento com mato nas juntas."""
    rng = random.Random(73)
    arr = np.empty((PX, PX, 3), np.uint8)
    arr[:] = QUINTAL
    arr[manchas(rng, PX, PX, 260, 18)] = mistura(QUINTAL, QUINTAL_ESCURO, 0.7)
    img = Image.fromarray(arr)
    d = ImageDraw.Draw(img)
    q = PX / VOLTA
    for k in range(4):
        for a in ([(k * 4 + 2) * q - 4, 0, (k * 4 + 2) * q + 4, PX], [0, (k * 4 + 2) * q - 4, PX, (k * 4 + 2) * q + 4]):
            d.rectangle(a, fill=cor("6E5E86"))
    for _ in range(7):
        rachadura(d, rng.uniform(2, 14), rng.uniform(2, 14), q, rng, 2.0, cor("6E5E86"))
    for _ in range(46):  # mato nascendo na junta
        k, p = rng.randrange(4) * 4 + 2, rng.uniform(0.3, 15.7)
        x, y = (k, p) if rng.random() < 0.5 else (p, k)
        moitinha(d, x, y, 0.22, q, rng, (GRAMA_ESCURA, GRAMA_ESCURA, GRAMA))
    guarda(img, np.zeros((N, N)), "rua_quintal.png")


def grama():
    """Gramado colado no mapa (16 x 16 m, emenda nos quatro lados)."""
    rng = random.Random(74)
    arr = np.empty((PX, PX, 3), np.uint8)
    arr[:] = GRAMA
    arr[manchas(rng, PX, PX, 230, 26)] = mistura(GRAMA, GRAMA_ESCURA, 0.45)
    img = Image.fromarray(arr)
    d = ImageDraw.Draw(img)
    q = PX / VOLTA
    v = ((-VOLTA, 0, VOLTA), (-VOLTA, 0, VOLTA))
    tufos_de_grama(d, VOLTA, VOLTA, q, 380, rng, v)
    florzinhas(d, VOLTA, q, 44, rng, v, 0, VOLTA)
    guarda(img, np.zeros((N, N)), "rua_grama.png")


def plantas():
    """Arbusto (1536, 256) 256 x 192 e capim (1792, 256) 256 x 192 no pedaço livre do atlas."""
    rng = random.Random(75)
    w, h, s = 512, 192, 4
    img = Image.new("RGBA", (w * s, h * s), GRAMA_ESCURA + (0,))
    d = ImageDraw.Draw(img)
    verdes = (cor("3F6E74"), cor("4F8F82"), cor("74B08E"))
    gomos = [(128 + rng.uniform(-84, 84), rng.uniform(78, 150), rng.uniform(28, 44)) for _ in range(15)]
    gomos = [(x, max(y, r + 12 + abs(x - 128) * 0.45), r) for x, y, r in gomos] + [(60, 160, 40), (128, 150, 50), (196, 160, 40)]
    for borda, dy, dr, c in ((7, 0, 0, NANQUIM), (0, 0, 0, verdes[0]), (0, -7, -6, verdes[1])):
        for x, y, r in gomos:
            r += borda + dr
            d.ellipse([(x - r) * s, (y + dy - r) * s, (x + r) * s, (y + dy + r) * s], fill=c + (255,))
    for x, y, r in gomos:
        for _ in range(4):
            a, e = rng.uniform(math.pi, math.tau), rng.uniform(0.2, 0.7)
            px, py = x + math.cos(a) * r * e, y - 6 + math.sin(a) * r * e
            d.ellipse([(px - 8) * s, (py - 4) * s, (px + 8) * s, (py + 4) * s], fill=verdes[2] + (255,))
    for _ in range(9):
        x, y, r = rng.choice(gomos)
        px, py = x + rng.uniform(-0.5, 0.5) * r, y + rng.uniform(-0.6, 0.1) * r
        d.ellipse([(px - 8) * s, (py - 8) * s, (px + 8) * s, (py + 8) * s], fill=NANQUIM + (255,))
        d.ellipse([(px - 5) * s, (py - 5) * s, (px + 5) * s, (py + 5) * s], fill=cor("F3A6C0") + (255,))
    folhas = []
    for k in range(17):
        x = 256 + 128 + (k - 8) * 7
        folhas.append((x, x + (k - 8) * rng.uniform(4, 8), rng.uniform(20, 90) + abs(k - 8) * 5, k))
    rng.shuffle(folhas)
    for x, tx, ty, k in folhas:
        for e, c in ((5, NANQUIM), (0, verdes[1 + k % 2])):
            d.polygon([((x - 7 - e) * s, 191 * s), ((x + 7 + e) * s, 191 * s), ((tx + e * 0.4) * s, (ty - e * 2) * s), ((tx - e * 0.4) * s, (ty - e * 2) * s)], fill=c + (255,))
    d.rectangle([0, 191 * s, w * s, h * s], fill=(0, 0, 0, 0))
    a = np.asarray(img).astype(np.float32).reshape(h, s, w, s, 4)
    alfa = a[..., 3:].mean(axis=(1, 3)) / 255.0
    rgb = (a[..., :3] * a[..., 3:] / 255.0).mean(axis=(1, 3)) / np.maximum(alfa, 1e-4)
    rgb = np.where(alfa > 1e-3, rgb, np.array(verdes[0], np.float32))  # sem franja escura no recorte
    fim = Image.fromarray((np.concatenate([rgb, alfa * 255], axis=2) + 0.5).clip(0, 255).astype(np.uint8), "RGBA")
    caminho = os.path.join(SAIDA, "predios.png")
    atlas = Image.open(caminho).convert("RGBA")
    atlas.paste(fim, (1536, 256))
    atlas.save(caminho)
    print("predios.png: arbusto e capim")


if __name__ == "__main__":
    faixa()
    esquina()
    quintal()
    grama()
    plantas()
