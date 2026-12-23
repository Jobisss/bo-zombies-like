class_name ModeloEscoptaTurbo
extends ModeloTurbo
## EscoPTa do 2º turbo: a escopeta vira um megafone que cospe chumbo aos gritos.
## O tambor de 30 é uma estrela gorda de ouro com um cartucho em cada vão: gira um dente por tiro.
## A corneta da ponta estica e treme a cada grito, e o mostrador de trás mede o volume. No Tambor Sem
## Fim (G) a estrela dispara, a corneta pulsa sem parar e o letreiro acende.
## 4 malhas (corpo, tambor, corneta, estrela da boca), um material só.

const EIXO := 0.026  # altura do cano
const TAMBOR := Vector3(0, -0.090, -0.140)
const GARGANTA := Vector3(0, EIXO, -0.452)  # onde a corneta estica
const BOCA := Vector3(0, EIXO, -0.640)

enum { VERMELHO, OURO, GRAFITE, CREME, ESCURO, LUZ }
const REGIOES := {
	"lado": [-0.200, 0.066, -0.046, 0.076, 0.0, 0.0, 1.0, 470.0 / 1024.0],
	"lado_d": [-0.200, 0.066, -0.046, 0.076, 0.0, 480.0 / 1024.0, 1.0, 950.0 / 1024.0],
}
const TONS := """
	vec3(0.36, 0.05, 0.12), vec3(0.58, 0.09, 0.15), vec3(0.84, 0.18, 0.20), vec3(0.97, 0.37, 0.32), vec3(1.0, 0.80, 0.70),
	vec3(0.56, 0.27, 0.07), vec3(0.82, 0.47, 0.08), vec3(0.98, 0.72, 0.16), vec3(1.0, 0.87, 0.40), vec3(1.0, 0.98, 0.80),
	vec3(0.12, 0.11, 0.18), vec3(0.20, 0.18, 0.27), vec3(0.31, 0.29, 0.40), vec3(0.45, 0.43, 0.56), vec3(0.80, 0.80, 0.92),
	vec3(0.60, 0.46, 0.44), vec3(0.80, 0.68, 0.60), vec3(0.97, 0.90, 0.77), vec3(1.0, 0.96, 0.86), vec3(1.0, 1.0, 1.0),
	vec3(0.06, 0.04, 0.09), vec3(0.10, 0.08, 0.14), vec3(0.15, 0.13, 0.20), vec3(0.21, 0.19, 0.28), vec3(0.34, 0.32, 0.44),
	vec3(1.0, 0.36, 0.05), vec3(1.0, 0.50, 0.10), vec3(1.0, 0.68, 0.18), vec3(1.0, 0.85, 0.42), vec3(1.0, 0.98, 0.82)
"""
const PINTURA := """if (gravada > 0.5) {
		cor = mix(cor, cor_de(3, t), g.r * (1.0 - g.g));
		cor = mix(cor, cor_de(1, t), g.g * (1.0 - g.r));
		cor = mix(cor, rgb(0.24, 0.03, 0.09), g.b);
	}
	claridade = tipo == 5 ? 1.0 : 0.78;
	if (tipo == 5 && p.z > 0.0) {
		// medidor de volume, em barras: laranja embaixo, amarelo no meio, branco no estouro
		float alto = (p.x + 0.026) / 0.052;
		vec3 barra = mix(rgb(1.0, 0.36, 0.05), rgb(1.0, 0.80, 0.20), step(0.45, alto));
		barra = mix(barra, rgb(1.0, 0.99, 0.86), step(0.80, alto));
		cor = mix(rgb(0.30, 0.09, 0.08), barra, step(alto, medidor));
		cor = mix(rgb(0.10, 0.06, 0.11), cor, step(0.24, fract(alto * 5.0)));
	}
	if (febre > 0.0) {
		// no Tambor Sem Fim a luz corre da estrela para a corneta
		float corre = step(0.5, fract(p.z * 7.0 + TIME * 3.6));
		vec3 brasa = mix(rgb(1.0, 0.70, 0.12), rgb(1.0, 0.98, 0.74), corre);
		float letra = max(g.r, g.g) * gravada * (1.0 - g.b);
		cor = mix(cor, brasa, febre * letra);
		acesa = tipo == 5 ? 1.0 : max(letra, tipo == 1 ? 0.55 : 0.0);
	}"""

var _tambor: MeshInstance3D
var _corneta: MeshInstance3D
var _dente := 0.0  # para onde o tambor vai, em voltas
var _volta := 0.0
var _grito := 0.0  # 1 no tiro, cai até 0
var _volume := 0.0
var _recarrega := false
var _fora := 0.0  # tambor fora do lugar na recarga
var _t := 0.0


func _init() -> void:
	_preparar("EscoptaTurbo")
	_parte("Corpo")
	_tambor = _parte("Tambor")
	_corneta = _parte("Corneta")
	_mexer()


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 3, "fosco": ESCURO, "pintura": PINTURA,
		"gravura": preload("res://dados/armas_tex/escopta_turbo.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _corpo(), "Tambor": _fazer_tambor(), "Corneta": _fazer_corneta()}


func boca() -> Vector3:
	return BOCA


func desce_na_mira() -> float:
	return 0.074


func disparar() -> void:
	_grito = 1.0
	_volume = 1.0
	_dente += 0.2


func estado(_com_bala: bool, recarregando: bool) -> void:
	_recarrega = recarregando


func posar_tiro(ligada: bool) -> void:
	_grito = 0.92 if ligada else 0.0
	_volume = _grito
	_volta = 0.1 if ligada else 0.0
	_mexer()


func acender(quanto: float) -> void:
	super(quanto)
	_mexer()


func _process(dt: float) -> void:
	super(dt)
	_t += dt
	_grito = maxf(_grito - dt * 4.6, 0.0)
	_volume = move_toward(_volume, 0.0, dt * 2.4)
	_fora = move_toward(_fora, float(_recarrega), dt * 5.0)
	_dente += dt * (2.2 * _febre_agora + 1.3 * _fora)
	_volta = lerpf(_volta, _dente, 1.0 - exp(-dt * 20.0))
	if _volta > 50.0:
		_volta -= 50.0
		_dente -= 50.0
	_mexer()


func _mexer() -> void:
	# a estrela encaixa com um tranco e desce um pouco na recarga
	_tambor.transform = Transform3D(Basis(Vector3.BACK, TAU * _volta),
		TAMBOR + Vector3(0, -0.040, 0.0) * smoothstep(0.0, 1.0, _fora))
	# a corneta abre a boca no grito e volta balançando, como desenho animado
	var abre := _grito * _grito * cos((1.0 - _grito) * 11.0)
	var pulsa := _febre_agora * (0.045 + 0.055 * sin(_t * 34.0))
	var gordo := 1.0 + abre * 0.24 + pulsa
	var longo := 1.0 - abre * 0.20 + pulsa * 0.6
	_corneta.transform = Transform3D(Basis.from_scale(Vector3(gordo, gordo, longo)), GARGANTA)
	if _mat:
		_mat.set_shader_parameter("medidor", maxf(_volume, _febre_agora * (0.82 + 0.2 * sin(_t * 23.0))))


# ------------------------------------------------------------------ malhas
## Contorno de estrela gorda de cinco pontas (x, y, raio do canto).
static func _estrela(fora: float, dentro: float, canto: float, vao: float) -> Array:
	var c: Array = []
	for i in 10:
		var a := PI * 0.5 + PI * i / 5.0
		var r := fora if i % 2 == 0 else dentro
		c.append(Vector3(cos(a) * r, sin(a) * r, canto if i % 2 == 0 else vao))
	return c


static func _corpo() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	# caixa vermelha, gorda, com o nome gravado dos dois lados
	f.macio([
		Vector3(-0.196, -0.030, 0.012), Vector3(-0.196, 0.058, 0.016), Vector3(-0.150, 0.074, 0.02), Vector3(0.010, 0.074, 0.02),
		Vector3(0.062, 0.050, 0.03), Vector3(0.064, -0.020, 0.012), Vector3(0.040, -0.042, 0.012), Vector3(-0.180, -0.042, 0.010),
	], 0.0, 0.046, 0.016, VERMELHO, "lado")
	# coronha vermelha com faixa creme e soleira de borracha
	f.macio([
		Vector3(0.050, 0.040, 0.0), Vector3(0.105, 0.022, 0.04), Vector3(0.232, 0.018, 0.010), Vector3(0.236, -0.098, 0.012),
		Vector3(0.170, -0.090, 0.03), Vector3(0.110, -0.064, 0.03), Vector3(0.050, -0.030, 0.0),
	], 0.0, 0.031, 0.013, VERMELHO)
	f.macio([Vector3(0.176, 0.026, 0.004), Vector3(0.200, 0.026, 0.004), Vector3(0.202, -0.102, 0.004), Vector3(0.178, -0.099, 0.004)], 0.0, 0.0335, 0.012, CREME)
	f.macio([Vector3(0.226, 0.026, 0.008), Vector3(0.250, 0.024, 0.008), Vector3(0.254, -0.104, 0.010), Vector3(0.228, -0.106, 0.008)], 0.0, 0.0345, 0.010, ESCURO)
	# guarda-mato e gatilho
	f.tubo([Vector2(-0.044, -0.040), Vector2(-0.046, -0.072), Vector2(-0.018, -0.094), Vector2(0.026, -0.088), Vector2(0.050, -0.046)], 0.0090, 0.0050, GRAFITE)
	f.tubo([Vector2(-0.004, -0.040), Vector2(0.006, -0.058), Vector2(-0.002, -0.074)], 0.0060, 0.0048, OURO)
	# trilho do tambor: berço de grafite que abraça a estrela pela frente
	f.macio([Vector3(-0.216, -0.108, 0.010), Vector3(-0.220, -0.020, 0.004), Vector3(-0.198, -0.020, 0.004), Vector3(-0.200, -0.108, 0.010)], 0.0, 0.026, 0.006, GRAFITE)
	# janela de ejeção (lado direito)
	f.macio([Vector3(-0.140, 0.055, 0.004), Vector3(-0.140, 0.072, 0.004), Vector3(-0.078, 0.072, 0.004), Vector3(-0.078, 0.055, 0.004)], 0.026, 0.0190, 0.003, ESCURO, "", 1)
	# medidor de volume em cima, virado para quem atira
	f.macio([Vector3(-0.030, 0.066, 0.0), Vector3(-0.022, 0.094, 0.006), Vector3(0.002, 0.100, 0.006), Vector3(0.018, 0.066, 0.0)], 0.0, 0.034, 0.006, GRAFITE)
	f.quad([Vector3(-0.026, 0.0905, 0.0068), Vector3(0.026, 0.0905, 0.0068), Vector3(0.026, 0.0735, 0.0156), Vector3(-0.026, 0.0735, 0.0156)],
		[Vector3(0, 0.46, 0.89), Vector3(0, 0.46, 0.89), Vector3(0, 0.46, 0.89), Vector3(0, 0.46, 0.89)], LUZ)
	# cano grosso com anéis de ouro, tubo de baixo e abraçadeira
	f.torno(EIXO, [[-0.190, 0.026], [-0.440, 0.026]], GRAFITE, 12)
	for z: float in [-0.204, -0.268]:
		f.torno(EIXO, [[z + 0.012, 0.026], [z + 0.009, 0.032], [z - 0.009, 0.032], [z - 0.012, 0.026]], OURO, 12)
	f.torno(-0.030, [[-0.190, 0.017], [-0.446, 0.017], [-0.456, 0.010], [-0.456, 0.0]], GRAFITE, 10)
	f.macio([Vector3(-0.446, -0.050, 0.006), Vector3(-0.446, 0.052, 0.008), Vector3(-0.426, 0.052, 0.008), Vector3(-0.426, -0.050, 0.006)], 0.0, 0.031, 0.006, GRAFITE)
	# bomba creme com frisos
	var bomba: Array = [[-0.268, 0.0], [-0.268, 0.026], [-0.276, 0.034]]
	for k in 4:
		var z := -0.290 - k * 0.026
		bomba.append_array([[z, 0.035], [z - 0.005, 0.030], [z - 0.011, 0.030], [z - 0.016, 0.035]])
	bomba.append_array([[-0.398, 0.035], [-0.408, 0.028], [-0.410, 0.0]])
	f.torno(-0.030, bomba, CREME, 10)
	# fio enrolado do megafone, do medidor até a garganta
	var fio: Array = [Vector3(-0.026, 0.066, -0.110), Vector3(-0.034, 0.078, -0.150)]
	for i in 41:
		var a := TAU * i / 8.0
		fio.append(Vector3(-0.036 + 0.013 * cos(a), 0.062 + 0.013 * sin(a), lerpf(-0.196, -0.404, i / 40.0)))
	fio.append(Vector3(-0.020, 0.048, -0.432))
	f.cordao(fio, Vector3(0.13, 0.21, 0.97), 0.0044, CREME)
	# estrela de ouro na coronha
	for lado: float in [-1.0, 1.0]:
		f.mover = Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(lado * 0.030, -0.030, 0.138))
		f.macio(_estrela(0.031, 0.0145, 0.003, 0.0), 0.0, 0.0050, 0.003, OURO, "", 1)
	f.mover = Transform3D.IDENTITY
	return f.fechar()


## Estrela de ouro em pé, com um cartucho em cada vão. Eixo = Z, centro na origem.
static func _fazer_tambor() -> ArrayMesh:
	var f := FormaArma.new()
	# o contorno é desenhado de lado: vira de frente
	f.mover = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	f.macio(_estrela(0.092, 0.050, 0.013, 0.010), 0.0, 0.040, 0.012, OURO)
	# estrela menor em relevo nas duas faces, e o miolo
	f.macio(_estrela(0.056, 0.026, 0.004, 0.0), 0.0, 0.046, 0.005, VERMELHO, "", 1)
	f.mover = Transform3D.IDENTITY
	f.torno(0.0, [[0.053, 0.0], [0.053, 0.010], [0.046, 0.014]], CREME, 8)
	for k in 5:
		var a := PI * 0.5 + TAU * (k + 0.5) / 5.0
		f.mover = Transform3D(Basis.IDENTITY, Vector3(cos(a), sin(a), 0) * 0.064)
		f.torno(0.0, [[0.050, 0.0], [0.050, 0.0185], [0.044, 0.0195], [0.030, 0.0195]], CREME, 9)
		f.torno(0.0, [[0.030, 0.0180], [-0.046, 0.0180], [-0.050, 0.012], [-0.050, 0.0]], VERMELHO, 9)
	return f.fechar()


## Corneta: a garganta fica na origem e a boca vai para -Z.
static func _fazer_corneta() -> ArrayMesh:
	var f := FormaArma.new()
	const LADOS := 18
	f.torno(0.0, [[0.012, 0.030], [0.008, 0.040], [-0.012, 0.040], [-0.016, 0.034]], OURO, 12)
	f.torno(0.0, [[-0.012, 0.034], [-0.050, 0.038], [-0.086, 0.050], [-0.112, 0.066]], VERMELHO, LADOS)
	f.torno(0.0, [[-0.112, 0.066], [-0.134, 0.084]], CREME, LADOS)
	f.torno(0.0, [[-0.134, 0.084], [-0.152, 0.103]], VERMELHO, LADOS)
	f.torno(0.0, [[-0.150, 0.102], [-0.155, 0.113], [-0.164, 0.117], [-0.173, 0.113], [-0.174, 0.104]], OURO, LADOS)
	# por dentro: creme na beira e a garganta escura
	f.torno(0.0, [[-0.174, 0.104], [-0.148, 0.084], [-0.120, 0.062]], CREME, LADOS)
	f.torno(0.0, [[-0.120, 0.062], [-0.080, 0.040], [-0.050, 0.0]], ESCURO, LADOS)
	# estrela de ouro no fundo da corneta, e a estrelinha da mira na beira
	f.mover = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, -0.108))
	f.macio(_estrela(0.046, 0.021, 0.004, 0.0), 0.0, 0.012, 0.005, OURO, "", 1)
	f.mover = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0.128, -0.162))
	f.macio(_estrela(0.020, 0.0095, 0.0, 0.0), 0.0, 0.006, 0.002, OURO, "", 1)
	return f.fechar()
