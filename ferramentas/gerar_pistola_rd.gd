extends SceneTree
## Gera a cena leve da Pistola RD a partir da arte aprovada.
## godot --headless --path . -s ferramentas/gerar_pistola_rd.gd

const CENA := "res://scenes/pistola_rd.tscn"
const PONTA := Vector3(0, 0.008, -0.306)
const CORES := {
	"Carcaca": Color(Armas.COR_PISTOLA),
	"Estrutura": Color("#3D624D"),
	"Painel": Color("#294D3E"),
	"Filete": Color("#779A77"),
	"Empunhadura": Color("#303432"),
	"TexturaGrip": Color("#3C403B"),
	"Metal": Color("#363E3B"),
	"Abertura": Color("#171C1A"),
	"Marfim": Color("#EFE2BF"),
}

var _lotes: Dictionary = {}


func _initialize() -> void:
	var rd := Node3D.new()
	rd.name = "PistolaRD"
	_carroceria()
	_cano()
	_empunhadura()
	_mira()
	var boca := Marker3D.new()
	boca.name = "Boca"
	boca.position = PONTA
	_anexar(rd, boca)

	for grupo in CORES:
		var lote: SurfaceTool = _lotes[grupo]
		lote.index()
		var malha := MeshInstance3D.new()
		malha.name = grupo
		malha.mesh = lote.commit()
		malha.mesh.resource_name = grupo
		malha.material_override = _material(grupo)
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_anexar(rd, malha)

	var cena := PackedScene.new()
	var erro := cena.pack(rd)
	if erro == OK:
		erro = ResourceSaver.save(cena, CENA)
	print(CENA, " — ", error_string(erro))
	rd.free()
	quit(erro)


func _carroceria() -> void:
	_perfil("Carcaca", Vector3(0.087, 0.059, 0.298), Vector3(0, 0.014, -0.104))
	_perfil("Estrutura", Vector3(0.090, 0.029, 0.294), Vector3(0, -0.022, -0.104))
	_perfil("Carcaca", Vector3(0.084, 0.018, 0.116), Vector3(0, -0.033, -0.017))
	_perfil("Estrutura", Vector3(0.064, 0.040, 0.004), Vector3(0, 0.007, 0.046))
	_perfil("Carcaca", Vector3(0.069, 0.056, 0.010), Vector3(0, 0.008, -0.253))

	for lado: float in [-1.0, 1.0]:
		_lateral("Painel", lado * 0.0455, [
			Vector2(-0.248, 0.032), Vector2(0.039, 0.032), Vector2(0.039, -0.015),
			Vector2(-0.028, -0.015), Vector2(-0.047, -0.029), Vector2(-0.166, -0.029),
			Vector2(-0.180, -0.021), Vector2(-0.248, -0.021),
		])
		_lateral("Filete", lado * 0.0464, [
			Vector2(-0.244, 0.030), Vector2(0.036, 0.030),
			Vector2(0.036, 0.0287), Vector2(-0.244, 0.0287),
		])
		_lateral("Filete", lado * 0.0464, [
			Vector2(-0.244, -0.017), Vector2(-0.180, -0.017),
			Vector2(-0.165, -0.026), Vector2(-0.048, -0.026),
			Vector2(-0.029, -0.012), Vector2(0.036, -0.012),
			Vector2(0.036, -0.0133), Vector2(-0.0285, -0.0133),
			Vector2(-0.0475, -0.0273), Vector2(-0.1655, -0.0273),
			Vector2(-0.1805, -0.0183), Vector2(-0.244, -0.0183),
		])
		for i in 3:
			var z := -0.023 + 0.016 * i
			_lateral("Carcaca", lado * 0.0464, [
				Vector2(z, -0.006), Vector2(z + 0.007, -0.006),
				Vector2(z + 0.022, 0.023), Vector2(z + 0.015, 0.023),
			])
		_marca_rd(lado)


func _marca_rd(lado: float) -> void:
	# Letras chanfradas pintadas na lateral. Coordenadas no plano da arte.
	_letra(lado, [Vector2(0, 0), Vector2(0.27, 0), Vector2(0.27, 1), Vector2(0, 1)])
	_letra(lado, [
		Vector2(0.25, 1), Vector2(0.77, 1), Vector2(0.94, 0.85), Vector2(0.94, 0.57),
		Vector2(0.76, 0.42), Vector2(0.25, 0.42), Vector2(0.25, 0.62), Vector2(0.65, 0.62),
		Vector2(0.69, 0.66), Vector2(0.69, 0.76), Vector2(0.65, 0.80), Vector2(0.25, 0.80),
	])
	_letra(lado, [Vector2(0.38, 0.47), Vector2(0.71, 0.47), Vector2(1.0, 0), Vector2(0.68, 0)])
	var d_externo := [Vector2(1.08, 0), Vector2(1.72, 0), Vector2(2.0, 0.24),
		Vector2(2.0, 0.78), Vector2(1.75, 1), Vector2(1.08, 1)]
	var d_interno := [Vector2(1.35, 0.21), Vector2(1.62, 0.21), Vector2(1.73, 0.31),
		Vector2(1.73, 0.69), Vector2(1.63, 0.79), Vector2(1.35, 0.79)]
	for i in d_externo.size():
		var j := (i + 1) % d_externo.size()
		_letra(lado, [d_externo[i], d_externo[j], d_interno[j], d_interno[i]])


func _letra(lado: float, pontos: PackedVector2Array) -> void:
	var contorno := PackedVector2Array()
	for p in pontos:
		var z := -0.117 - lado * (p.x + p.y * 0.18 - 1.09) * 0.049
		contorno.append(Vector2(z, -0.020 + p.y * 0.044))
	_lateral("Marfim", lado * 0.0464, contorno)


func _cano() -> void:
	# Volume cenográfico com um rebaixo escuro na face, fechado no fundo.
	var frente := Basis.from_euler(Vector3(PI * 0.5, 0, 0))
	var tubo := CylinderMesh.new()
	tubo.height = 0.056
	tubo.top_radius = 0.016
	tubo.bottom_radius = 0.015
	tubo.radial_segments = 12
	tubo.rings = 0
	tubo.cap_bottom = false
	var centro_tubo := PONTA + Vector3(0, 0, tubo.height * 0.5 + 0.001)
	_adicionar_malha("Metal", tubo, Transform3D(frente, centro_tubo))

	for i in 12:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 12.0)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1) / 12.0)
		var borda := PONTA + Vector3(0, 0, 0.001)
		var centro := PONTA + Vector3(0, 0, 0.013)
		_quadrilatero("Metal", borda + a * 0.015, borda + b * 0.015,
			borda + b * 0.009, borda + a * 0.009, Vector3.FORWARD)
		_quadrilatero("Abertura", borda + a * 0.009, borda + b * 0.009,
			centro + b * 0.008, centro + a * 0.008, -(a + b).normalized())
		_triangulo("Abertura", centro, centro + a * 0.008, centro + b * 0.008, Vector3.FORWARD)


func _empunhadura() -> void:
	_perfil("Empunhadura", Vector3(0.068, 0.119, 0.073), Vector3(0, -0.082, 0.018), -0.28)
	for lado: float in [-1.0, 1.0]:
		_perfil("TexturaGrip", Vector3(0.006, 0.091, 0.059),
			Vector3(lado * 0.033, -0.081, 0.020), -0.28)
	_perfil("Carcaca", Vector3(0.078, 0.017, 0.082), Vector3(0, -0.138, 0.035), -0.15)
	_perfil("Estrutura", Vector3(0.037, 0.013, 0.068), Vector3(0, -0.079, -0.057))
	_perfil("Estrutura", Vector3(0.036, 0.051, 0.012), Vector3(0, -0.052, -0.089), 0.13)
	_perfil("Metal", Vector3(0.014, 0.035, 0.014), Vector3(0, -0.056, -0.046), 0.27)


func _mira() -> void:
	_perfil("Metal", Vector3(0.022, 0.009, 0.027), Vector3(0, 0.044, -0.221))
	_perfil("Empunhadura", Vector3(0.014, 0.014, 0.018), Vector3(0, 0.052, -0.221))
	_perfil("Filete", Vector3(0.010, 0.002, 0.013), Vector3(0, 0.060, -0.221))
	_perfil("Marfim", Vector3(0.005, 0.004, 0.002), Vector3(0, 0.055, -0.211))

	_perfil("Metal", Vector3(0.062, 0.008, 0.027), Vector3(0, 0.044, 0.024))
	for lado: float in [-1.0, 1.0]:
		_perfil("Empunhadura", Vector3(0.019, 0.015, 0.022), Vector3(lado * 0.020, 0.052, 0.024))
		_perfil("Filete", Vector3(0.016, 0.002, 0.015), Vector3(lado * 0.020, 0.060, 0.024))
		_perfil("Marfim", Vector3(0.009, 0.004, 0.002), Vector3(lado * 0.020, 0.054, 0.036))


func _material(grupo: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	var cor: Color = CORES[grupo]
	material.resource_name = grupo
	material.albedo_color = cor
	material.roughness = 0.84
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	material.emission_enabled = true
	material.emission = cor
	material.emission_energy_multiplier = 0.22
	if grupo == "TexturaGrip":
		var imagem := Image.create_empty(16, 16, true, Image.FORMAT_RGBA8)
		for y in imagem.get_height():
			for x in imagem.get_width():
				var tom := 0.77 if (x + y) % 2 == 0 else 1.0
				imagem.set_pixel(x, y, Color(tom, tom, tom, 1))
		imagem.generate_mipmaps()
		material.albedo_texture = ImageTexture.create_from_image(imagem)
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		material.uv1_scale = Vector3(13, 13, 1)
	return material


func _lateral(grupo: String, x: float, contorno: PackedVector2Array) -> void:
	var indices := Geometry2D.triangulate_polygon(contorno)
	for i in range(0, indices.size(), 3):
		var a := contorno[indices[i]]
		var b := contorno[indices[i + 1]]
		var c := contorno[indices[i + 2]]
		_triangulo(grupo, Vector3(x, a.y, a.x), Vector3(x, b.y, b.x),
			Vector3(x, c.y, c.x), Vector3.RIGHT * signf(x))


func _perfil(grupo: String, tam: Vector3, pos: Vector3, giro: float = 0.0) -> void:
	var transformacao := Transform3D(Basis(Vector3.RIGHT, giro), pos)
	_adicionar_malha(grupo, Catalogo._malha_perfil(tam), transformacao)


func _adicionar_malha(grupo: String, malha: Mesh, transformacao: Transform3D) -> void:
	# O lote só ganha índices depois de receber também os triângulos dos detalhes.
	var origem := SurfaceTool.new()
	origem.create_from(malha, 0)
	origem.deindex()
	_lote(grupo).append_from(origem.commit(), 0, transformacao)


func _quadrilatero(grupo: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_triangulo(grupo, a, b, c, n)
	_triangulo(grupo, a, c, d, n)


func _triangulo(grupo: String, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	Catalogo._tri(_lote(grupo), a, b, c, n, n, n)


func _lote(grupo: String) -> SurfaceTool:
	if not _lotes.has(grupo):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_lotes[grupo] = st
	return _lotes[grupo]


func _anexar(rd: Node3D, filho: Node3D) -> void:
	rd.add_child(filho)
	filho.owner = rd
