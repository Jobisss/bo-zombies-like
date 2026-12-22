class_name ModeloLatencia
extends Node3D
## Carcaça de brinquedo com antena de roteador, visor de ping e tampa externa do SIM.

const MENTA := Color("#A7E3CC")
const LILAS := Color("#B593DF")
const CREME := Color("#FFF3D5")
const OURO := Color("#EBC775")
const BRANCO := Color("#F5FAFB")
const BORRACHA := Color("#486960")
const TINTA := Color("#2A1B2E")
const BOCA := Vector3(0, 0.034, -0.729)
const APOIO := Vector3(-0.013, -0.031, -0.288)
const PEGA := Vector3(0.004, -0.080, 0.021)
const POS_SIM := Vector3(-0.054, 0.036, -0.137)
const POS_TAMPA := POS_SIM + Vector3.UP * 0.031
const PEGA_SIM := Vector3(0.012, -0.046, 0.032)
const PING := Vector2(0, 0.136)

static var _corpo: ArrayMesh
static var _tampa: ArrayMesh
static var _cartao: ArrayMesh

var tampa: MeshInstance3D
var cartao: MeshInstance3D


static func criar() -> ModeloLatencia:
	var no := ModeloLatencia.new()
	no._montar()
	return no


func _montar() -> void:
	if _corpo == null:
		_construir()
	add_child(_instancia("Carcaca", _corpo))
	tampa = _instancia("TampaSIM", _tampa)
	tampa.position = POS_TAMPA
	add_child(tampa)
	cartao = _instancia("CartaoSIM", _cartao)
	add_child(cartao)
	var display := Label3D.new()
	display.name = "MedidorDePing"
	display.text = "0 ms"
	display.font_size = 40
	display.pixel_size = 0.00093
	display.outline_size = 0
	display.modulate = TINTA
	display.double_sided = false
	display.position = Vector3(0, PING.y - 0.012, 0.058)
	add_child(display)
	animar_sim(0.0)


func animar_sim(progresso: float) -> void:
	var aberta := smoothstep(0.09, 0.28, progresso) * (1.0 - smoothstep(0.76, 0.96, progresso))
	var troca := smoothstep(0.25, 0.43, progresso) * (1.0 - smoothstep(0.51, 0.76, progresso))
	tampa.rotation.z = -1.47 * aberta
	cartao.position = POS_SIM + Vector3(-0.012 - 0.081 * troca, -0.009 - 0.026 * troca, 0.019 * troca)
	cartao.rotation.z = -0.35 * troca
	cartao.visible = aberta > 0.12


static func _instancia(nome: String, mesh: ArrayMesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _inicio() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _finalizar(st: SurfaceTool) -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.roughness = 0.88
	mat.emission_enabled = true
	mat.emission = Color("#A8A9A4")
	mat.emission_energy_multiplier = 0.14
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _construir() -> void:
	var st := _inicio()
	var p = ModeloEscopta
	st.set_color(MENTA)
	p._perfil(st, [Vector2(-0.402, -0.018), Vector2(-0.419, 0.004), Vector2(-0.417, 0.049),
		Vector2(-0.376, 0.080), Vector2(-0.278, 0.099), Vector2(-0.101, 0.094),
		Vector2(0.046, 0.076), Vector2(0.073, 0.037), Vector2(0.049, -0.021),
		Vector2(-0.028, -0.041), Vector2(-0.118, -0.028), Vector2(-0.246, -0.021)], 0.049, 0.014)
	st.set_color(MENTA.darkened(0.19))
	p._perfil(st, [Vector2(-0.382, -0.012), Vector2(-0.335, -0.041), Vector2(-0.235, -0.052),
		Vector2(-0.141, -0.047), Vector2(-0.106, -0.026), Vector2(-0.224, -0.017)], 0.037, 0.009)
	p._perfil(st, [Vector2(-0.026, -0.026), Vector2(0.027, -0.029), Vector2(0.038, -0.062),
		Vector2(0.071, -0.133), Vector2(0.055, -0.153), Vector2(0.007, -0.153),
		Vector2(-0.010, -0.138), Vector2(-0.036, -0.043)], 0.029, 0.008)
	st.set_color(BORRACHA)
	p._perfil(st, [Vector2(0.061, -0.006), Vector2(0.091, 0.015), Vector2(0.166, 0.019),
		Vector2(0.215, 0.056), Vector2(0.247, 0.054), Vector2(0.270, 0.030),
		Vector2(0.259, -0.079), Vector2(0.234, -0.104), Vector2(0.194, -0.097),
		Vector2(0.146, -0.052), Vector2(0.075, -0.037)], 0.036, 0.012)
	st.set_color(BORRACHA.darkened(0.16))
	for i in 3:
		var y := -0.062 - 0.026 * i
		var z := -0.010 + 0.012 * i
		p._perfil(st, [Vector2(z - 0.014, y + 0.009), Vector2(z + 0.010, y + 0.012),
			Vector2(z + 0.028, y + 0.003), Vector2(z + 0.020, y - 0.009),
			Vector2(z - 0.015, y - 0.011)], 0.030, 0.004)
	st.set_color(OURO)
	p._perfil(st, [Vector2(0.003, -0.141), Vector2(0.067, -0.141), Vector2(0.068, -0.153),
		Vector2(0.056, -0.162), Vector2(0.012, -0.162), Vector2(0.002, -0.152)], 0.032, 0.006)
	p._torno(st, Vector2(0, 0.034), [Vector2(-0.391, 0), Vector2(-0.391, 0.040),
		Vector2(-0.411, 0.042), Vector2(-0.435, 0.027), Vector2(-0.435, 0)], 12)
	st.set_color(BRANCO)
	p._torno(st, Vector2(0, 0.034), [Vector2(-0.432, 0), Vector2(-0.432, 0.021),
		Vector2(-0.480, 0.020), Vector2(-0.694, 0.015), Vector2(-0.717, 0.013),
		Vector2(-0.728, 0.007), Vector2(-0.729, 0)], 10)
	st.set_color(BORRACHA)
	for lado in [-1.0, 1.0]:
		for i in 3:
			p._caixa(st, Vector3(0.006, 0.023 + i * 0.010, 0.011),
				Vector3(lado * 0.048, 0.028 + i * 0.005, -0.336 + 0.026 * i), -0.22)
	st.set_color(OURO)
	p._torno(st, Vector2(0, PING.y - 0.028), [Vector2(0.036, 0), Vector2(0.036, 0.053),
		Vector2(-0.019, 0.053), Vector2(-0.034, 0.041), Vector2(-0.034, 0)], 12)
	st.set_color(LILAS)
	p._torno(st, PING, [Vector2(0.056, 0), Vector2(0.056, 0.046), Vector2(0.046, 0.061),
		Vector2(0.007, 0.063), Vector2(-0.027, 0.055), Vector2(-0.033, 0)], 16)
	st.set_color(CREME)
	p._cilindro(st, 0.048, Vector3(PING.x, PING.y, 0.054), Vector3(PING.x, PING.y, 0.057), 16)
	_detalhe_sinal(st)
	st.set_color(TINTA)
	p._caixa(st, Vector3(0.013, 0.039, 0.066), POS_SIM + Vector3.RIGHT * 0.003)
	_corpo = _finalizar(st)

	var visor_sim := _inicio()
	visor_sim.set_color(MENTA.darkened(0.27))
	p._perfil(visor_sim, [Vector2(-0.040, -0.008), Vector2(0.038, -0.007),
		Vector2(0.030, -0.041), Vector2(-0.030, -0.046)], 0.008, 0.004)
	visor_sim.set_color(OURO)
	p._caixa(visor_sim, Vector3(0.005, 0.016, 0.028), Vector3(-0.007, -0.026, 0))
	_tampa = _finalizar(visor_sim)
	var sim := _inicio()
	sim.set_color(CREME)
	p._perfil(sim, [Vector2(-0.024, -0.014), Vector2(0.016, -0.014), Vector2(0.025, -0.006),
		Vector2(0.025, 0.014), Vector2(-0.024, 0.014)], 0.004, 0.001)
	sim.set_color(OURO)
	for i in 3:
		p._caixa(sim, Vector3(0.003, 0.017, 0.008), Vector3(-0.004, 0, -0.013 + 0.012 * i))
	_cartao = _finalizar(sim)


static func _detalhe_sinal(st: SurfaceTool) -> void:
	st.set_color(TINTA)
	var centro := Vector3(0, PING.y + 0.006, 0.0575)
	for raio in [0.013, 0.024]:
		for i in 6:
			var a := -0.70 + 1.40 * i / 6.0
			var b := -0.70 + 1.40 * (i + 1) / 6.0
			var va := Vector3(sin(a), cos(a), 0)
			var vb := Vector3(sin(b), cos(b), 0)
			var v := [centro + va * raio, centro + vb * raio, centro + vb * (raio + 0.0035),
				centro + va * (raio + 0.0035)]
			var n := [Vector3.BACK, Vector3.BACK, Vector3.BACK]
			ModeloEscopta._tri_n(st, [v[0], v[1], v[2]], n, Vector3.BACK)
			ModeloEscopta._tri_n(st, [v[0], v[2], v[3]], n, Vector3.BACK)
