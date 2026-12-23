class_name ModeloMetralhapingTurbo
extends ModeloTurbo
## Metralhaping do 2º turbo: a arma vira o próprio Ping. Boné com aba, orelhas deitadas para trás que
## balançam no tiro e ficam em pé no Flood, olhos bravos na lateral, três canos que giram, tambor com
## o sinal do ping e um fio de luz por onde os pings correm até a boca.
## 4 malhas (corpo, canos, duas orelhas iguais), um material só.

const BOCA := Vector3(0, -0.004, -0.392)
const EIXO_CANOS := Vector3(0, -0.004, -0.316)
const EIXO_ORELHA := Vector3(0.024, 0.060, -0.066)
## Giro das orelhas (x levanta, y abre para o lado, z vira o lado de dentro): deitadas e em pé.
const ORELHA_DEITADA := Vector3(0.03, 0.24, 0.22)
const ORELHA_EM_PE := Vector3(-1.05, 0.42, 2.75)
const GIRO_MAX := 26.0

enum { LACA, MARINHO, CREME, CORAL, METAL, LUZ, PELO }
## Pedaços da textura: [z frente, z trás, y baixo, y cima, u0, v0, u1, v1]
## (iguais aos de ferramentas/gerar_textura_metralhaping_turbo.py).
const REGIOES := {
	"lado": [-0.275, 0.080, -0.042, 0.030, 0.0, 0.0, 1.0, 208.0 / 768.0],
	"lado_d": [-0.275, 0.080, -0.042, 0.030, 0.0, 214.0 / 768.0, 1.0, 422.0 / 768.0],
	"bico": [-0.330, -0.230, -0.042, 0.038, 0.0, 430.0 / 768.0, 400.0 / 1024.0, 750.0 / 768.0],
	"tambor": [-0.164, -0.064, -0.132, -0.032, 420.0 / 1024.0, 430.0 / 768.0, 740.0 / 1024.0, 750.0 / 768.0],
}

const TONS := """
	vec3(0.08, 0.13, 0.42), vec3(0.13, 0.26, 0.68), vec3(0.20, 0.42, 0.92), vec3(0.38, 0.66, 1.0), vec3(0.82, 0.95, 1.0),
	vec3(0.07, 0.06, 0.18), vec3(0.11, 0.11, 0.29), vec3(0.16, 0.17, 0.41), vec3(0.25, 0.29, 0.58), vec3(0.52, 0.62, 0.90),
	vec3(0.56, 0.50, 0.66), vec3(0.78, 0.73, 0.82), vec3(0.96, 0.92, 0.90), vec3(1.0, 0.98, 0.94), vec3(1.0, 1.0, 1.0),
	vec3(0.60, 0.15, 0.24), vec3(0.83, 0.27, 0.29), vec3(0.99, 0.44, 0.37), vec3(1.0, 0.61, 0.49), vec3(1.0, 0.86, 0.75),
	vec3(0.09, 0.08, 0.15), vec3(0.16, 0.15, 0.24), vec3(0.26, 0.26, 0.38), vec3(0.42, 0.44, 0.58), vec3(0.75, 0.80, 0.92),
	vec3(0.22, 0.72, 0.95), vec3(0.32, 0.84, 1.0), vec3(0.45, 0.93, 1.0), vec3(0.66, 0.98, 1.0), vec3(0.95, 1.0, 1.0),
	vec3(0.33, 0.32, 0.46), vec3(0.48, 0.48, 0.63), vec3(0.66, 0.67, 0.80), vec3(0.82, 0.84, 0.92), vec3(1.0, 1.0, 1.0)
"""
const PINTURA := """if (febre > 0.0 && tipo == 0) {
		// no Flood faixas claras correm pelo azul
		cor = mix(cor, cor_de(0, t + 0.30), febre * step(0.70, fract(p.z * 4.0 - p.y * 1.5 + TIME * 2.4)));
	}
	if (gravada > 0.5) {
		float luz = smoothstep(0.55, 0.85, min(g.r, g.g));
		cor = mix(cor, rgb(0.05, 0.05, 0.16), g.b);
		cor = mix(cor, cor_de(1, t * 0.9), g.r);
		cor = mix(cor, cor_de(2, max(t, 0.45)), g.g * (1.0 - g.r));
		vec3 acende = cor_de(5, max(t, 0.4));
		if (febre > 0.0) {
			// Flood de Ping: os pacotes correm pela luz até a boca, sem parar
			acende = mix(acende, mix(rgb(0.25, 0.85, 1.0), vec3(1.3), step(0.55, fract(p.z * 13.0 + TIME * 5.0))), febre);
		}
		cor = mix(cor, acende, luz);
		acesa = luz;
		claridade = mix(0.74, 0.86, luz);
	}"""

var _canos: MeshInstance3D
var _orelhas: Array[MeshInstance3D] = []
var _giro := 0.0
## Mola das orelhas: quanto passaram do lugar de descanso (rad) e a velocidade.
var _mola := 0.0
var _mola_vel := 0.0


func _init() -> void:
	_preparar("MetralhapingTurbo")
	_parte("Corpo")
	_canos = _parte("Canos")
	_canos.position = EIXO_CANOS
	for lado in [-1.0, 1.0]:
		var o := _parte("Orelha", "OrelhaEsquerda" if lado < 0.0 else "OrelhaDireita")
		o.position = Vector3(lado * EIXO_ORELHA.x, EIXO_ORELHA.y, EIXO_ORELHA.z)
		_orelhas.append(o)
	_por_orelhas()


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 3, "fosco": METAL, "pintura": PINTURA,
		"gravura": preload("res://dados/armas_tex/metralhaping_turbo.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _corpo(), "Canos": _fazer_canos(), "Orelha": _fazer_orelha()}


func boca() -> Vector3:
	return BOCA


## Tiro: os canos pegam giro e as orelhas levam um tranco para cima.
func disparar() -> void:
	_giro = GIRO_MAX
	_mola_vel = minf(_mola_vel + 7.0, 9.0)


func posar_tiro(ligada: bool) -> void:
	_mola = 0.35 if ligada else 0.0
	_canos.rotation.z = 0.5 if ligada else 0.0
	_por_orelhas()


func acender(quanto: float) -> void:
	super(quanto)
	_por_orelhas()


func _process(dt: float) -> void:
	super(dt)
	if febre > 0.0:
		_giro = maxf(_giro, GIRO_MAX * 0.7)
	if _giro > 0.0:
		_canos.rotate_z(_giro * dt)
		_giro = maxf(_giro - dt * 34.0, 0.0)
	if _mola != 0.0 or _mola_vel != 0.0:
		var passo := minf(dt, 0.03)
		_mola_vel += (-_mola * 260.0 - _mola_vel * 10.0) * passo
		_mola = clampf(_mola + _mola_vel * passo, -0.12, 0.60)
		if absf(_mola) < 0.002 and absf(_mola_vel) < 0.02:
			_mola = 0.0
			_mola_vel = 0.0
		_por_orelhas()


func _por_orelhas() -> void:
	var g := ORELHA_DEITADA.lerp(ORELHA_EM_PE, _febre_agora)
	for i in _orelhas.size():
		var lado := -1.0 if i == 0 else 1.0
		_orelhas[i].rotation = Vector3(g.x - _mola, lado * (g.y + _mola * 0.3), lado * g.z)


# ------------------------------------------------------------------ malhas
static func _corpo() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	# caixa azul, frente e trás inclinadas como as letras
	f.macio([
		Vector3(-0.272, -0.034, 0.008), Vector3(-0.249, 0.028, 0.012), Vector3(0.070, 0.028, 0.014), Vector3(0.079, 0.004, 0.014),
		Vector3(0.062, -0.039, 0.010), Vector3(-0.060, -0.039, 0.010), Vector3(-0.072, -0.034, 0.010),
	], 0.0, 0.037, 0.012, LACA, "lado", 5)
	# bico creme, mais gordo que a caixa, e o anel onde os canos entram
	f.macio([
		Vector3(-0.324, -0.037, 0.012), Vector3(-0.300, 0.031, 0.014), Vector3(-0.244, 0.031, 0.010), Vector3(-0.268, -0.037, 0.010),
	], 0.0, 0.040, 0.013, CREME, "bico")
	f.torno(-0.004, [[-0.300, 0.0305], [-0.327, 0.0305], [-0.331, 0.0275], [-0.331, 0.0]], MARINHO, 16)
	_bone(f)
	# telha: marinho com faixa azul, onde a mão esquerda segura
	f.macio([
		Vector3(-0.268, -0.030, 0.0), Vector3(-0.252, -0.063, 0.012), Vector3(-0.182, -0.063, 0.012), Vector3(-0.168, -0.030, 0.0),
	], 0.0, 0.030, 0.010, MARINHO)
	f.macio([
		Vector3(-0.264, -0.040, 0.004), Vector3(-0.259, -0.050, 0.004), Vector3(-0.177, -0.050, 0.004), Vector3(-0.172, -0.040, 0.004),
	], 0.0, 0.0325, 0.004, LACA)
	# tambor com o sinal do ping dos dois lados
	const R := 0.0455
	f.macio([
		Vector3(-0.114 - R, -0.082 - R, R * 0.999), Vector3(-0.114 - R, -0.082 + R, R * 0.999),
		Vector3(-0.114 + R, -0.082 + R, R * 0.999), Vector3(-0.114 + R, -0.082 - R, R * 0.999),
	], 0.0, 0.029, 0.008, CREME, "tambor")
	# guarda-mato e gatilho
	f.tubo([Vector2(-0.056, -0.036), Vector2(-0.058, -0.062), Vector2(-0.046, -0.078), Vector2(-0.022, -0.082),
		Vector2(0.004, -0.077), Vector2(0.020, -0.062)], 0.0100, 0.0060, CREME)
	f.tubo([Vector2(-0.018, -0.036), Vector2(-0.014, -0.050), Vector2(-0.017, -0.062), Vector2(-0.026, -0.070)], 0.0060, 0.0050, CORAL)
	# cabo marinho com tala azul e sapata creme
	f.macio([
		Vector3(0.008, -0.034, 0.004), Vector3(0.014, -0.070, 0.03), Vector3(0.030, -0.128, 0.006), Vector3(0.082, -0.128, 0.008),
		Vector3(0.066, -0.072, 0.04), Vector3(0.062, -0.034, 0.006),
	], 0.0, 0.0255, 0.010, MARINHO)
	for lado in [-1.0, 1.0]:
		f.macio([
			Vector3(0.020, -0.050, 0.007), Vector3(0.025, -0.072, 0.02), Vector3(0.040, -0.118, 0.006), Vector3(0.071, -0.118, 0.007),
			Vector3(0.057, -0.074, 0.03), Vector3(0.053, -0.050, 0.007),
		], lado * 0.0245, 0.0060, 0.005, LACA)
	f.macio([
		Vector3(0.024, -0.125, 0.004), Vector3(0.022, -0.140, 0.006), Vector3(0.090, -0.140, 0.007), Vector3(0.085, -0.125, 0.005),
	], 0.0, 0.031, 0.007, CREME)
	# coronha vazada: barra de cima, perna em diagonal e a soleira creme com borracha marinho
	f.macio([
		Vector3(0.064, 0.020, 0.004), Vector3(0.150, 0.016, 0.004), Vector3(0.150, -0.010, 0.004), Vector3(0.068, -0.016, 0.004),
	], 0.0, 0.0195, 0.007, MARINHO)
	f.macio([
		Vector3(0.056, -0.020, 0.004), Vector3(0.144, -0.056, 0.006), Vector3(0.144, -0.076, 0.006), Vector3(0.056, -0.038, 0.006),
	], 0.0, 0.0165, 0.006, MARINHO)
	f.macio([
		Vector3(0.138, 0.024, 0.008), Vector3(0.164, 0.024, 0.010), Vector3(0.152, -0.078, 0.010), Vector3(0.130, -0.074, 0.008),
	], 0.0, 0.0210, 0.009, CREME)
	f.macio([
		Vector3(0.158, 0.015, 0.005), Vector3(0.171, 0.014, 0.006), Vector3(0.161, -0.066, 0.006), Vector3(0.147, -0.067, 0.005),
	], 0.0, 0.0165, 0.006, MARINHO)
	# apoio do rosto
	f.macio([
		Vector3(0.050, 0.022, 0.0), Vector3(0.062, 0.036, 0.007), Vector3(0.112, 0.033, 0.007), Vector3(0.124, 0.012, 0.0),
	], 0.0, 0.0225, 0.007, CREME)
	return f.fechar()


## Boné do Ping: cúpula de seis gomos com costura, botão em cima e a aba curva para a frente.
static func _bone(f: FormaArma) -> void:
	const C := Vector3(0, 0.022, -0.108)
	const R := Vector3(0.0455, 0.056, 0.088)
	const ALTOS := 5
	const COSTURA := 0.045  # meia largura do fio (rad)
	# de gomo em gomo: fio claro estreito e o pano estufado entre os fios
	var colunas: Array = []  # [ângulo, estufado]
	for g in 6:
		var a := TAU * g / 6.0
		colunas.append([a - COSTURA, 0.0])
		colunas.append([a + COSTURA, 0.0])
		for k in range(1, 4):
			var u := k / 4.0
			colunas.append([a + COSTURA + (TAU / 6.0 - COSTURA * 2.0) * u, sin(PI * u)])
	var pt := func(c: Array, j: int) -> Vector3:
		var fi := PI * 0.5 * j / ALTOS
		var gordo: float = 1.0 + 0.035 * float(c[1]) * cos(fi)
		return C + Vector3(cos(c[0]) * cos(fi) * R.x, sin(fi) * R.y, sin(c[0]) * cos(fi) * R.z) * Vector3(gordo, 1, gordo)
	var nor := func(c: Array, j: int) -> Vector3:
		var fi := PI * 0.5 * j / ALTOS
		return Vector3(cos(c[0]) * cos(fi) / R.x, sin(fi) / R.y, sin(c[0]) * cos(fi) / R.z).normalized()
	for i in colunas.size():
		var a: Array = colunas[i]
		var b: Array = colunas[(i + 1) % colunas.size()]
		var fio := i % 5 == 0
		for j in ALTOS:
			f.quad([pt.call(a, j), pt.call(b, j), pt.call(b, j + 1), pt.call(a, j + 1)],
				[nor.call(a, j), nor.call(b, j), nor.call(b, j + 1), nor.call(a, j + 1)], LACA if fio else MARINHO)
	# fita da base
	var antes := {}
	for i in 25:
		var a := TAU * i / 24.0
		var agora := {}
		for k in 4:
			var e: Vector2 = [Vector2(1.00, 0.0135), Vector2(1.055, 0.0110), Vector2(1.055, -0.001), Vector2(0.98, -0.003)][k]
			agora[k] = C + Vector3(cos(a) * R.x * e.x, e.y, sin(a) * R.z * e.x)
		if i > 0:
			var a0 := TAU * (i - 1) / 24.0
			var n0 := Vector3(cos(a0) / R.x, 0, sin(a0) / R.z).normalized()
			var n1 := Vector3(cos(a) / R.x, 0, sin(a) / R.z).normalized()
			var alto := [Vector3.UP * 1.5, Vector3.ZERO, Vector3.DOWN]
			for k in 3:
				f.quad([antes[k], agora[k], agora[k + 1], antes[k + 1]],
					[(n0 + alto[k]).normalized(), (n1 + alto[k]).normalized(), (n1 + alto[k]).normalized(), (n0 + alto[k]).normalized()], LACA)
		antes = agora
	# botão
	f.mover = Transform3D(Basis.from_scale(Vector3(1, 0.62, 1)), C + Vector3(0, R.y, 0))
	f.bola(Vector3.ZERO, 0.0095, CORAL)
	f.mover = Transform3D.IDENTITY
	_aba(f, C, R)


## Aba: folha curva (as pontas caem para os lados), com espessura e fio claro na beirada.
static func _aba(f: FormaArma, c: Vector3, r: Vector3) -> void:
	const N := 10
	const M := 4
	const ESPESSURA := 0.0042
	const ABRE := 1.12
	var pt := func(i: int, j: int, lado: float) -> Vector3:
		var a := lerpf(-ABRE, ABRE, float(i) / N)  # 0 = frente
		var v := float(j) / M
		var x := sin(a) * lerpf(r.x * 0.97, 0.0520, sin(v * PI * 0.5))
		var z := c.z - cos(a) * r.z * 0.95 - v * 0.090 * pow(cos(a), 0.62)
		var y := c.y + 0.0150 - 0.0060 * pow(x / 0.052, 2.0) + 0.007 * sin(v * PI) - 0.003 * v * v
		return Vector3(x, y + lado * ESPESSURA * (1.0 - 0.45 * pow(v, 4.0)), z)
	for lado in [1.0, -1.0]:
		for i in N:
			for j in M:
				var cantos := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
				var v := cantos.map(func(q: Array) -> Vector3: return pt.call(q[0], q[1], lado))
				var n := cantos.map(func(q: Array) -> Vector3:
					var du: Vector3 = pt.call(mini(q[0] + 1, N), q[1], lado) - pt.call(maxi(q[0] - 1, 0), q[1], lado)
					var dv: Vector3 = pt.call(q[0], mini(q[1] + 1, M), lado) - pt.call(q[0], maxi(q[1] - 1, 0), lado)
					var nn := du.cross(dv).normalized()
					return nn * signf(nn.y) * lado if nn != Vector3.ZERO else Vector3.UP * lado)
				f.quad(v, n, LACA if lado > 0.0 else MARINHO)
	for i in N:  # beirada
		var v := [pt.call(i, M, 1.0), pt.call(i + 1, M, 1.0), pt.call(i + 1, M, -1.0), pt.call(i, M, -1.0)]
		var n: Array = []
		for q in [i, i + 1, i + 1, i]:
			var a := lerpf(-ABRE, ABRE, float(q) / N)
			n.append(Vector3(sin(a), 0.35, -cos(a)).normalized())
		f.quad(v, n, LACA, [FormaArma.VAZIO, FormaArma.VAZIO, FormaArma.VAZIO, FormaArma.VAZIO], [1.0, 1.0, 1.0, 1.0])


## Três canos num miolo só, com um anel na ponta. Origem no eixo, na boca do bico.
static func _fazer_canos() -> ArrayMesh:
	var f := FormaArma.new()
	for i in 3:
		var a := TAU * i / 3.0 + PI * 0.5
		f.mover = Transform3D(Basis.IDENTITY, Vector3(cos(a), sin(a), 0) * 0.0142)
		f.torno(0.0, [[0.0, 0.0115], [-0.0720, 0.0115], [-0.0760, 0.0098], [-0.0760, 0.0072]], METAL, 10)
		f.torno(0.0, [[-0.0760, 0.0072], [-0.0745, 0.0066], [-0.0745, 0.0]], MARINHO, 8)
	f.mover = Transform3D.IDENTITY
	f.torno(0.0, [[-0.0440, 0.0240], [-0.0445, 0.0285], [-0.0570, 0.0285], [-0.0595, 0.0265], [-0.0595, 0.0]], CORAL, 16)
	return f.fechar()


## Orelha deitada: comprida em +Z, com a parte de dentro (coral) virada para cima. Origem na base.
static func _fazer_orelha() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
	f.macio([
		Vector3(-0.012, -0.0090, 0.006), Vector3(0.030, -0.0225, 0.06), Vector3(0.082, -0.0255, 0.06), Vector3(0.128, -0.0145, 0.03),
		Vector3(0.148, 0.0, 0.009), Vector3(0.128, 0.0145, 0.03), Vector3(0.082, 0.0255, 0.06), Vector3(0.030, 0.0225, 0.06),
		Vector3(-0.012, 0.0090, 0.006),
	], 0.0, 0.0062, 0.0056, PELO)
	f.macio([
		Vector3(0.004, -0.0035, 0.003), Vector3(0.034, -0.0145, 0.05), Vector3(0.080, -0.0175, 0.05), Vector3(0.114, -0.0095, 0.02),
		Vector3(0.129, 0.0, 0.006), Vector3(0.114, 0.0095, 0.02), Vector3(0.080, 0.0175, 0.05), Vector3(0.034, 0.0145, 0.05),
		Vector3(0.004, 0.0035, 0.003),
	], 0.0055, 0.0026, 0.0020, CORAL, "", 2)
	return f.fechar()
