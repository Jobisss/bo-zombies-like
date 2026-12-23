class_name ModeloItens
extends RefCounted
## Ferramentas de malha feitas em código (malha única, faces chapadas), usadas pelos modelos dos
## itens, das vantagens, da Caixa da Bitonet e dos postos de parede (ModeloPostos).


static func contar_triangulos(m: ArrayMesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size() / 3
	return n


# ------------------------------------------------------------------ ferramentas
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, dentro: Vector3) -> void:
	ModeloEscopta._tri(st, a, b, c, dentro)


## Caixa com as quinas chanfradas (ch = tamanho do chanfro). ch = 0 vira caixa comum.
static func caixa(st: SurfaceTool, centro: Vector3, tam: Vector3, ch: float, b: Basis = Basis()) -> void:
	var h := tam * 0.5
	ch = minf(ch, minf(h.x, minf(h.y, h.z)) * 0.9)
	if ch <= 0.0:
		var v: Array[Vector3] = []
		for i in 8:
			v.append(centro + b * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
		for f in [[1, 3, 7, 5], [0, 4, 6, 2], [2, 6, 7, 3], [0, 1, 5, 4], [4, 5, 7, 6], [0, 2, 3, 1]]:
			_tri(st, v[f[0]], v[f[1]], v[f[2]], centro)
			_tri(st, v[f[0]], v[f[2]], v[f[3]], centro)
		return
	var hi := h - Vector3(ch, ch, ch)
	# ponto da face do eixo "a" (sinal s), com os outros dois eixos nos sinais dados
	var pf := func(a: int, s: float, sinais: Vector3) -> Vector3:
		var p := Vector3(sinais.x * hi.x, sinais.y * hi.y, sinais.z * hi.z)
		p[a] = s * h[a]
		return centro + b * p
	# faces
	for a in 3:
		for s in [-1.0, 1.0]:
			var u := (a + 1) % 3
			var w := (a + 2) % 3
			var q: Array[Vector3] = []
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var sn := Vector3.ZERO
				sn[u] = c.x
				sn[w] = c.y
				q.append(pf.call(a, s, sn))
			_tri(st, q[0], q[1], q[2], centro)
			_tri(st, q[0], q[2], q[3], centro)
	# chanfros das arestas
	for a in 3:
		var bb := (a + 1) % 3
		var k := (a + 2) % 3
		for sa in [-1.0, 1.0]:
			for sb in [-1.0, 1.0]:
				var s1 := Vector3.ZERO
				s1[bb] = sb
				s1[k] = -1.0
				var s2 := s1
				s2[k] = 1.0
				var s3 := Vector3.ZERO
				s3[a] = sa
				s3[k] = -1.0
				var s4 := s3
				s4[k] = 1.0
				var p1: Vector3 = pf.call(a, sa, s1)
				var p2: Vector3 = pf.call(a, sa, s2)
				var p3: Vector3 = pf.call(bb, sb, s3)
				var p4: Vector3 = pf.call(bb, sb, s4)
				_tri(st, p1, p2, p4, centro)
				_tri(st, p1, p4, p3, centro)
	# cantos
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var sn := Vector3(sx, sy, sz)
				_tri(st, pf.call(0, sx, sn), pf.call(1, sy, sn), pf.call(2, sz, sn), centro)


## Cilindro em pé (base embaixo).
static func cilindro_v(st: SurfaceTool, base: Vector3, r: float, alt: float, lados: int) -> void:
	var meio := base + Vector3(0, alt * 0.5, 0)
	var topo := base + Vector3(0, alt, 0)
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		var o0 := Vector3(cos(a0), 0, sin(a0)) * r
		var o1 := Vector3(cos(a1), 0, sin(a1)) * r
		_tri(st, base + o0, base + o1, topo + o1, meio)
		_tri(st, base + o0, topo + o1, topo + o0, meio)
		_tri(st, topo, topo + o0, topo + o1, meio)
		_tri(st, base, base + o1, base + o0, meio)


## Cone/pirâmide da base até a ponta (lados = 4 vira pirâmide). esp > 0 achata em Z (desenho na faixa).
static func piramide(st: SurfaceTool, base: Vector3, ponta: Vector3, r: float, lados: int, esp: float = 0.0) -> void:
	var eixo := (ponta - base).normalized()
	var u := eixo.cross(Vector3.FORWARD if absf(eixo.z) < 0.9 else Vector3.RIGHT).normalized()
	var w := eixo.cross(u).normalized()
	var meio := base + (ponta - base) * 0.3
	var anel: Array[Vector3] = []
	for i in lados:
		var a := TAU * (i + 0.5) / lados
		var o := u * cos(a) * r + w * sin(a) * r
		if esp > 0.0:
			o.z = clampf(o.z, -esp * 0.5, esp * 0.5)
		anel.append(base + o)
	for i in lados:
		var j := (i + 1) % lados
		_tri(st, anel[i], anel[j], ponta, meio)
		_tri(st, base, anel[j], anel[i], meio)
