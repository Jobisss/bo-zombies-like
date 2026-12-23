class_name ModeloPostos
extends RefCounted
## Postos presos na parede, onde o jogador pega munição e cura (loja.gd):
##   - munição: armário verde com caixas, cartuchos e pentes, e porta de enrolar que desce quando
##     alguém usa;
##   - cura: armário creme com dois tubos de líquido rosa (esvaziam e enchem de novo), maleta,
##     faixas e uma pistola de aplicação pendurada do lado.
## Tudo em código, pintado pelo atlas dados/texturas_pecas/postos_parede.png
## (ferramentas/textura_postos.py), com o material e as ferramentas da Caixa da Bitonet: o atlas
## tem o mesmo tamanho e as cores lisas no mesmo lugar. Costas em z = 0, frente = +Z, piso em y = 0.

const ATLAS := "res://dados/texturas_pecas/postos_parede.png"
## Retângulos do atlas (os mesmos de textura_postos.py).
const R_NOME_MUNICAO := Rect2(0, 0, 416, 96)
const R_NOME_CURA := Rect2(0, 96, 416, 96)
const R_FUNDO_MUNICAO := Rect2(0, 192, 416, 320)
const R_PORTA := Rect2(416, 0, 416, 256)
const R_FUNDO_CURA := Rect2(416, 256, 416, 256)
const R_ZEBRA := Rect2(832, 0, 192, 48)
const R_CAIXA := Rect2(832, 48, 192, 96)
const R_MALETA := Rect2(832, 144, 96, 96)
const R_PENTE := Rect2(928, 144, 96, 96)
const R_VERDE := Rect2(832, 400, 96, 112)
const R_CREME := Rect2(928, 400, 96, 112)
## Cores lisas do atlas, na ordem (4 por linha).
enum {VERDE, VERDE_ESCURO, CREME, VERMELHO, AMARELO, LATAO, COBRE, GRAFITE, METAL, ROSA, MENTA, BRANCO}

## Porta de enrolar: presa em cima; a escala em y é o quanto ela desceu.
const TOPO_PORTA := Vector3(0, 1.67, 0.178)
const PORTA_ABERTA := 0.02
## Base dos dois tubos de cura (a escala em y é o quanto está cheio).
const FUNDO_TUBOS := Vector3(0, 0.96, 0.105)
const TUBOS_X := [0.09, 0.25]
const TUBO_ALTO := 0.58
## Texto do visor (PRONTO / segundos), embaixo do armário.
const VISOR := Vector3(0, 0.735, 0.219)
## Quanto a luz do letreiro bate no fundo do armário.
const LUZ_DENTRO := Color(1, 0.16, 0)

static var _cache: Dictionary = {}
static var _vidro: StandardMaterial3D


static func malha(nome: String) -> ArrayMesh:
	if not _cache.has(nome):
		var st := ModeloCaixaBitonet._comecar()
		match nome:
			"municao_corpo": _municao_corpo(st)
			"municao_recheio": _municao_recheio(st)
			"municao_porta": _municao_porta(st)
			"cura_corpo": _cura_corpo(st)
			"cura_liquido": _cura_tubos(st, 0.046, false)
			"cura_vidro": _cura_tubos(st, 0.056, true)
			"lampadas": _lampadas(st)
		_cache[nome] = st.commit()
	return _cache[nome]


static func material(de_municao: bool) -> ShaderMaterial:
	var m := ModeloCaixaBitonet.material()
	m.set_shader_parameter("pintura", load(ATLAS))
	m.set_shader_parameter("cor_brilho", Color("#FFD980") if de_municao else Color("#FFB3C6"))
	return m


static func material_vidro() -> StandardMaterial3D:
	if _vidro == null:
		_vidro = StandardMaterial3D.new()
		_vidro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_vidro.albedo_color = Color(0.86, 0.97, 1.0, 0.26)
	return _vidro


# ------------------------------------------------------------------ munição
static func _municao_corpo(st: SurfaceTool) -> void:
	_armario(st, 0.92, 0.2, VERDE, VERDE_ESCURO, R_VERDE, R_FUNDO_MUNICAO)
	_letreiro(st, 0.98, 0.215, GRAFITE, R_NOME_MUNICAO)
	# prateleira do meio e zebra na beirada de baixo
	_cx(st, METAL, Vector3(0, 1.24, 0.095), Vector3(0.82, 0.02, 0.14))
	_rosto(st, Vector3(0, 0.83, 0.2015), Vector2(0.9, 0.054), Rect2(832, 2, 192, 44))
	# trilhos da porta e parafusos nos cantos
	for sx: float in [-1.0, 1.0]:
		_cx(st, METAL, Vector3(sx * 0.417, 1.265, 0.178), Vector3(0.018, 0.81, 0.022))
		for y: float in [0.92, 1.6]:
			_parafuso(st, Vector3(sx * 0.436, y, 0.2))
	_visor(st, VERDE_ESCURO)


static func _municao_recheio(st: SurfaceTool) -> void:
	# em cima: caixas de balas empilhadas
	for c: Array in [[-0.265, 0, 0.0], [0.0, 0, 0.01], [0.265, 0, -0.005], [-0.14, 1, 0.0], [0.13, 1, 0.008]]:
		var centro := Vector3(c[0], 1.315 + c[1] * 0.132, 0.09 + c[2])
		_cx(st, COBRE, centro, Vector3(0.245, 0.128, 0.11))
		_rosto(st, centro + Vector3(0, 0, 0.056), Vector2(0.245, 0.128), R_CAIXA)
	# embaixo: cartuchos em pé e pentes encostados
	for i in 5:
		for k in 2:
			var pe := Vector3(-0.355 + i * 0.078 + k * 0.03, 0.86, 0.135 - k * 0.062)
			ModeloCaixaBitonet._uv(st, _lisa(LATAO))
			ModeloItens.cilindro_v(st, pe, 0.027, 0.15 + k * 0.03, 6)
			ModeloCaixaBitonet._uv(st, _lisa(COBRE))
			ModeloItens.piramide(st, pe + Vector3(0, 0.15 + k * 0.03, 0), pe + Vector3(0, 0.215 + k * 0.03, 0), 0.025, 6)
	for i in 3:
		var b := Basis(Vector3.BACK, -0.1)
		var centro := Vector3(0.145 + i * 0.098, 0.985, 0.1)
		ModeloCaixaBitonet._uv(st, _lisa(GRAFITE))
		ModeloItens.caixa(st, centro, Vector3(0.076, 0.23, 0.09), 0.008, b)
		_rosto(st, centro + Vector3(0, 0, 0.0455), Vector2(0.066, 0.2), R_PENTE, b)
		ModeloCaixaBitonet._uv(st, _lisa(LATAO))
		ModeloItens.caixa(st, centro + b * Vector3(0, 0.125, 0), Vector3(0.05, 0.03, 0.05), 0.0, b)


## Origem em cima; desce até a zebra.
static func _municao_porta(st: SurfaceTool) -> void:
	_rosto(st, Vector3(0, -0.4, 0), Vector2(0.82, 0.8), R_PORTA)
	_cx(st, GRAFITE, Vector3(0, -0.795, 0.004), Vector3(0.82, 0.026, 0.026))


# ------------------------------------------------------------------ cura
static func _cura_corpo(st: SurfaceTool) -> void:
	_armario(st, 0.8, 0.19, CREME, CREME, R_CREME, R_FUNDO_CURA)
	_letreiro(st, 0.86, 0.205, VERMELHO, R_NOME_CURA)
	# friso vermelho na beirada de baixo e cantoneiras
	_cx(st, VERMELHO, Vector3(0, 0.83, 0.19), Vector3(0.8, 0.026, 0.012))
	for sx: float in [-1.0, 1.0]:
		for y: float in [0.92, 1.6]:
			_parafuso(st, Vector3(sx * 0.376, y, 0.19))
	# suporte e tampas dos tubos, com o cano que liga os dois
	for x: float in TUBOS_X:
		for y: float in [0.86, FUNDO_TUBOS.y + TUBO_ALTO]:
			ModeloCaixaBitonet._uv(st, _lisa(GRAFITE))
			ModeloItens.cilindro_v(st, Vector3(x, y, FUNDO_TUBOS.z), 0.066, 0.1 if y < 1.0 else 0.045, 10)
		for k in 3:  # marcas de nível
			_cx(st, GRAFITE, Vector3(x + 0.03, 1.105 + k * 0.145, FUNDO_TUBOS.z + 0.052), Vector3(0.036, 0.009, 0.004))
	_cx(st, METAL, Vector3(0.17, 1.605, 0.105), Vector3(0.18, 0.03, 0.03))
	_cx(st, METAL, Vector3(0.17, 0.9, 0.105), Vector3(0.12, 0.035, 0.035))
	# maleta e, em cima dela, dois rolos de faixa
	var m := Vector3(-0.19, 0.975, 0.093)
	_cx(st, VERMELHO, m, Vector3(0.28, 0.23, 0.12), 0.014)
	_rosto(st, m + Vector3(0, 0, 0.061), Vector2(0.19, 0.19), R_MALETA)
	for sx: float in [-1.0, 1.0]:
		_cx(st, GRAFITE, m + Vector3(sx * 0.05, 0.125, 0), Vector3(0.018, 0.035, 0.022))
	_cx(st, GRAFITE, m + Vector3(0, 0.147, 0), Vector3(0.118, 0.02, 0.024))
	# faixas numa prateleirinha
	_cx(st, METAL, Vector3(-0.19, 1.17, 0.08), Vector3(0.3, 0.014, 0.11))
	for k in 2:
		var pe := Vector3(-0.265 + k * 0.13, 1.177, 0.085)
		ModeloCaixaBitonet._uv(st, _lisa(BRANCO))
		ModeloItens.cilindro_v(st, pe, 0.046, 0.075, 10)
		ModeloCaixaBitonet._uv(st, _lisa(VERMELHO))
		ModeloItens.cilindro_v(st, pe + Vector3(0, 0.075, 0), 0.02, 0.004, 6)
	# pistola de aplicação pendurada do lado direito, com a mangueira
	var g := Vector3(0.462, 1.3, 0.1)
	_cx(st, METAL, Vector3(0.418, 1.37, 0.1), Vector3(0.05, 0.03, 0.07))
	_cx(st, VERMELHO, g, Vector3(0.062, 0.2, 0.075), 0.012)
	_cx(st, BRANCO, g + Vector3(0, 0.02, 0.039), Vector3(0.036, 0.09, 0.006))
	_cx(st, METAL, g + Vector3(0, 0.125, 0), Vector3(0.032, 0.06, 0.032))
	_cx(st, ROSA, g + Vector3(0, 0.165, 0), Vector3(0.018, 0.03, 0.018))
	_cx(st, GRAFITE, g + Vector3(0, -0.05, 0.065), Vector3(0.04, 0.045, 0.07), 0.008)
	var curva := [g + Vector3(0, -0.1, 0), Vector3(0.47, 1.06, 0.1), Vector3(0.468, 0.94, 0.1),
		Vector3(0.44, 0.85, 0.1), Vector3(0.37, 0.785, 0.1), Vector3(0.28, 0.79, 0.1)]
	for k in curva.size() - 1:
		_cano(st, curva[k], curva[k + 1], 0.024, GRAFITE)
	_visor(st, CREME)


## Líquido (origem na base, para a escala encher de baixo para cima) ou o vidro em volta.
static func _cura_tubos(st: SurfaceTool, raio: float, no_lugar: bool) -> void:
	ModeloCaixaBitonet._uv(st, _lisa(ROSA))
	for x: float in TUBOS_X:
		ModeloItens.cilindro_v(st, Vector3(x, 0, 0) + (FUNDO_TUBOS if no_lugar else Vector3.ZERO), raio, TUBO_ALTO, 10)


# ------------------------------------------------------------------ partes comuns
## Caixa aberta na frente: fundo pintado, dois lados, base e topo. De y = 0,80 a 1,68.
static func _armario(st: SurfaceTool, larg: float, prof: float, cor: int, atras: int, lado: Rect2, fundo: Rect2) -> void:
	var meia := larg * 0.5
	_cx(st, atras, Vector3(0, 1.24, 0.01), Vector3(larg, 0.88, 0.02))
	_rosto(st, Vector3(0, 1.26, 0.0215), Vector2(larg - 0.09, 0.82), fundo, Basis(), LUZ_DENTRO)
	for sx: float in [-1.0, 1.0]:
		var x := sx * (meia - 0.025)
		_cx(st, cor, Vector3(x, 1.24, prof * 0.5), Vector3(0.05, 0.88, prof), 0.01)
		# chapa pintada do lado de fora
		var giro := Basis(Vector3.UP, sx * PI * 0.5)
		_rosto(st, Vector3(sx * (meia + 0.001), 1.24, prof * 0.5), Vector2(prof - 0.02, 0.86), lado, giro)
	_cx(st, cor, Vector3(0, 0.83, prof * 0.5), Vector3(larg - 0.02, 0.06, prof), 0.01)
	# suporte que segura o armário na parede
	_cx(st, GRAFITE, Vector3(0, 0.735, 0.03), Vector3(larg * 0.72, 0.13, 0.06))


static func _letreiro(st: SurfaceTool, larg: float, prof: float, cor: int, nome: Rect2) -> void:
	_cx(st, cor, Vector3(0, 1.785, prof * 0.5), Vector3(larg, 0.23, prof), 0.014)
	_rosto(st, Vector3(0, 1.785, prof + 0.001), Vector2(larg - 0.03, 0.2), nome)


## Caixinha do visor, entre as duas lâmpadas. Sai um pouco além do armário, senão quem está em pé não lê.
static func _visor(st: SurfaceTool, cor: int) -> void:
	_cx(st, cor, Vector3(0, 0.735, 0.117), Vector3(0.44, 0.115, 0.186), 0.012)
	_cx(st, GRAFITE, Vector3(0, 0.735, 0.209), Vector3(0.25, 0.08, 0.016))


static func _lampadas(st: SurfaceTool) -> void:
	for sx: float in [-1.0, 1.0]:
		ModeloItens.caixa(st, Vector3(sx * 0.168, 0.735, 0.216), Vector3(0.042, 0.042, 0.022), 0.008)


static func _lisa(i: int) -> Rect2:
	return ModeloCaixaBitonet._lisa(i)


## Caixa de uma cor só.
static func _cx(st: SurfaceTool, cor: int, centro: Vector3, tam: Vector3, chanfro := 0.0) -> void:
	ModeloCaixaBitonet._uv(st, _lisa(cor))
	ModeloItens.caixa(st, centro, tam, chanfro)


## Retângulo pintado virado para +Z (ou para onde a base mandar).
static func _rosto(st: SurfaceTool, c: Vector3, tam: Vector2, r: Rect2, b := Basis(), tinta := Color(1, 0, 0)) -> void:
	var x := b.x * tam.x * 0.5
	var y := b.y * tam.y * 0.5
	ModeloCaixaBitonet._face(st, [c - x - y, c + x - y, c + x + y, c - x + y], r, c - b.z, false, [tinta, tinta, tinta, tinta])


static func _parafuso(st: SurfaceTool, c: Vector3) -> void:
	_cx(st, METAL, c, Vector3(0.02, 0.02, 0.012))


static func _cano(st: SurfaceTool, de: Vector3, ate: Vector3, grosso: float, cor: int) -> void:
	var y := (ate - de).normalized()
	var x := y.cross(Vector3.BACK).normalized()
	ModeloCaixaBitonet._uv(st, _lisa(cor))
	ModeloItens.caixa(st, (de + ate) * 0.5, Vector3(grosso, de.distance_to(ate) + grosso * 0.6, grosso), 0.0, Basis(x, y, x.cross(y)))
