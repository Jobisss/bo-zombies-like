"""Gera mapas/referencia_terreo.json: a Referência Digital num andar só, estilo sobrevivência por ondas.

Planta aprovada em 2026-12-14 (https://claude.ai/artifact/Mfg1WAufqoeXVPR2StAes5):
7 zonas grandes ligadas em círculo, portas pagas de 4 m e janelas com barricada
(as criaturas nascem 2,5 m para fora de cada janela).

Coordenadas da planta: x de 0 a 64 (oeste -> leste), z de 0 a 44 (norte -> sul), em metros.
No jogo x_mundo = x e z_mundo = z (piso em y = 0): o mapa inteiro cabe num lote de 64 m do
construtor (Construtor.TAM_LOTE), então cada material vira 1 desenho só, e não 4.

Rodar:  python ferramentas/mapa_terreo.py   (sobrescreve o mapa; o resto do projeto não muda)
Depois de mexer no Montador, NÃO rode de novo: o gerador apaga o que você colocou à mão.
"""
import json
import math
import os

OX, OZ = 0.0, 0.0
ALT = 3.3        # pé-direito das salas
ALT_GALPAO = 6.0
ALT_MURO = 2.4
ESP = 0.1        # espessura de cada "pele" de parede (cada zona tem a sua)
JAN_W, JAN_H = 1.6, 2.2
PORTA_H = 3.0
FORA = 2.5       # distância do ponto de nascimento até a janela

pecas = []


def W(x, z):
    return round(x - OX, 3), round(z - OZ, 3)


def add(id_, x, z, y=0.0, giro=0.0, **kw):
    wx, wz = W(x, z)
    d = {"id": id_, "x": wx, "y": round(y, 3), "z": wz, "giro": float(giro) % 360.0,
         "sx": 1.0, "sy": 1.0, "sz": 1.0, "cor": "", "textura": "", "variante": 0,
         "preco": 0, "rotulo": "", "degraus": 12}
    d.update(kw)
    for k in ("sx", "sy", "sz"):
        d[k] = round(d[k], 4)
    pecas.append(d)
    return d


def giro_para(nx, nz):
    """giro (graus) que faz o +Z local da peça apontar para (nx, nz)."""
    return math.degrees(math.atan2(nx, nz)) % 360.0


# ------------------------------------------------------------------ zonas
# nome no jogo (rótulo), retângulo, altura, piso, parede (textura, cor)
# texturas no estilo "cartum pintado à mão" (ferramentas/texturas_estilos.py, prefixo ct_)
# rodape: cor do rodapé (12 cm). meia: (textura, cor) da meia-parede de 1,1 m com friso, ou None.
ZONAS = {
    "salao": dict(nome="Início", r=(14, 12, 26, 20), h=ALT, piso=("ct_piso_carpete", "FFFFFF"), parede=("ct_parede_pintada", "FFD6E2"), teto="FFFFFF",
                  rodape="8B4E6A", meia=("ct_parede_pintada", "F59BB6")),
    "rec": dict(nome="Recepção", r=(0, 12, 14, 20), h=ALT, piso=("ct_piso_porcelanato", "FFFFFF"), parede=("ct_parede_pintada", "D2E8FF"), teto="FFFFFF",
                rodape="3F6390", meia=("ct_parede_pintada", "8FC0F2")),
    "copa": dict(nome="Copa", r=(0, 0, 14, 12), h=ALT, piso=("ct_piso_ladrilho", "FFFFFF"), parede=("ct_parede_metro", "FFFFFF"), teto="FFFFFF",
                 rodape="9A6A2A", meia=None),
    "est": dict(nome="Estúdio", r=(14, 0, 18, 12), h=ALT, piso=("ct_piso_madeira", "FFFFFF"), parede=("ct_parede_pintada", "E6DDFF"), teto="FFFFFF",
                rodape="5B3E8C", meia=("ct_parede_pintada", "B7A4F0")),
    "srv": dict(nome="Servidores", r=(32, 0, 32, 12), h=ALT, piso=("ct_piso_elevado", "FFFFFF"), parede=("ct_parede_bloco", "D9FFEA"), teto="FFFFFF",
                rodape="3C7A62", meia=None),
    "gal": dict(nome="Galpão", r=(40, 12, 24, 20), h=ALT_GALPAO, piso=("ct_piso_concreto", "FFF0E2"), parede=("ct_parede_bloco", "FFE2CF"), teto=None,
                rodape="8A5A3C", meia=None),
    "pat": dict(nome="Pátio", r=(0, 32, 64, 12), h=ALT_MURO, piso=("ct_piso_concreto", "E8EAF2"), parede=("ct_parede_pintada", "DDE0EE"), teto=None,
                rodape=None, meia=None),
}
PRECOS = {"Recepção": 750, "Copa": 1000, "Estúdio": 1000, "Servidores": 1250, "Galpão": 1500, "Pátio": 2000}

# portas pagas: linha (x1,z1)-(x2,z2) e a zona que ela abre
PORTAS = [
    ((14, 20), (14, 24), "Recepção"),
    ((4, 12), (8, 12), "Copa"),
    ((14, 4), (14, 8), "Estúdio"),
    ((27, 12), (31, 12), "Estúdio"),
    ((32, 4), (32, 8), "Servidores"),
    ((34, 12), (38, 12), "Servidores"),
    ((52, 12), (56, 12), "Galpão"),
    ((40, 20), (40, 24), "Galpão"),
    ((4, 32), (8, 32), "Pátio"),
    ((50, 32), (56, 32), "Pátio"),
]
# janelas com barricada: (x, z, normal para FORA, zona dona do ponto de nascimento)
JANELAS = [
    (18, 32, (0, 1), "Início"), (27, 32, (0, 1), "Início"), (36, 32, (0, 1), "Início"),
    (0, 17, (-1, 0), "Recepção"), (0, 27, (-1, 0), "Recepção"),
    (7, 0, (0, -1), "Copa"), (0, 6, (-1, 0), "Copa"),
    (19, 0, (0, -1), "Estúdio"), (27, 0, (0, -1), "Estúdio"),
    (40, 0, (0, -1), "Servidores"), (56, 0, (0, -1), "Servidores"), (64, 6, (1, 0), "Servidores"),
    (64, 18, (1, 0), "Galpão"), (64, 27, (1, 0), "Galpão"),
    (14, 44, (0, 1), "Pátio"), (32, 44, (0, 1), "Pátio"), (47, 44, (0, 1), "Pátio"),
    (0, 39, (-1, 0), "Pátio"), (64, 38, (1, 0), "Pátio"),
]


def aberturas_na_linha(eixo, c, a, b):
    """Portas e janelas que ficam na linha eixo=c (eixo 'x': linha x=c; 'z': linha z=c), entre a e b."""
    out = []
    for (p1, p2, _zona) in PORTAS:
        if eixo == "x" and p1[0] == p2[0] == c:
            lo, hi = sorted((p1[1], p2[1]))
        elif eixo == "z" and p1[1] == p2[1] == c:
            lo, hi = sorted((p1[0], p2[0]))
        else:
            continue
        if lo >= a and hi <= b:
            out.append(((lo + hi) / 2, hi - lo, PORTA_H))
    for (x, z, n, _zona) in JANELAS:
        if eixo == "x" and x == c and a < z < b:
            out.append((z, JAN_W, JAN_H))
        elif eixo == "z" and z == c and a < x < b:
            out.append((x, JAN_W, JAN_H))
    return sorted(out)


RODAPE_H, MEIA_H, FRISO_H = 0.12, 1.1, 0.07


def parede_lado(eixo, c, a, b, dentro, h, textura, cor, alturas=None, rodape=None, meia=None):
    """Pele de parede da zona na linha eixo=c, de a até b. dentro = +1/-1: lado da zona.
    alturas: lista [(a, b, h)] para trechos com altura diferente (fachada do galpão)."""
    pos = c + dentro * (ESP / 2 + 0.01)
    giro = 90.0 if eixo == "x" else 0.0

    def altura_em(m):
        if alturas:
            for (x0, x1, hh) in alturas:
                if x0 <= m <= x1:
                    return hh
        return h

    def peca(m0, m1, vao=None):
        L = m1 - m0
        if L < 0.05:
            return
        m = (m0 + m1) / 2
        hh = altura_em(m)
        x, z = (pos, m) if eixo == "x" else (m, pos)
        kw = dict(sx=L / 2, sy=hh / 3, sz=ESP / 0.2, textura=textura, cor=cor)
        if vao:
            kw.update(ab_tipo="vao", ab_w=vao[0], ab_h=vao[1], ab_off=0.0)
        add("parede", x, z, giro=giro, **kw)
        # rodapé e meia-parede: faixas finas por cima da pele; no vão, só nos dois lados da abertura
        trechos = [(m0, m1)]
        if vao:
            lado = (L - vao[0]) / 2
            trechos = [(m0, m0 + lado), (m1 - lado, m1)]
        for (t0, t1) in trechos:
            tm = (t0 + t1) / 2
            tx, tz = (pos, tm) if eixo == "x" else (tm, pos)
            sx = (t1 - t0) / 2
            if meia:
                add("parede", tx, tz, giro=giro, sx=sx, sy=MEIA_H / 3, sz=0.12 / 0.2, textura=meia[0], cor=meia[1])
                add("parede", tx, tz, y=MEIA_H - 0.04, giro=giro, sx=sx, sy=FRISO_H / 3, sz=0.15 / 0.2, cor=rodape)
            if rodape:
                add("parede", tx, tz, giro=giro, sx=sx, sy=RODAPE_H / 3, sz=0.14 / 0.2, cor=rodape)

    cortes = []
    if alturas:
        for (x0, x1, _hh) in alturas:
            for v in (x0, x1):
                if a < v < b:
                    cortes.append(v)
    cur = a
    for (m, w, hh) in aberturas_na_linha(eixo, c, a, b):
        m0, m1 = m - w / 2 - 0.3, m + w / 2 + 0.3
        for v in sorted(cortes):
            if cur < v <= m0:
                peca(cur, v)
                cur = v
        peca(cur, m0)
        peca(m0, m1, (w, hh))
        cur = m1
    for v in sorted(cortes):
        if cur < v < b:
            peca(cur, v)
            cur = v
    peca(cur, b)


for chave, zn in ZONAS.items():
    x0, z0, w, d = zn["r"]
    x1, z1 = x0 + w, z0 + d
    tex, cor = zn["parede"]
    h = zn["h"]
    # piso
    add("chao", x0 + w / 2, z0 + d / 2, sx=w / 2, sz=d / 2, textura=zn["piso"][0], cor=zn["piso"][1])
    # teto
    if zn["teto"]:
        add("laje", x0 + w / 2, z0 + d / 2, y=h + 0.2, sx=w / 2, sz=d / 2, cor=zn["teto"], textura="ct_forro")
    # paredes (cada zona tem a própria pele, por dentro)
    m = ESP + 0.02
    if chave == "pat":
        # muro nos 3 lados de fora; do lado do prédio, a fachada (6 m no trecho do galpão)
        parede_lado("z", z1, x0, x1, -1, ALT_MURO, tex, cor)
        parede_lado("x", x0, z0 + m, z1 - m, 1, ALT_MURO, tex, cor)
        parede_lado("x", x1, z0 + m, z1 - m, -1, ALT_MURO, tex, cor)
        parede_lado("z", z0, x0, x1, 1, ALT, "ct_parede_bloco", "FFE6DA", alturas=[(40, 64, ALT_GALPAO)])
        continue
    deco = dict(rodape=zn["rodape"], meia=zn["meia"])
    parede_lado("z", z0, x0, x1, 1, h, tex, cor, **deco)
    parede_lado("z", z1, x0, x1, -1, h, tex, cor, **deco)
    parede_lado("x", x0, z0 + m, z1 - m, 1, h, tex, cor, **deco)
    parede_lado("x", x1, z0 + m, z1 - m, -1, h, tex, cor, **deco)
    # marcador da zona (invisível no jogo): diz em que zona o jogador está
    add("marcador_zona", x0 + w / 2, z0 + d / 2, sx=w / 2, sz=d / 2, rotulo=zn["nome"], variante=list(ZONAS).index(chave) % 5)

# pátio também tem marcador
zp = ZONAS["pat"]
add("marcador_zona", 32, 38, sx=32, sz=6, rotulo="Pátio", variante=3)

# ------------------------------------------------------------------ portas pagas
for (p1, p2, zona) in PORTAS:
    vertical = p1[0] == p2[0]
    L = abs((p2[1] - p1[1]) if vertical else (p2[0] - p1[0]))
    x, z = (p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2
    add("porta_paga", x, z, giro=90.0 if vertical else 0.0, sx=L / 2, sy=PORTA_H / 3,
        rotulo=zona, preco=PRECOS[zona])

# ------------------------------------------------------------------ janelas, barricadas e nascimentos
for (x, z, n, zona) in JANELAS:
    # +Z local da barricada aponta para DENTRO (onde fica o jogador)
    add("barricada", x, z, giro=giro_para(-n[0], -n[1]), sx=JAN_W / 1.6, sy=JAN_H / 2.2)
    add("ponto_nascimento", x + n[0] * FORA, z + n[1] * FORA, y=0.0, giro=giro_para(-n[0], -n[1]), rotulo=zona)

# ------------------------------------------------------------------ luzes
def luzes(x0, z0, w, d, passo=4.0, alt=ALT):
    nx = max(1, round(w / passo))
    nz = max(1, round(d / passo))
    for i in range(nx):
        for j in range(nz):
            add("luz_quadrada", x0 + (i + 0.5) * w / nx, z0 + (j + 0.5) * d / nz, alt=round(alt - 2.8, 3), cor="F4F0FA")


for chave in ("salao", "rec", "copa", "est", "srv"):
    x0, z0, w, d = ZONAS[chave]["r"]
    luzes(x0, z0, w, d)

# ------------------------------------------------------------------ móveis por zona
# Salão: 4 ilhas de mesas grandes (7 m) com monitores e cadeiras
for (cx, cz) in [(22.5, 18.5), (31.5, 18.5), (22.5, 25.5), (31.5, 25.5)]:
    add("mesa_grande_refinada", cx, cz, sx=7 / 9, cor="FAE1AB")
    for k in range(3):
        mx = cx - 2.3 + k * 2.3
        add("monitor_refinado", mx, cz - 0.45, y=0.75, giro=180, cor="665175")
        add("monitor_refinado", mx, cz + 0.45, y=0.75, giro=0, cor="665175")
        add("cadeira_refinada", mx, cz - 1.35, giro=0, cor="A088AD")
        add("cadeira_refinada", mx, cz + 1.35, giro=180, cor="A088AD")
for (x, z) in [(15, 13), (39.55, 13.3), (15, 31), (39, 31)]:
    add("samambaia_refinada", x, z, cor="EDABC2")
add("spawn_jogador", 21, 29.5, giro=0)
add("arma_parede", 17.5, 12 + 0.12, giro=0, rotulo="LutoGun", preco=1000)
add("caixa_municao", 38.75, 12.14, giro=0)

# Recepção: balcão duplo no meio (loop), sofás encostados
add("balcao", 7, 21.2, sx=2.6, giro=0, cor="A4D6C4")
add("balcao_armario", 7, 22.8, sx=2.6, giro=180, cor="A4D6C4")
for z in (14.5, 29.5):
    for x in (3, 5):
        add("cadeira_couro", x, z, giro=0 if z < 20 else 180)
add("mesa_vidro", 4, 14.0 + 1.6, giro=0)
add("samambaia_refinada", 13, 13, cor="B8E3F2")
add("samambaia_refinada", 13, 31, cor="B8E3F2")
add("arma_parede", 0.12, 14.5, giro=90, rotulo="EscoPTa", preco=1500)
add("kit_medico", 12.0, 31.86, giro=180)

# Copa: pia na parede norte, mesas no meio, máquina de café
add("armario_pia_copa", 3.5, 0.45, giro=0)
add("bancada_pia_copa", 3.5, 0.45, y=0.79, giro=0)
add("frigobar_copa", 5.2, 0.45, giro=0)
add("purificador_copa", 3.0, 0.35, y=1.2, giro=0)
add("mesa_copa", 7, 6.5, sx=3.3, sz=2.2)
for (x, z, g) in [(5.5, 5.3, 0), (8.5, 5.3, 0), (5.5, 7.7, 180), (8.5, 7.7, 180)]:
    add("cadeira_cromada", x, z, giro=g)
add("cafe_maquina", 11.2, 0.5, giro=0, rotulo="Expresso", preco=2000)

# Estúdio: cabine de vidro 4 x 4 no meio (loop), mesa de áudio dentro
bx, bz = 19.0, 5.5
for (dx, dz, g) in [(-1, -2, 0), (1, -2, 0), (-1, 2, 0), (1, 2, 0), (-2, -1, 90), (-2, 1, 90), (2, -1, 90), (2, 1, 90)]:
    add("painel_vidro", bx + dx, bz + dz, giro=g, cor="665175")
add("mesa_vidro", bx, bz, giro=0)
add("mesa_audio", bx, bz, y=0.77)
add("microfone_mesa", bx - 0.4, bz + 0.1, y=0.77)
add("microfone_mesa", bx + 0.4, bz + 0.1, y=0.77)
for (x, z, g) in [(25, 7.5, 0), (27, 7.5, 0), (29, 7.5, 0), (25, 10, 180), (27, 10, 180), (29, 10, 180)]:
    add("cadeira_couro", x, z, giro=g)
add("bau_gato", 26.5, 1.0, giro=0)
add("arma_parede", 30.5, 0.12, giro=0, rotulo="Metralhaping", preco=2000)

# Servidores: 4 fileiras de racks (corredores que se ligam nas pontas)
for z in (3.4, 8.2):
    for x0 in (36.0, 50.0):
        for k in range(5):  # rack esticado (2 m): cada um custa ~2.200 triângulos
            add("rack_servidor", x0 + 1.0 + k * 2.0, z, sx=2.9, giro=0 if z < 6 else 180)
add("video_wall_noc", 45.5, 12 - 0.15, giro=180)
add("gerador", 48.5, 10.8, giro=180)
add("interfone", 50.3, 12 - 0.12, giro=180)
add("caixa_municao", 63.88, 10.45, giro=270)

# Galpão: duas pilhas de paletes e tábuas (dois loops), bancadas nas paredes
for i in range(4):
    for j in range(3):
        add("paletes_pilha", 45.8 + i * 1.3, 17.6 + j * 1.15, sy=1.0 + ((i + j) % 3) * 0.6)
for i in range(3):
    for j in range(4):
        add("paletes_pilha", 54.7 + i * 1.3, 22.6 + j * 1.15, sy=1.0 + ((i * 2 + j) % 3) * 0.6)
add("pilha_tabuas", 48.5, 22.6, giro=0)
add("pilha_tabuas", 52.8, 25.0, giro=90)
add("bancada_marceneiro", 42.5, 31.2, giro=180)
add("serra_bancada", 45.5, 31.2, giro=180)
add("estante_latas", 63.6, 14.5, giro=270)
add("estante_latas", 63.6, 30.5, giro=270)
add("caixote_madeira", 41.0, 13.0)
add("caixote_madeira", 41.7, 13.0)
add("barril_serragem", 62.5, 31.0)
add("arma_parede", 60.0, 32 - 0.12, giro=180, rotulo="BIATRIX", preco=4000)
add("bau_gato", 60.5, 13.0, giro=180)
for i in range(3):
    for j in range(3):
        add("luz_galpao", 40 + (i + 0.5) * 8, 12 + (j + 0.5) * 20 / 3, alt=round(ALT_GALPAO - 2.8, 3))
for j in range(4):
    add("trelica_galpao", 52, 14.5 + j * 5, alt=round(ALT_GALPAO - 2.8, 3), sx=24 / 22)
# teto do galpão (madeira) em 6 m
add("laje", 52, 22, y=ALT_GALPAO + 0.2, sx=12, sz=10, textura="ct_piso_madeira", cor="F6E0CC")

# Pátio: caminhonete e hatch no meio (loop), baú 2, kit e munição
add("caminhonete_madeira", 27, 38.5, giro=90)
add("carro_hatch", 41.5, 38.5, giro=90)
add("bau_gato", 10.5, 42.6, giro=180)
add("kit_medico", 61.15, 32.12, giro=0)
add("caixa_municao", 1.6, 32.12, giro=0)

mapa = {"versao": 2, "ambientacao": "ps1_pastel", "pecas": pecas}
saida = os.path.join(os.path.dirname(__file__), "..", "mapas", "referencia_terreo.json")
with open(saida, "w", encoding="utf-8") as f:
    json.dump(mapa, f, ensure_ascii=False, indent=1)
print("peças:", len(pecas), "->", os.path.normpath(saida))
