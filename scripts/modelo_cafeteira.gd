class_name ModeloCafeteira
extends Node3D
## Os mesmos modelos são usados na mão, no ar e na Caixa da Bitonet.

const CAFE := Color("#753323")
const CREME := Color("#FFF0D5")
const PAPELAO := Color("#BA8052")
const PONTA_BICO := Vector3(0.192, 0.097, 0.0)
const POS_CHALEIRA := Vector3(-0.57, -0.015, -0.025)
const PEGA_CHALEIRA := Vector3(-0.15, 0.034, 0.0)
const POS_COPO := Vector3(0.027, 0.038, -0.012)
const PEGA_COPO := Vector3(0.039, -0.073, 0.016)
const BOCA_COPO := Vector3(0, 0.09, 0)

static var _malha_chaleira: ArrayMesh
static var _malha_copo: ArrayMesh
static var _malha_logo: ArrayMesh
static var _mat_cores: StandardMaterial3D

var chaleira: MeshInstance3D
var copo: Node3D
var _fio: MeshInstance3D
var _vapor: MultiMeshInstance3D


func _ready() -> void:
	chaleira = criar_chaleira()
	chaleira.position = POS_CHALEIRA
	add_child(chaleira)
	copo = criar_copo()
	copo.position = POS_COPO
	copo.rotation.y = -0.46
	add_child(copo)
	_fio = _mi("CafeDaChaleira", cilindro(0.005, 1.0, 6, CAFE))
	_fio.hide()
	add_child(_fio)
	_vapor = criar_particulas(4)
	add_child(_vapor)


func animar(tempo: float, recarga: float, fracao: float, arremesso: float, desloc_copo: Vector3) -> void:
	copo.position = POS_COPO + desloc_copo
	copo.visible = arremesso <= 0.24
	var boca := copo.transform * BOCA_COPO
	var servir := smoothstep(0.05, 0.33, recarga) * (1.0 - smoothstep(0.77, 1.0, recarga))
	chaleira.rotation.z = -0.56 * servir
	chaleira.position = POS_CHALEIRA.lerp(boca + Vector3(-0.016, 0.12, 0)
		- chaleira.basis * PONTA_BICO, servir)
	localizar_liquido(copo, fracao)
	var bico := chaleira.transform * PONTA_BICO
	var fio_ativo := recarga > 0.34 and recarga < 0.78
	_fio.visible = fio_ativo
	if fio_ativo:
		var destino := boca - Vector3.UP * (1.0 - fracao) * 0.08
		var eixo := bico - destino
		_fio.transform = Transform3D(Basis(Quaternion(Vector3.UP, eixo.normalized())).scaled_local(
			Vector3(1, eixo.length(), 1)), bico.lerp(destino, 0.5))
	for i in 4:
		var fase := fposmod(tempo * 1.65 + i * 0.25, 1.0)
		var pos := bico + Vector3(sin(tempo * 3.0 + i) * fase * 0.025, 0.015 + fase * 0.125, -fase * 0.046)
		particula(_vapor.multimesh, i, pos, Vector3.ONE * (0.016 + 0.037 * fase), Color(1, 0.98, 0.94, 1.0 - fase))
	_vapor.multimesh.visible_instance_count = 4


static func criar_mostra() -> Node3D:
	var no := Node3D.new()
	var cha := criar_chaleira()
	cha.position = Vector3(-0.12, 0, -0.07)
	cha.rotation.y = 0.55
	no.add_child(cha)
	var xicara := criar_copo()
	xicara.position = Vector3(0.13, -0.035, 0.10)
	no.add_child(xicara)
	return no


static func criar_chaleira() -> MeshInstance3D:
	if _malha_chaleira == null:
		_malha_chaleira = _chaleira()
	return _mi("ChaleiraInox", _malha_chaleira)


static func criar_copo() -> Node3D:
	if _malha_copo == null:
		_montar_copo()
	var no := Node3D.new()
	no.name = "CopoAberto"
	no.add_child(_mi("Papel", _malha_copo))
	no.add_child(_mi("Bitonet", _malha_logo))
	var liquido := _mi("Liquido", cilindro(1.0, 0.004, 16, CAFE))
	no.add_child(liquido)
	localizar_liquido(no, 1.0)
	return no


static func localizar_liquido(no: Node3D, fracao: float) -> void:
	var liquido := no.get_node("Liquido") as MeshInstance3D
	liquido.visible = fracao > 0.01
	liquido.position.y = lerpf(-0.055, 0.081, fracao)
	var raio := lerpf(0.045, 0.065, fracao)
	liquido.scale = Vector3(raio, 1.0, raio)


static func cilindro(raio: float, altura: float, lados: int, cor: Color) -> CylinderMesh:
	var malha := CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = lados
	malha.rings = 0
	malha.material = Catalogo.material(cor)
	return malha


static func criar_particulas(capacidade: int) -> MultiMeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var malha := SphereMesh.new()
	malha.radial_segments = 6
	malha.rings = 2
	malha.material = mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = malha
	multi.instance_count = capacidade
	multi.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.multimesh = multi
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return no


static func particula(multi: MultiMesh, i: int, pos: Vector3, esc: Vector3, cor: Color) -> void:
	multi.set_instance_transform(i, Transform3D(Basis.from_scale(esc), pos))
	multi.set_instance_color(i, cor)


static func _mi(nome: String, malha: Mesh) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.name = nome
	no.mesh = malha
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return no


static func _inicio() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _fechar(st: SurfaceTool) -> ArrayMesh:
	if _mat_cores == null:
		_mat_cores = StandardMaterial3D.new()
		_mat_cores.vertex_color_use_as_albedo = true
		_mat_cores.vertex_color_is_srgb = true
		_mat_cores.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_mat_cores.roughness = 0.68
		_mat_cores.emission_enabled = true
		_mat_cores.emission = Color(0.4, 0.38, 0.38)
		_mat_cores.emission_energy_multiplier = 0.13
	var malha := st.commit()
	malha.surface_set_material(0, _mat_cores)
	return malha


static func _chaleira() -> ArrayMesh:
	var st := _inicio()
	var inox := Color("#BFC6CD")
	var claro := Color("#E0E4E8")
	var escuro := Color("#78848E")
	# Perfil em Y: anel do pé, bojo arredondado, separação da tampa e puxador.
	_perfil(st, [Vector2(-0.099, 0), Vector2(-0.099, 0.074), Vector2(-0.085, 0.082),
		Vector2(-0.079, 0.084), Vector2(-0.052, 0.110), Vector2(-0.011, 0.121),
		Vector2(0.041, 0.112), Vector2(0.081, 0.085), Vector2(0.086, 0.084), Vector2(0.093, 0.085),
		Vector2(0.119, 0.054), Vector2(0.128, 0.019), Vector2(0.138, 0.015),
		Vector2(0.148, 0.021), Vector2(0.168, 0.024), Vector2(0.183, 0.012), Vector2(0.186, 0)],
		[escuro, claro, escuro, inox, inox, claro, inox, escuro, claro, inox, claro,
			escuro, claro, inox, claro, claro], 16, 0.90)
	_tubo(st, [Vector3(-0.082, 0.070, 0), Vector3(-0.126, 0.091, 0),
		Vector3(-0.158, 0.072, 0), Vector3(-0.167, 0.035, 0), Vector3(-0.153, -0.003, 0),
		Vector3(-0.115, -0.035, 0), Vector3(-0.088, -0.033, 0)],
		[0.017, 0.019, 0.018, 0.017, 0.016, 0.016, 0.017], [inox, claro, inox, inox, escuro, inox], 8)
	_tubo(st, [Vector3(0.083, -0.028, 0), Vector3(0.131, -0.006, 0), Vector3(0.161, 0.027, 0),
		Vector3(0.174, 0.067, 0), Vector3(0.185, 0.090, 0), PONTA_BICO,
		PONTA_BICO + Vector3(0.0008, 0.0014, 0), PONTA_BICO - Vector3(0.007, 0.009, 0)],
		[0.039, 0.034, 0.028, 0.024, 0.021, 0.025, 0.017, 0.014],
		[inox, inox, claro, inox, Color("#C49A4F"), Color("#F2CC72"), escuro], 10)
	return _fechar(st)


static func _montar_copo() -> void:
	var st := _inicio()
	# O último anel volta para dentro até o fundo de papel. A boca fica vazada.
	_perfil(st, [Vector2(-0.086, 0), Vector2(-0.086, 0.045), Vector2(-0.075, 0.048),
		Vector2(-0.048, 0.050), Vector2(-0.043, 0.054), Vector2(0.033, 0.064), Vector2(0.040, 0.061),
		Vector2(0.080, 0.067), Vector2(0.084, 0.072), Vector2(0.091, 0.071), Vector2(0.092, 0.065),
		Vector2(0.081, 0.064), Vector2(-0.070, 0.044), Vector2(-0.070, 0)],
		[CREME.darkened(0.30), CREME, CREME, PAPELAO.darkened(0.3), PAPELAO, PAPELAO.darkened(0.25),
			CREME, CREME.darkened(0.12), CREME, CREME.lightened(0.2), CREME, CREME.darkened(0.24),
			CREME.darkened(0.29)], 16)
	_malha_copo = _fechar(st)
	var placa := _inicio()
	# A arte acompanha a curvatura da faixa para ficar legível de três quartos.
	for i in 4:
		var u := float(i) / 4.0
		var v := float(i + 1) / 4.0
		var a := lerpf(-0.79, 0.79, u)
		var b := lerpf(-0.79, 0.79, v)
		var vs := [Vector3(sin(a) * 0.066, 0.031, cos(a) * 0.066),
			Vector3(sin(b) * 0.066, 0.031, cos(b) * 0.066),
			Vector3(sin(b) * 0.057, -0.041, cos(b) * 0.057),
			Vector3(sin(a) * 0.057, -0.041, cos(a) * 0.057)]
		var uv := [Vector2(u, 0.34), Vector2(v, 0.34), Vector2(v, 0.80), Vector2(u, 0.80)]
		for j in [0, 1, 2, 0, 2, 3]:
			placa.set_uv(uv[j])
			placa.set_normal(Vector3.BACK)
			placa.add_vertex(vs[j])
	var decal := StandardMaterial3D.new()
	decal.albedo_texture = preload("res://dados/grafites/bitonet.png")
	decal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	decal.alpha_scissor_threshold = 0.30
	decal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_malha_logo = placa.commit()
	_malha_logo.surface_set_material(0, decal)


static func _perfil(st: SurfaceTool, aneis: Array, cores: Array, lados: int, profundidade := 1.0) -> void:
	for k in range(aneis.size() - 1):
		var a: Vector2 = aneis[k]
		var b: Vector2 = aneis[k + 1]
		for i in lados:
			st.set_color(cores[k].darkened(0.09 if i % 5 == 0 else 0.0))
			var ang := TAU * i / lados
			var proximo := TAU * (i + 1) / lados
			var aa := Vector3(sin(ang), 0, cos(ang) * profundidade)
			var bb := Vector3(sin(proximo), 0, cos(proximo) * profundidade)
			var va := aa * a.y + Vector3.UP * a.x
			var vb := bb * a.y + Vector3.UP * a.x
			var vc := bb * b.y + Vector3.UP * b.x
			var vd := aa * b.y + Vector3.UP * b.x
			var normal := ((aa + bb) * (b.x - a.x) * 0.5 + Vector3.UP * (a.y - b.y)).normalized()
			ModeloEscopta._tri_n(st, [va, vb, vc], [normal, normal, normal], normal)
			ModeloEscopta._tri_n(st, [va, vc, vd], [normal, normal, normal], normal)


static func _tubo(st: SurfaceTool, centros: Array, raios: Array, cores: Array, lados: int) -> void:
	var aneis: Array = []
	for i in centros.size():
		var frente: Vector3 = (centros[mini(i + 1, centros.size() - 1)] - centros[maxi(i - 1, 0)]).normalized()
		var cima := Vector3.BACK.cross(frente)
		var anel: Array[Vector3] = []
		for j in lados:
			var ang := TAU * j / lados
			anel.append(centros[i] + (Vector3.BACK * cos(ang) + cima * sin(ang)) * raios[i])
		aneis.append(anel)
	for k in range(aneis.size() - 1):
		st.set_color(cores[k])
		var dentro: Vector3 = (centros[k] + centros[k + 1]) * 0.5
		for i in lados:
			var j := (i + 1) % lados
			ModeloEscopta._quad(st, aneis[k][i], aneis[k][j], aneis[k + 1][j], aneis[k + 1][i], dentro)
