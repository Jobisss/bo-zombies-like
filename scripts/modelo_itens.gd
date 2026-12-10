class_name ModeloItens
extends RefCounted
## Modelos dos itens do mapa, feitos em código (malha única, cor no vértice, faces chapadas):
##   - caixa de munição: caixote verde com tampa que abre (dobradiça atrás) e balas em pé dentro;
##   - kit médico: maleta creme com cruz vermelha, alça e travas.
## Cada peça que mexe (tampa, balas) é uma malha separada. Usam o shader das criaturas (Zumbi.shader()).

const VERDE := Color("#86AE7F")
const VERDE_ESCURO := Color("#5F8259")
const METAL := Color("#4A4E57")
const AMARELO := Color("#F7D154")
const LATAO := Color("#E8C468")
const COBRE := Color("#D98A5B")
const FUNDO := Color("#2F3A2E")
const CREME := Color("#F4EEE6")
const CREME_ESCURO := Color("#D9CFC4")
const CRUZ := Color("#E8505B")
const ROSA := Color("#F2A3A6")

## Altura da dobradiça da tampa (e onde ela fica, em z).
const DOBRADICA := Vector3(0, 0.285, -0.175)

static var _cache: Dictionary = {}


static func malha(nome: String) -> ArrayMesh:
	if not _cache.has(nome):
		match nome:
			"municao_corpo": _cache[nome] = _municao_corpo()
			"municao_tampa": _cache[nome] = _municao_tampa()
			"municao_balas": _cache[nome] = _municao_balas()
			"medico": _cache[nome] = _medico()
	return _cache[nome]


static func contar_triangulos(m: ArrayMesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size() / 3
	return n


# ------------------------------------------------------------------ caixa de munição
static func _municao_corpo() -> ArrayMesh:
	var st := _comecar()
	st.set_color(VERDE)
	caixa(st, Vector3(0, 0.14, 0), Vector3(0.62, 0.27, 0.34), 0.022)
	# reforços das pontas e o rodapé
	st.set_color(VERDE_ESCURO)
	for sx in [-1.0, 1.0]:
		caixa(st, Vector3(sx * 0.255, 0.14, 0), Vector3(0.05, 0.28, 0.36), 0.012)
	caixa(st, Vector3(0, 0.014, 0), Vector3(0.58, 0.028, 0.32), 0.008)
	# boca aberta (fundo escuro em cima)
	st.set_color(FUNDO)
	caixa(st, Vector3(0, 0.276, 0), Vector3(0.52, 0.012, 0.28), 0.0)
	# alças nas pontas
	st.set_color(METAL)
	for sx in [-1.0, 1.0]:
		caixa(st, Vector3(sx * 0.3, 0.2, -0.055), Vector3(0.04, 0.03, 0.022), 0.005)
		caixa(st, Vector3(sx * 0.3, 0.2, 0.055), Vector3(0.04, 0.03, 0.022), 0.005)
		caixa(st, Vector3(sx * 0.322, 0.2, 0), Vector3(0.018, 0.026, 0.14), 0.006)
	# travas da frente
	for sx in [-1.0, 1.0]:
		caixa(st, Vector3(sx * 0.15, 0.245, 0.176), Vector3(0.05, 0.06, 0.018), 0.006)
		caixa(st, Vector3(sx * 0.15, 0.215, 0.188), Vector3(0.026, 0.02, 0.012), 0.003)
	# faixa amarela com a "bala" desenhada
	st.set_color(AMARELO)
	caixa(st, Vector3(0, 0.12, 0.172), Vector3(0.3, 0.075, 0.008), 0.002)
	st.set_color(METAL)
	for i in 3:
		var x := -0.07 + i * 0.07
		caixa(st, Vector3(x, 0.112, 0.178), Vector3(0.02, 0.04, 0.006), 0.0)
		piramide(st, Vector3(x, 0.132, 0.178), Vector3(x, 0.15, 0.178), 0.01, 4, 0.006)
	return _fechar(st)


## Tampa com a dobradiça na origem: rotação em X abre (negativo = para trás).
static func _municao_tampa() -> ArrayMesh:
	var st := _comecar()
	st.set_color(VERDE)
	caixa(st, Vector3(0, 0.022, 0.175), Vector3(0.64, 0.044, 0.36), 0.014)
	st.set_color(VERDE_ESCURO)
	for sx in [-1.0, 1.0]:
		caixa(st, Vector3(sx * 0.255, 0.024, 0.175), Vector3(0.05, 0.05, 0.37), 0.01)
	caixa(st, Vector3(0, 0.05, 0.175), Vector3(0.4, 0.012, 0.22), 0.004)
	st.set_color(METAL)
	for sx in [-1.0, 1.0]:
		caixa(st, Vector3(sx * 0.15, 0.01, 0.355), Vector3(0.05, 0.03, 0.016), 0.004)
	return _fechar(st)


static func _municao_balas() -> ArrayMesh:
	var st := _comecar()
	for i in 7:
		for k in 3:
			var x := -0.21 + i * 0.07 + (0.035 if k == 1 else 0.0)
			if x > 0.24:
				continue
			var z := -0.085 + k * 0.085
			var alt := 0.075 + 0.012 * float((i * 7 + k * 3) % 3)
			var base := Vector3(x, 0.255, z)
			st.set_color(LATAO)
			cilindro_v(st, base, 0.019, alt, 6)
			st.set_color(COBRE)
			piramide(st, base + Vector3(0, alt, 0), base + Vector3(0, alt + 0.04, 0), 0.017, 6)
	return _fechar(st)


# ------------------------------------------------------------------ kit médico
static func _medico() -> ArrayMesh:
	var st := _comecar()
	st.set_color(CREME)
	caixa(st, Vector3(0, 0.048, 0), Vector3(0.46, 0.09, 0.32), 0.02)
	caixa(st, Vector3(0, 0.122, 0), Vector3(0.452, 0.052, 0.312), 0.02)
	# risca da tampa e cantoneiras
	st.set_color(CREME_ESCURO)
	caixa(st, Vector3(0, 0.094, 0), Vector3(0.466, 0.012, 0.326), 0.004)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			caixa(st, Vector3(sx * 0.215, 0.075, sz * 0.145), Vector3(0.045, 0.13, 0.045), 0.012)
	# cruz em cima e na frente
	st.set_color(CRUZ)
	caixa(st, Vector3(0, 0.151, 0), Vector3(0.17, 0.01, 0.055), 0.003)
	caixa(st, Vector3(0, 0.151, 0), Vector3(0.055, 0.01, 0.17), 0.003)
	caixa(st, Vector3(0.12, 0.05, 0.162), Vector3(0.06, 0.02, 0.006), 0.0)
	caixa(st, Vector3(0.12, 0.05, 0.162), Vector3(0.02, 0.06, 0.006), 0.0)
	# alça e travas
	st.set_color(ROSA)
	for sx in [-1.0, 1.0]:
		caixa(st, Vector3(sx * 0.08, 0.075, 0.168), Vector3(0.022, 0.03, 0.02), 0.004)
	caixa(st, Vector3(0, 0.075, 0.188), Vector3(0.19, 0.026, 0.024), 0.008)
	for sx in [-1.0, 1.0]:
		caixa(st, Vector3(sx * 0.17, 0.1, 0.163), Vector3(0.035, 0.04, 0.012), 0.004)
	return _fechar(st)


# ------------------------------------------------------------------ ferramentas
static func _comecar() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _fechar(st: SurfaceTool) -> ArrayMesh:
	return st.commit()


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
