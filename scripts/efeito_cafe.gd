class_name EfeitoCafe
extends Node3D
## O que a Xícara Escaldante faz no mundo: a xícara voa em arco, quebra e o café escalda e derruba quem
## está em volta. A poça que fica é um sabão: quem pisa escorrega e cai de costas. No 2º turbo quem cai
## derruba o vizinho (strike). Vive no jogador, fora da arma que pode ser trocada.
## Tudo em malhas opacas repetidas (3 desenhos no total), sem luz nem transparência.

signal dano(alvo: Node3D, valor: float, origem: Vector3)
signal espirrou
signal escorregou(alvo: Zumbi)
## quantas caíram por causa de uma xícara só (2º turbo)
signal strike(quantas: int, onde: Vector3)

const GRAVIDADE := 13.0
const RAIO_COPO := 0.24
const RAIO_BANHO := 2.1  # quem está até aqui leva o café (e o dano cai até a metade na beira)
const RAIO_POCA := 1.5
const VIDA_POCA := 5.0
const VIDA_ESPIRRO := 0.62
const TOMBO := 2.2  # segundos no chão
const STRIKE_ALCANCE := 1.9
const STRIKE_DANO := 0.5
const STRIKE_GERACOES := 3
const STRIKE_MINIMO := 4  # a partir de quantas caídas aparece o STRIKE!
const MAX_COPOS := 6
const MAX_POCAS := 8
const MAX_VERMELHOS := 16
const GOTAS := 16
const CACOS := 7
const CAMADAS_ALVOS := Zumbi.CAMADA | Zumbi.CAMADA_ACERTO | 1  # bonecos de treino usam a camada 1

class Arremesso:
	var modelo: Node3D
	var nobre := false
	var vel: Vector3
	var idade := 0.0
	var impacto: float
	var strike := false
	var espirro := 0.0
	var pos_espirro: Vector3

class Poca:
	var pos: Vector3
	var vida := 0.0
	var idade := 0.0
	var raio := RAIO_POCA
	var giro := 0.0
	var strike := false
	var lance: Lance

## Conta quantas uma xícara derrubou, para gritar STRIKE! uma vez.
class Lance:
	var impacto := 0.0
	var caidas := 0
	var ate := 0.0
	var onde := Vector3.ZERO

## O turbo faz a poça durar mais e ficar maior.
var duracao := 1.0
var tamanho := 1.0
## Xícara preta do 2º turbo.
var nobre := false
## Cópia da xícara de um amigo: mostra tudo e derruba, mas sem empurrar nem dar dano.
var de_amigo := false
var _copos: Array[Arremesso] = []
var _pocas: Array[Poca] = []
var _lances: Array[Lance] = []
var _fila: Array = []  # tombos do strike marcados para daqui a pouco
var _vermelhos: Dictionary = {}  # id -> [weakref, segundos]
var _malha_pocas: MultiMesh
var _particulas: MultiMesh
var _consulta := PhysicsShapeQueryParameters3D.new()
var _esfera_copo := SphereShape3D.new()
var _esfera_banho := SphereShape3D.new()
var _cilindro := CylinderShape3D.new()
var _jogador: RID
var _mascara: int
var _proximo_copo := 0
var _proxima_poca := 0
var _tempo := 0.0
var _sondagem := 0.0

static var _poca_pronta: ArrayMesh


func configurar(jogador: RID, mascara: int) -> void:
	_jogador = jogador
	_mascara = mascara
	_esfera_copo.radius = RAIO_COPO
	_esfera_banho.radius = RAIO_BANHO
	_cilindro.height = 0.62
	_consulta.collision_mask = CAMADAS_ALVOS
	_consulta.exclude = [jogador]


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	for i in MAX_COPOS:
		_copos.append(Arremesso.new())
	for i in MAX_POCAS:
		_pocas.append(Poca.new())
	var malhas := MultiMeshInstance3D.new()
	malhas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malha_pocas = MultiMesh.new()
	_malha_pocas.transform_format = MultiMesh.TRANSFORM_3D
	_malha_pocas.mesh = malha_poca()
	_malha_pocas.instance_count = MAX_POCAS
	_malha_pocas.visible_instance_count = 0
	malhas.multimesh = _malha_pocas
	add_child(malhas)
	var bolhas := ModeloCafeteira.criar_particulas(MAX_COPOS * (GOTAS + CACOS + 3) + MAX_POCAS * 4 + MAX_VERMELHOS)
	_particulas = bolhas.multimesh
	add_child(bolhas)
	set_physics_process(false)


func _exit_tree() -> void:
	for v: Array in _vermelhos.values():
		_tingir(v[0].get_ref(), false)


func lancar(origem: Vector3, alvo: Vector3, impacto: float, com_strike := false) -> void:
	var copo := _copos[_proximo_copo]
	_proximo_copo = (_proximo_copo + 1) % _copos.size()
	if copo.modelo == null or copo.nobre != nobre:
		if copo.modelo:
			copo.modelo.queue_free()
		copo.modelo = ModeloCafeteira.criar_copo(nobre)
		copo.nobre = nobre
		add_child(copo.modelo)
	var tempo := clampf(origem.distance_to(alvo) / 15.0, 0.14, 1.0)
	copo.vel = (alvo - origem) / tempo + Vector3.UP * (0.5 * GRAVIDADE * tempo)
	copo.idade = 0.0
	copo.espirro = 0.0
	copo.impacto = impacto
	copo.strike = com_strike
	copo.modelo.position = origem
	copo.modelo.rotation = Vector3(0.2, 0, -0.32)
	copo.modelo.show()
	set_physics_process(true)


func limpar() -> void:
	for copo in _copos:
		if copo.modelo:
			copo.modelo.hide()
		copo.espirro = 0.0
	for poca in _pocas:
		poca.vida = 0.0
	for v: Array in _vermelhos.values():
		_tingir(v[0].get_ref(), false)
	_vermelhos.clear()
	_lances.clear()
	_fila.clear()
	_malha_pocas.visible_instance_count = 0
	_particulas.visible_instance_count = 0
	set_physics_process(false)


func _physics_process(dt: float) -> void:
	_tempo += dt
	_sondagem -= dt
	var espaco := get_world_3d().direct_space_state
	for copo in _copos:
		copo.espirro = maxf(0.0, copo.espirro - dt)
		if copo.modelo and copo.modelo.visible:
			_voar(espaco, copo, dt)
	for poca in _pocas:
		if poca.vida <= 0.0:
			continue
		poca.vida -= dt
		poca.idade += dt
		if poca.vida > 0.0 and _sondagem <= 0.0:
			_checar_poca(espaco, poca)
	if _sondagem <= 0.0:
		_sondagem = 0.1
	_cuidar_dos_tombos(dt)
	_atualizar_modelos()
	if _particulas.visible_instance_count == 0 and _vermelhos.is_empty() and _fila.is_empty() and _lances.is_empty():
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
		# A esfera dá tolerância à borda da xícara. A parede delimita a busca em cada passo.
		_consulta.shape = _esfera_copo
		_consulta.transform = Transform3D(Basis.IDENTITY, origem.lerp(ponto, 0.6))
		for r in espaco.intersect_shape(_consulta, 24):
			var perto := _alvo(r["collider"])
			if perto and _raio_cenario(espaco, _consulta.transform.origin, perto.centro()).is_empty():
				alvo = perto
				break
	if alvo or not contato.is_empty():
		var normal: Vector3 = contato.get("normal", Vector3.ZERO)
		copo.modelo.hide()
		copo.espirro = VIDA_ESPIRRO
		copo.pos_espirro = ponto + normal * 0.06
		var lance := novo_lance(copo.impacto)
		_dar_banho(espaco, copo.pos_espirro, alvo, copo.impacto, copo.strike, lance)
		deixar_poca(copo.pos_espirro, copo.strike, lance)
		espirrou.emit()
	elif copo.idade >= 2.3:
		copo.modelo.hide()
	else:
		copo.modelo.position = destino
		copo.modelo.rotate_object_local(Vector3.RIGHT, 10.0 * dt)
		copo.modelo.rotate_y(7.0 * dt)


## O café espirra em quem está em volta: quem levou a xícara na cara sofre tudo, os outros menos.
func _dar_banho(espaco: PhysicsDirectSpaceState3D, ponto: Vector3, direto: Node3D, impacto: float, com_strike: bool, lance: Lance) -> void:
	_consulta.shape = _esfera_banho
	_consulta.transform = Transform3D(Basis.IDENTITY, ponto)
	var vistos: Dictionary = {}
	if direto:
		vistos[direto] = impacto
	for r in espaco.intersect_shape(_consulta, 64):
		var alvo := _alvo(r["collider"])
		if alvo == null or vistos.has(alvo):
			continue
		if _raio_cenario(espaco, ponto, alvo.centro()).is_empty():
			vistos[alvo] = impacto * lerpf(1.0, 0.5, clampf(alvo.centro().distance_to(ponto) / RAIO_BANHO, 0.0, 1.0))
	for alvo: Node3D in vistos:
		if vistos[alvo] > 0.0:
			dano.emit(alvo, vistos[alvo], ponto)
		if is_instance_valid(alvo) and not alvo.morto:
			_avermelhar(alvo)
			derrubar(alvo, ponto, com_strike, lance)


func novo_lance(impacto: float) -> Lance:
	var l := Lance.new()
	l.impacto = impacto
	l.ate = _tempo + 1.4
	_lances.append(l)
	return l


## Derruba a criatura. No strike, dali a pouco ela leva junto quem está encostado.
func derrubar(alvo: Node3D, de: Vector3, com_strike: bool, lance: Lance, geracao := 0) -> void:
	var z := alvo as Zumbi
	if z == null:
		return
	var fora := (z.global_position - de).slide(Vector3.UP)
	if not z.escorregar(TOMBO, fora.normalized() * (3.2 if geracao > 0 else 2.2), de_amigo):
		return
	escorregou.emit(z)
	if lance:
		lance.caidas += 1
		lance.ate = _tempo + 0.7
		lance.onde = z.centro()
	if com_strike and geracao < STRIKE_GERACOES:
		_fila.append({"t": 0.16, "z": weakref(z), "lance": lance, "geracao": geracao + 1})
	set_physics_process(true)


func _cuidar_dos_tombos(dt: float) -> void:
	for i in range(_fila.size() - 1, -1, -1):
		var item: Dictionary = _fila[i]
		item["t"] -= dt
		if item["t"] > 0.0:
			continue
		_fila.remove_at(i)
		var z := (item["z"] as WeakRef).get_ref() as Zumbi
		if not is_instance_valid(z):
			continue
		var espaco := get_world_3d().direct_space_state
		for b in get_tree().get_nodes_in_group("zumbis"):
			var viz := b as Zumbi
			if viz == null or viz == z or viz.morto or viz.caido() or viz.global_position.distance_to(z.global_position) > STRIKE_ALCANCE:
				continue
			if not _raio_cenario(espaco, z.global_position + Vector3.UP * 0.4, viz.global_position + Vector3.UP * 0.4).is_empty():
				continue
			var lance: Lance = item["lance"]
			var antes := lance.caidas if lance else 0
			derrubar(viz, z.global_position, true, lance, item["geracao"])
			if lance and lance.caidas > antes and lance.impacto > 0.0:
				dano.emit(viz, lance.impacto * STRIKE_DANO, z.centro())
	for i in range(_lances.size() - 1, -1, -1):
		if _tempo > _lances[i].ate:
			if _lances[i].caidas >= STRIKE_MINIMO:
				strike.emit(_lances[i].caidas, _lances[i].onde)
			_lances.remove_at(i)
	for id in _vermelhos.keys():
		var v: Array = _vermelhos[id]
		v[1] -= dt
		var alvo: Object = v[0].get_ref()
		if v[1] <= 0.0 or not is_instance_valid(alvo) or alvo.morto:
			_tingir(alvo, false)
			_vermelhos.erase(id)


## Poça no chão embaixo do ponto. vezes = tamanho extra (rastro da Onda de Café).
func deixar_poca(ponto: Vector3, com_strike := false, lance: Lance = null, vezes := 1.0) -> void:
	var espaco := get_world_3d().direct_space_state
	var chao := _raio_cenario(espaco, ponto + Vector3.UP * 0.09, ponto + Vector3.DOWN * 3.0)
	if chao.is_empty() or (chao["normal"] as Vector3).y < 0.62:
		return
	var poca := _pocas[_proxima_poca]
	_proxima_poca = (_proxima_poca + 1) % _pocas.size()
	poca.pos = (chao["position"] as Vector3) + Vector3.UP * (0.024 + 0.0015 * _proxima_poca)
	poca.vida = VIDA_POCA * duracao
	poca.idade = 0.0
	poca.raio = RAIO_POCA * tamanho * vezes
	poca.giro = randf() * TAU
	poca.strike = com_strike
	poca.lance = lance
	set_physics_process(true)


func _checar_poca(espaco: PhysicsDirectSpaceState3D, poca: Poca) -> void:
	_cilindro.radius = poca.raio
	_consulta.shape = _cilindro
	_consulta.transform = Transform3D(Basis.IDENTITY, poca.pos + Vector3.UP * 0.28)
	# A mesma criatura pode aparecer várias vezes por causa das caixas de membros.
	var vistos: Dictionary = {}
	for r in espaco.intersect_shape(_consulta, 48):
		var alvo := _alvo(r["collider"])
		if alvo == null or vistos.has(alvo):
			continue
		vistos[alvo] = true
		var pe := alvo.global_position
		if absf(pe.y - poca.pos.y) <= 0.58 and Vector2(pe.x - poca.pos.x, pe.z - poca.pos.z).length() < poca.raio \
				and _raio_cenario(espaco, poca.pos + Vector3.UP * 0.18, pe + Vector3.UP * 0.18).is_empty():
			# escorrega para onde ia andando
			var ia := (alvo as Zumbi).velocity if alvo is Zumbi else Vector3.ZERO
			if poca.lance == null or _tempo > poca.lance.ate:
				poca.lance = novo_lance(poca.lance.impacto if poca.lance else 0.0)
			derrubar(alvo, pe - ia.slide(Vector3.UP), poca.strike, poca.lance)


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


## Pele vermelha de escaldado por um instante. É só cor: quem queima aos poucos são outras armas.
func _avermelhar(alvo: Node3D) -> void:
	if alvo is Zumbi and _vermelhos.size() < MAX_VERMELHOS:
		_vermelhos[alvo.get_instance_id()] = [weakref(alvo), 1.3]
		_tingir(alvo, true)


static func _tingir(alvo: Object, liga: bool) -> void:
	if is_instance_valid(alvo) and alvo is Zumbi:
		alvo.visual_queimadura(liga)


# ------------------------------------------------------------------ desenho
static func _sorte(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


func _atualizar_modelos() -> void:
	var n := 0
	for k in _copos.size():
		var copo := _copos[k]
		if copo.espirro > 0.0:
			var t := VIDA_ESPIRRO - copo.espirro
			var some := 1.0 - smoothstep(0.55, 1.0, t / VIDA_ESPIRRO)
			# coroa de café: um anel de gotas gordas que abre e cai
			for i in GOTAS:
				var s := _sorte(i + k * 31.0)
				var ang := TAU * (i + s * 0.6) / GOTAS
				var fora := Vector3(cos(ang), 0, sin(ang))
				var pos := copo.pos_espirro + fora * (0.08 + t * (2.2 + 1.9 * s)) + Vector3.UP * (t * (2.6 + 2.0 * _sorte(i + 7.0)) - 7.0 * t * t)
				var tam := (0.050 + 0.055 * _sorte(i + 3.0)) * some
				ModeloCafeteira.particula(_particulas, n, pos, Vector3(tam, tam * 1.25, tam), ModeloCafeteira.CAFE if i % 4 != 0 else ModeloCafeteira.CREMA)
				n += 1
			for i in CACOS:
				var s := _sorte(i + k * 17.0 + 50.0)
				var ang := TAU * (i + s) / CACOS
				var pos := copo.pos_espirro + Vector3(cos(ang), 0, sin(ang)) * t * (1.6 + 2.4 * s) + Vector3.UP * (t * (3.4 + 1.5 * s) - 8.0 * t * t)
				var gira := Basis.from_euler(Vector3(t * 14.0 + i, t * 11.0 * s, i)) * Basis.from_scale(Vector3(0.062, 0.050, 0.013) * some)
				_particulas.set_instance_transform(n, Transform3D(gira, pos))
				_particulas.set_instance_color(n, Color("#3B2E57") if copo.nobre else ModeloCafeteira.LOUCA)
				n += 1
		if copo.modelo == null or not copo.modelo.visible:
			continue
		for i in 3:
			var pos := copo.modelo.position - copo.vel * (0.020 + 0.022 * i)
			pos += Vector3(sin(_tempo * 22.0 + i) * 0.05, cos(_tempo * 23.0 - i) * 0.04, 0.0)
			ModeloCafeteira.particula(_particulas, n, pos, Vector3.ONE * (0.040 - 0.009 * i), ModeloCafeteira.CAFE)
			n += 1
	var circulo := 0
	for p in _pocas:
		if p.vida <= 0.0:
			continue
		# abre num pulo, com sobra, e seca encolhendo
		var abre := minf(p.idade / 0.22, 1.0)
		var fator := (1.0 + 0.16 * sin(abre * PI)) * smoothstep(0.0, 1.0, abre) * clampf(p.vida / 0.6, 0.04, 1.0) * p.raio
		_malha_pocas.set_instance_transform(circulo, Transform3D(Basis(Vector3.UP, p.giro) * Basis.from_scale(Vector3(fator, 1, fator)), p.pos))
		circulo += 1
		for i in 4:
			var fase := fposmod(_tempo * 0.8 + i * 0.27, 1.0)
			var lateral := Vector3(sin(i * 2.4 + p.giro), 0, cos(i * 2.4 + p.giro)) * (0.35 + 0.12 * i) * fator
			var pos := p.pos + lateral + Vector3.UP * (0.02 + fase * (0.42 if i < 2 else 0.05))
			var tam := (0.040 if i < 2 else 0.055) * sin(fase * PI)
			ModeloCafeteira.particula(_particulas, n, pos, Vector3.ONE * tam, Color("#FFF3E6") if i < 2 else ModeloCafeteira.CREMA)
			n += 1
	for v: Array in _vermelhos.values():
		var alvo := v[0].get_ref() as Node3D
		if not is_instance_valid(alvo) or n >= _particulas.instance_count:
			continue
		var fase := fposmod(_tempo * 1.6 + n * 0.47, 1.0)
		var pos: Vector3 = alvo.centro() + Vector3(sin(fase * TAU) * 0.17, 0.3 + fase * 0.5, 0)
		ModeloCafeteira.particula(_particulas, n, pos, Vector3.ONE * (0.06 * sin(fase * PI)), Color("#FFF3E6"))
		n += 1
	_malha_pocas.visible_instance_count = circulo
	_particulas.visible_instance_count = n


## Mancha de raio 1, irregular: borda de nanquim, café, e um reflexo de creme em meia-lua.
static func malha_poca() -> ArrayMesh:
	if _poca_pronta:
		return _poca_pronta
	const LADOS := 26
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var beira := func(i: int) -> float:
		var a := TAU * i / LADOS
		return 0.90 + 0.07 * sin(a * 3.0) + 0.05 * sin(a * 5.0 + 1.3)
	var leque := func(vezes: float, alto: float, cor: Color) -> void:
		st.set_color(cor)
		for i in LADOS:
			var a := TAU * i / LADOS
			var b := TAU * (i + 1) / LADOS
			var ra: float = beira.call(i) * vezes
			var rb: float = beira.call((i + 1) % LADOS) * vezes
			for v: Vector3 in [Vector3(0, alto, 0), Vector3(cos(a) * ra, alto, sin(a) * ra), Vector3(cos(b) * rb, alto, sin(b) * rb)]:
				st.add_vertex(v)
	leque.call(1.0, 0.0, Color("#2A1210"))
	leque.call(0.955, 0.004, ModeloCafeteira.CAFE)
	leque.call(0.80, 0.008, Color("#8E4329"))
	st.set_color(ModeloCafeteira.CREMA)
	for i in 9:  # meia-lua
		var a := 0.5 + 0.17 * i
		var b := a + 0.17
		var ga := 0.050 * sin(PI * i / 9.0)
		var gb := 0.050 * sin(PI * (i + 1) / 9.0)
		var q := [Vector3(cos(a) * (0.64 - ga), 0.012, sin(a) * (0.64 - ga)), Vector3(cos(a) * (0.64 + ga), 0.012, sin(a) * (0.64 + ga)),
			Vector3(cos(b) * (0.64 + gb), 0.012, sin(b) * (0.64 + gb)), Vector3(cos(b) * (0.64 - gb), 0.012, sin(b) * (0.64 - gb))]
		for k in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(q[k])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_poca_pronta = st.commit()
	_poca_pronta.surface_set_material(0, mat)
	return _poca_pronta
