class_name Jogador
extends CharacterBody3D
## Jogador em 1ª pessoa para testar o mapa e as armas.
## N liga o voo livre (atravessa paredes) para analisar o mapa por dentro.
## Ctrl ou C (segurando) agacha: cápsula baixa, câmera desce suave e anda mais devagar.

signal pediu_sair

const VEL_ANDAR := 4.5
const VEL_CORRER := 6.5
const PULO := 4.5
const GRAVIDADE := 14.0
const SENSIBILIDADE := 0.0025
## 0 (arma no quadril) a 1 (mirando): a sensibilidade de quem mira é outra (ver Opcoes).
var mirando := 0.0
const VEL_VOO := 6.0
## Degrau mais alto que o jogador sobe andando, sem pular (piso empilhado, calçada...).
const DEGRAU := 0.4
## Agachar.
const VEL_AGACHADO := 2.2
const RAIO := 0.35
const ALT_EM_PE := 1.7
const ALT_AGACHADO := 1.05
const OLHO_EM_PE := 1.6
const OLHO_AGACHADO := 0.95
## Quão rápido a câmera desce/sobe (maior = mais rápido).
const SUAVE_OLHO := 12.0

var camera: Camera3D
## Recuo da arma (pitch, yaw) em radianos, somado à mira. O Atirador empurra e ele volta sozinho.
var recuo := Vector2.ZERO
## Inclinação lateral da câmera (tremor).
var rolagem := 0.0
## Multiplicador de velocidade (mirando anda mais devagar).
var mult_vel := 1.0
## Perk Banda Larga: anda e corre mais rápido.
var bonus_vel := 1.0
## Segundos que o jogador ainda fica lento (poça de gosma do Gotejador).
var lento := 0.0
var voando := false
## Empurrado ou puxado por um golpe (fone do Ramal): soma na velocidade, ainda dá para andar.
var _arrasto := Vector3.ZERO
var _arrasto_t := 0.0
## Quando true, ignora o mouse (painel de ajuste aberto).
var travado := false
## Segurando Ctrl/C. Fica true até ter espaço para levantar (embaixo de mesa continua agachado).
var agachado := false
## Sentado numa cadeira (cena de acordar na mesa, cenas.gd): fica com o olho baixo até soltar.
var sentado := false

var _inclinacao := 0.0
## Cenas de luta (agarrão e final do Encarregado): a câmera sai do lugar para os lados (metros).
var desvio_camera := Vector3.ZERO
var inclinacao_lateral := 0.0
## Enquadrar: {"t", "tempo", "de", "para", "giro", "inclina", "lugar"}; vazio = câmera livre.
var _foco := {}
## Dash (katana): velocidade fixa por um tempo, atravessando as criaturas, sem levar dano.
var _dash_vel := Vector3.ZERO
var _dash_t := 0.0
const VEL_PUXAO_CHICOTE := 15.0
var _puxao_guia := Vector3.ZERO
var _puxao_destino := Vector3.ZERO
var _puxao_etapa := -1
var _forma: CollisionShape3D
## Anti-trava: último lugar firme onde o jogador esteve (de pé no chão, sem nada dentro dele).
## Se ele cair muito abaixo disso ou ficar preso dentro de parede/piso, volta para lá.
const QUEDA_MAX := 4.0
const PRESO_MAX := 0.6
const FORA_MAX := 0.3
## func(posição) -> bool. A Progressao põe aqui a conta das zonas; vazio = mapa sem limite.
var dentro_do_mapa := Callable()
var _seguro := Vector3.INF
var _t_seguro := 0.0
var _t_preso := 0.0
var _t_fora := 0.0
var _q_preso: PhysicsShapeQueryParameters3D
var _q_preso_baixo: PhysicsShapeQueryParameters3D
var _q_em_pe: PhysicsShapeQueryParameters3D


func _ready() -> void:
	_forma = CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = RAIO
	capsula.height = ALT_EM_PE
	_forma.shape = capsula
	_forma.position.y = ALT_EM_PE * 0.5
	add_child(_forma)

	camera = Camera3D.new()
	camera.position.y = OLHO_EM_PE
	camera.fov = Opcoes.campo()
	camera.near = 0.03
	camera.far = 120.0
	add_child(camera)
	camera.make_current()
	floor_snap_length = DEGRAU  # desce degraus sem "voar"
	floor_max_angle = deg_to_rad(55.0)  # escada curta e inclinada também conta como chão


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not travado:
		var giro := Opcoes.giro(event.relative, SENSIBILIDADE, mirando)
		rotate_y(-giro.x)
		_inclinacao = clampf(_inclinacao - giro.y, -1.45, 1.45)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			pediu_sair.emit()
		elif event.keycode == KEY_N:
			alternar_voo()


func alternar_voo() -> void:
	cancelar_puxao_chicote()
	voando = not voando
	_forma.disabled = voando
	_agachar(false)
	camera.position.y = OLHO_EM_PE
	_seguro = Vector3.INF
	velocity = Vector3.ZERO


func olhar_para(alvo: Vector3) -> void:
	var olho := camera.global_position
	var d := alvo - olho
	rotation.y = atan2(-d.x, -d.z)
	_inclinacao = atan2(d.y, Vector2(d.x, d.z).length())


## Olhar para cima/baixo (radianos, + = para cima). Usado pelas cenas.
func definir_inclinacao(v: float) -> void:
	_inclinacao = clampf(v, -1.45, 1.45)


func inclinacao() -> float:
	return _inclinacao


## Zera tudo o que sobrou do movimento: dash, pulo, empurrão, recuo e tremor.
func parar_impulsos() -> void:
	cancelar_puxao_chicote()
	velocity = Vector3.ZERO
	_dash_t = 0.0
	_arrasto_t = 0.0
	recuo = Vector2.ZERO
	rolagem = 0.0
	inclinacao_lateral = 0.0


## Leva o jogador até "lugar" e vira a câmera para "alvo", em segundos de verdade (vale em câmera
## lenta). Use com travado = true.
func enquadrar(alvo: Vector3, lugar: Vector3, tempo := 0.25) -> void:
	_foco = {"t": 0.0, "tempo": maxf(tempo, 0.01), "de": global_position, "para": lugar, "alvo": alvo,
		"giro": rotation.y, "inclina": _inclinacao}


func _seguir_foco(delta: float) -> void:
	_foco["t"] += delta / maxf(Engine.time_scale, 0.01)
	var k := smoothstep(0.0, 1.0, clampf(float(_foco["t"]) / float(_foco["tempo"]), 0.0, 1.0))
	global_position = (_foco["de"] as Vector3).lerp(_foco["para"], k)
	velocity = Vector3.ZERO
	var d: Vector3 = (_foco["alvo"] as Vector3) - ((_foco["para"] as Vector3) + Vector3.UP * camera.position.y)
	rotation.y = lerp_angle(float(_foco["giro"]), atan2(-d.x, -d.z), k)
	_inclinacao = lerpf(float(_foco["inclina"]), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.45, 1.45), k)
	if k >= 1.0:
		_foco = {}


func _process(delta: float) -> void:
	if not _foco.is_empty():
		_seguir_foco(delta)
	camera.position.x = desvio_camera.x
	camera.position.z = desvio_camera.z
	camera.rotation = Vector3(clampf(_inclinacao + recuo.x, -1.5, 1.5), recuo.y, rolagem + inclinacao_lateral)


func _physics_process(delta: float) -> void:
	var v := Vector2.ZERO
	if not travado:
		if Input.is_physical_key_pressed(KEY_W):
			v.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S):
			v.y += 1.0
		if Input.is_physical_key_pressed(KEY_A):
			v.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			v.x += 1.0
	var correndo := Input.is_physical_key_pressed(KEY_SHIFT)

	if voando:
		var dir := camera.global_transform.basis * Vector3(v.x, 0, v.y)
		if Input.is_physical_key_pressed(KEY_SPACE):
			dir.y += 1.0
		if Input.is_physical_key_pressed(KEY_CTRL):
			dir.y -= 1.0
		var rapido := VEL_VOO * (3.0 if correndo else 1.0)
		global_position += dir.normalized() * rapido * delta if dir.length() > 0.01 else Vector3.ZERO
		return

	var quer_agachar := sentado or (not travado and (Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C)))
	if quer_agachar and not agachado:
		_agachar(true)
	elif not quer_agachar and agachado and _cabe_em_pe():
		_agachar(false)
	var olho := OLHO_AGACHADO if agachado else OLHO_EM_PE
	camera.position.y = lerpf(camera.position.y, olho, minf(1.0, SUAVE_OLHO * delta))
	if agachado:
		correndo = false

	if _dash_t > 0.0:
		_dash_t -= delta
		velocity = Vector3(_dash_vel.x, minf(velocity.y, 0.0) - GRAVIDADE * delta, _dash_vel.z)
		move_and_slide()  # atravessa as criaturas: não passa pelo _esbarrar
		if _dash_t <= 0.0:
			_dash_t = -0.15  # um respiro sem levar dano depois do dash
		return
	if _dash_t < 0.0:
		_dash_t = minf(_dash_t + delta, 0.0)
	if em_puxao_chicote():
		if not travado and not sentado:
			_mover_puxao_chicote(delta)
			return
		cancelar_puxao_chicote()
	var vel := (VEL_AGACHADO if agachado else (VEL_CORRER if correndo else VEL_ANDAR)) * mult_vel * bonus_vel
	if lento > 0.0:
		lento -= delta
		vel *= 0.5
	var dir := (transform.basis * Vector3(v.x, 0, v.y)).normalized()
	velocity.x = dir.x * vel
	velocity.z = dir.z * vel
	if _arrasto_t > 0.0:
		_arrasto_t -= delta
		velocity.x = velocity.x * 0.5 + _arrasto.x
		velocity.z = velocity.z * 0.5 + _arrasto.z
	if is_on_floor():
		velocity.y = PULO if Input.is_physical_key_pressed(KEY_SPACE) and not travado and not agachado else 0.0
	else:
		velocity.y -= GRAVIDADE * delta
	var no_chao := is_on_floor() and velocity.y <= 0.0
	var antes := global_position
	_esbarrar(delta)
	move_and_slide()
	_anti_trava(delta)
	# andou bem menos do que queria (bateu num degrau): tenta subir
	if no_chao and dir.length() > 0.1:
		var andou := Vector2(global_position.x - antes.x, global_position.z - antes.z).length()
		if andou < vel * delta * 0.5:
			_subir_degrau(Vector3(dir.x, 0, dir.z) * vel * delta)


## As criaturas seguram o jogador só de lado, nunca por baixo. Na física comum a cápsula delas virava
## chão: cercado, ele era empurrado para cima, andava nas cabeças e passava por cima do muro.
func _esbarrar(delta: float) -> void:
	var sai := Vector3.ZERO
	var perto: Array = []  # [direção para longe da criatura, quanto ainda dá para chegar perto (m/s)]
	for z: Zumbi in get_tree().get_nodes_in_group("zumbis"):
		var minimo := z.raio_de_contato(self)
		if minimo <= 0.0:
			continue
		var d := (global_position - z.global_position) * Vector3(1, 0, 1)
		var dist := d.length()
		if dist > minimo + 1.0:
			continue
		var n := d / dist if dist > 0.01 else global_basis.z
		perto.append([n, maxf(dist - minimo, 0.0) / delta])
		if dist < minimo - 0.02:
			sai += n * (minimo - dist) * 8.0  # uma dentro da outra: afasta devagar
	var v := velocity * Vector3(1, 0, 1)
	for volta in 3:  # mais de uma volta: escorregar de uma pode levar contra a outra
		for p: Array in perto:
			var contra: float = -v.dot(p[0]) - float(p[1])
			if contra > 0.0:
				v += p[0] * contra
	v += sai.limit_length(2.0)
	velocity.x = v.x
	velocity.z = v.z


## Dá para usar daqui a peça "no" no ponto "alvo"? Não, se há parede ou porta no meio. A própria peça
## não conta; vale ver o ponto ou um pouco acima dele (um móvel baixo na frente não atrapalha).
func alcanca(alvo: Vector3, no: Node) -> bool:
	var espaco := get_world_3d().direct_space_state
	for sobe: float in [0.0, 0.5]:
		var q := PhysicsRayQueryParameters3D.create(camera.global_position, alvo + Vector3.UP * sobe,
			1 | Interativos.CAMADA_PORTA, [get_rid()])
		var r := espaco.intersect_ray(q)
		if r.is_empty() or no.is_ancestor_of(r["collider"]):
			return true
	return false


## Guarda o último lugar firme e devolve o jogador para lá se ele cair por um buraco do mapa
## (mais de QUEDA_MAX abaixo), ficar preso dentro de alguma coisa por mais de PRESO_MAX segundos ou
## sair do mapa (dentro_do_mapa).
func _anti_trava(delta: float) -> void:
	if _q_preso == null:
		var c := CapsuleShape3D.new()
		c.radius = 0.28  # um pouco menor que a cápsula: encostar em parede não conta
		c.height = 1.4  # começa 25 cm acima do pé: degrau e escada íngreme não contam
		_q_preso = PhysicsShapeQueryParameters3D.new()
		_q_preso.shape = c
		_q_preso.collision_mask = 1
		_q_preso.exclude = [get_rid()]
	if _q_preso_baixo == null:
		var cb := CapsuleShape3D.new()
		cb.radius = 0.28
		cb.height = 0.7  # mesma ideia agachado: de 25 cm até 95 cm
		_q_preso_baixo = PhysicsShapeQueryParameters3D.new()
		_q_preso_baixo.shape = cb
		_q_preso_baixo.collision_mask = 1
		_q_preso_baixo.exclude = [get_rid()]
	var q := _q_preso_baixo if agachado else _q_preso
	q.transform = Transform3D(Basis(), global_position + Vector3(0, 0.6 if agachado else 0.95, 0))
	var dentro := not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
	_t_preso = _t_preso + delta if dentro else 0.0
	var fora: bool = dentro_do_mapa.is_valid() and not travado and not dentro_do_mapa.call(global_position)
	_t_fora = _t_fora + delta if fora else 0.0
	if is_on_floor() and not dentro and not fora and get_floor_normal().y > 0.7:
		_t_seguro += delta
		if _t_seguro > 0.25 or _seguro == Vector3.INF:
			_seguro = global_position
			_t_seguro = 0.0
	if _seguro == Vector3.INF:
		return
	if _t_preso > PRESO_MAX or _t_fora > FORA_MAX or global_position.y < _seguro.y - QUEDA_MAX:
		voltar_ao_seguro()


## Troca a cápsula entre de pé e agachado (o pé fica no mesmo lugar).
func _agachar(sim: bool) -> void:
	agachado = sim
	var h := ALT_AGACHADO if sim else ALT_EM_PE
	(_forma.shape as CapsuleShape3D).height = h
	_forma.position.y = h * 0.5


## Tem espaço em cima para ficar de pé? (embaixo de mesa ou de teto baixo não tem)
func _cabe_em_pe() -> bool:
	if _q_em_pe == null:
		var c := CapsuleShape3D.new()
		c.radius = 0.33
		c.height = ALT_EM_PE - 0.3
		_q_em_pe = PhysicsShapeQueryParameters3D.new()
		_q_em_pe.shape = c
		_q_em_pe.exclude = [get_rid()]
	_q_em_pe.collision_mask = collision_mask
	_q_em_pe.transform = Transform3D(Basis(), global_position + Vector3(0, 0.3 + (ALT_EM_PE - 0.3) * 0.5, 0))
	return get_world_3d().direct_space_state.intersect_shape(_q_em_pe, 1).is_empty()


## Esquece o lugar firme (teletransporte de propósito: começo de jogo, morte, voo).
func esquecer_seguro() -> void:
	_seguro = Vector3.INF
	_t_preso = 0.0
	_t_fora = 0.0


func voltar_ao_seguro() -> void:
	if _seguro == Vector3.INF:
		return
	cancelar_puxao_chicote()
	global_position = _seguro + Vector3(0, 0.05, 0)
	velocity = Vector3.ZERO
	_t_preso = 0.0
	_t_fora = 0.0


## Se tem um degrau baixo (até DEGRAU) logo à frente, sobe o jogador para cima dele.
## Funciona também no meio de uma rampa ou escada (o teste olha só para a frente, a partir de cima).
func _subir_degrau(passo: Vector3) -> void:
	if passo.length() < 0.0001:
		return
	var frente := passo.normalized() * maxf(passo.length(), 0.3)
	# 1) tem algo na frente na altura dos pés? (de pé no lugar, empurrando para a frente)
	var batida := KinematicCollision3D.new()
	if not test_move(global_transform, frente, batida):
		return
	var alto := global_transform.translated(Vector3(0, DEGRAU, 0))
	# 2) lá em cima tem espaço para subir e para andar para a frente?
	if test_move(global_transform, Vector3(0, DEGRAU, 0)) or test_move(alto, frente):
		return  # teto baixo, ou é parede de verdade
	# 3) onde o pé pousa lá na frente
	var pouso := KinematicCollision3D.new()
	if not test_move(alto.translated(frente), Vector3(0, -DEGRAU - 0.05, 0), pouso):
		return
	if pouso.get_normal().y < 0.5:
		return
	var subida := DEGRAU - pouso.get_travel().length()
	if subida > 0.01:
		global_position.y += subida + 0.005


func dar_dash(vel: Vector3, tempo: float) -> void:
	cancelar_puxao_chicote()
	_dash_vel = vel
	_dash_t = tempo


## Empurra ou puxa por um instante (quem puxa chama de novo a cada quadro). Respeita as paredes.
func arrastar(vel: Vector3, tempo: float = 0.1) -> void:
	_arrasto = vel
	_arrasto_t = tempo


func em_dash() -> bool:
	return _dash_t > 0.0


## O primeiro trecho deixa a cápsula acima da quina antes de atravessar até o piso.
func iniciar_puxao_chicote(guia: Vector3, destino: Vector3) -> bool:
	if voando or travado or sentado or em_dash() or em_puxao_chicote():
		return false
	var subida := guia - global_position
	if test_move(global_transform, subida) or test_move(global_transform.translated(subida), destino - guia):
		return false
	_puxao_guia = guia
	_puxao_destino = destino
	_puxao_etapa = 0
	velocity = Vector3.ZERO
	return true


func em_puxao_chicote() -> bool:
	return _puxao_etapa >= 0


func cancelar_puxao_chicote() -> void:
	if em_puxao_chicote():
		_puxao_etapa = -1
		velocity = Vector3.ZERO


func _mover_puxao_chicote(delta: float) -> void:
	var destino := _puxao_guia if _puxao_etapa == 0 else _puxao_destino
	var falta := destino - global_position
	var passo := falta.limit_length(VEL_PUXAO_CHICOTE * delta)
	if move_and_collide(passo):
		cancelar_puxao_chicote()
	elif passo.is_equal_approx(falta):
		if _puxao_etapa == 0:
			_puxao_etapa = 1
		else:
			cancelar_puxao_chicote()


## Sem levar dano: no dash e um instante depois.
func invulneravel() -> bool:
	return _dash_t != 0.0


## Para onde o jogador está andando (WASD), no mundo; zero se parado.
func direcao_andando() -> Vector3:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		v.y += 1.0
	if Input.is_physical_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		v.x += 1.0
	return (transform.basis * Vector3(v.x, 0, v.y)).normalized() if v.length() > 0.0 else Vector3.ZERO


func movendo() -> float:
	return clampf(Vector2(velocity.x, velocity.z).length() / VEL_CORRER, 0.0, 1.0)
