class_name ModeloDroneEntrega
extends Node3D

const LARANJA := Color("#FF8C49")
const VERDE := Color("#B8F474")
const PEGA := Vector3(0.018, -0.334, 0.057)
const PONTA := Vector3(0, -0.348, -0.156)
const MOTORES := [
	Vector3(-0.220, 0.015, -0.175), Vector3(0.220, 0.015, -0.175),
	Vector3(-0.220, 0.015, 0.175), Vector3(0.220, 0.015, 0.175),
]
const DIVISOES := 16

static var _casco_mesh: ArrayMesh
static var _helice_mesh: ArrayMesh
static var _tampa_mesh: ArrayMesh
static var _canhao_mesh: ArrayMesh
static var _luz_mesh: ArrayMesh
static var _pintura: StandardMaterial3D
static var _mat_helices: StandardMaterial3D

var _helices: MultiMesh
var _anel: MultiMesh
var _tampa: Node3D
var _canhao: MeshInstance3D
var _luz: MeshInstance3D
var _mat_luz: StandardMaterial3D
var _fase := 0.0
var _abertura := 0.0


static func criar(animar_vitrine := false) -> ModeloDroneEntrega:
	_preparar_malhas()
	var n := ModeloDroneEntrega.new()
	n._montar()
	n.set_process(animar_vitrine)
	return n


func _montar() -> void:
	_instancia("Casco", _casco_mesh, self)
	_tampa = Node3D.new()
	_tampa.name = "Alcapao"
	_tampa.position = Vector3(0, -0.296, 0.095)
	add_child(_tampa)
	_instancia("Tampa", _tampa_mesh, _tampa)
	_canhao = _instancia("Canhao", _canhao_mesh, self)
	_canhao.position = Vector3(0, -0.25, -0.045)
	_canhao.hide()
	_luz = _instancia("LuzDeEstado", _luz_mesh, self)
	_mat_luz = _material(Color("#F8D37A"), true)
	_luz.material_override = _mat_luz
	_helices = _lote("Helices", _helice_mesh, MOTORES.size(), _mat_helices)
	var intervalo := QuadMesh.new()
	intervalo.size = Vector2(0.038, 0.014)
	_anel = _lote("Bateria", intervalo, DIVISOES, _material(VERDE, true))
	for i in DIVISOES:
		var ang := TAU * i / DIVISOES
		var rot := Basis(Vector3.UP, ang)
		_anel.set_instance_transform(i, Transform3D(rot * Basis(Vector3.RIGHT, -PI * 0.5), rot * Vector3(0, 0.024, 0.184)))
	for lado: float in [-1.0, 1.0]:
		var marca := Label3D.new()
		marca.name = "MarcaDaCaixa"
		marca.text = "BR\nCONNECT"
		marca.font_size = 38
		marca.outline_size = 0
		marca.pixel_size = 0.00086
		marca.line_spacing = -5.0
		marca.modulate = Color("#9E461F")
		marca.position = Vector3(0, -0.235, lado * 0.102)
		marca.rotation.y = PI if lado < 0.0 else 0.0
		add_child(marca)
	atualizar(0.0, 1.0, false, false)


func _process(delta: float) -> void:
	atualizar(delta, 1.0, false, false)


func atualizar(delta: float, bateria: float, voando: bool, cacando: bool) -> void:
	_fase = fposmod(_fase + delta * (35.0 if voando else 3.6), TAU)
	for i in MOTORES.size():
		var giro := Basis(Vector3.UP, _fase * (1.0 if i == 0 or i == 3 else -1.0) + i * 0.61)
		_helices.set_instance_transform(i, Transform3D(giro, MOTORES[i] + Vector3.UP * 0.068))
	_anel.visible_instance_count = clampi(ceili(bateria * DIVISOES), 0, DIVISOES)
	_mat_luz.albedo_color = VERDE if cacando else Color("#F8D37A")
	_abertura = move_toward(_abertura, 1.0 if cacando else 0.0, delta * 6.4)
	_tampa.rotation.x = -1.06 * _abertura
	_canhao.position.y = lerpf(-0.250, -0.348, _abertura)
	_canhao.visible = _abertura > 0.2


func mirar(ponto: Vector3) -> void:
	var dir := to_local(ponto) - _canhao.position
	_canhao.rotation.x = clampf(atan2(dir.y, -dir.z), -0.65, 0.45)


func ponta() -> Vector3:
	return _canhao.to_global(Vector3(0, 0, -0.111)) if _canhao.visible else to_global(PONTA)


func _instancia(nome: String, mesh: Mesh, pai: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = _pintura
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _lote(nome: String, mesh: Mesh, conta: int, mat: Material) -> MultiMesh:
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = conta
	mi.multimesh = mm
	mi.material_override = mat
	add_child(mi)
	return mm


static func _material(cor: Color, luz := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.84
	if luz:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if cor.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func _torno_vertical(st: SurfaceTool, centro: Vector3, aneis: Array, cores: Array[Color], lados: int) -> void:
	var torneado := SurfaceTool.new()
	torneado.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in aneis.size() - 1:
		torneado.set_color(cores[i])
		ModeloEscopta._torno(torneado, Vector2.ZERO, [aneis[i], aneis[i + 1]], lados)
	st.append_from(torneado.commit(), 0, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), centro))


static func _preparar_malhas() -> void:
	if _casco_mesh:
		return
	_pintura = _material(Color.WHITE)
	_pintura.vertex_color_use_as_albedo = true
	_mat_helices = _material(Color(0.75, 0.86, 1.0, 0.65), true)
	var creme := Color("#FFF0E5")
	var branco := Color("#F7E5E2")
	var grafite := Color("#6E5C78")
	var papelao := Color("#E7AC74")
	var interior := Color("#8D5C4A")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_torno_vertical(st, Vector3.ZERO, [Vector2(0.132, 0.0), Vector2(0.124, 0.103),
		Vector2(0.082, 0.139), Vector2(0.033, 0.170), Vector2(-0.013, 0.171),
		Vector2(-0.066, 0.141), Vector2(-0.100, 0.089), Vector2(-0.101, 0.0)],
		[LARANJA, LARANJA, creme, grafite, branco, LARANJA, LARANJA], 14)
	for m: Vector3 in MOTORES:
		var dir := m.slide(Vector3.UP).normalized()
		var braco := SurfaceTool.new()
		braco.begin(Mesh.PRIMITIVE_TRIANGLES)
		braco.set_color(branco)
		ModeloEscopta._torno(braco, Vector2.ZERO, [Vector2(0.259, 0.029), Vector2(0.198, 0.031),
			Vector2(0.137, 0.035)], 6)
		st.append_from(braco.commit(), 0, Transform3D(Basis.looking_at(-dir), Vector3.UP * 0.012))
		_torno_vertical(st, m, [Vector2(0.058, 0.0), Vector2(0.058, 0.030),
			Vector2(0.045, 0.049), Vector2(-0.025, 0.048), Vector2(-0.041, 0.0)],
			[LARANJA, grafite, creme, LARANJA], 8)
	st.set_color(grafite)
	for x in [-0.114, 0.114]:
		ModeloEscopta._caixa(st, Vector3(0.024, 0.095, 0.063), Vector3(x, -0.137, 0))
	st.set_color(papelao)
	ModeloEscopta._caixa(st, Vector3(0.227, 0.034, 0.198), Vector3(0, -0.175, 0))
	for z in [-0.092, 0.092]:
		ModeloEscopta._caixa(st, Vector3(0.227, 0.107, 0.016), Vector3(0, -0.244, z))
	for x in [-0.107, 0.107]:
		ModeloEscopta._caixa(st, Vector3(0.013, 0.108, 0.170), Vector3(x, -0.244, 0))
	st.set_color(Color("#FAC58A"))
	ModeloEscopta._caixa(st, Vector3(0.032, 0.017, 0.013), Vector3(0, -0.192, 0.098))
	_casco_mesh = st.commit()

	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(papelao)
	ModeloEscopta._caixa(st, Vector3(0.223, 0.018, 0.192), Vector3(0, -0.002, -0.095))
	st.set_color(interior)
	ModeloEscopta._caixa(st, Vector3(0.174, 0.009, 0.147), Vector3(0, 0.009, -0.095))
	_tampa_mesh = st.commit()

	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var faixa := [[Vector2(0.045, 0.034), Vector2(0.016, 0.037), Vector2(-0.068, 0.033)],
			[Vector2(-0.068, 0.033), Vector2(-0.101, 0.029), Vector2(-0.110, 0.019)],
			[Vector2(-0.110, 0.019), Vector2(-0.110, 0.0)]]
		st.set_color(LARANJA if i < 2 else grafite)
		ModeloEscopta._torno(st, Vector2.ZERO, faixa[i], 9)
	_canhao_mesh = st.commit()

	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_torno_vertical(st, Vector3(0, 0.130, 0), [Vector2(0.035, 0.0), Vector2(0.027, 0.025),
		Vector2(0.006, 0.037), Vector2(0, 0.035)], [Color.WHITE, Color.WHITE, Color.WHITE], 8)
	_luz_mesh = st.commit()

	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lado in [-1.0, 1.0]:
		var centro := Vector3(0.061 * lado, 0.006, 0)
		for i in 8:
			var a := TAU * i / 8.0
			var b := TAU * (i + 1) / 8.0
			var p := centro + Vector3(0.063 * cos(a), 0.011 * sin(a), 0.031 * sin(a))
			var q := centro + Vector3(0.063 * cos(b), 0.011 * sin(b), 0.031 * sin(b))
			ModeloEscopta._tri_n(st, [centro, p, q], [Vector3.UP, Vector3.UP, Vector3.UP], Vector3.UP)
	_helice_mesh = st.commit()
