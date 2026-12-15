"""Pessoas da equipe com esqueleto leve (22 ossos) e animações: dados/npcs/<nome>.glb e .jpg.

Transfere as animações da Universal Animation Library 1 e 2 (Quaternius, CC0) para cada modelo e
cria as que não existem lá (digitar, pensar, espreguiçar, acenar, apontar, susto...). Sentado, o
quadril, as pernas e as mãos são calculados para a cadeira e a mesa da peça npc_sentado.

Cada pose é um giro por osso (D, no espaço do mundo, a partir da pose de T) e a posição do quadril.

Uso: blender -b --factory-startup -P ferramentas/animar_npcs.py -- <originais> <UAL1.glb> <UAL2.glb> [nomes]
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
ORIGEM, UAL1, UAL2 = Path(ARGS[0]), ARGS[1], ARGS[2]
DESTINO = Path(__file__).resolve().parent.parent / "dados" / "npcs"
FPS = 15
# nome -> (altura em metros, senta?, fica em pé?)
PESSOAS = {
    "bea": (1.63, True, False), "joao": (1.74, True, False), "gustavo": (1.76, True, False),
    "salgadinho": (1.72, True, False), "coronel": (1.76, True, True),
    "gabi": (1.64, False, True), "renatinho": (1.74, False, True), "fabiano": (1.75, False, True),
}
SEM_ESQUELETO = {"renatinho": "gustavo"}  # empresta o esqueleto de alguém de corpo parecido

LADOS = ("Left", "Right")
OSSOS = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"] + [
    l + o for l in LADOS for o in ("Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase")]
PAI = {"Hips": None, "Spine": "Hips", "Spine1": "Spine", "Spine2": "Spine1", "Neck": "Spine2", "Head": "Neck"}
for _l in LADOS:
    for _f, _p in (("Shoulder", "Spine2"), ("Arm", _l + "Shoulder"), ("ForeArm", _l + "Arm"), ("Hand", _l + "ForeArm"),
                   ("UpLeg", "Hips"), ("Leg", _l + "UpLeg"), ("Foot", _l + "Leg"), ("ToeBase", _l + "Foot")):
        PAI[_l + _f] = _p


def _mapa(tronco, membros, lado):
    m = dict(zip(["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"], tronco))
    for l, s in zip(LADOS, lado):
        for o, f in zip(("Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase"), membros):
            m[l + o] = f + s
    return m


MAPA1 = _mapa(["DEF-hips", "DEF-spine.001", "DEF-spine.002", "DEF-spine.003", "DEF-neck", "DEF-head"],
              ["DEF-shoulder", "DEF-upper_arm", "DEF-forearm", "DEF-hand", "DEF-thigh", "DEF-shin", "DEF-foot", "DEF-toe"],
              (".L", ".R"))
MAPA2 = _mapa(["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head"],
              ["clavicle", "upperarm", "lowerarm", "hand", "thigh", "calf", "foot", "ball"], ("_l", "_r"))

# no Blender a frente é -Y e o alto é Z; no Godot viram +Z e +Y (a frente da peça)
ASSENTO = 0.455
QUADRIL_Y = 0.06
TECLADO = Vector((0.17, -0.36, 0.83))  # pulso em cima do teclado, lado esquerdo da pessoa (+X)
EU = Quaternion()
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


def girar(eixo, graus):
    return Quaternion(eixo, math.radians(graus))


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ biblioteca
def ler_biblioteca(arquivo, mapa, nomes):
    """nome -> (segundos, [(D por osso, desvio do quadril)]), com o quadril em alturas de quadril."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=arquivo)
    esq = next(o for o in bpy.data.objects if o.type == "ARMATURE" and len(o.data.bones) > 20)
    fps = bpy.context.scene.render.fps
    cena = bpy.context.scene
    for t in list(esq.animation_data.nla_tracks):
        esq.animation_data.nla_tracks.remove(t)

    def pose(acao, quadro):
        esq.animation_data.action = acao
        cena.frame_set(int(quadro), subframe=quadro - int(quadro))
        av = esq.evaluated_get(bpy.context.evaluated_depsgraph_get())
        return {o: av.matrix_world @ av.pose.bones[mapa[o]].matrix for o in OSSOS}

    def achar(nome):
        return next(a for a in bpy.data.actions if a.name == nome or a.name.startswith(nome + "_Armature")
                    or a.name.startswith(nome + "_Rig") or a.name.startswith(nome + "."))

    t_pose = pose(achar("A_TPose"), 1)
    ref = {o: m.to_quaternion() for o, m in t_pose.items()}
    alto = t_pose["Hips"].translation.z
    saida = {}
    for nome in nomes:
        acao = achar(nome)
        a, b = acao.frame_range
        seg = (b - a) / fps
        n = max(int(round(seg * FPS)), 2)
        quadros = []
        for k in range(n + 1):
            p = pose(acao, a + (b - a) * k / n)
            quadros.append(({o: p[o].to_quaternion() @ ref[o].inverted() for o in OSSOS},
                            (p["Hips"].translation - t_pose["Hips"].translation) / alto))
        saida[nome] = quadros
        print("LIDA", nome, "%.1f s" % seg, "quadril", [round(x, 2) for x in quadros[0][1]], [round(x, 2) for x in quadros[-1][1]])
    return saida


# ------------------------------------------------------------------ modelo
def importar(nome):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ORIGEM / (nome + ".glb")))
    novos = set(bpy.data.objects) - antes
    malha = max((o for o in novos if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    return malha, next((o for o in novos if o.type == "ARMATURE"), None)


class Pessoa:
    def __init__(self, nome):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.nome = nome
        malha, esq = importar(nome)
        self.textura(malha)
        if esq is None:
            doador, esq = importar(SEM_ESQUELETO[nome])
            for g in doador.vertex_groups:
                malha.vertex_groups.new(name=g.name)
            mod = malha.modifiers.new("pesos", "DATA_TRANSFER")
            mod.object = doador
            mod.use_vert_data = True
            mod.data_types_verts = {"VGROUP_WEIGHTS"}
            mod.vert_mapping = "POLYINTERP_NEAREST"
            bpy.context.view_layer.objects.active = malha
            bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.context.view_layer.update()
        curto = lambda n: n.split(":")[-1]
        mundo = malha.matrix_world
        v = np.array([mundo @ q.co for q in malha.data.vertices])
        e = PESSOAS[nome][0] / (v[:, 2].max() - v[:, 2].min())
        chao = v[:, 2].min()
        ajuste = Matrix.Scale(e, 4) @ Matrix.Translation((0, 0, -chao))
        self.v0 = (v - [0, 0, chao]) * e
        self.pos0 = {curto(b.name): ajuste @ (esq.matrix_world @ b.head_local) for b in esq.data.bones}
        # dedos, pontas: o peso vai para o osso que sobrou mais perto na corrente
        dono = {}
        for b in esq.data.bones:
            p = b
            while p and curto(p.name) not in OSSOS:
                p = p.parent
            dono[curto(b.name)] = curto(p.name) if p else "Hips"
        pesos = np.zeros((len(v), len(OSSOS)))
        dedo = np.zeros(len(v))
        grupos = {g.index: curto(g.name) for g in malha.vertex_groups}
        for q in malha.data.vertices:
            for g in q.groups:
                o = grupos[g.group]
                pesos[q.index, OSSOS.index(dono.get(o, "Hips"))] += g.weight
                if "Hand" in o and o not in OSSOS and "Thumb" not in o:
                    dedo[q.index] += g.weight
        soma = pesos.sum(axis=1, keepdims=True)
        pesos[soma[:, 0] < 1e-4, 0] = 1.0
        self.pesos = pesos / np.maximum(pesos.sum(axis=1, keepdims=True), 1e-6)
        # mão relaxada: os dedos caem um pouco (viram parte da malha, não têm osso)
        for l, sx in zip(LADOS, (1, -1)):
            no = self.pos0[l + "HandMiddle1"]
            lado = self.pesos[:, OSSOS.index(l + "Hand")] > 0.3
            d = np.maximum((self.v0[:, 0] - no.x) * sx, 0.0) * np.minimum(dedo, 1.0) * lado
            self.v0[:, 2] -= 4.5 * d * d
            self.v0[:, 0] -= sx * 4.0 * d * d
        self.malha, self.esq = malha, esq

    def textura(self, malha):
        img = next(n.image for m in malha.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
        img.scale(512, 512)
        cena = bpy.context.scene
        cena.view_settings.view_transform = "Standard"
        cena.render.image_settings.file_format = "JPEG"
        cena.render.image_settings.quality = 90
        img.save_render(str(DESTINO / (self.nome + ".jpg")))

    # -------------------------------------------------------------- contas da pose
    def fk(self, pose):
        d, quadril = pose
        pos = {"Hips": quadril}
        for o in OSSOS:
            p = PAI[o]
            if p:
                pos[o] = pos[p] + d[p] @ (self.pos0[o] - self.pos0[p])
        return pos

    def vertices(self, pose):
        pos = self.fk(pose)
        r = np.zeros_like(self.v0)
        for k, o in enumerate(OSSOS):
            m = np.array(pose[0][o].to_matrix())
            r += self.pesos[:, k:k + 1] * ((self.v0 - np.array(self.pos0[o])) @ m.T + np.array(pos[o]))
        return r

    def comprimento(self, a, b):
        return (self.pos0[a] - self.pos0[b]).length

    def mirar(self, d, osso, filho, direcao):
        d[osso] = (self.pos0[filho] - self.pos0[osso]).normalized().rotation_difference(direcao.normalized())

    def braco(self, pose, lado, alvo, mao=None, polo=None):
        """Pulso no ponto "alvo" (mundo); mao = para onde os dedos apontam."""
        d = pose[0]
        sx = 1 if lado == "Left" else -1
        ombro = self.fk(pose)[lado + "Arm"]
        a, b = self.comprimento(lado + "Arm", lado + "ForeArm"), self.comprimento(lado + "ForeArm", lado + "Hand")
        v = alvo - ombro
        dist = max(min(v.length, (a + b) * 0.985), abs(a - b) + 0.02)
        v.normalize()
        x = (a * a - b * b + dist * dist) / (2 * dist)
        h = math.sqrt(max(a * a - x * x, 0.0))
        p = Vector(polo) if polo else Vector((0.35 * sx, 0.25, -1.0))
        p = (p - v * p.dot(v)).normalized()
        cotovelo = ombro + v * x + p * h
        self.mirar(d, lado + "Arm", lado + "ForeArm", cotovelo - ombro)
        self.mirar(d, lado + "ForeArm", lado + "Hand", ombro + v * dist - cotovelo)
        if mao is None:
            d[lado + "Hand"] = d[lado + "ForeArm"].copy()
        else:
            self.mirar(d, lado + "Hand", lado + "HandMiddle1", Vector(mao))

    def de_clipe(self, quadro):
        d, desvio = quadro
        return {o: q.copy() for o, q in d.items()}, self.pos0["Hips"] + desvio * self.pos0["Hips"].z

    # -------------------------------------------------------------- sentado
    def pernas_sentadas(self, d, quadril):
        for l, sx in zip(LADOS, (1, -1)):
            canela, coxa = self.comprimento(l + "Leg", l + "Foot"), self.comprimento(l + "UpLeg", l + "Leg")
            alto = quadril.z + (self.pos0[l + "UpLeg"] - self.pos0["Hips"]).z
            tornozelo = self.pos0[l + "Foot"].z
            desce = min((canela * 0.99 + tornozelo - alto) / coxa, 0.0)
            plano = math.sqrt(1 - desce * desce)
            self.mirar(d, l + "UpLeg", l + "Leg", Vector((0.16 * sx * plano, -plano, desce)))
            cai = min(max((alto + desce * coxa - tornozelo) / canela, 0.5), 1.0)
            self.mirar(d, l + "Leg", l + "Foot", Vector((0, -math.sqrt(1 - cai * cai), -cai)))
            d[l + "Foot"] = EU.copy()
            d[l + "ToeBase"] = EU.copy()

    def achar_cadeira(self):
        self.quadril = Vector((0, QUADRIL_Y, ASSENTO + 0.1))
        for _ in range(3):
            d = {o: EU.copy() for o in OSSOS}
            self.pernas_sentadas(d, self.quadril)
            v = self.vertices((d, self.quadril))
            bumbum = v[(abs(v[:, 0]) < 0.2) & (v[:, 1] > -0.12)][:, 2].min()
            self.quadril.z += ASSENTO - 0.015 - bumbum
        mao = self.pesos[:, [OSSOS.index(l + o) for l in LADOS for o in ("Arm", "ForeArm", "Hand")]].sum(axis=1) > 0.01
        self.coxa = v[(abs(abs(v[:, 0]) - 0.14) < 0.05) & (v[:, 1] < -0.2) & (v[:, 1] > -0.4) & ~mao][:, 2].max()

    def sentada(self, quadro, forca=0.6):
        """Tronco e braços do clipe na cadeira; forca = quanto do balanço do tronco fica."""
        d = {o: q.copy() for o, q in quadro[0].items()}
        for o in ("Spine", "Spine1", "Spine2"):
            d[o] = EU.slerp(d[o], forca)
        d["Hips"] = EU.copy()
        self.pernas_sentadas(d, self.quadril)
        return d, self.quadril.copy()

    def nas_coxas(self, pose, lados=LADOS):
        for l in lados:
            sx = 1 if l == "Left" else -1
            self.braco(pose, l, Vector((0.15 * sx, -0.25, self.coxa + 0.045)), (-0.1 * sx, -1.0, -0.22))

    def cabeca(self, pose, lado=0.0, baixo=0.0, tomba=0.0):
        """Vira a cabeça (graus), somando ao que ela já faz; o pescoço leva um terço."""
        for o, f in (("Neck", 0.35), ("Head", 1.0)):
            pose[0][o] = girar(Z, lado * f) @ girar(X, baixo * f) @ girar(Y, tomba * f) @ pose[0][o]

    # -------------------------------------------------------------- gravar
    def gravar(self, animacoes):
        for o in list(bpy.data.objects):
            if o not in (self.malha, self.esq):
                bpy.data.objects.remove(o)
        velha = self.malha
        dados = velha.data.copy()
        dados.transform(Matrix())
        for q, p in zip(dados.vertices, self.v0):
            q.co = p
        dados.materials.clear()
        dados.use_auto_smooth = False
        arm = bpy.data.armatures.new("Esqueleto")
        esq = bpy.data.objects.new("Esqueleto", arm)
        bpy.context.scene.collection.objects.link(esq)
        bpy.data.objects.remove(velha)
        bpy.data.objects.remove(self.esq)
        bpy.context.view_layer.objects.active = esq
        bpy.ops.object.mode_set(mode="EDIT")
        for o in OSSOS:
            b = arm.edit_bones.new(o)
            b.head = self.pos0[o]
            b.tail = self.pos0[o] + Vector((0, 0, 0.1))  # todos para cima: repouso sem giro
            if PAI[o]:
                b.parent = arm.edit_bones[PAI[o]]
        bpy.ops.object.mode_set(mode="OBJECT")
        malha = bpy.data.objects.new("Pessoa", dados)
        bpy.context.scene.collection.objects.link(malha)
        malha.vertex_groups.clear()
        for k, o in enumerate(OSSOS):
            g = malha.vertex_groups.new(name=o)
            for i in np.nonzero(self.pesos[:, k] > 0.01)[0]:
                g.add([int(i)], float(self.pesos[i, k]), "REPLACE")
        malha.parent = esq
        malha.modifiers.new("esqueleto", "ARMATURE").object = esq
        bpy.context.scene.render.fps = FPS
        esq.animation_data_create()
        base = {o: arm.bones[o].matrix_local.to_quaternion() for o in OSSOS}
        for b in esq.pose.bones:
            b.rotation_mode = "QUATERNION"
        for nome, quadros in animacoes.items():
            acao = bpy.data.actions.new(nome)
            acao.use_fake_user = True
            n = len(quadros)
            tempos = np.arange(n, dtype=float)
            canais = {}
            for o in OSSOS:
                ant = None
                linhas = []
                for d, _q in quadros:
                    pai = d[PAI[o]] if PAI[o] else EU
                    q = base[o].inverted() @ pai.inverted() @ d[o] @ base[o]
                    if ant and ant.dot(q) < 0:
                        q = -q
                    ant = q.copy()
                    linhas.append(q[:])
                canais['pose.bones["%s"].rotation_quaternion' % o] = np.array(linhas)
            inv = base["Hips"].inverted()
            canais['pose.bones["Hips"].location'] = np.array([(inv @ (q - self.pos0["Hips"]))[:] for _d, q in quadros])
            for caminho, valores in canais.items():
                for c in range(valores.shape[1]):
                    f = acao.fcurves.new(caminho, index=c, action_group=caminho.split('"')[1])
                    f.keyframe_points.add(n)
                    f.keyframe_points.foreach_set("co", np.stack([tempos, valores[:, c]], axis=1).ravel())
                    f.keyframe_points.foreach_set("interpolation", np.ones(n, dtype=int))
                    f.update()
            esq.animation_data.action = acao
        bpy.ops.object.select_all(action="DESELECT")
        esq.select_set(True)
        malha.select_set(True)
        bpy.ops.export_scene.gltf(
            filepath=str(DESTINO / (self.nome + ".glb")), export_format="GLB", use_selection=True, export_materials="NONE",
            export_skins=True, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True,
            export_optimize_animation_size=True, export_anim_single_armature=True, export_def_bones=False)
        print("PRONTO", self.nome, len(dados.polygons), "tri", len(animacoes), "animacoes",
              (DESTINO / (self.nome + ".glb")).stat().st_size // 1024, "KB")


# ------------------------------------------------------------------ animações
def ciclo(clipe, n):
    """n + 1 quadros do clipe (que é um ciclo), esticado para caber."""
    m = len(clipe) - 1
    return [clipe[int(round(k * m / n)) % m] for k in range(n + 1)]


def misturar(a, b, t):
    return {o: a[0][o].slerp(b[0][o], t) for o in OSSOS}, a[1].lerp(b[1], t)


def sentadas(p, lib):
    p.achar_cadeira()
    parado, r = lib["Sitting_Idle_Loop"], {}

    def base(n, forca=0.5):
        return [p.sentada(q, forca) for q in ciclo(parado, n)]

    def onda(k, n, vezes, fase=0.0):
        return math.sin(2 * math.pi * (vezes * k / n + fase))

    # digitando: rajadas de tecla, uma mão e depois a outra; olha o teclado de vez em quando
    n = 8 * FPS
    quadros = base(n, 0.4)
    for k, pose in enumerate(quadros):
        ritmo = 0.35 + 0.65 * max(0.0, onda(k, n, 3))
        p.cabeca(pose, 5 * onda(k, n, 1), 7 + 9 * suave(onda(k, n, 2, 0.3) * 2 - 1) + 1.0 * onda(k, n, 8))
        for l, sx, f in (("Left", 1, 0.0), ("Right", -1, 0.5)):
            bate = onda(k, n, 27, f) * ritmo
            alvo = TECLADO.copy()
            alvo.x = (alvo.x + 0.02 * onda(k, n, 5, f * 0.7)) * sx
            alvo.y += 0.012 * onda(k, n, 4, f)
            alvo.z += 0.009 * bate
            p.braco(pose, l, alvo, (-0.12 * sx, -1.0, -0.14 - 0.10 * bate))
    r["sentado_digitando"] = quadros

    # lendo a tela: uma mão no teclado, a outra na coxa, cabeça passeando
    n = 6 * FPS
    quadros = base(n)
    for k, pose in enumerate(quadros):
        p.cabeca(pose, 16 * onda(k, n, 1), 3 + 3 * onda(k, n, 2, 0.2))
        p.braco(pose, "Right", Vector((-TECLADO.x, TECLADO.y, TECLADO.z)), (0.12, -1.0, -0.14))
        p.nas_coxas(pose, ["Left"])
    r["sentado_lendo"] = quadros

    # pensando: mão no queixo
    n = 6 * FPS
    quadros = base(n)
    for k, pose in enumerate(quadros):
        for o, g in (("Spine", 3), ("Spine1", 6), ("Spine2", 9)):
            pose[0][o] = girar(X, g) @ pose[0][o]
        p.cabeca(pose, 6 * onda(k, n, 1), 6 + 2 * onda(k, n, 2), 5)
        cab = p.fk(pose)["Head"]
        frente = pose[0]["Head"] @ Vector((0, -1, 0))
        queixo = cab + frente * 0.10 + Vector((-0.03, -0.03, -0.085 + 0.004 * onda(k, n, 6)))
        p.braco(pose, "Right", queixo, (0.35, 0.15, 1.0), (-0.4, -0.3, -1.0))
        p.braco(pose, "Left", Vector((0.02, -0.26, p.coxa + 0.10)), (-1.0, -0.25, -0.1))
    r["sentado_pensando"] = quadros

    # espreguiçando: braços para cima e para trás (uma vez)
    n = int(3.6 * FPS)
    quadros = base(n)
    for k, pose in enumerate(quadros):
        t = k / n
        s = suave(t / 0.35) * (1 - suave((t - 0.68) / 0.32))
        for o, g in (("Spine", -3), ("Spine1", -5), ("Spine2", -7)):
            pose[0][o] = girar(X, g * s) @ pose[0][o]
        p.cabeca(pose, 0, -14 * s, 4 * s)
        for l, sx in zip(LADOS, (1, -1)):
            ombro = p.fk(pose)[l + "Arm"]
            a = Vector((TECLADO.x * sx, TECLADO.y, TECLADO.z))
            b = ombro + Vector((0.10 * sx, -0.05, 0.50))
            meio = ombro + Vector((0.30 * sx, -0.32, 0.08))
            alvo = a.lerp(meio, s).lerp(meio.lerp(b, s), s)
            p.braco(pose, l, alvo, Vector((-0.12 * sx, -1.0, -0.14)).lerp(Vector((-0.5 * sx, 0.1, 1.0)), s),
                    Vector((0.35 * sx, 0.25, -1.0)).lerp(Vector((1.0 * sx, -0.2, 0.0)), s))
    r["sentado_espreguicando"] = quadros

    # ouvindo: mãos nas coxas, respira, cabeça um pouco de lado
    n = 5 * FPS
    quadros = base(n, 0.8)
    for k, pose in enumerate(quadros):
        p.cabeca(pose, 3 * onda(k, n, 1), -2 + 3 * suave(onda(k, n, 2) * 2 - 1), 4 * onda(k, n, 1, 0.25))
        p.nas_coxas(pose)
    r["sentado_ouvindo"] = quadros

    # falando: o clipe da biblioteca, sem deixar a mão entrar na perna
    quadros = []
    for q in lib["Sitting_Talking_Loop"]:
        pose = p.sentada(q, 0.8)
        pos = p.fk(pose)
        for l in LADOS:
            mao = pos[l + "Hand"]
            piso = p.coxa + 0.055
            if mao.z < piso or mao.y > -0.12:
                alvo = Vector((mao.x, min(mao.y, -0.12), max(mao.z, piso)))
                p.braco(pose, l, alvo, pose[0][l + "Hand"] @ (p.pos0[l + "HandMiddle1"] - p.pos0[l + "Hand"]))
        quadros.append(pose)
    r["sentado_falando"] = quadros

    def cabecada(nome, seg, fn, tronco=None):
        m = int(seg * FPS)
        lista = base(m, 0.8)
        for k, pose in enumerate(lista):
            if tronco:
                tronco(pose, k / m)
            fn(pose, k / m)
            p.nas_coxas(pose)
        r[nome] = lista

    env = lambda t: suave(t / 0.15) * (1 - suave((t - 0.8) / 0.2))
    cabecada("sentado_concordando", 1.5, lambda q, t: p.cabeca(q, 0, env(t) * (6 + 11 * math.sin(t * 2 * math.pi * 2.5))))
    cabecada("sentado_negando", 1.6, lambda q, t: p.cabeca(q, env(t) * 20 * math.sin(t * 2 * math.pi * 2.5), 3 * env(t)))

    # susto: joga o tronco para trás e levanta as mãos
    n = int(1.6 * FPS)
    quadros = base(n)
    for k, pose in enumerate(quadros):
        t = k / n
        s = suave(t / 0.12) * (1 - suave((t - 0.45) / 0.55))
        for o in ("Spine", "Spine1", "Spine2"):
            pose[0][o] = girar(X, -5 * s) @ pose[0][o]
        p.cabeca(pose, 0, -8 * s)
        for l, sx in zip(LADOS, (1, -1)):
            a = Vector((0.15 * sx, -0.25, p.coxa + 0.045))
            b = p.fk(pose)[l + "Arm"] + Vector((0.10 * sx, -0.30, -0.06))
            p.braco(pose, l, a.lerp(b, s), Vector((-0.1 * sx, -1.0, -0.22)).lerp(Vector((0.1 * sx, -0.35, 1.0)), s))
    r["sentado_susto"] = quadros

    # sentando: o clipe leva o corpo de pé até a cadeira desta peça
    clipe = lib["Sitting_Enter"]
    m = len(clipe) - 1
    fim, final = p.de_clipe(clipe[-1]), r["sentado_ouvindo"][0]
    quadros = []
    for k, q in enumerate(clipe):
        d, quadril = p.de_clipe(q)
        s = suave((k / m - 0.35) / 0.6)
        pe = quadril.copy()
        pe.x, pe.y = p.quadril.x + (quadril - fim[1]).x, p.quadril.y + (quadril - fim[1]).y
        quadros.append(misturar((d, pe), final, s))
    r["sentando"] = quadros
    frente = quadros[0][1].y
    print("SENTANDO", p.nome, "comeca %.2f m a frente do meio da cadeira" % -frente)
    return r


def em_pe(p, lib):
    r = {}
    for nome, clipe in (("parado", "Idle_Loop"), ("falando", "Idle_Talking_Loop"), ("bracos_cruzados", "Idle_FoldArms_Loop"),
                        ("negando", "Idle_No_Loop"), ("concordando", "Yes"), ("entregando", "Interact"), ("andando", "Walk_Loop")):
        r[nome] = [p.de_clipe(q) for q in lib[clipe]]
        if nome != "andando":
            # a biblioteca para em pose de luta, de perna aberta: aqui é escritório
            for d, _q in r[nome]:
                for l in LADOS:
                    for o in ("UpLeg", "Leg"):
                        d[l + o] = d[l + o].slerp(EU, 0.8)
                    d[l + "Foot"], d[l + "ToeBase"] = EU.copy(), EU.copy()
        # pé no chão: o corpo de cada um tem perna de um tamanho
        pe = min(min(p.fk(q)[l + "Foot"].z - p.pos0[l + "Foot"].z for l in LADOS) for q in r[nome])
        r[nome] = [(d, q - Vector((0, 0, pe))) for d, q in r[nome]]
    parado = r["parado"]

    def gesto(nome, seg, fn):
        n = int(seg * FPS)
        m = len(parado) - 1
        lista = [misturar(parado[k % m], parado[k % m], 0) for k in range(n + 1)]
        for k, pose in enumerate(lista):
            fn(pose, k / n)
        r[nome] = lista

    def levar(pose, lado, destino, s, mao, polo=None):
        pos = p.fk(pose)
        fica = pose[0][lado + "Hand"] @ (p.pos0[lado + "HandMiddle1"] - p.pos0[lado + "Hand"]).normalized()
        sx = 1 if lado == "Left" else -1
        p.braco(pose, lado, pos[lado + "Hand"].lerp(pos[lado + "Arm"] + Vector(destino), s),
                fica.lerp(Vector(mao).normalized(), s), polo or (0.35 * sx, 0.45, -1.0))

    def acenar(pose, t):
        s = suave(t / 0.2) * (1 - suave((t - 0.78) / 0.22))
        b = math.sin(t * 2 * math.pi * 4) * s
        levar(pose, "Right", (-0.20 - 0.06 * b, -0.20, 0.16), s, (-0.45 * b, -0.1, 1.0), (-1.0, 0.1, -0.7))
        p.cabeca(pose, 0, 0, 4 * s)

    def apontar(pose, t):
        s = suave(t / 0.22) * (1 - suave((t - 0.72) / 0.28))
        levar(pose, "Right", (-0.12, -0.50, 0.02 + 0.015 * math.sin(t * 20)), s, (0.0, -1.0, 0.05))
        p.cabeca(pose, 0, 4 * s)

    def susto(pose, t):
        s = suave(t / 0.1) * (1 - suave((t - 0.45) / 0.55))
        for o in ("Spine", "Spine1", "Spine2"):
            pose[0][o] = girar(X, -5 * s) @ pose[0][o]
        p.cabeca(pose, 0, -6 * s)
        levar(pose, "Left", (0.10, -0.30, -0.08), s, (0.1, -0.3, 1.0))
        levar(pose, "Right", (-0.10, -0.30, -0.08), s, (-0.1, -0.3, 1.0))

    gesto("acenando", 2.2, acenar)
    gesto("apontando", 2.0, apontar)
    gesto("susto", 1.6, susto)
    return r


LIB = ler_biblioteca(UAL1, MAPA1, ["Idle_Loop", "Idle_Talking_Loop", "Interact", "Walk_Loop", "Sitting_Enter",
                                   "Sitting_Idle_Loop", "Sitting_Talking_Loop"])
LIB.update(ler_biblioteca(UAL2, MAPA2, ["Idle_FoldArms_Loop", "Idle_No_Loop", "Yes"]))
for NOME in (ARGS[3:] or PESSOAS):
    pessoa = Pessoa(NOME)
    anim = {}
    if PESSOAS[NOME][1]:
        anim.update(sentadas(pessoa, LIB))
    if PESSOAS[NOME][2]:
        anim.update(em_pe(pessoa, LIB))
    pessoa.gravar(anim)
