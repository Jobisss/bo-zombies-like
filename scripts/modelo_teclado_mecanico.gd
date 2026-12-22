class_name ModeloTecladoMecanico
extends Node3D

const PEGA_DIREITA := Vector3(0.111, -0.019, 0.011)
const PEGA_ESQUERDA := Vector3(-0.111, -0.019, 0.009)
const COR := Color("#B9A6DA")
const DURACAO_TECLAS := 0.48
const TAM_TECLA := Vector2(0.058, 0.050)
const TECLAS_MOVEIS := [Vector3(-0.099, 0.035, -0.590), Vector3(0.033, 0.035, -0.646),
	Vector3(-0.033, 0.035, -0.702)]
const LINHAS := [
	[1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
	[1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
	[1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2],
	[1, 1, 1, 5, 1, 1, 1, 1],
]
const RGB := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float fase = 0.0;
void fragment() {
	vec3 onda = 0.53 + 0.44 * cos(6.2831853 * (UV.x - fase + vec3(0.0, 0.6667, 0.3333)));
	ALBEDO = mix(onda, vec3(1.0), 0.15);
}
"""

static var _corpo: ArrayMesh
static var _tecla: ArrayMesh
static var _borda: ArrayMesh
static var _pintura: StandardMaterial3D
static var _shader_rgb: Shader

var fase_rgb := 0.0
var _mat_rgb: ShaderMaterial
var _soltas: MultiMeshInstance3D
var _inicio_teclas: Array[Vector3] = []
var _tempo_teclas := DURACAO_TECLAS
var _quantas := 0


static func criar(equipado := false) -> ModeloTecladoMecanico:
	_preparar()
	var modelo := ModeloTecladoMecanico.new()
	var corpo := MeshInstance3D.new()
	corpo.name = "CarcacaETeclas"
	corpo.mesh = _corpo
	corpo.material_override = _pintura
	corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	modelo.add_child(corpo)
	var borda := MeshInstance3D.new()
	borda.name = "BordaRGB"
	borda.mesh = _borda
	borda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	modelo._mat_rgb = ShaderMaterial.new()
	modelo._mat_rgb.shader = _shader_rgb
	borda.material_override = modelo._mat_rgb
	modelo.add_child(borda)
	modelo._montar_teclas_moveis()
	modelo.set_process(not equipado)
	return modelo


func _process(delta: float) -> void:
	animar(delta, 0)


func _montar_teclas_moveis() -> void:
	_soltas = MultiMeshInstance3D.new()
	_soltas.name = "TeclasMoveis"
	_soltas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.mesh = _tecla
	lote.instance_count = TECLAS_MOVEIS.size()
	_soltas.multimesh = lote
	_soltas.material_override = _pintura
	for i in TECLAS_MOVEIS.size():
		lote.set_instance_transform(i, Transform3D(Basis.IDENTITY, TECLAS_MOVEIS[i]))
	add_child(_soltas)


func soltar_teclas() -> void:
	_inicio_teclas.clear()
	for pos: Vector3 in TECLAS_MOVEIS:
		_inicio_teclas.append(to_global(pos))
	_tempo_teclas = 0.0
	_quantas = 2 if _quantas == 3 else 3


func animar(delta: float, bonus: int) -> void:
	fase_rgb = fposmod(fase_rgb + delta * (0.21 + 0.25 * bonus), 1.0)
	_mat_rgb.set_shader_parameter("fase", fase_rgb)
	if _tempo_teclas >= DURACAO_TECLAS:
		return
	_tempo_teclas = minf(_tempo_teclas + delta, DURACAO_TECLAS)
	var t := _tempo_teclas / DURACAO_TECLAS
	var encaixe := smoothstep(0.31, 1.0, t)
	for i in _quantas:
		var resto: Vector3 = TECLAS_MOVEIS[i]
		var pos := _inicio_teclas[i] + Vector3(0.19 - 0.16 * i, 0.25 + 0.065 * i, -0.12) * sin(t * PI)
		var giro := Basis.from_euler(Vector3(3.1, -2.0 + i, 1.7) * sin(t * PI))
		_soltas.multimesh.set_instance_transform(i, Transform3D(giro, to_local(pos).lerp(resto, encaixe)))


static func _preparar() -> void:
	if _corpo:
		return
	_pintura = StandardMaterial3D.new()
	_pintura.vertex_color_use_as_albedo = true
	_pintura.roughness = 0.85
	_shader_rgb = Shader.new()
	_shader_rgb.code = RGB
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bloco(st, Vector2(0.312, 0.742), Vector3(0, -0.053, -0.392), 0.063, 0.033,
		Color("#80738E"), COR, 0.97)
	_bloco(st, Vector2(0.258, 0.191), Vector3(0, -0.049, -0.008), 0.055, 0.031,
		Color("#786881"), Color("#A896BD"), 0.92)
	_bloco(st, Vector2(0.281, 0.710), Vector3(0, 0.007, -0.392), 0.007, 0.024,
		Color("#604B6C"), Color("#604B6C"), 1.0)
	for lado in [-1, 1]:
		for z in [-0.672, -0.096]:
			_bloco(st, Vector2(0.044, 0.052), Vector3(lado * 0.105, -0.061, z), 0.011, 0.009,
				Color("#62546F"), Color("#82718C"), 1.0)
	for linha in LINHAS.size():
		var z := -0.086
		for largura: int in LINHAS[linha]:
			var pos := Vector3((linha - 1.5) * 0.066, 0.016, z)
			pos.z -= (largura - 1) * 0.028
			z -= largura * 0.056
			if TECLAS_MOVEIS.any(func(p: Vector3) -> bool: return absf(p.x - pos.x) < 0.001 and absf(p.z - pos.z) < 0.001):
				continue
			_fazer_tecla(st, pos, largura)
	_corpo = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_fazer_tecla(st, Vector3(0, -0.019, 0), 1)
	_tecla = st.commit()

	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centro := Vector3(0, 0.015, -0.392)
	var fora := _anel(Vector2(0.301, 0.726), 0.030, centro)
	var dentro := _anel(Vector2(0.278, 0.702), 0.022, centro)
	var perimetro := 0.0
	for i in fora.size():
		perimetro += fora[i].distance_to(fora[(i + 1) % fora.size()])
	var u := 0.0
	for i in fora.size():
		var j := (i + 1) % fora.size()
		var v := u + fora[i].distance_to(fora[j]) / perimetro
		for dado in [[fora[i], u], [fora[j], v], [dentro[i], u], [fora[j], v], [dentro[j], v], [dentro[i], u]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(dado[1], 0))
			st.add_vertex(dado[0])
		u = v
	_borda = st.commit()


static func _fazer_tecla(st: SurfaceTool, pos: Vector3, largura: int) -> void:
	var espaco := largura == 5
	_bloco(st, Vector2(TAM_TECLA.x, TAM_TECLA.y + (largura - 1) * 0.056), pos, 0.025, 0.010,
		Color("#75AC98") if espaco else Color("#D0AF9D"), Color("#ADE9C9") if espaco else Color("#FFF0D7"),
		0.78 if largura == 1 else 0.88)


static func _bloco(st: SurfaceTool, tam: Vector2, centro: Vector3, altura: float, canto: float,
		cor_lado: Color, cor_tampa: Color, escala_topo: float) -> void:
	var base := _anel(tam, canto, centro)
	var topo := _anel(tam * escala_topo, canto * escala_topo, centro + Vector3.UP * altura)
	st.set_color(cor_lado)
	for i in base.size():
		var j := (i + 1) % base.size()
		ModeloEscopta._quad(st, base[i], base[j], topo[j], topo[i], centro + Vector3.UP * altura * 0.5)
	st.set_color(cor_tampa)
	for i in range(1, topo.size() - 1):
		ModeloEscopta._tri_n(st, [topo[0], topo[i], topo[i + 1]], [Vector3.UP, Vector3.UP, Vector3.UP], Vector3.UP)
		st.set_color(cor_lado)
		# O fundo é visível quando a arma roda na Caixa.
		if altura > 0.05:
			ModeloEscopta._tri_n(st, [base[0], base[i], base[i + 1]], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], Vector3.DOWN)
		st.set_color(cor_tampa)


static func _anel(tam: Vector2, canto: float, centro: Vector3) -> Array[Vector3]:
	var x := tam.x * 0.5
	var z := tam.y * 0.5
	return [centro + Vector3(-x + canto, 0, -z), centro + Vector3(x - canto, 0, -z),
		centro + Vector3(x, 0, -z + canto), centro + Vector3(x, 0, z - canto),
		centro + Vector3(x - canto, 0, z), centro + Vector3(-x + canto, 0, z),
		centro + Vector3(-x, 0, z - canto), centro + Vector3(-x, 0, -z + canto)]
