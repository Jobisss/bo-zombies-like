class_name InstalarPerk
extends Node3D
## A compra de uma vantagem, do pagamento ao efeito (uns 2 s):
##   1. a máquina treme e o item sobe de dentro dela, girando;
##   2. ele voa até o jogador, que abaixa a arma e o usa com a mão (bebe, prende no peito, aperta);
##   3. no meio do gesto a vantagem passa a valer (sinal "instalou") e a arma volta.
## Dá para andar o tempo todo, mas não para atirar: comprar no meio da horda é um risco.
## Cair no meio devolve os pontos (quem cuida disso é o Perks).

signal instalou(nome: String)
signal acabou

const MaosArma = preload("res://scripts/maos_arma.gd")
const T_SAI := 0.55
const T_VOA := 0.80
const T_MAO := 1.10
const T_EFEITO := 1.55
const T_GUARDA := 1.80
const T_FIM := 2.10
## Quando a arma começa a descer (fica fora da mão até T_GUARDA).
const T_BAIXA := 0.40
const ESCALA_FORA := 2.4
const POS_MAO := Vector3(0.10, -0.15, -0.42)
const POS_FORA := Vector3(0.24, -0.58, -0.30)
## Onde o item fica em relação ao punho: o que é chato fica acima, para a luva não tapar o desenho.
const PEGA := {"beber": Vector3(0, 0.02, 0), "peito": Vector3(-0.015, 0.095, -0.03), "apertar": Vector3(-0.01, 0.085, -0.03)}
## Gesto no momento do efeito: [deslocamento da mão, giro da mão].
const GESTOS := {
	"beber": [Vector3(-0.09, 0.055, 0.14), Vector3(0.95, 0.10, 0.0)],
	"peito": [Vector3(-0.09, -0.13, 0.15), Vector3(-0.75, 0.0, 0.0)],
	"apertar": [Vector3(-0.07, 0.05, 0.03), Vector3(-0.08, 0.0, 0.0)],
}

var nome := ""
var t := 0.0
var _gesto := "beber"
var _som := ""
var _atirador: Atirador
var _camera: Camera3D
var _maquina: Node3D
var _maquina_pos := Vector3.ZERO
var _saida := Vector3.ZERO
var _item: MeshInstance3D
var _vista: Node3D
var _maos: MaosArma
var _aplicou := false
var _tocou := false


func comecar(p_nome: String, dados: Dictionary, atirador: Atirador, maquina: Node3D, saida: Vector3) -> void:
	nome = p_nome
	name = "InstalarPerk"
	_gesto = dados["gesto"]
	_som = dados["som"]
	_atirador = atirador
	_camera = atirador.jogador.camera
	_maquina = maquina
	_maquina_pos = maquina.position
	_saida = saida
	_item = ItensPerk.criar(dados["efeito"])
	add_child(_item)
	_item.global_position = saida
	_item.scale = Vector3.ONE * 0.01
	_vista = Node3D.new()
	_vista.name = "VistaPerk"
	_vista.position = POS_FORA
	_vista.visible = false
	_camera.add_child(_vista)
	var na_vista := ItensPerk.criar(dados["efeito"])
	na_vista.position = PEGA[_gesto]
	_vista.add_child(na_vista)
	_maos = MaosArma.new()
	_vista.add_child(_maos)
	_maos.montar("vantagem", null)
	_tocar("perk_baixa")


## A máquina entregando o item (0 a 1), para a barra do cartão.
func progresso() -> float:
	return clampf(t / T_SAI, 0.0, 1.0)


## O item já está vindo para a mão (o cartão sai da frente).
func na_mao() -> bool:
	return t >= T_SAI


## Termina na hora (uma conversa começou): a vantagem paga não se perde.
func terminar_ja() -> void:
	_aplicar()
	_limpar()
	acabou.emit()


## Para tudo sem dar a vantagem.
func cancelar() -> void:
	_limpar()


func _process(delta: float) -> void:
	if not is_instance_valid(_atirador) or _vista == null:
		return
	t += delta
	ItensPerk.iluminar(_camera.global_basis)
	_animar_maquina()
	_atirador.maos_ocupadas = t >= T_BAIXA and t < T_GUARDA
	if t < T_VOA:
		_animar_item()
	else:
		_item.visible = false
		_animar_mao()
	if t >= T_MAO and not _tocou:
		_tocou = true
		_tocar(_som)
	if t >= T_EFEITO:
		_aplicar()
	if t >= T_FIM:
		_limpar()
		acabou.emit()


func _aplicar() -> void:
	if _aplicou:
		return
	_aplicou = true
	instalou.emit(nome)


func _tocar(som: String) -> void:
	var s := SonsCenas.de(self)
	if s:
		s.tocar(som)


func _animar_maquina() -> void:
	if not is_instance_valid(_maquina):
		return
	var f := 1.0 - smoothstep(T_SAI - 0.2, T_SAI, t)
	_maquina.position = _maquina_pos + _maquina.basis.x * sin(t * 70.0) * 0.012 * f


func _animar_item() -> void:
	var sobe := clampf(t / T_SAI, 0.0, 1.0)
	var alto := 1.0 - pow(1.0 - sobe, 3.0)
	var fora := _saida + Vector3.UP * (0.42 * alto)
	var voo := smoothstep(T_SAI, T_VOA, t)
	var mao := _camera.global_transform * (POS_MAO + Vector3(0, -0.12, 0))
	_item.global_position = fora.lerp(mao, voo) + Vector3.UP * sin(voo * PI) * 0.12
	var vira := _camera.global_rotation.y + (1.0 - alto) * TAU * 1.5
	_item.global_basis = Basis(Vector3.UP, vira).scaled(Vector3.ONE * maxf(lerpf(ESCALA_FORA * alto, 1.0, voo), 0.01))


func _animar_mao() -> void:
	_vista.visible = true
	var entra := smoothstep(T_VOA, T_MAO, t)
	var usa := smoothstep(T_MAO, T_EFEITO - 0.08, t) * (1.0 - smoothstep(T_EFEITO + 0.05, T_GUARDA + 0.1, t))
	var sai := smoothstep(T_GUARDA - 0.05, T_FIM, t)
	var g: Array = GESTOS[_gesto]
	var pos := POS_FORA.lerp(POS_MAO, entra * (1.0 - sai)) + (g[0] as Vector3) * usa
	var giro := (g[1] as Vector3) * usa + Vector3(0, 0.12, -0.05)
	match _gesto:
		"beber":
			pos.y += sin(t * 26.0) * 0.004 * usa  # goles
		"apertar":
			# dois apertões no botão
			pos.y -= absf(sin(smoothstep(T_MAO, T_EFEITO, t) * TAU)) * 0.028
	_vista.position = pos
	_vista.rotation = giro
	_maos.atualizar(0.0, false, 0.0)


func _limpar() -> void:
	set_process(false)
	if is_instance_valid(_atirador):
		_atirador.maos_ocupadas = false
	if is_instance_valid(_maquina):
		_maquina.position = _maquina_pos
	if is_instance_valid(_vista):
		_vista.queue_free()
	_vista = null
	queue_free()
