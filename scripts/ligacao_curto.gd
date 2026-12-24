class_name LigacaoCurto
extends Node3D
## Enquanto o Curto vive, o aliado ligado a ele não leva dano nenhum e o cabo não se corta: para
## acabar com o escudo é preciso matar o Curto. O dono da partida decide quem está protegido; cada
## PC anima o cabo entre as duas criaturas nas posições que vê.
##
## Ele nunca anda reto: sozinho vem em zigue-zague, ligado corre em volta de quem protege.
##
## Bote: perto do jogador ele se abaixa (aviso), pula onde a pessoa VAI estar e, ao cair, fica
## um instante parado (a melhor hora de acertar). Desvio: mudar de direção depois do aviso, ou uma
## parede no meio. Rede: o dono decide e move; cada PC confere só o próprio jogador.
##
## Às vezes, quando um golpe acerta, ele fica agarrado na cara da pessoa: CurtoNaCara.

const ALCANCE := 5.5
const CAUDA := 7
const BOTE_DE := 1.5
const BOTE_ATE := 4.0
const BOTE_AVISO := 0.45
const BOTE_VOO := 0.6
const BOTE_POUSO := 0.7
const BOTE_RAIO := 0.75
const BOTE_ALTURA := 0.6  # diferença de altura até onde ele tenta
const BOTE_VEL_MAX := 9.0
const MIRA_VEL_MAX := 6.5  # correndo reto também não salva
const ESPERA_BOTE := 3.5
const T_TOMBO := 1.2
const T_ALIADO_TONTO := 0.95
## Corrida em volta do aliado: a que distância, e quanto abre para os lados (0 = bem atrás dele).
const VOLTA_RAIO := Vector2(1.5, 2.6)
const VOLTA_ABRE := Vector2(0.4, 2.0)
## Zigue-zague: quanto vira para o lado (rad) e quanto dura cada perna (s).
const ZIGUE_ABRE := Vector2(0.5, 1.05)
const ZIGUE_TEMPO := Vector2(0.3, 0.7)
const T_ESTOURO := 0.4
enum Bote { NADA, AVISO, VOO, POUSO }
const CIANO := Color("#3ef6ff")
const Osso := ModeloZumbi.Osso

var z: Zumbi
var aliado: Zumbi
var ligada := false
var cara: CurtoNaCara
var _fio: MeshInstance3D
var _pulso: MeshInstance3D
var _bolha: MeshInstance3D
var _som := AudioStreamPlayer3D.new()
var _rever := 0.0
var _impacto := 0.0
var _recuo := 0.0
var _fim := Vector3.ZERO
var _estouro := 0.0
var _t_morte := 0.0
var _t_perna := 0.0
var _lado := 1.0
var _abre := 0.0
var _lugar := Vector3.INF  # relativo ao aliado
## Bote
var bote := Bote.NADA
var dir_bote := Vector3.FORWARD
var impulso := 0.0  # o Zumbi troca pela velocidade para cima no próximo passo
var _t_bote := 0.0
var _espera_bote := 1.0
var _acertou := false
var _alvo_vel := Vector3.ZERO
var _alvo_antes := Vector3.INF
static var _trama: Shader


func _init(criatura: Zumbi) -> void:
	z = criatura
	name = "LigacaoCurto"
	cara = CurtoNaCara.new(z)
	add_child(cara)
	_fio = _caixa(CIANO)
	_pulso = _caixa(Color.WHITE)
	_bolha = MeshInstance3D.new()
	_bolha.mesh = SphereMesh.new()
	_bolha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _trama == null:
		_trama = Shader.new()
		_trama.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform float golpe = 0.0;
uniform float estouro = 0.0;
void vertex(){
	VERTEX += NORMAL * estouro * 0.28;
}
void fragment(){
	vec2 p = UV * vec2(18.0, 10.3923);
	vec2 passo = vec2(1.0, 1.73205);
	vec2 a = mod(p, passo) - passo * 0.5;
	vec2 b = mod(p + passo * 0.5, passo) - passo * 0.5;
	vec2 q = abs(dot(a,a) < dot(b,b) ? a : b);
	float d = max(q.x, dot(q, vec2(0.5, 0.866025)));
	if (d > 0.5 * (1.0 - estouro)) discard;  // cada hexágono encolhe no lugar
	float rede = smoothstep(0.445, 0.495, d);
	float brilho = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	ALBEDO = mix(vec3(0.02, 0.83, 1.0), vec3(0.9, 1.0, 1.0), golpe);
	ALPHA = 0.06 + 0.38 * rede + 0.28 * brilho + 0.22 * golpe + 0.5 * estouro * (1.0 - estouro);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _trama
	_bolha.material_override = mat
	add_child(_bolha)
	_som.unit_size = 4.0
	_som.max_distance = 19.0
	_som.stream = preload("res://dados/sons/chicote_plugue.wav")
	add_child(_som)
	hide()


func _caixa(cor: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = cor
	m.material_override = mat
	add_child(m)
	return m


func _origem() -> Vector3:
	return z._esq.global_transform * (z._esq.get_bone_global_pose(CAUDA) * Vector3(.287, .247, -.358))


func _livre(outro: Zumbi) -> bool:
	var q := PhysicsRayQueryParameters3D.create(_origem(), outro.centro(), 1 | Interativos.CAMADA_PORTA | Zumbi.mascara_extra)
	if z.horda.jogador:
		q.exclude = [z.horda.jogador.get_rid()]  # o jogador no meio não atrapalha
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _escolher() -> Zumbi:
	var melhor: Zumbi
	var menor := INF
	for outro: Zumbi in z.horda.vivos:
		if not is_instance_valid(outro) or outro.morto or outro._nascendo > 0.0 or outro.is_queued_for_deletion():
			continue
		if outro.conexao or outro.na_equipe() or outro.escudo or outro.has_node("Chefe") or is_instance_valid(outro.protetor) or outro.na_janela != Vector3.INF:
			continue
		var d := z.global_position.distance_to(outro.global_position)
		if d > ALCANCE:
			continue
		if outro.tipo != ModeloZumbi.Tipo.PESADO:
			d += ALCANCE
		if d < menor and _livre(outro):
			menor = d
			melhor = outro
	return melhor


func _physics_process(delta: float) -> void:
	if z.morto:
		_t_morte += delta
		tombar(_t_morte, T_TOMBO, false)
		if visible:
			_desenhar(delta)  # o escudo termina de estourar
		return
	if z.so_visual or not is_instance_valid(z.horda) or z.horda.pausada:
		return
	if z.servico and z.servico.modo != ServicoChicote.Modo.NADA:
		if bote != Bote.NADA:
			_parar_bote()
		if visible:
			_desenhar(delta)  # trabalhando ou brigando ele só dá patada
		return
	if not cara.grudado():
		_passo_bote(delta)
	if not (z is ZumbiRemoto):
		_rever -= delta
		if _rever <= 0.0:
			_rever = 0.20
			if ligada:
				if not is_instance_valid(aliado) or aliado.morto or aliado.is_queued_for_deletion() or aliado.has_node("Chefe"):
					desligar(false)
			elif z._nascendo <= 0.0 and z._atordoado <= 0.0 and z.na_janela == Vector3.INF:
				var parceiro := _escolher()
				if parceiro:
					_ligar(parceiro)
					_avisar(false)
	if visible:
		_desenhar(delta)


func _ligar(outro: Zumbi) -> void:
	aliado = outro
	aliado.protetor = self
	ligada = true
	_lugar = Vector3.INF
	_recuo = 0.0
	_impacto = 0.0
	_estouro = 0.0
	(_bolha.material_override as ShaderMaterial).set_shader_parameter("estouro", 0.0)
	_tocar("chicote_plugue", 1.25)
	show()
	_desenhar(0.0)


## O escudo segurou um golpe: a bolha pisca e o impacto corre pelo cabo, mostrando de onde ela vem.
func absorver() -> void:
	if is_instance_valid(aliado):
		_impacto = 0.22


## tropecar: o Curto morreu, e quem ele protegia fica tonto por um instante.
func desligar(tropecar: bool) -> void:
	if not ligada:
		return
	ligada = false
	if is_instance_valid(aliado):
		aliado.protetor = null
		if tropecar:
			aliado._atordoado = maxf(aliado._atordoado, T_ALIADO_TONTO)
			aliado._ataque = -1.0
			aliado._flinch = 0.65
	aliado = null
	_rever = 1.5
	_recuo = 0.18
	_estouro = T_ESTOURO
	_tocar("chicote_estalo" if tropecar else "chicote_plugue", 0.8 if tropecar else 0.68)
	if not z.is_inside_tree():
		hide()
	_avisar(tropecar)


func _exit_tree() -> void:
	if is_instance_valid(aliado) and aliado.protetor == self:
		aliado.protetor = null


func _avisar(tropecar: bool) -> void:
	var h := z.horda as HordaRede
	if h and h.dono and z.has_meta("id_rede"):
		var id := int(aliado.get_meta("id_rede")) if aliado else 0
		h.partida.golpe_chefe(z.get_meta("id_rede"), "curto", Vector3(id, 0.0, float(tropecar)))


func de_longe(v: Vector3) -> void:
	if v.x == 0.0:
		desligar(v.z > 0.0)
		return
	var outro: Zumbi = (z.horda as HordaRede).zumbis.get(int(v.x))
	if not is_instance_valid(outro) or outro.morto or z.morto:
		return
	if aliado != outro:
		_ligar(outro)


func _desenhar(delta: float) -> void:
	var de := _origem()
	var ate := _fim
	if is_instance_valid(aliado):
		_fim = aliado.centro()
		ate = _fim
		_bolha.show()
		_bolha.global_position = ate + Vector3.UP * .05 * aliado._esc
		_bolha.scale = Vector3(1.40, 1.68, 1.40) * aliado._esc
		_impacto = maxf(_impacto - delta, 0.0)
		(_bolha.material_override as ShaderMaterial).set_shader_parameter("golpe", _impacto / 0.22)
	else:
		_recuo = maxf(_recuo - delta, 0.0)
		_estouro -= delta
		if _estouro <= 0.0:
			_bolha.hide()
			hide()
			return
		(_bolha.material_override as ShaderMaterial).set_shader_parameter("estouro", 1.0 - _estouro / T_ESTOURO)
		ate = de.lerp(_fim, _recuo / 0.18)
	_fio.visible = _recuo > 0.0 or is_instance_valid(aliado)
	var meio := de.lerp(ate, 0.5)
	var d := maxf(de.distance_to(ate), 0.01)
	var dir := de.direction_to(ate)
	var base := Basis.IDENTITY
	if dir.length_squared() > 0.5:
		base = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	_fio.global_transform = Transform3D(base.scaled_local(Vector3(.035, .035, d)), meio)
	_pulso.visible = _impacto > 0.0 and _recuo <= 0.0
	_pulso.global_transform = Transform3D(base.scaled_local(Vector3(.095, .095, .15)), de.lerp(ate, _impacto / .22))


# ------------------------------------------------------------------ corrida
## Para onde correr agora. Ligado: de um lado para o outro em volta do aliado, usando ele de
## cobertura. Sozinho: até o jogador em zigue-zague.
func rumo(alvo: Vector3, delta: float) -> Vector3:
	_t_perna -= delta
	if ligada and is_instance_valid(aliado):
		return _em_volta(alvo, delta)
	var reto := z._rumo(alvo, delta)
	if z._preso > 0.35 or (alvo - z.global_position).length() < 2.0:
		return reto
	if _t_perna <= 0.0:
		_t_perna = randf_range(ZIGUE_TEMPO.x, ZIGUE_TEMPO.y)
		_lado = -_lado if randf() < 0.8 else _lado
		_abre = randf_range(ZIGUE_ABRE.x, ZIGUE_ABRE.y)
		var anda := z.velocidade() * _t_perna
		if not _da_para_ir(z.global_position + reto.rotated(Vector3.UP, _abre * _lado) * anda):
			_lado = -_lado
			if not _da_para_ir(z.global_position + reto.rotated(Vector3.UP, _abre * _lado) * anda):
				_abre = 0.0  # corredor estreito: vai reto
	return reto.rotated(Vector3.UP, _abre * _lado)


func _em_volta(alvo: Vector3, delta: float) -> Vector3:
	var centro := aliado.global_position
	var longe := (centro - z.global_position) * Vector3(1, 0, 1)
	if longe.length() > VOLTA_RAIO.y + 1.4 or z._preso > 0.35:
		_lugar = Vector3.INF
		return z._rumo(centro, delta)  # ficou para trás: volta pelo caminho das portas
	var passo := (centro + _lugar - z.global_position) * Vector3(1, 0, 1) if _lugar.is_finite() else Vector3.ZERO
	if _t_perna <= 0.0 or passo.length() < 0.3:
		_t_perna = randf_range(0.6, 1.1)
		_lugar = Vector3.INF
		var atras := ((centro - alvo) * Vector3(1, 0, 1)).normalized()
		for tentativa in 4:
			_lado = -_lado
			var p := atras.rotated(Vector3.UP, _lado * randf_range(VOLTA_ABRE.x, VOLTA_ABRE.y)) * randf_range(VOLTA_RAIO.x, VOLTA_RAIO.y)
			if _da_para_ir(centro + p):
				_lugar = p
				break
		if not _lugar.is_finite():
			return z._rumo(centro, delta) if longe.length() > 0.6 else Vector3.ZERO
		passo = (centro + _lugar - z.global_position) * Vector3(1, 0, 1)
	return passo.normalized()


## Caminho livre em linha reta e chão de verdade no fim (dentro da malha de navegação).
func _da_para_ir(p: Vector3) -> bool:
	var d := (p - z.global_position) * Vector3(1, 0, 1)
	if _caminho(d) < d.length() - 0.05:
		return false
	if not z.horda.nav_pronta:
		return true
	var perto := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, z.global_position + d)
	return Vector2(perto.x - z.global_position.x - d.x, perto.z - z.global_position.z - d.z).length() < 0.25 and absf(perto.y - z.global_position.y) < 0.6


# ------------------------------------------------------------------ bote
func no_bote() -> bool:
	return bote != Bote.NADA


func _tocar(nome: String, tom: float) -> void:
	_som.stream = load("res://dados/sons/%s.wav" % nome)
	_som.pitch_scale = tom
	_som.play()


func _parar_bote() -> void:
	if bote == Bote.VOO or bote == Bote.POUSO:
		z.vel_forcada = Vector3.INF
	bote = Bote.NADA
	impulso = 0.0


## Todos os PCs: começa o aviso. O dono manda para onde ele está virado.
func armar_bote(dir: Vector3) -> void:
	bote = Bote.AVISO
	_t_bote = 0.0
	_acertou = false
	dir_bote = dir
	_tocar("latencia_piu", 1.5)


func _passo_bote(delta: float) -> void:
	var meu := not (z is ZumbiRemoto)
	if meu:
		_seguir_alvo(delta)
	if bote == Bote.NADA:
		_espera_bote = maxf(_espera_bote - delta, 0.0)
		if meu and _pode_bote():
			armar_bote(_ate_alvo().normalized())
			var h := z.horda as HordaRede
			if h and h.dono and z.has_meta("id_rede"):
				h.partida.golpe_chefe(z.get_meta("id_rede"), "bote", dir_bote)
		return
	if meu and bote == Bote.AVISO and (z._atordoado > 0.0 or z.grampeado > 0.0 or z.na_janela != Vector3.INF):
		_parar_bote()
		_espera_bote = 1.0
		return
	_t_bote += delta
	match bote:
		Bote.AVISO:
			if meu and _t_bote < BOTE_AVISO - 0.12:
				dir_bote = _ate_alvo().normalized()
			if _t_bote >= BOTE_AVISO:
				if meu:
					_saltar()
				bote = Bote.VOO
				_t_bote = 0.0
				_tocar("mouse_arremesso", 0.8)
		Bote.VOO:
			_conferir_bote()
			if cara.grudado():
				return
			var caiu := _t_bote > 0.15 and z.is_on_floor() if meu else _t_bote > BOTE_VOO
			if caiu or _t_bote > 1.2:
				bote = Bote.POUSO
				_t_bote = 0.0
				if meu:
					z.vel_forcada = dir_bote * -1.6 if _acertou else Vector3.ZERO
		Bote.POUSO:
			if meu and _t_bote > 0.2:
				z.vel_forcada = Vector3.ZERO
			if _t_bote >= BOTE_POUSO:
				_parar_bote()
				_espera_bote = ESPERA_BOTE


func _seguir_alvo(delta: float) -> void:
	if not is_instance_valid(z.alvo):
		_alvo_antes = Vector3.INF
		return
	var p := z.alvo.global_position * Vector3(1, 0, 1)
	if _alvo_antes.is_finite() and p.distance_to(_alvo_antes) < 1.5:
		_alvo_vel = _alvo_vel.lerp((p - _alvo_antes) / delta, 1.0 - exp(-10.0 * delta))
	else:
		_alvo_vel = Vector3.ZERO
	_alvo_antes = p


func _ate_alvo() -> Vector3:
	return (z.alvo.global_position - z.global_position) * Vector3(1, 0, 1) if is_instance_valid(z.alvo) else dir_bote


func _pode_bote() -> bool:
	if not is_instance_valid(z.alvo) or z.fixo or z._nascendo > 0.0 or z._atordoado > 0.0 or z.grampeado > 0.0:
		return false
	if z.na_janela != Vector3.INF or z._escalando >= 0.0 or z._ataque >= 0.0 or not z.is_on_floor():
		return false
	if _espera_bote > 0.0:
		return false
	var d := _ate_alvo().length()
	if d < BOTE_DE or d > BOTE_ATE:
		return false
	return absf(z.alvo.global_position.y - z.global_position.y) < BOTE_ALTURA and _caminho(_ate_alvo()) >= d - 0.05


## Quanto dá para andar em linha reta nesta direção antes de bater em parede ou porta.
func _caminho(d: Vector3) -> float:
	var de := z.global_position + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(de, de + d, 1 | Interativos.CAMADA_PORTA | Zumbi.mascara_extra)
	if z.alvo is CollisionObject3D:
		q.exclude = [(z.alvo as CollisionObject3D).get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return d.length() if r.is_empty() else maxf(de.distance_to(r["position"]) - 0.35, 0.0)


## Cai onde a pessoa vai estar se continuar andando igual.
func _saltar() -> void:
	var d := _ate_alvo() + _alvo_vel.limit_length(MIRA_VEL_MAX) * BOTE_VOO
	d = d.limit_length(BOTE_VEL_MAX * BOTE_VOO)
	if d.length() > 0.1:
		dir_bote = d.normalized()
	z.vel_forcada = dir_bote * _caminho(d) / BOTE_VOO
	impulso = Zumbi.GRAVIDADE * BOTE_VOO * 0.5


## Cada PC confere só o próprio jogador, na posição que está vendo.
func _conferir_bote() -> void:
	var h := z.horda as Horda
	if _acertou or h == null or not is_instance_valid(h.jogador):
		return
	var d := h.jogador.global_position - z.global_position
	if Vector2(d.x, d.z).length() > BOTE_RAIO or d.y > 0.9 or d.y < -1.6:
		return
	_acertou = true
	var dano := float(Zumbi.DADOS[z.tipo]["dano"])
	if h is HordaRede:
		(h as HordaRede).levar(dano, z)  # direto em mim: ferir_jogador() mandaria para o alvo dele
	else:
		h.ferir_jogador(dano, z)


func animar(anda: float, s: float) -> void:
	if cara.animar():
		return
	if no_bote():
		_animar_bote()
		return
	var golpe := sin(PI * clampf(z._ataque / .76, 0.0, 1.0))
	var salto := .07 * absf(s) * anda
	z._pose(Osso.RAIZ, Vector3(.045 * s * anda, salto, -.22 * golpe), Vector3(.4 * z._flinch, 0, .045 * s * anda))
	z._pose(Osso.TRONCO, Vector3.ZERO, Vector3(-.18 * golpe, 0, 0))
	z._pose(Osso.CABECA, Vector3.ZERO, Vector3(.035 * sin(z._t * 3.5), 0, 0))
	for o in [Osso.BRACO_E, Osso.BRACO_D, Osso.PERNA_E, Osso.PERNA_D]:
		var lado := 1.0 if o == Osso.BRACO_E or o == Osso.PERNA_D else -1.0
		var passo := s * lado * anda
		z._pose(o, Vector3(0, maxf(0.0, cos(z._fase) * lado) * .09 * anda, -.06 * passo), Vector3(.27 * passo, 0, 0))
	if z._esq.get_bone_count() > CAUDA:
		z._pose(CAUDA, Vector3.ZERO, Vector3(.07 * sin(z._t * 4.0) - .44 * golpe - .6 * _recuo, .09 * s, 0))


func _pernas(giro: float, abre: float, estica: float) -> void:
	for o in [Osso.BRACO_E, Osso.BRACO_D, Osso.PERNA_E, Osso.PERNA_D]:
		var lado := -1.0 if o == Osso.BRACO_E or o == Osso.PERNA_E else 1.0
		var frente := 1.0 if o == Osso.BRACO_E or o == Osso.BRACO_D else -1.0
		z._pose(o, Vector3(0, estica, 0), Vector3(giro * frente, 0, abre * lado))


## Aviso: abaixa e treme com a cauda armada. Voo: patas da frente abertas. Pouso: esparrama e volta.
func _animar_bote() -> void:
	match bote:
		Bote.AVISO:
			var k := smoothstep(0.0, 0.6, _t_bote / BOTE_AVISO)
			var treme := 0.02 * sin(z._t * 55.0) * k
			z._pose(Osso.RAIZ, Vector3(treme, -.15 * k, .12 * k), Vector3(-.22 * k, 0, 0))
			z._pose(Osso.TRONCO, Vector3.ZERO, Vector3.ZERO)
			z._pose(Osso.CABECA, Vector3.ZERO, Vector3(.25 * k, 0, 0))
			_pernas(0.0, .55 * k, .14 * k)
			z._pose(CAUDA, Vector3.ZERO, Vector3(.75 * k, 6.0 * treme, 0))
		Bote.VOO:
			var k := clampf(_t_bote / BOTE_VOO, 0.0, 1.0)
			z._pose(Osso.RAIZ, Vector3.ZERO, Vector3(lerpf(.55, -.45, k), 0, 0))
			z._pose(Osso.TRONCO, Vector3.ZERO, Vector3.ZERO)
			z._pose(Osso.CABECA, Vector3.ZERO, Vector3(.2, 0, 0))
			_pernas(.9, .25, 0.0)
			z._pose(CAUDA, Vector3.ZERO, Vector3(lerpf(-.5, .5, k), 0, 0))
		Bote.POUSO:
			var k := 1.0 - smoothstep(0.25, 1.0, _t_bote / BOTE_POUSO)
			z._pose(Osso.RAIZ, Vector3(0, -.13 * k, 0), Vector3(-.08 * k, 0, 0))
			z._pose(Osso.TRONCO, Vector3.ZERO, Vector3.ZERO)
			z._pose(Osso.CABECA, Vector3.ZERO, Vector3(.1 * sin(z._t * 20.0) * k, 0, 0))
			_pernas(.25 * k, .5 * k, .12 * k)
			z._pose(CAUDA, Vector3.ZERO, Vector3(-.3 * k, .3 * sin(z._t * 14.0) * k, 0))


## Vira de costas com um pulinho e esperneia cada vez menos até parar (morreu) ou se levantar de novo
## (foi arrancado da cara de alguém).
func tombar(t: float, dura: float, levanta: bool) -> void:
	var k := t / dura
	var virado := smoothstep(0.0, 0.22, k)
	if levanta:
		virado *= 1.0 - smoothstep(0.82, 1.0, k)
	var pulo := .22 * sin(PI * clampf(k / .22, 0.0, 1.0))
	var chute := sin(z._t * 26.0) * virado * clampf(1.4 - k, 0.0, 1.0)
	z._pose(Osso.RAIZ, Vector3(0, pulo + .10 * virado, 0), Vector3(0, 0, 2.7 * virado + .10 * chute))
	z._pose(Osso.TRONCO, Vector3.ZERO, Vector3.ZERO)
	z._pose(Osso.CABECA, Vector3.ZERO, Vector3(.3 * virado, .15 * chute, 0))
	for o in [Osso.BRACO_E, Osso.BRACO_D, Osso.PERNA_E, Osso.PERNA_D]:
		var lado := 1.0 if o == Osso.BRACO_E or o == Osso.PERNA_D else -1.0
		z._pose(o, Vector3.ZERO, Vector3(.6 * lado * chute, 0, .25 * lado * chute))
	z._pose(CAUDA, Vector3.ZERO, Vector3(1.1 * virado, .3 * chute, 0))
