class_name VooMouse
extends Node3D
## Um único mouse por jogador. O corpo do voo e o fio são reutilizados a cada arremesso.
## O fio é sempre o mesmo, na mão e no ar: por isso ele desenrola e volta sem emenda.

signal atingiu(alvo: Node3D, colisao: Object, ponto: Vector3, normal: Vector3, direcao: Vector3, dano: float)
signal pegou

const VELOCIDADE_IDA := 17.0
const VELOCIDADE_VOLTA := 19.0
const VELOCIDADE_RICOCHETE := 12.0
const RAIO_PEGA := 0.16
const TEMPO_REFLEXO := 0.18
## Tamanho na mão e no ar: longe ele cresce um pouco, para dar para acompanhar o voo.
const ESCALA_MAO := 0.71
const ESCALA_VOO := 1.15
## Distância do caminho que ainda conta como acerto (m).
const RAIO_ACERTO := 0.45
const FIO_GROSSO := 0.0058
const FIO_GROSSO_NO_AR := 0.0085
## No 2º turbo ele deixa um ponteiro para trás a cada tanto (m).
const RASTRO := 0.62

## O fio, para todos: quem segura o mouse chama segurar() a cada quadro.
var corda: CordaMouse
## Quem segura o mouse cuida do fio (no amigo ele só existe em voo).
var fio_na_mao := false
var em_voo := false
var voltando := false
var ricocheteou := false
var _direcao: Vector3
var _lado: Vector3
var _alcance: float
var _percorreu: float
var _retorno_t: float
var _reflexo_t: float
var _reflexo: Vector3
var _giro: float
var _dano: float
var _mascara: int
var _jogador: RID
var _mao: Callable
var _pulso: Callable
var _atingidos: Dictionary = {}
var _mouse: ModeloMouseBumerangue
var _turbo := 0
var _chao := -INF
var _tempo := 0.0
var _ultimo_rastro := Vector3.ZERO
var _esfera := SphereShape3D.new()


func _ready() -> void:
	top_level = true
	_esfera.radius = RAIO_ACERTO
	corda = CordaMouse.new()
	corda.visible = false
	add_child(corda)
	_vestir(0)
	set_physics_process(false)


## O mouse do ar com a roupa do nível do turbo.
func _vestir(turbo: int) -> void:
	if _mouse != null and turbo == _turbo:
		return
	_turbo = turbo
	if _mouse:
		_mouse.queue_free()
	_mouse = ModeloMouseBumerangue.criar()
	_mouse.mostrar_laco(false)
	_mouse.visible = em_voo
	add_child(_mouse)
	VisualTurbo.vestir(_mouse, "mouse_bumerangue", turbo)
	corda.pintar(turbo >= Turbo.NIVEL_MAX)
	if _modelo() is ModeloMouseTurbo:
		_modelo().voando = true


## Na mão, a cada quadro: o fio pendurado entre o punho e o mouse. barriga = para onde a volta abre.
func segurar(dt: float, punho: Vector3, ponta: Vector3, rumo: Vector3, barriga: Vector3, turbo: int) -> void:
	_vestir(turbo)
	corda.chao = -INF
	if not corda.visible:
		corda.barriga = barriga
		corda.reiniciar(punho, ponta, rumo * 0.085)
		corda.visible = true
	# logo depois da pegada a barriga do voo ainda está entrando
	corda.barriga = corda.barriga.lerp(barriga, 1.0 - exp(-dt * 14.0))
	corda.grossura(FIO_GROSSO)
	corda.ondular(0.0, Vector3.RIGHT, 1.0)
	corda.atualizar(dt, punho, ponta, rumo * 0.085)


## A arma saiu da mão ou a vista está escondida.
func soltar_fio() -> void:
	if not em_voo:
		corda.visible = false


func configurar(mao: Callable, pulso: Callable, jogador: RID, mascara: int) -> void:
	_mao = mao
	_pulso = pulso
	_jogador = jogador
	_mascara = mascara


func lancar(origem: Vector3, direcao: Vector3, alcance: float, dano: float, giro := 0.0, turbo := 0) -> void:
	_vestir(turbo)
	global_position = origem
	_direcao = direcao.normalized()
	_lado = _direcao.cross(Vector3.UP).normalized()
	_alcance = maxf(1.0, alcance)
	_dano = dano
	_percorreu = 0.0
	_retorno_t = 0.0
	_reflexo_t = 0.0
	_giro = giro
	_tempo = 0.0
	_ultimo_rastro = origem
	_atingidos.clear()
	voltando = false
	ricocheteou = false
	em_voo = true
	_mouse.visible = true
	var q := PhysicsRayQueryParameters3D.create(origem, origem + Vector3.DOWN * 4.0, 1)
	var piso := get_world_3d().direct_space_state.intersect_ray(q)
	_chao = piso["position"].y + 0.012 if not piso.is_empty() else -INF
	corda.chao = _chao
	if not corda.visible:
		corda.reiniciar(_pulso.call(), origem)
		corda.visible = true
	_atualizar_visual(0.0)
	set_physics_process(true)


func recolher() -> void:
	em_voo = false
	_mouse.visible = false
	corda.visible = corda.visible and fio_na_mao
	_atingidos.clear()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var destino: Vector3
	if voltando:
		_retorno_t += delta
		var mao: Vector3 = _mao.call()
		var para_mao := mao - global_position
		var vel := VELOCIDADE_RICOCHETE if ricocheteou else VELOCIDADE_VOLTA
		if para_mao.length() <= maxf(RAIO_PEGA, vel * delta) or _retorno_t > 3.0:
			recolher()
			pegou.emit()
			return
		# O vetor refletido afasta o mouse da parede antes de ele retomar a curva.
		var curva := 0.065 * (1.0 - smoothstep(0.10, 0.42, _retorno_t))
		var rumo := (para_mao.normalized() + _lado * curva).normalized()
		var desvio := pow(_reflexo_t / TEMPO_REFLEXO, 2.0)
		_direcao = rumo.lerp(_reflexo, desvio).normalized()
		_reflexo_t = maxf(_reflexo_t - delta, 0.0)
		destino = global_position + _direcao * vel * delta
	else:
		var passo := minf(VELOCIDADE_IDA * delta, _alcance - _percorreu)
		var arco_antes := sin(PI * _percorreu / _alcance)
		_percorreu += passo
		var arco := sin(PI * _percorreu / _alcance)
		destino = global_position + _direcao * passo + _lado * ((arco - arco_antes) * 0.22)
	var impacto := _varrer(global_position, destino)
	if not impacto.is_empty():
		var normal: Vector3 = impacto["normal"]
		if normal.is_zero_approx():
			normal = -_direcao
		global_position = (impacto["position"] as Vector3) + normal * 0.045
		_direcao = _direcao.bounce(normal).normalized()
		_reflexo = _direcao
		_reflexo_t = TEMPO_REFLEXO
		ricocheteou = true
		if not voltando:
			_iniciar_volta()
	else:
		global_position = destino
		if not voltando and _percorreu >= _alcance:
			_iniciar_volta()
	if _turbo >= Turbo.NIVEL_MAX and global_position.distance_to(_ultimo_rastro) > RASTRO:
		SelecaoMouse.de(self).rastro(_ultimo_rastro, _mao.call())
		_ultimo_rastro = global_position
	_atualizar_visual(delta)


func _iniciar_volta() -> void:
	voltando = true
	_atingidos.clear()


func _varrer(origem: Vector3, destino: Vector3) -> Dictionary:
	if origem.is_equal_approx(destino):
		return {}
	var espaco := get_world_3d().direct_space_state
	var ignorar: Array[RID] = [_jogador]
	var dir := (destino - origem).normalized()
	_varrer_em_volta(destino, dir)
	for tentativa in 16:
		var consulta := PhysicsRayQueryParameters3D.create(origem, destino, _mascara, ignorar)
		consulta.hit_from_inside = true
		var r := espaco.intersect_ray(consulta)
		if r.is_empty():
			return {}
		var colisao: Object = r["collider"]
		if not colisao.has_meta("boneco"):
			return r
		var alvo: Node3D = colisao.get_meta("boneco")
		ignorar.append(r["rid"])
		if not is_instance_valid(alvo):
			continue
		ignorar.append_array(alvo.corpos_rids())
		var id := alvo.get_instance_id()
		if not _atingidos.has(id) and not alvo.morto:
			_atingidos[id] = true
			atingiu.emit(alvo, colisao, r["position"], r["normal"], dir, _dano)
	return {}


## O raio é fino: pega também quem está colado no caminho (raio RAIO_ACERTO), para o mouse
## atravessar a fila e acertar vários zumbis lado a lado, na ida e na volta.
func _varrer_em_volta(ponto: Vector3, dir: Vector3) -> void:
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = _esfera
	consulta.transform = Transform3D(Basis(), ponto)
	consulta.collision_mask = Zumbi.CAMADA | Zumbi.CAMADA_ACERTO
	consulta.exclude = [_jogador]
	for r in get_world_3d().direct_space_state.intersect_shape(consulta, 32):
		var colisao: Object = r["collider"]
		if colisao == null or not colisao.has_meta("boneco"):
			continue
		var alvo: Node3D = colisao.get_meta("boneco")
		if not is_instance_valid(alvo) or alvo.morto:
			continue
		var id := alvo.get_instance_id()
		if _atingidos.has(id) or SargentoRebote.segura(alvo, ponto):
			continue
		_atingidos[id] = true
		var c: Vector3 = alvo.centro() if alvo.has_method("centro") else alvo.global_position
		# parede entre o mouse e o zumbi: não acerta
		var muro := PhysicsRayQueryParameters3D.create(ponto, c, 1, [_jogador])
		if not get_world_3d().direct_space_state.intersect_ray(muro).is_empty():
			continue
		var no := colisao as Node3D
		var p := c if colisao == alvo or no == null else no.global_position
		atingiu.emit(alvo, colisao, p, -dir, dir, _dano)


## De 0 (longe) a 1 (na mão) enquanto ele volta: a mão se prepara para pegar.
func chegando() -> float:
	if not em_voo or not voltando:
		return 0.0
	return 1.0 - smoothstep(0.6, 3.2, global_position.distance_to(_mao.call()))


func _atualizar_visual(delta: float) -> void:
	_tempo += delta
	_giro += delta * (24.0 if not ricocheteou else 16.0)
	var solto := smoothstep(0.0, 0.10, _tempo)
	var origem: Vector3 = _pulso.call()
	var escala := lerpf(ESCALA_MAO, ESCALA_VOO, smoothstep(0.3, 2.2, global_position.distance_to(origem)))
	_mouse.rotation = Vector3(sin(_giro) * 0.24, _giro, 0.19) * Vector3(solto, 1.0, solto)
	_mouse.scale = Vector3.ONE * escala
	var modelo := _modelo()
	modelo.girar_roda(delta * 14.0)
	var ponta := modelo.to_global(modelo.saida())
	var longe := origem.distance_to(ponta)
	# na ida o fio cede pouco; na volta ele sobra e cai
	var cede := minf(longe * (0.22 if voltando else 0.13), 0.85)
	corda.barriga = corda.barriga.lerp(Vector3.DOWN * cede, 1.0 - exp(-delta * 7.0))
	corda.grossura(lerpf(FIO_GROSSO, FIO_GROSSO_NO_AR, smoothstep(0.3, 2.2, longe)))
	corda.ondular(minf(longe * 0.07, 0.17) * (0.75 if voltando else 1.0), _lado, longe)
	corda.atualizar(maxf(delta, 0.0001), origem, ponta)


## O modelo que está à vista: o do 2º turbo mora dentro do normal.
func _modelo() -> ModeloMouseBumerangue:
	var roupa := _mouse.get_node_or_null("RoupaTurbo") as ModeloMouseBumerangue
	return roupa if roupa else _mouse
