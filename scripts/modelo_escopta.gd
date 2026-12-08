class_name ModeloEscopta
extends RefCounted
## Modelo da EscoPTa: escopeta de bomba vermelha com estrelas.
## Feita em código, como as outras armas, mas numa malha só com 4 superfícies
## (vermelho, vermelho claro, metal escuro, estrelas) = 4 draw calls e ~1.500 triângulos.
## Corpo e coronha são perfis com cantos chanfrados; cano, tubo e bomba são peças de torno.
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

	# corpo + coronha numa peça só, com cantos chanfrados (perfil visto de lado: z, y)
	_perfil(vm, [
		Vector2(-0.172, 0.034), Vector2(-0.165, 0.041), Vector2(-0.12, 0.046), Vector2(0.0, 0.048),
		Vector2(0.04, 0.045), Vector2(0.075, 0.031), Vector2(0.14, 0.021), Vector2(0.248, 0.014),
		Vector2(0.252, -0.03), Vector2(0.245, -0.088), Vector2(0.18, -0.076), Vector2(0.12, -0.062),
		Vector2(0.085, -0.05), Vector2(0.06, -0.042), Vector2(-0.165, -0.042), Vector2(-0.172, -0.036),
	], 0.032, 0.01)
	# soleira de borracha
	_perfil(mt, [
		Vector2(0.246, 0.016), Vector2(0.262, 0.016), Vector2(0.266, -0.03), Vector2(0.259, -0.092),
		Vector2(0.243, -0.09), Vector2(0.25, -0.03),
	], 0.033, 0.006)
	# guarda-mato (aro em U) e gatilho curvo
	_perfil(mt, [
		Vector2(-0.03, -0.04), Vector2(-0.03, -0.07), Vector2(-0.02, -0.085), Vector2(0.03, -0.088),
		Vector2(0.05, -0.075), Vector2(0.062, -0.04), Vector2(0.05, -0.042), Vector2(0.04, -0.07),
		Vector2(0.028, -0.077), Vector2(-0.013, -0.075), Vector2(-0.019, -0.066), Vector2(-0.019, -0.04),
	], 0.008, 0.002)
	_perfil(mt, [
		Vector2(0.0, -0.04), Vector2(0.008, -0.04), Vector2(0.013, -0.058), Vector2(0.008, -0.071),
		Vector2(0.002, -0.069), Vector2(0.005, -0.057),
	], 0.004, 0.001)
	# janela de ejeção (lado direito) e alça de mira traseira
	_perfil(mt, [Vector2(-0.16, 0.025), Vector2(-0.105, 0.025), Vector2(-0.105, -0.002), Vector2(-0.16, -0.002)], 0.0335, 0.002)
	_perfil(mt, [Vector2(-0.158, 0.046), Vector2(-0.146, 0.046), Vector2(-0.146, 0.056), Vector2(-0.158, 0.054)], 0.008, 0.002)

	# cano redondo com faixa vermelha na boca, trilho em cima e mira dourada
	var eixo_cano := Vector2(0.0, 0.022)
	_torno(mt, eixo_cano, [Vector2(-0.17, 0.0), Vector2(-0.17, 0.019), Vector2(-0.6, 0.019), Vector2(-0.6, 0.0)], 12)
	_torno(vm, eixo_cano, [
		Vector2(-0.598, 0.0), Vector2(-0.598, 0.021), Vector2(-0.602, 0.024), Vector2(-0.636, 0.024),
		Vector2(-0.64, 0.021), Vector2(-0.64, 0.0)], 12)
	_torno(mt, eixo_cano, [Vector2(-0.6, 0.0), Vector2(-0.6, 0.013), Vector2(-0.641, 0.013), Vector2(-0.641, 0.0)], 8)
	_perfil(mt, [Vector2(-0.168, 0.046), Vector2(-0.6, 0.046), Vector2(-0.6, 0.036), Vector2(-0.168, 0.036)], 0.004, 0.0)
	_torno(es, Vector2(0.0, 0.048), [Vector2(-0.614, 0.0), Vector2(-0.616, 0.006), Vector2(-0.624, 0.006), Vector2(-0.626, 0.0)], 6)

	# tubo do carregador com tampa e abraçadeira ligando ao cano
	var eixo_tubo := Vector2(0.0, -0.022)
	_torno(mt, eixo_tubo, [Vector2(-0.17, 0.0), Vector2(-0.17, 0.016), Vector2(-0.555, 0.016), Vector2(-0.555, 0.0)], 10)
	_torno(vm, eixo_tubo, [
		Vector2(-0.553, 0.0), Vector2(-0.553, 0.018), Vector2(-0.572, 0.018), Vector2(-0.578, 0.012), Vector2(-0.578, 0.0)], 10)
	_perfil(cl, [
		Vector2(-0.515, 0.03), Vector2(-0.535, 0.03), Vector2(-0.538, 0.0), Vector2(-0.535, -0.032),
		Vector2(-0.515, -0.032), Vector2(-0.512, 0.0)], 0.022, 0.005)

	# bomba arredondada (8 lados) com frisos atrás para a mão
	var bomba: Array[Vector2] = [Vector2(-0.265, 0.0), Vector2(-0.265, 0.024), Vector2(-0.272, 0.031)]
	for k in 5:
		var z := -0.28 - k * 0.018
		bomba.append(Vector2(z, 0.031))
		bomba.append(Vector2(z - 0.004, 0.027))
		bomba.append(Vector2(z - 0.009, 0.027))
		bomba.append(Vector2(z - 0.013, 0.031))
	bomba.append_array([Vector2(-0.445, 0.031), Vector2(-0.458, 0.025), Vector2(-0.462, 0.0)])
	_torno(cl, eixo_tubo, bomba, 8)

	# estrelas: grande no corpo, média na coronha e na bomba, e uma no topo
	for lado in [-1.0, 1.0]:
		_estrela(es, lado, 0.032 + 0.0005, Vector2(-0.045, 0.0), 0.027)
		_estrela(es, lado, 0.032 + 0.0005, Vector2(0.175, -0.03), 0.019)
		_estrela(es, lado, 0.0287 + 0.0005, Vector2(-0.41, -0.022), 0.016)
	_estrela_topo(es, 0.048 + 0.0005, Vector2(-0.02, 0.0), 0.016)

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


## Peça "recortada": um perfil visto de lado (pontos z, y) com espessura 2 * x_meia,
## e cantos chanfrados para não parecer caixa.
static func _perfil(st: SurfaceTool, pts: Array, x_meia: float, chanfro: float) -> void:
	var n := pts.size()
	var area := 0.0
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	var sinal := 1.0 if area > 0.0 else -1.0
	# normal de cada aresta apontando para fora do perfil
	var fora: Array[Vector2] = []
	for i in n:
		var d: Vector2 = (pts[(i + 1) % n] - pts[i]).normalized()
		fora.append(Vector2(d.y, -d.x) * sinal)
	var dentro2: Array[Vector2] = []
	for i in n:
		var m := (fora[i] + fora[(i + n - 1) % n]).normalized()
		var c := maxf(m.dot(fora[i]), 0.35)
		dentro2.append(pts[i] - m * (chanfro / c))
	var xc := x_meia - chanfro
	for i in n:
		var j := (i + 1) % n
		var f := Vector3(0, fora[i].y, fora[i].x)
		var pa: Vector2 = pts[i]
		var pb: Vector2 = pts[j]
		var a0 := Vector3(-xc, pa.y, pa.x)
		var a1 := Vector3(xc, pa.y, pa.x)
		var b0 := Vector3(-xc, pb.y, pb.x)
		var b1 := Vector3(xc, pb.y, pb.x)
		var meio := (a0 + b1) * 0.5
		_quad(st, a0, b0, b1, a1, meio - f)
		if chanfro > 0.0:
			for sx in [-1.0, 1.0]:
				var e0 := Vector3(sx * xc, pa.y, pa.x)
				var e1 := Vector3(sx * xc, pb.y, pb.x)
				var i0 := Vector3(sx * x_meia, dentro2[i].y, dentro2[i].x)
				var i1 := Vector3(sx * x_meia, dentro2[j].y, dentro2[j].x)
				_quad(st, e0, e1, i1, i0, (e0 + i1) * 0.5 - f - Vector3(sx, 0, 0))
	var poly := PackedVector2Array(dentro2 if chanfro > 0.0 else pts)
	var tris := Geometry2D.triangulate_polygon(poly)
	for sx in [-1.0, 1.0]:
		for t in range(0, tris.size(), 3):
			var v: Array[Vector3] = []
			for q in 3:
				var p2 := poly[tris[t + q]]
				v.append(Vector3(sx * x_meia, p2.y, p2.x))
			_tri(st, v[0], v[1], v[2], (v[0] + v[1] + v[2]) / 3.0 - Vector3(sx, 0, 0))


## Peça de torno, deitada ao longo de Z: perfil (z, raio) indo de trás para a frente,
## começando e terminando no raio 0. Normais suaves em volta, para parecer redonda.
static func _torno(st: SurfaceTool, eixo: Vector2, perfil: Array, lados: int) -> void:
	var c := Vector3(eixo.x, eixo.y, 0)
	for s in perfil.size() - 1:
		var p0: Vector2 = perfil[s]
		var p1: Vector2 = perfil[s + 1]
		var d := p1 - p0
		var nz := d.y
		var nr := -d.x
		var l := Vector2(nz, nr).length()
		if l < 0.00001:
			continue
		nz /= l
		nr /= l
		for i in lados:
			var a0 := TAU * (i + 0.5) / lados
			var a1 := TAU * (i + 1.5) / lados
			var r0 := Vector3(cos(a0), sin(a0), 0)
			var r1 := Vector3(cos(a1), sin(a1), 0)
			var v00 := c + r0 * p0.y + Vector3(0, 0, p0.x)
			var v01 := c + r1 * p0.y + Vector3(0, 0, p0.x)
			var v10 := c + r0 * p1.y + Vector3(0, 0, p1.x)
			var v11 := c + r1 * p1.y + Vector3(0, 0, p1.x)
			var n0 := (r0 * nr + Vector3(0, 0, nz)).normalized()
			var n1 := (r1 * nr + Vector3(0, 0, nz)).normalized()
			var nf := ((r0 + r1) * 0.5 * nr + Vector3(0, 0, nz))
			_tri_n(st, [v00, v01, v11], [n0, n1, n1], nf)
			_tri_n(st, [v00, v11, v10], [n0, n1, n0], nf)


static func _tri_n(st: SurfaceTool, v: Array, n: Array, fora: Vector3) -> void:
	var a: Vector3 = v[0]
	var b: Vector3 = v[1]
	var c: Vector3 = v[2]
	var face := (b - a).cross(c - a)
	if face.length_squared() < 1e-14:
		return
	var ordem := [0, 2, 1] if face.dot(fora) > 0.0 else [0, 1, 2]
	for k in ordem:
		st.set_normal(n[k])
		st.add_vertex(v[k])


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
