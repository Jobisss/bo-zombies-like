class_name PacoteNo
extends StaticBody3D
## Pacote perdido do Nó Fantasma: caixinha laranja que persegue o jogador devagar, sem fazer curva
## fechada. Dá para derrubar com qualquer arma (tem a mesma "cara" do Boneco para o Atirador: grupo
## "bonecos", meta "boneco"/"parte", levar_dano, centro, corpos_rids); derrubado, devolve um pouco
## de vida. Some ao bater em parede ou barreira. 1 desenho cada.

signal derrubado
signal explodiu(acertou: bool)

const VEL := 4.0
const GIRO := 1.9  # rad/s: correr de lado ganha dele
const TEMPO := 8.0
const PERTO := 0.75
const RAIO := 0.3

var vida := 60.0
var vida_max := 60.0
var morto := false
var alvo: Node3D
var dir := Vector3.FORWARD
var _t := 0.0

static var _malha: Mesh
static var _mat: StandardMaterial3D


func _init(p_vida: float = 60.0) -> void:
	name = "PacoteNo"
	vida = p_vida
	vida_max = p_vida
	collision_layer = Zumbi.CAMADA_ACERTO
	collision_mask = 0
	set_meta("boneco", self)
	set_meta("parte", "corpo")
	var cs := CollisionShape3D.new()
	var esf := SphereShape3D.new()
	esf.radius = RAIO + 0.12  # um pouco maior que o desenho: acertar em movimento é difícil
	cs.shape = esf
	add_child(cs)
	if _malha == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		Chefes._caixa(st, Vector3.ZERO, Vector3(0.44, 0.34, 0.44), Color("#F2A65A"))
		Chefes._caixa(st, Vector3.ZERO, Vector3(0.45, 0.35, 0.1), Color("#F6EBDD"))
		Chefes._caixa(st, Vector3.ZERO, Vector3(0.1, 0.352, 0.45), Color("#FF5A6A"))
		_malha = st.commit()
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.vertex_color_use_as_albedo = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = _malha
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _ready() -> void:
	add_to_group("bonecos")


func _physics_process(delta: float) -> void:
	if morto:
		return
	_t += delta
	rotation.y += delta * 5.0
	rotation.x = sin(_t * 6.0) * 0.3
	if not is_instance_valid(alvo) or _t > TEMPO:
		_sumir(false)
		return
	var peito := alvo.global_position + Vector3.UP * 0.9
	var falta := peito - global_position
	if falta.length() < PERTO:
		_sumir(true)
		return
	var quer := falta.normalized()
	var ang := dir.angle_to(quer)
	if ang > 0.001:
		dir = dir.slerp(quer, minf(GIRO * delta / ang, 1.0)).normalized()
	var passo := dir * VEL * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + passo + dir * RAIO, 1)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		_sumir(false)
		return
	global_position += passo


func levar_dano(valor: float) -> bool:
	if morto:
		return false
	vida -= valor
	if vida > 0.0:
		return false
	morto = true
	derrubado.emit()
	queue_free()
	return true


func centro() -> Vector3:
	return global_position


func corpos_rids() -> Array[RID]:
	return [get_rid()]


func _sumir(acertou: bool) -> void:
	morto = true
	explodiu.emit(acertou)
	queue_free()
