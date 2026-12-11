"""Passada nos espaços novos do 1º andar (2026-12-11): galpão de marcenaria e as 2 salas novas.
Teto (laje), luminárias, treliças do galpão, pontos de nascimento e móveis assentados no piso.
python3 tests/_arrumar_espacos_novos.py mapas/sala1_referencia_otimizada.json
"""
import json, sys

caminho = sys.argv[1]
mapa = json.load(open(caminho, encoding="utf-8"))
pecas = mapa["pecas"]
PISO = 3.75          # y dos pisos novos (topo do piso = 3,8)
TOPO = PISO + 0.05


def peca(id, x, y, z, **k):
    d = {"id": id, "x": x, "y": y, "z": z, "giro": 0.0, "rot": 0, "variante": 0, "preco": 0, "rotulo": "",
         "sx": 1.0, "sy": 1.0, "sz": 1.0, "cor": "", "textura": "", "degraus": 12}
    d.update(k)
    return d


def na_area_nova(d):
    return 3.6 <= d["y"] < 7.0 and (d["z"] > 1.15 or d["x"] < -16.7) and d["z"] < 15.5 and d["x"] > -39.5


ja = any(d["id"] == "trelica_galpao" for d in pecas)
if ja:
    print("já arrumado")
    sys.exit(0)

# 1) móveis 5 cm afundados no piso (y 3,75 em vez de 3,8): sobe tudo que não é estrutura
mexidos = 0
for d in pecas:
    if d["id"] in ("chao", "laje", "parede", "escada", "escada_ferro") or not na_area_nova(d):
        continue
    d["y"] = round(d["y"] + 0.05, 4)
    mexidos += 1
for d in pecas:
    if d["id"] == "armario_nichos" and abs(d["x"] + 6.77) < 0.05 and abs(d["z"] - 5.7) < 0.05 and d["y"] < 3.5:
        d["y"] = TOPO  # estava 80 cm enterrado no piso
        mexidos += 1
print("móveis assentados:", mexidos)

novas = []
# 2) tetos das salas (laje: o topo fica no y dela; embaixo dela fica em y - 0,2)
TETO_SALAS = 6.9
novas.append(peca("laje", -11.85, TETO_SALAS + 0.2, 7.875, sx=4.75, sz=7.025, cor_teto="EEEDEA"))
novas.append(peca("laje", -1.95, TETO_SALAS + 0.2, 7.925, sx=5.25, sz=6.975, cor_teto="EEEDEA"))
# faixas de parede entre o teto velho (6,05) e o teto novo (6,9) no corredor de cima: senão aparece o céu
novas.append(peca("parede", -11.9, 6.0, 1.0, sx=4.7, sy=0.3, textura="ps1_gesso"))
novas.append(peca("parede", -2.05, 6.7, 1.14, sx=5.35, sy=0.07, textura="ps1_gesso"))
# galpão: paredes vão até 9,51; forro de madeira por baixo, treliças e pendentes
TETO_GALPAO = 9.51
novas.append(peca("laje", -27.75, TETO_GALPAO + 0.2, 2.0, sx=11.0, sz=12.5, variante=1, textura="ps1_madeira_lambri"))
alt_galpao = round(TETO_GALPAO - 2.8 - PISO, 3)
for z in (-8.0, -3.0, 2.0, 7.0, 12.0):
    novas.append(peca("trelica_galpao", -27.75, PISO, z, alt=alt_galpao))
for x in (-34.5, -27.75, -21.0):
    for z in (-5.5, -0.5, 4.5, 9.5):
        novas.append(peca("luz_galpao", x, PISO, z, alt=alt_galpao))
# 3) luminárias quadradas nas salas
alt_salas = round(TETO_SALAS - 2.8 - PISO, 3)
for x in (-14.2, -9.6):
    for z in (5.6, 9.2, 12.8):
        novas.append(peca("luz_quadrada", x, PISO, z, alt=alt_salas))
for x in (-14.8, -11.0):
    novas.append(peca("luz_quadrada", x, PISO, 2.1, alt=alt_salas))
for x in (-4.4, 0.8):
    for z in (3.6, 7.2, 10.6, 13.6):
        novas.append(peca("luz_quadrada", x, PISO, z, alt=alt_salas))
# 4) criaturas também nascem nos espaços novos (área "1º andar")
for x, z in ((-36.8, 13.0), (-36.8, -9.0), (-19.0, -9.6), (-15.6, 13.9), (2.4, 13.9)):
    novas.append(peca("ponto_nascimento", x, TOPO, z, rotulo="1º andar"))
pecas.extend(novas)
print("peças novas:", len(novas))
json.dump(mapa, open(caminho, "w", encoding="utf-8"), ensure_ascii=False, indent="\t", sort_keys=True)
