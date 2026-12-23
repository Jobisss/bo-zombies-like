class_name ModeloPingpongTurbo
extends ModeloTurbo
## Ping & Pong do 2º turbo: as duas pistolas viram lançadoras de bolinha. Cada uma tem a sua raquete
## no lugar do cão, que dá uma raquetada a cada tiro, uma calha com as próximas bolas, a redinha como
## mira e uma bola esperando na boca. O placar na raquete conta quem ela já tirou de jogo: no 11 pisca
## e volta a zero. Na Partida Relâmpago (G) as raquetes acendem e contam as batidas da troca de bolas.
## As duas são um modelo só: Ping (menta) e Pong (lilás), 4 malhas cada, um material por pistola.

const BOCA := Vector3(0, 0.014, -0.330)
const PIVO := Vector3(0.0, 0.040, 0.058)  # onde a raquete prende
const BOLA := Vector3(0, 0.014, -0.292)
const PASSO_BOLA := 0.042  # distância entre as bolas da calha
const PARTIDA := 11
## Raquete na mão: aberta para fora e de frente para quem atira. De vitrine: em pé, de lado.
const ABRE := 0.62
const DESCANSO := 0.16

enum { MENTA, LILAS, CORAL, AZUL, CREME, MADEIRA, ESCURO, BOLINHA }
const REGIOES := {
	"ping": [-0.205, 0.075, -0.034, 0.051, 0.0, 0.0, 508.0 / 1024.0, 154.0 / 512.0],
	"ping_d": [-0.205, 0.075, -0.034, 0.051, 516.0 / 1024.0, 0.0, 1.0, 154.0 / 512.0],
	"pong": [-0.205, 0.075, -0.034, 0.051, 0.0, 162.0 / 512.0, 508.0 / 1024.0, 316.0 / 512.0],
	"pong_d": [-0.205, 0.075, -0.034, 0.051, 516.0 / 1024.0, 162.0 / 512.0, 1.0, 316.0 / 512.0],
}
## Tira dos números na textura: v de cima e de baixo; cada número ocupa um décimo da largura.
const NUM_V0 := 336.0 / 512.0
const NUM_V1 := 476.0 / 512.0

const TONS := """
	vec3(0.07, 0.30, 0.33), vec3(0.14, 0.52, 0.48), vec3(0.32, 0.80, 0.64), vec3(0.58, 0.95, 0.78), vec3(0.93, 1.0, 0.95),
	vec3(0.25, 0.15, 0.46), vec3(0.43, 0.29, 0.70), vec3(0.67, 0.50, 0.92), vec3(0.83, 0.71, 1.0), vec3(0.98, 0.94, 1.0),
	vec3(0.45, 0.07, 0.17), vec3(0.69, 0.13, 0.20), vec3(0.93, 0.27, 0.26), vec3(1.0, 0.45, 0.36), vec3(1.0, 0.78, 0.68),
	vec3(0.07, 0.12, 0.42), vec3(0.11, 0.22, 0.62), vec3(0.19, 0.38, 0.88), vec3(0.36, 0.58, 1.0), vec3(0.78, 0.90, 1.0),
	vec3(0.62, 0.50, 0.58), vec3(0.82, 0.72, 0.70), vec3(0.98, 0.92, 0.82), vec3(1.0, 0.97, 0.90), vec3(1.0, 1.0, 1.0),
	vec3(0.44, 0.24, 0.17), vec3(0.68, 0.41, 0.23), vec3(0.88, 0.62, 0.36), vec3(0.98, 0.78, 0.50), vec3(1.0, 0.92, 0.72),
	vec3(0.09, 0.07, 0.15), vec3(0.14, 0.12, 0.23), vec3(0.22, 0.19, 0.33), vec3(0.35, 0.31, 0.48), vec3(0.62, 0.58, 0.78),
	vec3(0.80, 0.34, 0.08), vec3(0.96, 0.50, 0.12), vec3(1.0, 0.68, 0.24), vec3(1.0, 0.84, 0.48), vec3(1.0, 0.98, 0.88)
"""
const PINTURA := """claridade = 0.78;
	bool borracha = tipo == 2 || tipo == 3;
	if (gravada > 0.5) {
		if (borracha && UV.y > 0.64) {
			// placar: duas casas lado a lado, ou uma só no meio
			float dois = step(10.0, medidor);
			float x = UV.x * 10.0 - 0.5 * (1.0 - dois);
			float n = mix(medidor, step(1.0, x) < 0.5 ? floor(medidor / 10.0) : mod(medidor, 10.0), dois);
			g = textureLod(gravura, vec2((fract(x) + n) * 0.1, UV.y), 1.0).rgb * step(0.0, x) * step(x, 1.0 + dois);
		}
		cor = mix(cor, rgb(0.10, 0.08, 0.20), g.b);
		cor = mix(cor, cor_de(7, max(t, 0.4)), g.g);
		cor = mix(cor, cor_de(4, max(t, 0.62)), g.r);
	}
	if (febre > 0.0) {
		// Partida Relâmpago: a borracha acende em anéis que correm e o letreiro pisca com a bola
		if (borracha) {
			float anel = step(0.5, fract(length(p.zy - vec2(0.0, 0.066)) * 34.0 - TIME * 3.2));
			vec3 quente = mix(cor, tipo == 2 ? rgb(1.0, 0.56, 0.20) : rgb(0.30, 0.86, 1.0), anel);
			cor = mix(cor, mix(quente, vec3(1.0), g.r * gravada), febre);
		}
		acesa = borracha || tipo == 7 ? 1.0 : max(g.r, g.g) * gravada;
	}"""

var pistolas: Array[Node3D] = []
var _raquetes: Array[Node3D] = []
var _calhas: Array[MeshInstance3D] = []
var _bolas: Array[MeshInstance3D] = []
var _mat_pong: ShaderMaterial
var _batida: Array[float] = [0.0, 0.0]  # 1 na raquetada, cai até 0
var _enche: Array[float] = [1.0, 1.0]  # a bola nova subindo até a boca
var _giro_bola: Array[float] = [0.0, 0.0]
var _placar: Array[int] = [0, 0]
var _pisca: Array[float] = [0.0, 0.0]
var _na_mao := false
var _com_bala := true
var _da_vez := 0


func _init() -> void:
	_preparar("PingpongTurbo")
	_mat_pong = _mat.duplicate()
	for i in 2:
		var nome := "Ping" if i == 0 else "Pong"
		var p := Node3D.new()
		p.name = nome
		add_child(p)
		pistolas.append(p)
		_parte("Corpo" + nome, "Corpo", p)
		var r := Node3D.new()
		r.name = "Raquete"
		r.position = PIVO
		p.add_child(r)
		_raquetes.append(r)
		_parte("Raquete" + nome, "Pa", r)
		_calhas.append(_parte("Fila", "Fila", p))
		_bolas.append(_parte("Bola", "Bola", p))
		if i == 1:
			for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
				m.material_override = _mat_pong
	pistolas[1].position = Vector3(-0.12, -0.02, 0.10)
	_mostrar_placar()
	_mexer()


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 2, "fosco": MADEIRA, "pintura": PINTURA,
		"gravura": preload("res://dados/armas_tex/pingpong_turbo.png")}


func _fazer_malhas() -> Dictionary:
	return {"CorpoPing": _corpo(0), "CorpoPong": _corpo(1), "RaquetePing": _raquete(0), "RaquetePong": _raquete(1),
		"Fila": _fila(), "Bola": _bola_da_boca()}


func boca() -> Vector3:
	return BOCA


## As duas nas mãos de quem joga: as raquetes viram para mostrar o placar.
func segurar() -> void:
	_na_mao = true
	_mexer()


## Qual pistola atira agora: 0 = Ping, 1 = Pong.
func vez(qual: int) -> void:
	_da_vez = qual


func disparar() -> void:
	raquetada(_da_vez)


func raquetada(qual: int) -> void:
	_batida[qual] = 1.0
	_enche[qual] = 0.0


## Ponto para a pistola da vez. No 11 ela ganha a partida e o placar recomeça.
func pontuar(quantos := 1) -> void:
	_placar[_da_vez] += quantos
	if _placar[_da_vez] >= PARTIDA:
		_pisca[_da_vez] = 1.0
		_placar[_da_vez] = 0
	_mostrar_placar()


## Durante a Partida Relâmpago as duas raquetes mostram a contagem da troca de bolas (0 = placar normal).
func contar(batidas: int) -> void:
	if batidas <= 0:
		_mostrar_placar()
		return
	for m in [_mat, _mat_pong]:
		m.set_shader_parameter("medidor", float(batidas))


func _mostrar_placar() -> void:
	_mat.set_shader_parameter("medidor", float(PARTIDA if _pisca[0] > 0.0 else _placar[0]))
	_mat_pong.set_shader_parameter("medidor", float(PARTIDA if _pisca[1] > 0.0 else _placar[1]))


func estado(com_bala: bool, recarregando: bool) -> void:
	_com_bala = com_bala and not recarregando


func posar_tiro(ligada: bool) -> void:
	for i in 2:
		_batida[i] = 0.55 if ligada else 0.0
		_enche[i] = 0.35 if ligada else 1.0
	_mexer()


func acender(quanto: float) -> void:
	super(quanto)
	_mat_pong.set_shader_parameter("febre", quanto)


func _process(dt: float) -> void:
	super(dt)
	var mexeu := false
	for i in 2:
		if _pisca[i] > 0.0:
			_pisca[i] = maxf(_pisca[i] - dt * 0.7, 0.0)
			var m: ShaderMaterial = _mat if i == 0 else _mat_pong
			m.set_shader_parameter("febre", maxf(_febre_agora, float(fmod(_pisca[i] * 6.0, 1.0) > 0.5)))
			if _pisca[i] == 0.0:
				_mostrar_placar()
		var cheia := 1.0 if _com_bala else 0.0
		if _batida[i] > 0.0 or _enche[i] != cheia:
			mexeu = true
		_batida[i] = maxf(_batida[i] - dt * 5.0, 0.0)
		_enche[i] = move_toward(_enche[i], cheia, dt * (7.0 if cheia > 0.0 else 12.0))
	if mexeu or _febre_agora > 0.0:
		_mexer()


func _mexer() -> void:
	for i in 2:
		var fora := 1.0 if i == 0 else -1.0
		# raquetada: arma para trás num instante, passa por cima da pistola e volta macia
		var k := 1.0 - _batida[i]
		var golpe := 0.0
		if _batida[i] > 0.0:
			golpe = lerpf(-0.45, 1.0, smoothstep(0.0, 0.34, k)) if k < 0.34 else 1.0 - smoothstep(0.34, 1.0, k)
		if _na_mao:
			_raquetes[i].basis = Basis(Vector3.FORWARD, fora * (ABRE - golpe * 1.05)) \
				* Basis(Vector3.RIGHT, -DESCANSO - golpe * 0.75) * Basis(Vector3.UP, -PI * 0.5)
		else:
			_raquetes[i].basis = Basis(Vector3.RIGHT, 0.55 - golpe * 0.95)
		# a fila anda uma casa e a bola nova aparece na boca
		var anda := 1.0 - _enche[i]
		_calhas[i].position.z = PASSO_BOLA * anda * 0.9
		_bolas[i].position = BOLA + Vector3(0, 0, 0.045 * anda)
		_bolas[i].scale = Vector3.ONE * (0.55 + 0.45 * _enche[i])


# ------------------------------------------------------------------ malhas
static func _corpo(qual: int) -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	var cor := MENTA if qual == 0 else LILAS
	var outra := CORAL if qual == 0 else AZUL
	# corpo gordo de cantos redondos, com a traseira subindo até o pé da raquete
	f.macio([
		Vector3(-0.205, -0.032, 0.012), Vector3(-0.196, 0.040, 0.020), Vector3(-0.020, 0.044, 0.02), Vector3(0.030, 0.051, 0.012),
		Vector3(0.074, 0.046, 0.016), Vector3(0.079, -0.010, 0.018), Vector3(0.066, -0.034, 0.012),
	], 0.0, 0.034, 0.013, cor, "ping" if qual == 0 else "pong", 3)
	# cano largo de lançar bola: garganta colorida, aro creme e boca escura
	f.torno(0.014, [[-0.190, 0.0300], [-0.236, 0.0300], [-0.243, 0.0325]], cor, 14)
	f.torno(0.014, [[-0.243, 0.0325], [-0.246, 0.0365], [-0.262, 0.0365], [-0.265, 0.0335]], outra, 14)
	f.torno(0.014, [[-0.265, 0.0335], [-0.290, 0.0345], [-0.299, 0.0415], [-0.309, 0.0405], [-0.312, 0.0350],
		[-0.305, 0.0310]], CREME, 16)
	f.torno(0.014, [[-0.305, 0.0310], [-0.262, 0.0285], [-0.262, 0.0]], ESCURO, 10)
	# quilha escura por baixo, com a linha creme da mesa correndo por toda a lateral
	f.macio([
		Vector3(-0.236, -0.026, 0.006), Vector3(-0.226, -0.052, 0.010), Vector3(0.050, -0.052, 0.008), Vector3(0.070, -0.026, 0.006),
	], 0.0, 0.0255, 0.009, ESCURO)
	f.macio([
		Vector3(-0.222, -0.0275, 0.002), Vector3(-0.219, -0.0345, 0.002), Vector3(0.068, -0.0345, 0.002), Vector3(0.071, -0.0275, 0.002),
	], 0.0, 0.0345, 0.003, CREME, "", 1)
	# calha das bolas: dois trilhos creme e o batente da frente
	for lado in [-1.0, 1.0]:
		f.cordao([Vector3(lado * 0.0195, 0.049, 0.034), Vector3(lado * 0.0205, 0.057, 0.016), Vector3(lado * 0.0205, 0.056, -0.090),
			Vector3(lado * 0.0195, 0.050, -0.112), Vector3(lado * 0.0165, 0.036, -0.122)], Vector3.RIGHT, 0.0042, CREME)
	f.macio([
		Vector3(0.026, 0.040, 0.0), Vector3(0.022, 0.0455, 0.003), Vector3(-0.108, 0.0455, 0.003), Vector3(-0.114, 0.036, 0.0),
	], 0.0, 0.0165, 0.002, ESCURO, "", 1)
	_rede(f, outra)
	# guarda-mato e gatilho
	f.tubo([Vector2(-0.070, -0.048), Vector2(-0.074, -0.072), Vector2(-0.060, -0.088), Vector2(-0.034, -0.092),
		Vector2(-0.010, -0.085), Vector2(0.004, -0.070)], 0.0095, 0.0055, cor)
	f.tubo([Vector2(-0.030, -0.046), Vector2(-0.026, -0.059), Vector2(-0.030, -0.070), Vector2(-0.039, -0.077)], 0.0060, 0.0048, outra)
	# cabo de raquete: madeira que abre embaixo, tira na cor da borracha no alto e sapata creme
	f.macio([
		Vector3(-0.006, -0.048, 0.006), Vector3(0.012, -0.095, 0.05), Vector3(0.024, -0.156, 0.008), Vector3(0.110, -0.156, 0.012),
		Vector3(0.082, -0.095, 0.05), Vector3(0.066, -0.048, 0.006),
	], 0.0, 0.0225, 0.011, MADEIRA)
	f.macio([
		Vector3(-0.0065, -0.056, 0.003), Vector3(-0.0005, -0.073, 0.003), Vector3(0.0755, -0.073, 0.003), Vector3(0.0700, -0.056, 0.003),
	], 0.0, 0.0240, 0.004, outra, "", 1)
	for k in 2:
		var y := -0.098 - k * 0.022
		var z := 0.0125 + k * 0.0045
		f.macio([
			Vector3(z, y, 0.001), Vector3(z + 0.0010, y - 0.0055, 0.001), Vector3(z + 0.0735 + k * 0.004, y - 0.0055, 0.001),
			Vector3(z + 0.0715 + k * 0.004, y, 0.001),
		], 0.0, 0.0232, 0.002, CREME, "", 1)
	f.macio([
		Vector3(0.021, -0.150, 0.004), Vector3(0.021, -0.166, 0.006), Vector3(0.117, -0.166, 0.008), Vector3(0.113, -0.150, 0.005),
	], 0.0, 0.0275, 0.007, CREME)
	# traseira, o lado que quem joga mais vê: botão da bola num aro creme e os dois frisos da mesa
	f.torno(0.006, [[0.0800, 0.0125], [0.0840, 0.0140], [0.0840, 0.0180], [0.0820, 0.0200], [0.0700, 0.0200]], CREME, 14)
	f.mover = Transform3D(Basis.from_scale(Vector3(1, 1, 0.55)), Vector3(0, 0.006, 0.080))
	f.bola(Vector3.ZERO, 0.0120, BOLINHA, 10, 5)
	f.mover = Transform3D.IDENTITY
	# dobradiça da raquete
	f.mover = Transform3D(Basis.IDENTITY, Vector3(0, PIVO.y + 0.004, PIVO.z))
	f.bola(Vector3.ZERO, 0.0145, outra)
	f.mover = Transform3D.IDENTITY
	return f.fechar()


## Mira da frente: a redinha da mesa, com postes, fita creme e a malha aberta.
static func _rede(f: FormaArma, poste: int) -> void:
	const Z := -0.160
	for lado in [-1.0, 1.0]:
		f.cordao([Vector3(lado * 0.030, 0.082, Z), Vector3(lado * 0.030, 0.034, Z)], Vector3.RIGHT, 0.0036, poste)
		f.bola(Vector3(lado * 0.030, 0.083, Z), 0.0052, poste, 6, 3)
	f.cordao([Vector3(-0.030, 0.076, Z), Vector3(0.030, 0.076, Z)], Vector3.UP, 0.0034, CREME)
	# fios chatos, que só se veem de frente e de trás
	var fio := func(a: Vector2, b: Vector2, meia: Vector2) -> void:
		for lado in [-1.0, 1.0]:
			var n := Vector3(0, 0, lado)
			f.quad([Vector3(a.x - meia.x, a.y - meia.y, Z), Vector3(b.x - meia.x, b.y + meia.y, Z), Vector3(b.x + meia.x, b.y + meia.y, Z),
				Vector3(a.x + meia.x, a.y - meia.y, Z)] if meia.x > 0.0 else [Vector3(a.x, a.y - meia.y, Z), Vector3(a.x, a.y + meia.y, Z),
				Vector3(b.x, b.y + meia.y, Z), Vector3(b.x, b.y - meia.y, Z)], [n, n, n, n], CREME)
	for i in 3:
		fio.call(Vector2(-0.029, 0.048 + i * 0.009), Vector2(0.029, 0.048 + i * 0.009), Vector2(0, 0.0013))
	for i in 5:
		fio.call(Vector2(-0.020 + i * 0.010, 0.044), Vector2(-0.020 + i * 0.010, 0.075), Vector2(0.0013, 0))


## Raquete com o pé na origem e a face virada para X (o placar) e -X.
static func _raquete(qual: int) -> ArrayMesh:
	var f := FormaArma.new()
	var borracha := CORAL if qual == 0 else AZUL
	const C := 0.066
	const R := 0.050
	# lâmina de madeira com o pescoço
	f.macio([
		Vector3(-0.011, -0.006, 0.004), Vector3(-0.013, 0.012, 0.02), Vector3(-R, C - R * 0.62, 0.036), Vector3(-R, C + R, R * 0.98),
		Vector3(R, C + R, R * 0.98), Vector3(R, C - R * 0.62, 0.036), Vector3(0.013, 0.012, 0.02), Vector3(0.011, -0.006, 0.004),
	], 0.0, 0.0050, 0.003, MADEIRA, "", 1)
	# borracha dos dois lados, um pouco menor: sobra a beirada de madeira
	var r := R - 0.0050
	f.macio([
		Vector3(-r, C - r * 0.70, r * 0.70), Vector3(-r, C + r, r * 0.98), Vector3(r, C + r, r * 0.98), Vector3(r, C - r * 0.70, r * 0.70),
	], 0.0, 0.0085, 0.003, borracha, "", 1)
	# fita creme no pescoço
	f.macio([
		Vector3(-0.0150, 0.006, 0.002), Vector3(-0.0170, 0.0125, 0.002), Vector3(0.0170, 0.0125, 0.002), Vector3(0.0150, 0.006, 0.002),
	], 0.0, 0.0065, 0.002, CREME, "", 1)
	# placar nas duas faces, em pé para quem segura a arma
	const L := 0.0290
	const A := 0.0410
	for lado in [-1.0, 1.0]:
		var tomba: float = (ABRE if qual == 0 else -ABRE) * lado
		var v: Array = []
		var u: Array = []
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			# da esquerda para a direita de quem olha a face
			var m := Vector2((q.x - 0.5) * L * 2.0, (q.y - 0.5) * A).rotated(tomba)
			v.append(Vector3(lado * 0.0091, C + 0.004 + m.y, -lado * m.x))
			u.append(Vector2(q.x * 0.2, lerpf(NUM_V1, NUM_V0, q.y)))
		var n := Vector3(lado, 0, 0)
		f.quad(v, [n, n, n, n], borracha, u)
	return f.fechar()


## As próximas bolas, na calha.
static func _fila() -> ArrayMesh:
	var f := FormaArma.new()
	for i in 3:
		f.bola(Vector3(0, 0.0635, -0.088 + i * PASSO_BOLA), 0.0178, BOLINHA, 10, 6, 4)
	return f.fechar()


static func _bola_da_boca() -> ArrayMesh:
	var f := FormaArma.new()
	f.bola(Vector3.ZERO, 0.0255, BOLINHA, 12, 6)
	return f.fechar()
