"""Gera os retratos das falas (dados/retratos/*.png), no estilo chibi pastel do jogo.

São rascunhos feitos com formas simples (círculo, elipse, polígono), em 256 x 256 com fundo
transparente. Para trocar por arte de verdade, basta substituir o PNG mantendo o nome:
  <imagem>.png           retrato normal  (ex.: fabiano.png)
  <imagem>_<expr>.png    expressão       (ex.: fabiano_feliz.png, usada em "Fabiano (feliz): ...")
O retrato olha para a ESQUERDA; do lado esquerdo da tela o jogo espelha sozinho.

Uso: python ferramentas/gerar_retratos.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

TAM = 256
K = 4  # desenha 4x maior e reduz (bordas suaves)
PASTA = Path(__file__).resolve().parent.parent / "dados" / "retratos"
CONTORNO = (58, 46, 51, 255)


def novo():
    img = Image.new("RGBA", (TAM * K, TAM * K), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def s(v):
    return [int(x * K) for x in v]


def elipse(d, caixa, cor, contorno=6):
    if contorno:
        c = [caixa[0] - contorno, caixa[1] - contorno, caixa[2] + contorno, caixa[3] + contorno]
        d.ellipse(s(c), fill=CONTORNO)
    d.ellipse(s(caixa), fill=cor)


def poligono(d, pts, cor, contorno=0):
    if contorno:
        d.polygon([(x * K, y * K) for x, y in pts], fill=CONTORNO, outline=CONTORNO, width=contorno * K * 2)
    d.polygon([(x * K, y * K) for x, y in pts], fill=cor)


def arco(d, caixa, ini, fim, cor, larg):
    d.arc(s(caixa), ini, fim, fill=cor, width=int(larg * K))


def linha(d, pts, cor, larg):
    d.line([(x * K, y * K) for x, y in pts], fill=cor, width=int(larg * K), joint="curve")


def salvar(img, nome):
    PASTA.mkdir(parents=True, exist_ok=True)
    pequeno = img.resize((TAM, TAM), Image.LANCZOS)
    pequeno.save(PASTA / f"{nome}.png")
    print("ok", nome)


# ------------------------------------------------------------------ gente
def olhos(d, cx, cy, expr, cor=(58, 46, 51, 255)):
    for dx in (-34, 30):
        x = cx + dx
        if expr == "feliz":
            arco(d, [x - 14, cy - 8, x + 14, cy + 16], 200, 340, cor, 6)
        elif expr == "bravo" or expr == "serio":
            d.ellipse(s([x - 10, cy - 8, x + 10, cy + 14]), fill=cor)
            inc = 8 if dx < 0 else -8
            linha(d, [(x - 16, cy - 22 - inc), (x + 16, cy - 22 + inc)], cor, 6)
        elif expr == "surpreso":
            d.ellipse(s([x - 13, cy - 14, x + 13, cy + 16]), fill=cor)
            d.ellipse(s([x - 3, cy - 8, x + 6, cy + 1]), fill=(255, 255, 255, 255))
        elif expr == "preocupado":
            d.ellipse(s([x - 10, cy - 9, x + 10, cy + 14]), fill=cor)
            d.ellipse(s([x - 2, cy - 5, x + 5, cy + 2]), fill=(255, 255, 255, 255))
            inc = -7 if dx < 0 else 7
            linha(d, [(x - 15, cy - 22 - inc), (x + 15, cy - 22 + inc)], cor, 5)
        else:
            d.ellipse(s([x - 10, cy - 10, x + 10, cy + 14]), fill=cor)
            d.ellipse(s([x - 2, cy - 6, x + 5, cy + 1]), fill=(255, 255, 255, 255))


def boca(d, cx, cy, expr):
    cor = (142, 58, 76, 255)
    if expr == "feliz":
        d.chord(s([cx - 22, cy - 14, cx + 22, cy + 18]), 0, 180, fill=cor)
        d.chord(s([cx - 10, cy + 2, cx + 10, cy + 16]), 0, 180, fill=(242, 143, 162, 255))
    elif expr == "bravo":
        arco(d, [cx - 18, cy, cx + 18, cy + 22], 200, 340, cor, 5)
    elif expr == "surpreso":
        d.ellipse(s([cx - 9, cy - 6, cx + 9, cy + 14]), fill=cor)
    elif expr in ("serio", "preocupado"):
        linha(d, [(cx - 14, cy + 6), (cx + 14, cy + 4)], cor, 5)
    else:
        arco(d, [cx - 18, cy - 14, cx + 18, cy + 10], 20, 160, cor, 5)


def pessoa(nome, pele, cabelo, camisa, expr="", oculos=False, barba=False, tipo_cabelo="curto",
           cordao=None, bone=None, fone=None):
    img, d = novo()
    cx, cy = 132, 112  # centro da cabeça (um pouco para a direita: olha para a esquerda)
    # ombros e camisa
    elipse(d, [44, 196, 220, 330], camisa)
    poligono(d, [(108, 196), (132, 226), (156, 196)], tuple(min(255, c + 30) for c in camisa[:3]) + (255,))
    if cordao:
        linha(d, [(104, 200), (112, 244)], cordao, 6)
        linha(d, [(160, 200), (150, 244)], cordao, 6)
        d.rounded_rectangle(s([114, 236, 150, 256]), radius=4 * K, fill=(244, 238, 249, 255))
    # pescoço
    d.rectangle(s([118, 168, 148, 204]), fill=pele)
    # cabelo de trás
    if tipo_cabelo == "longo":
        d.rounded_rectangle(s([cx - 96, cy - 60, cx + 96, cy + 150]), radius=60 * K, fill=CONTORNO)
        d.rounded_rectangle(s([cx - 90, cy - 54, cx + 90, cy + 144]), radius=56 * K, fill=cabelo)
    if tipo_cabelo == "coque":
        elipse(d, [cx - 30, cy - 112, cx + 30, cy - 56], cabelo)
    # orelhas e cabeça
    elipse(d, [cx - 92, cy - 4, cx - 64, cy + 34], pele)
    elipse(d, [cx + 64, cy - 4, cx + 92, cy + 34], pele)
    elipse(d, [cx - 80, cy - 80, cx + 80, cy + 76], pele)
    # cabelo da frente
    if bone:
        d.chord(s([cx - 86, cy - 96, cx + 86, cy + 40]), 180, 360, fill=CONTORNO)
        d.chord(s([cx - 80, cy - 90, cx + 80, cy + 34]), 180, 360, fill=bone)
        d.rounded_rectangle(s([cx - 112, cy - 34, cx + 10, cy - 18]), radius=8 * K, fill=CONTORNO)
        d.rounded_rectangle(s([cx - 108, cy - 31, cx + 6, cy - 21]), radius=6 * K, fill=bone)
    elif tipo_cabelo == "curto":
        d.chord(s([cx - 86, cy - 90, cx + 86, cy + 20]), 175, 365, fill=CONTORNO)
        d.chord(s([cx - 82, cy - 86, cx + 82, cy + 14]), 175, 365, fill=cabelo)
        poligono(d, [(cx - 70, cy - 34), (cx - 36, cy - 56), (cx - 10, cy - 30), (cx + 20, cy - 54), (cx + 74, cy - 30), (cx + 74, cy - 60), (cx - 70, cy - 60)], cabelo)
    elif tipo_cabelo == "longo":
        d.chord(s([cx - 88, cy - 88, cx + 88, cy + 40]), 170, 370, fill=CONTORNO)
        d.chord(s([cx - 84, cy - 84, cx + 84, cy + 34]), 170, 370, fill=cabelo)
        poligono(d, [(cx - 80, cy - 10), (cx - 50, cy - 44), (cx + 10, cy - 54), (cx + 80, cy - 6), (cx + 80, cy - 52), (cx - 80, cy - 52)], cabelo)
    else:  # coque / preso
        d.chord(s([cx - 86, cy - 86, cx + 86, cy + 40]), 170, 370, fill=CONTORNO)
        d.chord(s([cx - 82, cy - 82, cx + 82, cy + 34]), 170, 370, fill=cabelo)
        poligono(d, [(cx - 76, cy - 20), (cx - 20, cy - 50), (cx + 76, cy - 14), (cx + 76, cy - 50), (cx - 76, cy - 50)], cabelo)
    # rosto
    ey = cy + 14
    olhos(d, cx - 8, ey, expr)
    d.ellipse(s([cx - 70, ey + 22, cx - 44, ey + 36]), fill=(242, 163, 166, 200))
    d.ellipse(s([cx + 36, ey + 22, cx + 62, ey + 36]), fill=(242, 163, 166, 200))
    if barba:
        d.chord(s([cx - 52, cy + 30, cx + 40, cy + 86]), 0, 180, fill=tuple(min(255, c + 20) for c in cabelo[:3]) + (255,))
    boca(d, cx - 6, ey + 30 if barba else ey + 34, expr)
    if oculos:
        aro = (47, 58, 86, 255)
        for dx in (-34, 30):
            x = cx - 8 + dx
            d.ellipse(s([x - 22, ey - 18, x + 22, ey + 22]), outline=aro, width=5 * K)
        linha(d, [(cx - 20, ey - 2), (cx, ey - 2)], aro, 5)
    if fone:
        arco(d, [cx - 96, cy - 100, cx + 96, cy + 60], 190, 350, fone, 12)
        elipse(d, [cx - 104, cy - 6, cx - 70, cy + 40], fone, 4)
        elipse(d, [cx + 70, cy - 6, cx + 104, cy + 40], fone, 4)
        linha(d, [(cx - 88, cy + 34), (cx - 60, cy + 62)], fone, 6)
    if expr == "preocupado":
        d.ellipse(s([cx + 60, cy - 40, cx + 72, cy - 22]), fill=(166, 215, 255, 255))
    salvar(img, nome)


# ------------------------------------------------------------------ Bit, o gato
def gato(nome, expr=""):
    img, d = novo()
    preto = (59, 53, 64, 255)
    branco = (246, 241, 234, 255)
    cx, cy = 132, 126
    # corpo
    elipse(d, [56, 190, 210, 320], preto)
    elipse(d, [96, 200, 170, 320], branco, 0)
    # orelhas
    poligono(d, [(cx - 82, cy - 28), (cx - 74, cy - 116), (cx - 18, cy - 66)], preto, 3)
    poligono(d, [(cx + 82, cy - 28), (cx + 74, cy - 116), (cx + 18, cy - 66)], preto, 3)
    poligono(d, [(cx - 70, cy - 40), (cx - 66, cy - 96), (cx - 32, cy - 64)], (242, 163, 166, 255))
    poligono(d, [(cx + 70, cy - 40), (cx + 66, cy - 96), (cx + 32, cy - 64)], (242, 163, 166, 255))
    # cabeça
    elipse(d, [cx - 92, cy - 78, cx + 92, cy + 74], preto)
    # máscara branca do focinho (gato preto e branco)
    poligono(d, [(cx - 6, cy - 70), (cx - 30, cy - 10), (cx - 62, cy + 50), (cx + 52, cy + 50), (cx + 22, cy - 10)], branco)
    elipse(d, [cx - 66, cy + 6, cx + 56, cy + 72], branco, 0)
    # olhos amarelos
    ey = cy - 2
    for dx in (-40, 34):
        x = cx - 4 + dx
        if expr == "feliz":
            arco(d, [x - 18, ey - 8, x + 18, ey + 18], 200, 340, (247, 209, 84, 255), 8)
            continue
        d.ellipse(s([x - 22, ey - 22, x + 22, ey + 22]), fill=CONTORNO)
        d.ellipse(s([x - 19, ey - 19, x + 19, ey + 19]), fill=(247, 209, 84, 255))
        larg = 5 if expr == "bravo" else 8
        d.ellipse(s([x - larg, ey - 16, x + larg, ey + 16]), fill=CONTORNO)
        d.ellipse(s([x + 2, ey - 12, x + 10, ey - 4]), fill=(255, 255, 255, 255))
        if expr == "bravo":
            inc = 10 if dx < 0 else -10
            linha(d, [(x - 22, ey - 30 - inc), (x + 22, ey - 30 + inc)], CONTORNO, 7)
    # nariz e boca de gato
    poligono(d, [(cx - 16, cy + 26), (cx + 8, cy + 26), (cx - 4, cy + 38)], (242, 143, 162, 255))
    arco(d, [cx - 22, cy + 30, cx - 4, cy + 50], 0, 160, CONTORNO, 4)
    arco(d, [cx - 4, cy + 30, cx + 14, cy + 50], 20, 180, CONTORNO, 4)
    if expr == "feliz":
        d.chord(s([cx - 16, cy + 42, cx + 8, cy + 62]), 0, 180, fill=(142, 58, 76, 255))
    # bigodes
    for k in range(3):
        linha(d, [(cx - 44, cy + 32 + k * 9), (cx - 106, cy + 22 + k * 14)], (216, 210, 204, 255), 3)
        linha(d, [(cx + 34, cy + 32 + k * 9), (cx + 96, cy + 22 + k * 14)], (216, 210, 204, 255), 3)
    # coleira lilás com crachá
    d.rounded_rectangle(s([cx - 70, cy + 70, cx + 70, cy + 86]), radius=8 * K, fill=(180, 142, 208, 255))
    d.rounded_rectangle(s([cx - 16, cy + 82, cx + 16, cy + 120]), radius=4 * K, fill=CONTORNO)
    d.rounded_rectangle(s([cx - 13, cy + 85, cx + 13, cy + 117]), radius=3 * K, fill=(244, 238, 249, 255))
    d.rectangle(s([cx - 8, cy + 92, cx + 8, cy + 96]), fill=(82, 127, 189, 255))
    salvar(img, nome)


if __name__ == "__main__":
    C = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    fab = dict(pele=C("#F1C6A6"), cabelo=C("#5A3E36"), camisa=C("#8FB8F0"), oculos=True, barba=True, cordao=C("#527FBD"))
    for e in ["", "feliz", "serio", "preocupado", "surpreso"]:
        pessoa("fabiano" + (f"_{e}" if e else ""), expr=e, **fab)
    rec = dict(pele=C("#D9A27F"), cabelo=C("#2E2430"), camisa=C("#F4B6C9"), tipo_cabelo="coque", cordao=C("#B48ED0"))
    for e in ["", "feliz", "surpreso", "preocupado"]:
        pessoa("recepcionista" + (f"_{e}" if e else ""), expr=e, **rec)
    tec = dict(pele=C("#F3D1B5"), cabelo=C("#C98F4E"), camisa=C("#B9E3C6"), cordao=C("#B48ED0"))
    for e in ["", "feliz", "preocupado"]:
        pessoa("tecnico" + (f"_{e}" if e else ""), expr=e, **tec)
    voc = dict(pele=C("#8C5B3E"), cabelo=C("#241C1C"), camisa=C("#F7D154"), bone=C("#F7D154"))
    for e in ["", "feliz", "surpreso", "preocupado"]:
        pessoa("voce" + (f"_{e}" if e else ""), expr=e, **voc)
    for e in ["", "feliz", "bravo"]:
        gato("bit" + (f"_{e}" if e else ""), e)
    gab = dict(pele=C("#EBC0A0"), cabelo=C("#8A4B3A"), camisa=C("#C9A2D8"), tipo_cabelo="longo", cordao=C("#B48ED0"))
    for e in ["", "feliz", "preocupado", "surpreso"]:
        pessoa("gabi" + (f"_{e}" if e else ""), expr=e, **gab)
    ren = dict(pele=C("#C98E6A"), cabelo=C("#1F1A22"), camisa=C("#5F6B7D"), cordao=C("#B48ED0"), fone=C("#5D427C"))
    for e in ["", "feliz", "serio", "preocupado"]:
        pessoa("renatinho" + (f"_{e}" if e else ""), expr=e, **ren)
    col = dict(pele=C("#F3D1B5"), cabelo=C("#3A2E33"), camisa=C("#F6C29A"), oculos=True, tipo_cabelo="coque", cordao=C("#B48ED0"))
    for e in ["", "feliz", "surpreso", "preocupado"]:
        pessoa("colega" + (f"_{e}" if e else ""), expr=e, **col)
