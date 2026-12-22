class_name ModeloCarimbo
extends Node3D

const PEGA := Vector3(0.043, 0.078, 0.006)
const MATRIZ := Vector3(0, -0.128, 0)
const TINTA := Vector3(0, 0, 0.089)
const VERMELHO := Color("#E65761")
const ROXO := Color("#9A64BD")
const LETRAS := Color("#FFE5B1")

static var _mat_cor: StandardMaterial3D
static var _corpo: ArrayMesh
static var _pulseira: ArrayMesh
static var _refil: ArrayMesh


static func criar() -> ModeloCarimbo:
	_preparar_malhas()
	var carimbo := ModeloCarimbo.new()
	_instancia("CaboEMatriz", _corpo, _mat_cor, carimbo)
	var letras := Label3D.new()
	letras.name = "LetrasInvertidas"
	letras.text = "DEMITIDO"
	letras.font_size = 46
	letras.outline_size = 7
	letras.pixel_size = 0.00102
	letras.modulate = LETRAS
	letras.outline_modulate = Color("#73333B")
	letras.position = MATRIZ
	letras.rotation.x = PI * 0.5
	letras.scale.x = -1.0
	carimbo.add_child(letras)
	return carimbo


static func criar_almofada() -> Node3D:
	_preparar_malhas()
	var no := Node3D.new()
	no.name = "AlmofadaNoPulso"
	_instancia("Pulseira", _pulseira, _mat_cor, no)
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.94
	mat.albedo_color = ROXO
	_instancia("Tinta", _refil, mat, no)
	return no


static func criar_mostra() -> Node3D:
	var no := Node3D.new()
	var carimbo := criar()
	carimbo.rotation.x = -0.56
	no.add_child(carimbo)
	var almofada := criar_almofada()
	almofada.position = Vector3(0.24, -0.055, 0.05)
	almofada.rotation = Vector3(-0.21, 0.42, -0.14)
	no.add_child(almofada)
	return no


static func atualizar_tinta(almofada: Node3D, carga: float) -> void:
	var tinta := almofada.get_node("Tinta") as MeshInstance3D
	(tinta.material_override as StandardMaterial3D).albedo_color = Color("#544069").lerp(ROXO, carga)


static func _instancia(nome: String, mesh: Mesh, mat: Material, pai: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)


static func _preparar_malhas() -> void:
	if _corpo:
		return
	_mat_cor = StandardMaterial3D.new()
	_mat_cor.vertex_color_use_as_albedo = true
	_mat_cor.roughness = 0.82
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cabo := SurfaceTool.new()
	cabo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perfil := [Vector2(0.210, 0.0), Vector2(0.208, 0.035), Vector2(0.193, 0.063), Vector2(0.165, 0.075),
		Vector2(0.138, 0.071), Vector2(0.109, 0.050), Vector2(0.081, 0.033), Vector2(0.037, 0.030),
		Vector2(0.027, 0.044), Vector2(0.007, 0.056), Vector2(-0.023, 0.057), Vector2(-0.040, 0.041), Vector2(-0.041, 0.0)]
	var tons := [Color("#FFDC9D"), Color("#F9C784"), Color("#ECB276"), Color("#E4A467"), Color("#D99958"),
		Color("#DEA365"), Color("#D79758"), Color("#F6C48B"), Color("#E8AD6D"), Color("#C78C59"),
		Color("#A96C41"), Color("#9D633D")]
	for i in perfil.size() - 1:
		cabo.set_color(tons[i])
		ModeloEscopta._torno(cabo, Vector2.ZERO, [perfil[i], perfil[i + 1]], 14)
	st.append_from(cabo.commit(), 0, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
	_base(st, 0.169, 0.083, -0.040, -0.111, VERMELHO)
	_base(st, 0.148, 0.066, -0.111, -0.124, Color("#A82D41"))
	_corpo = st.commit()

	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color("#754E97"))
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		var d := Vector3(sin(a), 0, cos(a))
		var e := Vector3(sin(b), 0, cos(b))
		var anel := [d * 0.064, e * 0.064, e * 0.051, d * 0.051]
		var meio := (d + e) * 0.028
		for face: int in [0, 2]:
			var j := face + 1
			ModeloEscopta._quad(st, anel[face] + Vector3.UP * 0.039, anel[j] + Vector3.UP * 0.039,
				anel[j] - Vector3.UP * 0.039, anel[face] - Vector3.UP * 0.039, meio)
		for y: float in [-0.039, 0.039]:
			var off := Vector3.UP * y
			ModeloEscopta._quad(st, anel[0] + off, anel[1] + off, anel[2] + off, anel[3] + off, meio)
	st.set_color(Color("#B27CCD"))
	ModeloEscopta._caixa(st, Vector3(0.133, 0.105, 0.035), Vector3(0, 0, 0.066))
	st.set_color(Color("#4C355F"))
	ModeloEscopta._caixa(st, Vector3(0.113, 0.087, 0.011), Vector3(0, 0, 0.084))
	_pulseira = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ModeloEscopta._caixa(st, Vector3(0.098, 0.073, 0.012), TINTA - Vector3.BACK * 0.003)
	_refil = st.commit()


static func _base(st: SurfaceTool, x: float, z: float, topo: float, fundo: float, cor: Color) -> void:
	# O perfil arredondado da matriz é extrudado e chanfrado nas duas pontas.
	st.set_color(cor)
	var ch := minf(0.014, (topo - fundo) * 0.28)
	ModeloEscopta._perfil(st, [Vector2(-z + ch, fundo), Vector2(z - ch, fundo),
		Vector2(z, fundo + ch), Vector2(z, topo - ch), Vector2(z - ch, topo),
		Vector2(-z + ch, topo), Vector2(-z, topo - ch), Vector2(-z, fundo + ch)], x, ch)
