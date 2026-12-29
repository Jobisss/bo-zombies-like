"""Gera mapas/terreo_expandido.json: blocagem do térreo novo (88 x 56 m), etapa 1 da
ordem de implementação (referencias_ambientacao/planejamento_terreo/ordem-implementacao-terreo.txt).

Planta: plano-terreo-onda-final.pdf, página 3 ("Térreo expandido"). Coordenadas da planta = mundo
(x de 0 a 88 para leste, z de 0 a 56 para o sul, piso em y = 0).
A divisa em x = 64 é o corte de lote do Construtor (TAM_LOTE): Arena e Retorno ficam no 2º lote,
atrás de parede, e nenhuma peça atravessa essa linha.

Blocagem = só peças do catálogo. Volumes cinza e roxos marcam o que ainda vai ser modelado.
Os passos da missão (1 a 8) são "Objeto de cena" com o diálogo terreo_<n> (provisório).
Os portões da história (Galpão > Pátio, Pátio > Arena, Arena > Retorno) ainda são portas pagas;
na etapa 2 viram portões que abrem pela missão.

Rodar:  python ferramentas/mapa_terreo_expandido.py   (escreve só mapas/terreo_expandido.json)
O mapa antigo, referencia_terreo.json, não é tocado.
Depois de mexer no Montador, NÃO rode de novo: o gerador apaga o que você colocou à mão.
"""
import json
import math
import os

OX, OZ = 0.0, 0.0
ALT = 3.3        # pé-direito das salas
ALT_GALPAO = 6.0
ALT_MURO = 2.4
ALT_FACHADA = 3.5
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
CINZA = "BFBAC8"     # volume de blocagem (peça que ainda vai ser modelada)
ROXO = "B49BE0"      # volume de objetivo / chefe

ZONAS = {
    "salao": dict(nome="Início", r=(14, 12, 26, 20), h=ALT, piso=("ct_piso_carpete", "FFFFFF"), parede=("ct_parede_pintada", "FFD6E2"), teto="FFFFFF",
                  rodape="8B4E6A", meia=("ct_parede_pintada", "F59BB6")),
    "rec": dict(nome="Recepção", r=(0, 12, 14, 20), h=ALT, piso=("ct_piso_porcelanato", "FFFFFF"), parede=("ct_parede_pintada", "D2E8FF"), teto="FFFFFF",
                rodape="3F6390", meia=("ct_parede_pintada", "8FC0F2")),
    "copa": dict(nome="Copa", r=(0, 0, 14, 12), h=ALT, piso=("ct_piso_ladrilho", "FFFFFF"), parede=("ct_parede_pintada", "FFE08A"), teto="FFFFFF",
                 rodape="9A6A2A", meia=("ct_parede_metro", "FFF3C8", 1.5)),   # azulejo até 1,5 m, amarelo acima
    "est": dict(nome="Estúdio", r=(14, 0, 18, 12), h=ALT, piso=("ct_piso_madeira", "FFFFFF"), parede=("ct_espuma", "D8CBFF"), teto="FFFFFF",
                rodape="5B3E8C", meia=("ct_parede_pintada", "B7A4F0")),
    "srv": dict(nome="Servidores", r=(32, 0, 32, 12), h=ALT, piso=("ct_piso_elevado", "FFE6DA"), parede=("ct_parede_bloco", "E2CFF2"), teto="FFFFFF",
                rodape="5B3E8C", meia=None),
    "gal": dict(nome="Galpão", r=(40, 12, 24, 20), h=ALT_GALPAO, piso=("ct_piso_concreto", "FFF0E2"), parede=("ct_parede_bloco", "E8CFEF"), teto=None,
                rodape="8A5A3C", meia=("ct_parede_bloco", "F2C46A", 1.2)),   # tijolo lilás com faixa amarela
    "ret": dict(nome="Retorno", r=(64, 40, 24, 16), h=ALT, piso=("ct_piso_porcelanato", "E8FFF3"), parede=("ct_parede_pintada", "CFF2E2"), teto="FFFFFF",
                rodape="3C7A62", meia=("ct_parede_pintada", "9ED9BF")),
    # áreas a céu aberto: muro baixo, sem teto
    "pat": dict(nome="Pátio", r=(0, 32, 64, 24), h=ALT_MURO, piso=("ct_piso_asfalto", "FFFFFF"), parede=("ct_parede_reboco", "DDD6EE"), teto=None,
                rodape=None, meia=None),
    "arena": dict(nome="Arena", r=(64, 12, 24, 28), h=ALT_MURO, piso=("ct_piso_concreto", "EADFEF"), parede=("ct_parede_pintada", "D8CDE8"), teto=None,
                  rodape=None, meia=None),
}
PRECOS = {"Recepção": 750, "Copa": 1000, "Estúdio": 1000, "Servidores": 1250, "Galpão": 1500, "Pátio": 2000,
          "Arena": 2500, "Retorno": 1000}

# portas: linha (x1,z1)-(x2,z2) e a zona que ela abre
PORTAS = [
    ((14, 20), (14, 24), "Recepção"),     # Salão > Recepção (oeste)
    ((4, 12), (8, 12), "Copa"),           # Recepção > Copa
    ((14, 4), (14, 8), "Estúdio"),        # Copa > Estúdio (a Copa deixa de ser beco)
    ((27, 12), (31, 12), "Estúdio"),      # Salão > Estúdio (norte)
    ((32, 4), (32, 8), "Servidores"),     # Estúdio > NOC
    ((34, 12), (38, 12), "Servidores"),   # Salão > NOC (norte)
    ((52, 12), (56, 12), "Galpão"),       # NOC > Galpão
    ((40, 20), (40, 24), "Galpão"),       # Salão > Galpão (leste)
    ((4, 32), (8, 32), "Pátio"),          # Recepção > Pátio (atalho E1)
    ((52, 32), (56, 32), "Pátio"),        # Galpão > Pátio (portão de enrolar, história)
    ((64, 34), (64, 38), "Arena"),        # Pátio > Arena (portão do módulo, história)
    ((64, 20), (64, 24), "Arena"),        # atalho Galpão > Arena (destrava por dentro)
    ((76, 40), (80, 40), "Retorno"),      # Arena > Retorno (abre quando o chefe cai, história)
]
# janelas com barricada: (x, z, normal para FORA, zona dona do ponto de nascimento)
JANELAS = [
    (18, 32, (0, 1), "Início"), (27, 32, (0, 1), "Início"), (36, 32, (0, 1), "Início"),   # J1, J2, J3
    (0, 17, (-1, 0), "Recepção"), (0, 27, (-1, 0), "Recepção"),
    (10, 0, (0, -1), "Copa"), (0, 6, (-1, 0), "Copa"),
    (19, 0, (0, -1), "Estúdio"), (27, 0, (0, -1), "Estúdio"),
    (40, 0, (0, -1), "Servidores"), (56, 0, (0, -1), "Servidores"), (64, 6, (1, 0), "Servidores"),
    (44, 32, (0, 1), "Galpão"), (61.5, 32, (0, 1), "Galpão"),
    (14, 56, (0, 1), "Pátio"), (32, 56, (0, 1), "Pátio"), (47, 56, (0, 1), "Pátio"),
    (0, 40, (-1, 0), "Pátio"), (0, 50, (-1, 0), "Pátio"),
    (76, 12, (0, -1), "Arena"), (88, 20, (1, 0), "Arena"), (88, 32, (1, 0), "Arena"),
    (70, 56, (0, 1), "Retorno"), (86, 56, (0, 1), "Retorno"), (88, 48, (1, 0), "Retorno"),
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
                mh = meia[2] if len(meia) > 2 else MEIA_H
                add("parede", tx, tz, giro=giro, sx=sx, sy=mh / 3, sz=0.12 / 0.2, textura=meia[0], cor=meia[1])
                add("parede", tx, tz, y=mh - 0.04, giro=giro, sx=sx, sy=FRISO_H / 3, sz=0.15 / 0.2, cor=rodape)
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
    add("chao", x0 + w / 2, z0 + d / 2, sx=w / 2, sz=d / 2, textura=zn["piso"][0], cor=zn["piso"][1])
    if zn["teto"]:
        add("laje", x0 + w / 2, z0 + d / 2, y=h + 0.2, sx=w / 2, sz=d / 2, cor=zn["teto"], textura="ct_forro")
    m = ESP + 0.02
    add("marcador_zona", x0 + w / 2, z0 + d / 2, sx=w / 2, sz=d / 2, rotulo=zn["nome"], variante=list(ZONAS).index(chave) % 5)
    if chave == "pat":
        # muro nos lados de fora; do lado do prédio, a fachada (6 m no trecho do galpão)
        parede_lado("z", z1, x0, x1, -1, ALT_MURO, tex, cor)
        parede_lado("x", x0, z0 + m, z1 - m, 1, ALT_MURO, tex, cor)
        parede_lado("x", x1, z0 + m, z1 - m, -1, ALT_MURO, tex, cor, alturas=[(40, 56, ALT_FACHADA)])
        parede_lado("z", z0, x0, x1, 1, ALT_FACHADA, "ct_parede_bloco", "FFE6DA", alturas=[(40, 64, ALT_GALPAO)])
        continue
    if chave == "arena":
        # muro baixo no norte e no leste; a oeste a fachada do galpão (6 m) e o muro do pátio;
        # ao sul a fachada do vestíbulo de retorno
        parede_lado("z", z0, x0, x1, 1, ALT_MURO, tex, cor)
        parede_lado("x", x1, z0 + m, z1 - m, -1, ALT_MURO, tex, cor)
        parede_lado("x", x0, z0 + m, z1 - m, 1, ALT_MURO, "ct_parede_bloco", "FFE6DA", alturas=[(12, 32, ALT_GALPAO)])
        parede_lado("z", z1, x0, x1, -1, ALT_FACHADA, "ct_parede_bloco", "FFE6DA")
        continue
    deco = dict(rodape=zn["rodape"], meia=zn["meia"])
    parede_lado("z", z0, x0, x1, 1, h, tex, cor, **deco)
    parede_lado("z", z1, x0, x1, -1, h, tex, cor, **deco)
    parede_lado("x", x0, z0 + m, z1 - m, 1, h, tex, cor, **deco)
    parede_lado("x", x1, z0 + m, z1 - m, -1, h, tex, cor, **deco)

# ------------------------------------------------------------------ portas pagas
for (p1, p2, zona) in PORTAS:
    vertical = p1[0] == p2[0]
    L = abs((p2[1] - p1[1]) if vertical else (p2[0] - p1[0]))
    x, z = (p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2
    add("porta_paga", x, z, giro=90.0 if vertical else 0.0, sx=L / 2, sy=PORTA_H / 3,
        rotulo=zona, preco=PRECOS[zona])

# ------------------------------------------------------------------ janelas, barricadas e nascimentos
for (x, z, n, zona) in JANELAS:
    add("barricada", x, z, giro=giro_para(-n[0], -n[1]), sx=JAN_W / 1.6, sy=JAN_H / 2.2)
    add("ponto_nascimento", x + n[0] * FORA, z + n[1] * FORA, y=0.0, giro=giro_para(-n[0], -n[1]), rotulo=zona)


# ------------------------------------------------------------------ luzes
def luzes(x0, z0, w, d, passo=4.0, alt=ALT, longe_de=None):
    nx = max(1, round(w / passo))
    nz = max(1, round(d / passo))
    for i in range(nx):
        for j in range(nz):
            lx, lz = x0 + (i + 0.5) * w / nx, z0 + (j + 0.5) * d / nz
            if longe_de and abs(lx - longe_de[0]) < 1.5 and abs(lz - longe_de[1]) < 1.5:
                continue   # ali tem luminária pendente
            add("luz_quadrada", x0 + (i + 0.5) * w / nx, z0 + (j + 0.5) * d / nz, alt=round(alt - 2.8, 3), cor="F4F0FA")


MESA_COPA = (5.5, 6.5)
for chave in ("salao", "rec", "copa", "est", "srv", "ret"):
    x0, z0, w, d = ZONAS[chave]["r"]
    # Estúdio com luz baixa: menos luminárias (a cabine e a placa NO AR chamam a atenção)
    luzes(x0, z0, w, d, passo=6.0 if chave == "est" else 4.0, longe_de=MESA_COPA if chave == "copa" else None)


def bloco(x, z, w, d, h, cor=CINZA, giro=0.0, y=0.0):
    """Volume de blocagem: caixa w x d x h (parede esticada), base no chão."""
    return add("parede", x, z, y=y, giro=giro, sx=w / 2, sy=h / 3, sz=d / 0.2, cor=cor)


def objetivo(n, x, z, y=0.9):
    """Passo n da missão: Objeto de cena que abre dados/dialogos/terreo_<n>.txt."""
    add("objeto_cena", x, z, y=y, rotulo="terreo_%d" % n)


# ------------------------------------------------------------------ Salão (Início)
# Etapa 3: móveis de verdade nos setores A a H da planta revisada (planta-salao-revisada.png;
# modelos 01-16 em scripts/modelos_salao.gd). Coordenadas lidas da planta (x 14-40, z 12-32).
add("spawn_jogador", 21, 30, giro=0)
MON = dict(cor="665175")
CAD = dict(cor="A088AD")
VASO = dict(cor="EDABC2")


def posto(x, z, giro_mon, y=0.75, sos=False):
    """Monitor + teclado sobre a mesa. giro_mon = 0: a tela olha para o sul (+z)."""
    import math
    r = math.radians(giro_mon)
    fx, fz = math.sin(r), math.cos(r)
    add("monitor_sos" if sos else "monitor_refinado", x, z, y=y, giro=giro_mon, **({} if sos else MON))
    add("teclado_refinado", round(x + fx * 0.38, 3), round(z + fz * 0.38, 3), y=y, giro=giro_mon)


# A · Plantão / SOS: mesa em L (retorno ao sul), o posto do SOS fica livre pelo lado sul
add("mesa_l_salao", 22.35, 25.45, giro=0, sx=1.57, sz=1.25)
posto(21.0, 25.2, 0, sos=True)
objetivo(1, 21.0, 25.6, y=0.95)                         # 1: SOS (examina pelo sul)
add("caneca_salao", 21.75, 25.55, y=0.75, giro=20)
posto(23.3, 25.65, 180)
add("cadeira_refinada", 23.3, 24.55, giro=0, **CAD)
# B · Espera junto à Recepção
add("sofa_salao", 15.05, 26.0, giro=90)
add("mesa_centro_salao", 16.35, 26.0)
add("revista_salao", 16.3, 25.95, y=0.445, giro=25)
add("cabideiro_salao", 14.8, 28.3)
add("costela_adao", 14.9, 30.0, giro=20, **VASO)
# C · Impressão e arquivo (encostado na parede norte, fora da passagem do Estúdio)
add("arquivo_baixo_salao", 20.45, 12.6, giro=0, sx=2.9)
add("impressora_salao", 23.1, 12.75, giro=0)
add("arquivo_baixo_salao", 25.0, 12.6, giro=0, sx=1.8)  # bancada auxiliar de papel (05 adaptado)
add("bandeja_papel_salao", 24.6, 12.6, y=0.78, giro=0)
add("caixa_suprimentos_salao", 25.45, 12.6, y=0.78, giro=-8)
add("espada_sao_jorge", 14.8, 12.8, giro=45, **VASO)
add("arma_parede", 17.5, 12 + 0.12, giro=0, rotulo="LutoGun", preco=1000)
# D · Operações: bancada curva (3 postos) e mesa em L (2 postos), gaveteiro separando
add("bancada_curva_salao", 21.75, 19.3, giro=0)
for (dx, dz, g) in [(-1.15, -0.27, 22), (0.0, -0.05, 0), (1.15, -0.27, -22)]:
    posto(round(21.75 + dx, 3), round(19.3 + dz, 3), g)
for (x, z) in [(20.6, 20.35), (21.75, 20.45), (22.9, 20.35)]:
    add("cadeira_refinada", x, z, giro=180, **CAD)
add("mesa_l_salao", 26.95, 18.85, giro=0, sx=1.28, sz=1.3)
posto(25.8, 18.7, 0)
posto(27.3, 18.7, 0)
for x in (25.8, 27.3):
    add("cadeira_refinada", x, 19.85, giro=180, **CAD)
add("arquivo_baixo_salao", 24.45, 21.0, giro=180, sx=1.5)
add("samambaia_refinada", 29.0, 21.2, giro=0, **VASO)
# E · Reunião envidraçada (2 vãos: oeste e sul)
VID = dict(cor="665175")
for (x, z, g, sx) in [(30.45, 18.1, 90, 1.0), (30.45, 21.375, 90, 0.875),          # oeste (vão z 19,1-20,5)
                      (31.45, 22.25, 0, 1.0), (35.25, 22.25, 0, 1.0),              # sul (vão x 32,45-34,25)
                      (31.45, 17.1, 0, 1.0), (33.45, 17.1, 0, 1.0), (35.35, 17.1, 0, 0.9),
                      (36.25, 18.1, 90, 1.0), (36.25, 20.1, 90, 1.0), (36.25, 21.675, 90, 0.575)]:
    add("painel_vidro", x, z, giro=g, sx=sx, **VID)
add("mesa_oval_salao", 33.3, 19.7)
add("bloco_salao", 33.3, 19.7, y=0.75, giro=12)
for (x, z, g) in [(32.25, 18.35, 0), (34.2, 18.35, 0), (32.25, 21.05, 180), (34.2, 21.05, 180), (35.3, 19.7, 270)]:
    add("cadeira_refinada", x, z, giro=g, **CAD)
add("quadro_branco_salao", 33.55, 17.2, giro=0)
add("lirio_paz", 35.7, 21.65, giro=70, **VASO)
# F · Projetos
add("bancada_alta_salao", 30.1, 25.6, giro=0)
add("amostras_salao", 28.1, 25.5, y=1.0)
add("prototipo_salao", 28.9, 25.5, y=1.0, giro=-10)
add("ficha_salao", 29.8, 25.55, y=1.0)
add("caixa_suprimentos_salao", 31.6, 25.5, y=1.0, giro=6)
for x in (28.25, 31.05):
    add("banqueta_salao", x, 26.95)
add("expositor_salao", 29.75, 27.75, giro=180, sx=1.35)
posto(29.2, 27.6, 0, y=0.74)                            # K: teclado do easter egg
add("objeto_cena", 29.2, 27.95, y=0.6, rotulo="segredo_teclado")   # secundária E2
add("armario_nichos", 33.45, 26.4, giro=270, sx=0.7, sy=0.8)
# G · Apoio perto do NOC e do Galpão
for z in (12.95, 13.95, 16.4):
    add("armario_alto_salao", 39.45, z, giro=270)
add("caixa_municao", 39.86, 15.25, giro=270)
add("carrinho_salao", 39.0, 26.2, giro=90)
add("caixa_carrinho_salao", 38.95, 25.85, y=0.5, giro=90)
add("caixa_carrinho_menta_salao", 39.0, 26.55, y=0.5, giro=90)
add("caixa_carrinho_salao", 39.0, 26.2, y=0.17, giro=95)
add("espada_sao_jorge", 39.6, 24.6, giro=10, **VASO)
add("costela_adao", 39.35, 31.1, giro=200, **VASO)
# H · Mural e acervo de rede (corredor oeste)
add("mural_turnos_salao", 14.12, 15.3, giro=90)
add("arquivo_baixo_salao", 14.95, 17.45, giro=90, sx=1.5)
for (z, cor) in [(16.95, "modem_salao"), (17.45, "modem_lilas_salao"), (17.95, "modem_salao")]:
    add(cor, 14.95, z, y=0.78, giro=90)
# perímetro sul: armários baixos entre as janelas (cobertura baixa) e vasos
add("arquivo_baixo_salao", 23.7, 31.4, giro=180, sx=1.6)
add("arquivo_baixo_salao", 32.15, 31.4, giro=180, sx=1.6)
add("lirio_paz", 24.95, 31.35, giro=130, **VASO)
add("samambaia_refinada", 30.95, 31.25, giro=40, **VASO)
# acessos: placa ao lado de cada porta e luz no alto (âmbar trancada, ciano aberta)
for (x, z, g, destino) in [(14.12, 25.0, 90, "Recepção"), (25.7, 12.12, 0, "Estúdio"),
                           (39.3, 12.12, 0, "NOC"), (39.88, 25.0, 270, "Galpão")]:
    add("placa_saida_salao", x, z, giro=g, rotulo=destino)
for (x, z, g) in [(14.12, 22.0, 90), (29.0, 12.12, 0), (36.0, 12.12, 0), (39.88, 22.0, 270)]:
    add("lampada_porta_salao", x, z, giro=g)

# ------------------------------------------------------------------ Recepção
# Etapa 3: balcão curvo virado para o sul, letreiro atrás (parede norte), entrada de vidro
# emparedada a oeste com a faixa de tapete até o balcão, espera no canto sudoeste.
add("balcao_curvo_recepcao", 9.5, 18.0, giro=0)          # 17 (convexo para o sul, 5 × 1,2 m)
add("livro_registro_recepcao", 9.5, 17.95, y=1.085, giro=8)  # 18 registro do plantão
objetivo(2, 9.5, 18.0, y=1.1)                           # 2: ler o registro
for x in (8.3, 10.7):
    add("monitor_refinado", x, 17.4, y=0.77, giro=180, cor="665175")
    add("teclado_refinado", x, 17.05, y=0.77, giro=180)
    add("cadeira_refinada", x, 16.2, giro=0, cor="A088AD")
add("letreiro_recepcao", 10.9, 12.12, giro=0, rotulo="Referência Digital")
add("porta_vidro", 0.12, 22.0, giro=90, sx=1.4, cor="665175")   # entrada principal emparedada
add("passadeira", 5.3, 22.0, giro=90, sz=9.8, cor="F0A8D0")      # da entrada até o balcão
add("piso_medalhao", 9.5, 25.6)
add("sofa_salao", 0.6, 29.5, giro=90)                    # espera (reusa 02, 03 e 04 do Salão)
add("mesa_centro_salao", 1.95, 29.5)
add("revista_salao", 1.9, 29.4, y=0.445, giro=-20)
add("cabideiro_salao", 0.6, 31.35)
for (planta, x, z, giro) in [("lirio_paz", 13.2, 12.8, 0), ("samambaia_refinada", 0.6, 12.8, 50), ("costela_adao", 3.0, 31.3, 100)]:
    add(planta, x, z, giro=giro, cor="B8E3F2")
add("arma_parede", 0.12, 14.5, giro=90, rotulo="EscoPTa", preco=1500)
add("kit_medico", 12.0, 31.86, giro=180)
for (x, z, g, destino) in [(2.6, 12.12, 0, "Copa"), (13.88, 25.0, 270, "Salão"), (2.6, 31.88, 180, "Pátio")]:
    add("placa_saida_salao", x, z, giro=g, rotulo=destino)
for (x, z, g) in [(6.0, 12.12, 0), (13.88, 22.0, 270), (6.0, 31.88, 180)]:
    add("lampada_porta_salao", x, z, giro=g)

# ------------------------------------------------------------------ Copa
# Etapa 3: copa amarela e quente. Bancada com pia e frigobar no norte, máquina do Café Coado no
# canto nordeste (luz vermelha/verde), geladeira 19 no oeste, mesa redonda 20 com 4 cadeiras sob
# 2 pendentes, armário do fusível 21 no sul (secundária A: fusível > máquina liga, depois do gerador).
add("armario_pia_copa", 3.5, 0.45, giro=0)
add("bancada_pia_copa", 3.5, 0.45, y=0.79, giro=0)
add("frigobar_copa", 5.6, 0.45, giro=0)
add("geladeira_copa", 0.47, 9.8, giro=90)
mx, mz = MESA_COPA
add("mesa_redonda_copa", mx, mz)
for (dx, dz, g, v) in [(0, -0.78, 0, 0), (0, 0.78, 180, 1), (-0.78, 0, 90, 2), (0.78, 0, 270, 3)]:
    add("cadeira_plastico_copa", mx + dx, mz + dz, giro=g, variante=v)
for dx in (-0.4, 0.4):
    add("pendente_copa", mx + dx, mz, alt=round(ALT - 2.8, 3))
add("maquina_cafe_copa", 12.6, 0.43, giro=0, rotulo="Café Coado", preco=2000)   # perk (etapa 2)
add("armario_fusivel_copa", 11.0, 11.88, giro=180)                               # 21: secundária A
add("arma_parede", 13.88, 10.5, giro=270, rotulo="Ping & Pong", preco=1250)
add("costela_adao", 0.6, 11.4, giro=60, cor="FFE7A8")
add("lirio_paz", 13.4, 2.6, giro=15, cor="FFE7A8")

# ------------------------------------------------------------------ Estúdio
# Etapa 3: espuma acústica lilás, luz baixa. A cabine de vidro (6 m de frente, porta de 1,2 m)
# fica encostada na parede sul com o Retransmissor 22 (passo 3 + Pack-a-Punch) e a placa NO AR 23
# atrás dele. A sala técnica olha para a cabine; o gravador de rolo 24 (secundária B) no leste.
CAB_X0, CAB_X1, CAB_Z = 16.0, 22.0, 7.6
for (cx, sx) in [(17.2, 1.2), (20.8, 1.2)]:                     # frente, vão de 1,2 m no meio
    add("painel_vidro", cx, CAB_Z, giro=0, sx=sx, cor="665175")
for x in (CAB_X0, CAB_X1):                                       # laterais até a parede sul (1 painel)
    add("painel_vidro", x, 9.8, giro=90, sx=2.2, cor="665175")
add("pack_a_punch", 19.0, 11.5, giro=180, preco=5000)    # 22 Retransmissor (3 estados de luz)
objetivo(3, 19.0, 10.6)                                   # 3: sintonizar
add("placa_no_ar_estudio", 19.0, 11.88, giro=180, rotulo="NO AR")
add("caixa_som_estudio", 16.6, 11.5, giro=180)
add("caixa_som_estudio", 21.4, 11.5, giro=180)
# sala técnica: mesa de som virada para a cabine
add("mesa_vidro", 19.0, 5.2, giro=180)
add("mesa_audio", 19.0, 5.05, y=0.77, giro=180)
add("microfone_mesa", 19.75, 4.95, y=0.77, giro=180)
for x in (18.25, 19.75):
    add("monitor_refinado", x, 5.55, y=0.77, giro=180)
for x in (18.4, 19.6):
    add("cadeira_couro", x, 3.9, giro=0)
add("caixa_som_estudio", 16.4, 0.45, giro=0)
add("caixa_som_estudio", 21.6, 0.45, giro=0)
add("gravador_rolo_estudio", 31.5, 10.6, giro=270)        # 24 secundária B (fita B)
add("objeto_cena", 31.0, 10.6, y=0.6, rotulo="segredo_fita")
add("bau_gato", 30.5, 1.0, giro=0)
add("arma_parede", 23.0, 0.12, giro=0, rotulo="Metralhaping", preco=2000)
add("espada_sao_jorge", 31.4, 11.4, giro=80, cor="D8CBFF")

# ------------------------------------------------------------------ vantagens (etapa 2): Roteadores da Bitonet
add("roteador_perk", 10.2, 31.45, giro=180, rotulo="Fibra Blindada", preco=2500)   # Recepção
add("roteador_perk", 62.9, 4.3, giro=270, rotulo="Ping Baixo", preco=3000)         # NOC
add("roteador_perk", 0.6, 44.0, giro=90, rotulo="Banda Larga", preco=2000)          # Pátio

# ------------------------------------------------------------------ Servidores / NOC
# Etapa 3 (concept 01-concept-noc.png): corredor de racks verdes com base iluminada, floreiras de
# cobertura no meio, canos de cobre com luz verde no teto, o gerador amarelo no fundo (leste) com a
# janela-radar ao lado, a mesa do NOC e o canto de descanso com sofá verde (oeste).
for (z, g) in [(3.0, 0), (8.5, 180)]:
    for cx in (37.0, 50.0):
        add("rack_servidor_fileira", cx, z, giro=g)
    add("floreira_noc", 43.5, z, giro=g)                # 27 floreira (cobertura baixa)
for k in range(15):                                      # 25 canos de cobre no teto
    add("cano_cobre_noc", 34.0 + k * 2.0, 5.75, alt=round(ALT - 2.8, 3))
add("gerador_noc", 62.9, 9.6, giro=270)                  # gerador grande (amarelo, zebrado)
objetivo(4, 61.1, 9.6)                                   # 4: religar o gerador
add("janela_radar_noc", 63.88, 2.6, giro=270)            # 26 radar
add("mesa_l_salao", 59.0, 1.0, giro=0, sx=1.2)
posto(58.45, 0.75, 0)
posto(59.55, 0.75, 0)
add("objeto_cena", 59.0, 0.95, y=0.6, rotulo="segredo_log")      # secundária B: log do console
add("armario_manutencao_noc", 36.6, 0.12, giro=0)        # secundária B: portinhola atrás do descanso
add("cadeira_refinada", 59.0, 1.95, giro=180, cor="9DCFB4")
add("espada_sao_jorge", 61.4, 0.6, giro=30, cor="E2CFF2")
add("video_wall_noc", 44.0, 0.15, giro=0)
add("sofa_salao", 34.4, 0.6, giro=0, cor="9DBFA4")       # canto de descanso
add("mesa_centro_salao", 34.4, 1.75)
add("samambaia_refinada", 32.6, 0.6, giro=110, cor="E2CFF2")
add("caixa_municao", 57.0, 11.88, giro=180)

# ------------------------------------------------------------------ Galpão
# Etapa 3 (concept 02-concept-galpao.png): corredor central marcado em amarelo do NOC (norte) até o
# portão de enrolar 28 (sul, para o Pátio). Paletes com caixas 29 dos dois lados são as coberturas
# da luta com o Encarregado; empilhadeira rosa 30, exaustor 31, canto de manutenção no noroeste.
# O passo 5 começa no meio do corredor e vai para onde o Encarregado cair (módulo 32, missao.gd).
for x in (51.6, 56.4):                                   # faixas do corredor central
    add("faixa_chao_galpao", x, 22.0, giro=90, sx=19.0)
for (x, z) in [(51.3, 12.3), (56.7, 12.3), (51.3, 31.7), (56.7, 31.7)]:
    add("pilar_zebra_galpao", x, z)
PILHAS = [
    ("caixas_palete_lona", 44.6, 15.6, 10), ("caixas_palete_media", 47.4, 16.3, -8), ("caixas_palete_baixa", 49.0, 18.2, 25),
    ("caixas_palete_alta", 44.8, 27.8, -5), ("caixas_palete_baixa", 47.6, 27.0, 12), ("caixas_palete_media", 46.2, 29.9, 90),
    ("caixas_palete_lona", 59.2, 15.8, -12), ("caixas_palete_media", 61.6, 16.4, 5), ("caixas_palete_baixa", 59.0, 18.6, 80),
    ("caixas_palete_alta", 59.2, 27.6, 8), ("caixas_palete_baixa", 58.8, 29.9, -20),
]
for (pid, x, z, g) in PILHAS:                           # 29: coberturas do chefe
    add(pid, x, z, giro=g)
add("empilhadeira_galpao", 62.2, 27.6, giro=180)         # 30
add("portao_enrolar_galpao", 54.0, 31.62, giro=180)      # 28: portão do Pátio (sobe com a porta)
add("exaustor_galpao", 63.88, 30.0, giro=270)            # 31
add("exaustor_galpao", 40.12, 15.0, giro=90)
objetivo(5, 54.0, 22.0)                                 # 5: Encarregado / módulo
add("estante_latas", 63.6, 17.6, giro=270)
add("bancada_marceneiro", 42.5, 13.4, giro=0)
add("painel_ferramentas", 42.5, 12.12, giro=0)
add("caixote_madeira", 40.7, 13.0, giro=15)
add("arma_parede", 40.12, 28.0, giro=90, rotulo="BIATRIX", preco=4000)
for i in range(3):
    for j in range(3):
        add("luz_galpao", 40 + (i + 0.5) * 8, 12 + (j + 0.5) * 20 / 3, alt=round(ALT_GALPAO - 2.8, 3), variante=2)
for j in range(4):
    add("trelica_galpao", 52, 14.5 + j * 5, alt=round(ALT_GALPAO - 2.8, 3), sx=24 / 22)
add("laje", 52, 22, y=ALT_GALPAO + 0.2, sx=12, sz=10, textura="ct_piso_madeira", cor="F6E0CC")

# ------------------------------------------------------------------ Pátio
# Etapa 3: pátio externo ao entardecer. É o estacionamento da firma (24/12, pedido do Jobiss): calçada junto
# da fachada, rua de mão dupla em volta de dois canteiros com coqueiros (a cobertura contornável do meio),
# vagas pintadas com os carros alinhados no muro sul, carga e descarga na frente do portão do Galpão e a
# equipe de rua puxando fibra num bueiro, com os faróis acesos. Muro em L esconde o portão da Arena (36).
# Livres: a frente das janelas (sul x = 14, 32, 47; oeste z = 40, 50; fachada x = 18, 27, 36, 44, 61,5).
add("calcada_patio", 25.0, 33.0, sx=25.0)                # x 0 a 50
add("calcada_patio", 59.0, 33.0, sx=2.0)
add("calcada_patio", 0.9, 43.4, giro=90, sx=9.4)         # oeste, z 34 a 52,8
add("toldo_patio", 6.0, 32.12, y=2.95)
add("banco_patio", 13.0, 32.65)
add("banco_patio", 31.5, 32.65)
for (x, z) in [(10.6, 32.95), (15.2, 32.95), (33.9, 32.95), (40.6, 32.95)]:
    add("arbusto_patio", x, z, giro=(x * 37) % 360)
# canteiros do meio
for x in (19.5, 33.0):
    add("canteiro_patio", x, 43.6)
    add("coqueiro_patio", x, 43.6, y=0.25, giro=(20 if x < 25 else 200))
add("coqueiro_patio", 16.9, 43.55, y=0.25, giro=130)
add("coqueiro_patio", 35.6, 43.65, y=0.25, giro=300)
add("placa_pare_patio", 37.4, 43.6, giro=90)
# mão da rua: norte vai para oeste, sul vai para leste
for x in (45.0, 27.0, 12.0):
    add("pintura_seta", x, 38.6, giro=90)
for x in (15.0, 27.5, 43.0):
    add("pintura_seta", x, 48.2, giro=270)
for k in range(4):                                       # eixo amarelo entre os canteiros
    add("pintura_linha_amarela", 24.4 + k * 1.3, 43.6, giro=90, sz=0.8)
add("pintura_faixa", 6.0, 35.9)                          # da porta da Recepção
add("pintura_faixa", 32.0, 52.6, sx=1.0, sz=1.2)
# vagas no muro sul: (primeira linha, quantas vagas)
VAGA = 2.7
for (x0, n) in [(17.0, 5), (34.4, 4), (49.4, 4)]:
    for k in range(n + 1):
        add("pintura_linha", x0 + k * VAGA, 53.3, sz=5.0)
    for k in range(n):
        add("batente_patio", x0 + (k + 0.5) * VAGA, 55.6)
for (x, z, peca, g, v) in [
        (18.35, 53.55, "carro_hatch", 180, 6), (23.75, 52.75, "caminhonete_madeira", 180, 0),
        (26.45, 53.5, "carro_hatch", 0, 2), (35.75, 53.55, "carro_hatch", 180, 4),
        (41.15, 53.5, "carro_hatch_escada", 180, 0), (50.75, 53.55, "carro_hatch", 0, 5),
        (56.15, 53.5, "carro_hatch", 180, 1)]:
    add(peca, x, z, giro=g, variante=v)
for (x, z) in [(21.05, 53.4), (38.45, 52.9), (53.45, 53.7)]:
    add("pintura_oleo", x, z, giro=(x * 53) % 360)
add("placa_vaga_patio", 30.7, 55.7, giro=180)
add("placa_vaga_patio", 45.4, 55.7, giro=180)
# carga e descarga na frente do portão do Galpão
add("pintura_zebrado", 54.0, 36.6)
add("pintura_carga", 54.0, 39.3)
add("placa_carga_patio", 58.1, 33.55)
for (x, z, h) in [(58.6, 35.2, 1.4), (58.6, 36.6, 1.0)]:
    add("paletes_pilha", x, z, giro=90, sy=h)
add("caixas_palete_lona", 58.7, 38.4, giro=8)
# a equipe de rua: carro com os faróis no bueiro aberto, bobina, cones e barreiras (34)
add("carro_servico", 45.2, 43.6, giro=90, variante=0)
add("pintura_bueiro", 50.6, 43.6, y=0.002)
for (x, z) in [(49.4, 42.5), (51.8, 42.6), (49.5, 44.8), (51.9, 44.7), (47.9, 45.3), (39.2, 51.0), (37.7, 51.1)]:
    add("cone_patio", x, z)
add("bobina_patio", 54.6, 43.8, giro=75)
add("bobina_patio", 62.4, 53.4, giro=20)
add("barreira_zebra", 53.2, 41.7, giro=4)
add("barreira_zebra", 53.0, 45.9, giro=-6)
add("barreira_zebra", 57.6, 44.6, giro=84)
# muro em L: esconde o portão da Arena de quem sai do Galpão
add("parede", 61.0, 37.1, giro=90, sx=9.8 / 2, sy=ALT_MURO / 3, sz=0.3 / 0.2, textura="ct_parede_reboco", cor="DDD6EE")
add("parede", 59.5, 42.0, sx=3.0 / 2, sy=ALT_MURO / 3, sz=0.3 / 0.2, textura="ct_parede_reboco", cor="DDD6EE")
add("portao_arena_patio", 63.7, 36.0, giro=270)          # 36 portão da Arena + encaixe do módulo
objetivo(6, 62.9, 33.75, y=1.0)                          # 6: instalar o módulo
# canto oeste: caçamba (35) com barreiras em volta e o Baú do gato
add("cacamba_patio", 4.6, 54.4, giro=0)
add("barreira_zebra", 7.6, 53.6, giro=90)
add("barreira_zebra", 11.6, 41.6, giro=70)
add("arbusto_patio", 11.2, 55.1, giro=40)
add("arbusto_patio", 9.9, 55.2, giro=150)
for (x, z, g) in [(9.0, 34.4, 0), (22.4, 55.5, 180), (45.2, 55.5, 180), (49.0, 34.4, 0), (1.5, 45.4, 90),
                  (22.6, 43.9, 0), (36.4, 43.3, 180), (60.6, 47.2, 270), (60.2, 39.8, 270)]:
    add("poste_luz_patio", x, z, giro=g)                 # 33
# asfalto gasto
for (x, z, g) in [(12.5, 45.5, 20), (41.0, 36.6, 190), (57.0, 49.0, 100), (25.5, 50.4, 310)]:
    add("pintura_trinca", x, z, giro=g)
for (x, z, g) in [(20.5, 36.6, 5), (33.5, 48.6, 92), (8.6, 47.6, 80)]:
    add("pintura_remendo", x, z, giro=g)
for (x, z, g) in [(16.8, 40.9, 10), (39.3, 47.0, 170), (58.6, 51.2, 60), (4.6, 49.2, 100)]:
    add("pintura_poca", x, z, giro=g, y=0.003)
add("pintura_bueiro", 30.3, 37.2)
add("pintura_oleo", 47.5, 40.6, giro=70)
for k, (x, z) in enumerate([(4.2, 35.2), (5.0, 36.2), (5.6, 37.3), (6.6, 38.1), (7.4, 39.2), (8.4, 39.9), (9.2, 41.0), (10.0, 41.6)]):
    add("pegada_gato", x, z, giro=(35 if k % 2 == 0 else 55), cor="8E6FB0")
add("bau_gato", 10.5, 42.6, giro=180)
add("kit_medico", 0.12, 46.0, giro=90)
add("caixa_municao", 63.88, 47.0, giro=270)
# faixa de céu em volta das áreas abertas (Pátio, Arena e Retorno), 18 m para fora do muro
CEU = [(-2.5, 74, 180, 0.96875), (28.5, 74, 180, 0.96875), (59.5, 74, 180, 0.96875), (90.5, 74, 180, 0.96875),
       (-18, 35, 90, 0.8125), (-18, 61, 90, 0.8125),
       (106, 7.333, 270, 0.8333), (106, 34, 270, 0.8333), (106, 60.667, 270, 0.8333),
       (42.667, -6, 0, 0.7917), (68, -6, 0, 0.7917), (93.333, -6, 0, 0.7917)]
for (x, z, g, sx) in CEU:
    add("faixa_ceu", x, z, giro=g, sx=sx)

# ------------------------------------------------------------------ Arena das Antenas
# Etapa 3 (concept 03-concept-antenas.png): anel amarelo pintado no chão com o pedestal do Nó
# Fantasma no meio (brilho ciano que pulsa), barreiras zebradas 34 em arco, relés 39 R1 (amarelo,
# oeste) e R2 (verde, leste) virados para o centro, casa de máquinas 40 com porta dupla verde na
# saída para o Retorno, alambrado 37 em cima do muro norte e leste, arandelas quentes no muro,
# floreiras 27 e duas torres de antena 38 fora da área (a luz do topo acende no passo 6).
add("anel_arena", 76.0, 27.0)
add("pedestal_no_fantasma", 76.0, 27.0)
objetivo(7, 76.0, 27.0, y=1.4)                          # 7: Nó Fantasma
for (ang) in (20, 70, 110, 160, 200, 250, 290, 340):     # 34 barreiras em arco
    a = math.radians(ang)
    add("barreira_zebra", 76.0 + 7.0 * math.cos(a), 27.0 + 7.0 * math.sin(a), giro=(90 - ang) % 360)
add("rele_arena", 68.0, 31.0, giro=90)                   # 39 relé R1 (amarelo), virado para o centro
add("rele_arena", 84.0, 21.0, giro=270, variante=1)      # 39 relé R2 (verde)
add("casa_maquinas_arena", 78.0, 40.0, giro=180)         # 40: porta dupla para o Retorno
for k in range(14):                                      # 37 alambrado em cima do muro leste
    add("alambrado_arena", 87.95, 13.0 + k * 2, y=ALT_MURO, giro=90)
for k in range(12):                                      # e do muro norte
    add("alambrado_arena", 65.0 + k * 2, 12.05, y=ALT_MURO)
for z in (16.0, 26.0, 37.0):
    add("arandela_arena", 87.9, z, giro=270)
for x in (70.0, 82.0):
    add("arandela_arena", x, 12.1, giro=0)
add("floreira_noc", 86.2, 13.6, giro=0)
add("floreira_noc", 70.0, 38.6, giro=0)
add("floreira_noc", 65.6, 28.5, giro=90)
add("torre_antena", 80.0, 4.0, giro=15)                  # 38: fora da área, atrás do muro norte
add("torre_antena", 97.0, 30.0, giro=-10)                # e atrás do muro leste
add("caixa_municao", 64.12, 15.0, giro=90)
add("kit_medico", 85.05, 39.88, giro=180)

# ------------------------------------------------------------------ Vestíbulo de Retorno
# Etapa 3: hall menta "arrumado". Elevador 41 na parede sul (portas abrem quando ele chega),
# painel de chamada 42 ao lado (botão e contador de 90 s; é o objeto do passo 8), bancos de espera,
# faixa de tapete até o elevador e vasos.
add("elevador_retorno", 78.0, 55.9, giro=180)            # 41
add("painel_chamada_retorno", 80.5, 55.9, giro=180)      # 42
objetivo(8, 80.5, 55.75, y=1.2)                          # 8: chamar o elevador (exfil)
add("passadeira", 78.0, 50.4, sx=1.7, sz=7.0, cor="A8E8CC")
add("banco_espera_retorno", 70.0, 47.0, giro=90)
add("banco_espera_retorno", 86.0, 47.0, giro=270)
add("kit_medico", 65.5, 55.86, giro=180)
add("costela_adao", 65, 41, giro=0, cor="9ED9BF")
add("samambaia_refinada", 87, 41, giro=75, cor="9ED9BF")
add("lirio_paz", 75.2, 55.3, giro=160, cor="9ED9BF")

# ------------------------------------------------------------------ balanceamento (etapa 5)
# Munição perto das lutas do fim: da onda 7 em diante um pente+reserva não fecha uma onda, então
# cada área de luta tem arma na parede (munição pela metade do preço) ou caixa de munição.
add("arma_parede", 49.0, 0.12, giro=0, rotulo="Katana Fibra", preco=1750)        # NOC
add("arma_parede", 47.5, 32.12, giro=0, rotulo="Metralhaping", preco=2000)       # Pátio (fachada do Galpão)
add("arma_parede", 64.12, 47.0, giro=90, rotulo="LutoGun", preco=1000)           # Retorno (defesa do elevador)
add("caixa_municao", 63.86, 25.0, giro=270)                                        # Galpão (Encarregado)
add("caixa_municao", 87.86, 53.0, giro=270)                                        # Retorno

# ------------------------------------------------------------------ placas de direção (etapa 5)
# Placa (rótulo = para onde a porta leva) e luz âmbar/ciano em cada lado de cada porta que ainda
# não tem. A placa vai na ponta da porta que estiver mais livre. Muro baixo (Pátio x Arena) não leva.
NOME_PLACA = {"Início": "Salão", "Servidores": "NOC"}
EXTERNAS = {"Pátio", "Arena"}


def zona_em(x, z):
    for d in ZONAS.values():
        zx, zz, w, h = d["r"]
        if zx < x < zx + w and zz < z < zz + h:
            return d["nome"]
    return None


def livre(x, z, raio):
    return min((abs(q["x"] - x) + abs(q["z"] - z) for q in pecas if q["id"] != "objeto_cena"), default=99) > raio


_ja = [(q["x"], q["z"]) for q in pecas if q["id"] == "placa_saida_salao"]
for (p1, p2, _zona) in PORTAS:
    (x1, z1), (x2, z2) = p1, p2
    ao_longo = (1, 0) if z1 == z2 else (0, 1)
    normal = (0, 1) if z1 == z2 else (1, 0)
    cx, cz = (x1 + x2) / 2, (z1 + z2) / 2
    for lado in (1, -1):
        aqui = zona_em(cx + normal[0] * lado * 0.5, cz + normal[1] * lado * 0.5)
        la = zona_em(cx - normal[0] * lado * 0.5, cz - normal[1] * lado * 0.5)
        if aqui is None or la is None or (aqui in EXTERNAS and la in EXTERNAS):
            continue
        dentro = 0.12 * lado
        if aqui == "Arena" and any(q["id"] == "casa_maquinas_arena" and abs(q["x"] - cx) + abs(q["z"] - cz) < 2.0 for q in pecas):
            continue  # a casa de máquinas já é a porta (e cobre a parede dos lados)
        if any(abs(px - cx) + abs(pz - cz) < 4.0 and ((px - cx) * normal[0] + (pz - cz) * normal[1]) * lado > 0
               for (px, pz) in _ja):
            continue  # Salão e Recepção já têm
        # giro: 0 olha +z, 180 -z, 90 +x, 270 -x
        giro = (0 if lado > 0 else 180) if z1 == z2 else (90 if lado > 0 else 270)
        opcoes = []
        for meio in (3.0, 3.9):
            for ponta in (-1, 1):
                px = cx + ao_longo[0] * ponta * meio + normal[0] * dentro
                pz = cz + ao_longo[1] * ponta * meio + normal[1] * dentro
                opcoes.append((not livre(px + normal[0] * lado * 0.4, pz + normal[1] * lado * 0.4, 0.9), meio, ponta, px, pz))
        opcoes.sort()
        _, _, _, px, pz = opcoes[0]
        add("placa_saida_salao", round(px, 2), round(pz, 2), giro=giro, rotulo=NOME_PLACA.get(la, la))
        if aqui not in EXTERNAS:
            add("lampada_porta_salao", round(cx + normal[0] * dentro, 2), round(cz + normal[1] * dentro, 2), giro=giro)
        _ja.append((cx + normal[0] * dentro, cz + normal[1] * dentro))

# ------------------------------------------------------------------ Caixa da Bitonet em mais lugares (18/12)
# Pedido do Jobiss: mais lugares para a caixa. Um baú encostado na parede de cada área (o lugar
# mais livre, longe de portas e cantos); a Caixa da Bitonet sorteia em qual está ativa.
def _lugar_bau(zona_nome):
    zx, zz, w, h = next(d["r"] for d in ZONAS.values() if d["nome"] == zona_nome)
    portas = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for (a, b, _z) in PORTAS]
    melhor = None
    for lado, giro in (("n", 0), ("s", 180), ("o", 90), ("l", 270)):
        comp = w if lado in "ns" else h
        k = 2.0
        while k <= comp - 2.0:
            if lado == "n":
                x, z = zx + k, zz + 0.55
            elif lado == "s":
                x, z = zx + k, zz + h - 0.55
            elif lado == "o":
                x, z = zx + 0.55, zz + k
            else:
                x, z = zx + w - 0.55, zz + k
            k += 0.5
            if min((abs(px - x) + abs(pz - z) for px, pz in portas), default=99) < 3.0:
                continue
            if min((abs(jx - x) + abs(jz - z) for (jx, jz, _n, _zj) in JANELAS), default=99) < 4.2:
                continue  # janela com barricada: os zumbis entram por ali
            folga = min((abs(q["x"] - x) + abs(q["z"] - z) for q in pecas
                         if q["id"] not in ("objeto_cena", "marcador_zona", "ponto_nascimento") and not q["id"].startswith("luz")
                         and q["id"] not in ("chao", "laje", "teto", "piso")), default=99)
            if melhor is None or folga > melhor[0]:
                melhor = (folga, x, z, giro)
    return melhor


for _nome in ("Recepção", "Copa", "Início", "Servidores", "Galpão", "Arena", "Retorno"):
    _l = _lugar_bau(_nome)
    if _l:
        add("bau_gato", round(_l[1], 2), round(_l[2], 2), giro=_l[3])
        print("bau_gato", _nome, _l)

# ------------------------------------------------------------------ detalhes dos cômodos (29/12)
# Pedido do Jobiss: repassar os cômodos com pequenas melhorias visuais. Tudo fica na parede ou deitado
# no piso (sem colisão), menos a máquina de lanche do Retorno: os caminhos não mudam.
# Fica no fim do arquivo para não mudar as escolhas automáticas de lugar (placas e baús) ali em cima.
for q in pecas:   # a placa da Arena foi ajustada à mão no Montador
    if q["id"] == "placa_saida_salao" and q["x"] == 63.88 and q["z"] == 25.9:
        q["z"] = 25.0
N, S, O, L = 0, 180, 90, 270     # parede em que a peça encosta: norte, sul, oeste, leste
PELE = 0.12
NA_PAREDE = [
    # Salão
    ("quadro_kanban", 21.6, 12, N), ("quadro_relogio", 23.9, 12, N), ("cartaz_roteador", 32.2, 12, N),
    ("cartaz_fibra", 14, 13.6, O), ("quadro_paisagem", 14, 18.4, O), ("quadro_abstrato", 14, 27.0, O),
    ("cartaz_show", 21.2, 32, S), ("quadro_dias_sem_cair", 23.4, 32, S), ("quadro_paisagem", 32.0, 32, S),
    ("cartaz_caneca", 33.4, 32, S), ("quadro_extintor", 40, 27.4, L), ("quadro_abstrato", 40, 18.2, L),
    # Recepção
    ("quadro_mural_cidade", 14, 15.6, L), ("quadro_relogio", 13.3, 12, N), ("cartaz_fibra", 0, 19.3, O),
    ("quadro_paisagem", 0, 29.5, O), ("quadro_abstrato", 14, 29.4, L), ("quadro_extintor", 14, 30.6, L),
    ("cartaz_funcionario", 1.4, 32, S),
    # Copa
    ("armario_aereo_copa", 3.5, 0, N), ("cartaz_caneca", 5.6, 0, N), ("quadro_cardapio", 7.4, 0, N),
    ("quadro_paisagem", 0, 3.2, O), ("quadro_relogio", 14, 3.2, L), ("cartaz_funcionario", 1.4, 12, S),
    ("quadro_extintor", 14, 1.5, L),
    # Estúdio
    ("quadro_disco_ouro", 24.6, 12, S), ("quadro_disco_ouro", 23.8, 12, S), ("quadro_disco_ouro", 23.0, 12, S),
    ("violao", 24.4, 0, N), ("guitarra", 25.1, 0, N), ("cartaz_show", 21.0, 0, N), ("cartaz_modem", 17.0, 0, N),
    ("cartaz_modem", 32, 2.9, L), ("cartaz_show", 14, 10.4, O), ("quadro_relogio", 14, 1.4, O), ("quadro_extintor", 32, 1.8, L),
    # NOC
    ("quadro_topologia", 45.0, 12, S), ("quadro_disjuntores", 48.2, 12, S), ("quadro_disjuntores", 49.1, 12, S),
    ("quadro_extintor", 42.4, 12, S), ("quadro_dias_sem_cair", 59.2, 0, N), ("quadro_relogio", 60.6, 0, N),
    ("cartaz_roteador", 38.0, 0, N), ("cartaz_modem", 32, 10.8, O), ("quadro_disjuntores", 60.6, 12, S),
    # Galpão
    ("letreiro_galpao", 54.0, 12, N), ("letreiro_bitonet", 40, 22.0, O), ("letreiro_connect", 64, 22.0, L),
    ("cartaz_capacete", 48.8, 12, N), ("quadro_extintor", 57.8, 12, N), ("quadro_disjuntores", 61.0, 12, N),
    ("cartaz_capacete", 64, 26.6, L), ("quadro_extintor", 48.9, 32, S), ("quadro_dias_sem_cair", 47.4, 32, S),
    # Retorno
    ("quadro_mural_estrada", 70.0, 40, N), ("quadro_mapa_predio", 82.6, 56, S), ("cartaz_volte", 74.0, 56, S),
    ("cartaz_fibra", 73.0, 56, S), ("quadro_relogio", 82.4, 40, N), ("quadro_paisagem", 88, 44.0, L),
    ("quadro_abstrato", 64, 44.0, O), ("quadro_extintor", 88, 50.6, L), ("cartaz_roteador", 67.0, 56, S),
]
for (pid, x, z, g) in NA_PAREDE:
    nx, nz = {N: (0, 1), S: (0, -1), O: (1, 0), L: (-1, 0)}[g]
    add(pid, x + nx * PELE, z + nz * PELE, giro=g)
NO_PISO = [
    ("piso_tapete_ladrilho", MESA_COPA[0], MESA_COPA[1], 0), ("piso_medalhao", 73.6, 48.4, 0),
    ("piso_tapete_vinil", 19.0, 4.4, 0), ("piso_tapete_geometrico", 27.6, 5.6, 0),
    ("piso_zebra_moldura", 62.0, 9.6, 90),
    ("piso_vaga", 44.6, 15.6, 10), ("piso_vaga", 44.8, 27.8, -5), ("piso_vaga", 59.2, 15.8, -12), ("piso_vaga", 59.2, 27.6, 8),
    ("piso_doca", 54.0, 28.6, 180), ("piso_pneu", 54.4, 25.0, 85), ("piso_pneu", 59.6, 23.6, 12), ("piso_pneu", 47.0, 22.2, 170),
    ("piso_mancha", 43.0, 24.8, 0), ("piso_mancha", 57.9, 20.6, 90), ("piso_mancha", 48.8, 14.2, 200),
]
for (pid, x, z, g) in NO_PISO:
    add(pid, x, z, giro=g)
for k in range(13):      # NOC: a canaleta de cabos corre no meio do corredor, embaixo dos canos
    add("piso_grelha", 34.0 + k * 2.0, 5.75)
for k in range(9):       # e a guia verde leva até o gerador, pela frente das portas do sul
    add("piso_guia", 40.0 + k * 2.0, 10.9)
add("maquina_lanche", 73.4, 40.56)
add("espada_sao_jorge", 66.0, 40.6, giro=30, cor="9ED9BF")
add("lirio_paz", 81.8, 55.3, giro=70, cor="9ED9BF")

mapa = {"versao": 2, "ambientacao": "ps1_pastel", "pecas": pecas}
saida = os.path.join(os.path.dirname(__file__), "..", "mapas", "terreo_expandido.json")
with open(saida, "w", encoding="utf-8") as f:
    json.dump(mapa, f, ensure_ascii=False, indent=1)
print("peças:", len(pecas), "->", os.path.normpath(saida))
