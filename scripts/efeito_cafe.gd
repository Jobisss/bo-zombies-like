class_name EfeitoCafe
extends Node3D
## Copo balístico, poças e queimadura. Vive no jogador, fora da arma que pode ser trocada.

signal dano(alvo: Node3D, valor: float, origem: Vector3)
signal espirrou

const GRAVIDADE := 13.0
const RAIO_COPO := 0.24
const RAIO_POCA := 1.35
const VIDA_POCA := 4.0
const VIDA_QUEIMADURA := 2.5
const VIDA_ESPIRRO := 0.26
const INTERVALO_DANO := 0.5
const MAX_COPOS := 6
const MAX_POCAS := 6
const MAX_FUMACAS := 16
const CAMADAS_ALVOS := Zumbi.CAMADA | Zumbi.CAMADA_ACERTO | 1  # bonecos de treino usam a camada 1

class Arremesso:
	var modelo: Node3D
	var vel: Vector3
	var idade := 0.0
	var impacto: float
	var queimadura: float
	var espirro := 0.0
	var pos_espirro: Vector3

class Poca:
	var pos: Vector3
	var vida := 0.0
	var queimadura: float

class Queimadura:
	var alvo: WeakRef
	var vida := VIDA_QUEIMADURA
	var intervalo := INTERVALO_DANO
	var valor: float

## O turbo estica a poça e a queimadura.
var duracao := 1.0
var _copos: Array[Arremesso] = []
var _pocas: Array[Poca] = []
var _queimando: Dictionary = {}
var _malha_pocas: MultiMesh
var _particulas: MultiMesh
var _consulta_copo := PhysicsShapeQueryParameters3D.new()
var _consulta_poca := PhysicsShapeQueryParameters3D.new()
var _jogador: RID
var _mascara: int
var _proximo_copo := 0
var _proxima_poca := 0
var _tempo := 0.0
var _sondagem := 0.0


func configurar(jogador: RID, mascara: int) -> void:
	_jogador = jogador
	_mascara = mascara
	var esfera := SphereShape3D.new()
	esfera.radius = RAIO_COPO
	_consulta_copo.shape = esfera
	_consulta_copo.collision_mask = CAMADAS_ALVOS
	_consulta_copo.exclude = [jogador]
	var cilindro := CylinderShape3D.new()
	cilindro.radius = RAIO_POCA
	cilindro.height = 0.62
	_consulta_poca.shape = cilindro
	_consulta_poca.collision_mask = CAMADAS_ALVOS
	_consulta_poca.exclude = [jogador]


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	for i in MAX_COPOS:
		var copo := Arremesso.new()
		copo.modelo = ModeloCafeteira.criar_copo()
		copo.modelo.hide()
		add_child(copo.modelo)
		_copos.append(copo)
	for i in MAX_POCAS:
		_pocas.append(Poca.new())
	var malhas := MultiMeshInstance3D.new()
	malhas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malha_pocas = MultiMesh.new()
	_malha_pocas.transform_format = MultiMesh.TRANSFORM_3D
	_malha_pocas.mesh = ModeloCafeteira.cilindro(RAIO_POCA, 0.012, 14, ModeloCafeteira.CAFE.darkened(0.22))
	_malha_pocas.instance_count = MAX_POCAS
	_malha_pocas.visible_instance_count = 0
	malhas.multimesh = _malha_pocas
	add_child(malhas)
	var bolhas := ModeloCafeteira.criar_particulas(MAX_COPOS * 6 + MAX_POCAS * 5 + MAX_FUMACAS)
	_particulas = bolhas.multimesh
	add_child(bolhas)
	set_physics_process(false)


func _exit_tree() -> void:
	for estado: Queimadura in _queimando.values():
		_tingir(estado.alvo.get_ref(), false)


func lancar(origem: Vector3, alvo: Vector3, impacto: float, queimadura: float) -> void:
	var copo := _copos[_proximo_copo]
	_proximo_copo = (_proximo_copo + 1) % _copos.size()
	var tempo := clampf(origem.distance_to(alvo) / 13.0, 0.16, 1.1)
	copo.vel = (alvo - origem) / tempo + Vector3.UP * (0.5 * GRAVIDADE * tempo)
	copo.idade = 0.0
	copo.espirro = 0.0
	copo.impacto = impacto
	copo.queimadura = queimadura
	copo.modelo.position = origem
	copo.modelo.rotation = Vector3(0.2, 0, -0.32)
	copo.modelo.show()
	set_physics_process(true)


## O ponto (pé do jogador) está em cima de alguma poça?
func pisando(pe: Vector3) -> bool:
	for p in _pocas:
		if p.vida > 0.0 and absf(pe.y - p.pos.y) < 0.6 and Vector2(pe.x - p.pos.x, pe.z - p.pos.z).length() < RAIO_POCA:
			return true
	return false


func limpar() -> void:
	for copo in _copos:
		copo.modelo.hide()
		copo.espirro = 0.0
	for poca in _pocas:
		poca.vida = 0.0
	for estado: Queimadura in _queimando.values():
		_tingir(estado.alvo.get_ref(), false)
	_queimando.clear()
	_malha_pocas.visible_instance_count = 0
	_particulas.visible_instance_count = 0
	set_physics_process(false)


func _physics_process(dt: float) -> void:
	_tempo += dt
	_sondagem -= dt
	var espaco := get_world_3d().direct_space_state
	for copo in _copos:
		copo.espirro = maxf(0.0, copo.espirro - dt)
		if copo.modelo.visible:
			_voar(espaco, copo, dt)
	for poca in _pocas:
		if poca.vida <= 0.0:
			continue
		poca.vida -= dt
		if poca.vida > 0.0 and _sondagem <= 0.0:
			_checar_poca(espaco, poca)
	if _sondagem <= 0.0:
		_sondagem = 0.12
	_atualizar_queimaduras(dt)
	_atualizar_modelos()
	if _particulas.visible_instance_count == 0 and _queimando.is_empty():
		set_physics_process(false)


func _voar(espaco: PhysicsDirectSpaceState3D, copo: Arremesso, dt: float) -> void:
	var origem := copo.modelo.position
	var destino := origem + copo.vel * dt + Vector3.DOWN * (0.5 * GRAVIDADE * dt * dt)
	copo.vel.y -= GRAVIDADE * dt
	copo.idade += dt
	var q := PhysicsRayQueryParameters3D.create(origem, destino, _mascara, [_jogador])
	q.hit_from_inside = true
	var contato := espaco.intersect_ray(q)
	var ponto: Vector3 = contato.get("position", destino)
	var alvo := _alvo(contato.get("collider"))
	if alvo == null:
		# A esfera dá tolerância à borda do copo. A parede delimita a busca em cada passo.
		_consulta_copo.transform = Transform3D(Basis.IDENTITY, origem.lerp(ponto, 0.6))
		for r in espaco.intersect_shape(_consulta_copo, 24):
			var perto := _alvo(r["collider"])
			if perto and _raio_cenario(espaco, _consulta_copo.transform.origin, perto.centro()).is_empty():
				alvo = perto
				break
	if alvo or not contato.is_empty():
		var normal: Vector3 = contato.get("normal", Vector3.ZERO)
		copo.modelo.hide()
		copo.espirro = VIDA_ESPIRRO
		copo.pos_espirro = ponto + normal * 0.06
		if alvo:
			if copo.impacto > 0.0:
				dano.emit(alvo, copo.impacto, ponto)
			if is_instance_valid(alvo) and not alvo.morto:
				_molhar(alvo, copo.queimadura)
		_deixar_poca(espaco, copo.pos_espirro, copo.queimadura)
		espirrou.emit()
	elif copo.idade >= 2.3:
		copo.modelo.hide()
	else:
		copo.modelo.position = destino
		copo.modelo.rotate_object_local(Vector3.RIGHT, 10.0 * dt)
		copo.modelo.rotate_y(7.0 * dt)


func _deixar_poca(espaco: PhysicsDirectSpaceState3D, ponto: Vector3, valor: float) -> void:
	var chao := _raio_cenario(espaco, ponto + Vector3.UP * 0.09, ponto + Vector3.DOWN * 3.0)
	if chao.is_empty() or (chao["normal"] as Vector3).y < 0.62:
		return
	var poca := _pocas[_proxima_poca]
	_proxima_poca = (_proxima_poca + 1) % _pocas.size()
	poca.pos = (chao["position"] as Vector3) + Vector3.UP * 0.024
	poca.vida = VIDA_POCA * duracao
	poca.queimadura = valor
	_checar_poca(espaco, poca)


func _checar_poca(espaco: PhysicsDirectSpaceState3D, poca: Poca) -> void:
	_consulta_poca.transform = Transform3D(Basis.IDENTITY, poca.pos + Vector3.UP * 0.28)
	# A mesma criatura pode aparecer várias vezes por causa das caixas de membros.
	var vistos: Dictionary = {}
	for r in espaco.intersect_shape(_consulta_poca, 48):
		var alvo := _alvo(r["collider"])
		if alvo == null or vistos.has(alvo):
			continue
		vistos[alvo] = true
		var pe := alvo.global_position
		if absf(pe.y - poca.pos.y) <= 0.58 and _raio_cenario(espaco,
				poca.pos + Vector3.UP * 0.18, pe + Vector3.UP * 0.18).is_empty():
			_molhar(alvo, poca.queimadura)


func _raio_cenario(espaco: PhysicsDirectSpaceState3D, origem: Vector3, destino: Vector3) -> Dictionary:
	if origem.is_equal_approx(destino):
		return {}
	var excluir: Array[RID] = [_jogador]
	var mascara := _mascara & ~(Zumbi.CAMADA | Zumbi.CAMADA_ACERTO)
	for i in 16:
		var r := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(origem, destino, mascara, excluir))
		if r.is_empty() or not (r["collider"] as Object).has_meta("boneco"):
			return r
		excluir.append(r["rid"])
	return {}


static func _alvo(corpo: Object) -> Node3D:
	if not is_instance_valid(corpo) or not corpo.has_meta("boneco"):
		return null
	var alvo := corpo.get_meta("boneco") as Node3D
	return alvo if is_instance_valid(alvo) and not alvo.morto else null


func _molhar(alvo: Node3D, valor: float) -> void:
	if valor <= 0.0:
		return
	var id := alvo.get_instance_id()
	var estado: Queimadura = _queimando.get(id)
	if estado == null:
		estado = Queimadura.new()
		estado.alvo = weakref(alvo)
		_queimando[id] = estado
		_tingir(alvo, true)
	estado.vida = VIDA_QUEIMADURA * duracao
	estado.valor = maxf(estado.valor, valor)


func _atualizar_queimaduras(dt: float) -> void:
	for id in _queimando.keys():
		var estado: Queimadura = _queimando[id]
		var alvo := estado.alvo.get_ref() as Node3D
		if not is_instance_valid(alvo) or alvo.morto:
			_tingir(alvo, false)
			_queimando.erase(id)
			continue
		estado.intervalo -= minf(estado.vida, dt)
		estado.vida -= dt
		if estado.intervalo <= 0.0001:
			estado.intervalo += INTERVALO_DANO
			dano.emit(alvo, estado.valor, alvo.centro())
		if estado.vida <= 0.0 or alvo.morto:
			_tingir(alvo, false)
			_queimando.erase(id)


static func _tingir(alvo: Object, queimando: bool) -> void:
	if alvo is Zumbi:
		alvo.visual_queimadura(queimando)


func _atualizar_modelos() -> void:
	var bolha := 0
	for copo in _copos:
		if copo.espirro > 0.0:
			var fase := 1.0 - copo.espirro / VIDA_ESPIRRO
			for i in 6:
				var ang := TAU * (i + 0.5) / 6.0
				var pos := copo.pos_espirro + Vector3(cos(ang), 0, sin(ang)) * (0.06 + fase * 0.46)
				pos.y += sin(fase * PI) * (0.17 + 0.06 * (i % 3))
				var cor := Color(ModeloCafeteira.CAFE.lightened(0.17), 1.0 - fase)
				ModeloCafeteira.particula(_particulas, bolha, pos, Vector3(0.085, 0.059, 0.085), cor)
				bolha += 1
		if not copo.modelo.visible:
			continue
		for i in 3:
			var pos := copo.modelo.position - copo.vel * (0.018 + 0.017 * i)
			pos += Vector3(sin(_tempo * 22.0 + i) * 0.065, cos(_tempo * 23.0 - i) * 0.042, 0.0)
			ModeloCafeteira.particula(_particulas, bolha, pos, Vector3(0.042, 0.027, 0.042), ModeloCafeteira.CAFE)
			bolha += 1
	var circulo := 0
	for p in _pocas:
		if p.vida <= 0.0:
			continue
		var fator := clampf(p.vida / 0.55, 0.04, 1.0)
		_malha_pocas.set_instance_transform(circulo, Transform3D(Basis.from_scale(Vector3(fator, 1, fator)), p.pos))
		circulo += 1
		for i in 5:
			var fase := fposmod(_tempo * 1.8 + i * 0.19, 1.0)
			var lateral := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * (0.4 + 0.1 * i) * fator
			var pos := p.pos + lateral + Vector3.UP * (0.02 + fase * (0.52 if i < 3 else 0.12))
			var cor := Color(1.0, 0.91, 0.83, (1.0 - fase) * fator) if i < 3 else ModeloCafeteira.CAFE.lightened(0.24)
			ModeloCafeteira.particula(_particulas, bolha, pos, Vector3.ONE * (0.07 + 0.10 * fase), cor)
			bolha += 1
	var fumacas := 0
	for estado: Queimadura in _queimando.values():
		if fumacas >= MAX_FUMACAS:
			break
		var alvo := estado.alvo.get_ref() as Node3D
		if not is_instance_valid(alvo):
			continue
		var fase := fposmod(_tempo * 2.1 + fumacas * 0.47, 1.0)
		var pos: Vector3 = alvo.centro() + Vector3(sin(fase * TAU) * 0.17, 0.37 + fase * 0.55, 0)
		ModeloCafeteira.particula(_particulas, bolha, pos, Vector3.ONE * (0.11 + 0.13 * fase), Color(1.0, 0.77, 0.61, 1.0 - fase))
		bolha += 1
		fumacas += 1
	_malha_pocas.visible_instance_count = circulo
	_particulas.visible_instance_count = bolha
