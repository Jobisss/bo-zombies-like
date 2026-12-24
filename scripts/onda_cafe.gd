class_name OndaCafe
extends Node3D
## Onda de Café, o especial (G) da Xícara Escaldante: uma parede de café com espuma que corre pelo chão
## e leva todo mundo. Só visual: quem bate é o EspeciaisArmas. Um desenho opaco e as gotas da crista.

const LARGURA := 4.6
const GOTAS := 14

static var _malha: ArrayMesh

var _de: Vector3
var _ate: Vector3
var _dura: float
var _t := 0.0
var _onda: MeshInstance3D
var _gotas: MultiMeshInstance3D


func _init(de := Vector3.ZERO, ate := Vector3.FORWARD, dura := 1.0) -> void:
	_de = de
	_ate = ate
	_dura = maxf(dura, 0.1)
	_onda = MeshInstance3D.new()
	_onda.mesh = malha()
	_onda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_onda)
	_gotas = ModeloCafeteira.criar_particulas(GOTAS)
	add_child(_gotas)


func _ready() -> void:
	top_level = true
	global_transform = Transform3D(Basis.looking_at(_ate - _de, Vector3.UP) if _de.distance_to(_ate) > 0.05 else Basis.IDENTITY, _de)
	_mexer()


func _process(dt: float) -> void:
	_t += dt
	if _t >= _dura + 0.25:
		queue_free()
		return
	_mexer()


func _mexer() -> void:
	var k := minf(_t / _dura, 1.0)
	global_position = _de.lerp(_ate, k)
	# sobe na saída, quebra no fim e balança no caminho
	var alto := smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.0, 0.25, _t - _dura)) * (1.0 + 0.07 * sin(_t * 16.0))
	_onda.scale = Vector3(0.55 + 0.45 * smoothstep(0.0, 0.3, k), maxf(alto, 0.02), 1.0 + 0.10 * sin(_t * 11.0))
	for i in GOTAS:
		var s := EfeitoCafe._sorte(i + 11.0)
		var fase := fposmod(_t * 2.2 + s, 1.0)
		var pos := Vector3((float(i) / (GOTAS - 1) - 0.5) * LARGURA, (1.05 + 0.75 * sin(fase * PI)) * alto, -0.45 - fase * 0.7)
		ModeloCafeteira.particula(_gotas.multimesh, i, pos, Vector3.ONE * (0.05 + 0.05 * s) * alto, ModeloCafeteira.CAFE if i % 3 else Color("#FFF0D8"))
	_gotas.multimesh.visible_instance_count = GOTAS


## Perfil da onda (frente = -Z): costas em rampa, crista enrolada com espuma e barriga escura.
static func malha() -> ArrayMesh:
	if _malha:
		return _malha
	const PASSOS := 18
	# [z, y, cor da faixa que começa aqui]
	var perfil := [
		[1.50, 0.0, Color("#5A2418")], [0.80, 0.34, Color("#753323")], [0.25, 0.80, Color("#9A4C2C")], [-0.10, 1.08, Color("#FFF0D8")],
		[-0.42, 1.16, Color("#FFF0D8")], [-0.72, 1.00, Color("#E9C191")], [-0.74, 0.80, Color("#4A1C14")], [-0.42, 0.72, Color("#3B1510")],
		[-0.28, 0.42, Color("#5A2418")], [-0.52, 0.0, Color("#5A2418")],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ponto := func(i: int, j: int) -> Vector3:
		var u := float(i) / PASSOS * 2.0 - 1.0
		# as pontas ficam para trás e mais baixas; a crista ondula
		var curva := 1.0 - 0.62 * pow(absf(u), 2.6)
		var gomo := 1.0 + 0.09 * sin(u * 9.5 + 0.6)
		return Vector3(u * LARGURA * 0.5, float(perfil[j][1]) * curva * gomo, float(perfil[j][0]) + 0.75 * u * u)
	for i in PASSOS:
		for j in perfil.size() - 1:
			st.set_color(perfil[j][2])
			var v := [ponto.call(i, j), ponto.call(i + 1, j), ponto.call(i + 1, j + 1), ponto.call(i, j + 1)]
			for k in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(v[k])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malha = st.commit()
	_malha.surface_set_material(0, mat)
	return _malha


static func amostra() -> Node3D:
	var no := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = malha()
	no.add_child(mi)
	return no
