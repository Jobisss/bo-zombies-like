class_name ModeloCafeteira
extends RefCounted
## Cafeteira de Pressão (ideia do Jobiss, 2026-12-17): na mão esquerda uma chaleira rosa-claro
## bochechuda (tampa creme com bolinha, bico curvo com borda dourada, alça do lado de fora) e na
## direita um copo de café de papel (creme, luvinha marrom com o logo da Bitonet, tampa creme).
## Peças separadas porque mexem sozinhas: a chaleira inclina para encher, o café sobe dentro do
## copo e a tampa do copo pula no fim. ~1.300 triângulos. Frente = -Z, cima = +Y.

const ROSA := Color("#F4B6C8")
const CREME := Color("#F6E8C8")
const DOURADO := Color("#E9C46A")
const MARROM := Color("#A0613A")
const CAFE := Color("#6B2E1A")
const MENTA := Color("#7FE0B4")
const ESCURO := Color("#3A2E4A")
const VAPOR := Color("#FFF8EE")

## Copo: fundo em y = 0; boca em y = ALTURA_COPO (raio RAIO_BOCA).
const ALTURA_COPO := 0.115
const RAIO_FUNDO := 0.03
const RAIO_BOCA := 0.04
## Chaleira: fundo em y = 0. Ponta do bico (de onde sai o café) e onde a mão segura a alça.
const BICO := Vector3(0.118, 0.142, 0.0)
const ALCA := Vector3(-0.112, 0.105, 0.0)

static var _copo: ArrayMesh
static var _tampa_copo: ArrayMesh
static var _cafe: ArrayMesh
static var _chaleira: ArrayMesh
static var _bolinha: ArrayMesh


## Copo cheio, com tampa (o que voa no arremesso).
static func malha_copo() -> ArrayMesh:
	_montar()
	return _copo


static func malha_tampa_copo() -> ArrayMesh:
	_montar()
	return _tampa_copo


## Disco de café (raio 1, y = 0): escale em x/z para caber no copo na altura do nível.
static func malha_cafe() -> ArrayMesh:
	_montar()
	return _cafe


static func malha_chaleira() -> ArrayMesh:
	_montar()
	return _chaleira


## Bolinha de vapor / bolha (raio 1).
static func malha_bolinha() -> ArrayMesh:
	_montar()
	return _bolinha


## Raio do copo na altura y (para o café caber dentro).
static func raio_copo(y: float) -> float:
	return lerpf(RAIO_FUNDO, RAIO_BOCA, clampf(y / ALTURA_COPO, 0.0, 1.0))


## Copo com a tampa e o café, pronto para a mão: Node3D com "Copo", "Cafe" e "Tampa".
static func criar_copo() -> Node3D:
	_montar()
	var raiz := Node3D.new()
	raiz.name = "CopoDeCafe"
	_mi(raiz, "Copo", _copo)
	var cafe := _mi(raiz, "Cafe", _cafe)
	cafe.position.y = ALTURA_COPO - 0.012
	var r := raio_copo(cafe.position.y) - 0.002
	cafe.scale = Vector3(r, 1, r)
	var tampa := _mi(raiz, "Tampa", _tampa_copo)
	tampa.position.y = ALTURA_COPO
	return raiz


static func criar_chaleira() -> Node3D:
	_montar()
	var raiz := Node3D.new()
	raiz.name = "Chaleira"
	_mi(raiz, "Corpo", _chaleira)
	return raiz


static func _mi(pai: Node3D, nome: String, malha: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


static func _montar() -> void:
	if _copo:
		return
	# ---- copo de papel: corpo creme, luvinha marrom com logo, borda enrolada na boca
	var cr := _st()
	var ma := _st()
	var me := _st()
	_torno_y(cr, Vector3.ZERO, [Vector2(0.0, 0.0), Vector2(0.0, RAIO_FUNDO - 0.003), Vector2(0.003, RAIO_FUNDO),
		Vector2(ALTURA_COPO, RAIO_BOCA), Vector2(ALTURA_COPO + 0.004, RAIO_BOCA + 0.003),
		Vector2(ALTURA_COPO + 0.006, RAIO_BOCA - 0.001)], 14)
	var y0 := 0.03
	var y1 := 0.078
	_torno_y(ma, Vector3.ZERO, [Vector2(y0, raio_copo(y0) + 0.003), Vector2(y1, raio_copo(y1) + 0.003),
		Vector2(y1 + 0.004, raio_copo(y1) + 0.002), Vector2(y1 + 0.004, raio_copo(y1))], 14)
	_torno_y(ma, Vector3.ZERO, [Vector2(y0, raio_copo(y0)), Vector2(y0, raio_copo(y0) + 0.003)], 14)
	# logo da Bitonet na luvinha, virado para o jogador (+Z): bolinha e dois arcos de sinal
	var c := Vector3(0, (y0 + y1) * 0.5 - 0.006, raio_copo((y0 + y1) * 0.5) + 0.0045)
	_disco_z(me, c, 0.0045, 8)
	for k in 2:
		_arco_z(me, c, 0.008 + k * 0.007, 0.003, 6)
	_copo = _juntar([cr, ma, me], [CREME, MARROM, MENTA])

	# ---- tampa do copo (y = 0 na boca): aba, cúpula baixa e o furinho de beber
	var tc := _st()
	var te := _st()
	_torno_y(tc, Vector3.ZERO, [Vector2(-0.004, RAIO_BOCA + 0.004), Vector2(0.006, RAIO_BOCA + 0.005),
		Vector2(0.01, RAIO_BOCA - 0.002), Vector2(0.016, RAIO_BOCA - 0.008), Vector2(0.018, 0.0)], 14)
	_torno_y(tc, Vector3.ZERO, [Vector2(-0.004, RAIO_BOCA - 0.002), Vector2(-0.004, RAIO_BOCA + 0.004)], 14)
	ModeloItens.caixa(te, Vector3(0, 0.0175, RAIO_BOCA * 0.55), Vector3(0.014, 0.003, 0.006), 0.001)
	_tampa_copo = _juntar([tc, te], [CREME, ESCURO])

	# ---- café (disco)
	var cf := _st()
	_disco_y(cf, Vector3.ZERO, 1.0, 14)
	_cafe = _juntar([cf], [CAFE])

	# ---- chaleira: corpo bochechudo rosa, tampa creme com bolinha, bico curvo, alça
	var ro := _st()
	var c2 := _st()
	var dou := _st()
	_torno_y(ro, Vector3.ZERO, [Vector2(0.0, 0.0), Vector2(0.0, 0.05), Vector2(0.006, 0.064),
		Vector2(0.03, 0.082), Vector2(0.07, 0.09), Vector2(0.105, 0.082), Vector2(0.13, 0.064),
		Vector2(0.146, 0.046), Vector2(0.152, 0.034)], 16)
	_torno_y(c2, Vector3.ZERO, [Vector2(0.15, 0.04), Vector2(0.162, 0.038), Vector2(0.172, 0.022),
		Vector2(0.176, 0.0)], 16)
	_torno_y(c2, Vector3(0, 0.188, 0), [Vector2(-0.014, 0.0), Vector2(-0.012, 0.011), Vector2(0.0, 0.015),
		Vector2(0.012, 0.011), Vector2(0.015, 0.0)], 10)
	_torno_y(c2, Vector3(0, 0.174, 0), [Vector2(0.0, 0.006), Vector2(0.006, 0.006)], 8)
	# bico: tubo curvo saindo da barriga para a direita (+X) e subindo
	var caminho: Array[Vector3] = []
	for k in 9:
		var t := k / 8.0
		var a := Vector3(0.075, 0.05, 0.0)
		var b := Vector3(0.13, 0.06, 0.0)
		var cc := Vector3(0.125, 0.12, 0.0)
		var d := BICO
		var u := 1.0 - t
		caminho.append(a * u * u * u + b * 3.0 * u * u * t + cc * 3.0 * u * t * t + d * t * t * t)
	_tubo(ro, caminho, 0.021, 0.011, 8)
	_tubo(dou, [BICO - (BICO - caminho[7]).normalized() * 0.006, BICO + (BICO - caminho[7]).normalized() * 0.004], 0.0125, 0.0125, 8)
	# alça do lado de fora (−X): arco grosso creme, onde a mão esquerda segura
	var alca: Array[Vector3] = []
	for k in 9:
		var ang := PI * (0.12 + 0.76 * k / 8.0)
		alca.append(Vector3(-0.072 - sin(ang) * 0.055, 0.095 - cos(ang) * 0.045, 0.0))
	_tubo(c2, alca, 0.011, 0.011, 7)
	_chaleira = _juntar([ro, c2, dou], [ROSA, CREME, DOURADO])

	var bo := _st()
	_torno_y(bo, Vector3.ZERO, [Vector2(-1.0, 0.0), Vector2(-0.7, 0.72), Vector2(0.0, 1.0), Vector2(0.7, 0.72), Vector2(1.0, 0.0)], 8)
	_bolinha = _juntar([bo], [VAPOR])


static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _juntar(sts: Array, cores: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for i in sts.size():
		(sts[i] as SurfaceTool).commit(m)
		m.surface_set_material(m.get_surface_count() - 1, Catalogo.material(cores[i]))
	return m


## Torno em volta do eixo Y: perfil de Vector2(y, raio), de baixo para cima.
static func _torno_y(st: SurfaceTool, c: Vector3, perfil: Array, lados: int) -> void:
	for s in perfil.size() - 1:
		var p0: Vector2 = perfil[s]
		var p1: Vector2 = perfil[s + 1]
		var d := p1 - p0
		var n2 := Vector2(d.x, -d.y).normalized()  # (normal radial, normal y)
		for i in lados:
			var a0 := TAU * i / lados
			var a1 := TAU * (i + 1) / lados
			var r0 := Vector3(cos(a0), 0, sin(a0))
			var r1 := Vector3(cos(a1), 0, sin(a1))
			var v00 := c + r0 * p0.y + Vector3(0, p0.x, 0)
			var v01 := c + r1 * p0.y + Vector3(0, p0.x, 0)
			var v10 := c + r0 * p1.y + Vector3(0, p1.x, 0)
			var v11 := c + r1 * p1.y + Vector3(0, p1.x, 0)
			var n0 := (r0 * n2.x + Vector3(0, n2.y, 0)).normalized()
			var n1 := (r1 * n2.x + Vector3(0, n2.y, 0)).normalized()
			var nf := (r0 + r1) * 0.5 * n2.x + Vector3(0, n2.y, 0)
			ModeloEscopta._tri_n(st, [v00, v01, v11], [n0, n1, n1], nf)
			ModeloEscopta._tri_n(st, [v00, v11, v10], [n0, n1, n0], nf)


## Tubo seguindo um caminho, raio indo de r0 a r1, pontas fechadas.
static func _tubo(st: SurfaceTool, caminho: Array, r0: float, r1: float, lados: int) -> void:
	var aneis: Array = []
	for k in caminho.size():
		var p: Vector3 = caminho[k]
		var t: Vector3 = (caminho[mini(k + 1, caminho.size() - 1)] - caminho[maxi(k - 1, 0)]).normalized()
		var x := t.cross(Vector3.BACK)
		if x.length() < 0.01:
			x = t.cross(Vector3.UP)
		x = x.normalized()
		var y := t.cross(x).normalized()
		var r := lerpf(r0, r1, float(k) / (caminho.size() - 1))
		var anel: Array[Vector3] = []
		for i in lados:
			var a := TAU * i / lados
			anel.append(p + (x * cos(a) + y * sin(a)) * r)
		aneis.append(anel)
	for k in caminho.size() - 1:
		var A: Array[Vector3] = aneis[k]
		var B: Array[Vector3] = aneis[k + 1]
		for i in lados:
			var j := (i + 1) % lados
			var meio: Vector3 = (caminho[k] + caminho[k + 1]) * 0.5
			var fora := (A[i] + B[j]) * 0.5 - meio
			ModeloEscopta._tri_n(st, [A[i], A[j], B[j]], [(A[i] - caminho[k]).normalized(), (A[j] - caminho[k]).normalized(), (B[j] - caminho[k + 1]).normalized()], fora)
			ModeloEscopta._tri_n(st, [A[i], B[j], B[i]], [(A[i] - caminho[k]).normalized(), (B[j] - caminho[k + 1]).normalized(), (B[i] - caminho[k + 1]).normalized()], fora)
	for ponta in [0, caminho.size() - 1]:
		var anel: Array[Vector3] = aneis[ponta]
		var c: Vector3 = caminho[ponta]
		var fora: Vector3 = (c - caminho[1]) if ponta == 0 else (c - caminho[ponta - 1])
		fora = fora.normalized()
		for i in lados:
			ModeloEscopta._tri_n(st, [c, anel[i], anel[(i + 1) % lados]], [fora, fora, fora], fora)


static func _disco_y(st: SurfaceTool, c: Vector3, r: float, lados: int) -> void:
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		ModeloEscopta._tri_n(st, [c, c + Vector3(cos(a0), 0, sin(a0)) * r, c + Vector3(cos(a1), 0, sin(a1)) * r],
			[Vector3.UP, Vector3.UP, Vector3.UP], Vector3.UP)


static func _disco_z(st: SurfaceTool, c: Vector3, r: float, lados: int) -> void:
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		ModeloEscopta._tri_n(st, [c, c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r],
			[Vector3.BACK, Vector3.BACK, Vector3.BACK], Vector3.BACK)


static func _arco_z(st: SurfaceTool, c: Vector3, r: float, e: float, n: int) -> void:
	for i in n:
		var a0 := deg_to_rad(45.0 + 90.0 * i / n)
		var a1 := deg_to_rad(45.0 + 90.0 * (i + 1) / n)
		var p0 := c + Vector3(cos(a0), sin(a0), 0) * r
		var p1 := c + Vector3(cos(a1), sin(a1), 0) * r
		var q0 := c + Vector3(cos(a0), sin(a0), 0) * (r + e)
		var q1 := c + Vector3(cos(a1), sin(a1), 0) * (r + e)
		var n3 := [Vector3.BACK, Vector3.BACK, Vector3.BACK]
		ModeloEscopta._tri_n(st, [p0, p1, q1], n3, Vector3.BACK)
		ModeloEscopta._tri_n(st, [p0, q1, q0], n3, Vector3.BACK)
