"""Gera as texturas de parede (dados/texturas) e os grafites (dados/grafites).

Rodar da pasta do projeto:  python ferramentas/gerar_texturas.py  (só grafites)
                            python ferramentas/gerar_texturas.py --texturas  (também as texturas de exemplo)
Precisa do Pillow (pip install pillow). Tudo é pequeno (256 px / 512 px) para rodar leve.
Você também pode jogar seus próprios .png nessas pastas: eles aparecem no painel.
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA_TEX = os.path.join(RAIZ, "dados", "texturas")
PASTA_GRA = os.path.join(RAIZ, "dados", "grafites")
T = 256


def fonte(tam):
    for nome in ["DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                 "C:/Windows/Fonts/arialbd.ttf", "Arial Bold.ttf"]:
        try:
            return ImageFont.truetype(nome, tam)
        except OSError:
            pass
    return ImageFont.load_default()


def ruido(img, forca, semente):
    rnd = random.Random(semente)
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            d = rnd.randint(-forca, forca)
            r, g, b = px[x, y][:3]
            px[x, y] = (max(0, min(255, r + d)), max(0, min(255, g + d)), max(0, min(255, b + d)))
    return img


def tijolo():
    img = Image.new("RGB", (T, T), (226, 214, 200))  # argamassa
    d = ImageDraw.Draw(img)
    rnd = random.Random(1)
    alt, larg = 32, 64
    for linha in range(T // alt):
        desloc = (larg // 2) * (linha % 2)
        for col in range(-1, T // larg + 1):
            x0 = col * larg + desloc
            base = (214, 140, 120)
            v = rnd.randint(-14, 14)
            cor = (base[0] + v, base[1] + v, base[2] + v)
            # desenha também a cópia do outro lado para emendar sem costura
            for dx in (0, T, -T):
                d.rectangle([x0 + 3 + dx, linha * alt + 3, x0 + larg - 3 + dx, linha * alt + alt - 3], fill=cor)
    return ruido(img, 8, 2)


def azulejo():
    img = Image.new("RGB", (T, T), (200, 210, 206))
    d = ImageDraw.Draw(img)
    lado = 64
    for i in range(T // lado):
        for j in range(T // lado):
            cor = (232, 246, 240) if (i + j) % 2 == 0 else (214, 238, 230)
            d.rectangle([i * lado + 2, j * lado + 2, i * lado + lado - 2, j * lado + lado - 2], fill=cor)
    return ruido(img, 4, 3)


def concreto():
    img = Image.new("RGB", (T, T), (196, 196, 192))
    ruido(img, 18, 4)
    img = img.filter(ImageFilter.GaussianBlur(1.2))
    d = ImageDraw.Draw(img)
    rnd = random.Random(5)
    for _ in range(40):  # furinhos
        x, y = rnd.randrange(T), rnd.randrange(T)
        d.ellipse([x, y, x + 2, y + 2], fill=(160, 160, 156))
    return img


def madeira():
    img = Image.new("RGB", (T, T))
    px = img.load()
    rnd = random.Random(6)
    tabua = 32
    tons = [rnd.randint(-12, 12) for _ in range(T // tabua)]
    for y in range(T):
        for x in range(T):
            t = x // tabua
            veio = math.sin((y / T) * math.pi * 2 * 3 + t * 1.7 + math.sin(x * 0.3) * 0.4) * 10
            base = 196 + tons[t] + veio
            if x % tabua < 2:
                base -= 40
            px[x, y] = (int(base), int(base * 0.78), int(base * 0.58))
    return img


def listras():
    img = Image.new("RGB", (T, T), (250, 232, 236))
    d = ImageDraw.Draw(img)
    for i in range(0, T, 32):
        d.rectangle([i, 0, i + 12, T], fill=(236, 206, 216))
        d.rectangle([i + 20, 0, i + 22, T], fill=(255, 246, 248))
    return ruido(img, 3, 7)


# ------------------------------------------------------------------ grafites (512, com transparência)
G = 512


def texto_spray(texto, cor, contorno, semente):
    img = Image.new("RGBA", (G, G), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    tam = 160
    while True:  # diminui a letra até caber com folga
        f = fonte(tam)
        caixa = d.textbbox((0, 0), texto, font=f, stroke_width=14)
        if caixa[2] - caixa[0] <= G - 50 or tam <= 20:
            break
        tam -= 6
    w, h = caixa[2] - caixa[0], caixa[3] - caixa[1]
    x, y = (G - w) // 2 - caixa[0], (G - h) // 2 - caixa[1] - 20
    # sombra/contorno grosso + escorridos
    rnd = random.Random(semente)
    for _ in range(9):
        dx = rnd.randint(x + 10, x + w - 10)
        comp = rnd.randint(30, 110)
        d.rounded_rectangle([dx, y + h - 40, dx + 10, y + h + comp], radius=5, fill=cor)
    d.text((x, y), texto, font=f, fill=cor, stroke_width=14, stroke_fill=contorno)
    d.text((x - 6, y - 6), texto, font=f, fill=tuple(min(255, c + 40) for c in cor[:3]) + (255,))
    # leve borrado de spray nas bordas
    borrado = img.filter(ImageFilter.GaussianBlur(2))
    return Image.alpha_composite(borrado, img)


def respingo(cor, semente):
    img = Image.new("RGBA", (G, G), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rnd = random.Random(semente)
    c = G // 2
    d.ellipse([c - 120, c - 110, c + 120, c + 110], fill=cor)
    for _ in range(14):
        a = rnd.uniform(0, math.tau)
        dist = rnd.uniform(110, 210)
        r = rnd.uniform(10, 34)
        px, py = c + math.cos(a) * dist, c + math.sin(a) * dist
        d.ellipse([px - r, py - r, px + r, py + r], fill=cor)
        d.line([c, c, px, py], fill=cor, width=int(r))
    for _ in range(5):
        dx = rnd.randint(c - 100, c + 100)
        d.rounded_rectangle([dx, c, dx + 14, c + rnd.randint(150, 230)], radius=7, fill=cor)
    return img.filter(ImageFilter.GaussianBlur(1.5))


def gato():
    img = Image.new("RGBA", (G, G), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    preto = (40, 40, 52, 255)
    rosa = (255, 170, 200, 255)
    c = G // 2
    d.polygon([(c - 150, c - 40), (c - 130, c - 200), (c - 40, c - 110)], fill=preto)
    d.polygon([(c + 150, c - 40), (c + 130, c - 200), (c + 40, c - 110)], fill=preto)
    d.ellipse([c - 170, c - 130, c + 170, c + 170], fill=preto)
    d.ellipse([c - 95, c - 30, c - 35, c + 40], fill=(250, 250, 250, 255))
    d.ellipse([c + 35, c - 30, c + 95, c + 40], fill=(250, 250, 250, 255))
    d.ellipse([c - 75, c - 10, c - 50, c + 25], fill=preto)
    d.ellipse([c + 55, c - 10, c + 80, c + 25], fill=preto)
    d.polygon([(c - 16, c + 60), (c + 16, c + 60), (c, c + 80)], fill=rosa)
    for lado in (-1, 1):
        for k in (-1, 0, 1):
            d.line([c + lado * 60, c + 85 + k * 14, c + lado * 210, c + 70 + k * 34], fill=(250, 250, 250, 255), width=6)
    return img


def seta_saida():
    img = Image.new("RGBA", (G, G), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    amarelo = (255, 214, 90, 255)
    contorno = (60, 50, 40, 255)
    pts = [(60, 300), (300, 300), (300, 380), (460, 250), (300, 120), (300, 200), (60, 200)]
    d.polygon(pts, fill=amarelo, outline=contorno, width=10)
    f = fonte(70)
    d.text((70, 400), "SAÍDA", font=f, fill=amarelo, stroke_width=8, stroke_fill=contorno)
    return img


# ------------------------------------------------------------------ texturas das peças (cinza neutro: a cor vem da peça)
PASTA_PECAS = os.path.join(RAIZ, "dados", "texturas_pecas")


def laminado():
    """Laminado com veio bem leve na horizontal (móveis)."""
    img = Image.new("RGB", (T, T))
    px = img.load()
    rnd = random.Random(21)
    faixas = [rnd.uniform(-1, 1) for _ in range(T)]
    for y in range(T):
        for x in range(T):
            veio = math.sin(x / T * math.tau * 2 + faixas[y] * 0.8 + math.sin(y * 0.15) * 0.6) * 5
            v = 226 + faixas[y] * 6 + veio
            px[x, y] = (int(v), int(v), int(v))
    return img.filter(ImageFilter.GaussianBlur(0.6))


def pedra():
    """Tampo de pedra clara com pintinhas."""
    img = Image.new("RGB", (T, T), (236, 236, 236))
    ruido(img, 6, 22)
    d = ImageDraw.Draw(img)
    rnd = random.Random(23)
    for _ in range(900):
        x, y = rnd.randrange(T), rnd.randrange(T)
        t = rnd.choice([150, 175, 200, 250])
        r = rnd.choice([0, 0, 1])
        for dx in (0, T, -T):
            for dy in (0, T, -T):
                d.ellipse([x + dx, y + dy, x + dx + r, y + dy + r], fill=(t, t, t))
    return img.filter(ImageFilter.GaussianBlur(0.4))


def escovado():
    """Metal escovado (puxadores)."""
    img = Image.new("RGB", (T, T))
    px = img.load()
    rnd = random.Random(24)
    linhas = [rnd.randint(-14, 14) for _ in range(T)]
    for y in range(T):
        for x in range(T):
            v = 215 + linhas[y]
            px[x, y] = (v, v, v)
    return img


def couro():
    """Couro gasto: manchas suaves + granulado fino (repete sem emenda)."""
    img = Image.new("RGB", (T, T))
    px = img.load()
    rnd = random.Random(25)
    ondas = [(rnd.randint(1, 4), rnd.randint(1, 4), rnd.uniform(0, math.tau), rnd.uniform(3, 7)) for _ in range(7)]
    for y in range(T):
        for x in range(T):
            v = 222
            for fx, fy, fase, amp in ondas:
                v += math.sin((x * fx + y * fy) / T * math.tau + fase) * amp
            v += rnd.randint(-10, 10)
            px[x, y] = (int(v), int(v), int(v))
    return img.filter(ImageFilter.GaussianBlur(0.5))


def tela():
    """Tecido de cortina rolô (tela solar): trama fina em grade."""
    img = Image.new("RGB", (T, T))
    px = img.load()
    rnd = random.Random(26)
    for y in range(T):
        for x in range(T):
            v = 222 + (8 if (x // 2 + y // 2) % 2 == 0 else -8) + rnd.randint(-4, 4)
            if x % 4 == 0 or y % 4 == 0:
                v -= 10
            px[x, y] = (v, v, v)
    return img


def perfurado():
    """Chapa com furos redondos de 8 cm a cada 10 cm (a imagem cobre 80 cm: 8 × 8 furos).
    Os furos são transparentes de verdade (dá para ver através)."""
    S = T * 4  # desenha grande e reduz: borda do furo lisa
    img = Image.new("RGBA", (S, S), (226, 226, 226, 255))
    ruido_rgb = Image.new("RGB", (T, T), (226, 226, 226))
    ruido(ruido_rgb, 5, 27)
    img.paste(ruido_rgb.resize((S, S)).convert("RGBA"))
    d = ImageDraw.Draw(img)
    passo = S / 8
    r = passo * (8 / 10) / 2
    for i in range(8):
        for j in range(8):
            cx, cy = (i + 0.5) * passo, (j + 0.5) * passo
            # sombrinha na borda do furo dá profundidade
            d.ellipse([cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6], fill=(150, 150, 150, 255))
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(20, 20, 20, 0))
    return img.resize((T, T), Image.LANCZOS)


def _borrar_sem_emenda(img, raio):
    """Blur que dá a volta nas bordas: a textura continua sem emenda quando repete."""
    w, h = img.size
    grande = Image.new(img.mode, (w * 3, h * 3))
    for i in range(3):
        for j in range(3):
            grande.paste(img, (i * w, j * h))
    grande = grande.filter(ImageFilter.GaussianBlur(raio))
    return grande.crop((w, h, 2 * w, 2 * h))


def gesso():
    """Gesso / massa corrida branca: quase branco quente, manchas suaves de desempenadeira e grão fino."""
    t = 512
    rnd = random.Random(41)
    # manchas grandes e suaves (claro/escuro bem de leve)
    manchas = Image.new("L", (t, t), 128)
    px = manchas.load()
    for y in range(t):
        for x in range(t):
            px[x, y] = 128 + rnd.randint(-60, 60)
    manchas = _borrar_sem_emenda(manchas, 26)
    # marcas de desempenadeira: arcos curtos, desenhados com volta nas bordas
    marcas = Image.new("L", (t, t), 128)
    d = ImageDraw.Draw(marcas)
    for _ in range(140):
        cx, cy = rnd.randrange(t), rnd.randrange(t)
        r = rnd.randint(30, 90)
        ini = rnd.randint(0, 360)
        tom = 128 + rnd.choice([-1, 1]) * rnd.randint(8, 18)
        for ox in (-t, 0, t):
            for oy in (-t, 0, t):
                d.arc((cx - r + ox, cy - r * 0.6 + oy, cx + r + ox, cy + r * 0.6 + oy), ini, ini + rnd.randint(30, 80),
                      fill=tom, width=rnd.randint(6, 14))
    marcas = _borrar_sem_emenda(marcas, 4)
    img = Image.new("RGB", (t, t))
    out = img.load()
    m1, m2 = manchas.load(), marcas.load()
    for y in range(t):
        for x in range(t):
            v = (m1[x, y] - 128) * 0.3 + (m2[x, y] - 128) * 0.42 + rnd.uniform(-2.5, 2.5)
            out[x, y] = (max(0, min(255, int(242 + v))), max(0, min(255, int(239 + v))), max(0, min(255, int(233 + v * 1.05))))
    return img


def marmorato():
    """Marmorato / cimento queimado cinza do banheiro: nuvens claras e escuras, veios finos e marcas de espátula."""
    t = 512
    rnd = random.Random(57)
    import numpy as np

    def nuvem(raio, forca, semente):
        # ruído suavizado por FFT (dá a volta nas bordas) e esticado para 0..255, sem degraus de 8 bits
        r2 = np.random.default_rng(semente)
        f = np.fft.fft2(r2.standard_normal((t, t)))
        k = np.fft.fftfreq(t)
        kx, ky = np.meshgrid(k * 1.6, k)  # manchas mais largas que altas, como a espátula deixa
        f *= np.exp(-(kx ** 2 + ky ** 2) * (2 * math.pi * raio) ** 2 / 2)
        v = np.real(np.fft.ifft2(f))
        v = (v - v.mean()) / (v.std() + 1e-9)
        return Image.fromarray(np.clip(128 + v * forca / 2.5, 0, 255).astype(np.uint8))
    grande = nuvem(40, 127, 58)
    media = nuvem(12, 110, 59)
    # veios finos: linhas tortas, desenhadas com volta nas bordas
    veios = Image.new("L", (t, t), 128)
    d = ImageDraw.Draw(veios)
    for _ in range(10):
        x, y = rnd.randrange(t), rnd.randrange(t)
        ang = rnd.uniform(0, 6.283)
        tom = 128 + rnd.choice([-1, 1]) * rnd.randint(18, 34)
        pts = []
        for _i in range(rnd.randint(8, 18)):
            pts.append((x, y))
            ang += rnd.uniform(-0.6, 0.6)
            passo = rnd.randint(8, 18)
            x += math.cos(ang) * passo
            y += math.sin(ang) * passo
        for ox in (-t, 0, t):
            for oy in (-t, 0, t):
                d.line([(a + ox, b + oy) for a, b in pts], fill=tom, width=rnd.randint(1, 3))
    veios = _borrar_sem_emenda(veios, 2)
    # marcas de espátula: manchas alongadas
    marcas = Image.new("L", (t, t), 128)
    d = ImageDraw.Draw(marcas)
    for _ in range(90):
        cx, cy = rnd.randrange(t), rnd.randrange(t)
        w, h = rnd.randint(40, 110), rnd.randint(10, 26)
        tom = 128 + rnd.choice([-1, 1]) * rnd.randint(10, 22)
        for ox in (-t, 0, t):
            for oy in (-t, 0, t):
                d.ellipse((cx - w + ox, cy - h + oy, cx + w + ox, cy + h + oy), fill=tom)
    marcas = _borrar_sem_emenda(marcas, 6)
    img = Image.new("RGB", (t, t))
    out = img.load()
    g, m, v, k = grande.load(), media.load(), veios.load(), marcas.load()
    for y in range(t):
        for x in range(t):
            val = (g[x, y] - 128) * 0.2 + (m[x, y] - 128) * 0.12 + (v[x, y] - 128) * 0.35 \
                + (k[x, y] - 128) * 0.3 + rnd.uniform(-3, 3)
            out[x, y] = (max(0, min(255, int(150 + val))), max(0, min(255, int(151 + val))), max(0, min(255, int(150 + val * 1.02))))
    return img


def metal(base=168, escuro=False):
    """Chapas de metal escovado (1 × 1 m cada; a imagem cobre 2 m): riscos horizontais finos,
    emendas escuras entre as chapas e rebites nos cantos. Sem emenda ao repetir."""
    t = 512
    rnd = random.Random(52)
    # riscos do escovado: ruído só na horizontal (cada linha tem seu tom, com variação suave)
    risco = Image.new("L", (t, t), 128)
    px = risco.load()
    for y in range(t):
        base = rnd.randint(-14, 14)
        for x in range(t):
            px[x, y] = 128 + base + rnd.randint(-6, 6)
    # borrar só na horizontal: média móvel com volta
    rp = risco.load()
    linhas = []
    for y in range(t):
        lin = [rp[x, y] for x in range(t)]
        acc = sum(lin[-12:]) + sum(lin[:13])
        nova = []
        for x in range(t):
            nova.append(acc / 25.0)
            acc += lin[(x + 13) % t] - lin[(x - 12) % t]
        linhas.append(nova)
    manchas = Image.new("L", (t, t), 128)
    mp = manchas.load()
    for y in range(t):
        for x in range(t):
            mp[x, y] = 128 + rnd.randint(-50, 50)
    manchas = _borrar_sem_emenda(manchas, 30)
    mp = manchas.load()
    img = Image.new("RGB", (t, t))
    out = img.load()
    for y in range(t):
        for x in range(t):
            v = (linhas[y][x] - 128) * 0.9 + (mp[x, y] - 128) * 0.35
            if escuro:
                v *= 0.45  # no preto os riscos aparecem menos
            c = base + v
            azul = 7 if not escuro else 3
            out[x, y] = (max(0, min(255, int(c))), max(0, min(255, int(c + azul / 2))), max(0, min(255, int(c + azul))))
    d = ImageDraw.Draw(img)
    meio = t // 2
    if escuro:
        cor_emenda, cor_filete = (12, 12, 14), (74, 76, 80)
        rebite = [(22, 23, 25), (92, 95, 100), (46, 48, 52)]
    else:
        cor_emenda, cor_filete = (96, 99, 104), (200, 204, 210)
        rebite = [(120, 124, 130), (214, 218, 224), (150, 154, 160)]
    for pos in (0, meio):
        # emenda: risco escuro com um filete claro do lado (chanfro)
        d.line((pos, 0, pos, t), fill=cor_emenda, width=3)
        d.line((pos + 2, 0, pos + 2, t), fill=cor_filete, width=1)
        d.line((0, pos, t, pos), fill=cor_emenda, width=3)
        d.line((0, pos + 2, t, pos + 2), fill=cor_filete, width=1)
    for cx in (0, meio):
        for cy in (0, meio):
            for ox, oy in ((14, 14), (meio - 14, 14), (14, meio - 14), (meio - 14, meio - 14)):
                x, y = cx + ox, cy + oy
                d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=rebite[0])
                d.ellipse((x - 4, y - 4, x + 2, y + 2), fill=rebite[1])
                d.ellipse((x - 2, y - 2, x + 4, y + 4), fill=rebite[2])
    return img


def main():
    os.makedirs(PASTA_PECAS, exist_ok=True)
    for nome, f in {"laminado": laminado, "pedra": pedra, "escovado": escovado, "couro": couro,
                    "tela": tela, "perfurado": perfurado}.items():
        f().save(os.path.join(PASTA_PECAS, nome + ".png"), optimize=True)
    os.makedirs(PASTA_TEX, exist_ok=True)
    os.makedirs(PASTA_GRA, exist_ok=True)
    texturas = {"tijolo": tijolo, "azulejo": azulejo, "concreto": concreto, "madeira": madeira, "listras": listras}
    if "--texturas" not in sys.argv:
        texturas = {}  # as texturas de exemplo saíram (2026-12-02); use --texturas para gerar de novo
    for nome, f in texturas.items():
        f().save(os.path.join(PASTA_TEX, nome + ".png"), optimize=True)
    gesso().save(os.path.join(PASTA_TEX, "04_gesso_branco.png"), optimize=True)
    metal().save(os.path.join(PASTA_TEX, "05_metal_escovado.png"), optimize=True)
    metal(42, escuro=True).save(os.path.join(PASTA_TEX, "06_metal_preto.png"), optimize=True)
    marmorato().save(os.path.join(PASTA_TEX, "07_marmorato_cinza.png"), optimize=True)
    grafites = {
        "estase": lambda: texto_spray("ESTASE", (150, 220, 140, 255), (40, 70, 40, 255), 11),
        "bitonet": lambda: texto_spray("BITONET", (130, 190, 255, 255), (30, 50, 90, 255), 12),
        "respingo_rosa": lambda: respingo((255, 140, 190, 235), 13),
        "respingo_verde": lambda: respingo((140, 220, 150, 235), 14),
        "gato": gato,
        "seta_saida": seta_saida,
    }
    for nome, f in grafites.items():
        f().save(os.path.join(PASTA_GRA, nome + ".png"), optimize=True)
    print("ok:", len(texturas), "texturas e", len(grafites), "grafites")


if __name__ == "__main__":
    sys.exit(main())
