extends SceneTree
## Gera a cena visual da BIATRIX. godot --headless --path . -s ferramentas/gerar_biatrix.gd

const CENA := "res://scenes/biatrix.tscn"
const Energia = preload("res://scripts/energia_biatrix.gd")
const FRENTE := Vector3(0.0, 0.025, -0.478)
const CORES := {
	"Carcaca": Color("#48692F"),
	"Oliva": Color("#748052"),
	"VerdeEscuro": Color("#2E462C"),
	"Grafite": Color("#5F6065"),
	"Sombra": Color("#212629"),
	"EnergiaVerde": Color("#A0D965"),
	"EnergiaEscura": Color("#385737"),
}

var _lotes: Dictionary = {}
var _textura: ImageTexture


func _initialize() -> void:
	var raiz := Node3D.new()
	raiz.name = "BIATRIX"
	_boca()
	_corpo()
	for lado: float in [-1.0, 1.0]:
		_detalhes(raiz, lado)
	_textura = _textura_pixelada()
	for grupo: String in CORES:
		var lote: SurfaceTool = _lotes[grupo]
		lote.index()
		var mi := MeshInstance3D.new()
		mi.name = grupo
		mi.mesh = lote.commit()
		mi.material_override = _material(grupo)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_adicionar(raiz, mi)
	var boca := Marker3D.new()
	boca.name = "Boca"
	boca.position = FRENTE
	_adicionar(raiz, boca)
	var energia := Energia.new()
	energia.name = "Energia"
	_adicionar(raiz, energia)
	var cena := PackedScene.new()
	var erro := cena.pack(raiz)
	if erro == OK:
		erro = ResourceSaver.save(cena, CENA)
	print(CENA, " — ", error_string(erro))
	raiz.free()
	quit(erro)


func _boca() -> void:
	for i in 12:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 0.5) / 12.0)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1.5) / 12.0)
		var cor := "Oliva" if i % 3 == 0 else "VerdeEscuro"
		_anel(cor, a, b, 0.111, 0.134, 0.082, 0.059)
		_anel("Carcaca", a, b, 0.134, 0.134, 0.059, 0.020)
		_anel("Oliva", a, b, 0.134, 0.119, 0.020, 0.0)
		_anel(cor, a, b, 0.119, 0.093, 0.0, 0.0)
		_anel("Sombra", a, b, 0.093, 0.080, 0.0, 0.013, true)
		_anel("EnergiaVerde" if i % 4 != 2 else "EnergiaEscura", a, b, 0.080, 0.075, 0.013, 0.013)
		_anel("VerdeEscuro", a, b, 0.075, 0.071, 0.013, 0.057, true)
		var fundo := FRENTE + Vector3.BACK * 0.057
		Catalogo._tri(_lote("Sombra"), fundo, fundo + a * 0.071, fundo + b * 0.071,
			Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)


func _anel(grupo: String, a: Vector3, b: Vector3, r1: float, r2: float, z1: float, z2: float, interno := false) -> void:
	var p := FRENTE + Vector3.BACK * z1
	var q := FRENTE + Vector3.BACK * z2
	var normal := (a + b).normalized() * (-1.0 if interno else 1.0) * absf(z2 - z1)
	normal = (normal + Vector3.FORWARD * absf(r2 - r1)).normalized()
	_quad(grupo, p + a * r1, p + b * r1, q + b * r2, q + a * r2, normal)


func _corpo() -> void:
	_caixa("Carcaca", Vector3(0.0, 0.025, -0.163), Vector3(0.174, 0.169, 0.492), 0.021)
	_caixa("VerdeEscuro", Vector3(0.0, -0.010, 0.113), Vector3(0.135, 0.115, 0.169), 0.016)
	_caixa("Grafite", Vector3(0.0, 0.025, -0.383), Vector3(0.208, 0.193, 0.037), 0.026)
	_caixa("Grafite", Vector3(0.0, 0.025, 0.037), Vector3(0.184, 0.183, 0.030), 0.023)
	_caixa("Oliva", Vector3(0.0, 0.008, 0.151), Vector3(0.149, 0.161, 0.058), 0.019)
	_caixa("Grafite", Vector3(0.0, 0.008, 0.177), Vector3(0.136, 0.149, 0.026), 0.018)
	_caixa("Oliva", Vector3(0.0, 0.109, -0.302), Vector3(0.075, 0.038, 0.118), 0.012)
	_caixa("VerdeEscuro", Vector3(0.0, -0.070, -0.166), Vector3(0.130, 0.057, 0.310), 0.013)

	# Asa superior vazada e manoplas nos pontos de contato das mãos.
	_caixa("Oliva", Vector3(0.0, 0.143, -0.209), Vector3(0.047, 0.091, 0.035), 0.008, -0.37)
	_caixa("Oliva", Vector3(0.0, 0.143, -0.043), Vector3(0.047, 0.091, 0.036), 0.008, 0.37)
	_caixa("Grafite", Vector3(0.0, 0.179, -0.126), Vector3(0.058, 0.028, 0.159), 0.007)
	for i in 5:
		_caixa("Sombra", Vector3(0.0, 0.193, -0.173 + 0.024 * i), Vector3(0.044, 0.006, 0.007), 0.001)
	_caixa("Grafite", Vector3(0.0, -0.133, -0.272), Vector3(0.063, 0.133, 0.048), 0.008, 0.13)
	for i in 5:
		_caixa("Sombra", Vector3(0.0, -0.094 - 0.020 * i, -0.295 - 0.0025 * i), Vector3(0.060, 0.007, 0.008), 0.002)
	_caixa("Sombra", Vector3(0.0, -0.122, -0.013), Vector3(0.055, 0.138, 0.054), 0.010, 0.28)
	_caixa("VerdeEscuro", Vector3(0.0, -0.139, -0.082), Vector3(0.038, 0.015, 0.079), 0.005)
	_caixa("VerdeEscuro", Vector3(0.0, -0.107, -0.121), Vector3(0.038, 0.070, 0.015), 0.005, -0.20)


func _detalhes(raiz: Node3D, lado: float) -> void:
	_caixa("VerdeEscuro", Vector3(lado * 0.087, 0.025, -0.149), Vector3(0.011, 0.076, 0.265), 0.005)
	_caixa("Grafite", Vector3(lado * 0.067, -0.073, -0.143), Vector3(0.020, 0.031, 0.248), 0.006)
	_caixa("Sombra", Vector3(lado * 0.071, -0.092, -0.124), Vector3(0.025, 0.048, 0.081), 0.008)
	for i in 3:
		_caixa("EnergiaVerde", Vector3(lado * 0.084, -0.092, -0.149 + 0.022 * i), Vector3(0.003, 0.022, 0.008), 0.0008, -0.23)
		_caixa("Sombra", Vector3(lado * 0.088, 0.024, -0.343 + 0.016 * i), Vector3(0.004, 0.044, 0.008), 0.001, -0.25)
		_caixa("Sombra", Vector3(lado * 0.068, 0.017, 0.076 + 0.014 * i), Vector3(0.004, 0.025, 0.006), 0.001, -0.23)
	for z: float in [-0.390, 0.040]:
		for y: float in [-0.029, 0.079]:
			var x := 0.106 if z < 0.0 else 0.094
			_caixa("Sombra", Vector3(lado * x, y, z), Vector3(0.008, 0.010, 0.012), 0.002)
	var nome := Label3D.new()
	nome.name = "MarcaEsquerda" if lado < 0.0 else "MarcaDireita"
	nome.text = "BIATRIX"
	nome.font = SystemFont.new()
	nome.font.font_names = PackedStringArray(["Bahnschrift", "Arial"])
	nome.font.font_weight = 800
	nome.font_size = 80
	nome.pixel_size = 0.00056
	nome.outline_size = 0
	nome.modulate = Color("#DBDFBD")
	nome.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	nome.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	nome.position = Vector3(lado * 0.094, 0.025, -0.150)
	nome.rotation.y = lado * PI * 0.5
	_adicionar(raiz, nome)


func _caixa(grupo: String, pos: Vector3, tam: Vector3, chanfro: float, inclinacao := 0.0) -> void:
	var x := tam.x * 0.5
	var y := tam.y * 0.5
	var z := tam.z * 0.5
	var contorno := [Vector2(x - chanfro, y), Vector2(x, y - chanfro),
		Vector2(x, -y + chanfro), Vector2(x - chanfro, -y), Vector2(-x + chanfro, -y),
		Vector2(-x, -y + chanfro), Vector2(-x, y - chanfro), Vector2(-x + chanfro, y)]
	var giro := Basis(Vector3.RIGHT, inclinacao)
	for i in contorno.size():
		var a: Vector2 = contorno[i]
		var b: Vector2 = contorno[(i + 1) % contorno.size()]
		var n := giro * Vector3(a.y - b.y, b.x - a.x, 0).normalized()
		var af := pos + giro * Vector3(a.x, a.y, -z)
		var bf := pos + giro * Vector3(b.x, b.y, -z)
		var ab := pos + giro * Vector3(a.x, a.y, z)
		var bb := pos + giro * Vector3(b.x, b.y, z)
		_quad(grupo, af, bf, bb, ab, n)
		var frente := giro * Vector3.FORWARD
		Catalogo._tri(_lote(grupo), pos + frente * z, af, bf, frente, frente, frente)
		Catalogo._tri(_lote(grupo), pos - frente * z, ab, bb, -frente, -frente, -frente)


func _quad(grupo: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	var lote := _lote(grupo)
	Catalogo._tri(lote, a, b, c, n, n, n)
	Catalogo._tri(lote, a, c, d, n, n, n)


func _lote(grupo: String) -> SurfaceTool:
	if not _lotes.has(grupo):
		var lote := SurfaceTool.new()
		lote.begin(Mesh.PRIMITIVE_TRIANGLES)
		_lotes[grupo] = lote
	return _lotes[grupo]


func _textura_pixelada() -> ImageTexture:
	var img := Image.create_empty(128, 128, false, Image.FORMAT_RGB8)
	var ruido := FastNoiseLite.new()
	ruido.seed = 821
	ruido.frequency = 0.17
	for y in img.get_height():
		for x in img.get_width():
			var n := ruido.get_noise_2d(x, y)
			var trama := 0.055 if (x + y) % 2 == 0 else 0.0
			var tom := clampf(snappedf(0.83 + n * 0.20 + trama, 0.05), 0.0, 1.0)
			img.set_pixel(x, y, Color(tom, tom, tom))
	return ImageTexture.create_from_image(img)


func _material(grupo: String) -> StandardMaterial3D:
	var cor: Color = CORES[grupo]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 1.0
	if grupo == "EnergiaVerde" or grupo == "EnergiaEscura":
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		mat.albedo_texture = _textura
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE * 3.1
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.emission_enabled = true
		mat.emission = cor
		mat.emission_energy_multiplier = 0.26
	return mat


func _adicionar(raiz: Node3D, no: Node3D) -> void:
	raiz.add_child(no)
	no.owner = raiz
