class_name ModeloEscopta
extends RefCounted
## Modelo da EscoPTa: escopeta de bomba vermelha com estrelas.
## Feita em código, como as outras armas, mas numa malha só com 4 superfícies
## (vermelho, vermelho claro, metal escuro, estrelas) = 4 draw calls e ~600 triângulos.
## Frente da arma = -Z. Medidas em metros, antes da escala da mão (Atirador.ESCALA_MAO).

const VERMELHO := Color("#E5484D")
const VERMELHO_CLARO := Color("#F27A7D")
const METAL := Color("#4A4E57")
const ESTRELA := Color("#FFF1B8")

## Onde sai o tiro (ponta do cano).
const CANO_Z := -0.64

enum { S_VERMELHO, S_CLARO, S_METAL, S_ESTRELA }


static func criar() -> MeshInstance3D:
	var sts: Array[SurfaceTool] = []
	for i in 4:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)

	var vm := sts[S_VERMELHO]
	var cl := sts[S_CLARO]
	var mt := sts[S_METAL]
	var es := sts[S_ESTRELA]

	# corpo (receptor), com a parte de cima mais estreita
	_caixa(vm, Vector3(0.07, 0.07, 0.27), Vector3(0, -0.005, -0.03))
	_caixa(vm, Vector3(0.056, 0.022, 0.25), Vector3(0, 0.04, -0.03))
	# guarda-mato (aro) e gatilho
	_caixa(mt, Vector3(0.014, 0.01, 0.075), Vector3(0, -0.083, 0.015))
	_caixa(mt, Vector3(0.014, 0.045, 0.01), Vector3(0, -0.06, -0.022))
	_caixa(mt, Vector3(0.008, 0.032, 0.01), Vector3(0, -0.055, 0.012), 0.3)
	# cano e tubo do carregador
	_cilindro(mt, 0.021, Vector3(0, 0.022, -0.15), Vector3(0, 0.022, CANO_Z), 8)
	_cilindro(mt, 0.017, Vector3(0, -0.022, -0.15), Vector3(0, -0.022, -0.55), 8)
	# boca do cano (anel vermelho) e alça de mira dourada
	_cilindro(vm, 0.026, Vector3(0, 0.022, CANO_Z + 0.03), Vector3(0, 0.022, CANO_Z - 0.002), 8)
	_caixa(es, Vector3(0.01, 0.018, 0.012), Vector3(0, 0.05, CANO_Z + 0.015))
	# bomba (telha) com sulcos
	_caixa(cl, Vector3(0.068, 0.05, 0.17), Vector3(0, -0.026, -0.37))
	for i in 4:
		_caixa(vm, Vector3(0.072, 0.008, 0.012), Vector3(0, -0.026, -0.43 + i * 0.04))
	# empunhadura e coronha curta (não entra na câmera ao mirar)
	_caixa(vm, Vector3(0.05, 0.12, 0.06), Vector3(0, -0.085, 0.11), -0.35)
	_caixa(vm, Vector3(0.06, 0.07, 0.12), Vector3(0, -0.035, 0.17), -0.12)
	_caixa(mt, Vector3(0.064, 0.076, 0.015), Vector3(0, -0.04, 0.235), -0.12)

	# estrelas: uma grande de cada lado do corpo, uma na bomba e uma na coronha
	for lado in [-1.0, 1.0]:
		_estrela(es, lado, 0.035 + 0.001, Vector2(-0.04, 0.0), 0.03)
		_estrela(es, lado, 0.034 + 0.001, Vector2(-0.37, -0.026), 0.019)
		_estrela(es, lado, 0.030 + 0.001, Vector2(0.17, -0.035), 0.017)
	# estrela no topo do corpo, olhando para o jogador
	_estrela_topo(es, 0.051 + 0.001, Vector2(0.0, 0.05), 0.016)

	var mesh := ArrayMesh.new()
	var cores := [VERMELHO, VERMELHO_CLARO, METAL, ESTRELA]
	for i in 4:
		sts[i].commit(mesh)
		mesh.surface_set_material(i, Catalogo.material(cores[i], i == S_ESTRELA))
	var mi := MeshInstance3D.new()
	mi.name = "EscoPTa"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Triângulo virado para longe de "dentro" (um ponto no meio da peça).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, dentro: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot((a + b + c) / 3.0 - dentro) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	# no Godot a frente do triângulo é desenhada no sentido horário
	st.set_normal(n)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, dentro: Vector3) -> void:
	_tri(st, a, b, c, dentro)
	_tri(st, a, c, d, dentro)


static func _caixa(st: SurfaceTool, t: Vector3, p: Vector3, inclina: float = 0.0) -> void:
	var h := t * 0.5
	var b := Basis(Vector3.RIGHT, inclina)
	var v: Array[Vector3] = []
	for i in 8:
		var c := Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z)
		v.append(p + b * c)
	_quad(st, v[1], v[3], v[7], v[5], p)  # +X
	_quad(st, v[0], v[4], v[6], v[2], p)  # -X
	_quad(st, v[2], v[6], v[7], v[3], p)  # +Y
	_quad(st, v[0], v[1], v[5], v[4], p)  # -Y
	_quad(st, v[4], v[5], v[7], v[6], p)  # +Z
	_quad(st, v[0], v[2], v[3], v[1], p)  # -Z


## Cilindro deitado ao longo de Z.
static func _cilindro(st: SurfaceTool, r: float, de: Vector3, ate: Vector3, lados: int) -> void:
	var meio := (de + ate) * 0.5
	var anel_a: Array[Vector3] = []
	var anel_b: Array[Vector3] = []
	for i in lados:
		var ang := TAU * (i + 0.5) / lados
		var o := Vector3(cos(ang) * r, sin(ang) * r, 0)
		anel_a.append(de + o)
		anel_b.append(ate + o)
	for i in lados:
		var j := (i + 1) % lados
		_quad(st, anel_a[i], anel_a[j], anel_b[j], anel_b[i], meio)
	for i in range(1, lados - 1):
		_tri(st, anel_b[0], anel_b[i], anel_b[i + 1], meio)
		_tri(st, anel_a[0], anel_a[i], anel_a[i + 1], meio)


## Pontas da estrela (10 pontos: externo, interno, ...) num plano 2D, ponta para cima.
static func _pontas(r: float) -> Array[Vector2]:
	var p: Array[Vector2] = []
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		var ang := PI * 0.5 + TAU * i / 10.0
		p.append(Vector2(cos(ang), sin(ang)) * rr)
	return p


## Estrela de 5 pontas em relevo na lateral (lado -1 ou 1), no plano ZY.
## centro.x = z, centro.y = y. A estrela "olha" para fora pela lateral.
static func _estrela(st: SurfaceTool, lado: float, x: float, centro: Vector2, r: float) -> void:
	var esp := 0.004
	var pts := _pontas(r)
	var base: Array[Vector3] = []
	var topo: Array[Vector3] = []
	for q in pts:
		# -lado no z para a ponta ficar em cima e a estrela não sair espelhada
		var y := centro.y + q.y
		var z := centro.x + q.x * lado
		base.append(Vector3(x * lado, y, z))
		topo.append(Vector3((x + esp) * lado, y, z))
	var meio := Vector3((x + esp) * lado, centro.y, centro.x)
	_tampa_e_lados(st, base, topo, meio, Vector3(lado, 0, 0))


## Estrela deitada no topo da arma (plano XZ), ponta para a frente.
static func _estrela_topo(st: SurfaceTool, y: float, centro: Vector2, r: float) -> void:
	var esp := 0.004
	var pts := _pontas(r)
	var base: Array[Vector3] = []
	var topo: Array[Vector3] = []
	for q in pts:
		base.append(Vector3(q.x, y, centro.x - q.y))
		topo.append(Vector3(q.x, y + esp, centro.x - q.y))
	var meio := Vector3(0, y + esp, centro.x)
	_tampa_e_lados(st, base, topo, meio, Vector3.UP)


static func _tampa_e_lados(st: SurfaceTool, base: Array[Vector3], topo: Array[Vector3], meio: Vector3, fora: Vector3) -> void:
	var dentro := meio - fora * 0.003
	var n := topo.size()
	for i in n:
		var j := (i + 1) % n
		_tri(st, meio, topo[i], topo[j], dentro)
		_quad(st, base[i], base[j], topo[j], topo[i], dentro)
