class_name ModeloChicote
extends RefCounted
## Alicate de crimpar, cabo celeste enrolado e plugue translúcido compartilhados com a caixa.

const AZUL := Color("#64BDF1")
const AMARELO := Color("#FFCD59")
const ROXO := Color("#493151")
const CONTATO := Color("#92F898")
const PEGA := Vector3(-0.028, -0.041, 0.075)
const SAIDA := Vector3(0, 0.014, -0.137)
const RAIO_CABO := 0.017

static var _malha_alicate: ArrayMesh
static var _malha_enrolada: ArrayMesh
static var _malha_plugue: ArrayMesh
static var _carcaca: ArrayMesh
static var _ponta_enrolada: Transform3D


static func criar() -> Node3D:
	if _malha_alicate == null:
		_montar_alicate()
	if _malha_enrolada == null:
		_montar_enrolado()
	var no := Node3D.new()
	no.name = "CaboDeRedeChicote"
	no.add_child(_instancia("Alicate", _malha_alicate))
	var ponta := criar_plugue()
	ponta.transform = _ponta_enrolada
	var enrolado := _instancia("CaboEnrolado", _malha_enrolada)
	enrolado.add_child(ponta)
	no.add_child(enrolado)
	return no


static func criar_plugue() -> Node3D:
	if _malha_plugue == null:
		_montar_plugue()
	var no := Node3D.new()
	no.name = "RJ45"
	no.add_child(_instancia("Fios", _malha_plugue))
	no.add_child(_instancia("CascaTranslucida", _carcaca))
	return no


static func criar_cabo_estendido(segmentos: int) -> MultiMeshInstance3D:
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = RAIO_CABO
	cilindro.bottom_radius = RAIO_CABO
	cilindro.height = 1.0
	cilindro.radial_segments = 6
	cilindro.rings = 0
	cilindro.material = Catalogo.material(AZUL, true)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = cilindro
	multi.instance_count = segmentos
	var no := MultiMeshInstance3D.new()
	no.multimesh = multi
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return no


static func _instancia(nome: String, malha: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _inicio() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _cores(st: SurfaceTool) -> ArrayMesh:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.roughness = 0.85
	m.emission_enabled = true
	m.emission = Color("#9A8C7D")
	m.emission_energy_multiplier = 0.16
	var malha := st.commit()
	malha.surface_set_material(0, m)
	return malha


static func _montar_alicate() -> void:
	var st := _inicio()
	_chapa(st, [Vector2(-0.035, -0.146), Vector2(0.035, -0.146), Vector2(0.046, -0.119),
		Vector2(0.040, -0.042), Vector2(0.029, 0.012), Vector2(-0.029, 0.012),
		Vector2(-0.040, -0.042), Vector2(-0.046, -0.119)], 0.026, 0.008, ROXO)
	for lado in [-1.0, 1.0]:
		var perfil := [Vector2(0.009, -0.017), Vector2(0.035, -0.023), Vector2(0.055, 0.045),
			Vector2(0.067, 0.099), Vector2(0.058, 0.131), Vector2(0.041, 0.138),
			Vector2(0.027, 0.125), Vector2(0.028, 0.091), Vector2(0.020, 0.039)]
		var espelhado := perfil.map(func(p: Vector2) -> Vector2: return Vector2(p.x * lado, p.y))
		_chapa(st, espelhado, 0.022, 0.009, AMARELO)
	_chapa(st, [Vector2(-0.020, -0.132), Vector2(0.020, -0.132), Vector2(0.020, -0.097),
		Vector2(-0.020, -0.097)], 0.027, 0.002, ROXO.darkened(0.36))
	var pino := _inicio()
	pino.set_color(ROXO.lightened(0.42))
	ModeloEscopta._cilindro(pino, 0.017, Vector3.ZERO, Vector3.BACK * 0.008, 10)
	st.append_from(pino.commit(), 0, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.025, -0.045)))
	_malha_alicate = _cores(st)


static func _montar_enrolado() -> void:
	var caminho := Curve3D.new()
	caminho.bake_interval = 0.024
	caminho.add_point(SAIDA, Vector3.ZERO, Vector3(0.051, 0.018, -0.038))
	var centro := Vector3(0, 0.017, -0.244)
	for i in 17:
		var ang := 0.40 + TAU * 1.45 * i / 16.0
		var radial := Vector3(cos(ang) * 0.087, float(i) * 0.0018, sin(ang) * 0.077)
		var tangente := Vector3(-sin(ang), 0.02, cos(ang)) * 0.017
		caminho.add_point(centro + radial, -tangente, tangente)
	var pontos := caminho.get_baked_points()
	var ultimo := pontos.size() - 1
	var ponta := pontos[ultimo] + Vector3(-0.063, 0.028, 0.018)
	pontos.append(ponta)
	var st := _inicio()
	var aneis: Array[PackedVector3Array] = []
	for i in pontos.size():
		var frente := (pontos[mini(i + 1, pontos.size() - 1)] - pontos[maxi(i - 1, 0)]).normalized()
		var lado := Vector3.UP.cross(frente).normalized()
		var cima := frente.cross(lado)
		var anel := PackedVector3Array()
		for j in 6:
			var fase := TAU * j / 6.0
			anel.append(pontos[i] + (lado * cos(fase) + cima * sin(fase)) * RAIO_CABO)
		aneis.append(anel)
	for i in range(aneis.size() - 1):
		for j in 6:
			st.set_color(AZUL if j < 4 else AZUL.darkened(0.23))
			var k := (j + 1) % 6
			ModeloEscopta._quad(st, aneis[i][j], aneis[i][k], aneis[i + 1][k], aneis[i + 1][j],
				pontos[i].lerp(pontos[i + 1], 0.5))
	_malha_enrolada = _cores(st)
	_ponta_enrolada = Transform3D(Basis.looking_at(ponta - pontos[ultimo]), ponta)


static func _montar_plugue() -> void:
	var st := _inicio()
	st.set_color(AZUL.darkened(0.22))
	ModeloEscopta._caixa(st, Vector3(0.044, 0.036, 0.033), Vector3(0, 0, -0.010))
	st.set_color(AZUL)
	ModeloEscopta._caixa(st, Vector3(0.051, 0.038, 0.016), Vector3(0, 0, -0.032))
	var cores := [Color("#FAA861"), Color("#78D88A"), Color("#8BB7FD"), Color("#B98066")]
	for i in 4:
		var x := -0.018 + 0.012 * i
		st.set_color(cores[i])
		ModeloEscopta._caixa(st, Vector3(0.008, 0.011, 0.055), Vector3(x, 0.004, -0.067))
		st.set_color(Color("#F3CB76"))
		ModeloEscopta._caixa(st, Vector3(0.008, 0.020, 0.009), Vector3(x, 0.002, -0.095))
	_malha_plugue = _cores(st)
	var ps := _inicio()
	_chapa(ps, [Vector2(-0.026, -0.100), Vector2(0.026, -0.100), Vector2(0.034, -0.089),
		Vector2(0.034, -0.038), Vector2(-0.034, -0.038), Vector2(-0.034, -0.089)],
		0.022, 0.004, Color.WHITE)
	ModeloEscopta._caixa(ps, Vector3(0.027, 0.008, 0.042), Vector3(0, 0.026, -0.067), 0.16)
	_carcaca = ps.commit()
	var vidro := StandardMaterial3D.new()
	vidro.albedo_color = Color(0.82, 0.88, 1.0, 0.46)
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_carcaca.surface_set_material(0, vidro)


static func _chapa(st: SurfaceTool, pontos: Array, altura: float, chanfro: float, cor: Color) -> void:
	var centro := Vector2.ZERO
	for p: Vector2 in pontos:
		centro += p
	centro /= pontos.size()
	var aneis: Array[PackedVector3Array] = []
	for h in [-altura, -altura + chanfro, altura - chanfro, altura]:
		var anel := PackedVector3Array()
		for p: Vector2 in pontos:
			var ponto := p.move_toward(centro, chanfro) if is_equal_approx(absf(h), altura) else p
			anel.append(Vector3(ponto.x, h, ponto.y))
		aneis.append(anel)
	var dentro := Vector3(centro.x, 0, centro.y)
	for k in 3:
		st.set_color(cor.darkened(0.27 - k * 0.105))
		for i in pontos.size():
			var j := (i + 1) % pontos.size()
			ModeloEscopta._quad(st, aneis[k][i], aneis[k][j], aneis[k + 1][j], aneis[k + 1][i], dentro)
	var indices := Geometry2D.triangulate_polygon(PackedVector2Array(pontos))
	for k in [0, 3]:
		st.set_color(cor if k == 3 else cor.darkened(0.22))
		for i in range(0, indices.size(), 3):
			ModeloEscopta._tri(st, aneis[k][indices[i]], aneis[k][indices[i + 1]], aneis[k][indices[i + 2]], dentro)
