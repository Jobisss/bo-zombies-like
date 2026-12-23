class_name GotasSangue
extends MultiMeshInstance3D
## Gotas que a Katana Fibra do 2º turbo bebe: saem de quem foi cortado, abrem em leque e voam para a
## lâmina. Só enfeite (a cura é da MecanicasTurbo). Todas num desenho só; passando do limite, as mais
## velhas dão lugar às novas.

const LIMITE := 48
const POR_CORTE := 5
const DURACAO := 0.42
const RAIO := 0.034

static var _malha: SphereMesh
static var _tinta: StandardMaterial3D

var _de := PackedVector3Array()
var _ate := PackedVector3Array()
var _desvio := PackedVector3Array()
var _t := PackedFloat32Array()  # tempo de cada gota; negativo = ainda não saiu, >= DURACAO = parada
var _proxima := 0


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as gotas voam longe da origem: sem isto a câmera deixaria de desenhar
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	_preparar()
	material_override = _tinta
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _malha
	multimesh.instance_count = LIMITE
	_de.resize(LIMITE)
	_ate.resize(LIMITE)
	_desvio.resize(LIMITE)
	_t.resize(LIMITE)
	_t.fill(DURACAO)
	for i in LIMITE:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	visible = false
	set_process(false)


static func _preparar() -> void:
	if _malha == null:
		_malha = SphereMesh.new()
		_malha.radius = RAIO
		_malha.height = RAIO * 2.0
		_malha.radial_segments = 6
		_malha.rings = 3
		_tinta = StandardMaterial3D.new()
		_tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tinta.albedo_color = Color("#F0283F")


## Uma gota parada, para a placa de vídeo já conhecer a pintura (VisualTurbo.aquecer).
static func amostra() -> MultiMeshInstance3D:
	_preparar()
	var m := MultiMeshInstance3D.new()
	m.material_override = _tinta
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = _malha
	m.multimesh.instance_count = 1
	m.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	return m


func soltar(de: Vector3, ate: Vector3) -> void:
	for k in POR_CORTE:
		var i := _proxima
		_proxima = (_proxima + 1) % LIMITE
		_de[i] = de + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.3), randf_range(-0.2, 0.2))
		_ate[i] = ate
		_desvio[i] = Vector3(randf_range(-0.6, 0.6), randf_range(0.1, 0.7), randf_range(-0.6, 0.6))
		_t[i] = -0.03 * k
	visible = true
	set_process(true)


func _process(dt: float) -> void:
	var viva := false
	for i in LIMITE:
		if _t[i] >= DURACAO:
			continue
		_t[i] += dt
		var base := Basis.from_scale(Vector3.ZERO)
		var k := clampf(_t[i] / DURACAO, 0.0, 1.0)
		var p := _lugar(i, k)
		if _t[i] < DURACAO:
			viva = true
			var rumo := _lugar(i, k + 0.05) - p
			if rumo.length_squared() > 1e-6 and absf(rumo.normalized().y) < 0.98:
				# estica no rumo do voo e encolhe ao entrar na lâmina
				var tam := smoothstep(0.0, 0.12, k) * lerpf(1.0, 0.45, k)
				base = Basis.looking_at(rumo) * Basis.from_scale(Vector3(tam, tam, tam * (1.2 + k * 1.6)))
		multimesh.set_instance_transform(i, Transform3D(base, p))
	visible = viva
	set_process(viva)


func _lugar(i: int, k: float) -> Vector3:
	# devagar no começo, puxada no fim
	return _de[i].lerp(_ate[i], k * k) + _desvio[i] * sin(minf(k, 1.0) * PI)
