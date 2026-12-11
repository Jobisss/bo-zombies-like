"""Salas novas no térreo (2026-12-11), feitas só com peças que já existem no catálogo.
Ficam embaixo do 1º andar, ao sul da sala do térreo (área "Térreo"): almoxarifado, copa, corredor,
sala dos servidores e banheiro. Idempotente.
python3 tests/_salas_terreo.py mapas/sala1_referencia_otimizada.json
"""
import json, math, sys

caminho = sys.argv[1]
mapa = json.load(open(caminho, encoding="utf-8"))
pecas = mapa["pecas"]
if any(d["id"] == "laje" and d.get("textura") == "ps1_ladrilho_hidraulico" and d["y"] < 1.0 for d in pecas):
    print("já feito"); sys.exit(0)

PISO = 0.3      # topo do piso do térreo
PE = 0.15       # pé das paredes do térreo
AREA = "Térreo"


def peca(id, x, y, z, **k):
    d = {"id": id, "x": round(x, 4), "y": round(y, 4), "z": round(z, 4), "giro": 0.0, "rot": 0, "variante": 0,
         "preco": 0, "rotulo": "", "sx": 1.0, "sy": 1.0, "sz": 1.0, "cor": "", "textura": "", "degraus": 12}
    d.update(k)
    d["giro"] = float(d["giro"]) % 360.0
    d["rot"] = int(round(d["giro"] / 90.0)) % 4
    return d


# --- tetos que já existem em cima (pisos do 1º andar): [x0, x1, z0, z1, fundo]
tetos = []
for d in pecas:
    if d["id"] == "chao" and 2.9 <= d["y"] < 3.3:
        a = math.radians(d["giro"])
        hx, hz = d["sx"], d["sz"]  # meia medida (peça 2×2)
        ex = abs(math.cos(a)) * hx + abs(math.sin(a)) * hz
        ez = abs(math.sin(a)) * hx + abs(math.cos(a)) * hz
        tetos.append([d["x"] - ex, d["x"] + ex, d["z"] - ez, d["z"] + ez, d["y"]])
TETO_NOVO = 3.0
Z_LAJE = -24.85   # ao norte disso não tem piso do 1º andar em cima: laje nova
tetos.append([-15.2, -9.9, -28.95, Z_LAJE, TETO_NOVO])
tetos.append([-7.51, -0.5, -28.95, Z_LAJE, TETO_NOVO])


def teto_em(x, z):
    r = [t[4] for t in tetos if t[0] - 0.01 <= x <= t[1] + 0.01 and t[2] - 0.01 <= z <= t[3] + 0.01]
    return min(r) if r else TETO_NOVO


def teto_linha(x0, z0, x1, z1):
    n = 24
    return min(teto_em(x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n) for i in range(n + 1))


novas = []
TEX_PAREDE = "ps1_reboco"


def parede(x0, z0, x1, z1, porta=None, tex=TEX_PAREDE, fino=False, tipo="porta"):
    """Parede reta de (x0,z0) a (x1,z1). porta = posição (x ou z) do centro da porta."""
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    comp = math.hypot(x1 - x0, z1 - z0)
    giro = 0.0 if abs(z1 - z0) < 1e-6 else 90.0
    topo = teto_linha(x0, z0, x1, z1)
    d = peca("parede", cx, PE, cz, giro=giro, sx=comp / 2, sy=(topo - PE) / 3.0, sz=0.1 if fino else 1.0, textura=tex)
    if porta is not None:
        # com giro 90 o x local da parede aponta para -z do mundo
        off = (porta - cx) if giro == 0.0 else -(porta - cz)
        d.update({"ab_tipo": tipo, "ab_w": 0.9, "ab_h": 2.1, "ab_off": round(off, 4), "ab_y": 0.0})
    novas.append(d)
    return d


def piso(x0, x1, z0, z1, tex):
    novas.append(peca("laje", (x0 + x1) / 2, PISO, (z0 + z1) / 2, sx=(x1 - x0) / 2, sz=(z1 - z0) / 2, textura=tex))


def luz(x, z):
    novas.append(peca("luz_quadrada", x, PISO, z, alt=round(teto_em(x, z) - 2.8 - PISO, 3)))


FRENTE = {0.0: (0, 1), 90.0: (1, 0), 180.0: (0, -1), 270.0: (-1, 0)}
FUNDO = {}  # metade de trás de cada peça (aabb.min.z do catálogo, com sinal trocado)
FUNDO.update({"estante_latas": 0.2, "armario_nichos": 0.21, "rack_servidor": 0.48, "rack_servidor_aberto": 0.48,
              "vaso_sanitario": 0.34, "bancada_banheiro": 0.283, "mesa_vidro": 0.35, "frigobar_copa": 0.264,
              "armario_inacabado": 0.25, "balcao_armario": 0.33, "gaveteiro_copa": 0.31})


def encostado(id, x, z, giro, face, **k):
    """Peça com as costas na face de parede 'face' (x ou z da face), virada para 'giro'."""
    fx, fz = FRENTE[giro]
    f = FUNDO.get(id, 0.0) * k.get("sz", 1.0)
    if fx:
        x = face + fx * f
    else:
        z = face + fz * f
    novas.append(peca(id, x, k.pop("y", PISO), z, giro=giro, **k))


def na_parede(id, x, z, giro, face, fundo, alt=0.0):
    """Peça de parede (ar-condicionado, painel...): origem = face + frente × (-fundo)."""
    fx, fz = FRENTE[giro]
    if fx:
        x = face - fx * fundo
    else:
        z = face - fz * fundo
    novas.append(peca(id, x, PISO, z, giro=giro, alt=alt))


# ================================================================ parede norte (a da sala do térreo)
# A parede 374 (x -15..2) vira 3: almoxarifado | porta paga da escada | copa.
velha = [d for d in pecas if d["id"] == "parede" and abs(d["x"] + 6.5) < 0.01 and abs(d["z"] + 28.905) < 0.01
         and abs(d["sx"] - 8.5) < 0.01]
assert len(velha) == 1, "parede norte do térreo não achada"
v = velha[0]
pecas.remove(v)
Z_N = v["z"]
base = {k: v[k] for k in v if k not in ("x", "sx", "ab_off", "ab_tipo", "ab_w", "ab_h", "ab_y")}
for x0, x1, porta in ((-15.0, -10.0, -13.6), (-10.0, -7.41, -8.6), (-7.41, 2.0, -6.8)):
    d = dict(base)
    d.update({"x": round((x0 + x1) / 2, 4), "sx": round((x1 - x0) / 2, 4), "ab_tipo": "porta", "ab_w": 0.9,
              "ab_h": 2.1, "ab_off": round(porta - (x0 + x1) / 2, 4), "ab_y": 0.0})
    novas.append(d)

# ================================================================ pisos e tetos
piso(-15.1, -10.0, -28.91, -20.0, "ps1_cimento_batido")       # almoxarifado
piso(-7.41, -0.6, -28.91, -20.0, "ps1_ladrilho_hidraulico")   # copa
piso(-10.0, -7.41, -24.45, -20.0, "ps1_piso_xadrez")          # recanto atrás da escada
piso(-15.1, -0.6, -20.0, -17.0, "ps1_piso_xadrez")            # corredor
piso(-15.1, -7.0, -17.0, -9.0, "ps1_cimento_queimado")        # servidores
piso(-7.0, -0.6, -17.0, -9.0, "ps1_azulejo_branco")           # banheiro
for x0, x1 in ((-15.2, -9.9), (-7.51, -0.5)):
    novas.append(peca("laje", (x0 + x1) / 2, TETO_NOVO + 0.2, (-28.95 + Z_LAJE) / 2, sx=(x1 - x0) / 2,
                      sz=(Z_LAJE + 28.95) / 2, cor_teto="EEEDEA"))

# forro liso embaixo do piso do 1º andar (senão o teto daqui mostra o desenho do piso de cima)
X0, X1, Z0, Z1 = -15.1, -0.6, Z_LAJE, -9.0
forros = []
for t in tetos[:-2]:
    a0, a1, b0, b1 = max(t[0], X0), min(t[1], X1), max(t[2], Z0), min(t[3], Z1)
    if a1 - a0 > 0.05 and b1 - b0 > 0.05:
        forros.append(peca("chao", (a0 + a1) / 2, t[4] - 0.05, (b0 + b1) / 2, sx=(a1 - a0) / 2, sz=(b1 - b0) / 2,
                           cor="EEEDEA"))
        t[4] -= 0.05  # o teto daqui agora é o forro
novas.extend(forros)

# ================================================================ paredes
parede(-15.1, -28.81, -15.1, -9.0)                    # oeste (fora)
parede(-0.6, -28.81, -0.6, -20.0)                     # leste da copa
parede(-0.6, -20.0, -0.6, -17.0)                      # leste do corredor
parede(-0.6, -17.0, -0.6, -9.1, tex="ps1_azulejo_branco")    # leste do banheiro
parede(-15.1, -9.0, -7.0, -9.0)                       # sul dos servidores
parede(-7.0, -9.0, -0.6, -9.0, tex="ps1_azulejo_branco")     # sul do banheiro
parede(-10.0, -24.53, -10.0, -20.0)                   # almoxarifado | recanto
parede(-7.41, -24.53, -7.41, -20.0)                   # recanto | copa
parede(-9.9, -24.43, -7.51, -24.43)                   # fecha o vão embaixo da escada
parede(-15.0, -20.0, -10.0, -20.0, porta=-12.7)       # almoxarifado -> corredor
parede(-7.41, -20.0, -0.7, -20.0, porta=-3.7)         # copa -> corredor
parede(-15.0, -17.0, -7.0, -17.0, porta=-11.2)        # corredor -> servidores
parede(-7.0, -17.0, -0.7, -17.0, porta=-4.2)          # corredor -> banheiro
parede(-7.0, -16.9, -7.0, -9.1)                       # servidores | banheiro
# azulejo do lado de dentro do banheiro (paredes divididas) e atrás da pia da copa
parede(-6.89, -16.9, -6.89, -9.1, tex="ps1_azulejo_branco", fino=True)
parede(-6.9, -16.89, -0.7, -16.89, porta=-4.2, tex="ps1_azulejo_branco", fino=True)
parede(-7.31, Z_N + 0.11, -0.7, Z_N + 0.11, porta=-6.8, tex="ps1_azulejo_branco", fino=True)

# ================================================================ almoxarifado (x -15..-10.1, z -28.8..-20.1)
for z in (-27.6, -26.5, -25.4):
    encostado("estante_latas", 0, z, 90.0, -15.0)
encostado("armario_nichos", 0, -22.6, 270.0, -10.1)
for z in (-27.6, -26.5):
    encostado("estante_latas", 0, z, 270.0, -10.1)
novas.append(peca("caixote_madeira", -14.3, PISO, -21.0, giro=10.0))
novas.append(peca("caixote_madeira", -13.6, PISO, -20.8, giro=0.0))
novas.append(peca("caixote_madeira", -14.0, PISO + 0.4, -20.9, giro=355.0))
novas.append(peca("caixote_madeira", -10.6, PISO, -24.6, giro=85.0))
novas.append(peca("compensado_encostado", -14.85, PISO, -23.4, giro=90.0))
luz(-12.5, -26.8)
luz(-12.5, -22.6)

# ================================================================ copa (x -7.31..-0.7, z -28.8..-20.1)
# Mesmo arranjo da copa do 1º andar (parede em z 1,04, de frente para -z), espelhado para a parede norte daqui.
Z_FACE_VELHA = 1.04
Z_FACE = Z_N + 0.1 + 0.02
copa = [d for d in pecas if d["id"] in ("gaveteiro_copa", "frigobar_copa", "armario_pia_copa", "bancada_pia_copa",
        "purificador_copa", "porta_copos_copa", "frascos_copa", "esponja_copa") and 3.0 < d["y"] < 5.0
        and d["z"] > -1.0 and d["x"] > -8.0]
assert len(copa) == 8, len(copa)
for d in copa:
    n = dict(d)
    n["x"] = round(d["x"] + 1.0, 4)
    n["z"] = round(Z_FACE + (Z_FACE_VELHA - d["z"]), 4)
    n["y"] = round(d["y"] - 3.15 + PISO, 4)
    n["giro"] = (180.0 - d["giro"]) % 360.0
    n["rot"] = int(round(n["giro"] / 90.0)) % 4
    novas.append(n)
novas.append(peca("mesa_copa", -4.0, PISO, -23.6, sx=2.4, sz=1.6))
for x in (-5.0, -4.0, -3.0):
    novas.append(peca("cadeira", x, PISO, -24.75, giro=0.0))     # virada para a mesa (+z)
    novas.append(peca("cadeira", x, PISO, -22.45, giro=180.0))
novas.append(peca("samambaia_refinada", -1.3, PISO, -20.8))
novas.append(peca("lixeira_pedal", -1.0, PISO, -26.6))
luz(-4.0, -26.8)
luz(-4.0, -22.4)

# ================================================================ corredor e recanto
luz(-12.5, -18.5)
luz(-4.0, -18.5)
luz(-8.7, -22.2)
novas.append(peca("samambaia_refinada", -14.5, PISO, -18.5))

# ================================================================ sala dos servidores (x -15..-7.1, z -16.9..-9.1)
for x in (-14.4, -13.6, -12.8, -12.0):
    encostado("rack_servidor", x, 0, 180.0, -9.1)
for x in (-14.4, -13.6, -12.8, -12.0):
    novas.append(peca("rack_servidor", x, PISO, -13.2, giro=180.0))
encostado("mesa_vidro", -8.2, 0, 270.0, -7.1, sx=1.0)
for z, g in ((-11.0, 300.0), (-11.6, 240.0)):
    novas.append(peca("monitor_refinado", -7.45, PISO + 0.772, z + 0.25 if g == 300.0 else z - 0.05, giro=g))
novas.append(peca("teclado_refinado", -7.75, PISO + 0.772, -11.4, giro=270.0))
novas.append(peca("cadeira_refinada", -8.5, PISO, -11.4, giro=90.0))
novas.append(peca("torre_pc", -7.4, PISO, -12.3, giro=270.0))
na_parede("ar_condicionado", 0, -13.0, 90.0, -15.0, 0.1)
luz(-13.2, -11.2)
luz(-10.0, -14.5)

# ================================================================ banheiro (x -6.9..-0.7, z -16.9..-9.1)
for i, x in enumerate((-6.0, -4.8, -3.6)):
    encostado("vaso_sanitario", x, 0, 180.0, -9.1)
    na_parede("porta_papel", x + 0.4, 0, 180.0, -9.1, -0.01)
for x in (-5.4, -4.2, -3.0):   # divisórias das cabines (1,2 m × 1,8 m)
    novas.append(peca("parede", x, PISO, -9.7, giro=90.0, sx=0.6, sy=0.6, sz=0.25, textura="ps1_azulejo_branco"))
for z in (-15.6, -14.3):
    encostado("bancada_banheiro", 0, z, 270.0, -0.7)
novas.append(peca("lixeira_pedal", -1.0, PISO, -13.3))
luz(-3.8, -15.0)
luz(-3.8, -11.4)

# ================================================================ pontos de nascimento
for x, z in ((-12.8, -24.6), (-5.6, -21.0), (-8.7, -21.4), (-9.6, -10.6), (-2.8, -12.4)):
    novas.append(peca("ponto_nascimento", x, PISO, z, rotulo=AREA))

pecas.extend(novas)
print("peças novas:", len(novas))
json.dump(mapa, open(caminho, "w", encoding="utf-8"), ensure_ascii=False, indent="\t", sort_keys=True)
