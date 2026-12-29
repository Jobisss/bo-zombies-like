class_name CenaEncarregado
extends Node
## Final da luta contra o Encarregado, jogado em 1ª pessoa (pedido do Jobiss, 29/12):
##   1. ele ajoelha; E saca a Pistola RD (só da cena: não precisa ter e não entra no inventário);
##   2. ele levanta e dá um soco; A ou D desvia para o lado da seta;
##   3. F dá uma coronhada e ele cai de costas;
##   4. clique: o tiro que acaba a luta;
##   5. a mão tira dele o módulo da Arena e o cartão do portão.
## Errar do 1 ao 3 leva o golpe e a luta continua (Chefes._fim_final(false)). O 4 não falha.
## A cena segura tudo o que o jogador estava fazendo: posição, câmera, arma, teclas e clique.

const DIST := 1.75
const T_SACAR := 1.8
const T_DESVIAR := 1.3
const T_BATER := 1.4
## O clique final espera; se ninguém clicar, o tiro sai sozinho.
const T_ATIRAR := 6.0
const DANO_ERRO := 30.0

var chefe: Chefes
var z: Zumbi
var j: Jogador
var qte: Qte
var horda: Horda
var at: Atirador
## Passo da cena agora: "", "sacar", "desviar", "bater", "atirar", "pegar", "fim" (para os testes).
var passo := ""
var lado := 1.0
var _mao: MaoCena
var _segurando := false
var _corpo := Vector3.ZERO
var _tw: Tween


static func comecar(c: Chefes, jogador: Jogador) -> CenaEncarregado:
	var cena := CenaEncarregado.new()
	cena.name = "CenaEncarregado"
	cena.chefe = c
	cena.z = c.z
	cena.j = jogador
	cena.qte = c.qte
	cena.horda = c.horda
	cena.at = jogador.camera.get_node_or_null("Atirador") as Atirador
	c.horda.add_child(cena)  # não é filho do chefe: a cena continua depois que ele morre
	cena._rodar()
	return cena


func _segurar(sim: bool) -> void:
	_segurando = sim
	if is_instance_valid(j):
		j.travado = sim
		j.parar_impulsos()
		if not sim:
			j.sentado = false
			j.desvio_camera = Vector3.ZERO
	if is_instance_valid(at):
		at.maos_ocupadas = sim
	if is_instance_valid(qte):
		qte.trancar(sim)


func _espera(s: float) -> void:
	await get_tree().create_timer(s, false, false, true).timeout


func _rodar() -> void:
	_segurar(true)
	z.poses.usar("ajoelhado")
	var placa := z.get_node_or_null("Placa") as Node3D
	if placa:
		placa.visible = false
	await _posicionar()
	await _espera(0.35)
	# 1. sacar
	passo = "sacar"
	qte.tecla(KEY_E, T_SACAR, "SAQUE A RD!", [], Qte.CARENCIA)
	if not await qte.acabou:
		_errou()
		return
	_mao = MaoCena.pistola(j.camera)
	_mao.alvo = MaoCena.POS_RD
	_som("recarga_entra")
	await _espera(0.4)
	# 2. desviar
	passo = "desviar"
	lado = -1.0 if randf() < 0.5 else 1.0  # lado para onde o jogador desvia
	z.poses.lado = lado  # de frente um para o outro: o soco vem do outro lado da tela
	z.poses.usar("arma_soco")
	_som("carimbo_pof", 0.7)
	j.enquadrar(_rosto() + Vector3.UP * 0.1, j.global_position, 0.3)
	await _espera(0.35)
	var certa := KEY_A if lado < 0.0 else KEY_D
	var errada := KEY_D if lado < 0.0 else KEY_A
	qte.tecla(certa, T_DESVIAR, "DESVIE!", [errada] as Array[int])
	if not await qte.acabou:
		_errou()
		return
	z.poses.usar("soco")
	_som("mouse_arremesso", 0.6)
	_mexer(Vector3(lado * 0.62, 0, 0.10), -lado * 0.13, 0.13)
	await _espera(0.42)
	z.poses.usar("passou")
	_mexer(Vector3(lado * 0.30, 0, 0), 0.0, 0.3)
	await _espera(0.2)
	# 3. coronhada
	passo = "bater"
	qte.tecla(KEY_F, T_BATER, "CORONHADA!")
	if not await qte.acabou:
		_errou()
		return
	_mao.rapidez = 24.0
	_mao.alvo = Vector3(0.24, 0.16, -0.26)
	_mao.giro = Vector3(0.9, 0.2, -0.3)
	await _espera(0.13)
	_mao.alvo = Vector3(-0.04, -0.03, -0.62)
	_mao.giro = Vector3(-0.5, 0.45, 0.5)
	await _espera(0.09)
	_som("carimbo_tum", 0.8)
	_som("cabeca")
	z._flash = 0.09
	_tremer(0.8)
	if at:
		at._sangue(j.camera.global_position, _rosto(), 1.5, true, false, z)
	_derrubar()
	_mexer(Vector3.ZERO, 0.0, 0.35)
	await _espera(0.28)
	_mao.rapidez = 11.0
	_mao.alvo = MaoCena.POS_RD
	_mao.giro = Vector3.ZERO
	j.enquadrar(_peito(), j.global_position, 0.35)
	await _espera(0.45)
	# 4. o tiro
	passo = "atirar"
	qte.tecla(Qte.TIRO, T_ATIRAR, "ATIRE!")
	await qte.acabou
	_atirar()
	await _espera(1.15)
	# 5. pegar os dois itens
	passo = "pegar"
	_mao.alvo = MaoCena.FORA
	j.sentado = true  # abaixa perto do corpo
	j.enquadrar(_corpo + Vector3.UP * 0.15, _ao_lado(), 0.45)
	await _espera(0.5)
	await _mostrar("modulo", "Módulo do portão da Arena")
	await _mostrar("cartao", "Cartão de acesso do Galpão")
	_terminar()


func _terminar() -> void:
	passo = "fim"
	_limpar()
	queue_free()


## Errou ou demorou: leva o golpe (nunca o último), é empurrado e ele levanta.
func _errou() -> void:
	passo = "fim"
	z.poses.lado = lado
	z.poses.usar("soco")
	_som("mouse_arremesso", 0.6)
	await _espera(0.14)
	_limpar()
	horda._t_dano = 99.0
	horda.ferir_jogador(minf(DANO_ERRO, horda.vida_jogador - 1.0), z)
	var fora := (j.global_position - z.global_position) * Vector3(1, 0, 1)
	j.dar_dash((fora.normalized() if fora.length() > 0.05 else Vector3.BACK) * 9.0, 0.22)
	_som("carimbo_tum", 0.7)
	_tremer(1.0)
	var placa := z.get_node_or_null("Placa") as Node3D
	if placa:
		placa.visible = true
	chefe._fim_final(false)
	queue_free()


func _limpar() -> void:
	if not _segurando:
		return
	if _tw:
		_tw.kill()
	if is_instance_valid(_mao):
		_mao.queue_free()
	_segurar(false)
	if is_instance_valid(j):
		j.rolagem = 0.0


## Mapa fechado ou partida reiniciada no meio da cena: devolve os controles.
func _exit_tree() -> void:
	_limpar()


# ------------------------------------------------------------------ peças da cena
func _som(nome: String, tom := 1.0) -> void:
	if at:
		at._tocar(nome, tom)


func _tremer(quanto: float) -> void:
	if at:
		at._trauma = minf(at._trauma + quanto, 1.0)


func _rosto() -> Vector3:
	return z._esq.global_transform * z._esq.get_bone_global_pose(ModeloZumbi.Osso.CABECA).origin + Vector3.UP * 0.25


## Peito dele deitado (cai para longe do jogador).
func _peito() -> Vector3:
	return z.global_position + z.global_basis.z * 0.75 + Vector3.UP * 0.35


func _mexer(desvio: Vector3, inclina: float, tempo: float) -> void:
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel().set_ignore_time_scale(true)
	_tw.tween_property(j, "desvio_camera", desvio, tempo).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw.tween_property(j, "inclinacao_lateral", inclina, tempo)


## Os dois frente a frente, a DIST metros. Longe dele, um corte rápido em creme esconde o salto.
func _posicionar() -> void:
	for p: Node3D in get_tree().get_nodes_in_group("palete_chefe"):
		if p.global_position.distance_to(z.global_position) < 3.6 and p.global_position.y < 0.05:
			_poeira(p.global_position + Vector3.UP * 0.5, 10)
			p.queue_free()
			for cs in p.find_children("*", "CollisionShape3D", true, false):
				(cs as CollisionShape3D).disabled = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	var lugar := lugar_livre(j, z, DIST, true)
	if lugar == Vector3.INF:
		# encurralado: leva a cena para o meio da arena
		z.global_position = Missao.CHEFES["encarregado"]["pos"]
		lugar = lugar_livre(j, z, DIST, true)
	if lugar == Vector3.INF:
		lugar = j.global_position
	var d := (lugar - z.global_position) * Vector3(1, 0, 1)
	var longe := j.global_position.distance_to(lugar) > 2.2
	if longe and chefe.missao and chefe.missao.cenas:
		chefe.missao.cenas._fade(Color(Qte.CREME, 1.0), 0.10)
		await _espera(0.12)
	if d.length() > 0.05:
		z.rotation.y = atan2(-d.x, -d.z)
		chefe._giro_travado = z.rotation.y
	z.velocity = Vector3.ZERO
	j.enquadrar(z.global_position + Vector3.UP * 0.70, lugar, 0.02 if longe else 0.25)
	if longe and chefe.missao and chefe.missao.cenas:
		await _espera(0.05)
		chefe.missao.cenas._fade(Color(Qte.CREME, 0.0), 0.22)


## Lugar em pé a "dist" metros do chefe, sem nada no meio, o mais perto possível de onde o jogador
## já está. atras = precisa de espaço para ele cair de costas. INF = não tem.
static func lugar_livre(jog: Jogador, chefao: Zumbi, dist: float, atras := false) -> Vector3:
	var base := chefao.global_position
	var d := (jog.global_position - base) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.05 else -chefao.global_basis.z
	var forma := CapsuleShape3D.new()
	forma.radius = 0.33
	forma.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	q.exclude = [jog.get_rid(), chefao.get_rid()]
	var espaco := jog.get_world_3d().direct_space_state
	for k in 16:
		var giro := ceilf(k * 0.5) * TAU / 16.0 * (1.0 if k % 2 == 0 else -1.0)
		var dir := d.rotated(Vector3.UP, giro)
		var p := base + dir * dist
		q.transform = Transform3D(Basis(), p + Vector3.UP * 0.95)
		if not espaco.intersect_shape(q, 1).is_empty():
			continue
		var meio := base + Vector3.UP * 0.9
		var ate: Array[Vector3] = [p + Vector3.UP * 0.9]
		if atras:
			ate.append(meio - dir * 2.0)
		var livre := true
		for a in ate:
			if not espaco.intersect_ray(PhysicsRayQueryParameters3D.create(meio, a, 1, q.exclude)).is_empty():
				livre = false
		if livre:
			return p
	return Vector3.INF


func _poeira(ponto: Vector3, qtd: int) -> void:
	if at:
		at._poeira(ponto, Vector3.UP, Color("#E9E4D8"), qtd)


## Cai de costas, quica e levanta poeira.
func _derrubar() -> void:
	z.poses.usar("caido")
	var v := z._visual
	var tw := v.create_tween()
	tw.tween_property(v, "rotation:x", PI * 0.47, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(v, "position:z", 0.25 * z._esc, 0.30)
	tw.tween_callback(func() -> void:
		_som("carimbo_tum", 0.55)
		_tremer(0.6)
		for k in 3:
			_poeira(z.global_position + z.global_basis.z * (0.3 + 0.6 * k) + Vector3.UP * 0.1, 6))
	tw.tween_property(v, "rotation:x", PI * 0.42, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(v, "rotation:x", PI * 0.47, 0.09).set_ease(Tween.EASE_IN)


func _atirar() -> void:
	passo = "tiro"
	_corpo = _peito()
	_mao.atirar(at._flash if at else null)
	_som("pistola", 0.8)
	_tremer(0.7)
	if at:
		at._sangue(j.camera.global_position, _corpo, 3.0, false, true, z)
	chefe._fim_final(true)


## Ao lado do corpo, se couber; senão fica onde está.
func _ao_lado() -> Vector3:
	var perto := j.global_position.move_toward(Vector3(_corpo.x, j.global_position.y, _corpo.z), 0.75)
	return perto


func _mostrar(qual: String, texto: String) -> void:
	if is_instance_valid(_mao):
		_mao.queue_free()
	_mao = MaoCena.coisa(j.camera, qual)
	_mao.alvo = MaoCena.POS_ITEM
	_mao.giro = Vector3(0.10, 0.22, -0.05)
	_mao.rapidez = 9.0
	horda._anunciar(texto)
	_som("troca", 1.2)
	await _espera(1.05)
	_mao.alvo = MaoCena.FORA
	_mao.rapidez = 14.0
	await _espera(0.2)
