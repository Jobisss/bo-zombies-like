class_name ModeloBiatrixTurbo
extends ModeloTurbo
## BIATRIX do 2º turbo: o mesmo canhão, agora com um buraco negro preso numa gaiola no meio do cano.
## Com tiro pronto a bola gira na câmara; no tiro ela sai, as quatro garras da boca saltam e a câmara
## fica vazia; na recarga a bola cresce de novo e o mostrador de trás enche. No Buraco Verde (G) a bola
## incha, os anéis disparam e as garras ficam escancaradas.
## 7 malhas (corpo, garra em 4 lugares, bola, anéis), um material só.

const BOCA := Vector3(0, 0.025, -0.478)
const MEIO := 0.025  # altura do eixo do cano
const NUCLEO := Vector3(0, MEIO, -0.146)
## Dobra das garras: distância do eixo e z.
const GARRA_RAIO := 0.106
const GARRA_Z := -0.392

enum { VERDE, ROXO, GRAFITE, ESCURO, LIMA, OSSO, BURACO }
const REGIOES := {
	"lado": [-0.050, 0.155, -0.060, 0.112, 0.0, 0.0, 1.0, 430.0 / 1024.0],
	"lado_d": [-0.050, 0.155, -0.060, 0.112, 0.0, 450.0 / 1024.0, 1.0, 880.0 / 1024.0],
	"garra": [-0.115, 0.012, -0.030, 0.030, 0.0, 900.0 / 1024.0, 260.0 / 1024.0, 1020.0 / 1024.0],
}
const TONS := """
	vec3(0.09, 0.20, 0.12), vec3(0.16, 0.33, 0.15), vec3(0.28, 0.49, 0.19), vec3(0.45, 0.67, 0.27), vec3(0.80, 0.94, 0.54),
	vec3(0.20, 0.09, 0.42), vec3(0.32, 0.16, 0.62), vec3(0.50, 0.29, 0.88), vec3(0.69, 0.50, 0.99), vec3(0.93, 0.85, 1.0),
	vec3(0.12, 0.11, 0.18), vec3(0.20, 0.19, 0.28), vec3(0.31, 0.30, 0.41), vec3(0.45, 0.45, 0.57), vec3(0.80, 0.82, 0.92),
	vec3(0.05, 0.05, 0.09), vec3(0.09, 0.09, 0.14), vec3(0.14, 0.14, 0.20), vec3(0.20, 0.20, 0.28), vec3(0.34, 0.34, 0.44),
	vec3(0.26, 0.78, 0.10), vec3(0.36, 0.95, 0.14), vec3(0.50, 1.0, 0.24), vec3(0.74, 1.0, 0.45), vec3(0.97, 1.0, 0.82),
	vec3(0.62, 0.59, 0.50), vec3(0.80, 0.77, 0.66), vec3(0.95, 0.92, 0.81), vec3(1.0, 0.98, 0.90), vec3(1.0, 1.0, 1.0),
	vec3(0.01, 0.0, 0.03), vec3(0.01, 0.0, 0.03), vec3(0.01, 0.0, 0.03), vec3(0.01, 0.0, 0.03), vec3(0.01, 0.0, 0.03),
	vec3(1.0, 1.0, 1.0), vec3(1.0, 1.0, 1.0), vec3(1.0, 1.0, 1.0), vec3(1.0, 1.0, 1.0), vec3(1.0, 1.0, 1.0)
"""
const PINTURA := """if (gravada > 0.5) {
		cor = mix(cor, cor_de(5, t), g.r * (1.0 - g.g));
		cor = mix(cor, cor_de(4, max(t, 0.35)), g.g * (1.0 - g.r));
		cor = mix(cor, rgb(0.06, 0.12, 0.10), g.b);
	}
	claridade = tipo == 4 ? 1.0 : 0.76;
	if (tipo == 4 && p.z > 0.17) {
		// mostrador de trás: enche na recarga
		cor = mix(rgb(0.07, 0.16, 0.10), cor, step(p.y, -0.024 + medidor * 0.10) * step(0.22, fract(p.y * 62.0)));
	}
	if (tipo == 6) {
		// bola preta com a luz dando a volta por trás
		float beira = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		beira += 0.06 * sin(atan(NORMAL.y, NORMAL.x) * 3.0 + TIME * 6.0);
		cor = mix(cor, rgb(0.24, 0.10, 0.52), step(0.42, beira));
		cor = mix(cor, rgb(0.55, 0.34, 0.98), step(0.60, beira));
		cor = mix(cor, rgb(0.55, 1.0, 0.25), step(0.76, beira));
		claridade = 1.1;
	}
	if (febre > 0.0) {
		// no Buraco Verde a luz corre da culatra para a boca pelas letras e pelos frisos
		float corre = step(0.5, fract(p.z * 7.0 + TIME * 3.2));
		vec3 brasa = mix(rgb(0.42, 1.0, 0.15), rgb(0.90, 1.0, 0.62), corre);
		float letra = max(g.r, g.g) * gravada * (1.0 - g.b);
		cor = mix(cor, brasa, febre * letra);
		acesa = tipo == 4 ? 1.0 : letra;
	}"""

var _nucleo: MeshInstance3D
var _aneis: Array[MeshInstance3D] = []
var _garras: Array[MeshInstance3D] = []
var _carregada := true
var _recarrega := false
var _coice := 0.0
var _cheia := 1.0  # tamanho da bola na câmara
var _nivel := 1.0  # mostrador de trás
var _giro := 0.0
var _t := 0.0


func _init() -> void:
	_preparar("BiatrixTurbo")
	_parte("Corpo")
	for k in 4:
		_garras.append(_parte("Garra"))
	_nucleo = _parte("Bola")
	_nucleo.position = NUCLEO
	_aneis = [_parte("Aneis")]
	_aneis[0].position = NUCLEO
	_mexer()


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 3, "fosco": ESCURO, "pintura": PINTURA,
		"gravura": preload("res://dados/armas_tex/biatrix_turbo.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _corpo(), "Garra": _garra(), "Bola": _bola(), "Aneis": _fazer_aneis()}


func boca() -> Vector3:
	return BOCA


func disparar() -> void:
	_coice = 1.0
	_cheia = 0.0
	_nivel = 0.0


func estado(com_bala: bool, recarregando: bool) -> void:
	_carregada = com_bala
	_recarrega = recarregando


func posar_tiro(ligada: bool) -> void:
	_coice = 0.85 if ligada else 0.0
	_cheia = 0.0 if ligada else 1.0
	_mexer()


func acender(quanto: float) -> void:
	super(quanto)
	_mexer()


func _process(dt: float) -> void:
	super(dt)
	_t += dt
	_coice = maxf(_coice - dt * 2.6, 0.0)
	# na recarga a bola vai se juntando; com bala no cano, enche de vez
	_cheia = move_toward(_cheia, 1.0 if _carregada and _coice < 0.5 else (0.55 if _recarrega else 0.0), dt * (5.0 if _carregada else 0.32))
	_nivel = move_toward(_nivel, 1.0 if _carregada and _coice < 0.5 else (0.85 if _recarrega else 0.0), dt * (4.0 if _carregada else 0.45))
	_giro += dt * lerpf(2.6, 15.0, maxf(_febre_agora, 0.35 * float(_recarrega)))
	_mexer()


func _mexer() -> void:
	var g := smoothstep(0.0, 1.0, _febre_agora)
	# as garras saltam no tiro e voltam com um tranco
	var salta := sin(minf(_coice * 1.6, 1.0) * PI * 0.5) + 0.12 * sin(_coice * 26.0) * _coice
	var abre := maxf(salta, g * (0.92 + 0.08 * sin(_t * 37.0)))
	for k in 4:
		var volta := Basis(Vector3.BACK, PI * 0.25 + PI * 0.5 * k)
		_garras[k].transform = Transform3D(volta * Basis(Vector3.BACK, -PI * 0.5) * Basis(Vector3.RIGHT, -0.10 + abre * 0.85),
			Vector3(0, MEIO, GARRA_Z) + volta * Vector3(GARRA_RAIO, 0, 0))
	var tam := maxf(_cheia * (1.0 + 0.04 * sin(_t * 4.0)) * (1.0 + g * (0.16 + 0.06 * sin(_t * 31.0))), g * 1.1)
	_nucleo.visible = tam > 0.02
	_nucleo.scale = Vector3.ONE * maxf(tam, 0.001)
	_aneis[0].visible = _nucleo.visible
	_aneis[0].basis = Basis(Vector3(0.30, 0.0, 1.0).normalized(), 0.42 + 0.10 * sin(_t * 1.7)) * Basis(Vector3.UP, _giro) * Basis.from_scale(Vector3.ONE * maxf(tam, 0.001))
	if _mat:
		_mat.set_shader_parameter("medidor", maxf(_nivel, g))


# ------------------------------------------------------------------ malhas
static func _corpo() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	# culatra: caixa verde de quina grossa com o nome gravado
	f.macio([
		Vector3(-0.048, -0.040, 0.004), Vector3(-0.048, 0.092, 0.004), Vector3(-0.026, 0.102, 0.006), Vector3(0.120, 0.102, 0.008),
		Vector3(0.152, 0.078, 0.006), Vector3(0.152, -0.030, 0.006), Vector3(0.124, -0.057, 0.008), Vector3(-0.026, -0.057, 0.006),
	], 0.0, 0.070, 0.018, VERDE, "lado")
	# ombreira de grafite, aro roxo e o mostrador que se vê na mira
	f.prisma(MEIO, [[0.186, 0.052], [0.186, 0.064], [0.178, 0.073], [0.158, 0.073], [0.146, 0.064]], GRAFITE, 8)
	f.torno(MEIO, [[0.180, 0.043], [0.190, 0.046], [0.190, 0.054], [0.182, 0.058]], ROXO, 14)
	f.torno(MEIO, [[0.1805, 0.0], [0.1805, 0.047]], LIMA, 14)
	f.macio([Vector3(0.180, -0.022, 0.0), Vector3(0.180, 0.072, 0.0), Vector3(0.186, 0.072, 0.0), Vector3(0.186, -0.022, 0.0)], 0.0, 0.0040, 0.002, GRAFITE, "", 1)
	# gaiola: duas tampas, quatro barras roxas e os bicos de luz que seguram a bola
	f.prisma(MEIO, [[-0.040, 0.062], [-0.042, 0.074], [-0.054, 0.074], [-0.060, 0.066], [-0.060, 0.0]], GRAFITE, 8)
	f.prisma(MEIO, [[-0.222, 0.0], [-0.222, 0.086], [-0.227, 0.094], [-0.240, 0.094], [-0.246, 0.082]], GRAFITE, 8)
	for k in 3:  # em cima (atrás da alça) e nos lados de baixo: a bola fica à vista de quem segura
		f.mover = Transform3D(Basis(Vector3.BACK, TAU * k / 3.0), Vector3(0, MEIO, 0))
		f.macio([
			Vector3(-0.232, 0.076, 0.0), Vector3(-0.232, 0.096, 0.003), Vector3(-0.204, 0.102, 0.004), Vector3(-0.080, 0.092, 0.004),
			Vector3(-0.048, 0.080, 0.003), Vector3(-0.048, 0.060, 0.0), Vector3(-0.082, 0.078, 0.0), Vector3(-0.202, 0.088, 0.0),
		], 0.0, 0.0140, 0.004, ROXO, "", 2)
	f.mover = Transform3D.IDENTITY
	f.torno(MEIO, [[-0.068, 0.0], [-0.068, 0.018], [-0.060, 0.034]], LIMA, 10)
	f.torno(MEIO, [[-0.222, 0.034], [-0.214, 0.018], [-0.214, 0.0]], LIMA, 10)
	# cano da frente, com aro roxo, e a boca larga de oito lados
	f.prisma(MEIO, [[-0.230, 0.078], [-0.330, 0.084], [-0.352, 0.104], [-0.372, 0.112], [-0.440, 0.114], [-0.456, 0.106], [-0.458, 0.090]], VERDE, 8)
	f.prisma(MEIO, [[-0.258, 0.080], [-0.262, 0.092], [-0.284, 0.093], [-0.288, 0.082]], ROXO, 8)
	f.prisma(MEIO, [[-0.300, 0.084], [-0.304, 0.092], [-0.318, 0.093], [-0.322, 0.086]], GRAFITE, 8)
	f.torno(MEIO, [[-0.458, 0.092], [-0.450, 0.080], [-0.440, 0.077]], LIMA, 16)
	f.torno(MEIO, [[-0.440, 0.077], [-0.350, 0.066], [-0.330, 0.0]], ESCURO, 12)
	# respiros nas faces dos lados da boca
	for k: int in [0, 4]:
		f.mover = Transform3D(Basis(Vector3.BACK, -PI * 0.5 + PI * 0.25 * k), Vector3(0, MEIO, 0))
		for z: float in [-0.424, -0.404, -0.384]:
			f.macio([Vector3(z - 0.008, 0.108, 0.0), Vector3(z - 0.008, 0.1155, 0.0), Vector3(z + 0.003, 0.1155, 0.0), Vector3(z + 0.003, 0.108, 0.0)],
				0.0, 0.021, 0.002, ESCURO, "", 1)
	f.mover = Transform3D.IDENTITY
	# alça de carregar, com a pegada de borracha
	f.macio([
		Vector3(-0.262, 0.098, 0.0), Vector3(-0.240, 0.152, 0.008), Vector3(-0.216, 0.168, 0.008), Vector3(-0.044, 0.168, 0.008), Vector3(-0.020, 0.152, 0.008),
		Vector3(0.004, 0.098, 0.0), Vector3(-0.026, 0.098, 0.0), Vector3(-0.042, 0.142, 0.006), Vector3(-0.216, 0.142, 0.006), Vector3(-0.234, 0.098, 0.0),
	], 0.0, 0.0155, 0.005, VERDE)
	f.macio([Vector3(-0.172, 0.138, 0.004), Vector3(-0.172, 0.173, 0.005), Vector3(-0.088, 0.173, 0.005), Vector3(-0.088, 0.138, 0.004)], 0.0, 0.0205, 0.005, GRAFITE, "", 1)
	for z: float in [-0.150, -0.130, -0.110]:
		f.macio([Vector3(z - 0.004, 0.140, 0.0), Vector3(z - 0.004, 0.176, 0.0), Vector3(z + 0.004, 0.176, 0.0), Vector3(z + 0.004, 0.140, 0.0)], 0.0, 0.0225, 0.002, ESCURO, "", 1)
	# quilha de baixo: liga tudo e leva as três luzes
	f.macio([Vector3(-0.296, -0.078, 0.004), Vector3(-0.300, -0.052, 0.0), Vector3(0.060, -0.050, 0.0), Vector3(0.046, -0.076, 0.006)], 0.0, 0.034, 0.007, GRAFITE)
	f.macio([Vector3(-0.206, -0.112, 0.006), Vector3(-0.220, -0.070, 0.004), Vector3(-0.082, -0.066, 0.004), Vector3(-0.100, -0.112, 0.006)], 0.0, 0.046, 0.008, VERDE)
	for z: float in [-0.182, -0.156, -0.130]:
		f.macio([Vector3(z - 0.009, -0.104, 0.0), Vector3(z - 0.001, -0.076, 0.0), Vector3(z + 0.009, -0.076, 0.0), Vector3(z + 0.001, -0.104, 0.0)], 0.0, 0.0495, 0.002, LIMA, "", 1)
	# mangueiras roxas da culatra ao cano
	for lado: float in [-1.0, 1.0]:
		f.mover = Transform3D(Basis.IDENTITY, Vector3(lado * 0.056, 0, 0))
		f.tubo([Vector2(0.030, -0.046), Vector2(-0.020, -0.078), Vector2(-0.075, -0.074), Vector2(-0.190, -0.058), Vector2(-0.236, -0.030)], 0.0095, 0.0095, ROXO)
	f.mover = Transform3D.IDENTITY
	# cabo, guarda e gatilho
	f.macio([
		Vector3(-0.046, -0.050, 0.0), Vector3(-0.038, -0.100, 0.02), Vector3(-0.026, -0.186, 0.008), Vector3(0.032, -0.180, 0.010),
		Vector3(0.022, -0.100, 0.03), Vector3(0.036, -0.050, 0.0),
	], 0.0, 0.0230, 0.009, ESCURO)
	for y: float in [-0.108, -0.130, -0.152]:
		var x := lerpf(-0.040, -0.030, inverse_lerp(-0.10, -0.18, y))
		f.macio([Vector3(x - 0.003, y - 0.006, 0.002), Vector3(x - 0.004, y + 0.006, 0.002), Vector3(x + 0.062, y + 0.008, 0.002), Vector3(x + 0.062, y - 0.004, 0.002)],
			0.0, 0.0255, 0.003, GRAFITE, "", 1)
	f.macio([Vector3(-0.031, -0.178, 0.003), Vector3(-0.029, -0.198, 0.006), Vector3(0.038, -0.192, 0.006), Vector3(0.037, -0.172, 0.003)], 0.0, 0.0265, 0.006, GRAFITE, "", 1)
	f.tubo([Vector2(-0.034, -0.066), Vector2(-0.080, -0.070), Vector2(-0.090, -0.098), Vector2(-0.078, -0.122), Vector2(-0.034, -0.120)], 0.0085, 0.0050, GRAFITE)
	f.tubo([Vector2(-0.054, -0.072), Vector2(-0.062, -0.090), Vector2(-0.054, -0.106)], 0.0060, 0.0050, ROXO)
	# punho da mão da frente
	f.macio([
		Vector3(-0.300, -0.070, 0.0), Vector3(-0.292, -0.120, 0.02), Vector3(-0.296, -0.192, 0.008), Vector3(-0.250, -0.194, 0.008),
		Vector3(-0.248, -0.120, 0.02), Vector3(-0.236, -0.070, 0.0),
	], 0.0, 0.0215, 0.009, ESCURO)
	f.macio([Vector3(-0.301, -0.186, 0.003), Vector3(-0.299, -0.204, 0.005), Vector3(-0.246, -0.206, 0.005), Vector3(-0.245, -0.188, 0.003)], 0.0, 0.0245, 0.005, GRAFITE, "", 1)
	return f.fechar()


## Garra da boca, com a dobra na origem: Y = para fora do cano, -Z = para a frente.
static func _garra() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	f.macio([
		Vector3(0.012, -0.012, 0.003), Vector3(0.010, 0.012, 0.005), Vector3(-0.012, 0.022, 0.005), Vector3(-0.062, 0.018, 0.010),
		Vector3(-0.096, -0.006, 0.003), Vector3(-0.092, -0.016, 0.003), Vector3(-0.060, 0.000, 0.008), Vector3(-0.016, 0.004, 0.0),
	], 0.0, 0.0240, 0.007, GRAFITE, "garra", 2)
	# unha roxa na ponta e friso aceso no lombo
	f.macio([Vector3(-0.072, 0.020, 0.004), Vector3(-0.110, -0.012, 0.0), Vector3(-0.100, -0.024, 0.002), Vector3(-0.066, 0.002, 0.0)], 0.0, 0.0175, 0.005, ROXO, "", 2)
	f.macio([Vector3(-0.052, 0.018, 0.0), Vector3(-0.052, 0.0245, 0.0), Vector3(-0.014, 0.0275, 0.0), Vector3(-0.014, 0.018, 0.0)], 0.0, 0.0060, 0.002, LIMA, "", 1)
	return f.fechar()


static func _bola() -> ArrayMesh:
	var f := FormaArma.new()
	var perfil: Array = []
	for i in 9:
		var a := PI * i / 8.0
		perfil.append([cos(a) * 0.056, sin(a) * 0.056])
	f.torno(0.0, perfil, BURACO, 14)
	return f.fechar()


## Três cometas de luz em volta da bola, deitados no plano XZ.
static func _fazer_aneis() -> ArrayMesh:
	var f := FormaArma.new()
	for q: Array in [[0.0, 0.070, 0.0090, LIMA, 0.70], [PI, 0.070, 0.0090, LIMA, 0.70], [1.2, 0.086, 0.0065, ROXO, 1.35]]:
		var pts: Array = []
		for i in 11:
			var a := float(q[0]) + PI * float(q[4]) * i / 10.0
			pts.append(Vector3(cos(a), 0, sin(a)) * float(q[1]))
		f.cordao(pts, Vector3.UP, float(q[2]), int(q[3]), 0.15)
	return f.fechar()
