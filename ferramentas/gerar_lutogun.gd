extends SceneTree
## Constrói a cena visual da LutoGun a partir do concept aprovado.
## godot --headless --path . -s ferramentas/gerar_lutogun.gd

const CENA := "res://scenes/lutogun.tscn"
const BOCA := Vector3(0, 0.002, -0.317)
const CORES := {
	"Carcaca": Color("#38343D"),
	"Grafite": Color("#45424A"),
	"Escuro": Color("#24232A"),
	"Ameixa": Color("#684158"),
	"Pedra": Color("#67615D"),
	"Aro": Color("#8B8075"),
	"Entalhe": Color("#413E3B"),
	"Tela": Color("#19171C"),
}

var _lotes: Dictionary = {}


func _initialize() -> void:
	var raiz := Node3D.new()
	raiz.name = "LutoGun"
	_corpo()
	_cano()
	for lado: float in [-1.0, 1.0]:
		_detalhes(raiz, lado)
	var boca := Marker3D.new()
	boca.name = "Boca"
	boca.position = BOCA
	_adicionar(raiz, boca)
	for grupo in CORES:
		var lote: SurfaceTool = _lotes[grupo]
		lote.index()
		var mi := MeshInstance3D.new()
		mi.name = grupo
		mi.mesh = lote.commit()
		mi.material_override = _material(grupo)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_adicionar(raiz, mi)
	var cena := PackedScene.new()
	var erro := cena.pack(raiz)
	if erro == OK:
		erro = ResourceSaver.save(cena, CENA)
	print(CENA, " — ", error_string(erro))
	raiz.free()
	quit(erro)


func _corpo() -> void:
	_volume("Carcaca", 0.037, [
		Vector2(-0.299, -0.006), Vector2(-0.280, 0.028), Vector2(0.088, 0.028),
		Vector2(0.110, 0.014), Vector2(0.108, -0.034), Vector2(0.079, -0.046),
		Vector2(-0.042, -0.052), Vector2(-0.075, -0.038), Vector2(-0.289, -0.030),
	])
	_volume("Grafite", 0.033, [
		Vector2(-0.281, -0.029), Vector2(-0.087, -0.031), Vector2(-0.087, -0.055),
		Vector2(-0.110, -0.075), Vector2(-0.264, -0.075), Vector2(-0.287, -0.055),
	])
	_volume("Escuro", 0.035, [
		Vector2(-0.095, -0.034), Vector2(0.073, -0.036), Vector2(0.063, -0.063),
		Vector2(0.019, -0.077), Vector2(-0.056, -0.079), Vector2(-0.080, -0.059),
	])
	_volume("Grafite", 0.028, [
		Vector2(-0.147, 0.027), Vector2(-0.136, 0.040), Vector2(-0.079, 0.044),
		Vector2(-0.059, 0.029),
	])
	_volume("Grafite", 0.022, [
		Vector2(-0.104, -0.055), Vector2(-0.060, -0.057), Vector2(-0.071, -0.102),
		Vector2(-0.090, -0.150), Vector2(-0.115, -0.193), Vector2(-0.137, -0.214),
		Vector2(-0.169, -0.197), Vector2(-0.148, -0.168), Vector2(-0.129, -0.130),
		Vector2(-0.114, -0.091),
	])

	_volume("Escuro", 0.027, [
		Vector2(0.026, -0.056), Vector2(0.061, -0.053), Vector2(0.076, -0.093),
		Vector2(0.103, -0.139), Vector2(0.092, -0.155), Vector2(0.056, -0.163),
		Vector2(0.040, -0.126), Vector2(0.027, -0.094),
	])
	_barra("Grafite", Vector2(-0.064, -0.068), Vector2(-0.049, -0.103), 0.013)
	_barra("Grafite", Vector2(-0.049, -0.103), Vector2(0.033, -0.106), 0.013)
	_barra("Escuro", Vector2(-0.005, -0.063), Vector2(-0.016, -0.093), 0.008)

	_barra("Escuro", Vector2(0.092, -0.015), Vector2(0.221, -0.014), 0.017)
	_volume("Grafite", 0.025, [
		Vector2(0.214, -0.004), Vector2(0.237, 0.009), Vector2(0.247, 0.001),
		Vector2(0.239, -0.101), Vector2(0.225, -0.107), Vector2(0.211, -0.089),
	])
	_volume("Escuro", 0.015, [
		Vector2(-0.286, 0.026), Vector2(-0.280, 0.043), Vector2(-0.264, 0.043),
		Vector2(-0.253, 0.027),
	])


func _cano() -> void:
	var borda := BOCA + Vector3(0, 0, 0.001)
	var base := BOCA + Vector3(0, 0, 0.025)
	var fundo := BOCA + Vector3(0, 0, 0.015)
	for i in 10:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 10.0)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1) / 10.0)
		_quad("Grafite", base + a * 0.018, base + b * 0.018, borda + b * 0.014,
			borda + a * 0.014, (a + b + Vector3.FORWARD * 0.3).normalized())
		_quad("Grafite", borda + a * 0.014, borda + b * 0.014, borda + b * 0.009,
			borda + a * 0.009, Vector3.FORWARD)
		_quad("Tela", borda + a * 0.009, borda + b * 0.009, fundo + b * 0.007,
			fundo + a * 0.007, -(a + b).normalized())
		_tri("Tela", fundo, fundo + a * 0.007, fundo + b * 0.007, Vector3.FORWARD)


func _detalhes(raiz: Node3D, lado: float) -> void:
	_painel("Ameixa", lado, 0.038, [
		Vector2(-0.278, -0.020), Vector2(-0.168, -0.020), Vector2(-0.153, -0.009),
		Vector2(-0.056, -0.009), Vector2(-0.056, -0.013), Vector2(-0.150, -0.013),
		Vector2(-0.166, -0.024), Vector2(-0.278, -0.024),
	])
	for i in 2:
		var z := -0.249 + i * 0.015
		_painel("Ameixa", lado, 0.038, [
			Vector2(z, -0.018), Vector2(z + 0.010, -0.018),
			Vector2(z + 0.030, 0.020), Vector2(z + 0.020, 0.020),
		])
	_painel("Ameixa", lado, 0.0228, [
		Vector2(-0.087, -0.070), Vector2(-0.081, -0.070), Vector2(-0.095, -0.119),
		Vector2(-0.117, -0.169), Vector2(-0.146, -0.202), Vector2(-0.151, -0.198),
		Vector2(-0.122, -0.164), Vector2(-0.100, -0.115),
	])
	_painel("Ameixa", lado, 0.0278, [
		Vector2(0.050, -0.142), Vector2(0.097, -0.126), Vector2(0.100, -0.133),
		Vector2(0.053, -0.149),
	])
	_painel("Ameixa", lado, 0.0258, [
		Vector2(0.217, -0.071), Vector2(0.239, -0.036), Vector2(0.239, -0.054),
		Vector2(0.220, -0.087),
	])
	_painel("Grafite", lado, 0.039, [
		Vector2(0.018, -0.029), Vector2(0.098, -0.029), Vector2(0.103, -0.017),
		Vector2(0.102, 0.019), Vector2(0.022, 0.019), Vector2(0.016, 0.007),
	])
	_painel("Tela", lado, 0.040, [
		Vector2(0.022, -0.022), Vector2(0.093, -0.022), Vector2(0.098, -0.014),
		Vector2(0.097, 0.012), Vector2(0.026, 0.012), Vector2(0.020, 0.004),
	])
	_lapide(lado)
	var sufixo := "Esquerdo" if lado < 0.0 else "Direito"
	_texto(raiz, "Visor" + sufixo, "Kevin", Vector3(lado * 0.041, -0.004, 0.059),
		lado, 0.000155, Color("#F0DCAD"))
	_texto(raiz, "Marca" + sufixo, "LutoGun", Vector3(lado * 0.0386, 0.009, -0.109),
		lado, 0.00014, Color("#BAA7AE"))


func _lapide(lado: float) -> void:
	var fora := PackedVector2Array([
		Vector2(-0.046, -0.027), Vector2(-0.046, 0.020), Vector2(-0.041, 0.037),
		Vector2(-0.031, 0.046), Vector2(-0.016, 0.050), Vector2(-0.001, 0.046),
		Vector2(0.010, 0.036), Vector2(0.015, 0.020), Vector2(0.015, -0.027),
	])
	if lado < 0.0:
		_volume("Entalhe", 0.041, fora)
	var dentro := PackedVector2Array()
	var centro := Vector2(-0.016, 0.010)
	for p in fora:
		dentro.append(p.lerp(centro, 0.17))
	_painel("Aro", lado, 0.0435, fora)
	_painel("Pedra", lado, 0.0455, dentro)
	_painel("Entalhe", lado, 0.047, [
		Vector2(-0.034, -0.015), Vector2(-0.030, -0.017), Vector2(0.003, 0.026),
		Vector2(0.000, 0.028),
	])
	for folha: Vector2 in [Vector2(-0.009, 0.016), Vector2(-0.019, 0.003), Vector2(-0.027, -0.007)]:
		_painel("Entalhe", lado, 0.047, [
			folha, folha + Vector2(-0.010, 0.010), folha + Vector2(-0.009, 0.019),
			folha + Vector2(-0.003, 0.013),
		])
		_painel("Entalhe", lado, 0.047, [
			folha, folha + Vector2(0.008, 0.001), folha + Vector2(0.013, 0.010),
			folha + Vector2(0.003, 0.007),
		])


func _texto(raiz: Node3D, nome: String, texto: String, pos: Vector3, lado: float, pixel: float, cor: Color) -> void:
	var no := Label3D.new()
	no.name = nome
	no.text = texto
	no.font_size = 96
	no.pixel_size = pixel
	no.outline_size = 0
	no.modulate = cor
	no.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	no.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	no.position = pos
	no.rotation.y = lado * PI * 0.5
	_adicionar(raiz, no)


func _material(grupo: String) -> StandardMaterial3D:
	var cor: Color = CORES[grupo]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.93
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 0.29
	return mat


func _barra(grupo: String, a: Vector2, b: Vector2, espessura: float) -> void:
	var n := (b - a).orthogonal().normalized() * espessura * 0.5
	_volume(grupo, 0.017, [a - n, a + n, b + n, b - n])


func _volume(grupo: String, largura: float, contorno: PackedVector2Array) -> void:
	if not Geometry2D.is_polygon_clockwise(contorno):
		contorno.reverse()
	var centro := Vector2.ZERO
	for p in contorno:
		centro += p
	centro /= contorno.size()
	var face := PackedVector2Array()
	for p in contorno:
		face.append(p.lerp(centro, 0.078))
	var miolo := largura - 0.0035
	for i in contorno.size():
		var j := (i + 1) % contorno.size()
		var a := contorno[i]
		var b := contorno[j]
		var d := b - a
		var n := Vector3(0, d.x, -d.y).normalized()
		_quad(grupo, _ponto(-miolo, a), _ponto(miolo, a), _ponto(miolo, b), _ponto(-miolo, b), n)
		for lado: float in [-1.0, 1.0]:
			_quad(grupo, _ponto(lado * miolo, a), _ponto(lado * miolo, b),
				_ponto(lado * largura, face[j]), _ponto(lado * largura, face[i]),
				(n + Vector3.RIGHT * lado).normalized())
	for lado: float in [-1.0, 1.0]:
		_painel(grupo, lado, largura, face)


func _painel(grupo: String, lado: float, largura: float, contorno: PackedVector2Array) -> void:
	var indices := Geometry2D.triangulate_polygon(contorno)
	for i in range(0, indices.size(), 3):
		_tri(grupo, _ponto(lado * largura, contorno[indices[i]]),
			_ponto(lado * largura, contorno[indices[i + 1]]), _ponto(lado * largura, contorno[indices[i + 2]]),
			Vector3.RIGHT * lado)


func _ponto(x: float, p: Vector2) -> Vector3:
	return Vector3(x, p.y, p.x)


func _quad(grupo: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	_tri(grupo, a, b, c, normal)
	_tri(grupo, a, c, d, normal)


func _tri(grupo: String, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	if not _lotes.has(grupo):
		var novo := SurfaceTool.new()
		novo.begin(Mesh.PRIMITIVE_TRIANGLES)
		_lotes[grupo] = novo
	Catalogo._tri(_lotes[grupo], a, b, c, normal, normal, normal)


func _adicionar(raiz: Node3D, no: Node3D) -> void:
	raiz.add_child(no)
	no.owner = raiz
