class_name CurtoNaCara
extends Node
## Às vezes (CHANCE), quando um golpe do Curto acerta, ele fica agarrado na cara da pessoa: tampa a
## visão, abaixa a arma e deixa andar só devagar. Apertar E várias vezes (VEZES) arranca ele, que
## voa longe e fica de costas, tonto. Se o tempo acabar, ele morde e pula fora sozinho. Um amigo
## também pode atirar nele. A espiral da mira (EspiralMira) mostra quanto falta.
##
## Rede: quem decide é o PC da pessoa agarrada (é lá que o golpe acerta e o E é apertado). Ele conta
## ao dono, que espalha; cada PC cola o Curto na cabeça daquela pessoa.

const CHANCE := 0.10
const VEZES := 10
const TEMPO := 3.5
const MORDIDA := 25.0
## Depois de soltar, quanto tempo este Curto fica sem poder agarrar de novo.
const DESCANSO := 8.0
const T_TONTO := 1.6
const T_CAIU := 0.6
const LANCE := 6.0
const LANCE_T := 0.32
## Lugar dele em relação aos olhos: na minha tela, e no rosto de um amigo.
const NO_MEU := Vector3(0, -0.40, -0.47)
const NO_AMIGO := Vector3(0, -0.42, -0.42)
const Osso := ModeloZumbi.Osso
enum Fase { NADA, GRUDADO, SOLTO }

## O que está agarrado em mim agora (null = nenhum).
static var meu: CurtoNaCara

var z: Zumbi
var chance := CHANCE  # os testes trocam para não depender da sorte
var fase := Fase.NADA
var rosto: Node3D
var feitos := 0
var t := 0.0
var _puxada := 0.0  # 1 a cada E, volta a 0
var _venceu := false
var _descanso := 0.0


func _init(criatura: Zumbi) -> void:
	z = criatura
	name = "NaCara"
	process_priority = 50  # depois da câmera e dos amigos, antes de a Partida mandar as posições


func grudado() -> bool:
	return fase == Fase.GRUDADO


## 0 a 1: quanto já apertou, e quanto tempo ainda tem.
func progresso() -> float:
	return clampf(float(feitos) / VEZES, 0.0, 1.0)


func resta() -> float:
	return clampf(1.0 - t / TEMPO, 0.0, 1.0)


## Um golpe dele acabou de ferir o jogador deste PC (ver Horda.ferir_jogador).
func acertou() -> void:
	var j := (z.horda as Horda).jogador
	if fase != Fase.NADA or _descanso > 0.0 or z.morto or z.rastejando or is_instance_valid(meu):
		return
	if j.voando or j.sentado or Qte.ativo or randf() >= chance:
		return
	var at := _atirador(j)
	if at and at.maos_ocupadas:
		return
	_grudar(j)
	_contar(true)


func _atirador(j: Jogador) -> Atirador:
	return j.camera.get_node_or_null("Atirador") as Atirador


func _grudar(quem: Node3D) -> void:
	fase = Fase.GRUDADO
	rosto = quem
	t = 0.0
	feitos = 0
	_puxada = 0.0
	z.conexao._parar_bote()
	z.vel_forcada = Vector3.INF
	z.velocity = Vector3.ZERO
	z.empurrao = Vector3.ZERO
	z.na_janela = Vector3.INF
	z._ataque = -1.0
	z._escalando = -1.0
	z._vel_atual = 0.0
	# não esbarra em ninguém, mas o tiro de um amigo ainda acerta
	z.collision_layer = 0
	z._cabeca.collision_layer = Zumbi.CAMADA_ACERTO
	z.conexao._tocar("mouse_arremesso", 0.6)
	if quem is Jogador:
		meu = self
		_segurar_arma(true)


func _segurar_arma(sim: bool) -> void:
	var j := rosto as Jogador
	var at := _atirador(j) if j else null
	if at:
		at.maos_ocupadas = sim


func _input(event: InputEvent) -> void:
	if meu != self or not (event is InputEventKey) or event.keycode != KEY_E:
		return
	get_viewport().set_input_as_handled()  # nada de abrir porta ou comprar sem querer
	if event.pressed and not event.echo and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		apertar()


## Um aperto de E (também usado pelos testes).
func apertar() -> void:
	if meu != self:
		return
	feitos += 1
	_puxada = 1.0
	(rosto as Jogador).rolagem = 0.05 * (1.0 if feitos % 2 == 0 else -1.0)
	z._flinch = 0.4
	z.conexao._tocar("chicote_plugue", 0.8 + 0.08 * feitos)
	if feitos >= VEZES:
		_largar(true)


## O jogador deste PC se livrou (ou o tempo acabou): solta aqui e conta para os outros.
func _largar(venceu: bool) -> void:
	var frente := -rosto.global_basis.z
	_soltar(frente, venceu)
	_contar(false, frente, venceu)


func _process(delta: float) -> void:
	_descanso = maxf(_descanso - delta, 0.0)
	if fase == Fase.NADA:
		return
	t += delta
	if fase == Fase.SOLTO:
		if t >= LANCE_T and z.vel_forcada != Vector3.INF:
			z.vel_forcada = Vector3.INF
		if t >= (T_TONTO if _venceu else T_CAIU):
			fase = Fase.NADA
		return
	_puxada = move_toward(_puxada, 0.0, delta * 6.0)
	if not is_instance_valid(rosto):
		_soltar(z.global_basis.z, false)
		if not (z is ZumbiRemoto):
			_contar(false, Vector3.FORWARD, false)
		return
	if meu == self:
		var j := rosto as Jogador
		if not _de_pe(j):
			_largar(false)
			return
		j.lento = maxf(j.lento, 0.15)
		_segurar_arma(true)
		if t >= TEMPO:
			_largar(false)
			_morder()
			return
	elif not (z is ZumbiRemoto) and (not (rosto as JogadorRemoto).vivo() or t > TEMPO + 2.0):
		_largar(false)  # o amigo caiu, saiu ou parou de responder
		return
	_colar()


func _de_pe(j: Jogador) -> bool:
	var h := z.horda as Horda
	if h is HordaRede:
		return (h as HordaRede).estado == HordaRede.Estado.VIVO and not (h as HordaRede).partida.acabou
	return not j.travado and not j.voando and not h.pausada and h._caido <= 0.0


func _morder() -> void:
	var h := z.horda as Horda
	h._t_dano = 99.0  # sempre machuca, mesmo logo depois de outro golpe
	if h is HordaRede:
		(h as HordaRede).levar(MORDIDA, z)
	else:
		h.ferir_jogador(MORDIDA, z)


func _colar() -> void:
	var olhos: Transform3D
	var lugar := NO_AMIGO
	if rosto is Jogador:
		olhos = (rosto as Jogador).camera.global_transform
		lugar = NO_MEU + Vector3(0, 0, -0.06 * _puxada - 0.12 * progresso())
		lugar.x = 0.012 * sin(z._t * 31.0)
	else:
		var a := (rosto as JogadorRemoto).avatar
		var alto := Jogador.OLHO_AGACHADO if a.agachado else Jogador.OLHO_EM_PE
		olhos = Transform3D(rosto.global_basis * Basis(Vector3.RIGHT, a.mira), rosto.global_position + Vector3(0, alto, 0))
	z.global_transform = olhos * Transform3D(Basis(Vector3.UP, PI), lugar)


## Todos os PCs: sai da cara e vai parar no chão, na direção dir.
func _soltar(dir: Vector3, venceu: bool) -> void:
	if fase != Fase.GRUDADO:
		return
	fase = Fase.SOLTO
	t = 0.0
	_venceu = venceu
	_descanso = DESCANSO
	z.collision_layer = Zumbi.CAMADA
	z._cabeca.collision_layer = Zumbi.CAMADA
	if meu == self:
		_segurar_arma(false)
		meu = null
		(z.horda as Horda)._t_dano = 0.0  # um respiro sem levar outro golpe
	dir = (dir * Vector3(1, 0, 1)).normalized() if (dir * Vector3(1, 0, 1)).length() > 0.05 else Vector3.FORWARD
	var pe := z.global_position
	if is_instance_valid(rosto):
		pe = rosto.global_position
	rosto = null
	z.global_transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), pe + Vector3(0, 0.6, 0))
	# com parede na frente, cai para o lado que tiver espaço
	for giro: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
		var d := dir.rotated(Vector3.UP, giro)
		if z.conexao._caminho(d * 1.2) > 0.7:
			dir = d
			z.global_position += d * 0.7
			break
	z._atordoado = T_TONTO if venceu else T_CAIU
	if z is ZumbiRemoto:
		z.global_position.y = pe.y
		(z as ZumbiRemoto).parar_aqui()
	elif not z.morto:
		z.velocity = Vector3.ZERO
		z.vel_forcada = dir * (LANCE if venceu else LANCE * 0.4)
		z.conexao.impulso = 2.2
	z.conexao._espera_bote = LigacaoCurto.ESPERA_BOTE
	z.conexao._tocar("chicote_estalo" if venceu else "mouse_arremesso", 1.2)


func morreu() -> void:
	if grudado():
		_soltar(-rosto.global_basis.z if is_instance_valid(rosto) else Vector3.FORWARD, true)
	fase = Fase.NADA
	z.vel_forcada = Vector3.INF


func _exit_tree() -> void:
	if meu == self:
		if is_instance_valid(rosto):
			_segurar_arma(false)
		meu = null


# ------------------------------------------------------------------ rede
func _contar(grudou: bool, dir := Vector3.ZERO, venceu := false) -> void:
	var h := z.horda as HordaRede
	if h == null:
		return
	if z is ZumbiRemoto:
		h.partida.golpe((z as ZumbiRemoto).id, {"cara": [grudou, dir, venceu]})
	elif z.has_meta("id_rede"):
		var v := Vector3(_numero(rosto), 0, 0) if grudou else dir.normalized() * (2.0 if venceu else 1.0)
		h.partida.golpe_chefe(z.get_meta("id_rede"), "cara" if grudou else "solta", v)


## O id de rede não cabe certinho num Vector3: vai o lugar da pessoa na lista da sala.
func _numero(quem: Node3D) -> int:
	var p := (z.horda as HordaRede).partida
	var ids := p.rede.jogadores.keys()
	ids.sort()
	return ids.find((quem as JogadorRemoto).id if quem is JogadorRemoto else p.rede.meu_id())


func _pessoa(n: int) -> Node3D:
	var p := (z.horda as HordaRede).partida
	var ids := p.rede.jogadores.keys()
	ids.sort()
	if n < 0 or n >= ids.size():
		return null
	return p.jogador if ids[n] == p.rede.meu_id() else p.remotos.get(ids[n])


## No dono: a pessoa "quem" avisou que o Curto agarrou nela, ou que se soltou.
func pedido(quem: int, g: Array) -> void:
	var r: JogadorRemoto = (z.horda as HordaRede).partida.remotos.get(quem)
	if r == null:
		return
	if g[0]:
		if not grudado():
			_grudar(r)
		_contar(true)  # já estava em outra pessoa: quem pediu fica sabendo e solta
	elif rosto == r:
		_soltar(g[1], g[2])
		_contar(false, g[1], g[2])


## Nos convidados: o que o dono espalhou.
func de_longe(golpe: String, v: Vector3) -> void:
	if z.morto:
		return
	if golpe == "solta":
		_soltar(v, v.length() > 1.5)
		return
	var quem := _pessoa(roundi(v.x))
	if quem == null or quem is Jogador or quem == rosto:
		return  # em mim: já sei, foi este PC que avisou
	if meu == self:
		_segurar_arma(false)
		meu = null
	_grudar(quem)


# ------------------------------------------------------------------ animação
## Devolve false quando não é com ele (o Curto anda e pula normalmente).
func animar() -> bool:
	if fase == Fase.GRUDADO:
		var k := smoothstep(0.0, 0.15, t)
		var treme := sin(z._t * 38.0)
		var solta := progresso()
		z._pose(Osso.RAIZ, Vector3(0.015 * treme, 0, 0), Vector3(0.12 * _puxada, 0, (0.05 + 0.16 * solta) * treme))
		z._pose(Osso.TRONCO, Vector3.ZERO, Vector3.ZERO)
		z._pose(Osso.CABECA, Vector3.ZERO, Vector3(0.10 * sin(z._t * 17.0), 0, 0.05 * treme))
		for o in [Osso.BRACO_E, Osso.BRACO_D, Osso.PERNA_E, Osso.PERNA_D]:
			var lado := -1.0 if o == Osso.BRACO_E or o == Osso.PERNA_E else 1.0
			var frente := 1.0 if o == Osso.BRACO_E or o == Osso.BRACO_D else 0.7
			z._pose(o, Vector3(0, 0, 0.02 * treme * lado), Vector3(1.25 * k * frente + 0.12 * treme * lado, 0, 0.55 * k * lado))
		z._pose(LigacaoCurto.CAUDA, Vector3.ZERO, Vector3(0.5 * k, 0.35 * sin(z._t * 14.0), 0))
		return true
	if fase == Fase.SOLTO and _venceu:
		z.conexao.tombar(t, T_TONTO, true)
		return true
	return false
