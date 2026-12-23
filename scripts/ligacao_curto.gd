class_name LigacaoCurto
extends Node3D
## O dono da partida decide quem está protegido e quanto resta do escudo.
## Cada PC anima o cabo entre as duas criaturas nas posições que vê.

const ALCANCE := 5.5
const CAUDA := 7
const CIANO := Color("#3ef6ff")
const Osso := ModeloZumbi.Osso

var z: Zumbi
var aliado: Zumbi
var carga := 0.0
var cabo := StaticBody3D.new()
var _forma := BoxShape3D.new()
var _fio: MeshInstance3D
var _plugue: MeshInstance3D
var _pulso: MeshInstance3D
var _bolha: MeshInstance3D
var _som := AudioStreamPlayer3D.new()
var _rever := 0.0
var _impacto := 0.0
var _recuo := 0.0
var _fim := Vector3.ZERO
static var _trama: Shader


func _init(criatura: Zumbi) -> void:
	z = criatura
	name = "LigacaoCurto"
	cabo.collision_mask = 0
	cabo.collision_layer = 0
	cabo.set_meta("boneco", z)
	cabo.set_meta("parte", "cabo")
	add_child(cabo)
	var cs := CollisionShape3D.new()
	cs.shape = _forma
	cabo.add_child(cs)
	var ponta := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 0.16
	ponta.shape = esfera
	cabo.add_child(ponta)
	_fio = _caixa(CIANO)
	_plugue = _caixa(Color("#99ffff"))
	var aro := TorusMesh.new()
	aro.inner_radius = .105
	aro.outer_radius = .116
	aro.rings = 20
	aro.ring_segments = 6
	_plugue.mesh = aro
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
void fragment(){
	vec2 p = UV * vec2(18.0, 10.3923);
	vec2 passo = vec2(1.0, 1.73205);
	vec2 a = mod(p, passo) - passo * 0.5;
	vec2 b = mod(p + passo * 0.5, passo) - passo * 0.5;
	vec2 q = abs(dot(a,a) < dot(b,b) ? a : b);
	float d = max(q.x, dot(q, vec2(0.5, 0.866025)));
	float rede = smoothstep(0.445, 0.495, d);
	float brilho = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	ALBEDO = mix(vec3(0.02, 0.83, 1.0), vec3(0.9, 1.0, 1.0), golpe);
	ALPHA = 0.06 + 0.38 * rede + 0.28 * brilho + 0.22 * golpe;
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
	return z._esq.global_transform * (z._esq.get_bone_global_pose(CAUDA) * Vector3(.36, .31, -.45))


func _livre(outro: Zumbi) -> bool:
	var q := PhysicsRayQueryParameters3D.create(_origem(), outro.centro(), 1 | Interativos.CAMADA_PORTA | Zumbi.mascara_extra)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _escolher() -> Zumbi:
	var melhor: Zumbi
	var menor := INF
	for outro: Zumbi in z.horda.vivos:
		if not is_instance_valid(outro) or outro.morto or outro._nascendo > 0.0 or outro.is_queued_for_deletion():
			continue
		if outro.conexao or outro.escudo or outro.has_node("Chefe") or is_instance_valid(outro.protetor):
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
	if z.morto or z.so_visual or not is_instance_valid(z.horda) or z.horda.pausada:
		return
	if not (z is ZumbiRemoto):
		_rever -= delta
		if _rever <= 0.0:
			_rever = 0.20
			if is_instance_valid(aliado):
				if aliado.morto or aliado.is_queued_for_deletion() or aliado.has_node("Chefe") or z.global_position.distance_to(aliado.global_position) > ALCANCE + 0.6 or not _livre(aliado):
					desligar(true)
			elif carga > 0.0:
				desligar(false)
			elif z._nascendo <= 0.0 and z._atordoado <= 0.0 and z.na_janela == Vector3.INF:
				var parceiro := _escolher()
				if parceiro:
					_ligar(parceiro, clampf(z.vida_max * 0.65, 50.0, 220.0))
					_avisar(false)
	if visible:
		_desenhar(delta)


func _ligar(outro: Zumbi, valor: float) -> void:
	aliado = outro
	aliado.protetor = self
	carga = valor
	_recuo = 0.0
	_impacto = 0.0
	_som.pitch_scale = 1.25
	_som.play()
	show()
	_desenhar(0.0)
	cabo.collision_layer = Zumbi.CAMADA_ACERTO


func absorver(valor: float) -> void:
	if valor <= 0.0 or not is_instance_valid(aliado):
		return
	_impacto = 0.22
	if aliado is ZumbiRemoto:
		var copia := aliado as ZumbiRemoto
		copia.partida.golpe(copia.id, {"escudo_curto": valor})
		return
	if valor >= carga:
		desligar(true)
	else:
		carga -= valor
		_avisar(false)


func acertar_cabo() -> void:
	if not is_instance_valid(aliado):
		return
	if z is ZumbiRemoto:
		var copia := z as ZumbiRemoto
		copia.partida.golpe(copia.id, {"cabo": true})
	else:
		desligar(true)


func desligar(tropecar: bool) -> void:
	if carga <= 0.0 and not is_instance_valid(aliado):
		return
	if is_instance_valid(aliado):
		aliado.protetor = null
		if tropecar:
			for um: Zumbi in [aliado, z]:
				um._atordoado = maxf(um._atordoado, 0.95)
				um._ataque = -1.0
				um._flinch = 0.65
	aliado = null
	carga = 0.0
	_rever = 4.0
	cabo.collision_layer = 0
	_bolha.hide()
	_recuo = 0.18
	_som.pitch_scale = 0.68
	_som.play()
	if z.morto or not z.is_inside_tree():
		hide()
	_avisar(tropecar)


func _exit_tree() -> void:
	if is_instance_valid(aliado) and aliado.protetor == self:
		aliado.protetor = null


func _avisar(tropecar: bool) -> void:
	var h := z.horda as HordaRede
	if h and h.dono and z.has_meta("id_rede"):
		var id := int(aliado.get_meta("id_rede")) if aliado else 0
		h.partida.golpe_chefe(z.get_meta("id_rede"), "curto", Vector3(id, carga, float(tropecar)))


func de_longe(v: Vector3) -> void:
	if v.x == 0.0:
		desligar(v.z > 0.0)
		return
	var outro: Zumbi = (z.horda as HordaRede).zumbis.get(int(v.x))
	if not is_instance_valid(outro) or outro.morto or z.morto:
		return
	if aliado == outro:
		carga = v.y
		_impacto = 0.22
	else:
		_ligar(outro, v.y)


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
		_recuo -= delta
		if _recuo <= 0.0:
			hide()
			return
		ate = de.lerp(_fim, _recuo / 0.18)
	var meio := de.lerp(ate, 0.5)
	var d := maxf(de.distance_to(ate), 0.01)
	var dir := de.direction_to(ate)
	var base := Basis.IDENTITY
	if dir.length_squared() > 0.5:
		base = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	_fio.global_transform = Transform3D(base.scaled_local(Vector3(.035, .035, d)), meio)
	_plugue.global_transform = Transform3D(z._esq.global_basis * z._esq.get_bone_global_pose(CAUDA).basis * Basis(Vector3.RIGHT, 1.06), de)
	_pulso.visible = _impacto > 0.0 and _recuo <= 0.0
	_pulso.global_transform = Transform3D(base.scaled_local(Vector3(.095, .095, .15)), de.lerp(ate, _impacto / .22))
	cabo.global_transform = Transform3D(base, de)
	_forma.size = Vector3(.14, .14, d)
	(cabo.get_child(0) as CollisionShape3D).position.z = -d * .5


## Fica um passo atrás do parceiro, deixando espaço para o jogador acertar o cabo.
func acompanhar(dir: Vector3, alvo: Vector3) -> Vector3:
	if not is_instance_valid(aliado) or z._preso > .35:
		return dir
	var frente := (aliado.global_position - alvo) * Vector3(1, 0, 1)
	var lugar := aliado.global_position + frente.normalized().rotated(Vector3.UP, .55) * 1.55
	var passo := (lugar - z.global_position) * Vector3(1, 0, 1)
	return passo.limit_length(1.0) if passo.length() > .25 else Vector3.ZERO


func animar(anda: float, s: float) -> void:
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
