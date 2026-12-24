class_name ZumbiRemoto
extends Zumbi
## Criatura vista no PC de um convidado. Quem pensa e anda é a criatura do PC do dono; esta segue a
## posição que chega pela rede. O tiro é resolvido aqui na hora (sem esperar a rede): as armas mexem
## nela como em qualquer Zumbi, e a cada quadro o que mudou (vida, membros, empurrão, grampo...)
## vai para o dono. Assim toda arma funciona no multiplayer sem código próprio, inclusive as novas.

const SUAVE := 12.0
const PULA := 3.5
const NOMES := ["cabeca", "braco_e", "braco_d", "perna_e", "perna_d"]

var id := 0
var partida: Partida
var _alvo_pos := Vector3.ZERO
var _alvo_giro := 0.0
var _vel := Vector3.ZERO
var _vida_antes := 0.0
var _soltos_antes := 0
var _grampo_antes := 0.0
var _tonto_antes := 0.0
var _avisou_morte := false
var _t_puxao := 0.0


func comecar(p_id: int, p: Partida) -> void:
	id = p_id
	partida = p
	_vida_antes = vida
	_alvo_pos = global_position
	_alvo_giro = rotation.y


## Esta criatura é um chefe: a vida certa vem junto (a do nascimento era a de uma comum).
func virar_chefe(nome: String, p_vida: float) -> void:
	vida = p_vida
	vida_max = p_vida
	_vida_antes = p_vida
	ChefeSolto.soltar(self, nome, horda)


## O dono curou esta criatura (o estado comum só baixa a vida, nunca sobe).
func curou(nova: float) -> void:
	_mandar_golpes()  # antes, conta o que as armas fizeram aqui
	if nova > vida:
		vida = nova
		_vida_antes = nova


## Trocou de lugar de uma vez (cópias do Nó Fantasma): sem escorregar até lá.
func pular_para(pos: Vector3) -> void:
	global_position = pos
	_alvo_pos = pos
	_vel = Vector3.ZERO


static func mascara_soltos(z: Zumbi) -> int:
	var m := 0
	for k in NOMES.size():
		if z.soltos.has(NOMES[k]):
			m |= 1 << k
	return m


## Solta os membros que faltam para ficar igual à máscara.
static func soltar_mascara(z: Zumbi, m: int, dir: Vector3) -> void:
	for k in NOMES.size():
		if m & (1 << k) and not z.soltos.has(NOMES[k]):
			z.soltar(NOMES[k], dir)


# ------------------------------------------------------------------ do dono para cá
func receber(pos: Vector3, giro: float, vel: Vector3, p_vida: float, bits: int, membros: int) -> void:
	if morto:
		return
	_mandar_golpes()  # antes de aceitar a vida de lá, conta o que as armas fizeram aqui
	_alvo_pos = pos
	_alvo_giro = giro
	_vel = vel
	if bits & 1 and _ataque < 0.0 and _atordoado <= 0.0:
		_ataque = 0.0
	_escalando = 0.1 if bits & 2 else -1.0
	if bits & 4 and not caido() and _firme <= 0.0:
		_cair(TOMBO_DE_LONGE)  # escorregou no café no PC do dono
	if p_vida < vida - 0.5:
		vida = p_vida
		_flash = 0.07  # um amigo acertou
		_flinch = minf(_flinch + 0.2, 0.5)
	soltar_mascara(self, membros, _dir_do_golpe())
	_vida_antes = vida
	_soltos_antes = mascara_soltos(self)


## Morreu no PC do dono (tiro dele ou de outro amigo).
func morrer_de_longe(membros: int) -> void:
	if morto:
		return
	_avisou_morte = true
	var dir := _dir_do_golpe()
	_morrer()
	soltar_mascara(self, membros, dir)


func _dir_do_golpe() -> Vector3:
	return global_basis.z * 2.0


## Fica onde está agora até o dono saber que ela veio para cá.
func parar_aqui() -> void:
	_alvo_pos = global_position
	_alvo_giro = rotation.y
	_vel = Vector3.ZERO
	_tonto_antes = _atordoado
	_t_puxao = 0.25


# ------------------------------------------------------------------ daqui para o dono
const TOMBO_DE_LONGE := 2.0
var _caiu := 0.0  # escorregão feito aqui, a contar para o dono


## O café deste PC derrubou: o dono precisa derrubar também. Já o de um amigo, o PC dele conta.
func escorregar(segundos: float, tranco := Vector3.ZERO, copia := false) -> bool:
	if not super(segundos, tranco, copia):
		return false
	_tonto_antes = _atordoado
	if not copia:
		_caiu = segundos  # o Pesado levanta antes, mas isso o dono já calcula
	return true


func _cair(segundos: float) -> void:
	super.escorregar(segundos, Vector3.ZERO, true)
	_tonto_antes = _atordoado


func _mandar_golpes() -> void:
	if partida == null or _avisou_morte:
		return
	var membros := mascara_soltos(self)
	var tonto := float(get("_atordoado")) if "_atordoado" in self else 0.0
	var g := {}
	if vida < _vida_antes - 0.01:
		g["dano"] = _vida_antes - vida
	if membros != _soltos_antes:
		g["membros"] = membros
	if empurrao.length() > 0.3:
		g["empurrao"] = empurrao
	if grampeado > _grampo_antes + 0.01:
		g["grampo"] = grampeado
	if _caiu > 0.0:
		g["caiu"] = _caiu
		_caiu = 0.0
	if tonto > _tonto_antes + 0.01:
		g["tonto"] = tonto
	if morto:
		g["morto"] = true
		_avisou_morte = true
	empurrao = Vector3.ZERO
	_vida_antes = vida
	_soltos_antes = membros
	_grampo_antes = grampeado
	_tonto_antes = tonto
	if not g.is_empty():
		partida.golpe(id, g)


func _process(delta: float) -> void:
	super(delta)
	_mandar_golpes()


func _physics_process(delta: float) -> void:
	if morto:
		super(delta)
		return
	if conexao and conexao.cara.grudado():
		return
	if "_atordoado" in self:
		set("_atordoado", maxf(0.0, float(get("_atordoado")) - delta))
		_tonto_antes = float(get("_atordoado"))
	if grampeado > 0.0:
		grampeado = maxf(grampeado - delta, 0.0)
		_grampo_antes = grampeado
		if grampeado <= 0.0 and _x_grampos:
			_x_grampos.visible = false
	# Chicote de Rede: quem puxa é este PC, e o dono é que segue a posição daqui
	if has_method("_mover_puxao_chicote") and call("_mover_puxao_chicote", delta):
		_alvo_pos = global_position
		_t_puxao = 0.25
		partida.puxar(id, global_position)
		return
	if na_janela != Vector3.INF and _nascendo <= 0.0:
		_ataque = 0.0 if _ataque < 0.0 or _ataque >= 0.8 else _ataque + delta
	elif _ataque >= 0.0:
		_ataque += delta
		if _ataque >= 0.8:
			_ataque = -1.0
	_vel_atual = Vector2(_vel.x, _vel.z).length()
	velocity = _vel  # Interativos: abre porta andando contra ela
	if _t_puxao > 0.0:
		_t_puxao -= delta  # espera o dono saber do puxão antes de voltar a seguir a posição dele
		return
	_alvo_pos += _vel * delta
	var k := 1.0 - exp(-SUAVE * delta)
	global_position = _alvo_pos if global_position.distance_to(_alvo_pos) > PULA else global_position.lerp(_alvo_pos, k)
	rotation.y = lerp_angle(rotation.y, _alvo_giro, k)
	if tipo == Tipo.GOTEJADOR and _vel_atual > 0.3:
		_t_poca -= delta
		if _t_poca <= 0.0:
			_t_poca = 0.85 + randf() * 0.3
			horda.soltar_poca(global_position, _esc)
