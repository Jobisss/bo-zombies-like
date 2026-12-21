class_name Boneco
extends Node3D
## Alvo de treino chibi com placas acolchoadas e marca no centro do corpo.
## Tem cabeça (dano x2) e corpo. Cai quando zera a vida e levanta de novo em 2 s.

## Só se mexe e leva dano no modo de teste (no Montador fica parado).
static var ativos := false

const VIDA_MAX := 150.0
const TEMPO_REVIVER := 2.0
const VERDE := Color("#82AA82")
const ESPUMA := Color("#3E444C")
const ALVO_PARADO := Color("#83B3D1")
const ALVO_MOVEL := Color("#A890C7")

var movel := false
var vida := VIDA_MAX
var morto := false

var _pivo: Node3D
var _mat: StandardMaterial3D
var _etiqueta: Label3D
var _corpos: Array[StaticBody3D] = []
var _t := 0.0
var _flash := 0.0
var _flinch := 0.0
var _com_colisao := true


func _init(p_movel: bool = false, com_colisao: bool = true) -> void:
	movel = p_movel
	_com_colisao = com_colisao
	name = "boneco"
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = VERDE
	_mat.roughness = 1.0
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_mat.emission_enabled = true
	_mat.emission = Color(1, 1, 1)
	_mat.emission_energy_multiplier = 0.0

	_pivo = Node3D.new()
	add_child(_pivo)
	var escuro := Catalogo.material(ESPUMA)
	var tinta := Catalogo.material(ALVO_MOVEL if movel else ALVO_PARADO)
	var centro_alvo := Catalogo.material(Color("#EDE2CB"))
	# Base pesada e apoios curtos para o alvo ficar em pé.
	for lado in [-1.0, 1.0]:
		_bloco(Vector3(0.29, 0.105, 0.43), Vector3(0.18 * lado, 0.0525, 0.02), escuro)
		_parte(_cilindro(0.27, 0.44), Vector3(0.18 * lado, 0.29, 0), _mat)
		_bloco(Vector3(0.13, 0.12, 0.03), Vector3(0.18 * lado, 0.27, 0.13), tinta)
	# O acolchoamento enquadra a área de pontuação em azul (parado) ou lilás (móvel).
	_parte(_cilindro(0.52, 0.14), Vector3(0, 0.54, 0), escuro)
	_parte(_cilindro(0.47, 0.48), Vector3(0, 0.81, 0), _mat)
	for lado in [-1.0, 1.0]:
		_bloco(Vector3(0.16, 0.15, 0.245), Vector3(0.27 * lado, 0.955, 0.015),
			escuro, Vector3(0, 0, -lado * 0.25))
	var lados := 4 if movel else 8
	var frente := Vector3(PI * 0.5, 0, 0)
	_parte(_cilindro(0.32, 0.024, lados), Vector3(0, 0.80, 0.227), escuro, frente)
	_parte(_cilindro(0.245, 0.008, lados), Vector3(0, 0.80, 0.241), tinta, frente)
	_parte(_cilindro(0.086, 0.005, lados), Vector3(0, 0.80, 0.247), centro_alvo, frente)

	# Couraça da cabeça com aro faceteado.
	var esfera := SphereMesh.new()
	esfera.radius = 0.36
	esfera.height = 0.72
	esfera.radial_segments = 10
	esfera.rings = 4
	_parte(esfera, Vector3(0, 1.38, 0), _mat)
	var aro := _cilindro(0.57, 0.10)
	aro.top_radius = 0.232
	_parte(aro, Vector3(0, 1.62, 0), tinta)
	for lado in [-1.0, 1.0]:
		_bloco(Vector3(0.08, 0.10, 0.03), Vector3(0.12 * lado, 1.42, 0.333), escuro)

	_etiqueta = Label3D.new()
	_etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiqueta.pixel_size = 0.005
	_etiqueta.font_size = 48
	_etiqueta.outline_size = 10
	_etiqueta.position = Vector3(0, 2.0, 0)
	_etiqueta.no_depth_test = false
	_pivo.add_child(_etiqueta)
	_atualizar_etiqueta()

	if com_colisao:
		_corpos.append(_corpo("corpo", _caixa(Vector3(0.8, 1.05, 0.5)), Vector3(0, 0.525, 0)))
		var s := SphereShape3D.new()
		s.radius = 0.36
		_corpos.append(_corpo("cabeca", s, Vector3(0, 1.38, 0)))


func _ready() -> void:
	if _com_colisao:
		add_to_group("bonecos")


func _cilindro(d: float, h: float, lados := 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = d * 0.5
	m.bottom_radius = d * 0.5
	m.height = h
	m.radial_segments = lados
	m.rings = 0
	return m


func _caixa(t: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = t
	return b


func _bloco(tamanho: Vector3, pos: Vector3, mat: Material, giro := Vector3.ZERO) -> void:
	var m := BoxMesh.new()
	m.size = tamanho
	_parte(m, pos, mat, giro)


func _parte(malha: Mesh, pos: Vector3, mat: Material, giro := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.position = pos
	mi.rotation = giro
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivo.add_child(mi)


func _corpo(parte: String, forma: Shape3D, pos: Vector3) -> StaticBody3D:
	var c := StaticBody3D.new()
	c.set_meta("boneco", self)
	c.set_meta("parte", parte)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = pos
	c.add_child(cs)
	_pivo.add_child(c)
	return c


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		_mat.emission_energy_multiplier = 1.2 if _flash > 0.0 else 0.0
	if _flinch > 0.0:
		_flinch = move_toward(_flinch, 0.0, delta * 2.5)
		if not morto:
			_pivo.rotation.x = -_flinch
	if ativos and movel and not morto:
		_t += delta
		_pivo.position.x = sin(_t * 1.1) * 2.0
	elif not ativos:
		_pivo.position.x = 0.0


## Devolve true se este dano matou.
func levar_dano(valor: float) -> bool:
	if morto or not ativos:
		return false
	vida -= valor
	_flash = 0.07
	_mat.emission_energy_multiplier = 1.2
	_flinch = minf(_flinch + 0.12 + valor * 0.0015, 0.45)
	if vida <= 0.0:
		_morrer()
		return true
	_atualizar_etiqueta()
	return false


func _morrer() -> void:
	morto = true
	vida = 0.0
	_atualizar_etiqueta()
	for c in _corpos:
		c.process_mode = Node.PROCESS_MODE_DISABLED
		for f in c.get_children():
			if f is CollisionShape3D:  # o cursor do Mouse Bumerangue fica pendurado aqui
				f.disabled = true
	var tw := create_tween()
	tw.tween_property(_pivo, "rotation:x", -PI / 2.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_interval(TEMPO_REVIVER)
	tw.tween_property(_pivo, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_reviver)


func _reviver() -> void:
	morto = false
	vida = VIDA_MAX
	_flinch = 0.0
	for c in _corpos:
		c.process_mode = Node.PROCESS_MODE_INHERIT
		for f in c.get_children():
			if f is CollisionShape3D:  # o cursor do Mouse Bumerangue fica pendurado aqui
				f.disabled = false
	_atualizar_etiqueta()


func _atualizar_etiqueta() -> void:
	_etiqueta.text = "%d" % ceili(vida)
	var r := vida / VIDA_MAX
	_etiqueta.modulate = Color(1, 1, 1).lerp(Color("#E8505B"), 1.0 - r)


func corpos_rids() -> Array[RID]:
	var l: Array[RID] = []
	for c in _corpos:
		l.append(c.get_rid())
	return l


func centro() -> Vector3:
	return _pivo.global_position + Vector3(0, 0.9, 0)
