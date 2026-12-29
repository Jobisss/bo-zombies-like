class_name DroneEntrega
extends Node3D
## Upgrade da Caixa da Bitonet: companheiro que caça sozinho e não ocupa lugar de arma.
## Navega pelo mapa da Horda e usa o pool de bolinhas da própria cena.

signal atingiu(alvo: Zumbi, ponto: Vector3, direcao: Vector3, dano: float)
## Saiu uma bolinha (os amigos desenham a mesma: DroneAmigo).
signal bolinha(pos: Vector3, dir: Vector3, alcance: float)

enum Fase { PRONTO, CACANDO, VOLTANDO, POUSANDO, RECARGA }

const AUTONOMIA := 40.0
const RECARGA := 20.0
const ALTURA := 1.46
const VELOCIDADE := 5.2
const TEMPO_DECOLAGEM := 0.38
const TEMPO_POUSO := 0.38
const LONGE_DO_JOGADOR := 2.4
## Só decola se tiver criatura até esta distância do jogador.
const PROCURA := 28.0
## O que a Caixa da Bitonet e a tela mostram.
const FICHA := {"id": "drone_entrega", "nome": "Drone de Entrega BR Connect", "raridade": "rara",
	"dano": 19.0, "alcance": 7.0}
const LIMITE_RETORNO := 12.0
const MAX_BOLAS := 12
const VELOCIDADE_BOLA := 19.0
const OBSTACULOS := 1 | Interativos.CAMADA_OBJETO | Interativos.CAMADA_PORTA | Barricadas.CAMADA_TABUAS

var fase: Fase = Fase.PRONTO
var restante := 0.0
var alvo: Zumbi
var modelo: ModeloDroneEntrega
var _jogador: Jogador
var _mao: Callable
var _motor: AudioStreamPlayer3D
var _alcance := 0.0
var _dano := 0.0
var _rota := PackedVector3Array()
var _passo_rota := 0
var _t_rota := 0.0
var _t_decolagem := 0.0
var _t_rajada := 0.0
var _tiros_rajada := 0
var _t_pouso := 0.0
var _inicio_pouso := Vector3.ZERO
var _saida := Vector3.ZERO
var _t_visual := 0.0
var _bolas: Array[Dictionary] = []
var _lote_bolas: MultiMesh


func configurar(jogador: Jogador, mao: Callable) -> void:
	_jogador = jogador
	_mao = mao


func _ready() -> void:
	top_level = true
	modelo = ModeloDroneEntrega.criar()
	add_child(modelo)
	_motor = AudioStreamPlayer3D.new()
	_motor.bus = Opcoes.EFEITOS
	_motor.name = "HelicesEmVoo"
	_motor.unit_size = 2.2
	_motor.max_distance = 17.0
	_motor.volume_db = -10.0
	var wav := load("res://dados/sons/drone_helices.wav") as AudioStreamWAV
	if wav:
		wav = wav.duplicate()
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		_motor.stream = wav
	add_child(_motor)
	_montar_bolas()
	reiniciar()


func lancar(origem: Vector3, rumo: Vector3) -> bool:
	if fase != Fase.PRONTO or not is_inside_tree():
		return false
	global_position = origem
	_virar(rumo, 1.0)
	_saida = origem + rumo * 0.55 + Vector3.UP * 0.17
	_alcance = FICHA["alcance"]
	_dano = FICHA["dano"]
	_t_decolagem = TEMPO_DECOLAGEM
	_t_rajada = 0.30
	_tiros_rajada = 0
	_t_rota = 0.0
	restante = AUTONOMIA
	fase = Fase.CACANDO
	modelo.scale = Vector3.ONE * 0.75
	modelo.show()
	if _motor.stream:
		_motor.play()
	set_physics_process(true)
	return true


func reiniciar() -> void:
	fase = Fase.PRONTO
	restante = 0.0
	alvo = null
	_rota.clear()
	_bolas.clear()
	_lote_bolas.visible_instance_count = 0
	_t_visual = 0.0
	modelo.position = Vector3.ZERO
	modelo.atualizar(1.0, 1.0, false, false)
	modelo.hide()
	_motor.stop()
	set_physics_process(false)


func bateria() -> float:
	match fase:
		Fase.PRONTO:
			return 1.0
		Fase.CACANDO:
			return clampf(restante / AUTONOMIA, 0.0, 1.0)
		Fase.RECARGA:
			return 1.0 - clampf(restante / RECARGA, 0.0, 1.0)
	return 0.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_jogador):
		reiniciar()
		return
	_atualizar_bolas(delta)
	match fase:
		Fase.CACANDO:
			restante = maxf(restante - delta, 0.0)
			if is_zero_approx(restante):
				fase = Fase.VOLTANDO
				restante = LIMITE_RETORNO
				alvo = null
				_rota.clear()
				_t_rota = 0.0
			else:
				_cacar(delta)
		Fase.VOLTANDO:
			_voltar(delta)
		Fase.POUSANDO:
			_pousar(delta)
		Fase.RECARGA:
			restante = maxf(restante - delta, 0.0)
			if is_zero_approx(restante):
				reiniciar()
	if modelo.visible:
		_t_visual += delta
		modelo.position.y = sin(_t_visual * 5.0) * (0.024 if fase == Fase.CACANDO else 0.0)
		modelo.atualizar(delta, bateria(), true, fase == Fase.CACANDO and _t_decolagem <= 0.0)


func _cacar(delta: float) -> void:
	if _t_decolagem > 0.0:
		_t_decolagem -= delta
		modelo.scale = Vector3.ONE * lerpf(1.0, 0.75, clampf(_t_decolagem / TEMPO_DECOLAGEM, 0.0, 1.0))
		_avancar(_saida, delta)
		return
	_t_rota -= delta
	if not _alvo_valido(alvo):
		alvo = null
	if _t_rota <= 0.0:
		_t_rota = 0.42
		_escolher_alvo()
	if not alvo:
		_acompanhar(delta)
		return
	var ponto := _mira(alvo)
	var frente := ponto - global_position
	if frente.length_squared() <= _alcance * _alcance and _livre(_ponta(), ponto):
		_virar(frente, 1.0 - exp(-14.0 * delta))
		modelo.mirar(ponto)
		_t_rajada -= delta
		var plano := frente.slide(Vector3.UP)
		if _t_rajada <= 0.0 and (plano.length_squared() < 0.009 or -global_basis.z.dot(plano.normalized()) > 0.94):
			_disparar_bolinha(ponto)
			_tiros_rajada += 1
			_t_rajada = 0.12 if _tiros_rajada < 3 else 0.76
			_tiros_rajada %= 3
	else:
		_seguir(alvo.global_position, delta)


## Sem ninguém para caçar, fica por perto do jogador.
func _acompanhar(delta: float) -> void:
	var pe := _jogador.global_position
	if global_position.distance_to(pe + Vector3.UP * ALTURA) < LONGE_DO_JOGADOR:
		return
	if _rota.is_empty() and not _livre(global_position, pe + Vector3.UP * ALTURA):
		_rota = _caminho(pe)
		_passo_rota = 0
	_seguir(pe, delta)


func tem_alvo() -> bool:
	for no in get_tree().get_nodes_in_group("zumbis"):
		if _alvo_valido(no) and no.global_position.distance_to(_jogador.global_position) < PROCURA:
			return true
	return false


## Sem tipo de propósito: a criatura pode ter sido apagada (a luta de chefe tira a onda da cena), e
## passar um objeto apagado para um parâmetro Zumbi derruba o jogo antes do is_instance_valid.
func _alvo_valido(z: Variant) -> bool:
	return is_instance_valid(z) and not z.morto and not z.so_visual and not z.na_equipe() and z._nascendo <= 0.6 and z.is_visible_in_tree()


func _escolher_alvo() -> void:
	var candidatos: Array[Zumbi] = []
	for no in get_tree().get_nodes_in_group("zumbis"):
		if no is Zumbi and _alvo_valido(no):
			candidatos.append(no)
	candidatos.sort_custom(func(a: Zumbi, b: Zumbi) -> bool:
		return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
	alvo = null
	for z in candidatos:
		var pos := z.global_position
		if _livre(_ponta(), _mira(z)) or _livre(global_position, pos + Vector3.UP * ALTURA):
			_rota.clear()
			alvo = z
			return
		var caminho := _caminho(pos)
		if not caminho.is_empty():
			_rota = caminho
			_passo_rota = 0
			alvo = z
			return
	_rota.clear()


func _voltar(delta: float) -> void:
	restante -= delta
	var mao: Vector3 = _mao.call()
	if global_position.distance_squared_to(mao) < 1.5 * 1.5 and _livre(global_position, mao):
		fase = Fase.POUSANDO
		_t_pouso = 0.0
		_inicio_pouso = global_position
		return
	if restante <= 0.0:
		# Um portão fechado pode isolar o drone. O resgate encerra a missão sem cruzar a parede.
		_comecar_recarga()
		return
	var pe := _jogador.global_position
	_t_rota -= delta
	if _t_rota <= 0.0:
		_t_rota = 0.35
		_rota = _caminho(pe)
		_passo_rota = 0
	_seguir(pe, delta)


func _pousar(delta: float) -> void:
	_t_pouso += delta
	var mao: Vector3 = _mao.call()
	var t := smoothstep(0.0, TEMPO_POUSO, _t_pouso)
	if modelo.visible:
		var proximo := _inicio_pouso.lerp(mao, t)
		if not _livre(global_position, proximo):
			_comecar_recarga()
			return
		global_position = proximo
		_virar(-_jogador.global_basis.z, t)
		modelo.scale = Vector3.ONE * lerpf(1.0, 0.75, t)
		if _t_pouso >= TEMPO_POUSO:
			modelo.hide()
			_motor.stop()
	if _t_pouso >= TEMPO_POUSO:
		_comecar_recarga()


func _comecar_recarga() -> void:
	fase = Fase.RECARGA
	restante = RECARGA
	modelo.hide()
	_motor.stop()


func _caminho(destino: Vector3) -> PackedVector3Array:
	var mapa := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(mapa) == 0:
		return PackedVector3Array()
	var de := global_position - Vector3.UP * ALTURA
	var caminho := NavigationServer3D.map_get_path(mapa, de, destino, true)
	if caminho.is_empty() or caminho[-1].distance_squared_to(destino) > 1.6:
		return PackedVector3Array()
	return caminho


func _seguir(pe: Vector3, delta: float) -> void:
	var alto := pe + Vector3.UP * ALTURA
	var proximo := alto
	if not _livre(global_position, alto):
		while _passo_rota < _rota.size() and global_position.distance_squared_to(
				_rota[_passo_rota] + Vector3.UP * ALTURA) < 0.065:
			_passo_rota += 1
		if _passo_rota >= _rota.size():
			return
		proximo = _rota[_passo_rota] + Vector3.UP * ALTURA
	_virar(proximo - global_position, 1.0 - exp(-10.0 * delta))
	_avancar(proximo, delta)


func _avancar(destino: Vector3, delta: float) -> void:
	var prox := global_position.move_toward(destino, VELOCIDADE * delta)
	if _livre(global_position, prox):
		global_position = prox


func _virar(d: Vector3, peso: float) -> void:
	if Vector2(d.x, d.z).length_squared() > 0.0001:
		global_rotation.y = lerp_angle(global_rotation.y, atan2(-d.x, -d.z), peso)


func _livre(de: Vector3, ate: Vector3) -> bool:
	if de.is_equal_approx(ate):
		return true
	var q := PhysicsRayQueryParameters3D.create(de, ate, OBSTACULOS, [_jogador.get_rid()])
	q.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _mira(z: Zumbi) -> Vector3:
	return z.centro() + Vector3.UP * (0.02 if z.rastejando else 0.25)


func _ponta() -> Vector3:
	return modelo.ponta()


func _montar_bolas() -> void:
	var n := MultiMeshInstance3D.new()
	n.name = "BolinhasDeEntrega"
	n.top_level = true
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var esfera := SphereMesh.new()
	esfera.radius = 0.041
	esfera.height = 0.082
	esfera.radial_segments = 7
	esfera.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#FFAF55")
	esfera.material = mat
	_lote_bolas = MultiMesh.new()
	_lote_bolas.transform_format = MultiMesh.TRANSFORM_3D
	_lote_bolas.mesh = esfera
	_lote_bolas.instance_count = MAX_BOLAS
	n.multimesh = _lote_bolas
	add_child(n)
	n.global_transform = Transform3D.IDENTITY


func _disparar_bolinha(ponto: Vector3) -> void:
	if _bolas.size() >= MAX_BOLAS:
		return
	var pos := _ponta()
	var dir := pos.direction_to(ponto)
	_bolas.append({"pos": pos, "dir": dir, "resto": _alcance + 0.4})
	bolinha.emit(pos, dir, _alcance)


func _atualizar_bolas(delta: float) -> void:
	if _bolas.is_empty():
		return
	var espaco := get_world_3d().direct_space_state
	var mascara := OBSTACULOS | Zumbi.CAMADA | Zumbi.CAMADA_ACERTO
	for i in range(_bolas.size() - 1, -1, -1):
		var bola := _bolas[i]
		var de: Vector3 = bola["pos"]
		var dir: Vector3 = bola["dir"]
		var passo := minf(VELOCIDADE_BOLA * delta, bola["resto"])
		var ate := de + dir * passo
		var q := PhysicsRayQueryParameters3D.create(de, ate, mascara, [_jogador.get_rid()])
		q.hit_from_inside = true
		var colisao := espaco.intersect_ray(q)
		if not colisao.is_empty():
			var corpo: Object = colisao["collider"]
			if corpo.has_meta("boneco"):
				var z: Variant = corpo.get_meta("boneco")
				if z is Zumbi and _alvo_valido(z):
					atingiu.emit(z, colisao["position"], dir, _dano)
			_bolas.remove_at(i)
		elif is_equal_approx(passo, bola["resto"]):
			_bolas.remove_at(i)
		else:
			bola["pos"] = ate
			bola["resto"] -= passo
	for i in _bolas.size():
		_lote_bolas.set_instance_transform(i, Transform3D(Basis.IDENTITY, _bolas[i]["pos"]))
	_lote_bolas.visible_instance_count = _bolas.size()
