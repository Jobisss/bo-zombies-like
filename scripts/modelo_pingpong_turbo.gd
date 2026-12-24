class_name ModeloPingpongTurbo
extends ModeloTurbo
## Ping & Pong do 2º turbo: duas pistolas de raio. No lugar do cano há uma bobina de cobre em volta de
## um núcleo aceso, três garras douradas na boca com uma faísca presa entre elas e uma torrinha de
## Tesla atrás. A cada tiro o bloco de trás recua, os anéis da bobina se apertam e o núcleo descarrega;
## depois ele enche de novo. Na Partida Relâmpago (G) a bobina inteira acende em ondas.
## As duas são um modelo só: Ping (menta) e Pong (lilás). Muda só o material: medidor = carga do
## núcleo de 0 a 1, e mais 2 na Pong, que troca as cores.

const Y := 0.022  # altura do núcleo, da boca e do botão de trás
const BOCA := Vector3(0, Y, -0.335)
const TORRE := Vector3(0, 0.056, 0.036)
const RECUO := 0.020
const RECARGA := 3.4  # núcleos por segundo

enum { MENTA, LILAS, COBRE, GRAFITE, OURO, CREME, ENERGIA, ENERGIA_PONG }
const REGIOES := {
	"ping": [-0.072, 0.082, -0.016, 0.060, 0.0, 0.0, 508.0 / 1024.0, 250.0 / 512.0],
	"ping_d": [-0.072, 0.082, -0.016, 0.060, 516.0 / 1024.0, 0.0, 1.0, 250.0 / 512.0],
	"pong": [-0.072, 0.082, -0.016, 0.060, 0.0, 258.0 / 512.0, 508.0 / 1024.0, 508.0 / 512.0],
	"pong_d": [-0.072, 0.082, -0.016, 0.060, 516.0 / 1024.0, 258.0 / 512.0, 1.0, 508.0 / 512.0],
}

const TONS := """
	vec3(0.05, 0.27, 0.31), vec3(0.10, 0.47, 0.46), vec3(0.26, 0.76, 0.62), vec3(0.54, 0.94, 0.77), vec3(0.93, 1.0, 0.95),
	vec3(0.23, 0.13, 0.44), vec3(0.40, 0.26, 0.68), vec3(0.64, 0.46, 0.91), vec3(0.82, 0.69, 1.0), vec3(0.98, 0.94, 1.0),
	vec3(0.36, 0.15, 0.16), vec3(0.66, 0.33, 0.21), vec3(0.92, 0.57, 0.32), vec3(1.0, 0.78, 0.50), vec3(1.0, 0.94, 0.78),
	vec3(0.08, 0.07, 0.15), vec3(0.14, 0.13, 0.25), vec3(0.23, 0.21, 0.37), vec3(0.38, 0.35, 0.54), vec3(0.68, 0.66, 0.86),
	vec3(0.58, 0.30, 0.07), vec3(0.86, 0.53, 0.08), vec3(1.0, 0.78, 0.16), vec3(1.0, 0.92, 0.45), vec3(1.0, 1.0, 0.86),
	vec3(0.62, 0.50, 0.58), vec3(0.82, 0.72, 0.70), vec3(0.98, 0.92, 0.82), vec3(1.0, 0.97, 0.90), vec3(1.0, 1.0, 1.0),
	vec3(0.03, 0.20, 0.27), vec3(0.04, 0.56, 0.56), vec3(0.20, 0.93, 0.78), vec3(0.62, 1.0, 0.90), vec3(1.0, 1.0, 1.0),
	vec3(0.17, 0.07, 0.36), vec3(0.42, 0.18, 0.90), vec3(0.70, 0.42, 1.0), vec3(0.90, 0.76, 1.0), vec3(1.0, 1.0, 1.0)
"""
const PINTURA := """claridade = 0.80;
	bool pong = medidor > 1.5;
	int luz = pong ? 7 : 6;
	if (tipo == 0 && pong) cor = cor_de(1, t);
	if (tipo == 6) {
		// núcleo: enche de trás para a frente depois de cada tiro, com anéis de energia correndo
		float carga = medidor - (pong ? 2.0 : 0.0);
		float cheio = step(min((-0.060 - p.z) / 0.145, 1.0), carga);
		float onda = step(0.55, fract(p.z * 26.0 + p.y * 9.0 + TIME * 2.4));
		cor = cor_de(luz, mix(0.05, mix(0.5, 0.75, onda), cheio));
		claridade = mix(0.8, 1.12, cheio);
	}
	if (gravada > 0.5) {
		cor = mix(cor, rgb(0.09, 0.07, 0.18), g.b);
		cor = mix(cor, cor_de(4, max(t, 0.4)), g.g);
		cor = mix(cor, cor_de(5, max(t, 0.62)), g.r);
	}
	if (febre > 0.0) {
		// Partida Relâmpago: a carga corre pelos anéis de cobre, e o nome e o raio da lateral acendem
		float corre = tipo == 2 ? step(0.30, fract(p.z * 9.0 + TIME * 5.0)) : 0.0;
		cor = mix(cor, cor_de(luz, 0.75), corre * febre);
		cor = mix(cor, cor_de(luz, 0.95), max(g.r, g.g) * gravada * febre);
		acesa = max(corre, max(g.r, g.g) * gravada);
	}"""

var pistolas: Array[Node3D] = []
var _blocos: Array[Node3D] = []
var _aneis: Array[MeshInstance3D] = []
var _torres: Array[MeshInstance3D] = []
var _faiscas: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _coice: Array[float] = [0.0, 0.0]  # 1 no tiro, cai até 0
var _carga: Array[float] = [1.0, 1.0]
var _pula := 0.0  # quanto falta para a faísca das garras mudar de lugar
var _com_bala := true
var _da_vez := 0


func _init() -> void:
	_preparar("PingpongTurbo")
	_mats = [_mat, _mat.duplicate()]
	for i in 2:
		var nome := "Ping" if i == 0 else "Pong"
		var p := Node3D.new()
		p.name = nome
		add_child(p)
		pistolas.append(p)
		_parte("Corpo", "Corpo" + nome, p)
		_aneis.append(_parte("Aneis", "Aneis", p))
		_faiscas.append(_parte("Faisca", "Faisca", p))
		_faiscas[i].position = Vector3(0, Y, 0)
		var b := Node3D.new()
		b.name = "Bloco"
		p.add_child(b)
		_blocos.append(b)
		_parte("Bloco" + nome, "Lateral", b)
		_torres.append(_parte("Torre", "Torre", b))
		_torres[i].position = TORRE
		for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			m.material_override = _mats[i]
	pistolas[1].position = Vector3(-0.12, -0.02, 0.10)
	_mexer()


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 5, "fosco": ENERGIA, "pintura": PINTURA,
		"gravura": preload("res://dados/armas_tex/pingpong_turbo.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _corpo(), "BlocoPing": _bloco("ping"), "BlocoPong": _bloco("pong"), "Aneis": _bobina(),
		"Torre": _torre(), "Faisca": _faisca()}


func boca() -> Vector3:
	return BOCA


## Qual pistola atira agora: 0 = Ping, 1 = Pong.
func vez(qual: int) -> void:
	_da_vez = qual


func disparar() -> void:
	descarregar(_da_vez)


func descarregar(qual: int) -> void:
	_coice[qual] = 1.0
	_carga[qual] = 0.0


func estado(com_bala: bool, recarregando: bool) -> void:
	_com_bala = com_bala and not recarregando


func posar_tiro(ligada: bool) -> void:
	for i in 2:
		_coice[i] = 0.8 if ligada else 0.0
		_carga[i] = 0.4 if ligada else 1.0
	_mexer()


func acender(quanto: float) -> void:
	_febre_agora = quanto
	for m in _mats:
		m.set_shader_parameter("febre", quanto)


func _process(dt: float) -> void:
	super(dt)
	var cheia := 1.0 if _com_bala else 0.0
	var mexeu := false
	for i in 2:
		mexeu = mexeu or _coice[i] > 0.0 or _carga[i] != cheia
		_coice[i] = maxf(_coice[i] - dt * 6.0, 0.0)
		_carga[i] = move_toward(_carga[i], cheia, dt * RECARGA)
	if mexeu:
		_mexer()
	_pula -= dt
	if _pula <= 0.0:
		_pula = randf_range(0.05, 0.11)
		for f in _faiscas:
			f.basis = Basis(Vector3.BACK, TAU / 3.0 * (randi() % 3)) * Basis.from_scale(Vector3(1.0 if randf() < 0.5 else -1.0, 1, 1))


func _mexer() -> void:
	for i in 2:
		# recua num estalo e volta macio
		var k := _coice[i] * _coice[i] * (3.0 - 2.0 * _coice[i])
		_blocos[i].position.z = RECUO * k
		_torres[i].scale = Vector3(1.0 + 0.25 * k, 1.0 - 0.40 * k, 1.0 + 0.25 * k)
		# os anéis encostam no bloco da frente
		var aperta := 1.0 - 0.32 * k
		_aneis[i].scale = Vector3(1.0 + 0.08 * k, 1.0, aperta)
		_aneis[i].position.z = -0.205 * (1.0 - aperta)
		_faiscas[i].visible = _carga[i] > 0.55
		_mats[i].set_shader_parameter("medidor", _carga[i] + 2.0 * i)


# ------------------------------------------------------------------ malhas
## O que não mexe: chassi, cabo, trilho de cima, bloco da frente com as garras e o núcleo.
static func _corpo() -> ArrayMesh:
	var f := FormaArma.new()
	# chassi pesado, com o queixo cortado na frente
	f.macio([
		Vector3(-0.246, -0.012, 0.004), Vector3(-0.232, -0.050, 0.008), Vector3(-0.150, -0.056, 0.010), Vector3(0.060, -0.050, 0.010),
		Vector3(0.078, -0.028, 0.008), Vector3(0.078, -0.010, 0.004),
	], 0.0, 0.0255, 0.008, GRAFITE, "", 1)
	# bloco da frente e o trilho que passa por cima da bobina
	f.macio([
		Vector3(-0.256, -0.004, 0.008), Vector3(-0.256, 0.046, 0.008), Vector3(-0.236, 0.066, 0.008), Vector3(-0.206, 0.066, 0.006),
		Vector3(-0.194, 0.040, 0.008), Vector3(-0.204, -0.016, 0.006), Vector3(-0.246, -0.016, 0.006),
	], 0.0, 0.0320, 0.010, MENTA)
	f.macio([
		Vector3(-0.232, 0.056, 0.003), Vector3(-0.226, 0.071, 0.004), Vector3(-0.040, 0.071, 0.004), Vector3(-0.030, 0.056, 0.003),
	], 0.0, 0.0130, 0.004, MENTA, "", 1)
	for i in 3:  # respiros escuros no trilho
		var z := -0.176 + i * 0.040
		f.macio([
			Vector3(z, 0.066, 0.001), Vector3(z + 0.006, 0.0735, 0.001), Vector3(z + 0.024, 0.0735, 0.001), Vector3(z + 0.018, 0.066, 0.001),
		], 0.0, 0.0075, 0.0015, GRAFITE, "", 1)
	# faixa dourada inclinada em volta do bloco da frente, e a massa de mira
	f.macio([
		Vector3(-0.242, -0.0175, 0.001), Vector3(-0.232, 0.0670, 0.001), Vector3(-0.219, 0.0670, 0.001), Vector3(-0.229, -0.0175, 0.001),
	], 0.0, 0.0338, 0.002, OURO, "", 1)
	f.macio([
		Vector3(-0.226, 0.068, 0.001), Vector3(-0.217, 0.083, 0.002), Vector3(-0.208, 0.083, 0.002), Vector3(-0.204, 0.068, 0.001),
	], 0.0, 0.0040, 0.0015, OURO, "", 1)
	# núcleo aceso por dentro da bobina
	f.torno(Y, [[-0.050, 0.0165], [-0.210, 0.0165]], ENERGIA, 8)
	# tubos de energia por baixo, um de cada lado
	for lado in [-1.0, 1.0]:
		f.cordao([Vector3(lado * 0.0270, -0.006, -0.034), Vector3(lado * 0.0310, -0.020, -0.060), Vector3(lado * 0.0310, -0.024, -0.125),
			Vector3(lado * 0.0310, -0.020, -0.190), Vector3(lado * 0.0270, -0.006, -0.214)], Vector3.RIGHT, 0.0046, ENERGIA)
		for z in [-0.092, -0.158]:
			f.mover = Transform3D(Basis.IDENTITY, Vector3(lado * 0.0310, 0, z))
			f.torno(-0.0238, [[0.0050, 0.0074], [-0.0050, 0.0074]], COBRE, 6)
		f.mover = Transform3D.IDENTITY
	# boca: copo de cobre e três garras douradas que quase se encontram
	f.torno(Y, [[-0.250, 0.0270], [-0.266, 0.0290], [-0.273, 0.0250], [-0.268, 0.0175], [-0.258, 0.0]], COBRE, 12)
	for i in 3:
		var fora := Vector3(cos(PI * 0.5 + TAU * i / 3.0), sin(PI * 0.5 + TAU * i / 3.0), 0)
		var pts: Array = []
		for q: Vector2 in [Vector2(0.024, -0.258), Vector2(0.040, -0.276), Vector2(0.042, -0.298), Vector2(0.032, -0.318), Vector2(0.0205, -0.327)]:
			pts.append(Vector3(0, Y, q.y) + fora * q.x)
		f.cordao(pts, Vector3.BACK.cross(fora), 0.0076, OURO, 0.55)
		f.bola(pts[-1], 0.0062, COBRE, 5, 3)
	# guarda-mato quadrado e gatilho
	f.tubo([Vector2(-0.082, -0.050), Vector2(-0.084, -0.082), Vector2(-0.072, -0.094), Vector2(-0.018, -0.094),
		Vector2(0.002, -0.080)], 0.0095, 0.0055, GRAFITE)
	f.tubo([Vector2(-0.032, -0.048), Vector2(-0.028, -0.061), Vector2(-0.032, -0.072), Vector2(-0.041, -0.079)], 0.0060, 0.0048, OURO)
	# cabo: grafite, com placa colorida, frisos e sapata dourada
	f.macio([
		Vector3(-0.006, -0.046, 0.006), Vector3(0.010, -0.095, 0.05), Vector3(0.024, -0.156, 0.008), Vector3(0.106, -0.156, 0.012),
		Vector3(0.082, -0.095, 0.05), Vector3(0.068, -0.046, 0.006),
	], 0.0, 0.0215, 0.010, GRAFITE, "", 1)
	f.macio([
		Vector3(0.012, -0.062, 0.006), Vector3(0.024, -0.096, 0.05), Vector3(0.036, -0.146, 0.006), Vector3(0.090, -0.146, 0.008),
		Vector3(0.072, -0.096, 0.05), Vector3(0.058, -0.062, 0.006),
	], 0.0, 0.0245, 0.005, MENTA, "", 1)
	for k in 3:
		var y := -0.084 - k * 0.020
		var z := 0.0215 + k * 0.0050
		f.macio([
			Vector3(z, y, 0.001), Vector3(z + 0.0015, y - 0.0065, 0.001), Vector3(z + 0.0475, y - 0.0065, 0.001), Vector3(z + 0.0460, y, 0.001),
		], 0.0, 0.0255, 0.0015, GRAFITE, "", 1)
	f.macio([
		Vector3(0.020, -0.150, 0.004), Vector3(0.021, -0.166, 0.005), Vector3(0.116, -0.166, 0.007), Vector3(0.110, -0.150, 0.004),
	], 0.0, 0.0265, 0.006, OURO, "", 1)
	return f.fechar()


## Bloco de trás, que recua no tiro: o nome na lateral e, virado para quem joga, o visor do núcleo.
static func _bloco(nome: String) -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	f.macio([
		Vector3(-0.054, -0.014, 0.006), Vector3(-0.071, 0.020, 0.010), Vector3(-0.050, 0.058, 0.010), Vector3(0.050, 0.060, 0.012),
		Vector3(0.080, 0.042, 0.010), Vector3(0.081, -0.004, 0.008), Vector3(0.070, -0.014, 0.006),
	], 0.0, 0.0350, 0.011, MENTA, nome)
	# colarinho de cobre onde a bobina entra
	f.torno(Y, [[-0.050, 0.0300], [-0.069, 0.0300], [-0.074, 0.0250], [-0.072, 0.0170]], COBRE, 12)
	# visor de trás: aro dourado e a bola de plasma
	f.torno(Y, [[0.0830, 0.0185], [0.0890, 0.0205], [0.0890, 0.0245], [0.0860, 0.0270], [0.0740, 0.0270]], OURO, 14)
	f.mover = Transform3D(Basis.from_scale(Vector3(1, 1, 0.45)), Vector3(0, Y, 0.082))
	f.bola(Vector3.ZERO, 0.0190, ENERGIA, 10, 5)
	f.mover = Transform3D.IDENTITY
	return f.fechar()


## Cinco anéis de cobre em volta do núcleo.
static func _bobina() -> ArrayMesh:
	var f := FormaArma.new()
	for i in 5:
		var z := -0.086 - i * 0.0255
		f.torno(Y, [[z + 0.0085, 0.0215], [z + 0.0050, 0.0310], [z - 0.0050, 0.0310], [z - 0.0085, 0.0215]], COBRE, 10)
	return f.fechar()


## Torrinha de Tesla: discos empilhados e uma bola de energia em cima. Pé na origem.
static func _torre() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	f.torno(0.0, [[0.036, 0.0055], [0.027, 0.0065], [0.026, 0.0125], [0.021, 0.0125], [0.019, 0.0085], [0.017, 0.0165], [0.011, 0.0165],
		[0.009, 0.0105], [0.007, 0.0210], [-0.002, 0.0210]], COBRE, 8)
	f.mover = Transform3D.IDENTITY
	f.bola(Vector3(0, 0.043, 0), 0.0125, ENERGIA, 8, 5)
	return f.fechar()


## Faísca entre as garras de cima e da direita de quem atira, em ziguezague passando pelo meio. Eixo do cano na origem.
static func _faisca() -> ArrayMesh:
	var f := FormaArma.new()
	f.bola(Vector3(0, 0, -0.322), 0.0095, ENERGIA, 6, 4)
	var pts: Array[Vector2] = [Vector2(0, 0.020), Vector2(0.007, 0.013), Vector2(-0.004, 0.007), Vector2(0.005, 0.001),
		Vector2(0.007, -0.006), Vector2(0.013, -0.003), Vector2(0.0175, -0.0100)]
	for i in pts.size() - 1:
		var lado := (pts[i + 1] - pts[i]).orthogonal().normalized() * 0.0022
		var v: Array = [pts[i] - lado, pts[i + 1] - lado, pts[i + 1] + lado, pts[i] + lado]
		for frente in [-1.0, 1.0]:
			var n := Vector3(0, 0, frente)
			f.quad(v.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, -0.328)), [n, n, n, n], ENERGIA)
	return f.fechar()
