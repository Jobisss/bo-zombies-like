"""Prepara os modelos dos personagens (dados/npcs) a partir dos .glb originais.

Os originais vêm em pose de T, com 1 m de altura e textura 2048. No jogo cada personagem é uma
malha parada (a animação das cenas mexe o nó inteiro), então este script abaixa os braços, põe
a altura de verdade, vira a frente para -Z e grava <nome>.glb (só a malha) e <nome>.jpg (512).

Uso: blender -b --factory-startup -P ferramentas/preparar_npcs.py -- <pasta dos originais>
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix

ORIGEM = Path(sys.argv[sys.argv.index("--") + 1])
DESTINO = Path(__file__).resolve().parent.parent / "dados" / "npcs"
TEXTURA = 512
# nome do arquivo -> altura em metros (o olho do jogador fica a 1,6 m)
ALTURAS = {
    "fabiano": 1.75, "gabi": 1.64, "renatinho": 1.74, "bea": 1.63,
    "salgadinho": 1.72, "gustavo": 1.76, "joao": 1.74,
}
# Sem esqueleto no original: empresta o (e os pesos) de alguém de corpo parecido.
SEM_ESQUELETO = {"renatinho": "gustavo"}


def importar(nome):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ORIGEM / (nome + ".glb")))
    novos = set(bpy.data.objects) - antes
    malha = max((o for o in novos if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    esqueleto = next((o for o in novos if o.type == "ARMATURE"), None)
    return malha, esqueleto


def aplicar_mundo(o):
    m = o.matrix_world.copy()
    o.parent = None
    o.data.transform(m)
    o.matrix_world = Matrix()


def emprestar_esqueleto(malha, de):
    doador, esqueleto = importar(de)
    # os modificadores ficam de fora: copia só os pesos da superfície mais perto
    for nome in [g.name for g in doador.vertex_groups]:
        malha.vertex_groups.new(name=nome)
    mod = malha.modifiers.new("pesos", "DATA_TRANSFER")
    mod.object = doador
    mod.use_vert_data = True
    mod.data_types_verts = {"VGROUP_WEIGHTS"}
    mod.vert_mapping = "POLYINTERP_NEAREST"
    bpy.context.view_layer.objects.active = malha
    bpy.ops.object.modifier_apply(modifier=mod.name)
    arm = malha.modifiers.new("esqueleto", "ARMATURE")
    arm.object = esqueleto
    return esqueleto


def abaixar_bracos(esqueleto):
    # gira em volta do eixo da frente (Y no Blender), no espaço do mundo
    def girar(osso, graus):
        bpy.context.view_layer.update()
        pb = next(b for b in esqueleto.pose.bones if b.name.endswith(osso))
        mundo = esqueleto.matrix_world @ pb.matrix
        centro = Matrix.Translation(mundo.to_translation())
        giro = centro @ Matrix.Rotation(math.radians(graus), 4, "Y") @ centro.inverted()
        pb.matrix = esqueleto.matrix_world.inverted() @ giro @ mundo

    girar(":LeftArm", 70)
    girar(":RightArm", -70)
    girar(":LeftForeArm", 8)
    girar(":RightForeArm", -8)
    bpy.context.view_layer.update()


def textura(malha, nome):
    img = next(n.image for m in malha.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
    img.scale(TEXTURA, TEXTURA)
    cena = bpy.context.scene
    cena.view_settings.view_transform = "Standard"
    cena.render.image_settings.file_format = "JPEG"
    cena.render.image_settings.quality = 90
    img.save_render(str(DESTINO / (nome + ".jpg")))


def preparar(nome):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    malha, esqueleto = importar(nome)
    if nome in SEM_ESQUELETO:
        esqueleto = emprestar_esqueleto(malha, SEM_ESQUELETO[nome])
    abaixar_bracos(esqueleto)
    textura(malha, nome)

    pronto = bpy.data.objects.new(nome, bpy.data.meshes.new_from_object(
        malha.evaluated_get(bpy.context.evaluated_depsgraph_get())))
    bpy.context.scene.collection.objects.link(pronto)
    pronto.matrix_world = malha.matrix_world.copy()
    aplicar_mundo(pronto)
    for g in list(pronto.vertex_groups):
        pronto.vertex_groups.remove(g)
    pronto.data.materials.clear()
    # pé no chão, altura certa e a frente para o outro lado (-Z no Godot)
    zs = [v.co.z for v in pronto.data.vertices]
    e = ALTURAS[nome] / (max(zs) - min(zs))
    pronto.data.transform(Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(e, 4) @ Matrix.Translation((0, 0, -min(zs))))
    bpy.ops.object.select_all(action="DESELECT")
    pronto.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(DESTINO / (nome + ".glb")), export_format="GLB", use_selection=True,
                              export_materials="NONE", export_skins=False, export_animations=False)
    d = pronto.dimensions
    print("NPC", nome, len(pronto.data.polygons), "tri", [round(x, 2) for x in d])


DESTINO.mkdir(parents=True, exist_ok=True)
for n in ALTURAS:
    preparar(n)
