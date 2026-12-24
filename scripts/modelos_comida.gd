extends RefCounted
## O que tem dentro da geladeira e do frigobar: comida e gelo com rótulo desenhado.
## Cada conjunto é UMA malha com um atlas só (dados/texturas_pecas/comida.png, feito por
## ferramentas/textura_comida.py): a geladeira cheia custa 3 desenhos aberta e nenhum a mais fechada.
## Origem = pé da peça, medidas em metros. Frente = +Z.

const ATLAS := 512.0
# pedaços do atlas em px (iguais aos de ferramentas/textura_comida.py)
const R_LEITE := Rect2(0, 0, 64, 128)
const R_COLA := Rect2(64, 0, 128, 128)
const R_LIMAO := Rect2(192, 0, 128, 128)
const R_KETCHUP := Rect2(320, 0, 64, 128)
const R_MOSTARDA := Rect2(384, 0, 64, 128)
const R_GELEIA := Rect2(448, 0, 64, 128)
const R_MELANCIA := Rect2(0, 128, 128, 128)
const R_CASCA := Rect2(128, 128, 128, 128)
const R_ALFACE := Rect2(256, 128, 128, 128)
const R_QUEIJO := Rect2(384, 128, 64, 64)
const R_OVO := Rect2(448, 128, 64, 64)
const R_BANDEJA := Rect2(384, 192, 64, 64)
const R_CENOURA := Rect2(448, 192, 64, 64)
const R_PIZZA := Rect2(0, 256, 128, 128)
const R_SORVETE := Rect2(128, 256, 128, 128)
const R_ERVILHA := Rect2(256, 256, 128, 128)
const R_GELO := Rect2(384, 256, 64, 64)
const R_NEVE := Rect2(448, 256, 64, 64)
const R_METAL := Rect2(384, 320, 64, 64)
const R_PICOLE := Rect2(448, 320, 64, 64)
const R_BOLO := Rect2(0, 384, 128, 64)
const R_COBERTURA := Rect2(128, 384, 64, 64)
const R_AGUA := Rect2(192, 384, 64, 128)
const R_PLASTICO := Rect2(256, 384, 64, 64)
const R_PANELA := Rect2(320, 384, 128, 64)
const R_FRUTA := Rect2(256, 448, 64, 64)
const R_TOMATE := Rect2(0, 448, 64, 64)

const LATA := [[0.0, 0.0, 0.0], [0.028, 0.0, 0.0], [0.034, 0.01, 0.08], [0.034, 0.112, 0.92], [0.027, 0.122, 1.0], [0.0, 0.119, 1.0]]
const GARRAFA := [[0.0, 0.0, 0.0], [0.036, 0.0, 0.0], [0.04, 0.02, 0.1], [0.04, 0.15, 0.68], [0.016, 0.2, 0.86], [0.016, 0.235, 1.0], [0.0, 0.235, 1.0]]
const BISNAGA := [[0.0, 0.0, 0.0], [0.034, 0.0, 0.0], [0.036, 0.12, 0.72], [0.022, 0.14, 0.82], [0.022, 0.15, 0.86], [0.006, 0.19, 1.0], [0.0, 0.19, 1.0]]
const POTE := [[0.0, 0.0, 0.0], [0.038, 0.0, 0.0], [0.042, 0.02, 0.1], [0.042, 0.075, 0.8], [0.044, 0.078, 0.83], [0.044, 0.1, 1.0], [0.0, 0.1, 1.0]]


static func malha(conjunto: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match conjunto:
		"prateleiras":
			_prateleiras(st)
		"porta":
			_porta(st)
		"congelador":
			_congelador(st)
		"frigobar":
			_frigobar(st)
	st.index()
	return st.commit()


static func _prateleiras(st: SurfaceTool) -> void:
	# embaixo (piso em 0,11): meia melancia, alface, tomates e cenoura
	var mel := Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, PI * 0.5 - 0.12), Vector3(-0.17, 0.25, 0.03))
	_torno(st, mel, _bola(0.135, 0.5), R_CASCA, 14)
	_disco(st, mel, 0.135, R_MELANCIA, 14)
	_torno(st, Transform3D(Basis(Vector3.BACK, 0.2), Vector3(0.1, 0.2, -0.06)), _bola(0.1, 1.0, 0.92), R_ALFACE, 9)
	for p: Vector3 in [Vector3(0.05, 0.145, 0.09), Vector3(0.125, 0.145, 0.1)]:
		_torno(st, Transform3D(Basis(), p), _bola(0.036, 1.0, 0.88), R_TOMATE, 8)
	for k in 3:
		_torno(st, Transform3D(Basis(Vector3.UP, 0.1 * k) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.22 + k * 0.045, 0.132, -0.09)),
			[[0.0, 0.0, 1.0], [0.019, 0.006, 0.9], [0.015, 0.1, 0.5], [0.0, 0.2, 0.0]], R_CENOURA, 6)
	# no meio (0,51): leite, ovos e latas
	_leite(st, Vector3(-0.27, 0.51, 0.03), 0.2)
	_caixa(st, Transform3D(Basis(), Vector3(-0.08, 0.535, 0.03)), Vector3(0.23, 0.05, 0.15), R_BANDEJA, R_BANDEJA)
	for k in 8:
		_torno(st, Transform3D(Basis(), Vector3(-0.164 + (k % 4) * 0.056, 0.582, -0.005 + (k / 4) * 0.07)), _bola(0.025, 1.0, 1.25), R_OVO, 7)
	for k in 4:
		_torno(st, Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(0.12 + (k % 2) * 0.09, 0.51, 0.08 - (k / 2) * 0.1)), LATA, R_COLA if k % 3 == 0 else R_LIMAO, 10)
	_torno(st, Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.295, 0.51, 0.05)), POTE, R_GELEIA, 10)
	# em cima (0,93): bolo com cerejas, queijo e panela
	var bolo := Transform3D(Basis(), Vector3(-0.17, 0.93, 0.0))
	_torno(st, bolo, [[0.0, 0.0, 0.0], [0.15, 0.0, 0.5], [0.155, 0.014, 1.0], [0.0, 0.014, 1.0]], R_PLASTICO, 14)
	_torno(st, bolo, [[0.12, 0.014, 0.0], [0.122, 0.12, 0.9], [0.112, 0.13, 1.0]], R_BOLO, 14)
	_disco(st, bolo.translated_local(Vector3(0, 0.13, 0)), 0.112, R_COBERTURA, 14)
	for k in 6:
		var a := k * TAU / 6.0
		_torno(st, bolo.translated_local(Vector3(cos(a) * 0.08, 0.146, sin(a) * 0.08)), _bola(0.018, 1.0), R_KETCHUP, 6)
	var panela := Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.18, 0.93, -0.03))
	_torno(st, panela, [[0.0, 0.0, 0.0], [0.1, 0.0, 0.0], [0.115, 0.02, 0.15], [0.115, 0.13, 1.0]], R_PANELA, 14)
	_torno(st, panela.translated_local(Vector3(0, 0.13, 0)), [[0.122, 0.0, 0.0], [0.122, 0.008, 0.4], [0.07, 0.035, 0.7], [0.0, 0.042, 1.0]], R_METAL, 14)
	_torno(st, panela.translated_local(Vector3(0, 0.185, 0)), _bola(0.018, 1.0), R_CENOURA, 7)
	for s in [-1.0, 1.0]:
		_caixa(st, panela.translated_local(Vector3(s * 0.13, 0.1, 0)), Vector3(0.04, 0.02, 0.07), R_PANELA, R_PANELA)
	_caixa(st, Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.0, 0.96, 0.09)), Vector3(0.1, 0.06, 0.06), R_QUEIJO, R_QUEIJO)


## Lado de dentro da porta: forro e duas grades com garrafas (gira junto com ela).
static func _porta(st: SurfaceTool) -> void:
	_caixa(st, Transform3D(Basis(), Vector3(0, 0.73, 0.287)), Vector3(0.68, 1.16, 0.012), R_PLASTICO, R_PLASTICO)
	for y in [0.2, 0.62]:
		_caixa(st, Transform3D(Basis(), Vector3(0, y, 0.235)), Vector3(0.62, 0.015, 0.1), R_METAL, R_METAL)
		_caixa(st, Transform3D(Basis(), Vector3(0, y + 0.065, 0.188)), Vector3(0.62, 0.03, 0.008), R_METAL, R_METAL)
		for s in [-0.306, 0.306]:
			_caixa(st, Transform3D(Basis(), Vector3(s, y + 0.035, 0.235)), Vector3(0.008, 0.07, 0.1), R_METAL, R_METAL)
	for g in [[-0.24, 0.2, GARRAFA, R_AGUA, 1.15], [-0.14, 0.2, GARRAFA, R_AGUA, 1.15], [0.0, 0.2, BISNAGA, R_KETCHUP, 1.15], [0.1, 0.2, BISNAGA, R_MOSTARDA, 1.15],
			[0.23, 0.2, POTE, R_GELEIA, 1.0], [-0.24, 0.62, LATA, R_COLA, 1.0], [-0.15, 0.62, LATA, R_LIMAO, 1.0], [-0.06, 0.62, LATA, R_COLA, 1.0],
			[0.08, 0.62, POTE, R_MOSTARDA, 1.0], [0.21, 0.62, BISNAGA, R_KETCHUP, 1.0]]:
		_torno(st, Transform3D(Basis(Vector3.UP, float(g[0]) * 20.0).scaled(Vector3.ONE * float(g[4])), Vector3(g[0], float(g[1]) + 0.008, 0.234)), g[2], g[3], 9)


## Congelador (piso em 1,41, teto em 1,89): balde de gelo, sorvete, ervilha, picolés e a neve acumulada.
static func _congelador(st: SurfaceTool) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 12
	# neve: calombos no piso, nos cantos e no teto, com pingentes de gelo na frente
	for k in 13:
		var x := -0.33 + k * 0.055
		var r := sorte.randf_range(0.04, 0.062)
		_torno(st, Transform3D(Basis().scaled(Vector3(1.2, 0.55, 1.0)), Vector3(x, 1.41, -0.21 + sorte.randf_range(-0.02, 0.03))), _bola(r, 0.5), R_NEVE, 7)
		_torno(st, Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3(1.15, 0.8, 1.0)), Vector3(x, 1.892, 0.17 + sorte.randf_range(-0.03, 0.02))), _bola(r, 0.5), R_NEVE, 7)
		if k % 2 == 0:
			var h := sorte.randf_range(0.07, 0.15)
			_torno(st, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, 1.865, 0.17)), [[0.019, 0.0, 0.0], [0.011, h * 0.5, 0.5], [0.0, h, 1.0]], R_GELO, 6)
	for s in [-1.0, 1.0]:
		for k in 4:
			_torno(st, Transform3D(Basis(Vector3.BACK, s * PI * 0.5).scaled(Vector3(0.7, 1.1, 1.0)), Vector3(s * 0.352, 1.45 + k * 0.12, -0.12 + sorte.randf_range(-0.05, 0.08))),
				_bola(sorte.randf_range(0.05, 0.07), 0.5), R_NEVE, 7)
	# balde cheio de cubos
	var balde := Vector3(-0.17, 1.41, 0.04)
	_torno(st, Transform3D(Basis(), balde), [[0.0, 0.0, 0.0], [0.085, 0.0, 0.1], [0.11, 0.13, 0.9], [0.118, 0.135, 1.0], [0.1, 0.12, 0.7], [0.0, 0.11, 0.5]], R_METAL, 14)
	for k in 13:
		var a := k * 2.4
		var r := 0.078 if k < 7 else (0.045 if k < 11 else 0.012)
		var h := 0.135 if k < 7 else (0.18 if k < 11 else 0.22)
		_cubo(st, balde + Vector3(cos(a) * r, h, sin(a) * r), 0.054, sorte)
	for p: Vector3 in [Vector3(-0.02, 1.437, 0.13), Vector3(0.05, 1.435, 0.09), Vector3(-0.3, 1.437, 0.14)]:
		_cubo(st, p, 0.05, sorte)
	_torno(st, Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.13, 1.41, 0.0)), [[0.0, 0.0, 0.0], [0.07, 0.0, 0.0], [0.082, 0.12, 0.78], [0.088, 0.123, 0.8], [0.088, 0.15, 1.0], [0.0, 0.15, 1.0]], R_SORVETE, 14)
	_caixa(st, Transform3D(Basis(Vector3.UP, -0.15) * Basis(Vector3.RIGHT, -0.2), Vector3(0.27, 1.52, -0.08)), Vector3(0.13, 0.2, 0.06), R_ERVILHA, R_ERVILHA)
	for k in 3:
		_caixa(st, Transform3D(Basis(Vector3.UP, 0.2 * k), Vector3(0.27, 1.425 + k * 0.027, 0.09)), Vector3(0.055, 0.025, 0.11), R_PICOLE, R_PICOLE)


static func _frigobar(st: SurfaceTool) -> void:
	for k in 5:
		_torno(st, Transform3D(Basis(Vector3.UP, k * 1.7), Vector3(-0.19 + k * 0.095, 0.05, 0.12)), LATA, R_COLA if k % 2 == 0 else R_LIMAO, 10)
		_torno(st, Transform3D(Basis(Vector3.UP, k * 2.1).scaled(Vector3.ONE * 1.15), Vector3(-0.19 + k * 0.095, 0.05, 0.0)), GARRAFA, R_AGUA, 9)
	_leite(st, Vector3(-0.17, 0.4275, 0.08), 0.18)
	for k in 3:
		_torno(st, Transform3D(Basis(Vector3.UP, k * 1.4 + 0.5), Vector3(-0.06 + k * 0.08, 0.4275, 0.1)), LATA, R_LIMAO if k == 1 else R_COLA, 10)
	_caixa(st, Transform3D(Basis(), Vector3(0.05, 0.447, -0.06)), Vector3(0.28, 0.04, 0.2), R_PIZZA, R_PIZZA)
	_torno(st, Transform3D(Basis(), Vector3(0.05, 0.467, -0.06)), POTE, R_GELEIA, 10)
	_torno(st, Transform3D(Basis(), Vector3(0.19, 0.463, 0.1)), _bola(0.036, 1.0), R_FRUTA, 8)


# --- formas ---------------------------------------------------------------------------------------

## Caixinha de leite com o bico dobrado em cima.
static func _leite(st: SurfaceTool, p: Vector3, alt: float) -> void:
	var l := 0.045
	var h := alt * 0.74
	_caixa(st, Transform3D(Basis(), p + Vector3(0, h * 0.5, 0)), Vector3(l * 2, h, l * 2), R_LEITE, R_LEITE)
	var cume := p + Vector3(0, alt, 0)
	for s in [1.0, -1.0]:
		var n := Vector3(0, 0.6, s * 0.8)
		var q := [p + Vector3(-l, h, s * l), p + Vector3(l, h, s * l), cume + Vector3(l, 0, 0), cume + Vector3(-l, 0, 0)]
		for j in [0, 1, 2, 0, 2, 3]:
			_v(st, q[j], n, R_LEITE, Vector2(0.1 if j in [0, 3] else 0.9, 0.98 if j < 2 else 0.9))
		for j: Vector3 in [p + Vector3(s * l, h, -l), p + Vector3(s * l, h, l), cume + Vector3(s * l, 0, 0)]:
			_v(st, j, Vector3(s, 0, 0), R_LEITE, Vector2(0.5, 0.98))
	_caixa(st, Transform3D(Basis(), cume + Vector3(0, 0.01, 0)), Vector3(l * 2, 0.024, 0.008), R_PLASTICO, R_PLASTICO)


static func _cubo(st: SurfaceTool, p: Vector3, lado: float, sorte: RandomNumberGenerator) -> void:
	var b := Basis.from_euler(Vector3(sorte.randf_range(-0.5, 0.5), sorte.randf() * TAU, sorte.randf_range(-0.5, 0.5)))
	_caixa(st, Transform3D(b, p), Vector3.ONE * lado, R_GELO, R_GELO)


static func _caixa(st: SurfaceTool, t: Transform3D, tam: Vector3, lados: Rect2, topo: Rect2) -> void:
	for n: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]:
		var cima := Vector3.FORWARD if absf(n.y) > 0.5 else Vector3.UP
		var dir := cima.cross(n)
		var q := []
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append([t * ((n + dir * c.x + cima * c.y) * tam * 0.5), Vector2(c.x * 0.5 + 0.5, 0.5 - c.y * 0.5)])
		for j in [0, 2, 1, 0, 3, 2]:
			_v(st, q[j][0], (t.basis * n).normalized(), topo if absf(n.y) > 0.5 else lados, q[j][1])


## Perfil de bola: [raio, altura, v]. parte 0.5 = só a metade de cima; achata < 1 = mais baixa.
static func _bola(r: float, parte: float, achata := 1.0) -> Array:
	var p := []
	var n := 6 if parte > 0.6 else 4
	for k in n + 1:
		var a := lerpf(PI * 0.5 - PI * parte, PI * 0.5, float(k) / n)
		p.append([cos(a) * r, sin(a) * r * achata, float(k) / n])
	return p


## Gira o perfil [raio, altura, v de baixo para cima] em volta do eixo Y de t.
static func _torno(st: SurfaceTool, t: Transform3D, perfil: Array, r: Rect2, lados: int) -> void:
	var bn := t.basis.inverse().transposed()
	for k in perfil.size() - 1:
		var a: Array = perfil[k]
		var b: Array = perfil[k + 1]
		var nr := Vector2(float(b[1]) - float(a[1]), float(a[0]) - float(b[0])).normalized()
		for i in lados:
			var q := []
			for c in [[i, a], [i, b], [i + 1, b], [i + 1, a]]:
				var ang: float = c[0] * TAU / lados
				var d := Vector3(cos(ang), 0, sin(ang))
				q.append([t * (d * float(c[1][0]) + Vector3(0, c[1][1], 0)), (bn * (d * nr.x + Vector3.UP * nr.y)).normalized(),
					Vector2(1.0 - float(c[0]) / lados, 1.0 - float(c[1][2]))])
			for j in ([0, 1, 2, 0, 2, 3] if float(a[0]) > 0.0 and float(b[0]) > 0.0 else ([0, 1, 2] if float(b[0]) > 0.0 else [0, 1, 3])):
				_v(st, q[j][0], q[j][1], r, q[j][2])


static func _disco(st: SurfaceTool, t: Transform3D, raio: float, r: Rect2, lados: int) -> void:
	# o lado de baixo da meia bola (melancia) e o de cima do bolo usam o mesmo desenho
	var n := (t.basis * (Vector3.DOWN if r == R_MELANCIA else Vector3.UP)).normalized()
	for i in lados:
		var c := [Vector3.ZERO]
		for k in [i, i + 1]:
			c.append(Vector3(cos(k * TAU / lados), 0, sin(k * TAU / lados)))
		for p: Vector3 in c:
			_v(st, t * (p * raio), n, r, Vector2(0.5 + p.x * 0.5, 0.5 + p.z * 0.5))


static func _v(st: SurfaceTool, p: Vector3, n: Vector3, r: Rect2, uv: Vector2) -> void:
	st.set_normal(n)
	st.set_uv((r.position + Vector2(2, 2) + uv * (r.size - Vector2(4, 4))) / ATLAS)
	st.add_vertex(p)
