class_name ItensPerk
extends RefCounted
## O item 3D de cada vantagem (sai da máquina e vai para a mão) e o ícone em adesivo dela.
## Malha única por item, cor no vértice, faces chapadas: 1 desenho cada. Medidas do tamanho da mão;
## o eixo da pegada é o Y, com a origem no meio do punho fechado.
##   Café Coado: copo com tampa · Fibra Blindada: placa em escudo com coração ·
##   Banda Larga: latinha com asas · Ping Baixo: cronômetro com raio.

const PASTA_ICONES := "res://dados/hud/perks/"
const TINTA := Color("#2A1B2E")
const CREME := Color("#FFF3DC")
const AMARELO := Color("#FFCF3F")
const LADOS := 12

static var _malhas: Dictionary = {}
static var _icones: Dictionary = {}
static var _mat: ShaderMaterial


## O adesivo com mipmaps feitos aqui: ele aparece pequeno no HUD e longe no mapa, e a configuração
## de importação não vai para o git.
static func icone(arquivo: String) -> Texture2D:
	if not _icones.has(arquivo):
		var caminho := PASTA_ICONES + arquivo + ".png"
		_icones[arquivo] = null
		if ResourceLoader.exists(caminho):
			var img := (load(caminho) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			_icones[arquivo] = ImageTexture.create_from_image(img)
		else:
			push_warning("Falta o ícone %s" % caminho)
	return _icones[arquivo]


static func criar(efeito: String) -> MeshInstance3D:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Zumbi.shader()
		_mat.set_shader_parameter("luz_amb", Vector3.ONE * 0.80)
	var mi := MeshInstance3D.new()
	mi.name = "ItemPerk"
	mi.mesh = malha(efeito)
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Luz do item sempre vindo de trás do ombro do jogador (senão a frente fica no escuro).
static func iluminar(camera: Basis) -> void:
	_mat.set_shader_parameter("luz_dir", (camera.z + camera.y * 0.8 - camera.x * 0.45).normalized())


static func malha(efeito: String) -> ArrayMesh:
	if not _malhas.has(efeito):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match efeito:
			"recarga": _copo(st)
			"vida": _escudo(st)
			"velocidade": _lata(st)
			_: _cronometro(st)
		_malhas[efeito] = st.commit()
	return _malhas[efeito]


# ------------------------------------------------------------------ formas
## Tronco de cone em pé, com tampas.
static func _tronco(st: SurfaceTool, y0: float, r0: float, y1: float, r1: float, cor: Color) -> void:
	st.set_color(cor)
	var dentro := Vector3(0, (y0 + y1) * 0.5, 0)
	for i in LADOS:
		var a := Vector3(cos(TAU * i / LADOS), 0, sin(TAU * i / LADOS))
		var b := Vector3(cos(TAU * (i + 1) / LADOS), 0, sin(TAU * (i + 1) / LADOS))
		var a0 := a * r0 + Vector3.UP * y0
		var b0 := b * r0 + Vector3.UP * y0
		var a1 := a * r1 + Vector3.UP * y1
		var b1 := b * r1 + Vector3.UP * y1
		ModeloItens._tri(st, a0, b0, b1, dentro)
		ModeloItens._tri(st, a0, b1, a1, dentro)
		ModeloItens._tri(st, Vector3.UP * y1, a1, b1, dentro)
		ModeloItens._tri(st, Vector3.UP * y0, b0, a0, dentro)


## Placa de contorno convexo (em leque a partir do meio), de z0 a z1.
static func _placa(st: SurfaceTool, pts: Array, z0: float, z1: float, cor: Color, borda: Color) -> void:
	var meio := Vector2.ZERO
	for p: Vector2 in pts:
		meio += p / pts.size()
	var dentro := Vector3(meio.x, meio.y, (z0 + z1) * 0.5)
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var af := Vector3(a.x, a.y, z1)
		var bf := Vector3(b.x, b.y, z1)
		var at := Vector3(a.x, a.y, z0)
		var bt := Vector3(b.x, b.y, z0)
		st.set_color(cor)
		ModeloItens._tri(st, Vector3(meio.x, meio.y, z1), af, bf, dentro)
		ModeloItens._tri(st, Vector3(meio.x, meio.y, z0), bt, at, dentro)
		st.set_color(borda)
		ModeloItens._tri(st, at, bt, bf, dentro)
		ModeloItens._tri(st, at, bf, af, dentro)


static func _escalar(pts: Array, k: float) -> Array:
	return pts.map(func(p: Vector2) -> Vector2: return p * k)


static func _copo(st: SurfaceTool) -> void:
	_tronco(st, -0.075, 0.034, -0.045, 0.037, CREME)
	_tronco(st, -0.045, 0.039, 0.035, 0.046, Color("#C98B5A"))
	_tronco(st, 0.035, 0.045, 0.062, 0.047, CREME)
	_tronco(st, 0.062, 0.052, 0.076, 0.052, Color("#6E412E"))
	_tronco(st, 0.076, 0.045, 0.090, 0.040, Color("#8F5A3C"))


static func _escudo(st: SurfaceTool) -> void:
	var c := [Vector2(0, 0.105), Vector2(0.045, 0.088), Vector2(0.085, 0.080), Vector2(0.085, 0.005),
		Vector2(0.060, -0.055), Vector2(0, -0.105), Vector2(-0.060, -0.055), Vector2(-0.085, 0.005),
		Vector2(-0.085, 0.080), Vector2(-0.045, 0.088)]
	_placa(st, c, -0.012, 0.010, Color("#C8405C"), Color("#8E2C46"))
	_placa(st, _escalar(c, 0.84), 0.010, 0.014, Color("#7FF0E0"), Color("#4FB8AE"))
	_placa(st, _escalar(c, 0.72), 0.014, 0.018, Color("#F0607A"), Color("#C8405C"))
	# coração: dois gomos e a ponta
	for lado: float in [-1.0, 1.0]:
		_placa(st, [Vector2(0, 0.026), Vector2(lado * 0.014, 0.040), Vector2(lado * 0.030, 0.038),
			Vector2(lado * 0.040, 0.022), Vector2(lado * 0.036, 0.002), Vector2(0, -0.036)],
			0.018, 0.026, CREME, Color("#D8C6A8"))
	st.set_color(Color("#E0405C"))
	ModeloItens.caixa(st, Vector3(0, 0.006, 0.027), Vector3(0.010, 0.036, 0.004), 0.0)
	ModeloItens.caixa(st, Vector3(0, 0.006, 0.027), Vector3(0.036, 0.010, 0.004), 0.0)


static func _lata(st: SurfaceTool) -> void:
	_tronco(st, -0.078, 0.027, -0.066, 0.035, Color("#B9C6D2"))
	_tronco(st, -0.066, 0.036, 0.060, 0.036, Color("#45A9DC"))
	_tronco(st, -0.020, 0.0375, -0.006, 0.0375, AMARELO)
	_tronco(st, 0.060, 0.035, 0.074, 0.028, Color("#DCE6EE"))
	st.set_color(Color("#8C99A6"))
	ModeloItens.caixa(st, Vector3(0, 0.076, 0.008), Vector3(0.012, 0.003, 0.022), 0.0)
	# asas: três penas de cada lado
	for lado: float in [-1.0, 1.0]:
		for k in 3:
			var y := 0.036 - k * 0.020
			var ponta := Vector2(lado * (0.100 - k * 0.016), y + 0.040 - k * 0.014)
			_placa(st, [Vector2(lado * 0.030, y + 0.012), ponta, ponta + Vector2(-lado * 0.004, -0.018),
				Vector2(lado * 0.030, y - 0.014)], -0.006 + k * 0.002, 0.004 + k * 0.002, CREME, Color("#D8C6A8"))


static func _cronometro(st: SurfaceTool) -> void:
	var disco: Array = []
	for i in 14:
		disco.append(Vector2(cos(TAU * i / 14.0), sin(TAU * i / 14.0)) * 0.072)
	_placa(st, disco, -0.016, 0.012, Color("#7CCB52"), Color("#4E9432"))
	_placa(st, _escalar(disco, 0.76), 0.012, 0.015, CREME, TINTA)
	_placa(st, [Vector2(0.014, 0.044), Vector2(-0.030, -0.004), Vector2(-0.004, -0.004)], 0.015, 0.021, AMARELO, TINTA)
	_placa(st, [Vector2(0.004, 0.006), Vector2(0.030, 0.006), Vector2(-0.014, -0.046)], 0.015, 0.021, AMARELO, TINTA)
	st.set_color(Color("#F0607A"))
	ModeloItens.caixa(st, Vector3(0, 0.081, -0.002), Vector3(0.016, 0.022, 0.014), 0.0)
	ModeloItens.caixa(st, Vector3(0, 0.096, -0.002), Vector3(0.036, 0.016, 0.022), 0.004)
	ModeloItens.caixa(st, Vector3(0.055, 0.062, -0.002), Vector3(0.024, 0.014, 0.016), 0.003,
		Basis(Vector3.BACK, deg_to_rad(-45)))
