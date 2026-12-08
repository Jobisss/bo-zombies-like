extends SceneTree
## Gera a cena low-poly da Metralhaping.
## godot --headless --path . -s ferramentas/gerar_metralhaping.gd

const CENA := "res://scenes/metralhaping.tscn"
const EXTENSAO_FRENTE := 0.112
const BOCA := Vector3(0, -0.005, -0.276 - EXTENSAO_FRENTE)
const CORES := {
	"Carcaca": Color(Armas.COR_METRALHAPING),
	"Aba": Color("#3E6EB0"),
	"BordaBone": Color("#344866"),
	"Costura": Color("#4F5874"),
	"Bone": Color("#222D4C"),
	"Grafite": Color("#383D4C"),
	"Escuro": Color("#202635"),
	"Filete": Color("#648CAC"),
	"Desgaste": Color("#8290A1"),
	"Marfim": Color("#DED2AF"),
}

var _lotes: Dictionary = {}


func _initialize() -> void:
	var raiz := Node3D.new()
	raiz.name = "Metralhaping"
	_corpo()
	_cano()
	_bone_do_ping()
	for lado: float in [-1.0, 1.0]:
		_identidade(raiz, lado)
	var boca := Marker3D.new()
	boca.name = "Boca"
	boca.position = BOCA
	_anexar(raiz, boca)

	for grupo in CORES:
		var lote: SurfaceTool = _lotes[grupo]
		lote.index()
		var malha := MeshInstance3D.new()
		malha.name = grupo
		malha.mesh = _texturar(lote.commit()) if grupo in ["Carcaca", "Bone", "Aba"] else lote.commit()
		malha.mesh.resource_name = grupo
		malha.material_override = _material(grupo)
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_anexar(raiz, malha)

	var cena := PackedScene.new()
	var erro := cena.pack(raiz)
	if erro == OK:
		erro = ResourceSaver.save(cena, CENA)
	print(CENA, " — ", error_string(erro))
	raiz.free()
	quit(erro)


func _corpo() -> void:
	_prisma_lateral("Carcaca", 0.037, [
		Vector2(-0.258 - EXTENSAO_FRENTE, 0.001), Vector2(-0.243 - EXTENSAO_FRENTE, 0.021), Vector2(0.049, 0.025),
		Vector2(0.058, 0.014), Vector2(0.047, -0.014), Vector2(-0.017, -0.026),
		Vector2(-0.085, -0.031), Vector2(-0.304, -0.043), Vector2(-0.246 - EXTENSAO_FRENTE, -0.035),
		Vector2(-0.258 - EXTENSAO_FRENTE, -0.020),
	])
	_prisma_lateral("Grafite", 0.033, [
		Vector2(-0.247 - EXTENSAO_FRENTE, -0.038), Vector2(-0.319, -0.028), Vector2(-0.106, -0.028),
		Vector2(-0.088, -0.021), Vector2(-0.080, -0.035), Vector2(-0.103, -0.049),
		Vector2(-0.126, -0.055), Vector2(-0.326, -0.064), Vector2(-0.248 - EXTENSAO_FRENTE, -0.052),
	])
	_prisma_lateral("Aba", 0.031, [
		Vector2(-0.247 - EXTENSAO_FRENTE, -0.050), Vector2(-0.327, -0.058), Vector2(-0.128, -0.049),
		Vector2(-0.117, -0.054), Vector2(-0.129, -0.060), Vector2(-0.326, -0.069),
		Vector2(-0.240 - EXTENSAO_FRENTE, -0.064),
	])
	_prisma_lateral("Grafite", 0.028, [
		Vector2(-0.003, 0.022), Vector2(0.008, 0.033), Vector2(0.045, 0.035),
		Vector2(0.055, 0.028), Vector2(0.049, 0.022),
	])
	_coronha()

	_perfil("Escuro", Vector3(0.049, 0.110, 0.051), Vector3(0, -0.078, 0.036), -0.25)
	_perfil("Grafite", Vector3(0.054, 0.012, 0.058), Vector3(0, -0.130, 0.051), -0.18)
	_barra("Grafite", Vector3(0, -0.069, -0.055), Vector3(0, -0.078, 0.025), 0.029, 0.011)
	_barra("Grafite", Vector3(0, -0.070, -0.055), Vector3(0, -0.035, -0.080), 0.029, 0.013)
	_perfil("Grafite", Vector3(0.012, 0.026, 0.014), Vector3(0, -0.047, -0.036), 0.30)


func _coronha() -> void:
	var fora := [
		Vector2(0.039, 0.020), Vector2(0.155, 0.026),
		Vector2(0.164, 0.018), Vector2(0.134, -0.062),
		Vector2(0.120, -0.075), Vector2(0.024, -0.038),
	]
	var dentro := [
		Vector2(0.066, 0.006), Vector2(0.145, 0.010),
		Vector2(0.145, 0.004), Vector2(0.124, -0.046),
		Vector2(0.117, -0.054), Vector2(0.051, -0.028),
	]
	for i in fora.size():
		var j := (i + 1) % fora.size()
		for lado: float in [-1.0, 1.0]:
			_painel("Bone", lado, 0.023, [fora[i], fora[j], dentro[j], dentro[i]])
		var normal := _normal_lateral(fora[i], fora[j])
		_quad("Grafite", _ponto_lateral(-0.023, fora[i]), _ponto_lateral(0.023, fora[i]),
			_ponto_lateral(0.023, fora[j]), _ponto_lateral(-0.023, fora[j]), normal)
		_quad("Escuro", _ponto_lateral(-0.023, dentro[i]), _ponto_lateral(0.023, dentro[i]),
			_ponto_lateral(0.023, dentro[j]), _ponto_lateral(-0.023, dentro[j]),
			-_normal_lateral(dentro[i], dentro[j]))


func _cano() -> void:
	_perfil("Grafite", Vector3(0.058, 0.050, 0.021), BOCA + Vector3(0, 0, 0.024))
	# Uma boca escura e rebaixada, com fundo cego, para a leitura da silhueta.
	for i in 12:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 12.0)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1) / 12.0)
		var fim := BOCA + Vector3(0, 0, 0.001)
		var base := BOCA + Vector3(0, 0, 0.014)
		var fundo := BOCA + Vector3(0, 0, 0.013)
		_quad("Grafite", base + a * 0.018, base + b * 0.018,
			fim + b * 0.015, fim + a * 0.015, (a + b + Vector3.FORWARD).normalized())
		_quad("Filete", fim + a * 0.015, fim + b * 0.015,
			fim + b * 0.0105, fim + a * 0.0105, Vector3.FORWARD)
		_quad("Escuro", fim + a * 0.0105, fim + b * 0.0105,
			fundo + b * 0.009, fundo + a * 0.009, -(a + b).normalized())
		_tri("Escuro", fundo, fundo + a * 0.009, fundo + b * 0.009, Vector3.FORWARD)


func _bone_do_ping() -> void:
	var base := Vector3(0, 0.020, -0.100)
	var faixas := [0.0, 0.11, 0.35, 0.62, 0.90, 1.18]
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		for j in range(faixas.size() - 1):
			var p := _copa(base, a, faixas[j])
			var q := _copa(base, b, faixas[j])
			var r := _copa(base, b, faixas[j + 1])
			var s := _copa(base, a, faixas[j + 1])
			var n := ((p + q + r + s) * 0.25 - base).normalized()
			_quad("BordaBone" if j == 0 else "Bone", p, q, r, s, n)
		var topo := _copa(base, a, PI * 0.5)
		var ultimo: float = faixas.back()
		_tri("Bone", _copa(base, a, ultimo), _copa(base, b, ultimo), topo, Vector3.UP)
	for giro: float in [0.0, TAU / 4.0, TAU / 2.0, 3.0 * TAU / 4.0]:
		for i in range(1, faixas.size() - 1):
			var p := _costura_copa(base, giro - 0.023, faixas[i])
			var q := _costura_copa(base, giro + 0.023, faixas[i])
			var r := _costura_copa(base, giro + 0.023, faixas[i + 1])
			var s := _costura_copa(base, giro - 0.023, faixas[i + 1])
			_quad("Costura", p, q, r, s, ((p + q + r + s) * 0.25 - base).normalized())
	_botao_do_bone(base + Vector3.UP * 0.053)
	for lado: float in [-1.0, 1.0]:
		_perfil("BordaBone", Vector3(0.011, 0.007, 0.106),
			Vector3(lado * 0.040, 0.025, -0.074), 0.02)

	var espessura := Vector3(0, 0.0045, 0)
	for i in 10:
		var s := -1.0 + i * 0.2
		var t := s + 0.2
		for j in 3:
			var f := j / 3.0
			var g := (j + 1) / 3.0
			var a := _aba(s, f)
			var b := _aba(t, f)
			var c := _aba(t, g)
			var d := _aba(s, g)
			var n := (b - a).cross(d - a).normalized()
			_quad("Aba", a, b, c, d, n)
			_quad("Bone", a - espessura, b - espessura, c - espessura, d - espessura, -n)
			if j == 2:
				_quad("BordaBone", d, c, c - espessura, d - espessura, Vector3.FORWARD)
			if i == 0:
				_quad("BordaBone", a, d, d - espessura, a - espessura, Vector3.LEFT)
			if i == 9:
				_quad("BordaBone", c, b, b - espessura, c - espessura, Vector3.RIGHT)


func _copa(base: Vector3, giro: float, faixa: float) -> Vector3:
	return base + Vector3(0.044 * cos(giro) * cos(faixa), 0.053 * sin(faixa),
		0.093 * sin(giro) * cos(faixa))


func _costura_copa(base: Vector3, giro: float, faixa: float) -> Vector3:
	var p := _copa(base, giro, faixa)
	return p + (p - base).normalized() * 0.0010


func _botao_do_bone(base: Vector3) -> void:
	var topo := base + Vector3.UP * 0.005
	for i in 10:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 10.0)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 10.0)
		_quad("Aba", base + a * 0.009, base + b * 0.009, topo + b * 0.006,
			topo + a * 0.006, (a + b + Vector3.UP).normalized())
		_tri("Aba", topo, topo + a * 0.006, topo + b * 0.006, Vector3.UP)


func _aba(lado: float, frente: float) -> Vector3:
	var x := lado * lerpf(0.031, 0.048, frente)
	var curva := lado * lado
	var y := 0.045 - frente * 0.008 - curva * 0.015
	var z := lerpf(-0.151, -0.244, frente) + curva * lerpf(0.007, 0.038, frente)
	return Vector3(x, y, z)


func _identidade(raiz: Node3D, lado: float) -> void:
	_painel("Escuro", lado, 0.0378, [
		Vector2(-0.193, 0.003), Vector2(-0.138, 0.003), Vector2(-0.127, -0.019),
		Vector2(-0.186, -0.019), Vector2(-0.197, -0.013),
	])
	_painel("Marfim", lado, 0.0385, [
		Vector2(-0.187, -0.004), Vector2(-0.167, -0.009),
		Vector2(-0.170, -0.014), Vector2(-0.183, -0.013),
	])
	_painel("Marfim", lado, 0.0385, [
		Vector2(-0.162, -0.009), Vector2(-0.142, -0.004),
		Vector2(-0.147, -0.013), Vector2(-0.160, -0.014),
	])
	_painel("Filete", lado, 0.0378, [
		Vector2(-0.330, -0.029), Vector2(-0.144, -0.029), Vector2(-0.130, -0.022),
		Vector2(-0.037, -0.022), Vector2(0.023, -0.014), Vector2(0.023, -0.017),
		Vector2(-0.037, -0.025), Vector2(-0.129, -0.025),
		Vector2(-0.144, -0.032), Vector2(-0.330, -0.032),
	])
	for i in 3:
		var z := 0.015 + 0.008 * i
		_painel("Escuro", lado, 0.0378, [
			Vector2(z, -0.014), Vector2(z + 0.0035, -0.014),
			Vector2(z + 0.008, 0.005), Vector2(z + 0.0045, 0.005),
		])
	for lasca: Vector3 in [
		Vector3(-0.336, 0.016, 0.011), Vector3(-0.305, 0.017, 0.006),
		Vector3(-0.104, 0.017, 0.015), Vector3(-0.019, 0.018, 0.008),
		Vector3(0.028, 0.018, 0.010), Vector3(-0.205, -0.034, 0.010),
		Vector3(-0.161, -0.035, 0.016),
	]:
		_painel("Desgaste", lado, 0.0379, [
			Vector2(lasca.x, lasca.y), Vector2(lasca.x + lasca.z, lasca.y + 0.001),
			Vector2(lasca.x + lasca.z * 0.7, lasca.y - 0.0016),
			Vector2(lasca.x + 0.001, lasca.y - 0.0012),
		])
	var texto := Label3D.new()
	texto.name = "NomeEsquerdo" if lado < 0.0 else "NomeDireito"
	texto.text = Armas.NOME_METRALHAPING.to_upper()
	texto.font_size = 96
	texto.pixel_size = 0.00017
	texto.outline_size = 3
	texto.outline_modulate = CORES["Marfim"]
	texto.modulate = CORES["Marfim"]
	texto.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	texto.position = Vector3(lado * 0.0386, -0.004, -0.049)
	texto.rotation.y = lado * PI * 0.5
	_anexar(raiz, texto)


func _prisma_lateral(grupo: String, largura: float, contorno: PackedVector2Array) -> void:
	var centro := Vector2.ZERO
	for p in contorno:
		centro += p
	centro /= contorno.size()
	var face := PackedVector2Array()
	for p in contorno:
		face.append(p.lerp(centro, 0.085))
	for i in contorno.size():
		var j := (i + 1) % contorno.size()
		var a := contorno[i]
		var b := contorno[j]
		var normal := _normal_lateral(a, b)
		_quad(grupo, _ponto_lateral(-largura + 0.004, a), _ponto_lateral(largura - 0.004, a),
			_ponto_lateral(largura - 0.004, b), _ponto_lateral(-largura + 0.004, b), normal)
		for lado: float in [-1.0, 1.0]:
			var interno := lado * (largura - 0.004)
			var externo := lado * largura
			_quad(grupo, _ponto_lateral(interno, a), _ponto_lateral(interno, b),
				_ponto_lateral(externo, face[j]), _ponto_lateral(externo, face[i]),
				(normal + Vector3.RIGHT * lado).normalized())
	for lado: float in [-1.0, 1.0]:
		_painel(grupo, lado, largura, face)


func _ponto_lateral(x: float, p: Vector2) -> Vector3:
	return Vector3(x, p.y, p.x)


func _normal_lateral(a: Vector2, b: Vector2) -> Vector3:
	var d := b - a
	return Vector3(0, d.x, -d.y).normalized()


func _material(grupo: String) -> StandardMaterial3D:
	var cor: Color = CORES[grupo]
	var mat := StandardMaterial3D.new()
	mat.resource_name = grupo
	mat.albedo_color = cor
	mat.roughness = 0.88
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 0.27
	if grupo in ["Carcaca", "Bone", "Aba"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 482
		var img := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				var tom := rng.randf_range(0.90, 1.0)
				img.set_pixel(x, y, Color(tom, tom, tom))
		img.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.uv1_scale = Vector3(4.2, 4.2, 1)
	return mat


func _texturar(malha: ArrayMesh) -> ArrayMesh:
	var dados := malha.surface_get_arrays(0)
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = dados[Mesh.ARRAY_NORMAL]
	var uv := PackedVector2Array()
	for i in pontos.size():
		var p := pontos[i]
		var n := normais[i].abs()
		if n.y >= maxf(n.x, n.z):
			uv.append(Vector2(p.x, p.z))
		elif n.x >= n.z:
			uv.append(Vector2(p.z, p.y))
		else:
			uv.append(Vector2(p.x, p.y))
	dados[Mesh.ARRAY_TEX_UV] = uv
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	return nova


func _painel(grupo: String, lado: float, plano: float, contorno: PackedVector2Array) -> void:
	var vertices := PackedVector3Array()
	for par in contorno:
		vertices.append(Vector3(lado * plano, par.y, par.x))
	var indices := Geometry2D.triangulate_polygon(contorno)
	for i in range(0, indices.size(), 3):
		_tri(grupo, vertices[indices[i]], vertices[indices[i + 1]], vertices[indices[i + 2]],
			Vector3.RIGHT * lado)


func _barra(grupo: String, a: Vector3, b: Vector3, largura: float, espessura: float) -> void:
	var d := b - a
	_perfil(grupo, Vector3(largura, espessura, d.length() + 0.008),
		a.lerp(b, 0.5), atan2(-d.y, d.z))


func _perfil(grupo: String, tamanho: Vector3, pos: Vector3, giro: float = 0.0) -> void:
	var st := SurfaceTool.new()
	st.create_from(Catalogo._malha_perfil(tamanho), 0)
	st.deindex()
	_lote(grupo).append_from(st.commit(), 0, Transform3D(Basis(Vector3.RIGHT, giro), pos))


func _quad(grupo: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	_tri(grupo, a, b, c, normal)
	_tri(grupo, a, c, d, normal)


func _tri(grupo: String, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	Catalogo._tri(_lote(grupo), a, b, c, normal, normal, normal)


func _lote(grupo: String) -> SurfaceTool:
	if not _lotes.has(grupo):
		var lote := SurfaceTool.new()
		lote.begin(Mesh.PRIMITIVE_TRIANGLES)
		_lotes[grupo] = lote
	return _lotes[grupo]


func _anexar(raiz: Node3D, filho: Node3D) -> void:
	raiz.add_child(filho)
	filho.owner = raiz
