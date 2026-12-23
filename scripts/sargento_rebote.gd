class_name SargentoRebote
extends Node3D
## Chefe do Endless. O anfitrião fixa a mira e desloca o corpo. Como nos demais
## chefes, cada máquina confere o próprio jogador, inclusive no tiro devolvido.

const MAPA := 1 | Interativos.CAMADA_PORTA
const GUARDA := 0.65
const DEFESA := 1.8
const PREPARO := 0.8
const AVISO := 1.0
const VOO := 0.8
const RAIO := 2.2
const VELOCIDADE := 13.0
const MAO := Vector3(-.86, .94, -.97)
const FRENTE := Vector3(0, 1.02, -1.03)
const ALTURA := 1.62

var chefe: ChefeSolto
var z: Zumbi
var h: HordaRede
var placa := StaticBody3D.new()
var furia := false
var _escudo := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _tiro := MeshInstance3D.new()
var _sirene := AudioStreamPlayer3D.new()
var _origem := Vector3.ZERO
var _alvo := Vector3.ZERO
var _arco := 0.0
var _giro := 0.0
var _erguido := 0.0
var _proximo_arremesso := false
var _retorno := false
var _soltou := false
var _pegou := -1.0
var _acertou := false
var _tempo_voo := 0.0
var _duracao := 0.0
var _inicio := Vector3.ZERO
var _destino := Vector3.ZERO
var _lado := Vector3.ZERO
var _reflexo := Vector3.ZERO
var _vel_tiro := Vector3.ZERO
var _resta := 0.0
var _dano := 0.0
var _intervalo := 0.0


func _init(c: ChefeSolto) -> void:
	name = "SargentoRebote"
	chefe = c
	z = c.z
	h = c._rede
	top_level = true
	placa.collision_layer = 0
	placa.collision_mask = 0
	placa.set_meta("rebote", self)
	add_child(placa)
	var forma := CollisionShape3D.new()
	var casco := ConvexPolygonShape3D.new()
	var pontos := PackedVector3Array()
	for x in [-1, 1]:
		for y in [-1, 1]:
			for d in [-.065, .065]:
				pontos.append(Vector3(x * .455, y * .61, d))
				pontos.append(Vector3(x * .29, y * ALTURA * .5, d))
	casco.points = pontos
	forma.shape = casco
	placa.add_child(forma)
	_escudo.mesh = load("res://dados/zumbis/escudo_rebote.res")
	_escudo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = preload("res://scripts/escudo_rebote.gdshader")
	_mat.set_shader_parameter("cor", load("res://dados/zumbis/escudo_rebote.png"))
	_escudo.material_override = _mat
	placa.add_child(_escudo)
	var bala := SphereMesh.new()
	bala.radius = .055
	bala.height = .11
	bala.radial_segments = 10
	bala.rings = 4
	_tiro.mesh = bala
	_tiro.material_override = LutaNoFantasma._material(Color("#FFD044"))
	_tiro.hide()
	add_child(_tiro)
	_sirene.stream = load("res://dados/sons/rebote.wav")
	_sirene.unit_size = 4.0
	_sirene.max_distance = 32.0
	z.add_child(_sirene)


func controla_movimento() -> bool:
	return chefe.golpe != ""


func _livre(de: Vector3, ate: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(de, ate, MAPA | Zumbi.mascara_extra)
	q.exclude = [h.jogador.get_rid()]
	q.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _pouso(pe: Vector3) -> Vector3:
	var plano := (pe - z.global_position) * Vector3(1, 0, 1)
	# Reserva espaço entre as cápsulas. O jogador ainda está dentro do impacto.
	var p := z.global_position + plano.limit_length(minf(16.0, maxf(plano.length() - .95, 0.0)))
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.25, p + Vector3.DOWN * 1.35, 1, [h.jogador.get_rid()])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or r.normal.y < .78:
		return Vector3.INF
	var fim: Vector3 = r.position + Vector3.UP * .04
	# Varre a cápsula pelo arco, inclusive as portas. Verifica também o capacete.
	for altura: float in [1.8, 1.1, .65]:
		var anterior := z.global_position
		var livre := true
		for i in range(1, 13):
			var t := i / 12.0
			var pos := z.global_position.lerp(fim, t) + Vector3.UP * (4.0 * t * (1.0 - t) * altura)
			var base := Transform3D(z.global_basis, anterior)
			var cab := Vector3.UP * 1.9
			if z.test_move(base, pos - anterior) or not _livre(anterior + cab, pos + cab) or not _livre(anterior + Vector3.UP, pos + Vector3.UP):
				livre = false
				break
			anterior = pos
		if livre:
			_arco = altura
			return fim
	return Vector3.INF


func _escolher(delta: float) -> void:
	chefe._espera -= delta
	var j := chefe._jogador()
	if chefe._espera > 0 or j == null or z._nascendo > 0 or z._ataque >= 0 or z._escalando >= 0 or z._atordoado > 0 or z.grampeado > 0 or z.na_janela != Vector3.INF:
		return
	chefe._espera = .2
	var pe := j.global_position
	var d := pe - z.global_position
	if absf(d.y) > 1.3 or not _livre(z.centro(), pe + Vector3.UP):
		return
	d.y = 0
	if d.length() > 10.0:
		var fim := _pouso(pe)
		if fim.is_finite():
			chefe._mandar("salto", fim)
		return
	if d.length() >= 4.0 and _proximo_arremesso:
		_proximo_arremesso = false
		chefe._mandar("bumerangue", pe + Vector3.UP * 1.05)
	else:
		_proximo_arremesso = true
		chefe._mandar("guarda", pe)


func iniciar(acao: String, ponto: Vector3) -> void:
	chefe.golpe = acao
	chefe.t_golpe = 0.0
	chefe._espera = 3.5 if furia else 5.0
	placa.collision_layer = 0
	_pegou = -1.0
	_soltou = false
	_retorno = false
	_acertou = false
	_erguido = 0.0
	if chefe._anel:
		chefe._anel.hide()
	if acao == "":
		return
	z._ataque = -1.0
	z.velocity = Vector3.ZERO
	_origem = z.global_position
	_alvo = ponto
	var direcao := ponto - _origem
	_giro = atan2(-direcao.x, -direcao.z)
	if acao == "salto":
		_sirene.play()
	elif acao == "guarda":
		chefe._som("pisada")
	else:
		chefe._som("pulso_aviso")


func mover(delta: float) -> void:
	z._vel_atual = 0.0
	z.empurrao = Vector3.ZERO
	z.rotation.y = _giro
	z._atordoado = maxf(z._atordoado - delta, 0)
	if chefe.golpe != "salto":
		return
	var t := clampf((chefe.t_golpe - AVISO) / VOO, 0.0, 1.0)
	if t <= 0.0:
		return
	var proximo := _origem.lerp(_alvo, t) + Vector3.UP * (4.0 * t * (1 - t) * _arco)
	# Uma porta pode fechar depois da marcação. Interrompe o salto em vez de atravessar.
	if not _livre(z.global_position + Vector3.UP, proximo + Vector3.UP):
		chefe._mandar("")
		return
	var toque := z.move_and_collide(proximo - z.global_position)
	if toque and not (t > .85 and toque.get_normal().y > .75):
		chefe._mandar("")


func atualizar(delta: float) -> void:
	if not furia and z.vida <= z.vida_max * .3:
		furia = true
		chefe._espera = minf(chefe._espera, 3.5)
		z._mat.set_shader_parameter("furia_rebote", true)
		_sirene.pitch_scale = 1.3
		_sirene.play()
	z.ritmo = 1.3 if furia else 1.0
	_intervalo = maxf(_intervalo - delta, 0)
	if _resta > 0:
		_voar_tiro(delta)
	if chefe.golpe == "" and chefe.dono:
		_escolher(delta)
	chefe.t_golpe += delta
	var t := chefe.t_golpe
	var luz := 0.0
	var ataque := chefe.golpe
	match ataque:
		"guarda":
			_erguido = smoothstep(.0, GUARDA, t)
			if t - delta < .32 and t >= .32:
				chefe._som("pisada")
			if t >= GUARDA + DEFESA:
				iniciar("", Vector3.ZERO)
			elif t >= GUARDA:
				placa.collision_layer = Zumbi.CAMADA_ACERTO
				luz = .85 + .15 * sin(t * 18.0)
		"bumerangue":
			if t >= PREPARO:
				_lancar(delta)
		"salto":
			if t < AVISO + VOO:
				chefe._mostrar_anel(_alvo, RAIO, Color("#FF374F") if fmod(t, .23) < .16 else Color("#FFC6A1"))
			elif not _acertou:
				_acertou = true
				if chefe._anel:
					chefe._anel.hide()
				chefe._som("pisada")
				var p := h.jogador.global_position
				if absf(p.y - _alvo.y) < 1.3 and Vector2(p.x - _alvo.x, p.z - _alvo.z).length() <= RAIO and _livre(_alvo + Vector3.UP, p + Vector3.UP):
					h.levar(32.0, z)
			if t >= AVISO + VOO + .9:
				iniciar("", Vector3.ZERO)
	_mat.set_shader_parameter("guarda", luz)
	if not _soltou:
		var mao := MAO.lerp(FRENTE, _erguido)
		if chefe.golpe == "bumerangue" and _pegou < 0.0:
			mao += Vector3(-.36, .23, .34) * smoothstep(0, PREPARO, t)
		if chefe.golpe == "salto":
			mao.y += .65 * sin(PI * clampf((t - AVISO) / VOO, 0, 1))
		placa.global_transform = z._visual.global_transform * Transform3D(Basis(Vector3.UP, .23 * (1.0 - _erguido)), mao)


func _trajeto(de: Vector3, ate: Vector3) -> void:
	_inicio = de
	_destino = ate
	_duracao = maxf(.08, de.distance_to(ate) / VELOCIDADE)
	_tempo_voo = 0.0
	_acertou = false


func _lancar(delta: float) -> void:
	if _pegou >= 0.0:
		if chefe.t_golpe - _pegou >= .6:
			iniciar("", Vector3.ZERO)
		return
	if not _soltou:
		_soltou = true
		var dir := (_alvo - _origem) * Vector3(1, 0, 1)
		_lado = dir.normalized().cross(Vector3.UP)
		_trajeto(placa.global_position, _alvo + dir.normalized() * 1.0)
		chefe._som("pulso")
	_tempo_voo += delta
	var t := clampf(_tempo_voo / _duracao, 0, 1)
	var de := placa.global_position
	var ate := _inicio.lerp(_destino, t)
	if _retorno:
		ate += _lado * (sin(PI * t) * minf(1.6, _duracao * 2.5))
	var bateu := not _livre(de, ate)
	if bateu:
		ate = de
	placa.global_position = ate
	placa.global_basis = Basis(Vector3.UP, chefe.t_golpe * 17.0) * Basis(Vector3.RIGHT, PI * .5)
	var pe := h.jogador.global_position
	var perto := Geometry3D.get_closest_point_to_segment(pe + Vector3.UP, de, ate) if not de.is_equal_approx(ate) else de
	var dist := perto - pe
	if not _acertou and Vector2(dist.x, dist.z).length() < .86 and dist.y > .05 and dist.y < (1.12 if h.jogador.agachado else 1.85) and _livre(perto, pe + Vector3.UP):
		h.levar(22.0, z)
		_acertou = true
	if t >= 1.0 or bateu:
		if _retorno:
			_pegou = chefe.t_golpe
			_soltou = false
			chefe._som("pisada")
		else:
			_retorno = true
			_trajeto(ate, z.to_global(MAO))


## O tiro volta para onde o jogador estava. A máquina que disparou resolve
## a colisão apenas com seu próprio jogador, sem atravessar a cobertura.
func refletir(ponto: Vector3, origem: Vector3, dano: float) -> void:
	if placa.collision_layer == 0 or z.morto or dano <= 0:
		return
	if _intervalo > 0.0 or _resta > 0.0:
		if _resta > 0:
			_dano = minf(20.0, _dano + dano)
		return
	_intervalo = .4
	_reflexo = ponto
	_vel_tiro = ponto.direction_to(origem) * 16.0
	_resta = (ponto.distance_to(origem) + .35) / 16.0
	_dano = minf(20.0, dano)
	_tiro.global_position = ponto
	_tiro.show()


func _voar_tiro(delta: float) -> void:
	var ate := _reflexo + _vel_tiro * minf(delta, _resta)
	_resta -= delta
	var olho := h.jogador.camera.global_position
	var proximo := Geometry3D.get_closest_point_to_segment(olho, _reflexo, ate)
	if not _livre(_reflexo, ate):
		_resta = 0
	elif proximo.distance_to(olho) <= .34:
		h.levar(_dano, z)
		_resta = 0
	_reflexo = ate
	_tiro.global_position = ate
	if _resta <= 0:
		_tiro.hide()


func pose() -> void:
	var t := chefe.t_golpe
	var levantar := .0
	var abrir := .0
	if chefe.golpe == "bumerangue":
		abrir = smoothstep(.0, PREPARO, t) * (1.0 - smoothstep(PREPARO, PREPARO + .23, t))
		levantar = .42 * abrir
	if chefe.golpe == "salto":
		var salto := sin(PI * clampf((t - AVISO) / VOO, 0, 1))
		var agacha := sin(PI * clampf(t / AVISO, 0, 1))
		levantar = .85 * salto
		z._pose(Zumbi.Osso.RAIZ, Vector3.DOWN * .14 * agacha, Vector3(-.2 * agacha, 0, 0))
		z._pose(Zumbi.Osso.PERNA_E, Vector3.ZERO, Vector3(1.1 * salto, 0, .1))
		z._pose(Zumbi.Osso.PERNA_D, Vector3.ZERO, Vector3(.7 * salto, 0, -.1))
	if z._ataque < 0:
		z._pose(Zumbi.Osso.BRACO_E, Vector3.ZERO, Vector3(levantar - .15, .39 + .85 * abrir - .94 * _erguido, 0))
		z._pose(Zumbi.Osso.BRACO_D, Vector3.ZERO, Vector3(-.86 + .8 * _erguido, -.24 + .8 * _erguido, 0))


func encerrar() -> void:
	placa.collision_layer = 0
	_sirene.stop()
	hide()
	if chefe._anel:
		chefe._anel.hide()
