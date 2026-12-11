class_name MundoEmbaralhado
extends Node
## Mundo embaralhado: depois do boss do galpão, as portas do prédio passam a levar a cômodos
## sorteados (e nascem portas novas nas paredes). Os cômodos e as portas vêm de
## dados/mundo/comodos.json, gerado da planta (tests/_exportar_planta.gd + ferramentas da planta).
##
## Como funciona no jogo:
## - Cada porta do mapa tem dois lados (um em cada cômodo). Uma parte delas continua normal;
##   nas outras, atravessar a porta leva o jogador para o lado de outra porta, em outro cômodo.
## - Portas novas (moldura com luz rosa) nascem em pontos sorteados das paredes e também levam longe.
## - Os monstros nascem no cômodo em que o jogador está (pontos dele e as portas dele), e os que
##   ficaram para trás vêm atrás pela mesma porta, uns segundos depois.
## - Boss provisório: entrar no galpão da marcenaria acorda um Pesado com muita vida (tamanho normal: o corpo e a cabeça
##   de colisão são do tamanho do modelo). Quando ele cai,
##   fala, a tela escurece, o jogador volta para o começo e o mundo embaralha.

const ARQUIVO := "res://dados/mundo/comodos.json"
const SALA_BOSS := "Galpão da marcenaria"
const VIDA_BOSS := 4000.0
const PORTAS_NOVAS := 1  # por cômodo de 12 m² ou mais
const MANTER := 0.5  # parte das portas do mapa que continua levando para o lugar de sempre
const DIST_ABRIR := 2.2
const ATRASO_SEGUIR := Vector2(1.5, 4.0)
## Fala provisória do boss (trocar quando o boss de verdade existir).
const FALA := [
	"Hehe... você achou mesmo que esse prédio tinha saída?",
	"Os deuses da rede reescreveram cada porta daqui.",
	"Volta pro começo. Quero ver você achar o caminho agora.",
]

signal embaralhou(semente: int)

var jogador: Jogador
var horda: Horda
var progressao: Progressao
var construtor: Construtor
var ativo := false  # mundo já embaralhado
var semente := 0
var comodos: Dictionary = {}  # id -> {nome, andar, y, cel: {Vector2i: y}}
var portas: Array = []  # do json
var spawns: Array = []
## Lados de saída: [{grupo, room, pos: Vector3, dir: Vector3 (para dentro do cômodo), nova: bool, no}]
var lados: Array = []
var destino: Dictionary = {}  # índice do lado -> índice do lado de chegada
var boss: Zumbi
var boss_feito := false
var _boss_acordado := false
var comodo_atual := -1

var _id_boss := -1
var _porta_perto := -1
var _passando := false
var _aviso: Label
var _lado_antes: Dictionary = {}  # grupo -> lado do jogador (+1/-1) na última vez
var _espera := 0.0
var _hud: CanvasLayer
var _fala: Label
var _preto: ColorRect
var _fonte := SystemFont.new()
var _novas: Node3D
var _mat_porta: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


static func tem_dados(nome_mapa: String) -> bool:
	if not FileAccess.file_exists(ARQUIVO):
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return d is Dictionary and d.get("mapa", "") == nome_mapa


func ligar(j: Jogador, h: Horda, prog: Progressao, c: Construtor, hud: CanvasLayer) -> void:
	jogador = j
	horda = h
	progressao = prog
	construtor = c
	_hud = hud
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 800
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	for r in d["comodos"]:
		var cel := {}
		for q in r["cel"]:
			cel[Vector2i(int(q[0]), int(q[1]))] = float(q[2])
		comodos[int(r["id"])] = {"nome": r["nome"], "andar": int(r["andar"]), "y": float(r["y"]), "m2": float(r["m2"]), "cel": cel}
		if r["nome"] == SALA_BOSS:
			_id_boss = int(r["id"])
	portas = d["portas"]
	spawns = d["spawns"]
	_novas = Node3D.new()
	_novas.name = "PortasNovas"
	add_child(_novas)
	_montar_hud()


func desligar() -> void:
	for n in [_fala, _preto, _aviso]:
		if is_instance_valid(n):
			n.queue_free()


# ------------------------------------------------------------------ onde o jogador está
func comodo_em(p: Vector3) -> int:
	var k := Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0))
	var melhor := -1
	var melhor_d := 99.0
	for id in comodos:
		var cel: Dictionary = comodos[id]["cel"]
		for dx in [0, -1, 1]:
			for dz in [0, -1, 1]:
				var kk := k + Vector2i(dx, dz)
				if cel.has(kk):
					var dy := absf(float(cel[kk]) - p.y)
					if dy < 1.2 and dy + absf(dx) * 0.3 + absf(dz) * 0.3 < melhor_d:
						melhor_d = dy + absf(dx) * 0.3 + absf(dz) * 0.3
						melhor = id
	return melhor


func nome_do_comodo(id: int) -> String:
	return comodos[id]["nome"] if comodos.has(id) else "?"


# ------------------------------------------------------------------ embaralhar
## Sorteia o mundo. Mesma semente = mesmo mundo.
func embaralhar(s: int) -> void:
	semente = s
	_rng.seed = s
	for n in _novas.get_children():
		n.queue_free()
	lados.clear()
	destino.clear()
	_lado_antes.clear()
	# grupos de porta do mapa (fila de portas de vidro conta como uma só)
	var grupos := {}
	for i in portas.size():
		var g := int(portas[i]["grupo"])
		if not grupos.has(g):
			grupos[g] = []
		grupos[g].append(i)
	for g in grupos:
		var p: Dictionary = portas[grupos[g][grupos[g].size() / 2]]  # a do meio do grupo
		var dois_lados: bool = p["lados"].size() >= 2
		if dois_lados and _rng.randf() < MANTER:
			continue  # continua normal
		if p["tipo"] == "porta_vidro":
			continue  # porta de vidro (dá para ver o outro lado): sempre normal
		for i in grupos[g]:
			_marcar_porta_do_mapa(portas[i])
		for l in p["lados"]:
			var n := Vector3(l["n"][0], 0, l["n"][1]).normalized()
			var y := _y_em(int(l["room"]), Vector3(l["p"][0], 0, l["p"][1]))
			lados.append({"grupo": g, "room": int(l["room"]), "pos": Vector3(l["p"][0], y, l["p"][1]), "dir": n, "nova": false})
	# portas novas nas paredes
	var ids: Array = comodos.keys()
	ids.sort()
	for id in ids:
		var quantas := PORTAS_NOVAS if float(comodos[id]["m2"]) >= 12.0 else 0
		if not lados.any(func(l: Dictionary) -> bool: return l["room"] == id):
			quantas = maxi(quantas, 1)  # todo cômodo precisa de pelo menos uma saída
		for k in quantas:
			_porta_nova(id)
	# liga tudo. Primeiro junta em grupos os cômodos que as portas normais já ligam; depois liga
	# cada grupo a um grupo já alcançado (assim dá para chegar em todo cômodo); o resto vira pares.
	var livres := range(lados.size())
	var grupo_de := {}
	for id in ids:
		grupo_de[id] = id
	var achar := func(x: int) -> int:
		while grupo_de[x] != x:
			x = grupo_de[x]
		return x
	var grupos_emb := {}
	for l in lados:
		grupos_emb[l["grupo"]] = true
	for p in portas:
		if grupos_emb.has(int(p["grupo"])) or p["lados"].size() < 2:
			continue
		var r1: int = achar.call(int(p["lados"][0]["room"]))
		var r2: int = achar.call(int(p["lados"][1]["room"]))
		if comodos.has(r1) and comodos.has(r2) and r1 != r2:
			grupo_de[r1] = r2
	var comps := {}
	for id in ids:
		var g: int = achar.call(id)
		if not comps.has(g):
			comps[g] = []
		comps[g].append(id)
	var inicio := comodo_em(construtor.posicao_inicio())
	var ordem: Array = comps.keys()
	_embaralhar_lista(ordem)
	var g0: int = achar.call(inicio) if comodos.has(inicio) else ordem[0]
	ordem.erase(g0)
	var alcancados: Array = comps[g0].duplicate()
	for g in ordem:
		var membros: Array = comps[g]
		var a := -1
		for r in membros:
			a = _livre_de(r, livres)
			if a >= 0:
				break
		if a < 0:
			for r in membros:
				a = _porta_nova(r)
				if a >= 0:
					livres.append(a)
					break
		var b := -1
		if a >= 0:
			var cands: Array = alcancados.filter(func(x: int) -> bool: return _livre_de(x, livres) >= 0)
			if not cands.is_empty():
				b = _livre_de(cands[_rng.randi() % cands.size()], livres)
			else:
				var tent: Array = alcancados.duplicate()
				_embaralhar_lista(tent)
				for r in tent:
					b = _porta_nova(r)
					if b >= 0:
						livres.append(b)
						break
		if a >= 0 and b >= 0:
			_ligar(a, b, livres)
		else:
			push_warning("Mundo: grupo de cômodos sem porta para ligar: %s" % str(membros))
		alcancados.append_array(membros)
	_embaralhar_lista(livres)
	while livres.size() >= 2:
		var a: int = livres.pop_back()
		var j := livres.size() - 1
		while j > 0 and lados[livres[j]]["room"] == lados[a]["room"]:
			j -= 1
		var b: int = livres[j]
		livres.remove_at(j)
		_ligar(a, b, livres)
	for a in livres:  # sobrou uma: vai só de ida para um lugar sorteado
		destino[a] = _rng.randi() % lados.size()
	ativo = true
	embaralhou.emit(s)


func _ligar(a: int, b: int, livres: Array) -> void:
	destino[a] = b
	destino[b] = a
	livres.erase(a)
	livres.erase(b)


func _livre_de(room: int, livres: Array) -> int:
	for i in livres:
		if lados[i]["room"] == room:
			return i
	return -1


func _embaralhar_lista(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


func _y_em(room: int, p: Vector3) -> float:
	var cel: Dictionary = comodos[room]["cel"]
	var k := Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0))
	for r in [0, 1, 2]:
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if cel.has(k + Vector2i(dx, dz)):
					return float(cel[k + Vector2i(dx, dz)])
	return float(comodos[room]["y"])


## Porta nova numa parede de verdade do cômodo: parede reta, larga e alta atrás, chão livre na
## frente, longe das outras portas. A porta fica colada na face da parede (não fura para o outro
## lado). Devolve o índice do lado, ou -1 se o cômodo não tem parede boa.
func _porta_nova(room: int) -> int:
	var cel: Dictionary = comodos[room]["cel"]
	var borda: Array = []
	for k in cel:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not cel.has(k + d) and cel.has(k - d) and cel.has(k - d * 2):
				borda.append([k, d])
	_embaralhar_lista(borda)
	var espaco := get_viewport().find_world_3d().direct_space_state
	for c in borda.slice(0, 60):
		var k: Vector2i = c[0]
		var d: Vector2i = c[1]
		var fora := Vector3(d.x, 0, d.y)
		var lado := Vector3(-fora.z, 0, fora.x)
		var chao := float(cel[k])
		var centro := Vector3(k.x * 0.5, chao, k.y * 0.5)
		# parede reta atrás: 6 raios (3 alturas × 2 lados) batem na mesma distância, de frente
		var dist := -1.0
		var boa := true
		for h in [0.35, 1.2, 2.25]:
			for s in [-0.6, 0.6]:
				var de: Vector3 = centro + Vector3(0, h, 0) + lado * s
				var r := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + fora * 1.2, 1))
				if r.is_empty() or (r["normal"] as Vector3).dot(-fora) < 0.95:
					boa = false
					break
				var dd: float = ((r["position"] as Vector3) - de).dot(fora)
				if dist < 0.0:
					dist = dd
				elif absf(dd - dist) > 0.04:
					boa = false
					break
			if not boa:
				break
		if not boa or dist < 0.05:
			continue
		var face := centro + fora * dist
		# longe de outras portas (do mapa e novas)
		var perto := false
		for l in lados:
			if (l["pos"] as Vector3).distance_to(face - fora * 0.95) < 2.6:
				perto = true
				break
		for p in portas:
			if Vector3(p["c"][0], chao, p["c"][2]).distance_to(face) < 2.0:
				perto = true
				break
		if perto:
			continue
		# chão livre na frente (sem móvel, sem objeto)
		var q := PhysicsShapeQueryParameters3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(1.1, 1.7, 1.1)
		q.shape = caixa
		q.collision_mask = 1 | 2
		q.transform = Transform3D(Basis(), face - fora * 0.7 + Vector3(0, 1.0, 0))
		if not espaco.intersect_shape(q, 1).is_empty():
			continue
		var no := _modelo_porta()
		_novas.add_child(no)
		no.global_position = face
		no.look_at(face - fora, Vector3.UP)  # a frente (-Z) olha para dentro do cômodo
		lados.append({"grupo": -1, "room": room, "pos": face - fora * 1.0 + Vector3(0, 0.02, 0), "dir": -fora,
			"nova": true, "porta": face, "no": no})
		return lados.size() - 1
	return -1


## Porta de madeira lilás com batente escuro, maçaneta e luz rosa vazando pela fresta.
## A origem fica na face da parede; tudo cresce para a frente (-Z), no máximo 7 cm.
func _material_rosa() -> StandardMaterial3D:
	if _mat_porta == null:
		_mat_porta = StandardMaterial3D.new()
		_mat_porta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_porta.albedo_color = Color("#FF5FA8")
	return _mat_porta


func _modelo_porta() -> Node3D:
	_material_rosa()
	var raiz := Node3D.new()
	raiz.name = "PortaNova"
	var cor := func(c: String) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c)
		m.roughness = 0.9
		return m
	var batente: StandardMaterial3D = cor.call("#5B3A55")
	var folha_mat: StandardMaterial3D = cor.call("#D9C6EC")
	var almofada: StandardMaterial3D = cor.call("#C4ACDD")
	var metal: StandardMaterial3D = cor.call("#E8D58A")
	var partes := [
		# batente (moldura) em volta do vão 0,9 × 2,1
		[Vector3(0.09, 2.2, 0.07), Vector3(-0.495, 1.1, -0.035), batente],
		[Vector3(0.09, 2.2, 0.07), Vector3(0.495, 1.1, -0.035), batente],
		[Vector3(1.08, 0.1, 0.07), Vector3(0, 2.15, -0.035), batente],
		# luz rosa atrás da folha (aparece pelas frestas e quando a porta abre)
		[Vector3(0.9, 2.08, 0.01), Vector3(0, 1.05, -0.006), _mat_porta],
	]
	for p in partes:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[0]
		bm.material = p[2]
		mi.mesh = bm
		mi.position = p[1]
		raiz.add_child(mi)
	# folha: gira na dobradiça (lado esquerdo visto de dentro do cômodo)
	var dobradica := Node3D.new()
	dobradica.name = "Dobradica"
	dobradica.position = Vector3(0.44, 0, -0.03)
	raiz.add_child(dobradica)
	var folha := [
		[Vector3(0.86, 2.04, 0.04), Vector3(-0.44, 1.05, 0.0), folha_mat],
		[Vector3(0.6, 0.78, 0.012), Vector3(-0.44, 1.52, -0.024), almofada],
		[Vector3(0.6, 0.62, 0.012), Vector3(-0.44, 0.52, -0.024), almofada],
		[Vector3(0.05, 0.05, 0.07), Vector3(-0.8, 1.0, -0.04), metal],
		[Vector3(0.14, 0.035, 0.035), Vector3(-0.76, 1.0, -0.075), metal],
	]
	for p in folha:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[0]
		bm.material = p[2]
		mi.mesh = bm
		mi.position = p[1]
		dobradica.add_child(mi)
	# fresta de luz embaixo da porta, no chão
	var fresta := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.9, 0.5)
	qm.orientation = PlaneMesh.FACE_Y
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mf.albedo_color = Color(1.0, 0.37, 0.66, 0.35)
	qm.material = mf
	fresta.mesh = qm
	fresta.position = Vector3(0, 0.012, -0.28)
	raiz.add_child(fresta)
	return raiz


## Luz rosa nos batentes de uma porta do mapa que foi embaralhada (para o jogador saber).
func _marcar_porta_do_mapa(pt: Dictionary) -> void:
	_material_rosa()
	var c := Vector3(pt["c"][0], pt["c"][1], pt["c"][2])
	var u := Vector3(pt["u"][0], 0, pt["u"][1])
	var meia := float(pt["larg"]) * 0.5
	for s in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, 2.2, float(pt["esp"]) + 0.06)
		bm.material = _mat_porta
		mi.mesh = bm
		_novas.add_child(mi)
		mi.global_position = c + u * (meia + 0.05) * s + Vector3(0, 1.1, 0)  # na parede, colada no vão
		mi.look_at(mi.global_position + u, Vector3.UP)
		mi.rotate_object_local(Vector3.UP, PI * 0.5)
	var topo := MeshInstance3D.new()
	var bt := BoxMesh.new()
	bt.size = Vector3(meia * 2.0 + 0.18, 0.08, float(pt["esp"]) + 0.06)
	bt.material = _mat_porta
	topo.mesh = bt
	_novas.add_child(topo)
	topo.global_position = c + Vector3(0, minf(2.25, 2.2), 0)
	topo.look_at(topo.global_position + Vector3(-u.z, 0, u.x), Vector3.UP)


# ------------------------------------------------------------------ cada quadro
func _physics_process(delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	var p := jogador.global_position
	var agora := comodo_em(p)
	if agora >= 0:
		comodo_atual = agora
	_conferir_boss()
	if not ativo:
		_aviso.visible = false
		return
	_espera = maxf(_espera - delta, 0.0)
	# porta nova perto e na frente da câmera: aviso "E: abrir"
	_porta_perto = -1
	if _espera <= 0.0 and not _passando:
		var olhar := -jogador.camera.global_basis.z
		for i in lados.size():
			var l: Dictionary = lados[i]
			if not l["nova"]:
				continue
			var b: Vector3 = l["porta"] + Vector3(0, 1.0, 0)
			var para := b - jogador.camera.global_position
			if absf(p.y - (l["porta"] as Vector3).y) < 1.2 and para.length() < DIST_ABRIR and para.normalized().dot(olhar) > 0.55:
				_porta_perto = i
				break
	_aviso.visible = _porta_perto >= 0
	if _espera > 0.0 or _passando:
		return
	# portas do mapa embaralhadas: atravessou de um lado para o outro
	for i in lados.size():
		var l: Dictionary = lados[i]
		if l["nova"]:
			continue
		var pt: Dictionary = portas[_membro_mais_perto(int(l["grupo"]), p)]
		var c := Vector3(pt["c"][0], pt["c"][1], pt["c"][2])
		var u := Vector3(pt["u"][0], 0, pt["u"][1])
		var n: Vector3 = l["dir"]
		var rel := p - c
		if absf(rel.dot(u)) > float(pt["larg"]) * 0.5 + 0.15 or rel.y < -0.8 or rel.y > 2.5:
			continue
		var dv := rel.dot(n)  # > 0: está do lado deste cômodo
		var chave := "%d_%d" % [l["grupo"], l["room"]]
		var meia := float(pt["esp"]) * 0.5
		if dv > meia + 0.05:
			_lado_antes[chave] = 1
		elif dv < -meia - 0.05 and _lado_antes.get(chave, 0) == 1:
			_lado_antes[chave] = -1
			_atravessar(i, true)
			return


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_E and ativo and _porta_perto >= 0 and not _passando:
		get_viewport().set_input_as_handled()
		_abrir_porta_nova(_porta_perto)
	elif event.keycode == KEY_F7:  # teste: embaralha na hora (sem o boss)
		boss_feito = true
		_boss_acordado = true
		_voltar_ao_comeco()
		horda._anunciar("Mundo embaralhado (semente %d)" % semente)


## Porta nova: a folha abre mostrando a luz rosa, a tela escurece rápido e o jogador chega do outro lado.
func _abrir_porta_nova(i: int) -> void:
	_passando = true
	_aviso.visible = false
	jogador.travado = true
	var no: Node3D = lados[i]["no"]
	var dob := no.get_node("Dobradica") as Node3D
	var tw := create_tween()
	tw.tween_property(dob, "rotation:y", deg_to_rad(-100.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_preto, "color", Color(0.35, 0.05, 0.2, 1.0), 0.25)
	tw.tween_callback(func() -> void:
		dob.rotation.y = 0.0
		_atravessar(i, false))
	tw.tween_interval(0.15)
	tw.tween_property(_preto, "color", Color(0.35, 0.05, 0.2, 0.0), 0.35)
	tw.tween_callback(func() -> void:
		jogador.travado = false
		_passando = false)


func _membro_mais_perto(g: int, p: Vector3) -> int:
	var melhor := g
	var md := 1e9
	for i in portas.size():
		if int(portas[i]["grupo"]) != g:
			continue
		var c := Vector3(portas[i]["c"][0], p.y, portas[i]["c"][2])
		var d := c.distance_squared_to(p)
		if d < md:
			md = d
			melhor = i
	return melhor


## Sai pelo lado "de" e chega no lado ligado a ele, olhando para dentro do cômodo novo.
func _atravessar(de: int, piscar: bool) -> void:
	if not destino.has(de):
		return
	var para: int = destino[de]
	var a: Dictionary = lados[de]
	var b: Dictionary = lados[para]
	var saida := -(a["dir"] as Vector3)  # direção em que o jogador ia
	var chegada: Vector3 = b["dir"]
	var giro := atan2(-chegada.x, -chegada.z) - atan2(-saida.x, -saida.z)
	jogador.global_position = (b["pos"] as Vector3) + Vector3(0, 0.05, 0)
	jogador.rotation.y += giro
	jogador.velocity = jogador.velocity.rotated(Vector3.UP, giro)
	jogador.esquecer_seguro()
	_espera = 0.5
	_lado_antes.clear()
	if not b["nova"]:
		_lado_antes["%d_%d" % [b["grupo"], b["room"]]] = 1
	comodo_atual = int(b["room"])
	_trazer_monstros(b["pos"])
	if piscar:  # porta do mapa: clarão rosa rápido para o jogador perceber que mudou de lugar
		_preto.color = Color(0.35, 0.05, 0.2, 0.85)
		var tw := create_tween()
		tw.tween_property(_preto, "color", Color(0.35, 0.05, 0.2, 0.0), 0.45)
	horda._anunciar(nome_do_comodo(comodo_atual))


## Os monstros que ficaram em outro cômodo vêm atrás pela mesma porta, aos poucos.
func _trazer_monstros(pos: Vector3) -> void:
	if horda == null:
		return
	for z in horda.vivos:
		if not is_instance_valid(z) or z.morto or z == boss:
			continue
		if comodo_em(z.global_position) == comodo_atual:
			continue
		var t := get_tree().create_timer(_rng.randf_range(ATRASO_SEGUIR.x, ATRASO_SEGUIR.y))
		t.timeout.connect(func() -> void:
			if is_instance_valid(z) and not z.morto and comodo_em(z.global_position) != comodo_atual:
				z.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.05, randf_range(-0.3, 0.3))
				z.velocity = Vector3.ZERO)


## Onde os monstros nascem com o mundo embaralhado: pontos do cômodo atual e as portas dele.
func pontos_de_nascimento() -> Array:
	var lista: Array = []
	for s in spawns:
		if int(s["room"]) == comodo_atual:
			lista.append({"pos": Vector3(s["x"], s["y"], s["z"]), "giro": 0.0, "area": s["area"]})
	for l in lados:
		if l["room"] == comodo_atual:
			lista.append({"pos": l["pos"], "giro": 0.0, "area": "porta"})
	return lista


# ------------------------------------------------------------------ boss provisório
func _conferir_boss() -> void:
	if boss_feito or horda == null:
		return
	if not _boss_acordado:
		if comodo_atual == _id_boss and _id_boss >= 0:
			_boss_acordado = true
			_acordar_boss()
		return
	if not is_instance_valid(boss) or boss.morto:
		boss_feito = true
		_boss_caiu()


func _acordar_boss() -> void:
	var p := jogador.global_position
	var melhor := Vector3.INF
	for s in spawns:
		if int(s["room"]) != _id_boss:
			continue
		var q := Vector3(s["x"], s["y"], s["z"])
		if melhor == Vector3.INF or q.distance_to(p) > melhor.distance_to(p):
			melhor = q
	if melhor == Vector3.INF:
		melhor = p + (-jogador.global_basis.z) * 8.0
	boss = horda.nascer(ModeloZumbi.Tipo.PESADO, false, melhor)
	boss.vida_max = VIDA_BOSS
	boss.vida = VIDA_BOSS
	boss.set_meta("boss", true)
	horda._anunciar("O Capataz da Estase acordou!")


func _boss_caiu() -> void:
	jogador.travado = true
	horda.ligada = false
	for z in horda.vivos.duplicate():  # a fala é em paz: some todo mundo
		if is_instance_valid(z):
			z.queue_free()
	horda.vivos.clear()
	var tw := create_tween()
	for linha in FALA:
		tw.tween_callback(func() -> void: _falar(linha))
		tw.tween_interval(2.6)
	tw.tween_callback(func() -> void: _fala.visible = false)
	tw.tween_property(_preto, "color:a", 1.0, 0.8)
	tw.tween_callback(_voltar_ao_comeco)
	tw.tween_interval(0.6)
	tw.tween_property(_preto, "color:a", 0.0, 1.0)
	tw.tween_callback(func() -> void:
		jogador.travado = false
		horda.ligada = true
		horda._anunciar("O prédio mudou. Ache o caminho."))


func _falar(txt: String) -> void:
	_fala.text = txt
	_fala.visible = true
	_fala.modulate.a = 0.0
	var tw := _fala.create_tween()
	tw.tween_property(_fala, "modulate:a", 1.0, 0.25)


func _voltar_ao_comeco() -> void:
	for z in horda.vivos.duplicate():
		if is_instance_valid(z):
			z.queue_free()
	horda.vivos.clear()
	if progressao:
		for a in progressao.areas():
			progressao.liberar(a)
	jogador.global_position = construtor.posicao_inicio()
	jogador.rotation.y = construtor.giro_inicio()
	jogador.velocity = Vector3.ZERO
	jogador.esquecer_seguro()
	embaralhar(randi())
	comodo_atual = comodo_em(jogador.global_position)


func _montar_hud() -> void:
	_preto = ColorRect.new()
	_preto.name = "TelaPreta"
	_preto.color = Color(0, 0, 0, 0)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(_preto)
	_fala = Label.new()
	_fala.name = "FalaBoss"
	_fala.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_fala.offset_left = -520
	_fala.offset_right = 520
	_fala.offset_top = -210
	_fala.offset_bottom = -130
	_fala.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fala.add_theme_font_override("font", _fonte)
	_fala.add_theme_font_size_override("font_size", 30)
	_fala.add_theme_color_override("font_color", Color("#FFD6E8"))
	_fala.add_theme_color_override("font_outline_color", Color("#2A0F1E"))
	_fala.add_theme_constant_override("outline_size", 10)
	_fala.visible = false
	_hud.add_child(_fala)
	_aviso = Label.new()
	_aviso.name = "AvisoPortaNova"
	_aviso.text = "E: abrir a porta"
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aviso.offset_left = -200
	_aviso.offset_right = 200
	_aviso.offset_top = 60
	_aviso.offset_bottom = 100
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_override("font", _fonte)
	_aviso.add_theme_font_size_override("font_size", 24)
	_aviso.add_theme_color_override("font_color", Color("#FFD6E8"))
	_aviso.add_theme_color_override("font_outline_color", Color("#2A0F1E"))
	_aviso.add_theme_constant_override("outline_size", 8)
	_aviso.visible = false
	_hud.add_child(_aviso)
