"""Funcionários que só andam pelo mapa da história: dados/npcs/transeuntes/<nome>.glb e .jpg.

Monta gente nova com o que já existe em dados/npcs: corpo de um, cabeça de outro, outra cor de
roupa, pele e cabelo (e barba feita, se quiser). Reduz a malha para ~TRIS triângulos, junta tudo
numa textura só de LADO px e guarda o esqueleto de 22 ossos do corpo. As animações NÃO vão no
arquivo: scripts/transeuntes.gd usa as que o Coronel e a Gabi já têm.

Uso: python3 ferramentas/gerar_transeuntes.py [nomes]   (pip: numpy pillow scipy pymeshlab xatlas)
"""
import json
import struct
import sys
import tempfile
from pathlib import Path

import numpy as np
import pymeshlab
import xatlas
from PIL import Image
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree

NPCS = Path(__file__).resolve().parent.parent / "dados" / "npcs"
SAIDA = NPCS / "transeuntes"
TRIS = 2200
LADO = 512
# camisa, calça, pele, cabelo: cor média de cada parte (None = fica a original)
GENTE = {
    "caio": dict(corpo="joao", cabeca="fabiano", camisa="#5E9A78", calca="#4A4A58", pele="#8A5636", cabelo="#1D1A1C", barba=False),
    "dora": dict(corpo="bea", cabeca="gabi", camisa="#E0A94A", calca="#3C4F78", pele="#7C4A30", cabelo="#1E191B"),
    "elias": dict(corpo="fabiano", cabeca="gustavo", camisa="#D9D4CC", calca="#57483F", pele="#E3AE8A", cabelo="#A9A5A6"),
    "iara": dict(corpo="gabi", cabeca="gabi", camisa="#C9687E", calca="#33364C", pele="#EDBE9C", cabelo="#B5642F"),
    "nilo": dict(corpo="coronel", cabeca="renatinho", camisa="#8A6BB0", calca="#3A3F4C", pele="#EBB794", cabelo="#C79A55", barba=False),
    "otto": dict(corpo="salgadinho", cabeca="gustavo", camisa="#4F8FB8", calca="#6B6152", pele="#6E4329", cabelo="#191617", barba=False),
    "nina": dict(corpo="gabi", cabeca="gabi", camisa="#6FB5A8", calca="#5B5060", pele="#D9A37C", cabelo="#2A2226"),
    "zilda": dict(corpo="bea", cabeca="gabi", camisa="#7F78C2", calca="#3B3B45", pele="#E8B897", cabelo="#9C989E"),
    "beto": dict(corpo="coronel", cabeca="fabiano", camisa="#D07A4C", calca="#3E4A63", pele="#D79B72", cabelo="#4A2E20"),
    "raul": dict(corpo="fabiano", cabeca="renatinho", camisa="#7FA6C9", calca="#2F3340", pele="#70452C", cabelo="#1B1718"),
    "tito": dict(corpo="joao", cabeca="renatinho", camisa="#D8C26A", calca="#46553F", pele="#E2A985", cabelo="#7A3E22"),
    "vitor": dict(corpo="salgadinho", cabeca="fabiano", camisa="#B5535A", calca="#4E5668", pele="#EDC2A3", cabelo="#8E8A8C", barba=False),
}
# altura (m) da barra da camisa de cada corpo
BARRA = {"joao": 0.875, "bea": 0.865, "fabiano": 0.885, "gabi": 0.93, "coronel": 0.885, "salgadinho": 0.88}
REGIAO = {"Head": 0, "Neck": 0, "LeftFoot": 3, "RightFoot": 3, "LeftToeBase": 3, "RightToeBase": 3,
          "Hips": 2, "LeftUpLeg": 2, "RightUpLeg": 2, "LeftLeg": 2, "RightLeg": 2}  # o resto (1) = tronco e braços


def ler(nome):
    b = (NPCS / f"{nome}.glb").read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j, d = json.loads(b[20:20 + n]), b[28 + n:]
    tipos = {5120: np.int8, 5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    comp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

    def ac(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        k = comp[a["type"]]
        return np.frombuffer(d, tipos[a["componentType"]], a["count"] * k,
                             v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k).copy()

    p = j["meshes"][0]["primitives"][0]
    at, pele = p["attributes"], j["skins"][0]
    pos = ac(at["POSITION"]).astype(float)
    nomes = [j["nodes"][k]["name"] for k in pele["joints"]]
    w = np.zeros((len(pos), len(nomes)))
    np.add.at(w, (np.arange(len(pos))[:, None], ac(at["JOINTS_0"]).astype(int)), ac(at["WEIGHTS_0"]).astype(float))
    w /= w.sum(1, keepdims=True)
    ibm = ac(pele["inverseBindMatrices"])
    return dict(j=j, pos=pos, uv=ac(at["TEXCOORD_0"]).astype(float), w=w, idx=ac(p["indices"]).reshape(-1, 3).astype(int),
                nomes=nomes, ibm=ibm, osso={n: -ibm[i, 12:15] for i, n in enumerate(nomes)},
                tex=np.asarray(Image.open(NPCS / f"{nome}.jpg").convert("RGB")).astype(float) / 255)


def recortar(m, tris):
    usados, inv = np.unique(tris, return_inverse=True)
    return m["pos"][usados], m["uv"][usados], m["w"][usados], inv.reshape(-1, 3)


def reduzir(pos, uv, w, idx, alvo):
    """Menos triângulos sem estragar a textura; os pesos vêm do vértice original mais perto."""
    ms = pymeshlab.MeshSet()
    with tempfile.TemporaryDirectory() as pasta:  # só pelo arquivo o MeshLab entende que há textura
        Image.new("RGB", (4, 4)).save(f"{pasta}/t.png")
        Path(f"{pasta}/m.mtl").write_text("newmtl m\nmap_Kd t.png\n")
        Path(f"{pasta}/m.obj").write_text("mtllib m.mtl\nusemtl m\n" + "".join(f"v {a:.6f} {b:.6f} {c:.6f}\n" for a, b, c in pos) +
                                          "".join(f"vt {a:.6f} {b:.6f}\n" for a, b in uv) +
                                          "".join(f"f {a}/{a} {b}/{b} {c}/{c}\n" for a, b, c in idx + 1))
        ms.load_new_mesh(f"{pasta}/m.obj")
    ms.meshing_merge_close_vertices(threshold=pymeshlab.PureValue(1e-5))
    ms.meshing_decimation_quadric_edge_collapse_with_texture(targetfacenum=alvo, extratcoordw=1.0, preserveboundary=True)
    s = ms.current_mesh()
    f = s.face_matrix()
    p = s.vertex_matrix()
    return p, s.wedge_tex_coord_matrix().reshape(-1, 3, 2), w[cKDTree(pos).query(p)[1]], f


def hexa(c):
    return np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)]) / 255


def lum(c):
    return c @ np.array([0.299, 0.587, 0.114])


def tingir(cor, mascara, alvo, menos=0.55, mais=1.35):
    """Troca a cor média da parte pela cor pedida e mantém as dobras e as sombras dela."""
    if alvo is None or not mascara.any():
        return
    q = lum(cor[mascara])
    ganho = np.clip(q / max(np.median(q), 0.02), menos, mais)
    cor[mascara] = np.clip(hexa(alvo) * ganho[:, None], 0, 1)


def pintar(partes, novo_uv, novo_idx, origem, desc):
    """Desenha a textura nova: cada ponto dela procura a cor na textura velha da parte."""
    n = LADO
    cor, reg = np.zeros((n, n, 3)), np.full((n, n), -1)
    onde, quem = np.zeros((n, n, 3)), np.zeros((n, n), int)
    for t, tri in enumerate(novo_idx):
        q = novo_uv[tri] * n - 0.5
        a, b = np.floor(q.min(0)).astype(int) - 1, np.ceil(q.max(0)).astype(int) + 1
        a, b = np.clip(a, 0, n - 1), np.clip(b, 0, n - 1)
        gx, gy = np.meshgrid(np.arange(a[0], b[0] + 1), np.arange(a[1], b[1] + 1))
        m = np.array([q[1] - q[0], q[2] - q[0]]).T
        if abs(np.linalg.det(m)) < 1e-9:
            continue
        r = np.linalg.inv(m) @ (np.stack([gx.ravel(), gy.ravel()]) - q[0][:, None])
        bar = np.stack([1 - r[0] - r[1], r[0], r[1]], 1)
        ok = bar.min(1) > -0.08
        if not ok.any():
            continue
        bar, x, y = np.clip(bar[ok], 0, 1), gx.ravel()[ok], gy.ravel()[ok]
        bar /= bar.sum(1, keepdims=True)
        k, uvv, pp, regiao = origem[t]
        tex = partes[k]
        uv = bar @ uvv
        h, l = tex.shape[:2]
        fx, fy = np.clip(uv[:, 0] * l - 0.5, 0, l - 1.001), np.clip(uv[:, 1] * h - 0.5, 0, h - 1.001)
        ix, iy = fx.astype(int), fy.astype(int)
        dx, dy = (fx - ix)[:, None], (fy - iy)[:, None]
        cor[y, x] = (tex[iy, ix] * (1 - dx) + tex[iy, ix + 1] * dx) * (1 - dy) + (tex[iy + 1, ix] * (1 - dx) + tex[iy + 1, ix + 1] * dx) * dy
        reg[y, x], onde[y, x], quem[y, x] = regiao, bar @ pp, k
    cheio = reg >= 0
    mx, mn = cor.max(2), cor.min(2)
    s = (mx - mn) / np.maximum(mx, 1e-4)
    with np.errstate(divide="ignore", invalid="ignore"):
        matiz = np.where(mx == cor[..., 0], ((cor[..., 1] - cor[..., 2]) / np.maximum(mx - mn, 1e-4)) * 60, 180)
    pele = cheio & (matiz > 8) & (matiz < 38) & (s > 0.26) & (mx > 0.55) & (reg != 3)
    cabelo = cheio & (reg == 0) & ~pele & (mx < 0.62) & (matiz > -15) & (matiz < 50) & (s > 0.12)
    olho = desc["olho"]  # altura dos olhos: abaixo dela e na frente, o "cabelo" é barba
    if desc.get("barba", True) is False:
        barba = cabelo & (onde[..., 1] < olho - 0.025) & (onde[..., 2] > desc["orelha"])
        media = np.median(cor[pele & (reg == 0)], axis=0)
        cor[barba] = media * (0.90 + 0.1 * np.clip(lum(cor[barba]) / 0.4, 0, 1))[:, None]
        pele |= barba
        cabelo &= ~barba
    # cabelo comprido que cai nas costas, gola que veio com a cabeça, barra da camisa e da calça
    y = onde[..., 1]
    costas = cheio & (reg == 1) & (matiz > 10) & (matiz < 45) & (s > desc["fio"]) & (mx < 0.5) & ((y > 1.05) & (onde[..., 2] < 0.0) | (desc["fio"] < 0.35)) if desc["comprido"] else cheio & False
    pele &= ~costas
    gola = cheio & (reg == 0) & ~pele & ~cabelo & (y < desc["queixo"])
    if desc["estampa"]:
        pele &= ~(cheio & (reg == 1) & (abs(onde[..., 0]) < 0.17))  # desenho na camisa não é pele
    roupa = cheio & (reg > 0) & ~pele & ~costas
    barra = BARRA[desc["corpo"]]
    # rosto: a boca e a sobrancelha são "pele" mais escura e ficam mais escuras também
    tingir(cor, pele, desc["pele"])
    tingir(cor, cabelo | costas, desc["cabelo"], 0.6, 1.15)
    tingir(cor, (roupa & (y >= barra)) | gola, desc["camisa"], 0.78, 1.12)
    tingir(cor, roupa & (y < barra) & (y > 0.1), desc["calca"], 0.7, 1.2)
    perto = distance_transform_edt(~cheio, return_distances=False, return_indices=True)
    return cor[perto[0], perto[1]]


def gravar(nome, base, pos, nor, uv, w, idx):
    top = np.argsort(-w, 1)[:, :4]
    pw = np.take_along_axis(w, top, 1).astype(np.float32)
    pw /= pw.sum(1, keepdims=True)
    blocos, views, accs = b"", [], []

    def por(a, tipo, comp, alvo=None):
        nonlocal blocos
        views.append(dict(buffer=0, byteOffset=len(blocos), byteLength=a.nbytes, **({"target": alvo} if alvo else {})))
        ac = dict(bufferView=len(views) - 1, componentType=comp, count=len(a), type=tipo)
        if tipo == "VEC3":
            ac.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        accs.append(ac)
        blocos += a.tobytes()
        blocos += b"\0" * (-len(blocos) % 4)
        return len(accs) - 1

    at = dict(POSITION=por(pos.astype(np.float32), "VEC3", 5126, 34962), NORMAL=por(nor.astype(np.float32), "VEC3", 5126, 34962),
              TEXCOORD_0=por(uv.astype(np.float32), "VEC2", 5126, 34962), JOINTS_0=por(top.astype(np.uint8), "VEC4", 5121, 34962),
              WEIGHTS_0=por(pw, "VEC4", 5126, 34962))
    ind = por(idx.astype(np.uint16).reshape(-1, 1), "SCALAR", 5123, 34963)
    pele = dict(base["j"]["skins"][0])
    pele["inverseBindMatrices"] = por(base["ibm"].astype(np.float32), "MAT4", 5126)
    j = dict(asset=dict(version="2.0", generator="gerar_transeuntes.py"), scene=base["j"].get("scene", 0), scenes=base["j"]["scenes"],
             nodes=base["j"]["nodes"], skins=[pele], meshes=[dict(name=nome, primitives=[dict(attributes=at, indices=ind)])],
             accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(blocos))])
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    (SAIDA / f"{nome}.glb").write_bytes(struct.pack("<4sIIII", b"glTF", 2, 28 + len(t) + len(blocos), len(t), 0x4E4F534A) + t +
                                        struct.pack("<II", len(blocos), 0x004E4942) + blocos)


def fazer(nome, d):
    corpo, cab = ler(d["corpo"]), ler(d["cabeca"])
    ic, ih = corpo["nomes"].index("Head"), cab["nomes"].index("Head")
    inn = cab["nomes"].index("Neck")
    assert corpo["nomes"] == cab["nomes"]
    # corpo sem a cabeça; cabeça com o pescoço dela, que entra na gola
    tc = corpo["idx"][(corpo["w"][corpo["idx"], ic] > 0.5).sum(1) < 2]
    th = cab["idx"][((cab["w"][:, ih] + cab["w"][:, inn])[cab["idx"]] > 0.5).all(1)]
    if d["corpo"] == d["cabeca"]:
        tc, th = corpo["idx"], cab["idx"][:0]
    partes, tex = [], [corpo["tex"], cab["tex"]]
    total = len(tc) + len(th)
    for k, (m, t) in enumerate([(corpo, tc), (cab, th)]):
        if len(t) == 0:
            continue
        p, uv, w, i = recortar(m, t)
        if k == 1:
            p = p + (corpo["osso"]["Neck"] - cab["osso"]["Neck"])
        partes.append((k, *reduzir(p, uv, w, i, round(TRIS * len(t) / total))))
    pos, w, idx, origem, base = [], [], [], [], 0
    reg_osso = np.array([REGIAO.get(n, 1) for n in corpo["nomes"]])
    for k, p, uvw, pw, f in partes:
        r = reg_osso[pw.argmax(1)]
        for t, tri in enumerate(f):
            origem.append((k, uvw[t], p[tri], np.bincount(r[tri]).argmax()))
        pos.append(p); w.append(pw); idx.append(f + base)
        base += len(p)
    pos, w, idx = np.vstack(pos), np.vstack(w), np.vstack(idx)
    # normal lisa por vértice (as emendas da textura não aparecem)
    fn = np.cross(pos[idx[:, 1]] - pos[idx[:, 0]], pos[idx[:, 2]] - pos[idx[:, 0]])
    nor = np.zeros_like(pos)
    for c in range(3):
        np.add.at(nor, idx[:, c], fn)
    nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
    atlas = xatlas.Atlas()
    atlas.add_mesh(pos.astype(np.float32), idx.astype(np.uint32), nor.astype(np.float32))
    op = xatlas.PackOptions()
    op.resolution, op.padding, op.bilinear = LADO, 2, True
    atlas.generate(xatlas.ChartOptions(), op)
    vm, ni, nuv = atlas[0]
    ni = ni.astype(int)
    cabeca = pos[w[:, ic] > 0.5]
    topo = cabeca[:, 1].max()
    d = dict(d, olho=topo - 0.155, orelha=corpo["osso"]["Head"][2], queixo=corpo["osso"]["Head"][1] + 0.01,
             comprido=d["corpo"] in ("bea", "gabi"), estampa=d["corpo"] == "joao",
             fio=0.40 if d["corpo"] == "bea" else 0.3)  # a camisa da Bia é quase da cor do cabelo
    img = pintar(tex, nuv, ni, origem, d)
    SAIDA.mkdir(exist_ok=True)
    Image.fromarray((img * 255).round().astype(np.uint8)).save(SAIDA / f"{nome}.jpg", quality=90)
    gravar(nome, corpo, pos[vm], nor[vm], nuv, w[vm], ni)
    print(f"{nome}: {len(ni)} triângulos, {len(vm)} vértices, {(SAIDA / (nome + '.glb')).stat().st_size // 1024} KB")


if __name__ == "__main__":
    for nome in sys.argv[1:] or GENTE:
        fazer(nome, GENTE[nome])
