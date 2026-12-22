class_name PongNpc
extends PingNpc
## A Pong em 3D (dados/npcs/pong.glb, modelo do Jobiss; ferramentas/converter_ping.py ... pong).
## É a irmã do Ping: sai do Nó Fantasma quando ele cai, segue o jogador junto com o Ping e entra
## no elevador no fim. Usa o mesmo esqueleto, as mesmas poses e o mesmo andar do Ping.
## O Ping controla a multidão (pacote + PING! que deixa tonto); a Pong responde (pong!):
##   - Rebote: de REBOTE_ESPERA em REBOTE_ESPERA s joga uma bolinha rosa que acerta o zumbi mais
##     perto e quica em até REBOTE_QUIQUES outros a até REBOTE_SALTO m (REBOTE_FRACAO da vida de um
##     zumbi da onda em cada um).
##   - PONG!: com a vida do jogador abaixo de CURA_ABAIXO, levanta os braços e cura CURA_VIDA
##     (anel rosa no jogador). Espera CURA_ESPERA s até a próxima.
## Abate da Pong não dá pontos. Custo: 1 desenho, 1 textura de 512.

const REBOTE_ESPERA := 1.4
const REBOTE_QUIQUES := 3
const REBOTE_SALTO := 6.0
const REBOTE_FRACAO := 0.25
const REBOTE_VEL := 20.0
const CURA_ABAIXO := 0.4
const CURA_VIDA := 30.0
const CURA_ESPERA := 20.0
const COR_PONG := Color("#FF7FB8")

var rebotes_dados := 0
var acertos_rebote := 0
var curas_dadas := 0
var _t_rebote := 1.0
var _t_cura := 3.0
var _bolas: Array = []  # {"no", "alvo", "acertados", "dano"}
static var _malha_bola: SphereMesh
static var _mat_bola: StandardMaterial3D


func _init() -> void:
	arquivo = "pong"
	perto = PERTO + 1.1


func _lutar(delta: float) -> void:
	if horda == null or horda.pausada:
		return
	_mover_bolas(delta)
	if is_instance_valid(_alvo) and _braco > 0.2:
		_virar_para(_alvo.global_position, delta * 14.0)
	_t_rebote -= delta
	if _t_rebote <= 0.0:
		_t_rebote = 0.25
		var z := _mais_perto()
		if z:
			_jogar_bola(z)
			_t_rebote = REBOTE_ESPERA
	_t_cura -= delta
	if _t_cura <= 0.0:
		_t_cura = 0.5
		if horda.vida_jogador > 0.0 and horda.vida_jogador < horda.vida_max * CURA_ABAIXO and horda._caido <= 0.0:
			curar()
			_t_cura = CURA_ESPERA


func _jogar_bola(z: Zumbi) -> void:
	_alvo = z
	_braco = 1.0
	rebotes_dados += 1
	if _malha_bola == null:
		_malha_bola = SphereMesh.new()
		_malha_bola.radius = 0.15
		_malha_bola.height = 0.3
		_malha_bola.radial_segments = 8
		_malha_bola.rings = 4
		_mat_bola = StandardMaterial3D.new()
		_mat_bola.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_bola.albedo_color = COR_PONG
	var no := MeshInstance3D.new()
	no.mesh = _malha_bola
	no.material_override = _mat_bola
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(no)
	var dir := (z.centro() - _peito()).normalized()
	no.global_position = _peito() + Vector3.UP * 0.25 + dir * 0.45
	_bolas.append({"no": no, "alvo": z, "acertados": [], "dano": _dano_base() * REBOTE_FRACAO})
	_som("ping_tiro", 0.8)


func _mover_bolas(delta: float) -> void:
	for k in range(_bolas.size() - 1, -1, -1):
		var b: Dictionary = _bolas[k]
		var no: MeshInstance3D = b["no"]
		var z: Variant = b["alvo"]  # sem tipo: a criatura pode ter sumido da cena (começo de luta de chefe, queda do jogador)
		if not is_instance_valid(z) or z.morto:
			var outro := _proximo_quique(no.global_position, b["acertados"])
			if outro == null:
				no.queue_free()
				_bolas.remove_at(k)
				continue
			b["alvo"] = outro
			z = outro
		var para: Vector3 = z.centro() - no.global_position
		var passo := REBOTE_VEL * delta
		if para.length() > passo + 0.2:
			no.global_position += para.normalized() * passo
			continue
		z.levar_dano(float(b["dano"]))
		acertos_rebote += 1
		(b["acertados"] as Array).append(z)
		var prox: Zumbi = null
		if (b["acertados"] as Array).size() <= REBOTE_QUIQUES:
			prox = _proximo_quique(z.centro(), b["acertados"])
		if prox == null:
			no.queue_free()
			_bolas.remove_at(k)
		else:
			b["alvo"] = prox
			_som("ping_tiro", 1.25)


func _proximo_quique(de: Vector3, ja: Array) -> Zumbi:
	var melhor: Zumbi = null
	var melhor_d := REBOTE_SALTO
	for z in horda.vivos:
		if not is_instance_valid(z) or z.morto or z.escudo or ja.has(z):
			continue
		var d := de.distance_to(z.centro())
		if d < melhor_d:
			melhor = z
			melhor_d = d
	return melhor


## PONG!: cura o jogador (braços para cima, anel rosa nele).
func curar() -> void:
	_bracos_cima = 1.0
	curas_dadas += 1
	horda.curar(CURA_VIDA)
	_som("pulso", 0.75)
	var anel := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.8
	tor.outer_radius = 1.0
	tor.rings = 24
	tor.ring_segments = 4
	anel.mesh = tor
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = COR_PONG
	anel.material_override = m
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(anel)
	anel.global_position = jogador.global_position + Vector3.UP * 0.12
	anel.scale = Vector3(1.6, 1.0, 1.6)
	var tw := anel.create_tween().set_parallel(true)
	tw.tween_property(anel, "scale", Vector3(0.3, 1.0, 0.3), 0.5).set_ease(Tween.EASE_IN)
	tw.tween_property(anel, "position:y", anel.position.y + 1.4, 0.5)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.25).set_delay(0.35)
	tw.chain().tween_callback(anel.queue_free)
	var rotulo := Label3D.new()
	rotulo.text = "PONG!"
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.font_size = 72
	rotulo.outline_size = 14
	rotulo.pixel_size = 0.006
	rotulo.modulate = COR_PONG
	rotulo.outline_modulate = Color("#211C2B")
	add_child(rotulo)
	rotulo.position = Vector3.UP * 2.0 * ALTURA
	var tw2 := rotulo.create_tween()
	tw2.tween_property(rotulo, "position:y", rotulo.position.y + 0.6, 0.9)
	tw2.parallel().tween_property(rotulo, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw2.tween_callback(rotulo.queue_free)


func _exit_tree() -> void:
	super._exit_tree()
	for b in _bolas:
		if is_instance_valid(b["no"]):
			(b["no"] as Node).queue_free()
	_bolas.clear()
