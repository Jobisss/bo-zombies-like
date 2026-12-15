"""Versão sentada (trabalhando) das pessoas da equipe: dados/npcs/<nome>_sentado.glb.
E a de quem anda (ANDAM): <nome>_andando.glb, com a textura <nome>.jpg.

Dobra o esqueleto do .glb original (pose de T) para caber na cadeira da peça npc_sentado do
catálogo: coxas no assento, pés no chão e mãos no teclado. A malha sai parada e sem esqueleto;
a cor do vértice guarda quanto cada um acompanha a cabeça (R) e os antebraços (G), e o shader de
pessoa_npc.gd mexe os dois. O caminho
de cada vértice até a pose de conversa (mãos nas coxas) vai no UV2 (alto, frente) e na cor (B, lado).
Em quem anda: braços (G) e pernas (B). A textura é a mesma da pessoa em pé (preparar_npcs.py).

Uso: blender -b --factory-startup -P ferramentas/preparar_npcs_sentados.py -- <pasta dos originais>
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ORIGEM = Path(sys.argv[sys.argv.index("--") + 1])
DESTINO = Path(__file__).resolve().parent.parent / "dados" / "npcs"
# nome do arquivo -> altura em pé (m), igual à de preparar_npcs.py
ALTURAS = {"bea": 1.63, "joao": 1.74, "gustavo": 1.76, "salgadinho": 1.72, "coronel": 1.76}
ANDAM = ["coronel"]
# no Blender a frente é -Y e o alto é Z; no Godot viram +Z e +Y (a frente da peça)
ASSENTO = 0.455  # topo do assento
QUADRIL_Y = 0.06  # quadril atrás do meio da cadeira
PULSO = Vector((0.17, -0.36, 0.83))  # pulso em cima do teclado (lado esquerdo da pessoa: +X)


def osso(esq, nome):
    return next(b for b in esq.pose.bones if b.name.endswith(":" + nome))


def mundo(esq, pb):
    bpy.context.view_layer.update()
    return esq.matrix_world @ pb.matrix


def mirar(esq, nome, filho, direcao, torcer=0.0):
    """Gira o osso, a partir da pose de T, para ele apontar para "direcao"."""
    pb = osso(esq, nome)
    repouso = esq.matrix_world @ pb.bone.matrix_local
    ponta = esq.matrix_world @ osso(esq, filho).bone.matrix_local
    d0 = (ponta.translation - repouso.translation).normalized()
    d1 = direcao.normalized()
    giro = Matrix.Rotation(torcer, 4, d1) @ d0.rotation_difference(d1).to_matrix().to_4x4()
    base = repouso.copy()
    base.translation = (0, 0, 0)
    pb.matrix = esq.matrix_world.inverted() @ (Matrix.Translation(mundo(esq, pb).translation) @ giro @ base)
    bpy.context.view_layer.update()


def comprimento(esq, a, b):
    m = esq.matrix_world
    return ((m @ osso(esq, a).bone.matrix_local).translation - (m @ osso(esq, b).bone.matrix_local).translation).length


LADO_MAX = 0.4  # o desvio para o lado (m) cabe na cor: 128/255 = zero


def braco(esq, lado, sx, pulso=PULSO, mao=-0.12):
    ombro = mundo(esq, osso(esq, lado + "Arm")).translation
    alvo = Vector((pulso.x * sx, pulso.y, pulso.z))
    a, b = comprimento(esq, lado + "Arm", lado + "ForeArm"), comprimento(esq, lado + "ForeArm", lado + "Hand")
    v = alvo - ombro
    d = min(v.length, (a + b) * 0.98)
    v.normalize()
    x = (a * a - b * b + d * d) / (2 * d)
    h = math.sqrt(max(a * a - x * x, 0.0))
    polo = Vector((0.35 * sx, 0.25, -1.0))  # cotovelo para baixo e um pouco para fora
    polo = (polo - v * polo.dot(v)).normalized()
    cotovelo = ombro + v * x + polo * h
    mirar(esq, lado + "Arm", lado + "ForeArm", cotovelo - ombro)
    mirar(esq, lado + "ForeArm", lado + "Hand", ombro + v * d - cotovelo)
    mirar(esq, lado + "Hand", lado + "HandMiddle1", Vector((-0.1 * sx, -1.0, mao)))


def importar(nome):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(ORIGEM / (nome + ".glb")))
    malha = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    esq = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    bpy.context.view_layer.update()
    zs = [(malha.matrix_world @ v.co).z for v in malha.data.vertices]
    e = ALTURAS[nome] / (max(zs) - min(zs))
    raiz = esq
    while raiz.parent:
        raiz = raiz.parent
    raiz.matrix_world = Matrix.Scale(e, 4) @ raiz.matrix_world
    if malha.parent is None and malha is not raiz:
        malha.matrix_world = Matrix.Scale(e, 4) @ malha.matrix_world
    bpy.context.view_layer.update()
    return malha, esq, e


def textura(malha, nome):
    img = next(n.image for m in malha.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
    img.scale(512, 512)
    cena = bpy.context.scene
    cena.view_settings.view_transform = "Standard"
    cena.render.image_settings.file_format = "JPEG"
    cena.render.image_settings.quality = 90
    img.save_render(str(DESTINO / (nome + ".jpg")))


def pontos(malha):
    av = malha.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return [av.matrix_world @ v.co for v in av.data.vertices]


def gravar(malha, arquivo, pesos, desvios=None):
    """A malha na pose de agora, com os pesos na cor do vértice."""
    av = malha.evaluated_get(bpy.context.evaluated_depsgraph_get())
    dados = bpy.data.meshes.new_from_object(av)
    dados.transform(av.matrix_world)
    for at in list(dados.color_attributes):
        dados.color_attributes.remove(at)
    cor = dados.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, p in enumerate(pesos):
        cor.data[i].color = p
    if desvios:
        uv2 = dados.uv_layers.new(name="Conversa")
        for c in dados.loops:
            d = desvios[c.vertex_index]
            uv2.data[c.index].uv = (d.z, 1.0 + d.y)  # o glTF grava 1 - v, ou seja, -y = frente
    dados.materials.clear()
    pronto = bpy.data.objects.new(arquivo, dados)
    bpy.context.scene.collection.objects.link(pronto)
    bpy.ops.object.select_all(action="DESELECT")
    pronto.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(DESTINO / (arquivo + ".glb")), export_format="GLB", use_selection=True,
                              export_materials="NONE", export_skins=False, export_animations=False, export_colors=True)
    return dados


def preparar_andando(nome):
    malha, esq, _e = importar(nome)
    textura(malha, nome)
    for lado, sx in (("Left", 1), ("Right", -1)):
        mirar(esq, lado + "Arm", lado + "ForeArm", Vector((0.3 * sx, 0.0, -1)))
        mirar(esq, lado + "ForeArm", lado + "Hand", Vector((0.12 * sx, -0.12, -1)))
        mirar(esq, lado + "Hand", lado + "HandMiddle1", Vector((0.0, -0.1, -1)))
    nomes = {g.index: g.name.split(":")[-1] for g in malha.vertex_groups}
    pesos = []
    for v in malha.data.vertices:
        braco_ = sum(g.weight for g in v.groups if "Arm" in nomes[g.group] or "Hand" in nomes[g.group])
        perna = sum(g.weight for g in v.groups if "Leg" in nomes[g.group] or "Foot" in nomes[g.group] or "Toe" in nomes[g.group])
        pesos.append((0.0, min(braco_, 1.0), min(perna, 1.0), 1.0))
    dados = gravar(malha, nome + "_andando", pesos)
    zs = [v.co.z for v in dados.vertices]
    print("ANDANDO", nome, len(dados.polygons), "tri | chao %.3f alto %.3f | quadril %.2f ombro %.2f" % (
        min(zs), max(zs), mundo(esq, osso(esq, "LeftUpLeg")).translation.z, mundo(esq, osso(esq, "LeftArm")).translation.z))


def preparar(nome):
    malha, esq, e = importar(nome)

    # desce o quadril; a altura certa sai da medida do bumbum depois
    quadril = osso(esq, "Hips")
    for passo in range(2):
        m = mundo(esq, quadril)
        if passo == 0:
            m.translation = Vector((0, QUADRIL_Y, ASSENTO + 0.1))
        else:
            m.translation.z += ASSENTO - 0.015 - fundo
        quadril.matrix = esq.matrix_world.inverted() @ m
        bpy.context.view_layer.update()
        for lado, sx in (("Left", 1), ("Right", -1)):
            canela = comprimento(esq, lado + "Leg", lado + "Foot")
            m = esq.matrix_world
            sola = min((malha.matrix_world @ v.co).z for v in malha.data.vertices)
            tornozelo = (m @ osso(esq, lado + "Foot").bone.matrix_local).translation.z - sola
            # perna curta para a cadeira: a coxa desce um pouco, até o pé encostar no chão
            coxa = comprimento(esq, lado + "UpLeg", lado + "Leg")
            desce = min((canela * 0.99 + tornozelo - mundo(esq, osso(esq, lado + "UpLeg")).translation.z) / coxa, 0.0)
            plano = math.sqrt(1 - desce * desce)
            mirar(esq, lado + "UpLeg", lado + "Leg", Vector((0.16 * sx * plano, -plano, desce)))
            joelho = mundo(esq, osso(esq, lado + "Leg")).translation
            cai = min(max((joelho.z - tornozelo) / canela, 0.5), 1.0)
            mirar(esq, lado + "Leg", lado + "Foot", Vector((0, -math.sqrt(1 - cai * cai), -cai)))
            mirar(esq, lado + "Foot", lado + "ToeBase", (esq.matrix_world @ osso(esq, lado + "ToeBase").bone.matrix_local).translation
                  - (esq.matrix_world @ osso(esq, lado + "Foot").bone.matrix_local).translation)
            braco(esq, lado, sx)
        av = malha.evaluated_get(bpy.context.evaluated_depsgraph_get())
        pts = [av.matrix_world @ v.co for v in av.data.vertices]
        fundo = min(p.z for p in pts if abs(p.x) < 0.2 and p.y > -0.12)

    nomes = {g.index: g.name.split(":")[-1] for g in malha.vertex_groups}
    pesos = []
    for v in malha.data.vertices:
        cab = sum(g.weight for g in v.groups if nomes[g.group].startswith("Head"))
        cab += 0.5 * sum(g.weight for g in v.groups if nomes[g.group] == "Neck")
        mao = sum(g.weight for g in v.groups if "Hand" in nomes[g.group])
        mao += 0.5 * sum(g.weight for g in v.groups if nomes[g.group].endswith("ForeArm"))
        pesos.append((min(cab, 1.0), min(mao, 1.0), 0.0, 1.0))
    # pose de conversa: mãos apoiadas nas coxas
    digitando = pontos(malha)
    for lado, sx in (("Left", 1), ("Right", -1)):
        coxa = max(p.z for p, w in zip(digitando, pesos)
                   if w[1] == 0.0 and abs(p.x - 0.14 * sx) < 0.05 and -0.40 < p.y < -0.22)
        braco(esq, lado, sx, Vector((0.15, -0.25, coxa + 0.05)), -0.22)
    desvios = [b - a for a, b in zip(digitando, pontos(malha))]
    pesos = [(w[0], w[1], (128 + 127 * max(-1.0, min(1.0, d.x / LADO_MAX))) / 255, 1.0) for w, d in zip(pesos, desvios)]
    print("CONVERSA", nome, "coxa %.2f | maior desvio lado %.2f frente %.2f alto %.2f" % (
        coxa, max(abs(d.x) for d in desvios), max(abs(d.y) for d in desvios), max(abs(d.z) for d in desvios)))
    for lado, sx in (("Left", 1), ("Right", -1)):
        braco(esq, lado, sx)
    dados = gravar(malha, nome + "_sentado", pesos, desvios)
    pts = [v.co for v in dados.vertices]
    pescoco = mundo(esq, osso(esq, "Head")).translation
    print("SENTADO", nome, len(dados.polygons), "tri | chao %.3f alto %.3f | tras %.2f frente %.2f | cabeca (godot) %.2f %.2f" % (
        min(p.z for p in pts), max(p.z for p in pts), -max(p.y for p in pts), -min(p.y for p in pts), pescoco.z, -pescoco.y),
        "| max pesos", max(p[0] for p in pesos), max(p[1] for p in pesos))


for n in ALTURAS:
    preparar(n)
for n in ANDAM:
    preparar_andando(n)
