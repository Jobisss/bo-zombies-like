class_name ModeloMouseBumerangue
extends RefCounted
## Mouse de bolinha gordinho (arte em referencias_armas/lootbox/02-mouse-bumerangue): casco
## lilás em cúpula, dois botões creme, rodinha menta frisada e o fio saindo da frente.
## Uma malha com cores por vértice, compartilhada entre a mão, o voo e a loja.
## A frente do mouse é -Z, o topo é +Y e a origem fica no meio do casco (ele gira em torno dela).

const LILAS := Color("#C59BE8")
const CREME := Color("#FFEAC3")
const MENTA := Color("#92DDB9")
const CINZA := Color("#C7C3CF")
const TINTA := Color("#2A1B2E")
const LENTE := Color("#E0344A")

const MEIA_LARGURA := 0.088
const MEIO_COMPRIMENTO := 0.106
## Altura da origem acima da mesa, e onde a parede do casco vira cúpula.
const MEIO := 0.044
const PAREDE := 0.043
const SAIDA_CABO := Vector3(0.0, -0.018, -0.135)
const LADOS := 28

static var _malha: ArrayMesh
static var _laco: ArrayMesh
static var _material: StandardMaterial3D


static func criar() -> MeshInstance3D:
	if _malha == null:
		_montar_malha()
	return _instancia("MouseBumerangue", _malha)


## O fio dobrado em laço na frente do mouse (loja, caixa e menu de armas).
static func cabo_na_mao() -> MeshInstance3D:
	if _laco == null:
		var curva := Curve3D.new()
		curva.bake_interval = 0.016
		curva.add_point(SAIDA_CABO, Vector3.ZERO, Vector3(0.0, 0.0, -0.03))
		curva.add_point(SAIDA_CABO + Vector3(-0.040, -0.004, -0.092), Vector3(-0.004, 0, 0.042), Vector3(0.004, 0, -0.036))
		curva.add_point(SAIDA_CABO + Vector3(0.040, 0.004, -0.092), Vector3(-0.004, 0, -0.036), Vector3(0.004, 0, 0.042))
		curva.add_point(SAIDA_CABO, Vector3(0.0, 0.0, -0.03), Vector3.ZERO)
		_laco = malha_fio(curva.get_baked_points())
	return _instancia("FioEnrolado", _laco)


static func malha_fio(linha: PackedVector3Array, fechado := false) -> ArrayMesh:
	var m := MalhaSuave.new()
	m.tubo(linha, 0.0072, 7, CINZA, fechado)
	var malha := m.fechar()
	malha.surface_set_material(0, material())
	return malha


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_material.roughness = 1.0
	return _material


static func _instancia(nome: String, malha: Mesh) -> MeshInstance3D:
	var parte := MeshInstance3D.new()
	parte.name = nome
	parte.mesh = malha
	parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return parte


## Contorno do casco visto de cima, na fração r do tamanho.
static func _planta(ang: float, r := 1.0) -> Vector2:
	var c := cos(ang)
	var s := sin(ang)
	return Vector2(signf(s) * pow(absf(s), 0.8) * MEIA_LARGURA, signf(c) * pow(absf(c), 0.8) * MEIO_COMPRIMENTO) * r


## Altura da cúpula em cada ponto: baixa na frente, onde ficam os botões, e gordinha atrás.
static func _altura(x: float, z: float) -> float:
	var r := pow(absf(x) / MEIA_LARGURA, 2.5) + pow(absf(z) / MEIO_COMPRIMENTO, 2.5)
	var topo := lerpf(0.058, 0.108, smoothstep(-0.118, 0.028, z))
	return PAREDE + (topo - PAREDE) * pow(maxf(1.0 - r, 0.0), 0.52) - MEIO


static func _anel_casco(y: float, r: float) -> PackedVector3Array:
	var anel := PackedVector3Array()
	for i in LADOS:
		var p := _planta(TAU * i / LADOS, r)
		anel.append(Vector3(p.x, y - MEIO, p.y))
	return anel


static func _anel_cupula(r: float) -> PackedVector3Array:
	var anel := PackedVector3Array()
	for i in LADOS:
		var p := _planta(TAU * i / LADOS, r)
		anel.append(Vector3(p.x, _altura(p.x, p.y), p.y))
	return anel


## Placa de cantos redondos que acompanha a cúpula. limites(v) devolve o x de dentro e o de fora
## para v de -1 (frente) a 1 (trás).
static func _placa(m: MalhaSuave, z_frente: float, z_tras: float, limites: Callable, relevo: float,
		cor: Color, lados := 16, com_borda := true) -> void:
	var aneis: Array[PackedVector3Array] = []
	var cores: Array = []
	var camadas: Array = [[1.0, relevo, 1.0], [0.5, relevo, 1.0], [0.0, relevo, 1.0]]
	if com_borda:
		camadas = [[1.0, -0.0025, 0.70], [0.985, relevo * 0.70, 0.88], [0.88, relevo, 1.0], [0.45, relevo, 1.0], [0.0, relevo, 1.0]]
	for camada: Array in camadas:
		var anel := PackedVector3Array()
		for i in lados:
			var ang := TAU * (i + 0.5) / lados
			var u := signf(cos(ang)) * pow(absf(cos(ang)), 0.42) * float(camada[0])
			var v := signf(sin(ang)) * pow(absf(sin(ang)), 0.42) * float(camada[0])
			var z := lerpf(z_frente, z_tras, v * 0.5 + 0.5)
			var x: Vector2 = limites.call(v)
			var px := lerpf(x.x, x.y, u * 0.5 + 0.5)
			anel.append(Vector3(px, _altura(px, z) + float(camada[1]), z))
		aneis.append(anel)
		cores.append(cor * Color(camada[2], camada[2], camada[2]))
	m.peca(aneis, cores, false, false, Vector3.UP)


static func _montar_malha() -> void:
	var m := MalhaSuave.new()
	var sombra := LILAS.darkened(0.20)
	# casco: base mais escura, friso e cúpula
	m.peca([_anel_casco(0.0, 0.92), _anel_casco(0.006, 0.985), _anel_casco(0.023, 1.0)],
		[LILAS.darkened(0.34), LILAS.darkened(0.26), sombra], true)
	m.peca([_anel_casco(0.023, 1.0), _anel_casco(0.0235, 0.982), _anel_casco(0.0255, 0.982), _anel_casco(0.026, 1.0)],
		[TINTA, TINTA, TINTA, TINTA])
	var brilho := LILAS.lightened(0.20)
	m.peca([_anel_casco(0.026, 1.0), _anel_casco(PAREDE, 0.995), _anel_cupula(0.965), _anel_cupula(0.88),
		_anel_cupula(0.72), _anel_cupula(0.48), _anel_cupula(0.22), _anel_cupula(0.0)],
		[LILAS.darkened(0.08), LILAS.darkened(0.03), LILAS, LILAS, LILAS, LILAS.lightened(0.07), LILAS.lightened(0.10), LILAS.lightened(0.10)])
	# reflexo de quadrinho no alto da cúpula
	_placa(m, 0.024, 0.062, func(v: float) -> Vector2: return Vector2(-0.052 + v * 0.009, -0.010 - v * 0.006),
		0.0009, brilho.lightened(0.18), 12, false)
	# botões creme com um vão no meio, onde a rodinha aparece
	for lado: float in [-1.0, 1.0]:
		_placa(m, -0.097, -0.004, func(v: float) -> Vector2:
			var z := lerpf(-0.097, -0.004, v * 0.5 + 0.5)
			var fora := MEIA_LARGURA * pow(maxf(1.0 - pow(absf(z) / MEIO_COMPRIMENTO, 2.5), 0.0), 0.4)
			return Vector2(0.0155, fora * 0.89) * lado, 0.0075, CREME)
	_placa(m, -0.086, -0.006, func(_v: float) -> Vector2: return Vector2(-0.0145, 0.0145), 0.0008, LILAS.darkened(0.55), 8)
	_placa(m, -0.099, -0.083, func(_v: float) -> Vector2: return Vector2(-0.0135, 0.0135), 0.0045, CREME.darkened(0.08), 8)
	_rodinha(m, Vector3(0.0, _altura(0.0, -0.046) - 0.012, -0.046), 0.030)
	# saída do fio: moldura na parede da frente e o reforço de borracha
	var porta := Vector3(0.0, SAIDA_CABO.y, -MEIO_COMPRIMENTO + 0.006)
	var moldura: Array[PackedVector3Array] = []
	for c: Vector3 in [Vector3(0.0215, 0.0165, 0.0), Vector3(0.0215, 0.0165, -0.011), Vector3(0.0185, 0.0135, -0.0145), Vector3(0.0120, 0.0105, -0.0145)]:
		var anel := PackedVector3Array()
		for i in 12:
			var ang := TAU * (i + 0.5) / 12
			anel.append(porta + Vector3(signf(cos(ang)) * pow(absf(cos(ang)), 0.5) * c.x,
				signf(sin(ang)) * pow(absf(sin(ang)), 0.5) * c.y, c.z))
		moldura.append(anel)
	m.peca(moldura, [sombra, LILAS.darkened(0.12), LILAS.darkened(0.05), TINTA], false, true)
	var reforco: Array[PackedVector3Array] = []
	for c: Vector2 in [Vector2(0.0105, -0.112), Vector2(0.0112, -0.128), Vector2(0.0092, -0.135)]:
		reforco.append(MalhaSuave.circulo(Vector3(0, SAIDA_CABO.y, c.y), Vector3.RIGHT * c.x, Vector3.UP * c.x, 9))
	m.peca(reforco, [CINZA.darkened(0.18), CINZA.darkened(0.06), CINZA.darkened(0.12)], false, true)
	# embaixo: pezinhos e a lente vermelha, que aparecem com o mouse girando no ar
	for x: float in [-0.046, 0.046]:
		for z: float in [-0.062, 0.062]:
			_disco(m, Vector3(x, -MEIO, z), Vector2(0.015, 0.008), 0.003, CINZA, 7)
	_disco(m, Vector3(0, -MEIO, 0.0), Vector2(0.021, 0.016), 0.002, TINTA, 8)
	_disco(m, Vector3(0, -MEIO - 0.001, 0.0), Vector2(0.011, 0.008), 0.003, LENTE, 7)

	_malha = m.fechar()
	var mat: StandardMaterial3D = material().duplicate()
	var shader_contorno := Shader.new()
	shader_contorno.code = """shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
void vertex() { VERTEX += NORMAL * 0.0018; }
void fragment() { ALBEDO = vec3(0.165, 0.106, 0.18); }
"""
	var contorno := ShaderMaterial.new()
	contorno.shader = shader_contorno
	mat.next_pass = contorno
	_malha.surface_set_material(0, mat)


## Rodinha com frisos: gomos largos separados por sulcos escuros.
static func _rodinha(m: MalhaSuave, centro: Vector3, raio: float) -> void:
	var gomos := 14
	var aneis: Array[PackedVector3Array] = []
	var cores: Array = []
	for camada: Array in [[-0.0125, 0.86], [-0.0095, 1.0], [0.0095, 1.0], [0.0125, 0.86]]:
		var anel := PackedVector3Array()
		var tons := PackedColorArray()
		for i in gomos:
			for k: Array in [[0.0, 0.93, 0.62], [0.16, 1.0, 1.0], [0.84, 1.0, 1.0]]:
				var ang := TAU * (i + float(k[0])) / gomos
				var r := raio * float(k[1]) * float(camada[1])
				anel.append(centro + Vector3(float(camada[0]), sin(ang) * r, cos(ang) * r))
				tons.append(MENTA.darkened(1.0 - float(k[2]) * (1.0 if camada[1] == 1.0 else 0.85)))
		aneis.append(anel)
		cores.append(tons)
	# só a parte de cima aparece: o resto fica dentro do casco
	var corte: Array[PackedVector3Array] = []
	var cores_corte: Array = []
	for a in aneis.size():
		var anel := PackedVector3Array()
		var tons := PackedColorArray()
		for i in range(0, gomos * 3 / 2 + 1):
			anel.append(aneis[a][i])
			tons.append(cores[a][i])
		corte.append(anel)
		cores_corte.append(tons)
	m.peca(corte, cores_corte, true, true)


static func _disco(m: MalhaSuave, centro: Vector3, raio: Vector2, altura: float, cor: Color, lados: int) -> void:
	var a := MalhaSuave.circulo(centro, Vector3.RIGHT * raio.x, Vector3.BACK * raio.y, lados)
	var b := MalhaSuave.circulo(centro + Vector3.DOWN * altura, Vector3.RIGHT * raio.x * 0.9, Vector3.BACK * raio.y * 0.9, lados)
	m.peca([a, b], [cor.darkened(0.2), cor], false, true)
