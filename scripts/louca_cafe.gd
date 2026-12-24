class_name LoucaCafe
extends ModeloTurbo
## A louça da Xícara Escaldante: a xícara de gato e a cafeteira italiana (moka), feitas com as mesmas
## peças e pintura das armas do 2º turbo. A normal é creme, com o gato morrendo de sono, e a moka é
## vermelha. A nobre (2º turbo) é preta e dourada, com o gato ligadão, e a moka ganha uma cúpula de
## vidro com o café fervendo e um relógio de pressão.
## Origem da xícara no meio do corpo; a cara olha para +Z e o rabo (a asa) fica em +X.
## Origem da moka no meio; bico em +X e cabo em -X.

enum { LOUCA, ROSA, CALDA, ESMALTE, ACO, PRETO, CAFE, OLHO }

const TONS := """
	vec3(0.60, 0.46, 0.50), vec3(0.80, 0.66, 0.64), vec3(0.97, 0.89, 0.78), vec3(1.0, 0.96, 0.87), vec3(1.0, 1.0, 1.0),
	vec3(0.70, 0.30, 0.38), vec3(0.86, 0.42, 0.48), vec3(0.98, 0.60, 0.62), vec3(1.0, 0.76, 0.76), vec3(1.0, 0.94, 0.92),
	vec3(0.20, 0.08, 0.09), vec3(0.32, 0.13, 0.11), vec3(0.46, 0.20, 0.13), vec3(0.62, 0.31, 0.19), vec3(0.95, 0.74, 0.54),
	vec3(0.36, 0.05, 0.13), vec3(0.58, 0.09, 0.15), vec3(0.84, 0.18, 0.18), vec3(0.97, 0.36, 0.29), vec3(1.0, 0.84, 0.76),
	vec3(0.36, 0.34, 0.46), vec3(0.54, 0.52, 0.64), vec3(0.76, 0.75, 0.83), vec3(0.91, 0.91, 0.95), vec3(1.0, 1.0, 1.0),
	vec3(0.10, 0.07, 0.14), vec3(0.16, 0.12, 0.21), vec3(0.25, 0.20, 0.31), vec3(0.38, 0.32, 0.46), vec3(0.70, 0.64, 0.80),
	vec3(0.22, 0.08, 0.06), vec3(0.32, 0.13, 0.09), vec3(0.43, 0.19, 0.11), vec3(0.78, 0.48, 0.27), vec3(0.97, 0.80, 0.55),
	vec3(0.20, 0.10, 0.16), vec3(0.20, 0.10, 0.16), vec3(0.20, 0.10, 0.16), vec3(0.20, 0.10, 0.16), vec3(0.20, 0.10, 0.16)
"""
const TONS_NOBRE := """
	vec3(0.07, 0.05, 0.13), vec3(0.13, 0.10, 0.22), vec3(0.21, 0.16, 0.33), vec3(0.36, 0.29, 0.53), vec3(0.80, 0.74, 1.0),
	vec3(0.62, 0.14, 0.36), vec3(0.84, 0.24, 0.46), vec3(1.0, 0.42, 0.58), vec3(1.0, 0.64, 0.72), vec3(1.0, 0.92, 0.94),
	vec3(0.62, 0.30, 0.10), vec3(0.82, 0.47, 0.16), vec3(0.97, 0.70, 0.31), vec3(1.0, 0.85, 0.52), vec3(1.0, 0.98, 0.84),
	vec3(0.36, 0.14, 0.13), vec3(0.62, 0.28, 0.18), vec3(0.88, 0.48, 0.27), vec3(1.0, 0.70, 0.44), vec3(1.0, 0.93, 0.76),
	vec3(0.52, 0.27, 0.07), vec3(0.80, 0.49, 0.09), vec3(0.98, 0.75, 0.17), vec3(1.0, 0.90, 0.44), vec3(1.0, 1.0, 0.86),
	vec3(0.08, 0.06, 0.12), vec3(0.14, 0.11, 0.20), vec3(0.22, 0.18, 0.30), vec3(0.36, 0.31, 0.46), vec3(0.72, 0.66, 0.84),
	vec3(0.28, 0.09, 0.05), vec3(0.45, 0.17, 0.07), vec3(0.68, 0.30, 0.10), vec3(1.0, 0.65, 0.24), vec3(1.0, 0.90, 0.58),
	vec3(1.0, 0.97, 0.80), vec3(1.0, 0.97, 0.80), vec3(1.0, 0.97, 0.80), vec3(1.0, 0.97, 0.80), vec3(1.0, 0.97, 0.80)
"""
## O tampo de café fica em y = 0 da própria malha (espiral de creme); o resto do tipo CAFE é a cúpula
## de vidro, com bolhas subindo.
const PINTURA := """claridade = 0.80;
	if (tipo == 6) {
		if (abs(p.y) < 0.0005) {
			float d = length(p.xz);
			float s = fract(atan(p.z, p.x) / 6.2832 * 2.0 + d * 1.9 - TIME * %GIRO%);
			cor = cor_de(6, d > 0.93 ? 0.75 : (step(0.70, s) * step(0.12, d) > 0.5 ? 0.75 : 0.45));
		} else {
			vec2 q = vec2(atan(p.z, p.x) * 3.2, p.y * 62.0 - TIME * (1.3 + 4.0 * febre));
			q.x += 0.5 * mod(floor(q.y), 2.0);
			float b = length(fract(q) - 0.5);
			cor = cor_de(6, b < 0.13 ? 0.95 : (b < 0.27 ? 0.75 : (p.y > %NIVEL% ? 0.62 : 0.45)));
			claridade = 0.95;
		}
		acesa = 0.6;
	}
	if (tipo == 7) { claridade = %OLHO%; acesa = 1.0; }"""

## [altura, raio] da xícara por fora, de cima para baixo (a boca e o pé entram à parte).
const LATERAL := [[0.066, 0.0745], [0.040, 0.0795], [0.008, 0.0800], [-0.022, 0.0765], [-0.046, 0.0675], [-0.062, 0.0535]]
const EM_PE := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))  # torno do FormaArma (eixo Z) em pé

var nobre := false


static func _pronto(e_nobre: bool) -> Dictionary:
	var nome := "CafeteiraTurbo" if e_nobre else "LoucaCafe"
	if not _prontos.has(nome):
		var base := LoucaCafe.new()
		base.nobre = e_nobre
		base._preparar(nome)
		base.free()
	return _prontos[nome]


## Uma malha da louça ("Xicara", "Moka", "Tampo"...) com a pintura dela, para usar fora daqui.
static func peca(malha: String, e_nobre := false) -> MeshInstance3D:
	var pronto := _pronto(e_nobre)
	var mi := MeshInstance3D.new()
	mi.name = malha
	mi.mesh = pronto["malhas"][malha]
	mi.material_override = pronto["material"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _receita() -> Dictionary:
	var lisa := Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
	return {"tons": TONS_NOBRE if nobre else TONS, "lustram": 6, "fosco": OLHO,
		"pintura": PINTURA.replace("%GIRO%", "0.9" if nobre else "0.12").replace("%NIVEL%", "0.118")
			.replace("%OLHO%", "1.0" if nobre else "0.7"),
		"gravura": ImageTexture.create_from_image(lisa), "faces": "0.0"}


func _fazer_malhas() -> Dictionary:
	var m := {"Xicara": _xicara(), "Moka": _moka(), "Tampo": _tampo()}
	if nobre:
		m["Ponteiro"] = _ponteiro()
		m["Tampa"] = _tampa()
	return m


# ------------------------------------------------------------------ xícara
## Raio da xícara por fora nesta altura.
static func _raio(y: float) -> float:
	for i in LATERAL.size() - 1:
		if y >= float(LATERAL[i + 1][0]):
			return remap(y, LATERAL[i][0], LATERAL[i + 1][0], LATERAL[i][1], LATERAL[i + 1][1]) if y < 0.066 else 0.0745
	return LATERAL[-1][1]


## Ponto colado na parede. x = distância pela curva, a partir da frente (+Z); direita = +X.
static func _na_parede(q: Vector2, sobe: float) -> Array:
	var ang := q.x / 0.079
	var n := Vector3(sin(ang), 0, cos(ang))
	return [n * (_raio(q.y) + sobe) + Vector3.UP * q.y, n]


## Desenho chapado colado na parede (polígono convexo).
static func _adesivo(f: FormaArma, pts: Array, tipo: int, sobe := 0.0012) -> void:
	for i in range(1, pts.size() - 1):
		var a := _na_parede(pts[0], sobe)
		var b := _na_parede(pts[i], sobe)
		var c := _na_parede(pts[i + 1], sobe)
		f.tri([a[0], b[0], c[0]], [a[1], b[1], c[1]], tipo)


static func _oval(c: Vector2, rx: float, ry: float, de := 0.0, ate := TAU, lados := 14) -> Array:
	var pts: Array = []
	for i in lados + (1 if ate - de < TAU - 0.01 else 0):
		var a := lerpf(de, ate, float(i) / lados)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Risco grosso de pincel pela parede.
static func _risco(f: FormaArma, pts: Array, grossura: float, tipo: int, sobe := 0.0016) -> void:
	for i in pts.size() - 1:
		var rumo: Vector2 = ((pts[i + 1] as Vector2) - pts[i]).normalized()
		var lado := rumo.orthogonal() * grossura * 0.5
		var folga := rumo * grossura * 0.22
		_adesivo(f, [pts[i] - lado - folga, pts[i + 1] - lado + folga, pts[i + 1] + lado + folga, pts[i] + lado - folga], tipo, sobe)


func _xicara() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(EM_PE, Vector3.ZERO)
	# de dentro para fora: fundo, parede de dentro, beiço redondo, lateral, pé
	var perfil: Array = [[-0.050, 0.0], [-0.050, 0.044], [-0.020, 0.066], [0.040, 0.0705], [0.070, 0.0660],
		[0.0755, 0.0680], [0.0765, 0.0715], [0.0735, 0.0750]]
	perfil.append_array(LATERAL)
	f.torno(0.0, perfil, LOUCA, 20)
	f.torno(0.0, [[-0.060, 0.0560], [-0.070, 0.0570], [-0.076, 0.0530], [-0.076, 0.0]], ACO if nobre else LOUCA, 16)
	f.mover = Transform3D.IDENTITY
	_calda(f)
	# orelhas, na frente da boca, com o lado de dentro virado para quem segura
	for lado in [-1.0, 1.0]:
		var giro := Basis(Vector3.UP, lado * 0.78) * Basis(Vector3.BACK, lado * -0.16) * Basis(Vector3.UP, PI * 0.5)
		f.mover = Transform3D(giro, Basis(Vector3.UP, lado * 0.78) * Vector3(0, 0.064, 0.0700))
		f.macio([Vector3(-0.031, 0.0, 0.004), Vector3(-0.004, 0.056, 0.009), Vector3(0.004, 0.056, 0.009), Vector3(0.031, 0.0, 0.004)],
			0.0, 0.0085, 0.005, LOUCA, "", 1)
		f.macio([Vector3(-0.018, 0.010, 0.003), Vector3(-0.002, 0.041, 0.006), Vector3(0.002, 0.041, 0.006), Vector3(0.018, 0.010, 0.003)],
			0.0, 0.0100, 0.002, ROSA, "", 1)
	f.mover = Transform3D.IDENTITY
	# o rabo é a asa: sai de baixo, dá a volta e enrola a ponta para fora
	f.cordao([Vector3(0.066, -0.040, 0), Vector3(0.098, -0.047, 0), Vector3(0.124, -0.030, 0), Vector3(0.132, 0.000, 0),
		Vector3(0.122, 0.028, 0), Vector3(0.100, 0.040, 0), Vector3(0.074, 0.036, 0)], Vector3.BACK, 0.0125, LOUCA, 0.90)
	f.cordao([Vector3(0.118, 0.030, 0), Vector3(0.134, 0.050, 0), Vector3(0.130, 0.072, 0), Vector3(0.114, 0.076, 0)],
		Vector3.BACK, 0.0115, LOUCA, 0.75)
	f.bola(Vector3(0.112, 0.0755, 0), 0.0115, CALDA, 8, 5)
	if nobre:
		_cara_ligada(f)
	else:
		_cara_de_sono(f)
	return f.fechar()


## Café que transbordou e escorreu pela lateral, em pingos gordos.
func _calda(f: FormaArma) -> void:
	const PASSOS := 40
	# [ângulo a partir da frente, até onde desce, meia largura]
	var pingos := [[1.02, 0.000, 0.19], [1.62, -0.024, 0.20], [2.35, 0.014, 0.18], [3.05, -0.012, 0.22], [3.85, 0.018, 0.18],
		[4.55, -0.030, 0.20], [5.18, 0.010, 0.17]]
	var fim := func(ang: float) -> float:
		var y := 0.054 - 0.003 * sin(ang * 3.0)
		for p: Array in pingos:
			var d: float = absf(angle_difference(ang, p[0])) / float(p[2])
			if d < 1.0:
				y = minf(y, lerpf(0.054, p[1], sqrt(1.0 - d * d)))
		return y
	for i in PASSOS:
		var a := TAU * i / PASSOS
		var b := TAU * (i + 1) / PASSOS
		var na := Vector3(sin(a), 0, cos(a))
		var nb := Vector3(sin(b), 0, cos(b))
		# por cima do beiço
		f.quad([na * 0.0668 + Vector3.UP * 0.0762, nb * 0.0668 + Vector3.UP * 0.0762, nb * 0.0745 + Vector3.UP * 0.0770, na * 0.0745 + Vector3.UP * 0.0770],
			[Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], CALDA)
		var ya: float = fim.call(a)
		var yb: float = fim.call(b)
		for k in 3:
			var v: Array = []
			for q: Array in [[na, ya, k], [nb, yb, k], [nb, yb, k + 1], [na, ya, k + 1]]:
				var y := lerpf(0.0772, q[1], q[2] / 3.0)
				v.append((q[0] as Vector3) * (_raio(y) + (0.0014 if k + 1 == q[2] and k == 2 else 0.0026)) + Vector3.UP * y)
			f.quad(v, [na, nb, nb, na], CALDA)


func _cara_de_sono(f: FormaArma) -> void:
	for lado in [-1.0, 1.0]:
		# olho quase fechado: pálpebra pesada e uma frestinha
		_adesivo(f, _oval(Vector2(lado * 0.030, 0.012), 0.0165, 0.0135, PI, TAU), OLHO)
		_risco(f, [Vector2(lado * 0.030 - 0.020, 0.0135), Vector2(lado * 0.030 + 0.020, 0.0135)], 0.0045, OLHO, 0.0020)
		_adesivo(f, _oval(Vector2(lado * 0.030 - 0.005, 0.0065), 0.0040, 0.0030, 0.0, TAU, 8), LOUCA, 0.0026)
		# olheira e bochecha
		_risco(f, [Vector2(lado * 0.030 - 0.011, -0.0075), Vector2(lado * 0.030, -0.0100), Vector2(lado * 0.030 + 0.011, -0.0075)], 0.0024, ROSA)
		_adesivo(f, _oval(Vector2(lado * 0.047, -0.017), 0.0095, 0.0058, 0.0, TAU, 10), ROSA)
		for k in 2:  # bigodes
			_risco(f, [Vector2(lado * 0.060, -0.010 - k * 0.009), Vector2(lado * 0.080, -0.006 - k * 0.013)], 0.0026, OLHO)
	_adesivo(f, [Vector2(-0.0060, -0.0060), Vector2(0.0, -0.0125), Vector2(0.0060, -0.0060)], ROSA, 0.0020)
	# bocejo
	_adesivo(f, _oval(Vector2(0, -0.0235), 0.0085, 0.0095, 0.0, TAU, 12), OLHO)
	_adesivo(f, _oval(Vector2(0, -0.0280), 0.0055, 0.0042, 0.0, TAU, 8), ROSA, 0.0022)


func _cara_ligada(f: FormaArma) -> void:
	for lado in [-1.0, 1.0]:
		var c := Vector2(lado * 0.031, 0.008)
		_adesivo(f, _oval(c, 0.0245, 0.0245, 0.0, TAU, 18), ACO)
		_adesivo(f, _oval(c, 0.0210, 0.0210, 0.0, TAU, 18), OLHO, 0.0022)
		_adesivo(f, _oval(c + Vector2(-lado * 0.004, 0.002), 0.0058, 0.0058, 0.0, TAU, 10), PRETO, 0.0032)
		_risco(f, [c + Vector2(-lado * 0.016, 0.022), c + Vector2(lado * 0.022, 0.030)], 0.0060, CALDA, 0.0034)
		for k in 3:
			_risco(f, [Vector2(lado * 0.062, -0.014 - k * 0.008), Vector2(lado * 0.086, -0.006 - k * 0.013)], 0.0028, ACO)
	_adesivo(f, [Vector2(-0.0062, -0.0100), Vector2(0.0, -0.0170), Vector2(0.0062, -0.0100)], ROSA, 0.0024)
	# sorriso cheio de dentes
	_adesivo(f, _oval(Vector2(0, -0.0205), 0.0300, 0.0200, PI, TAU, 14), OLHO, 0.0020)
	for i in 5:
		var x := -0.020 + i * 0.010
		var fundo := -0.0205 - 0.0200 * sqrt(maxf(1.0 - pow(x / 0.030, 2.0), 0.0))
		_risco(f, [Vector2(x, -0.0215), Vector2(x, fundo + 0.001)], 0.0018, PRETO, 0.0030)
	_risco(f, [Vector2(-0.031, -0.0200), Vector2(0.031, -0.0200)], 0.0030, PRETO, 0.0030)


## Tampo de café de raio 1: ModeloCafeteira muda o tamanho e a altura conforme enche.
static func _tampo() -> ArrayMesh:
	var f := FormaArma.new()
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		f.tri([Vector3.ZERO, Vector3(sin(a), 0, cos(a)), Vector3(sin(b), 0, cos(b))], [Vector3.UP, Vector3.UP, Vector3.UP], CAFE)
	return f.fechar()


# ------------------------------------------------------------------ moka
func _moka() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(EM_PE * Basis(Vector3.BACK, PI / 8.0), Vector3.ZERO)
	# caldeira de oito lados, larga embaixo
	f.prisma(0.0, [[-0.012, 0.0], [-0.012, 0.0590], [-0.022, 0.0640], [-0.090, 0.0830], [-0.104, 0.0840], [-0.114, 0.0780], [-0.114, 0.0]], ESMALTE, 8)
	f.prisma(0.0, [[-0.086, 0.0], [-0.086, 0.0860], [-0.100, 0.0885], [-0.100, 0.0]], ACO, 8)
	f.mover = Transform3D(EM_PE, Vector3.ZERO)
	# anel rosqueado da cintura
	f.torno(0.0, [[0.010, 0.0], [0.010, 0.0560], [0.006, 0.0640], [-0.006, 0.0640], [-0.014, 0.0600]], ACO, 16)
	f.mover = Transform3D(EM_PE * Basis(Vector3.BACK, PI / 8.0), Vector3.ZERO)
	if nobre:
		# base da jarra; em cima dela, a cúpula de vidro com o café e as colunas douradas
		f.prisma(0.0, [[0.034, 0.0], [0.034, 0.0640], [0.026, 0.0660], [0.008, 0.0560]], ESMALTE, 8)
		f.mover = Transform3D(EM_PE, Vector3.ZERO)
		f.torno(0.0, [[0.128, 0.0560], [0.118, 0.0665], [0.080, 0.0690], [0.034, 0.0610]], CAFE, 16)
		f.torno(0.0, [[0.140, 0.0], [0.140, 0.0600], [0.134, 0.0660], [0.126, 0.0640], [0.126, 0.0]], ACO, 16)
		f.mover = Transform3D.IDENTITY
		for i in 4:
			var n := Vector3.RIGHT.rotated(Vector3.UP, PI * 0.25 + PI * 0.5 * i)
			f.cordao([n * 0.0640 + Vector3.UP * 0.026, n * 0.0745 + Vector3.UP * 0.060, n * 0.0745 + Vector3.UP * 0.095, n * 0.0620 + Vector3.UP * 0.134],
				n.cross(Vector3.UP), 0.0052, ACO)
	else:
		f.prisma(0.0, [[0.124, 0.0], [0.124, 0.0740], [0.112, 0.0760], [0.024, 0.0600], [0.008, 0.0540]], ESMALTE, 8)
		f.prisma(0.0, [[0.132, 0.0], [0.132, 0.0740], [0.126, 0.0790], [0.119, 0.0780]], ACO, 8)
		# tampa em telhado e o puxador
		f.prisma(0.0, [[0.156, 0.0], [0.156, 0.0140], [0.132, 0.0700]], ESMALTE, 8)
		f.mover = Transform3D(EM_PE, Vector3.ZERO)
		f.torno(0.0, [[0.188, 0.0], [0.188, 0.0100], [0.181, 0.0165], [0.172, 0.0160], [0.163, 0.0090], [0.152, 0.0100]], PRETO, 10)
	f.mover = Transform3D.IDENTITY
	# bico
	var alto := 0.128 if not nobre else 0.118
	f.cordao([Vector3(0.050, alto - 0.062, 0), Vector3(0.078, alto - 0.038, 0), Vector3(0.100, alto - 0.014, 0), Vector3(0.122, alto, 0)],
		Vector3.BACK, 0.0225, ACO if nobre else ESMALTE, 0.58)
	f.bola(Vector3(0.121, alto - 0.001, 0), 0.0115, CAFE, 8, 4)
	# cabo preto: braço em cima e pega caída, onde vai a mão
	f.mover = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	f.macio([Vector3(-0.058, 0.116, 0.004), Vector3(-0.092, 0.128, 0.010), Vector3(-0.140, 0.122, 0.014), Vector3(-0.166, 0.090, 0.014),
		Vector3(-0.172, 0.020, 0.010), Vector3(-0.160, -0.032, 0.006), Vector3(-0.140, -0.030, 0.006), Vector3(-0.146, 0.020, 0.010),
		Vector3(-0.140, 0.074, 0.010), Vector3(-0.122, 0.092, 0.008), Vector3(-0.060, 0.088, 0.004)], 0.0, 0.0145, 0.006, PRETO, "", 1)
	f.mover = Transform3D.IDENTITY
	for y in [0.110, 0.095]:
		f.bola(Vector3(-0.076, y, 0.0135), 0.0050, ACO, 6, 4)
	# válvula de segurança, de lado, virada para quem joga
	f.mover = Transform3D(Basis(Vector3.UP, 0.55), Vector3.ZERO)
	f.torno(-0.062, [[0.092, 0.0], [0.092, 0.0070], [0.086, 0.0110], [0.078, 0.0110], [0.070, 0.0150], [0.064, 0.0150]], ACO, 8)
	if nobre:
		# relógio de pressão: moldura dourada, mostrador claro e a faixa vermelha
		f.mover = Transform3D(Basis(Vector3.UP, 0.38), Vector3(0, -0.044, 0))
		f.torno(0.0, [[0.0920, 0.0300], [0.0980, 0.0320], [0.0980, 0.0370], [0.0930, 0.0400], [0.0700, 0.0400]], ACO, 18)
		f.torno(0.0, [[0.0930, 0.0], [0.0930, 0.0325]], OLHO, 18)
		for i in 7:
			var a := lerpf(PI * 1.18, -PI * 0.18, i / 6.0)
			var n := Vector3(cos(a), sin(a), 0)
			var l := Vector3(-n.y, n.x, 0) * 0.0018
			f.face([n * 0.0215 - l + Vector3.BACK * 0.0936, n * 0.0290 - l + Vector3.BACK * 0.0936,
				n * 0.0290 + l + Vector3.BACK * 0.0936, n * 0.0215 + l + Vector3.BACK * 0.0936] as Array[Vector3], Vector3.BACK, ROSA if i > 4 else PRETO)
		f.mover = Transform3D.IDENTITY
		# dois canos de cobre da caldeira até a cúpula
		for lado in [-1.0, 1.0]:
			var x: float = 0.045 * lado
			f.cordao([Vector3(x, -0.050, -0.060), Vector3(x * 1.5, -0.034, -0.092), Vector3(x * 1.5, 0.050, -0.096), Vector3(x, 0.082, -0.060)],
				Vector3.RIGHT, 0.0088, ESMALTE)
	else:
		# grão de café gravado na frente
		f.mover = Transform3D(Basis(Vector3.UP, 0.40) * Basis(Vector3.RIGHT, 0.17), Vector3.ZERO)
		for q: Array in [[0.0195, 0.0245, 0.0735, LOUCA], [0.0145, 0.0195, 0.0742, CALDA]]:
			var pts: Array[Vector3] = []
			for i in 14:
				var a := TAU * i / 14.0
				pts.append(Vector3(cos(a) * float(q[0]), 0.066 + sin(a) * float(q[1]), float(q[2])))
			f.face(pts, Vector3.BACK, q[3])
		f.face([Vector3(-0.0022, 0.082, 0.0748), Vector3(0.0045, 0.068, 0.0748), Vector3(-0.0045, 0.062, 0.0748), Vector3(0.0022, 0.048, 0.0748),
			Vector3(-0.0010, 0.048, 0.0748), Vector3(-0.0078, 0.063, 0.0748), Vector3(0.0012, 0.069, 0.0748), Vector3(-0.0055, 0.082, 0.0748)] as Array[Vector3], Vector3.BACK, LOUCA)
	f.mover = Transform3D.IDENTITY
	return f.fechar()


## Tampa solta da nobre, que pula com a pressão. Pé na origem.
static func _tampa() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(EM_PE, Vector3.ZERO)
	f.torno(0.0, [[0.026, 0.0], [0.026, 0.0180], [0.018, 0.0420], [0.0, 0.0580]], ESMALTE, 14)
	f.mover = Transform3D.IDENTITY
	# coroa
	for i in 5:
		var n := Vector3.BACK.rotated(Vector3.UP, TAU * i / 5.0)
		var l := Vector3.UP.cross(n) * 0.011
		var pe := n * 0.0175 + Vector3.UP * 0.022
		var ponta := n * 0.0240 + Vector3.UP * 0.054
		f.tri([pe - l, pe + l, ponta], [n, n, n], ACO)
		f.tri([pe - l, pe + l, ponta], [-n, -n, -n], ACO)
		f.bola(ponta, 0.0050, ROSA, 6, 4)
	return f.fechar()


## Ponteiro do relógio, para cima. Origem no eixo.
static func _ponteiro() -> ArrayMesh:
	var f := FormaArma.new()
	f.face([Vector3(-0.0030, -0.006, 0), Vector3(0.0030, -0.006, 0), Vector3(0.0008, 0.0255, 0), Vector3(-0.0008, 0.0255, 0)] as Array[Vector3], Vector3.BACK, ESMALTE)
	f.bola(Vector3.ZERO, 0.0050, ACO, 8, 4)
	return f.fechar()
