"""Converte os infectados (GLB com esqueleto Mixamo ou quadrúpede do Tripo) para o formato
leve do jogo: dados/zumbis/<tipo>.bin + <tipo>.png + esqueletos.json.

O que faz com cada modelo:
- põe os braços para a frente (pose de zumbi) a partir da pose de T, girando a cadeia do braço
  no ombro (pele do ombro segue pelos pesos do Mixamo);
- vira para -Z (frente do jogo), põe o pé no chão e dá a altura do tipo;
- reduz para ~3.000 triângulos mantendo a textura (quadric com UV) e a textura para 512;
- cada vértice fica preso a um osso do jogo (raiz, tronco, cabeça, braços, pernas ou cauda),
  que é o que a animação, as caixas de acerto e o desmembramento usam (ModeloZumbi).

Uso: python3 ferramentas/converter_zumbis.py <pasta com os .glb>
Para atualizar só um infectado: python3 ferramentas/converter_zumbis.py <pasta> ramal
Formato do .bin (little endian): u32 n_vert, u32 n_idx, float32 pos[n*3], float32 normal[n*3],
float32 uv[n*2], u8 osso[n], u32 idx[n_idx].
"""
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
import pymeshlab
from PIL import Image, ImageDraw
from scipy.ndimage import binary_dilation, distance_transform_edt
from scipy.spatial import cKDTree

DESTINO = Path(__file__).resolve().parent.parent / "dados" / "zumbis"
# tipo do jogo -> (arquivo, altura em metros)
TIPOS = {
    "errante": ("zombie normal.glb", 1.6),
    "corredor": ("zombie fast.glb", 1.42),
    "pesado": ("zumbi-bruto.glb", 1.85),
    "gotejador": ("zombie girl 3d model.glb", 1.58),
    "ramal": ("ramal-godot.glb", 1.82),
    "rebote": ("rebote-godot.glb", 2.05),
    "curto": ("curto-godot.glb", 0.86),
}
TRIANGULOS = 3000
TEXTURA = 512
OSSOS = ["raiz", "tronco", "cabeca", "braco_e", "braco_d", "perna_e", "perna_d"]
# braços para a frente e um pouco para baixo (graus)
BRACO_FRENTE = 90.0
BRACO_BAIXO = 14.0


def grupo_do_osso(nome: str) -> int:
    n = nome.split(":")[-1]
    if n == "Hips":
        return 0
    if n.startswith("Spine") or n.endswith("Shoulder"):
        return 1
    if n in ("Neck", "Head", "HeadTop_End"):
        return 2
    # Mixamo "Left" = esquerda do personagem; depois de virar para -Z ela fica em -X (braco_e)
    if n.startswith("Left") and any(k in n for k in ("Arm", "Hand")):
        return 3
    if n.startswith("Right") and any(k in n for k in ("Arm", "Hand")):
        return 4
    if n.startswith("Left"):
        return 5
    if n.startswith("Right"):
        return 6
    return 1


def ler_glb(caminho: Path):
    b = caminho.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    bin_ini = 20 + n + 8
    dados = b[bin_ini:]
    tipos = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    comps = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

    def acessor(i):
        a = j["accessors"][i]
        bv = j["bufferViews"][a["bufferView"]]
        dt = np.dtype(tipos[a["componentType"]])
        k = comps[a["type"]]
        ini = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        passo = bv.get("byteStride", 0)
        if passo and passo != dt.itemsize * k:
            linhas = [np.frombuffer(dados, dt, k, ini + passo * r) for r in range(a["count"])]
            return np.array(linhas)
        return np.frombuffer(dados, dt, a["count"] * k, ini).reshape(a["count"], k).copy()

    p = j["meshes"][0]["primitives"][0]
    at = p["attributes"]
    pos = acessor(at["POSITION"]).astype(np.float64)
    uv = acessor(at["TEXCOORD_0"]).astype(np.float64)
    juntas = acessor(at["JOINTS_0"]).astype(np.int64)
    pesos = acessor(at["WEIGHTS_0"]).astype(np.float64)
    idx = acessor(p["indices"]).reshape(-1, 3).astype(np.int64)
    pele = j["skins"][0]
    ibm = acessor(pele["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    nomes = [j["nodes"][k].get("name", "") for k in pele["joints"]]
    pbr = j["materials"][p["material"]]["pbrMetallicRoughness"]
    img = j["images"][j["textures"][pbr["baseColorTexture"]["index"]]["source"]]
    bv = j["bufferViews"][img["bufferView"]]
    tex = Image.open(io.BytesIO(dados[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]])).convert("RGB")
    return pos, uv, juntas, pesos, idx, ibm, nomes, tex


def girar(eixo, graus):
    eixo = np.asarray(eixo, float) / np.linalg.norm(eixo)
    a = np.radians(graus)
    x, y, z = eixo
    c, s, C = np.cos(a), np.sin(a), 1 - np.cos(a)
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s],
                     [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def converter(nome: str, arquivo: Path, altura: float):
    pos, uv, juntas, pesos, idx, ibm, nomes, tex = ler_glb(arquivo)
    if nome == "curto":
        # O rig quadrúpede veio de frente para +X. Head é a cauda, não o rosto.
        assert nomes[28] == "bone_28" and nomes[36].endswith("Head_7")
        v = pos[:, [2, 1, 0]] * [1, 1, -1]
        v[:, 1] -= v[:, 1].min()
        escala = altura / v[:, 1].max()
        x, y, z = v.T
        j = juntas[np.arange(len(pos)), pesos.argmax(1)]
        osso = np.ones(len(v), dtype=int)
        osso[(z < -0.09) & (abs(x - 0.02) < 0.16) & (y > 0.30)] = 2
        osso[(j >= 6) & (j <= 9)] = 3
        osso[(j >= 17) & (j <= 21)] = 4
        osso[(j >= 2) & (j <= 5)] = 5
        osso[(j >= 23) & (j <= 27)] = 6
        osso[j >= 28] = 7
        pontos = {"Hips": (0, .32, .06), "Spine": (0, .37, .055), "Neck": (.02, .275, -.13),
                  "LeftArm": (-.15, .30, -.045), "RightArm": (.16, .30, -.045),
                  "LeftUpLeg": (-.27, .33, .10), "RightUpLeg": (.27, .33, .10),
                  "cauda": (-.20, .48, .16)}
        return salvar(nome, altura, v * escala, uv, idx, osso,
                      {k: np.array(q) * escala for k, q in pontos.items()}, tex)
    pesos = pesos / np.maximum(pesos.sum(1, keepdims=True), 1e-9)
    bind = np.linalg.inv(ibm)  # osso no espaço da malha
    junta_pos = bind[:, :3, 3]
    grupos = np.array([grupo_do_osso(n) for n in nomes])

    # pose de zumbi: cada cadeia do braço gira no ombro (frente = +Z no glTF)
    mats = np.tile(np.eye(4), (len(nomes), 1, 1))
    for lado, sinal in (("Left", -1.0), ("Right", 1.0)):
        ombro = nomes.index(next(n for n in nomes if n.endswith(lado + "Arm")))
        p = junta_pos[ombro]
        # T-pose: braço esquerdo aponta +X (direito -X); girar em Y leva para +Z, depois desce
        r = girar([0, 1, 0], sinal * BRACO_FRENTE)
        r = girar([1, 0, 0], BRACO_BAIXO) @ r
        m = np.eye(4)
        m[:3, :3] = r
        m[:3, 3] = p - r @ p
        for k, n in enumerate(nomes):
            if n.split(":")[-1].startswith(lado) and any(s in n for s in ("Arm", "ForeArm", "Hand")):
                mats[k] = m
    ph = np.c_[pos, np.ones(len(pos))]
    posado = np.zeros_like(pos)
    for c in range(juntas.shape[1]):
        m = mats[juntas[:, c]]
        posado += pesos[:, c:c + 1] * np.einsum("nij,nj->ni", m, ph)[:, :3]
    juntas_posadas = {}
    for k, n in enumerate(nomes):
        juntas_posadas[n.split(":")[-1]] = (mats[k] @ np.r_[junta_pos[k], 1])[:3]

    # osso do jogo de cada vértice: o grupo que mais pesa
    soma = np.zeros((len(pos), 7))
    for c in range(juntas.shape[1]):
        np.add.at(soma, (np.arange(len(pos)), grupos[juntas[:, c]]), pesos[:, c])
    osso = soma.argmax(1)
    if nome == "rebote":
        # No rig automático o coldre, a fivela e parte do rádio seguem as coxas.
        # A farda fica no tronco, as botas dobram a partir da base do cinto.
        x, y, z = pos.T
        osso[(y > .60) & np.isin(osso, [0, 5, 6])] = 1
        osso[(y <= .60) & (x > .075)] = 5
        osso[(y <= .60) & (x < -.075)] = 6
        # Mantém a forma das mangas ao virar os braços da T-pose para a frente.
        for lado, sinal, grupo in (("Left", 1, 3), ("Right", -1, 4)):
            k = nomes.index(next(n for n in nomes if n.endswith(lado + "Arm")))
            dist = sinal * x
            peso = np.clip((dist - .45) / .15, 0., 1.)
            peso[(y < .92) | (y > 1.39) | (osso == 2)] = 0.
            braco = peso > 0
            fim = (ph[braco] @ mats[k].T)[:, :3]
            posado[braco] = pos[braco] + peso[braco, None] * (fim - pos[braco])
            osso[peso > .5] = grupo

    # vira para -Z, pé no chão, altura do tipo
    def ajustar(v):
        v = v * np.array([-1.0, 1.0, -1.0])
        return v

    posado = ajustar(posado)
    base = posado[:, 1].min()
    esc = altura / (posado[:, 1].max() - base)
    posado = (posado - [0, base, 0]) * esc
    for k in juntas_posadas:
        juntas_posadas[k] = (ajustar(juntas_posadas[k]) - [0, base, 0]) * esc

    return salvar(nome, altura, posado, uv, idx, osso, juntas_posadas, tex)


def escolher_ossos(vs, uvs, tri, posado, uv, osso):
    """Osso de cada vértice da malha reduzida.

    Com os braços para a frente, uma mão pode entrar na outra: o vértice original mais perto às
    vezes é da mão errada, e a pele estica de uma mão até a outra quando os braços se mexem. A
    posição na textura separa as duas: entre os vizinhos, vale o que está perto nas duas coisas.
    Depois, ilhas pequenas (até 6 pontos com o osso diferente de tudo em volta) seguem a vizinhança."""
    dist, perto = cKDTree(posado).query(vs, k=48)
    duv = np.linalg.norm(uv[perto] - uvs[:, None, :], axis=2)
    osso_v = osso[perto[np.arange(len(vs)), (dist + duv * 1.5).argmin(1)]].copy()
    _, g = np.unique(np.round(vs, 5), axis=0, return_inverse=True)
    g = g.reshape(-1)
    n = g.max() + 1
    # o mesmo ponto em duas partes da textura: um osso só, senão a costura abre
    votos = np.zeros((n, 8))
    np.add.at(votos, (g, osso_v), 1)
    pt = votos.argmax(1)
    viz = [set() for _ in range(n)]
    for a, b, c in g[tri]:
        viz[a] |= {b, c}
        viz[b] |= {a, c}
        viz[c] |= {a, b}
    for _ in range(4):
        visto = np.zeros(n, bool)
        mudou = False
        for i in range(n):
            if visto[i]:
                continue
            ilha, fila = [i], [i]
            visto[i] = True
            fora = []
            while fila:
                for q in viz[fila.pop()]:
                    if pt[q] != pt[i]:
                        fora.append(pt[q])
                    elif not visto[q]:
                        visto[q] = True
                        ilha.append(q)
                        fila.append(q)
            if len(ilha) <= 6 and fora:
                pt[ilha] = np.bincount(fora).argmax()
                mudou = True
        if not mudou:
            break
    # pedaço de "braço" colado só na cabeça é mecha de cabelo: não pode balançar com o braço
    visto = np.zeros(n, bool)
    for i in range(n):
        if visto[i] or pt[i] not in (3, 4):
            continue
        ilha, fila = [i], [i]
        visto[i] = True
        fora = set()
        while fila:
            for q in viz[fila.pop()]:
                if pt[q] != pt[i]:
                    fora.add(int(pt[q]))
                elif not visto[q]:
                    visto[q] = True
                    ilha.append(q)
                    fila.append(q)
        if fora == {2}:
            pt[ilha] = 2
    return pt[g]


def estender_cores(tex, uv, idx, uvs, tri):
    """Pinta o fundo preto entre os retalhos da textura com a cor do retalho mais perto.

    A malha reduzida passa um pouco da borda dos retalhos (e a textura menor mistura a borda com o
    fundo): sem isto aparecem rasguinhos pretos na roupa e na pele."""
    im = np.asarray(tex.convert("RGB"))
    h, w = im.shape[:2]
    usado = Image.new("L", (w, h), 0)
    lapis = ImageDraw.Draw(usado)
    for t in uv[idx] * [w, h]:
        lapis.polygon([tuple(q) for q in t], fill=255)
    fundo = np.asarray(usado) == 0
    # a borda do retalho já vem misturada com o preto
    fundo |= binary_dilation(fundo, iterations=3) & (im.sum(2) < 60)
    if fundo.all():
        return tex
    ij = distance_transform_edt(fundo, return_distances=False, return_indices=True)
    cheio = im[ij[0], ij[1]].copy()
    # onde um triângulo da malha reduzida pega o fundo, vale a cor dele mesmo, não a do vizinho
    for t in uvs[tri] * [w, h]:
        x0, y0 = np.maximum(np.floor(t.min(0)).astype(int) - 2, 0)
        x1, y1 = np.minimum(np.ceil(t.max(0)).astype(int) + 3, [w, h])
        if x1 <= x0 or y1 <= y0:
            continue
        area = Image.new("L", (int(x1 - x0), int(y1 - y0)), 0)
        ImageDraw.Draw(area).polygon([tuple(q) for q in t - [x0, y0]], fill=255, outline=255, width=3)
        dentro = np.asarray(area) > 0
        vazio = dentro & fundo[y0:y1, x0:x1]
        bom = dentro & ~fundo[y0:y1, x0:x1]
        if vazio.any() and bom.any():
            cheio[y0:y1, x0:x1][vazio] = np.median(im[y0:y1, x0:x1][bom], axis=0)
    return Image.fromarray(cheio)


def salvar(nome, altura, posado, uv, idx, osso, juntas_posadas, tex):
    # reduz mantendo a UV por canto de triângulo (o filtro com textura precisa de malha
    # carregada de arquivo com material: vai por um OBJ temporário, com as costuras soldadas)
    import tempfile
    unicos, solda = np.unique(np.round(posado, 6), axis=0, return_inverse=True)
    solda = solda.reshape(-1)
    tmp = Path(tempfile.mkdtemp())
    tex.save(tmp / "t.png")
    (tmp / "m.mtl").write_text("newmtl m\nmap_Kd t.png\n")
    with open(tmp / "m.obj", "w") as arq:
        arq.write("mtllib m.mtl\n")
        arq.writelines("v %f %f %f\n" % tuple(q) for q in unicos)
        arq.writelines("vt %f %f\n" % (q[0], 1.0 - q[1]) for q in uv)
        arq.write("usemtl m\n")
        for f0 in idx:
            arq.write("f %d/%d %d/%d %d/%d\n" % (solda[f0[0]] + 1, f0[0] + 1, solda[f0[1]] + 1, f0[1] + 1,
                                                 solda[f0[2]] + 1, f0[2] + 1))
    ms = pymeshlab.MeshSet()
    ms.load_new_mesh(str(tmp / "m.obj"))
    ms.meshing_decimation_quadric_edge_collapse_with_texture(targetfacenum=TRIANGULOS, qualitythr=0.4,
                                                             extratcoordw=1.5, preserveboundary=True,
                                                             optimalplacement=True, preservenormal=True)
    m = ms.current_mesh()
    v = m.vertex_matrix()
    f = m.face_matrix()
    w = m.wedge_tex_coord_matrix().reshape(-1, 2).copy()
    w[:, 1] = 1.0 - w[:, 1]
    chave = {}
    vs, uvs, novo_idx = [], [], []
    for fi in range(len(f)):
        for c in range(3):
            vi = int(f[fi, c])
            t = w[fi * 3 + c]
            k = (vi, round(float(t[0]), 5), round(float(t[1]), 5))
            if k not in chave:
                chave[k] = len(vs)
                vs.append(v[vi])
                uvs.append(t)
            novo_idx.append(chave[k])
    vs = np.array(vs)
    uvs = np.array(uvs)
    tri = np.array(novo_idx).reshape(-1, 3)
    osso_v = escolher_ossos(vs, uvs, tri, posado, uv, osso)
    # normais lisas por posição (sem costura de UV)
    nrm = np.zeros_like(vs)
    fn = np.cross(vs[tri[:, 1]] - vs[tri[:, 0]], vs[tri[:, 2]] - vs[tri[:, 0]])
    for c in range(3):
        np.add.at(nrm, tri[:, c], fn)
    _, grupo_pos = np.unique(np.round(vs, 5), axis=0, return_inverse=True)
    acum = np.zeros((grupo_pos.max() + 1, 3))
    np.add.at(acum, grupo_pos, nrm)
    nrm = acum[grupo_pos]
    nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
    # glTF tem frente anti-horária; virar X e Z é uma rotação (não espelha), então a ordem
    # continua; o Godot usa horária: troca dois cantos
    tri = tri[:, [0, 2, 1]]

    DESTINO.mkdir(parents=True, exist_ok=True)
    with open(DESTINO / f"{nome}.bin", "wb") as arq:
        arq.write(struct.pack("<II", len(vs), tri.size))
        arq.write(vs.astype("<f4").tobytes())
        arq.write(nrm.astype("<f4").tobytes())
        arq.write(uvs.astype("<f4").tobytes())
        arq.write(osso_v.astype(np.uint8).tobytes())
        arq.write(tri.astype("<u4").tobytes())
    estender_cores(tex, uv, idx, uvs, tri).resize((TEXTURA, TEXTURA), Image.LANCZOS).save(DESTINO / f"{nome}.png", optimize=True)

    jp = juntas_posadas
    cab = vs[osso_v == 2]
    info = {
        "altura": altura,
        "triangulos": int(len(tri)),
        "ossos": {
            "raiz": jp["Hips"].tolist(),
            "tronco": jp["Spine"].tolist(),
            "cabeca": jp["Neck"].tolist(),
            "braco_e": jp["LeftArm"].tolist(),
            "braco_d": jp["RightArm"].tolist(),
            "perna_e": jp["LeftUpLeg"].tolist(),
            "perna_d": jp["RightUpLeg"].tolist(),
        },
        "raio_cabeca": float((cab.max(0) - cab.min(0))[[0, 1]].max() * 0.5) if len(cab) else 0.3,
        "centro_cabeca": cab.mean(0).tolist() if len(cab) else jp["Head"].tolist(),
        "largura": float(vs[:, 0].max() - vs[:, 0].min()),
    }
    if "cauda" in jp:
        info["ossos"]["cauda"] = jp["cauda"].tolist()
    print(nome, info["triangulos"], "tri,", len(vs), "vért, ossos", np.bincount(osso_v, minlength=7).tolist())
    return info


def main():
    pasta = Path(sys.argv[1])
    destino = DESTINO / "esqueletos.json"
    tudo = json.loads(destino.read_text()) if destino.exists() else {}
    nomes = sys.argv[2:] or [k for k, (arq, _) in TIPOS.items() if (pasta / arq).is_file()]
    if not nomes or any(nome not in TIPOS for nome in nomes):
        raise SystemExit("Informe a pasta dos modelos e, opcionalmente, os tipos: " + ", ".join(TIPOS))
    for nome in nomes:
        arquivo, altura = TIPOS[nome]
        tudo[nome] = converter(nome, pasta / arquivo, altura)
    destino.write_text(json.dumps(tudo, indent=1), newline="\n")


if __name__ == "__main__":
    main()
