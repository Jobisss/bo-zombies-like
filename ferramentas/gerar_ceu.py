"""Desenha as camadas do céu e do fundo da cidade (scripts/ceu_cidade.gd), estilo HQ/Cartum.
Uso: python3 ferramentas/gerar_ceu.py   (precisa de Pillow e numpy)
Sai em dados/ceu/: ceu.png, astros.png, nuvens_altas.png, nuvens_baixas.png, serra.png,
cidade_longe.png, cidade_meio.png e predios.png (atlas dos prédios 3D de perto).
Tudo é pintado no dobro do tamanho e reduzido; as faixas emendam nas pontas."""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "dados", "ceu")
SS = 2
NANQUIM = (42, 27, 46)
AMARELO = (255, 217, 122)


def cor(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mistura(a, b, t):
    return tuple(int(round(x + (y - x) * t)) for x, y in zip(a, b))


class Faixa:
    """Imagem que dá a volta: o que passa de uma ponta aparece na outra."""

    def __init__(self, w, h, fundo=(0, 0, 0)):
        self.w, self.h = w * SS, h * SS
        self.img = Image.new("RGBA", (self.w, self.h), fundo + (0,))
        self.d = ImageDraw.Draw(self.img)

    def _voltas(self, x0, x1):
        return [o for o in (-self.w, 0, self.w) if x1 + o >= 0 and x0 + o <= self.w]

    def poli(self, pts, c):
        for o in self._voltas(min(p[0] for p in pts), max(p[0] for p in pts)):
            self.d.polygon([(x + o, y) for x, y in pts], fill=c + (255,))

    def ret(self, x0, y0, x1, y1, c):
        if x1 <= x0 or y1 <= y0:
            return
        for o in self._voltas(x0, x1):
            self.d.rectangle([x0 + o, y0, x1 + o - 1, y1 - 1], fill=c + (255,))

    def elipse(self, x0, y0, x1, y1, c):
        for o in self._voltas(x0, x1):
            self.d.ellipse([x0 + o, y0, x1 + o, y1], fill=c + (255,))

    def linha(self, pts, c, g):
        for o in self._voltas(min(p[0] for p in pts) - g, max(p[0] for p in pts) + g):
            self.d.line([(x + o, y) for x, y in pts], fill=c + (255,), width=int(g), joint="curve")

    def salvar(self, nome):
        salvar(self.img, nome)


def salvar(img, nome):
    """Reduz com alfa pré-multiplicado e espalha a cor por baixo do transparente (sem franja escura)."""
    a = np.asarray(img).astype(np.float32) / 255.0
    h, w = a.shape[0] // SS, a.shape[1] // SS
    a[..., :3] *= a[..., 3:]
    r = a.reshape(h, SS, w, SS, 4).mean(axis=(1, 3))
    alfa = r[..., 3:]
    rgb = np.where(alfa > 1e-4, r[..., :3] / np.maximum(alfa, 1e-4), 0)
    feito = alfa[..., 0] > 1e-4
    for _ in range(12):
        soma, n = np.zeros_like(rgb), np.zeros(feito.shape, np.float32)
        for eixo, passo in ((0, 1), (0, -1), (1, 1), (1, -1)):
            f = np.roll(feito, passo, eixo)
            soma += np.roll(rgb, passo, eixo) * f[..., None]
            n += f
        novo = (~feito) & (n > 0)
        rgb[novo] = (soma[novo] / n[novo][:, None])
        feito |= novo
    if feito.any() and not feito.all():
        rgb[~feito] = rgb[feito].mean(axis=0)
    fim = (np.concatenate([rgb, alfa], axis=2) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(fim, "RGBA").save(os.path.join(SAIDA, nome))
    print(nome, w, h)


# ------------------------------------------------------------------ céu (meia esfera, 360 × 90 graus)
def ondas(rng, x, periodos):
    """Curva que emenda: soma de senos com número inteiro de voltas."""
    return sum(a * np.sin(2 * math.pi * n * x + rng.uniform(0, 6.28)) for n, a in periodos)


def ceu():
    """Entardecer em pinceladas: cada tom entra por cima do outro com a beirada ondulada.
    O sol fica em u = 0,5; o lado dele é mais quente e o lado oposto já é quase noite."""
    w, h = 2048, 512
    rng = random.Random(4)
    x = (np.arange(w) + 0.5) / w
    y = 1.0 - (np.arange(h) + 0.5) / h  # 0 = horizonte, 1 = zênite
    tons = [("FFC98A", 0.0), ("FFB08C", 0.05), ("FA9AA0", 0.10), ("EE8DB2", 0.155), ("D585C4", 0.215),
            ("B47FCF", 0.285), ("9478CD", 0.37), ("7A70C4", 0.47), ("6666B6", 0.59), ("565AA6", 0.73), ("4A4E96", 0.88)]
    img = np.zeros((h, w, 3), np.float32)
    img[:] = cor(tons[0][0])
    perto = 0.5 + 0.5 * np.cos((x - 0.5) * 2 * math.pi)  # 1 no sol, 0 do lado oposto
    for k, (c, alt) in enumerate(tons[1:]):
        amp = 0.006 + alt * 0.035
        beira = alt * (0.62 + 0.62 * perto) + ondas(rng, x, [(2, amp), (5, amp * 0.6), (11, amp * 0.35), (23, amp * 0.16)])
        mole = 0.012 + alt * 0.05
        t = np.clip((y[:, None] - beira[None, :]) / mole + 0.5, 0, 1)[..., None]
        img = img * (1 - t) + np.array(cor(c), np.float32) * t
        # fio claro de pincel logo acima da beirada
        fio = np.exp(-((y[:, None] - beira[None, :] - mole * 0.9) / 0.004) ** 2)[..., None]
        falha = (0.5 + 0.5 * ondas(rng, x, [(7, 0.5), (17, 0.5)])).clip(0, 1)[None, :, None]
        img += fio * falha * 13
    # clarão do sol
    dx = (x - 0.5)[None, :] * 360.0
    dy = (y[:, None] * 90.0 - 18.0)
    r = np.sqrt(dx ** 2 + dy ** 2)
    for raio, forca in ((58, 0.13), (38, 0.16), (23, 0.22)):
        t = (np.clip((raio - r) / (raio * 0.30), 0, 1) * forca)[..., None]
        img = img * (1 - t) + np.array((255, 226, 160), np.float32) * t
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB").save(os.path.join(SAIDA, "ceu.png"))
    print("ceu.png", w, h)


# ------------------------------------------------------------------ sol, lua e estrela (atlas 1024 × 512)
def astros():
    f = Faixa(1024, 512, (255, 220, 150))
    s = SS
    # sol: disco com contorno, brilho e raios de HQ
    cx, cy = 256 * s, 256 * s
    for i in range(16):
        a = math.tau * i / 16
        r1, r2 = 168 * s, (236 if i % 2 == 0 else 204) * s
        g = 0.075 if i % 2 == 0 else 0.05
        pts = [(cx + math.cos(a - g) * r1, cy + math.sin(a - g) * r1), (cx + math.cos(a) * r2, cy + math.sin(a) * r2),
               (cx + math.cos(a + g) * r1, cy + math.sin(a + g) * r1)]
        f.poli(pts, cor("FFE9A8"))
    for raio, c in ((146, "B4506A"), (139, "FFB45E"), (126, "FFCB6E"), (108, "FFE08A")):
        f.elipse(cx - raio * s, cy - raio * s, cx + raio * s, cy + raio * s, cor(c))
    f.elipse(cx - 78 * s, cy - 92 * s, cx + 10 * s, cy - 30 * s, cor("FFF3C4"))
    f.elipse(cx - 72 * s, cy - 78 * s, cx + 34 * s, cy - 4 * s, cor("FFE08A"))
    # lua crescente
    cx = 640 * s
    cy = 128 * s
    lua = Image.new("L", f.img.size, 0)
    d = ImageDraw.Draw(lua)

    def crescente(r, dx, r2, c):
        d.rectangle([0, 0, f.w, f.h], fill=0)
        d.ellipse([cx - r * s, cy - r * s, cx + r * s, cy + r * s], fill=255)
        d.ellipse([cx + (dx - r2) * s, cy - (r2 + 14) * s, cx + (dx + r2) * s, cy + (r2 - 14) * s], fill=0)
        f.img.paste(c + (255,), (0, 0), lua)
    crescente(104, 52, 80, cor("4A3B78"))
    crescente(97, 52, 87, cor("F6E6FF"))
    f.d = ImageDraw.Draw(f.img)
    for (x, y, r) in ((-66, 26, 11), (-44, 60, 8), (-74, -14, 6)):
        f.elipse(cx + (x - r) * s, cy + (y - r) * s, cx + (x + r) * s, cy + (y + r) * s, cor("D9C2EE"))
    # estrela de quatro pontas
    cx, cy = 896 * s, 128 * s
    pts = []
    for i in range(8):
        a = math.tau * i / 8
        r = (112 if i % 2 == 0 else 26) * s
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    f.poli(pts, (255, 244, 214))
    f.salvar("astros.png")


# ------------------------------------------------------------------ nuvens
def nuvem(f, cx, base, larg, alt, rng, tons, contorno, traco):
    """Nuvem gorducha de HQ: bolas com contorno só por fora, sombra embaixo e luz em cima."""
    n = max(4, int(larg / (alt * 0.42)))
    bolas = []
    for i in range(n):
        t = (i + 0.5) / n
        perfil = math.sin(math.pi * t) ** 0.7
        r = alt * (0.20 + 0.27 * perfil) * rng.uniform(0.85, 1.15)
        bolas.append((cx + (t - 0.5) * larg, base - r * 0.55 - perfil * alt * rng.uniform(0.20, 0.45), r))
    for i in range(n // 2):  # segunda fileira, enche o meio
        t = rng.uniform(0.25, 0.75)
        r = alt * rng.uniform(0.22, 0.30)
        bolas.append((cx + (t - 0.5) * larg, base - r * 0.7, r))
    x0 = int(min(b[0] - b[2] for b in bolas) - traco * 3)
    x1 = int(max(b[0] + b[2] for b in bolas) + traco * 3)
    y0 = int(min(b[1] - b[2] for b in bolas) - traco * 3)
    y1 = int(base + traco * 3)
    w, h = x1 - x0, y1 - y0

    def mascara(cresce, dx=0.0, dy=0.0, escala=1.0):
        m = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(m)
        for (x, y, r) in bolas:
            q = r * escala + cresce
            d.ellipse([x - x0 + dx - q, y - y0 + dy - q, x - x0 + dx + q, y - y0 + dy + q], fill=255)
        m0, m1 = bolas[0], bolas[n - 1]
        g = min(m0[2], m1[2]) * 0.9 * escala  # recheio entre as bolas da ponta: barriga lisa
        d.rounded_rectangle([m0[0] - x0 + dx - cresce, base - y0 - 2 * g + dy - cresce, m1[0] - x0 + dx + cresce, base - y0 + dy + cresce],
                            radius=g, fill=255)
        d.rectangle([0, base - y0 + cresce, w, h], fill=0)  # barriga reta
        return m
    corpo = mascara(0)
    pinta = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pinta.paste(contorno + (255,), (0, 0), mascara(traco))
    pinta.paste(tons[0] + (255,), (0, 0), corpo)
    vazio = Image.new("L", (w, h), 0)
    for k, c in enumerate(tons[1:]):
        sobe = alt * (0.10 + 0.11 * k)
        m = mascara(0, -sobe * 0.35, -sobe, 1.0 - 0.10 * k)
        pinta.paste(c + (255,), (0, 0), Image.composite(m, vazio, corpo))
    for o in f._voltas(x0, x1):
        _colar(f.img, pinta, x0 + o, y0)


def _colar(img, p, x, y):
    cx0, cy0 = max(0, -x), max(0, -y)
    cx1, cy1 = min(p.width, img.width - x), min(p.height, img.height - y)
    if cx1 > cx0 and cy1 > cy0:
        img.alpha_composite(p.crop((cx0, cy0, cx1, cy1)), (x + cx0, y + cy0))


def nuvens_baixas():
    f = Faixa(2048, 384, cor("F6A9BE"))
    rng = random.Random(21)
    s = SS
    # fileira do fundo: menor, mais baixa e lavada na cor do horizonte
    for i in range(9):
        nuvem(f, (i + rng.uniform(0.1, 0.9)) / 9 * f.w, rng.uniform(262, 330) * s, rng.uniform(110, 230) * s, rng.uniform(26, 44) * s, rng,
              [cor("E592B4"), cor("F3A9B9"), cor("FCC2B8")], cor("C076A8"), 1.6 * s)
    # fileira da frente: poucas e grandes
    xs = [0.07, 0.27, 0.43, 0.66, 0.86]
    for i, x in enumerate(xs):
        g = [1.0, 0.62, 1.2, 0.8, 1.08][i]
        nuvem(f, x * f.w, [214, 128, 236, 150, 222][i] * s, 300 * g * s, 112 * g * s, rng,
              [cor("B57FC4"), cor("E294BE"), cor("F9B4BC"), cor("FFD9C0")], cor("5B3F7E"), 2.6 * s)
    f.salvar("nuvens_baixas.png")


def nuvens_altas():
    """Riscos finos e compridos, como pincel seco."""
    f = Faixa(2048, 384, cor("D9A6DC"))
    rng = random.Random(8)
    s = SS
    for g in range(15):
        cx, cy = rng.uniform(0, f.w), rng.uniform(40, 350) * s
        c = mistura(cor("F2A9C8"), cor("A894E0"), 1.0 - cy / f.h)
        for i in range(rng.randint(3, 6)):
            l = rng.uniform(60, 250) * s
            e = rng.uniform(3, 8.5) * s
            x = cx + rng.uniform(-150, 150) * s
            y = cy + (i - 2) * 11 * s + rng.uniform(-3, 3) * s
            n = 24
            fase, onda = rng.uniform(0, 6), rng.uniform(3, 9) * s
            cima, baixo = [], []
            for k in range(n + 1):
                t = k / n
                px = x + (t - 0.5) * l
                py = y + math.sin(t * 3.2 + fase) * onda
                gr = e * math.sin(math.pi * t) ** 0.6 * (0.65 + 0.35 * math.sin(t * 17 + fase))
                cima.append((px, py - gr * 0.5))
                baixo.append((px, py + gr * 0.5))
            f.poli(cima + baixo[::-1], mistura(c, (255, 225, 230), rng.uniform(0, 0.35)))
    f.salvar("nuvens_altas.png")


# ------------------------------------------------------------------ serra
def serra():
    f = Faixa(2048, 256, cor("8B74BE"))
    s = SS
    rng = random.Random(77)
    x = np.linspace(0, 1, 512, endpoint=False)

    def crista(base, alt, per, picos):
        y = np.zeros(512)
        for (n, a) in per:
            fase = rng.uniform(0, 1)
            y += a * (1 - np.abs(((x * n + fase) % 1) * 2 - 1) ** 0.8)
        for (px, pl, pa) in picos:  # morros de destaque
            dist = np.abs(((x - px + 0.5) % 1) - 0.5)
            y = np.maximum(y, pa * np.clip(1 - (dist / pl) ** 1.25, 0, 1) + 0.12 * y)
        return (base - y * alt) * s

    def desenha(y, corpo, luz, traco, g):
        pts = [(x[i] * f.w, y[i]) for i in range(512)] + [(f.w, y[0])]
        f.poli(pts + [(f.w, f.h), (0, f.h)], corpo)
        # encostas viradas para o sol: talhos claros descendo da crista
        for i in range(0, 512, 7):
            if rng.random() < 0.25:
                continue
            sobe = y[(i + 7) % 512] - y[i]
            if sobe < -0.5 * s:
                px, py = x[i] * f.w, y[i]
                desce = rng.uniform(12, 58) * s
                lg = 7 / 512 * f.w
                f.poli([(px, py + 2 * s), (px + lg, py + sobe + 2 * s), (px + lg * 0.7, py + sobe + desce * 0.55), (px - lg * 0.2, py + desce)], luz)
        f.linha(pts, traco, g * s)
    desenha(crista(176, 100, [(5, 0.35), (9, 0.22), (17, 0.10)], [(0.16, 0.10, 0.95), (0.62, 0.13, 1.15), (0.86, 0.06, 0.75)]),
            cor("B283C6"), cor("CE92C4"), cor("8E68B4"), 2.0)
    desenha(crista(204, 74, [(4, 0.35), (7, 0.30), (13, 0.16), (29, 0.06)], [(0.36, 0.09, 1.0), (0.74, 0.05, 0.8)]),
            cor("8F72BC"), cor("A97CC0"), cor("664E98"), 2.2)
    f.salvar("serra.png")


# ------------------------------------------------------------------ cidade em faixa
def escreve(img, x, y, w, h, texto, letra):
    if x < 0 or x + w > img.width:
        return
    tam = int(h * 0.9)
    while tam > 6:
        fonte = ImageFont.load_default(tam)
        b = fonte.getbbox(texto, stroke_width=max(1, tam // 18))
        if b[2] - b[0] < w * 0.9 and b[3] - b[1] < h * 0.78:
            break
        tam -= 1
    ImageDraw.Draw(img).text((x + (w - b[2] - b[0]) / 2, y + (h - b[3] - b[1]) / 2), texto, font=fonte, fill=letra + (255,),
                             stroke_width=max(1, tam // 18), stroke_fill=letra + (255,))


def predio(f, x, w, topo, chao, c, rng, g, detalhe, acesas):
    """Um prédio de frente: contorno, lado na sombra, janelas em fileiras e coisas no telhado."""
    s = SS
    claro, escuro = mistura(c, (255, 190, 180), 0.22), mistura(c, NANQUIM, 0.26)
    traco = NANQUIM if detalhe else mistura(c, NANQUIM, 0.45)
    # telhado primeiro (fica atrás)
    tipo = rng.random()
    if tipo < 0.34:  # antena
        ax = x + w * rng.uniform(0.25, 0.75)
        ah = rng.uniform(16, 34) * s * (1.2 if detalhe else 0.8)
        f.ret(ax - g * 0.6, topo - ah, ax + g * 0.6, topo, traco)
        for k in (0.35, 0.6, 0.82):
            f.ret(ax - (1 - k) * 11 * s, topo - ah * k, ax + (1 - k) * 11 * s, topo - ah * k + g * 0.8, traco)
        f.elipse(ax - g * 1.4, topo - ah - g * 1.4, ax + g * 1.4, topo - ah + g * 1.4, cor("FF5D6C"))
    elif tipo < 0.62:  # caixa-d'água
        cw, ch = w * 0.34, 13 * s
        cx = x + w * rng.uniform(0.1, 0.5)
        f.ret(cx - g, topo - ch - g, cx + cw + g, topo, traco)
        f.ret(cx, topo - ch, cx + cw, topo, claro)
        f.ret(cx + cw * 0.65, topo - ch, cx + cw, topo, escuro)
    elif tipo < 0.8:  # recuo no topo
        rx, rh = w * 0.18, rng.uniform(12, 24) * s
        f.ret(x + rx - g, topo - rh - g, x + w - rx + g, topo, traco)
        f.ret(x + rx, topo - rh, x + w - rx, topo, c)
        f.ret(x + w - rx - w * 0.16, topo - rh, x + w - rx, topo, escuro)
    f.ret(x - g, topo - g, x + w + g, chao, traco)
    f.ret(x, topo, x + w, chao, c)
    lado = w * rng.uniform(0.16, 0.26)
    f.ret(x + w - lado, topo, x + w, chao, escuro)
    f.ret(x, topo, x + w, topo + 4 * s, claro)  # platibanda
    f.ret(x, topo + 4 * s, x + w, topo + 4 * s + max(1, g * 0.6), traco)
    # janelas
    apagada = mistura(c, NANQUIM, 0.42)
    jw, jh = (8 * s, 9 * s) if detalhe else (4 * s, 5 * s)
    px, py = (15 * s, 18 * s) if detalhe else (8.5 * s, 10 * s)
    util = w - lado - 6 * s
    n = max(1, int(util // px))
    x0 = x + 3 * s + (util - n * px) / 2 + (px - jw) / 2
    faixa = rng.random() < 0.28
    y = topo + 11 * s
    while y + jh < chao:
        if faixa:
            f.ret(x + 5 * s, y, x + w - lado - 4 * s, y + jh * 0.72, apagada)
        for i in range(n):
            jx = x0 + i * px
            if rng.random() < acesas:
                f.ret(jx, y, jx + jw, y + jh * (0.72 if faixa else 1), AMARELO if rng.random() < 0.8 else cor("FFB27A"))
                if detalhe and rng.random() < 0.4:  # cortina
                    f.ret(jx, y, jx + jw, y + jh * 0.32, cor("E8A05C"))
            elif not faixa:
                f.ret(jx, y, jx + jw, y + jh, apagada)
                if detalhe:
                    f.ret(jx, y, jx + jw * 0.35, y + jh * 0.45, mistura(apagada, claro, 0.35))
        y += py


def cidade(nome, alt, semente, linhas, detalhe):
    f = Faixa(2048, alt, cor(linhas[-1]["cor"][0]))
    s = SS
    rng = random.Random(semente)
    for ln in linhas:
        x = 0.0
        while x < f.w - ln["larg"][0] * s * 0.5:
            w = rng.uniform(*ln["larg"]) * s
            if rng.random() < ln.get("vao", 0.0):
                x += w * 0.7
                continue
            t = x / f.w
            morro = 0.5 + 0.5 * math.sin(t * math.tau * ln["ondas"] + ln["fase"])
            h = (ln["alt"][0] + (ln["alt"][1] - ln["alt"][0]) * (0.35 * rng.random() + 0.65 * morro * rng.uniform(0.7, 1.0))) * s
            topo = f.h - h - 26 * s
            predio(f, x, w, topo, f.h, mistura(cor(ln["cor"][0]), cor(ln["cor"][1]), rng.random()), rng, ln["traco"] * s, detalhe and ln.get("detalhe", True), ln["acesas"])
            x += w + rng.uniform(*ln["entre"]) * s
    f.d.rectangle([0, f.h - 10 * s, f.w, f.h], fill=mistura(cor(linhas[-1]["cor"][0]), NANQUIM, 0.35) + (255,))
    f.salvar(nome)


# ------------------------------------------------------------------ atlas dos prédios 3D de perto (2048 × 1024)
def fachada(img, x, y, w, h, c, rng, estilo):
    """Uma parede inteira com contorno grosso. Cada célula vira o lado de um prédio."""
    d = ImageDraw.Draw(img)
    s = SS

    def r(x0, y0, x1, y1, cc):
        d.rectangle([(x + x0) * s, (y + y0) * s, (x + x1) * s - 1, (y + y1) * s - 1], fill=cc + (255,))
    claro, escuro = mistura(c, (255, 235, 215), 0.35), mistura(c, NANQUIM, 0.25)
    vidro = mistura(cor("4B4480"), c, 0.15)
    r(0, 0, w, h, NANQUIM)
    r(6, 6, w - 6, h - 2, c)
    r(6, 6, w - 6, 24, claro)
    r(6, 24, w - 6, 29, NANQUIM)
    r(6, 29, w - 6, 37, escuro)
    if estilo == "tijolo":
        for k in range(46):
            bx, by = rng.uniform(14, w - 44), rng.uniform(44, h - 20)
            r(bx, by, bx + 24, by + 3, escuro)
            r(bx + 8, by + 8, bx + 30, by + 11, escuro)
    if estilo == "varanda":
        for vy in range(62, h - 60, 74):
            for vx in (22, w // 2 + 8):
                vw = w // 2 - 30
                r(vx, vy, vx + vw, vy + 40, NANQUIM)
                r(vx + 4, vy + 4, vx + vw - 4, vy + 40, AMARELO if rng.random() < 0.45 else vidro)
                r(vx + vw // 2 - 2, vy, vx + vw // 2 + 2, vy + 40, NANQUIM)
                r(vx - 6, vy + 36, vx + vw + 6, vy + 58, NANQUIM)
                r(vx - 2, vy + 40, vx + vw + 2, vy + 54, claro)
                for g in range(int(vx) + 6, int(vx + vw) - 2, 14):
                    r(g, vy + 40, g + 3, vy + 54, escuro)
        return
    jw, jh, px, py = (34, 40, 58, 72) if estilo != "vidro" else (w - 44, 34, w, 54)
    n = max(1, (w - 24) // px)
    x0 = (w - n * px) / 2 + (px - jw) / 2
    jy = 54
    while jy + jh + 14 < h:
        for i in range(n):
            jx = x0 + i * px
            acesa = rng.random() < 0.42
            r(jx - 4, jy - 4, jx + jw + 4, jy + jh + 4, NANQUIM)
            if estilo == "vidro":
                r(jx, jy, jx + jw, jy + jh, vidro)
                q = (w - 44) / 5
                for k in range(5):
                    if rng.random() < 0.4:
                        r(jx + k * q, jy, jx + (k + 1) * q, jy + jh, AMARELO)
                    r(jx + k * q - 2, jy, jx + k * q + 2, jy + jh, NANQUIM)
                r(jx, jy, jx + jw, jy + 6, mistura(vidro, claro, 0.5))
            else:
                r(jx, jy, jx + jw, jy + jh, AMARELO if acesa else vidro)
                if acesa and rng.random() < 0.5:
                    r(jx, jy, jx + jw, jy + 13, cor("F2A65A"))
                elif not acesa:
                    d.polygon([((x + jx) * s, (y + jy + 26) * s), ((x + jx) * s, (y + jy + 12) * s), ((x + jx + 14) * s, (y + jy) * s), ((x + jx + 26) * s, (y + jy) * s)],
                              fill=mistura(vidro, claro, 0.4) + (255,))
                r(jx + jw / 2 - 2, jy, jx + jw / 2 + 2, jy + jh, NANQUIM)
                r(jx - 7, jy + jh + 2, jx + jw + 7, jy + jh + 9, NANQUIM)
                r(jx - 4, jy + jh + 3, jx + jw + 4, jy + jh + 6, claro)
                if rng.random() < 0.14:  # ar-condicionado
                    r(jx + 2, jy + jh - 4, jx + 28, jy + jh + 14, NANQUIM)
                    r(jx + 5, jy + jh - 1, jx + 25, jy + jh + 11, cor("E3DCD0"))
        jy += py


def predios():
    img = Image.new("RGBA", (2048 * SS, 1024 * SS), (90, 70, 120, 0))
    rng = random.Random(33)
    # 6 torres de 256 × 512 em cima
    torres = [("C98FB8", "janela"), ("9C86CC", "vidro"), ("E7A79C", "varanda"), ("8FA6D6", "janela"), ("D9B48E", "tijolo"), ("B58AC9", "varanda")]
    for i, (c, e) in enumerate(torres):
        fachada(img, i * 256, 0, 256, 512, cor(c), rng, e)
    # 6 baixos de 256 × 256 embaixo
    baixos = [("E3A3A8", "janela"), ("A694D2", "tijolo"), ("EBC19A", "janela"), ("8DB3C9", "vidro"), ("CF93BE", "tijolo"), ("B7A3D8", "janela")]
    for i, (c, e) in enumerate(baixos):
        fachada(img, i * 256, 512, 256, 256, cor(c), rng, e)
    s = SS
    d = ImageDraw.Draw(img)
    # telhado (1536, 0) 256: laje com beirada
    d.rectangle([1536 * s, 0, 1792 * s - 1, 256 * s - 1], fill=NANQUIM + (255,))
    d.rectangle([1544 * s, 8 * s, 1784 * s, 248 * s], fill=cor("7E6AA8") + (255,))
    # cor lisa para postes, caixas-d'água (1792, 0) 64 cada: branco e nanquim
    d.rectangle([1792 * s, 0, 1856 * s - 1, 64 * s - 1], fill=(255, 255, 255, 255))
    d.rectangle([1856 * s, 0, 1920 * s - 1, 64 * s - 1], fill=NANQUIM + (255,))
    # caixa-d'água (1792, 64) 128: faixas com contorno
    d.rectangle([1792 * s, 64 * s, 1920 * s - 1, 192 * s - 1], fill=NANQUIM + (255,))
    d.rectangle([1798 * s, 70 * s, 1914 * s, 186 * s], fill=cor("8FC7E0") + (255,))
    d.rectangle([1798 * s, 70 * s, 1914 * s, 88 * s], fill=cor("C9EAF2") + (255,))
    for y in (112, 140, 166):
        d.rectangle([1798 * s, y * s, 1914 * s, (y + 5) * s], fill=cor("5E93B8") + (255,))
    # letreiros (0, 768), (512, 768) e (1024, 768): 512 × 160
    for i, (t, c, l) in enumerate((("BITONET", "3E2C66", "7FE9E0"), ("BR CONNECT", "F2A65A", "2A1B2E"), ("PADARIA DO GATO", "E8505B", "FFE9A8"))):
        x0 = i * 512
        d.rectangle([x0 * s, 768 * s, (x0 + 512) * s - 1, 928 * s - 1], fill=NANQUIM + (255,))
        d.rectangle([(x0 + 10) * s, 778 * s, (x0 + 502) * s, 918 * s], fill=cor(c) + (255,))
        d.rectangle([(x0 + 18) * s, 786 * s, (x0 + 494) * s, 792 * s], fill=mistura(cor(c), (255, 255, 255), 0.4) + (255,))
        escreve(img, (x0 + 10) * s, 782 * s, 492 * s, 136 * s, t, cor(l))
    # coqueiro (1536, 256) 512 × 768, recortado
    f = Faixa(1, 1)
    f.img, f.d, f.w, f.h = img, d, img.width, img.height
    coqueiro(f, 1792 * s, 1020 * s, 455 * s, rng)
    salvar(img, "predios.png")


def coqueiro(f, bx, chao, alt, rng):
    s = SS
    n = 26
    meio = [(bx + math.sin(t / n * 1.5) * 42 * s - 20 * s, chao - alt * t / n) for t in range(n + 1)]
    for borda, c in ((5, NANQUIM), (0, cor("8A6488"))):
        esq = [(x - (15 - 6 * i / n + borda) * s, y) for i, (x, y) in enumerate(meio)]
        dir_ = [(x + (15 - 6 * i / n + borda) * s, y) for i, (x, y) in enumerate(meio)]
        f.poli(esq + dir_[::-1], c)
    for i in range(1, n, 2):
        x, y = meio[i]
        l = (14 - 6 * i / n) * s
        f.linha([(x - l, y), (x, y + 5 * s), (x + l, y)], cor("5E4468"), 3 * s)
    tx, ty = meio[-1]
    folhas = [(-172, 0.75), (-150, 0.95), (-122, 0.9), (-94, 0.8), (-64, 0.95), (-34, 0.95), (-6, 0.8), (20, 0.62), (160, 0.62)]
    for camada, base in ((0, "3F6E74"), (1, "4F8F82")):
        for (ang, tam) in folhas[camada::2]:
            a = math.radians(ang + rng.uniform(-5, 5))
            compr = 215 * tam * s
            nervo = []
            for k in range(15):
                t = k / 14
                nervo.append((tx + math.cos(a) * compr * t, ty + math.sin(a) * compr * t + 130 * s * t * t))
            cima, baixo = [], []
            for k, (x, y) in enumerate(nervo):
                t = k / 14
                larg = 30 * s * math.sin(math.pi * min(1.0, t * 0.92 + 0.08)) ** 0.7
                corte = 0.45 if k % 2 else 1.0  # recorte das palhas
                cima.append((x, y - larg * 0.35 * corte))
                baixo.append((x - math.cos(a) * larg * 0.3, y + larg * 1.25 * corte))
            forma = cima + baixo[::-1]
            f.linha(forma + [forma[0]], NANQUIM, 9 * s)
            f.poli(forma, cor(base))
            f.linha(nervo, mistura(cor(base), (255, 230, 170), 0.45), 4 * s)
    for (dx, dy) in ((-16, 10), (12, 14), (-2, 24)):
        f.elipse(tx + (dx - 15) * s, ty + (dy - 15) * s, tx + (dx + 15) * s, ty + (dy + 15) * s, NANQUIM)
        f.elipse(tx + (dx - 10) * s, ty + (dy - 10) * s, tx + (dx + 10) * s, ty + (dy + 10) * s, cor("C98A5A"))


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    ceu()
    astros()
    nuvens_altas()
    nuvens_baixas()
    serra()
    cidade("cidade_longe.png", 256, 5, [
        {"larg": (22, 46), "alt": (50, 170), "ondas": 3, "fase": 0.4, "cor": ("A67FC6", "B788C6"), "traco": 1.0, "acesas": 0.10, "entre": (-6, 4), "vao": 0.10},
        {"larg": (26, 54), "alt": (30, 112), "ondas": 4, "fase": 2.1, "cor": ("8468B4", "9573BC"), "traco": 1.2, "acesas": 0.20, "entre": (-4, 6), "vao": 0.12},
    ], False)
    cidade("cidade_meio.png", 384, 12, [
        {"larg": (64, 118), "alt": (110, 285), "ondas": 2, "fase": 5.0, "cor": ("6D56A0", "7C5CA6"), "traco": 1.8, "acesas": 0.30, "entre": (6, 60), "vao": 0.30},
        {"larg": (80, 150), "alt": (60, 165), "ondas": 3, "fase": 1.2, "cor": ("574686", "654C90"), "traco": 2.2, "acesas": 0.38, "entre": (-4, 34), "vao": 0.14},
    ], True)
    predios()
