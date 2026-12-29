"""Gato 3D do jogo, feito para combinar com os retratos (dados/retratos/gato*.png).

Sai em dados/npcs: gato.glb (uma malha com esqueleto), gato.png (pelo) e gato_rosto.png (olhos e
bocas: 8 olhares em cima, 8 bocas embaixo; o material escolhe o quadro). As poses são feitas em
código (scripts/modelo_gato.gd).

O corpo é uma soma suave de formas redondas, o pelo é pintado ponto a ponto em cima da malha.
Frente = +Z, esquerda do gato = +X, metros.

Uso: pip install numpy scipy pillow scikit-image xatlas fast-simplification
     python3 ferramentas/gerar_gato.py
"""
import json
import struct
from pathlib import Path

import fast_simplification
import numpy as np
import xatlas
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt, map_coordinates
from skimage.measure import marching_cubes

DESTINO = Path(__file__).resolve().parent.parent / "dados" / "npcs"
TRIS = 5200
LADO = 512
PASSO = 0.004
rng = np.random.default_rng(7)

# nome, pai, lugar
RABO = [(0, .300, -.225), (0, .318, -.295), (0, .355, -.355), (0, .410, -.392), (0, .470, -.410), (0, .530, -.415), (0, .592, -.412)]
OSSOS = [("raiz", None, (0, 0, 0)), ("quadril", "raiz", (0, .270, -.130)), ("coluna", "quadril", (0, .285, -.030)),
         ("peito", "coluna", (0, .285, .080)), ("pescoco", "peito", (0, .325, .140)), ("cabeca", "pescoco", (0, .385, .180))]
for _s, _x in (("e", 1), ("d", -1)):
    OSSOS += [("orelha_" + _s, "cabeca", (.078 * _x, .505, .195)),
              ("braco_" + _s, "peito", (.056 * _x, .235, .115)), ("antebraco_" + _s, "braco_" + _s, (.058 * _x, .135, .105)),
              ("mao_" + _s, "antebraco_" + _s, (.058 * _x, .035, .115)),
              ("coxa_" + _s, "quadril", (.062 * _x, .245, -.140)), ("canela_" + _s, "coxa_" + _s, (.072 * _x, .150, -.105)),
              ("pe_" + _s, "canela_" + _s, (.072 * _x, .035, -.165))]
for _k in range(6):
    OSSOS.append(("rabo%d" % (_k + 1), "quadril" if _k == 0 else "rabo%d" % _k, RABO[_k]))
NOMES = [o[0] for o in OSSOS]


# ------------------------------------------------------------------ formas
def elip(p, c, r):
    r = np.array(r)
    q = p - np.array(c)
    k0 = np.linalg.norm(q / r, axis=-1)
    k1 = np.linalg.norm(q / (r * r), axis=-1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)


def cap(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float)
    ab = b - a
    h = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - h[..., None] * ab, axis=-1) - (ra + (rb - ra) * h)


def une(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def tira(a, b, k):
    return -une(-a, b, k)


def orelha_local(p, x):
    """Lugar na orelha: u para o lado, v da base (0) à ponta (1), w para a frente (metros)."""
    base = np.array([.074 * x, .494, .196])
    ponta = np.array([.112 * x, .618, .186])
    v = ponta - base
    alt = np.linalg.norm(v)
    v /= alt
    f = np.array([.30 * x, -.10, 1.0])
    f -= v * (f @ v)
    f /= np.linalg.norm(f)
    u = np.cross(v, f)
    q = p - base
    return q @ u, (q @ v) / alt, q @ f


def orelha(p, x):
    u, v, w = orelha_local(p, x)
    alt = .130
    meia = .050 * np.clip(1 - v, 0, 1.0) ** .72 + .005 - .06 * np.clip(-v, 0, 1)
    # triângulo gordo, curvado para trás nas bordas
    w2 = w + (u / .056) ** 2 * .014
    d = np.maximum(np.abs(u) - meia, np.abs(w2) - (.017 - .008 * np.clip(v, 0, 1)))
    d = np.maximum(d, (v - 1.0) * alt)
    d = np.maximum(d, (-.14 - v) * alt) * .8
    dentro = np.maximum(np.abs(u) - meia * .70, -(w2 - .001))
    dentro = np.maximum(dentro, (v - .86) * alt)
    dentro = np.maximum(dentro, (.04 - v) * alt) * .8
    return tira(d - .004, dentro, .012)


def partes(p):
    """osso -> distância até a parte do corpo que ele leva."""
    d = {}
    d["quadril"] = elip(p, (0, .262, -.145), (.094, .092, .104))
    d["coluna"] = elip(p, (0, .262, -.020), (.088, .088, .125))
    d["peito"] = une(elip(p, (0, .265, .085), (.088, .092, .090)), elip(p, (0, .300, .138), (.066, .078, .062)), .04)
    d["pescoco"] = cap(p, (0, .305, .120), (0, .385, .180), .076, .078)
    cab = elip(p, (0, .438, .200), (.132, .110, .112))
    for x in (1, -1):
        cab = une(cab, elip(p, (.074 * x, .398, .212), (.064, .053, .072)), .035)
        cab = une(cab, elip(p, (.024 * x, .374, .300), (.034, .028, .030)), .022)
    cab = une(cab, elip(p, (0, .392, .296), (.024, .024, .034)), .025)
    cab = une(cab, elip(p, (0, .348, .285), (.030, .020, .028)), .022)
    d["cabeca"] = cab
    for s, x in (("e", 1), ("d", -1)):
        d["orelha_" + s] = orelha(p, x)
        d["braco_" + s] = cap(p, (.052 * x, .240, .110), (.058 * x, .135, .105), .050, .034)
        d["antebraco_" + s] = cap(p, (.058 * x, .135, .105), (.058 * x, .050, .112), .034, .028)
        mao = elip(p, (.058 * x, .026, .126), (.036, .027, .046))
        for k in (-1, 0, 1):
            mao = une(mao, elip(p, ((.058 + .019 * k) * x, .020, .158 - .004 * abs(k)), (.013, .018, .016)), .008)
        d["mao_" + s] = mao
        d["coxa_" + s] = elip(p, (.066 * x, .205, -.128), (.050, .085, .078))
        d["canela_" + s] = cap(p, (.072 * x, .140, -.112), (.072 * x, .050, -.163), .044, .027)
        pe = elip(p, (.072 * x, .026, -.140), (.035, .027, .056))
        for k in (-1, 0, 1):
            pe = une(pe, elip(p, ((.072 + .019 * k) * x, .020, -.098 - .004 * abs(k)), (.013, .018, .016)), .008)
        d["pe_" + s] = pe
    raios = [.032, .031, .031, .032, .033, .031, .022]
    for k in range(6):
        d["rabo%d" % (k + 1)] = cap(p, RABO[k], RABO[k + 1], raios[k], raios[k + 1])
    return d


def corpo(p):
    d = partes(p)
    t = une(une(d["quadril"], d["coluna"], .05), d["peito"], .05)
    t = une(t, d["pescoco"], .045)
    for s in "ed":
        frente = une(une(d["braco_" + s], d["antebraco_" + s], .02), d["mao_" + s], .018)
        tras = une(une(d["coxa_" + s], d["canela_" + s], .025), d["pe_" + s], .018)
        t = une(une(t, frente, .028), tras, .028)
    rabo = d["rabo1"]
    for k in range(2, 7):
        rabo = une(rabo, d["rabo%d" % k], .012)
    t = une(t, rabo, .03)
    cab = d["cabeca"]
    for s in "ed":
        cab = une(cab, d["orelha_" + s], .016)
    return une(t, cab, .030)


def normais(p, e=.0015):
    g = np.stack([corpo(p + np.eye(3)[i] * e) - corpo(p - np.eye(3)[i] * e) for i in range(3)], -1)
    return g / np.maximum(np.linalg.norm(g, axis=-1, keepdims=True), 1e-9)


# ------------------------------------------------------------------ malha
def malhar():
    ini, fim = np.array([-.20, -.02, -.47]), np.array([.20, .66, .37])
    eixos = [np.arange(ini[i], fim[i], PASSO) for i in range(3)]
    campo = np.empty([len(e) for e in eixos], np.float32)
    yz = np.stack(np.meshgrid(eixos[1], eixos[2], indexing="ij"), -1)
    for i, x in enumerate(eixos[0]):
        campo[i] = corpo(np.concatenate([np.full(yz.shape[:2] + (1,), x), yz], -1))
    v, f, _, _ = marching_cubes(campo, 0.0, spacing=(PASSO,) * 3)
    v = v + ini
    v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=TRIS, agg=4)
    v = v.astype(float)
    for _ in range(2):
        v -= normais(v) * np.clip(corpo(v), -.004, .004)[:, None]
    n = normais(v)
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if (face * n[f].mean(1)).sum() < 0:
        f = f[:, ::-1]
    return v, f, n


def pesos(v, f):
    d = partes(v)
    nomes = [n for n in NOMES if n != "raiz"]
    D = np.stack([d[n] for n in nomes], 1)
    W = np.exp(-(np.maximum(D - D.min(1, keepdims=True), 0) / .016) ** 2)
    # espalha para os vizinhos: a dobra fica redonda
    viz = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    viz = np.concatenate([viz, viz[:, ::-1]])
    W /= W.sum(1, keepdims=True)
    grau = np.bincount(viz[:, 0], minlength=len(v))[:, None]
    for _ in range(5):
        S = np.zeros_like(W)
        np.add.at(S, viz[:, 0], W[viz[:, 1]])
        W = .5 * W + .5 * S / np.maximum(grau, 1)
    ordem = np.argsort(-W, 1)[:, :4]
    P = np.take_along_axis(W, ordem, 1)
    P[P < .02] = 0
    P /= P.sum(1, keepdims=True)
    return ordem + 1, P  # +1: a raiz é o osso 0


# ------------------------------------------------------------------ pelo
_grade = rng.random((48, 48, 48))


def ruido(p, freq):
    q = (np.moveaxis(p * freq, -1, 0) + 13.7) % 47
    return map_coordinates(_grade, q, order=1, mode="wrap") * 2 - 1


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def hexa(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0


LARANJA, CLARO, LISTRA, CREME, ROSA, NARIZ = (hexa(h) for h in ("#E2762F", "#F2994B", "#A8451C", "#FBDDB2", "#DE8672", "#D9604F"))


def pintar(p, n):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    ax = np.abs(x)
    d = partes(p)
    w = ruido(p, 26) * .6 + ruido(p, 60) * .4
    w2 = ruido(p, 95)
    cab = np.minimum(d["cabeca"], np.minimum(d["orelha_e"], d["orelha_d"]))
    tronco = np.minimum(np.minimum(d["quadril"], d["coluna"]), np.minimum(d["peito"], d["pescoco"]))
    rabo = np.min([d["rabo%d" % k] for k in range(1, 7)], 0)
    perna_f = np.min([d[a + s] for a in ("braco_", "antebraco_", "mao_") for s in "ed"], 0)
    perna_t = np.min([d[a + s] for a in ("coxa_", "canela_", "pe_") for s in "ed"], 0)
    qual = np.argmin(np.stack([cab, tronco, rabo, perna_f, perna_t]), 0)
    cor = LARANJA + (CLARO - LARANJA) * suave(-.2, .9, -n[:, 1] * .5 + .35 + w * .25)[:, None]

    lis = np.zeros(len(p))
    # costas e flancos: faixas que descem da espinha, mais finas na ponta
    fase = z + (y - .30) * .22 + w * .012
    faixa = np.cos(fase * 2 * np.pi / .066)
    alto = suave(.17, .33, y + w * .02)
    m = suave(1.02 - alto * .82, 1.18 - alto * .82, faixa)
    espinha = suave(.019, .011, ax + w * .006) * suave(.30, .33, y)
    lis = np.where(qual == 1, np.maximum(m, espinha), lis)
    # coxa: faixas que acompanham a curva; pernas: anéis
    raio = np.hypot(y - .37, z + .05)
    m = suave(.25, .55, np.cos((raio + w * .008) * 2 * np.pi / .050)) * suave(.085, .115, y)
    lis = np.where(qual == 4, m, lis)
    m = suave(.30, .60, np.cos((y + w * .008 - ax * .25) * 2 * np.pi / .046)) * suave(.060, .085, y) * suave(-.55, .1, np.sign(x) * n[:, 0] + .3)
    lis = np.where(qual == 3, m, lis)
    # rabo: anéis e ponta escura
    comp, melhor = np.zeros(len(p)), np.full(len(p), 9.0)
    ant = 0.0
    for k in range(6):
        a, b = np.array(RABO[k]), np.array(RABO[k + 1])
        ab = b - a
        h = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
        dist = np.linalg.norm(p - a - h[:, None] * ab, axis=1)
        perto = dist < melhor
        comp = np.where(perto, ant + h * np.linalg.norm(ab), comp)
        melhor = np.minimum(melhor, dist)
        ant += np.linalg.norm(ab)
    m = np.maximum(suave(.05, .40, np.cos((comp + w * .006) * 2 * np.pi / .062)), suave(ant - .055, ant - .040, comp + w * .006))
    lis = np.where(qual == 2, m, lis)
    # cabeça: riscos da testa que seguem para trás e riscos da bochecha
    m = np.zeros(len(p))
    for c, larg, ini in ((0, .0062, .492), (.022, .0058, .482), (.045, .0060, .490), (.068, .0052, .505)):
        meio = c * (1 + (y - .48) * 1.6)
        m = np.maximum(m, suave(larg + .0018, larg - .0012, np.abs(ax - meio) + w * .0022) * suave(ini - .004, ini + .012, y + w * .004) * suave(.09, .15, z))
    atras = suave(.15, .60, np.cos((y + w * .008) * 2 * np.pi / .056)) * suave(.150, .125, z)
    m = np.maximum(m, atras * suave(-.1, .3, -n[:, 2] + .1))
    for y0, incl in ((.432, .55), (.398, .30), (.366, .05)):
        linha = y0 + (ax - .10) * incl
        m = np.maximum(m, suave(.0072, .0042, np.abs(y - linha) + w * .002) * suave(.086, .098, ax + w * .004) * suave(.275, .255, z))
    lis = np.where((qual == 0), m, lis)
    cor = cor + (LISTRA - cor) * (lis * .92)[:, None]

    # creme: focinho, queixo, peito, barriga, patas, em volta dos olhos
    cr = np.zeros(len(p))
    foc = np.hypot(x / .062, (y - .362) / .036)
    cr = np.maximum(cr, np.where(qual == 0, suave(1.12, .88, foc + w * .10) * suave(.235, .262, z), 0))
    cr = np.maximum(cr, np.where(qual == 0, suave(.352, .338, y + w * .004) * suave(.20, .24, z) * suave(.075, .060, ax), 0))
    olho = np.hypot((ax - .054) / .046, (y - .447) / .040)
    cr = np.maximum(cr, np.where(qual == 0, suave(1.08, .72, olho + w * .08) * .42 * suave(.22, .26, z), 0))
    peito = np.hypot(x / .060, (y - .275) / .098)
    cr = np.maximum(cr, np.where(qual == 1, suave(1.10, .82, peito + w * .16 + w2 * .07) * suave(.10, .135, z), 0))
    cr = np.maximum(cr, np.where(qual == 1, suave(.205, .185, y + w * .008) * suave(.066, .045, ax), 0))
    cr = np.maximum(cr, np.where(qual >= 3, suave(.062, .048, y + w * .010), 0))
    cor = cor + (CREME - cor) * cr[:, None]

    # dentro da orelha: rosa com tufos creme na base
    for s in (1, -1):
        u, v, fr = orelha_local(p, s)
        w3 = fr + (u / .056) ** 2 * .014
        meia = .050 * np.clip(1 - v, 0, 1.0) ** .72 + .005
        nf = n @ (np.array([.30 * s, -.10, 1.0]) / 1.05)
        dentro = suave(.80, .66, np.abs(u) / meia) * suave(.90, .82, v) * suave(.00, .08, v) * suave(.05, .30, nf) * (d["orelha_e" if s > 0 else "orelha_d"] < .006)
        cor = cor + (ROSA * (1 - .18 * suave(.0, .012, -w3 + .002))[:, None] - cor) * dentro[:, None]
        tufo = dentro * suave(.50, .20, v + ruido(np.stack([u * 5, v * .10, fr * 0], 1), 60) * .30)
        cor = cor + (CREME - cor) * (tufo * .85)[:, None]

    # pinceladas do pelo e sombra pintada nas dobras
    fios = ruido(p * np.array([1.0, .35, .35]), 210) * .6 + ruido(p, 130) * .4
    cor = cor * (1 + fios * .070)[:, None]
    baixo = suave(.6, -1.0, n[:, 1]) * (qual != 0)
    cor = cor * (1 - baixo[:, None] * np.array([.10, .16, .16]))
    return np.clip(cor, 0, 1)


def assar(v, f, n, uv):
    """Pinta cada pixel da textura no lugar dele em 3D."""
    img = np.zeros((LADO, LADO, 3))
    tem = np.zeros((LADO, LADO), bool)
    P, N = np.zeros((LADO, LADO, 3)), np.zeros((LADO, LADO, 3))
    px = uv * LADO - .5
    for t in f:
        a, b, c = px[t]
        x0, y0 = np.floor(np.min([a, b, c], 0)).astype(int) - 1
        x1, y1 = np.ceil(np.max([a, b, c], 0)).astype(int) + 1
        gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, LADO - 1) + 1), np.arange(max(y0, 0), min(y1, LADO - 1) + 1))
        det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(det) < 1e-9:
            continue
        w1 = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / det
        w2 = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / det
        w0 = 1 - w1 - w2
        ok = np.minimum(np.minimum(w0, w1), w2) > -.05
        W = np.stack([w0[ok], w1[ok], w2[ok]], 1)
        P[gy[ok], gx[ok]] = W @ v[t]
        N[gy[ok], gx[ok]] = W @ n[t]
        tem[gy[ok], gx[ok]] = True
    p = P[tem]
    p = p - normais(p) * np.clip(corpo(p), -.004, .004)[:, None]
    img[tem] = pintar(p, normais(p))
    # emenda: a cor da borda continua para fora do pedaço
    ind = distance_transform_edt(~tem, return_distances=False, return_indices=True)
    return Image.fromarray((img[ind[0], ind[1]] * 255).round().astype(np.uint8))


# ------------------------------------------------------------------ rosto (olhos e bocas)
FACE_X, FACE_Y, FACE_TAM = -.12, .515, .24  # o que o quadro cobre na cabeça parada
CW, CH = 256, 128
SS = 4
TINTA = (38, 20, 26, 255)


def quadro():
    im = Image.new("RGBA", (CW * SS, CH * SS), (190, 90, 40, 0))
    return im, ImageDraw.Draw(im)


def curva(a, m, b, k=28):
    t = np.linspace(0, 1, k)[:, None]
    a, m, b = map(np.array, (a, m, b))
    return (1 - t) ** 2 * a + 2 * t * (1 - t) * m + t * t * b


def olhos(tampa=.42, inclina=0.0, baixo=1.0, pupila=.40, sobr=None, fecha=0, brilho=True):
    """tampa: quanto a pálpebra desce (0 a 1); inclina: canto de dentro mais baixo (bravo) ou alto (triste)."""
    im, dr = quadro()
    S = SS * CW / FACE_TAM
    for x in (1, -1):
        def pt(q):
            q = np.atleast_2d(q)
            return [((.12 + (.054 + a) * x) * S, (.515 - .447 - b) * S) for a, b in q]
        dentro, fora = np.array([-.034, -.010]), np.array([.036, .006])
        if fecha:
            # fechado: arco contente (1) ou descansando (2)
            m = [.0, .034] if fecha == 1 else [0, -.026]
            arco = curva(dentro + [.002, .002], m, fora - [.002, .002])
            dr.line(pt(arco), fill=TINTA, width=int(.0062 * S), joint="curve")
            for q in (arco[0], arco[-1]):
                c = pt(q)[0]
                dr.ellipse([c[0] - .003 * S, c[1] - .003 * S, c[0] + .003 * S, c[1] + .003 * S], fill=TINTA)
            continue
        topo = .056 * (1 - tampa)
        cima = curva(dentro + [0, .002], [-.004 + inclina * .010, topo + .008], fora)
        # a pálpebra inclinada: abaixa um canto
        t = np.linspace(0, 1, len(cima))
        cima[:, 1] -= inclina * .016 * np.sin(np.pi * t) * (1 - 2 * t)
        bx = curva(fora, [.004, -.044 * baixo], dentro)
        forma = np.vstack([cima, bx])
        # contorno preto por fora
        masc = Image.new("L", im.size, 0)
        ImageDraw.Draw(masc).polygon(pt(forma), fill=255)
        bor = Image.new("RGBA", im.size, (0, 0, 0, 0))
        db = ImageDraw.Draw(bor)
        db.polygon(pt(forma), fill=TINTA)
        db.line(pt(np.vstack([forma, forma[:1]])), fill=TINTA, width=int(.0052 * S), joint="curve")
        db.line(pt(cima), fill=TINTA, width=int(.0090 * S), joint="curve")
        db.line(pt(np.array([fora, fora + [.007, .006]])), fill=TINTA, width=int(.0055 * S))
        im.alpha_composite(bor)
        # íris: verde claro na beira, escuro em cima, como no retrato
        iris = Image.new("RGBA", im.size, (214, 214, 150, 255))
        di = ImageDraw.Draw(iris)
        cx, cy = pt([.001, -.001])[0]
        for r, c in ((.0262, (74, 92, 40)), (.0245, (118, 146, 58)), (.0185, (142, 170, 74)), (.0120, (120, 150, 60))):
            di.ellipse([cx - r * S, cy - r * S, cx + r * S, cy + r * S], fill=c + (255,))
        pw, ph = .0245 * pupila, .0205
        di.ellipse([cx - pw * S, cy - ph * S, cx + pw * S, cy + ph * S], fill=(24, 16, 24, 255))
        # sombra da pálpebra em cima do olho
        som = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ImageDraw.Draw(som).line(pt(cima - [0, .004]), fill=(30, 22, 20, 120), width=int(.010 * S), joint="curve")
        iris.alpha_composite(som)
        if brilho:
            bx0, by0 = pt([-.008 * x, .0075 - max(tampa - .3, 0) * .022])[0]
            r = .0052 * S
            di.ellipse([bx0 - r, by0 - r, bx0 + r, by0 + r], fill=(255, 255, 246, 255))
            r = .0024 * S
            bx1, by1 = pt([.009 * x, -.011])[0]
            di.ellipse([bx1 - r, by1 - r, bx1 + r, by1 + r], fill=(236, 244, 200, 255))
        im.paste(iris, (0, 0), Image.composite(masc.filter(ImageFilter.GaussianBlur(1)), Image.new("L", im.size, 0), masc))
        if sobr:
            a, b = sobr
            dr.line(pt(curva([-.028, a], [-.002, max(a, b) + .004], [.026, b])), fill=(140, 54, 24, 255), width=int(.0062 * S), joint="curve")
    return im.resize((CW, CH), Image.LANCZOS)


def boca(tipo):
    im, dr = quadro()
    S = SS * CW / FACE_TAM

    def pt(q):
        return [((.12 + a) * S, (.395 - b) * S) for a, b in np.atleast_2d(q)]

    linha = int(.0036 * S)
    base = .366
    if tipo in ("fala", "bocejo", "miado"):
        larg, alt = {"fala": (.016, .021), "miado": (.018, .029), "bocejo": (.024, .040)}[tipo]
        cima = np.vstack([curva([-larg, base - .003], [-larg * .5, base - .010], [0, base - .001]), curva([0, base - .001], [larg * .5, base - .010], [larg, base - .003])])
        forma = np.vstack([cima, curva([larg, base - .003], [larg * .95, base - alt * 1.35], [0, base - alt]), curva([0, base - alt], [-larg * .95, base - alt * 1.35], [-larg, base - .003])])
        dr.polygon(pt(forma), fill=(110, 30, 36, 255))
        lin = Image.new("RGBA", im.size, (0, 0, 0, 0))
        c = pt([0, base - alt * .92])[0]
        ImageDraw.Draw(lin).ellipse([c[0] - larg * .72 * S, c[1] - alt * .42 * S, c[0] + larg * .72 * S, c[1] + alt * .42 * S], fill=(226, 112, 108, 255))
        masc = Image.new("L", im.size, 0)
        ImageDraw.Draw(masc).polygon(pt(forma), fill=255)
        im.paste(lin, (0, 0), Image.fromarray(np.minimum(np.array(masc), np.array(lin)[..., 3])))
        dr = ImageDraw.Draw(im)
        for x in (1, -1):
            dr.polygon(pt([[larg * .62 * x, base - .005], [larg * .34 * x, base - .005], [larg * .47 * x, base - .0125]]), fill=(255, 250, 238, 255))
        dr.line(pt(np.vstack([forma, forma[:1]])), fill=TINTA, width=linha, joint="curve")
    else:
        cai = {"neutra": .000, "feliz": .0085, "triste": -.0075, "lingua": .004, "torta": .0}[tipo]
        for x in (1, -1):
            sobe = cai + (.007 if tipo == "torta" and x > 0 else 0)
            dr.line(pt(curva([0, base], [.008 * x, base - .0125], [.021 * x, base - .005 + sobe])), fill=TINTA, width=linha, joint="curve")
        if tipo == "lingua":
            c = pt([0, base - .011])[0]
            dr.ellipse([c[0] - .0075 * S, c[1] - .008 * S, c[0] + .0075 * S, c[1] + .010 * S], fill=(228, 112, 112, 255), outline=TINTA, width=linha // 2)
    # risco do focinho e nariz
    dr.line(pt([[0, .378], [0, base - .001]]), fill=TINTA, width=linha)
    nar = np.vstack([curva([-.0135, .3895], [0, .3945], [.0135, .3895]), curva([.0135, .3895], [.010, .379], [0, .3755]), curva([0, .3755], [-.010, .379], [-.0135, .3895])])
    dr.polygon(pt(nar), fill=tuple(int(c * 255) for c in NARIZ) + (255,))
    dr.line(pt(np.vstack([nar, nar[:1]])), fill=(96, 34, 30, 255), width=int(.0026 * S), joint="curve")
    dr.line(pt(curva([-.007, .3892], [0, .3915], [.003, .3892])), fill=(246, 168, 150, 255), width=int(.0024 * S))
    # pintinhas do bigode
    for x in (1, -1):
        for a, b in ((.026, .374), (.033, .368), (.027, .364)):
            c = pt([a * x, b])[0]
            r = .0014 * S
            dr.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=(150, 84, 50, 255))
    return im.resize((CW, CH), Image.LANCZOS)


## A ordem aqui é a de ModeloGato.OLHOS e ModeloGato.BOCAS.
def rosto():
    ols = [olhos(.52, .45), olhos(.62, -.35, .45, .5, (.040, .040)), olhos(.50, 1.5, 1, .34, (.018, .040)), olhos(.02, 0, 1.15, .62, (.050, .050)),
           olhos(.40, -1.3, 1, .5, (.046, .026)), olhos(fecha=2), olhos(fecha=1), olhos(.50, .95, .9, .36, (.026, .040))]
    bos = [boca(t) for t in ("torta", "feliz", "triste", "fala", "bocejo", "lingua", "neutra", "miado")]
    im = Image.new("RGBA", (CW * 4, CH * 4))
    for k, q in enumerate(ols + bos):
        im.paste(q, (k % 4 * CW, k // 4 * CH))
    return im


# ------------------------------------------------------------------ bigodes e arquivo
def bigodes():
    v, f, n = [], [], []
    for x in (1, -1):
        for ang, comp, y0 in ((14, .105, .376), (1, .112, .369), (-12, .098, .362)):
            a = np.array([.040 * x, y0, .318])
            r = np.radians(ang)
            rumo = np.array([np.cos(r) * x, np.sin(r), -.10])
            meio = a + rumo * comp * .5 + [0, .006, 0]
            ponta = a + rumo * comp + [0, -.006, -.012]
            lado = np.array([0, .0016, 0])
            i = len(v)
            v += [a - lado, a + lado, meio - lado * .8, meio + lado * .8, ponta]
            n += [[0, .3, .95]] * 5
            f += [[i, i + 1, i + 3], [i, i + 3, i + 2], [i + 2, i + 3, i + 4]]
    return np.array(v), np.array(f), np.array(n, float)


def salvar_glb(caminho, pos, nor, uv, uv2, cor, juntas, peso, tri):
    partes_bin, vistas, acess = [], [], []

    def por(arr, comp, tipo, alvo=None, limites=False):
        b = arr.tobytes()
        b += b"\0" * (-len(b) % 4)
        ini = sum(map(len, partes_bin))
        partes_bin.append(b)
        vista = {"buffer": 0, "byteOffset": ini, "byteLength": len(b)}
        if alvo:
            vista["target"] = alvo
        vistas.append(vista)
        a = {"bufferView": len(vistas) - 1, "componentType": comp, "count": len(arr), "type": tipo}
        if limites:
            a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
        acess.append(a)
        return len(acess) - 1

    f32 = lambda a: np.ascontiguousarray(a, np.float32)
    at = {"POSITION": por(f32(pos), 5126, "VEC3", 34962, True), "NORMAL": por(f32(nor), 5126, "VEC3", 34962),
          "TEXCOORD_0": por(f32(uv), 5126, "VEC2", 34962), "TEXCOORD_1": por(f32(uv2), 5126, "VEC2", 34962),
          "COLOR_0": por(f32(cor), 5126, "VEC4", 34962), "JOINTS_0": por(np.ascontiguousarray(juntas, np.uint16), 5123, "VEC4", 34962),
          "WEIGHTS_0": por(f32(peso), 5126, "VEC4", 34962)}
    idx = por(np.ascontiguousarray(tri.reshape(-1), np.uint32), 5125, "SCALAR", 34963)
    lugar = {o[0]: np.array(o[2], float) for o in OSSOS}
    inv = np.tile(np.eye(4, dtype=np.float32), (len(OSSOS), 1, 1))
    for i, o in enumerate(OSSOS):
        inv[i, 3, :3] = -lugar[o[0]]  # coluna a coluna, como o glTF pede
    ibm = por(inv.reshape(-1, 16), 5126, "MAT4")
    nos = [{"name": o[0], "translation": (lugar[o[0]] - (lugar[o[1]] if o[1] else 0)).tolist()} for o in OSSOS]
    for i, o in enumerate(OSSOS):
        filhos = [k for k, q in enumerate(OSSOS) if q[1] == o[0]]
        if filhos:
            nos[i]["children"] = filhos
    nos.append({"name": "Gato", "mesh": 0, "skin": 0})
    j = {"asset": {"version": "2.0", "generator": "ferramentas/gerar_gato.py"}, "scene": 0, "scenes": [{"nodes": [0, len(nos) - 1]}], "nodes": nos,
         "meshes": [{"name": "Gato", "primitives": [{"attributes": at, "indices": idx}]}],
         "skins": [{"joints": list(range(len(OSSOS))), "skeleton": 0, "inverseBindMatrices": ibm}],
         "bufferViews": vistas, "accessors": acess, "buffers": [{"byteLength": sum(map(len, partes_bin))}]}
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    b = b"".join(partes_bin)
    caminho.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(b)) + struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(b), b"BIN\0") + b)


def main():
    v, f, n = malhar()
    juntas, peso = pesos(v, f)
    atlas = xatlas.Atlas()
    atlas.add_mesh(v.astype(np.float32), f.astype(np.uint32), n.astype(np.float32))
    op = xatlas.PackOptions()
    op.resolution, op.padding, op.bruteForce = LADO, 3, True
    ch = xatlas.ChartOptions()
    ch.max_cost = 6.0
    atlas.generate(ch, op)
    mapa, f2, uv = atlas[0]
    uv = uv * np.array([atlas.width, atlas.height]) / max(atlas.width, atlas.height)
    v, n, juntas, peso = v[mapa], n[mapa], juntas[mapa], peso[mapa]
    f2 = f2.astype(int)
    pelo = assar(v, f2, n, uv)
    d = partes(v)
    # vermelho = quanto o rosto pintado vale aqui; azul = bigode
    frente = suave(.05, .25, n[:, 2]) * (v[:, 2] > .20) * (d["cabeca"] < .012)
    cor = np.stack([frente, np.zeros(len(v)), np.zeros(len(v)), np.ones(len(v))], 1)
    uv2 = np.stack([(v[:, 0] - FACE_X) / FACE_TAM, (FACE_Y - v[:, 1]) / FACE_TAM], 1)
    bv, bf, bn = bigodes()
    k, m = len(v), len(bv)
    cab = NOMES.index("cabeca")
    v, n, uv, uv2 = np.vstack([v, bv]), np.vstack([n, bn]), np.vstack([uv, np.zeros((m, 2))]), np.vstack([uv2, np.zeros((m, 2))])
    cor = np.vstack([cor, np.tile([0, 0, 1, 1], (m, 1))])
    juntas = np.vstack([juntas, np.tile([cab, 0, 0, 0], (m, 1))])
    juntas[peso.shape[0]:] = [cab, 0, 0, 0]
    peso = np.vstack([peso, np.tile([1, 0, 0, 0], (m, 1))])
    juntas[peso == 0] = 0
    f2 = np.vstack([f2, bf + k])
    DESTINO.mkdir(parents=True, exist_ok=True)
    salvar_glb(DESTINO / "gato.glb", v, n, uv, uv2, cor, juntas, peso, f2)
    pelo.quantize(200, dither=Image.Dither.NONE).save(DESTINO / "gato.png", optimize=True)
    rosto().save(DESTINO / "gato_rosto.png", optimize=True)
    print("gato: %d triângulos, %d vértices, atlas %dx%d" % (len(f2), len(v), atlas.width, atlas.height))


if __name__ == "__main__":
    main()
