class_name ModeloItens
extends RefCounted
## Modelos dos itens do mapa, feitos em código (malha única, cor no vértice, faces chapadas):
##   - caixa de munição: caixote verde com tampa que abre (dobradiça atrás) e balas em pé dentro;
##   - kit médico: maleta creme com cruz vermelha, alça e travas.
## Cada peça que mexe (tampa, balas) é uma malha separada. Usam o shader das criaturas (Zumbi.shader()).

const VERDE := Color("#79936B")
const VERDE_ESCURO := Color("#4B6549")
const METAL := Color("#4F5452")
const AMARELO := Color("#E1BD5F")
const LATAO := Color("#D9B060")
const COBRE := Color("#C77F58")
const FUNDO := Color("#313831")
const CREME := Color("#E8DFCA")
const CREME_ESCURO := Color("#BCB19D")
const CRUZ := Color("#D84C57")
const VERMELHO_ESCURO := Color("#8E4D58")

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
	# Chapas independentes deixam o interior visível quando a tampa abre.
	st.set_color(VERDE_ESCURO)
	caixa(st, Vector3(0, 0.057, 0), Vector3(0.62, 0.104, 0.34), 0.012)
	st.set_color(VERDE)
	for lado: float in [-1.0, 1.0]:
		caixa(st, Vector3(0, 0.178, lado * 0.158), Vector3(0.618, 0.211, 0.027), 0.009)
		caixa(st, Vector3(lado * 0.293, 0.178, 0), Vector3(0.034, 0.211, 0.321), 0.009)
	# Bandeja escura rebaixada e nervuras estampadas na chapa.
	st.set_color(FUNDO)
	caixa(st, Vector3(0, 0.203, 0), Vector3(0.55, 0.027, 0.285), 0.0)
	st.set_color(VERDE_ESCURO)
	for z: float in [-0.05, 0.05]:
		caixa(st, Vector3(0, 0.222, z), Vector3(0.53, 0.025, 0.013), 0.0)
	for y: float in [0.072, 0.19]:
		caixa(st, Vector3(0, y, 0.171), Vector3(0.492, 0.019, 0.011), 0.0)

	# Alças vazadas e travas de metal.
	st.set_color(METAL)
	for lado: float in [-1.0, 1.0]:
		for z: float in [-0.064, 0.064]:
			caixa(st, Vector3(lado * 0.31, 0.189, z), Vector3(0.036, 0.029, 0.022), 0.0)
		caixa(st, Vector3(lado * 0.324, 0.189, 0), Vector3(0.015, 0.022, 0.147), 0.0)
		caixa(st, Vector3(lado * 0.187, 0.242, 0.180), Vector3(0.055, 0.065, 0.024), 0.005)
		caixa(st, Vector3(lado * 0.187, 0.232, 0.194), Vector3(0.032, 0.02, 0.008), 0.0)

	# Marca amarela chapada, legível mesmo quando só a frente da caixa aparece.
	st.set_color(AMARELO)
	_placa_frontal(st, Vector3(0, 0.129, 0.173), Vector2(0.278, 0.077))
	st.set_color(FUNDO)
	for i in 3:
		var x := -0.067 + i * 0.067
		_placa_frontal(st, Vector3(x, 0.122, 0.174), Vector2(0.023, 0.031))
		_tri(st, Vector3(x - 0.0115, 0.1375, 0.174), Vector3(x + 0.0115, 0.1375, 0.174),
			Vector3(x, 0.154, 0.174), Vector3(0, 0.129, 0.17))
	return _fechar(st)


## Tampa com a dobradiça na origem: rotação em X abre (negativo = para trás).
static func _municao_tampa() -> ArrayMesh:
	var st := _comecar()
	st.set_color(VERDE)
	caixa(st, Vector3(0, 0.022, 0.175), Vector3(0.64, 0.044, 0.36), 0.014)
	# Forro interno e travessas prensadas. Abaixo de y = 0 voltam para dentro da caixa fechada.
	st.set_color(FUNDO)
	caixa(st, Vector3(0, -0.004, 0.172), Vector3(0.478, 0.012, 0.224), 0.0)
	st.set_color(VERDE_ESCURO)
	for z: float in [0.102, 0.244]:
		caixa(st, Vector3(0, -0.012, z), Vector3(0.48, 0.012, 0.024), 0.0)
		caixa(st, Vector3(0, 0.045, z), Vector3(0.50, 0.012, 0.027), 0.0)
	st.set_color(METAL)
	for lado: float in [-1.0, 1.0]:
		caixa(st, Vector3(lado * 0.187, 0.012, 0.352), Vector3(0.055, 0.033, 0.022), 0.0)
		caixa(st, Vector3(lado * 0.168, 0.007, 0.018), Vector3(0.09, 0.030, 0.034), 0.0)
	return _fechar(st)


static func _municao_balas() -> ArrayMesh:
	var st := _comecar()
	for i in 6:
		for k in 3:
			var x := -0.1975 + i * 0.079 + (0.016 if k == 1 else 0.0)
			var z := -0.1 + k * 0.10
			var base := Vector3(x, 0.216, z)
			st.set_color(LATAO)
			cilindro_v(st, base, 0.018, 0.095, 6)
			st.set_color(COBRE)
			piramide(st, base + Vector3(0, 0.095, 0), base + Vector3(0, 0.128, 0), 0.016, 6)
	return _fechar(st)


# ------------------------------------------------------------------ kit médico
static func _medico() -> ArrayMesh:
	var st := _comecar()
	st.set_color(CREME)
	caixa(st, Vector3(0, 0.048, 0), Vector3(0.46, 0.09, 0.32), 0.02)
	caixa(st, Vector3(0, 0.122, 0), Vector3(0.452, 0.052, 0.312), 0.02)
	# O friso acompanha a junta da tampa. As quinas têm proteção emborrachada.
	st.set_color(CREME_ESCURO)
	caixa(st, Vector3(0, 0.094, 0), Vector3(0.466, 0.012, 0.326), 0.0)
	caixa(st, Vector3(0, 0.146, 0), Vector3(0.293, 0.009, 0.237), 0.004)
	st.set_color(VERMELHO_ESCURO)
	for x: float in [-0.204, 0.204]:
		for z: float in [-0.134, 0.134]:
			caixa(st, Vector3(x, 0.029, z), Vector3(0.06, 0.048, 0.061), 0.006)
	# cruz em cima e na frente
	st.set_color(CRUZ)
	caixa(st, Vector3(0, 0.151, 0), Vector3(0.153, 0.004, 0.042), 0.0)
	_placa_frontal(st, Vector3(0.141, 0.061, 0.161), Vector2(0.059, 0.017))
	for lado: float in [-1.0, 1.0]:
		caixa(st, Vector3(0, 0.151, lado * 0.04875), Vector3(0.042, 0.004, 0.0555), 0.0)
		_placa_frontal(st, Vector3(0.141, 0.061 + lado * 0.019, 0.161), Vector2(0.017, 0.021))
	# A alça é vazada e os fechos têm contraste com o estojo.
	st.set_color(VERMELHO_ESCURO)
	for lado: float in [-1.0, 1.0]:
		caixa(st, Vector3(lado * 0.069, 0.077, 0.175), Vector3(0.023, 0.023, 0.041), 0.0)
		caixa(st, Vector3(lado * 0.169, 0.103, 0.166), Vector3(0.036, 0.049, 0.019), 0.005)
		caixa(st, Vector3(lado * 0.124, 0.094, -0.161), Vector3(0.048, 0.028, 0.011), 0.0)
	caixa(st, Vector3(0, 0.077, 0.197), Vector3(0.152, 0.025, 0.021), 0.006)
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


static func _placa_frontal(st: SurfaceTool, centro: Vector3, tamanho: Vector2) -> void:
	# Duas faces triangulares bastam para os símbolos pintados.
	var h := tamanho * 0.5
	var a := centro + Vector3(-h.x, -h.y, 0)
	var b := centro + Vector3(h.x, -h.y, 0)
	var c := centro + Vector3(h.x, h.y, 0)
	var d := centro + Vector3(-h.x, h.y, 0)
	var dentro := centro + Vector3.FORWARD
	_tri(st, a, b, c, dentro)
	_tri(st, a, c, d, dentro)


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
