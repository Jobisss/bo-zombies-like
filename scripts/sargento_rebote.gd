class_name SargentoRebote
extends Node3D
## Sargento Rebote, chefe do Endless (onda 25 em diante). Quatro golpes:
##   - guarda: bate duas vezes no escudo, levanta e avança virando devagar para o alvo. Tiro na placa
##     volta em quem atirou. Saída: dar a volta (correndo ou de perto) e acertar as costas.
##   - mira > bumerangue > volta: a faixa âmbar no chão mostra por onde o escudo passa. Mira onde a
##     pessoa VAI estar; a faixa trava 0,35 s antes. Na ponta ele para girando, mostra a curva e volta.
##     Saída: mudar de direção ou agachar (voa na altura do peito). Sem escudo o corpo fica aberto.
##   - salto: só com o alvo a mais de 10 m. O círculo mostra onde cai e enche até a hora do impacto;
##     depois uma onda corre pelo chão. Saída: sair do círculo e pular a onda.
##   - fúria: com 30% da vida ruge (parado e aberto), corre 30% mais e ataca com menos intervalo.
## Rede: o PC do dono escolhe golpe, ponto e hora de cada parte; todos rodam igual e cada PC confere
## só o próprio jogador, inclusive no tiro devolvido.

const MAPA := 1 | Interativos.CAMADA_PORTA
const ESPERA := 4.0
const ESPERA_FURIA := 2.4
const FURIA := 0.3
const RUGIDO := 1.1

const GUARDA := 0.65
const DEFESA := 2.4
const GIRO_GUARDA := 1.05  # rad/s: andando em volta ele quase acompanha; correndo, não
const PASSO_GUARDA := 1.2
const VEL_REFLEXO := 18.0
const DANO_REFLEXO := 20.0
const REFLEXO_CADA := 0.4

const ARREMESSO_DE := 2.5
const ARREMESSO_ATE := 12.0
const PREPARO := 0.55
const TRAVA := 0.35
const VELOCIDADE := 15.0
const ALTURA_VOO := 1.25
const PARADO_NO_AR := 0.6
const LARGO := 0.86
const CURVA_MAX := 3.5
const RECUPERA := 0.6
const DANO_ESCUDO := 22.0

const SALTO_DE := 10.0
const AVISO := 0.95
const VOO := 0.75
const RAIO := 2.2
const DANO_SALTO := 32.0
const ONDA_ATE := 5.5
const ONDA_TEMPO := 0.5
const DANO_ONDA := 14.0
const LEVANTA := 0.9
## Até onde ele adianta a mira de quem corre.
const ADIANTA_MAX := 8.0

const MAO := Vector3(-.86, .94, -.97)
const FRENTE := Vector3(0, 1.02, -1.03)
const ALTURA := 1.62
const AMBAR := Color("#FFC23D")
const PERIGO := Color("#FF374F")

var chefe: ChefeSolto
var z: Zumbi
var h: HordaRede
var placa := StaticBody3D.new()
var furia := false
var _escudo := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _tiro := MeshInstance3D.new()
var _sirene := AudioStreamPlayer3D.new()
var _metal := AudioStreamPlayer3D.new()
var _origem := Vector3.ZERO
var _alvo := Vector3.ZERO
var _arco := 0.0
var _giro := 0.0
var _erguido := 0.0
var _proximo_arremesso := false
var _rugiu := false
## Voo do escudo: "" (na mão), "ida", "ar" (parado na ponta) ou "volta".
var voo := ""
var _t_voo := 0.0
var _caminho := PackedVector3Array()
var _comprimento := 0.0
var _pegou := -1.0
var _acertou := false
var _acertou_onda := false
var _pousou := false
var _folga := -INF
## Tiro devolvido (só no PC de quem atirou).
var _reflexo := Vector3.ZERO
var _vel_tiro := Vector3.ZERO
var _resta := 0.0
var _dano := 0.0
var _intervalo := 0.0
var _batida := 1.0
var _t_luz := 0.0
## Marcas no chão e rastro.
var _faixa := MeshInstance3D.new()
var _rastro := MeshInstance3D.new()
var _pontos_rastro := PackedVector3Array()
var _disco := MeshInstance3D.new()
var _poeira := CPUParticles3D.new()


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
	bala.radius = .06
	bala.height = .12
	bala.radial_segments = 8
	bala.rings = 4
	_tiro.mesh = bala
	_tiro.scale = Vector3(1, 1, 7)
	_tiro.material_override = LutaNoFantasma._material(Color("#FFD044"))
	_marca(_tiro)
	for fita: MeshInstance3D in [_faixa, _rastro]:
		fita.mesh = ImmediateMesh.new()
		var m := LutaNoFantasma._material(Color.WHITE)
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		fita.material_override = m
		_marca(fita)
	var cil := CylinderMesh.new()
	cil.top_radius = 1.0
	cil.bottom_radius = 1.0
	cil.height = .02
	cil.radial_segments = 28
	cil.rings = 1
	_disco.mesh = cil
	var md := LutaNoFantasma._material(Color(PERIGO, .3))
	md.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_disco.material_override = md
	_marca(_disco)
	_montar_poeira()
	_sirene.stream = load("res://dados/sons/rebote.wav")
	_sirene.unit_size = 4.0
	_sirene.max_distance = 32.0
	z.add_child(_sirene)
	_metal.unit_size = 4.0
	_metal.max_distance = 30.0
	placa.add_child(_metal)


func _marca(m: MeshInstance3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.hide()
	add_child(m)


func _montar_poeira() -> void:
	_poeira.emitting = false
	_poeira.one_shot = true
	_poeira.explosiveness = 1.0
	_poeira.amount = 14
	_poeira.lifetime = .5
	var grao := SphereMesh.new()
	grao.radius = .12
	grao.height = .24
	grao.radial_segments = 6
	grao.rings = 3
	grao.material = LutaNoFantasma._material(Color("#D9CBB8"))
	_poeira.mesh = grao
	_poeira.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_poeira.emission_ring_axis = Vector3.UP
	_poeira.emission_ring_radius = 1.1
	_poeira.emission_ring_inner_radius = .8
	_poeira.emission_ring_height = .1
	_poeira.direction = Vector3.UP
	_poeira.spread = 70.0
	_poeira.initial_velocity_min = 1.4
	_poeira.initial_velocity_max = 3.0
	_poeira.gravity = Vector3.DOWN * 7.0
	_poeira.scale_amount_min = .5
	var some := Curve.new()
	some.add_point(Vector2(0, 1))
	some.add_point(Vector2(1, 0))
	_poeira.scale_amount_curve = some
	add_child(_poeira)


func _som_metal(nome: String, tom := 1.0) -> void:
	_metal.stream = load("res://dados/sons/%s.wav" % nome)
	_metal.pitch_scale = tom
	_metal.play()


func controla_movimento() -> bool:
	return chefe.golpe != ""


## A placa levantada segura golpe corpo a corpo que vem de "de" (Katana, Teclado, Mouse).
static func segura(alvo: Variant, de: Vector3) -> bool:
	var s: SargentoRebote = (alvo as Zumbi).rebote if alvo is Zumbi else null
	if s == null or s.placa.collision_layer == 0:
		return false
	var d := (de - s.z.global_position) * Vector3(1, 0, 1)
	if d.normalized().dot(-s.z.global_basis.z) < .6:
		return false
	s._bater(s.placa.global_position)
	return true


func _livre(de: Vector3, ate: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(de, ate, MAPA | Zumbi.mascara_extra)
	q.exclude = [h.jogador.get_rid()]
	q.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# ------------------------------------------------------------------ só o dono: qual golpe, onde e quando
## Onde a pessoa vai estar daqui a "tempo" se continuar no mesmo passo.
func _previsto(j: Node3D, tempo: float) -> Vector3:
	var vel := (j as CharacterBody3D).velocity * Vector3(1, 0, 1) if j is CharacterBody3D else Vector3.ZERO
	return j.global_position + (vel * tempo).limit_length(ADIANTA_MAX)


func _pouso(pe: Vector3) -> Vector3:
	var plano := (pe - z.global_position) * Vector3(1, 0, 1)
	# Cai um pouco antes: quem ficou parado ainda está dentro do círculo.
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
	if j == null or z._nascendo > 0 or z._ataque >= 0 or z._escalando >= 0 or z._atordoado > 0 \
			or z.grampeado > 0 or z._puxao_chicote_t > 0 or z.na_janela != Vector3.INF:
		return
	if furia and not _rugiu:
		_rugiu = true
		chefe._mandar("furia", j.global_position)
		return
	if chefe._espera > 0:
		return
	chefe._espera = .2
	var pe := j.global_position
	var d := pe - z.global_position
	if absf(d.y) > 1.3 or not _livre(z.centro(), pe + Vector3.UP):
		return
	d.y = 0
	var dist := d.length()
	if dist > SALTO_DE:
		_jogador_no_caminho(false)
		var fim := _pouso(_previsto(j, AVISO + VOO))
		if not fim.is_finite():
			fim = _pouso(pe)
		_jogador_no_caminho(true)
		if fim.is_finite():
			chefe._mandar("salto", fim)
			return
	if dist >= ARREMESSO_DE and dist <= ARREMESSO_ATE and (_proximo_arremesso or dist > SALTO_DE):
		_proximo_arremesso = false
		chefe._mandar("mira", pe)
	elif dist <= SALTO_DE:
		_proximo_arremesso = true
		chefe._mandar("guarda", pe)
	else:
		chefe._espera = 1.0  # longe e sem lugar para cair: a conta do salto é cara, não repete já


## No salto ele passa por dentro do jogador do dono (senão encostar no meio do voo cancelava o golpe).
func _jogador_no_caminho(sim: bool) -> void:
	if sim:
		z.remove_collision_exception_with(h.jogador)
	else:
		z.add_collision_exception_with(h.jogador)


## O ponto por onde o escudo passa: a ida com folga além da pessoa.
func _ponto_ida(j: Node3D) -> Vector3:
	var falta := TRAVA + placa.global_position.distance_to(j.global_position) / VELOCIDADE
	var p := _previsto(j, falta)
	var d := (p - z.global_position) * Vector3(1, 0, 1)
	if d.length() < 1.0:
		d = -z.global_basis.z
	var fim := z.global_position + d.limit_length(ARREMESSO_ATE + 2.0) + d.normalized() * 2.0
	fim.y = j.global_position.y + ALTURA_VOO
	return fim


## A volta passa por onde a pessoa vai estar, se a curva couber sem bater em nada.
func _ponto_volta(j: Node3D) -> Vector3:
	var a := placa.global_position
	var b := z.global_position
	var p := _previsto(j, PARADO_NO_AR + a.distance_to(b) * .5 / VELOCIDADE)
	var meio := Geometry3D.get_closest_point_to_segment(Vector3(p.x, a.y, p.z), a, Vector3(b.x, a.y, b.z))
	var reto := a.lerp(Vector3(b.x, a.y, b.z), .5)
	for forca: float in [1.0, .5]:
		var via := reto + (Vector3(p.x, a.y, p.z) - meio).limit_length(CURVA_MAX) * forca
		var c := _curva(a, via)
		var livre := true
		for i in range(1, c.size()):
			livre = livre and _livre(c[i - 1], c[i])
		if livre:
			return via
	return reto


# ------------------------------------------------------------------ em todos os PCs
func iniciar(acao: String, ponto: Vector3) -> void:
	match acao:
		"bumerangue":  # a faixa travou
			_alvo = ponto
			_apontar(ponto)
			chefe.golpe = acao
			chefe.t_golpe = 0.0
			_desenhar_faixa(PackedVector3Array([z.global_position, ponto]), true)
			return
		"volta":
			if voo != "ida" and voo != "ar":
				return
			chefe.golpe = acao
			chefe.t_golpe = 0.0
			voo = "ar"
			_t_voo = 0.0
			_caminho = _curva(placa.global_position, ponto)
			_desenhar_faixa(_caminho, true)
			return
	if chefe.golpe == "salto" and chefe.dono:
		_jogador_no_caminho(true)
	chefe.golpe = acao
	chefe.t_golpe = 0.0
	chefe._espera = ESPERA_FURIA if furia else ESPERA
	placa.collision_layer = 0
	voo = ""
	_pegou = -1.0
	_acertou = false
	_acertou_onda = false
	_pousou = false
	_folga = -INF
	_erguido = 0.0
	_apagar_marcas()
	if acao == "":
		return
	z._ataque = -1.0
	z.velocity = Vector3.ZERO
	_origem = z.global_position
	_alvo = ponto
	_apontar(ponto)
	match acao:
		"salto":
			_sirene.play()
			if chefe.dono:
				_jogador_no_caminho(false)
		"guarda":
			_som_metal("rebote_metal", .8)
		"furia":
			_sirene.pitch_scale = 1.3
			_sirene.play()
			h._anunciar("Sargento Rebote em fúria!")
		_:
			chefe._som("pulso_aviso")


func _apontar(ponto: Vector3) -> void:
	var d := ponto - z.global_position
	if Vector2(d.x, d.z).length() > .1:
		_giro = atan2(-d.x, -d.z)


func _apagar_marcas() -> void:
	for m: MeshInstance3D in [_faixa, _rastro, _disco]:
		m.hide()
	_pontos_rastro.clear()
	if chefe._anel:
		chefe._anel.hide()


## Só o dono move o corpo (o Zumbi chama no lugar do andar normal enquanto dura o golpe).
func mover(delta: float) -> void:
	z._vel_atual = 0.0
	z.empurrao = Vector3.ZERO
	z._atordoado = maxf(z._atordoado - delta, 0)
	z.grampeado = maxf(z.grampeado - delta, 0)
	if z.grampeado <= 0.0 and z._x_grampos:
		z._x_grampos.visible = false
	var t := chefe.t_golpe
	var j := chefe._jogador()
	# tonto ou com o pé grampeado: perde a guarda, a mira ou o salto que ainda não saiu do chão
	if (z._atordoado > 0 and chefe.golpe in ["guarda", "mira"]) \
			or (chefe.golpe == "salto" and t < AVISO and (z._atordoado > 0 or z.grampeado > 0)):
		chefe._mandar("")
		return
	if j and not z.fixo:
		var d := j.global_position - z.global_position
		var ang := atan2(-d.x, -d.z)
		if chefe.golpe == "guarda" and t < GUARDA + DEFESA:
			_giro = rotate_toward(_giro, ang, GIRO_GUARDA * delta * (2.5 if t < GUARDA else 1.0))
		elif chefe.golpe == "mira":
			_giro = rotate_toward(_giro, ang, 6.0 * delta)
	z.rotation.y = lerp_angle(z.rotation.y, _giro, 1.0 - exp(-14.0 * delta))
	if chefe.golpe != "salto":
		var passo := Vector3.ZERO
		if chefe.golpe == "guarda" and t > GUARDA and t < GUARDA + DEFESA and j and not z.fixo and z.grampeado <= 0 \
				and Vector2(j.global_position.x - z.global_position.x, j.global_position.z - z.global_position.z).length() > 1.7:
			passo = -z.global_basis.z * PASSO_GUARDA * z.ritmo
		z.velocity = Vector3(passo.x, z.velocity.y - Zumbi.GRAVIDADE * delta if not z.is_on_floor() else 0.0, passo.z)
		z.move_and_slide()
		z._vel_atual = Vector2(z.velocity.x, z.velocity.z).length()
		return
	z.velocity = Vector3.ZERO
	var k := clampf((t - AVISO) / VOO, 0.0, 1.0)
	if k <= 0.0 or (k >= 1.0 and z.global_position.distance_to(_alvo) < .02):
		return
	var proximo := _origem.lerp(_alvo, k) + Vector3.UP * (4.0 * k * (1 - k) * _arco)
	# Uma porta pode fechar depois da marcação. Interrompe o salto em vez de atravessar.
	if not _livre(z.global_position + Vector3.UP, proximo + Vector3.UP):
		chefe._mandar("")
		return
	var toque := z.move_and_collide(proximo - z.global_position)
	if toque and not (k > .85 and toque.get_normal().y > .75):
		chefe._mandar("")


func atualizar(delta: float) -> void:
	if not furia and z.vida <= z.vida_max * FURIA:
		furia = true
		z._mat.set_shader_parameter("furia_rebote", true)
	z.ritmo = 1.3 if furia else 1.0
	_intervalo = maxf(_intervalo - delta, 0)
	_iluminar(delta)
	if _resta > 0:
		_voar_tiro(delta)
	if chefe.golpe == "" and chefe.dono:
		_escolher(delta)
	chefe.t_golpe += delta
	var t := chefe.t_golpe
	var luz := 0.0
	match chefe.golpe:
		"guarda":
			_erguido = smoothstep(.0, GUARDA, t) * (1.0 - smoothstep(GUARDA + DEFESA, GUARDA + DEFESA + .25, t))
			if t - delta < .32 and t >= .32:
				_som_metal("rebote_metal", .95)
			if t >= GUARDA + DEFESA + .25:
				iniciar("", Vector3.ZERO)
			elif t >= GUARDA + DEFESA:
				placa.collision_layer = 0
			elif t >= GUARDA:
				placa.collision_layer = Zumbi.CAMADA_ACERTO
				luz = .85 + .15 * sin(t * 18.0)
			else:
				luz = .35 * float(fmod(t, .32) < .12)
		"mira":
			var j := chefe._jogador()
			if chefe.dono and t >= PREPARO:
				if j:
					chefe._mandar("bumerangue", _ponto_ida(j))
				else:
					chefe._mandar("")
			elif t >= PREPARO + 1.5:
				iniciar("", Vector3.ZERO)
			elif j:
				var frente := -z.global_basis.z * clampf(z.global_position.distance_to(j.global_position) + 1.0, 3.0, ARREMESSO_ATE)
				_desenhar_faixa(PackedVector3Array([z.global_position, z.global_position + frente]), false)
		"bumerangue", "volta":
			_voar_escudo(delta)
		"salto":
			_saltar(delta)
		"furia":
			if t >= RUGIDO:
				iniciar("", Vector3.ZERO)
				chefe._espera = .6
	_mat.set_shader_parameter("guarda", luz)
	if voo == "":
		var mao := MAO.lerp(FRENTE, _erguido)
		if chefe.golpe == "guarda" and t < GUARDA:  # duas batidas
			mao.z += .16 * absf(sin(PI * t / .32))
		if chefe.golpe == "mira":
			mao += Vector3(-.36, .23, .55) * smoothstep(0, PREPARO, t)
		elif chefe.golpe == "bumerangue":
			mao += Vector3(-.36, .23, .55)
		elif chefe.golpe == "salto":
			mao.y += .65 * sin(PI * clampf((t - AVISO) / VOO, 0, 1))
		elif chefe.golpe == "furia":
			mao += Vector3(-.12, .4, .3) * _pulso_rugido(t)
		placa.global_transform = z._visual.global_transform * Transform3D(Basis(Vector3.UP, .23 * (1.0 - _erguido)), mao)


## A mesma luz do lugar que pinta o corpo (senão o escudo brilhava no escuro).
func _iluminar(delta: float) -> void:
	_batida += delta
	_mat.set_shader_parameter("batida", _batida)
	_t_luz -= delta
	if _t_luz <= 0.0:
		_t_luz = .3
		for k: String in ["luz_amb", "luz_cor", "luz_dir"]:
			var v: Variant = z._mat.get_shader_parameter(k)
			if v != null:
				_mat.set_shader_parameter(k, v)


# ------------------------------------------------------------------ bumerangue
## Curva da ponta até a mão passando por "via", na altura do peito até quase chegar.
func _curva(a: Vector3, via: Vector3) -> PackedVector3Array:
	var b := z.global_transform * MAO
	var c := via * 2.0 - (a + b) * .5
	var l := PackedVector3Array()
	for i in 15:
		var t := i / 14.0
		var p := a.lerp(c, t).lerp(c.lerp(b, t), t)
		p.y = lerpf(a.y, b.y, smoothstep(.75, 1.0, t))
		l.append(p)
	return l


func _medir() -> void:
	_comprimento = 0.0
	for i in range(1, _caminho.size()):
		_comprimento += _caminho[i - 1].distance_to(_caminho[i])
	_t_voo = 0.0
	_acertou = false


## Ponto do caminho a "s" metros do começo.
func _no_caminho(s: float) -> Vector3:
	for i in range(1, _caminho.size()):
		var d := _caminho[i - 1].distance_to(_caminho[i])
		if s <= d and d > 0.0:
			return _caminho[i - 1].lerp(_caminho[i], s / d)
		s -= d
	return _caminho[-1]


func _voar_escudo(delta: float) -> void:
	var t := chefe.t_golpe
	if voo == "":
		if chefe.golpe == "volta":  # já pegou: guarda o escudo com calma, sem defesa
			if t - _pegou >= RECUPERA:
				iniciar("", Vector3.ZERO)
			return
		if t < TRAVA:
			return
		voo = "ida"
		_caminho = PackedVector3Array([placa.global_position, _alvo])
		_medir()
		_som_metal("rebote_voo")
	placa.global_basis = Basis(Vector3.UP, chefe._t * 20.0) * Basis(Vector3.RIGHT, PI * .5)
	_t_voo += delta
	if voo == "ar":
		_riscar()
		if chefe.golpe == "volta" and _t_voo >= PARADO_NO_AR:
			voo = "volta"
			_medir()
			_som_metal("rebote_voo", 1.15)
		elif chefe.golpe == "bumerangue" and _t_voo > 1.5:  # o aviso do dono não chegou
			iniciar("volta", placa.global_position.lerp(z.global_position + Vector3.UP * ALTURA_VOO, .5))
		return
	var de := placa.global_position
	var andou := _t_voo * VELOCIDADE
	var ate := _no_caminho(andou)
	var bateu := not _livre(de, ate)
	if bateu:
		ate = de
	placa.global_position = ate
	_riscar()
	_ferir_no_caminho(de, ate)
	if andou < _comprimento and not bateu:
		return
	if voo == "ida":
		_faixa.hide()
		voo = "ar"
		_t_voo = 0.0
		if bateu:
			_bater(ate)
		if chefe.dono:
			var j := chefe._jogador()
			chefe._mandar("volta", _ponto_volta(j) if j else ate.lerp(z.global_position + Vector3.UP * ALTURA_VOO, .5))
	else:
		voo = ""
		_pegou = t
		_apagar_marcas()
		_som_metal("rebote_metal", 1.1)


func _ferir_no_caminho(de: Vector3, ate: Vector3) -> void:
	if _acertou:
		return
	var pe := h.jogador.global_position
	var perto := Geometry3D.get_closest_point_to_segment(Vector3(pe.x, ate.y, pe.z), de, ate) if not de.is_equal_approx(ate) else de
	var d := perto - pe
	var alto := Jogador.ALT_AGACHADO if h.jogador.agachado else Jogador.ALT_EM_PE + .1
	if Vector2(d.x, d.z).length() < LARGO and d.y > -.1 and d.y < alto and _livre(perto, pe + Vector3.UP * .9):
		_acertou = true
		h.levar(DANO_ESCUDO, z)


## Faixa no chão por onde o escudo vai passar: clara enquanto mira, cheia quando trava.
func _desenhar_faixa(l: PackedVector3Array, travada: bool) -> void:
	var im := _faixa.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var y0 := z.global_position.y
	var y1 := y0 if not travada else _alvo.y - ALTURA_VOO
	if l.size() > 2:  # a volta vem da ponta para ele
		var troca := y0
		y0 = y1
		y1 = troca
	var cor := Color(AMBAR, .55 if travada else .22)
	for i in l.size():
		var dir := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
		var lado := dir.normalized().cross(Vector3.UP) * LARGO * .7
		var p := l[i]
		p.y = lerpf(y0, y1, i / float(l.size() - 1)) + .07
		for s: float in [-1.0, 1.0]:
			im.surface_set_color(cor)
			im.surface_add_vertex(p + lado * s)
	im.surface_end()
	_faixa.show()


func _riscar() -> void:
	_pontos_rastro.append(placa.global_position)
	if _pontos_rastro.size() > 9:
		_pontos_rastro.remove_at(0)
	var n := _pontos_rastro.size()
	if n < 3:
		return
	var im := _rastro.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n:
		var f := i / float(n - 1)
		var dir := (_pontos_rastro[mini(i + 1, n - 1)] - _pontos_rastro[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
		var lado := dir.normalized().cross(Vector3.UP) * .42 * f
		for s: float in [-1.0, 1.0]:
			im.surface_set_color(Color(AMBAR, .6 * f))
			im.surface_add_vertex(_pontos_rastro[i] + lado * s)
	im.surface_end()
	_rastro.show()


# ------------------------------------------------------------------ salto
func _saltar(delta: float) -> void:
	var t := chefe.t_golpe
	if t < AVISO + VOO:
		chefe._mostrar_anel(_alvo, RAIO, PERIGO)
		# enche de dentro para fora: cheio = impacto
		var cheio := RAIO * clampf(t / (AVISO + VOO), .05, 1.0)
		_disco.global_transform = Transform3D(Basis.from_scale(Vector3(cheio, 1, cheio)), _alvo + Vector3.UP * .05)
		_disco.show()
		return
	var j := h.jogador
	var d := j.global_position - _alvo
	var dist := Vector2(d.x, d.z).length()
	if not _pousou:
		_pousou = true
		_disco.hide()
		_poeira.global_position = _alvo + Vector3.UP * .1
		_poeira.restart()
		chefe._som("pisada")
		_som_metal("rebote_metal", .6)
		var perto := 1.0 - clampf(dist / 12.0, 0.0, 1.0)
		var atirador: Atirador = h.partida.main.atirador
		atirador._trauma = minf(atirador._trauma + .5 * perto, 1.0)
		if absf(d.y) < 1.3 and dist <= RAIO and _livre(_alvo + Vector3.UP, j.global_position + Vector3.UP):
			_acertou_onda = true  # quem levou o pouso não leva a onda
			h.levar(DANO_SALTO, z)
	var k := (t - AVISO - VOO) / ONDA_TEMPO
	if k <= 1.0:
		var r := lerpf(RAIO, ONDA_ATE, k)
		chefe._mostrar_anel(_alvo, r, AMBAR)
		var folga := r - dist
		if not _acertou_onda and is_finite(_folga) and _folga < 0.0 and folga >= 0.0 and d.y > -1.3 and d.y < LutaNoFantasma.ALTURA_PULO \
				and _livre(_alvo + Vector3.UP, j.global_position + Vector3.UP):
			_acertou_onda = true
			h.levar(DANO_ONDA, z)
		_folga = folga
	elif chefe._anel:
		chefe._anel.hide()
	if t >= AVISO + VOO + LEVANTA:
		iniciar("", Vector3.ZERO)


# ------------------------------------------------------------------ tiro devolvido
## A onda clara que corre na placa a partir de onde bateu, e o som de metal.
func _bater(ponto: Vector3) -> void:
	if _batida > .08:
		_som_metal("rebote_metal", randf_range(1.15, 1.35))
		_batida = 0.0
		_mat.set_shader_parameter("onde", placa.to_local(ponto))


## Volta para onde a pessoa vai estar: parar ou andar reto não salva, mudar de direção sim. O PC que
## atirou confere só o próprio jogador, sem atravessar a cobertura.
func refletir(ponto: Vector3, origem: Vector3, dano: float) -> void:
	if placa.collision_layer == 0 or z.morto or dano <= 0:
		return
	_bater(ponto)
	if _intervalo > 0.0 or _resta > 0.0:
		if _resta > 0:
			_dano = minf(DANO_REFLEXO, _dano + dano)
		return
	_intervalo = REFLEXO_CADA
	_reflexo = ponto
	var destino := origem + h.jogador.velocity * Vector3(1, 0, 1) * (ponto.distance_to(origem) / VEL_REFLEXO)
	_vel_tiro = ponto.direction_to(destino) * VEL_REFLEXO
	_resta = (ponto.distance_to(destino) + .35) / VEL_REFLEXO
	_dano = minf(DANO_REFLEXO, dano)
	_tiro.look_at_from_position(ponto, ponto + _vel_tiro, Vector3.UP if absf(_vel_tiro.normalized().y) < .98 else Vector3.RIGHT)
	_tiro.scale = Vector3(1, 1, 7)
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


# ------------------------------------------------------------------ corpo
func _pulso_rugido(t: float) -> float:
	return smoothstep(0.0, .25, t) * (1.0 - smoothstep(RUGIDO - .25, RUGIDO, t))


func pose() -> void:
	var t := chefe.t_golpe
	var levantar := .0
	var abrir := .0
	var direito := Vector3(-.86 + .8 * _erguido, -.24 + .8 * _erguido, 0)
	match chefe.golpe:
		"guarda":  # firma as botas e encolhe atrás da placa
			z._pose(Zumbi.Osso.TRONCO, Vector3.DOWN * .05 * _erguido, Vector3(-.2 * _erguido, 0, 0))
			z._pose(Zumbi.Osso.CABECA, Vector3.DOWN * .04 * _erguido, Vector3(.12 * _erguido, 0, 0))
		"mira", "bumerangue", "volta":
			var puxa := smoothstep(.0, PREPARO, t) if chefe.golpe == "mira" else 1.0
			var solta := 0.0  # 1 = braço jogado para a frente
			if chefe.golpe == "bumerangue":
				solta = smoothstep(TRAVA - .06, TRAVA + .1, t)
				puxa = 1.0 - solta
				solta *= 1.0 - .6 * smoothstep(TRAVA + .25, TRAVA + .7, t)
			elif chefe.golpe == "volta":
				puxa = 0.0
				# estende a mão para pegar e recolhe
				solta = .4 + .6 * float(voo == "volta") if voo != "" else 1.0 - smoothstep(0.0, RECUPERA, t - _pegou)
			abrir = puxa
			levantar = .42 * puxa + .35 * solta
			z._pose(Zumbi.Osso.TRONCO, Vector3.ZERO, Vector3(.1 * puxa - .22 * solta, .55 * puxa - .4 * solta, 0))
			direito.x += .7 * puxa
		"salto":
			var salto := sin(PI * clampf((t - AVISO) / VOO, 0, 1))
			var agacha := smoothstep(0.0, .4, t) * (1.0 - smoothstep(AVISO - .1, AVISO + .05, t))
			var bate := (1.0 - smoothstep(0.0, LEVANTA, t - AVISO - VOO)) if _pousou else 0.0
			levantar = .85 * salto - .3 * bate
			direito.x += 1.5 * salto
			z._pose(Zumbi.Osso.RAIZ, Vector3.DOWN * (.16 * agacha + .2 * bate), Vector3(-.22 * agacha - .3 * bate, 0, 0))
			z._pose(Zumbi.Osso.PERNA_E, Vector3.ZERO, Vector3(1.1 * salto + .5 * bate, 0, .1 + .2 * bate))
			z._pose(Zumbi.Osso.PERNA_D, Vector3.ZERO, Vector3(.7 * salto - .3 * bate, 0, -.1 - .2 * bate))
		"furia":
			var k := _pulso_rugido(t)
			var treme := sin(t * 55.0) * .05 * k
			levantar = 1.0 * k
			direito.x += 1.9 * k
			direito.y -= .5 * k
			z._pose(Zumbi.Osso.TRONCO, Vector3.ZERO, Vector3(.25 * k, treme, 0))
			z._pose(Zumbi.Osso.CABECA, Vector3.ZERO, Vector3(.35 * k, treme * 2.0, 0))
	if z._ataque < 0:
		z._pose(Zumbi.Osso.BRACO_E, Vector3.ZERO, Vector3(levantar - .15, .39 + .85 * abrir - .94 * _erguido, 0))
		z._pose(Zumbi.Osso.BRACO_D, Vector3.ZERO, direito)


## Morreu: o escudo cai deitado no chão e afunda junto com ele.
func encerrar() -> void:
	placa.collision_layer = 0
	_sirene.stop()
	_resta = 0.0
	_tiro.hide()
	_apagar_marcas()
	_mat.set_shader_parameter("guarda", 0.0)
	if chefe.golpe == "salto" and chefe.dono:
		_jogador_no_caminho(true)
	var p := placa.global_position
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * .2, p + Vector3.DOWN * 6.0, 1, [h.jogador.get_rid()])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var chao: Vector3 = r.get("position", Vector3(p.x, z.global_position.y, p.z)) + Vector3.UP * .08
	var giro := placa.global_basis.orthonormalized().get_euler().y
	var deitado := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, -PI * .5)
	var tw := create_tween()
	tw.tween_property(placa, "global_position", chao, .4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(placa, "quaternion", deitado.get_rotation_quaternion(), .3)
	tw.tween_callback(_som_metal.bind("rebote_metal", .7))
	tw.tween_interval(Zumbi.TEMPO_AFUNDAR)
	tw.tween_property(placa, "global_position", chao + Vector3.DOWN * .4, .8)
