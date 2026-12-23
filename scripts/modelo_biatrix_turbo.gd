class_name ModeloBiatrixTurbo
extends ModeloTurbo
## BIATRIX do 2º turbo: uma planta carnívora no vaso. A cabeça é a boca do canhão: com tiro pronto ela
## fica entreaberta com a semente acesa dentro, cospe escancarando, fecha vazia e mastiga na recarga.
## No Buraco Verde (G) abre tudo, com um redemoinho de anéis sendo tragado pela garganta, e a flor
## desabrocha. O vaso com a plaquinha faz a culatra.
## 7 malhas (corpo, duas mandíbulas, folhas, flor, semente, redemoinho), um material só.

const BOCA := Vector3(0, 0.025, -0.478)
## Dobra das mandíbulas, na ponta do caule.
const DOBRA := Vector3(0, 0.025, -0.185)
const PESCOCO := Vector3(0, 0.025, -0.112)
const FLOR_LUGAR := Vector3(-0.062, 0.106, -0.128)
## Casca de cada mandíbula: comprimento, meia largura e altura (cima, baixo).
const COMPRIDA := 0.290
const LARGA := 0.122
const ALTA := 0.092
const BAIXA := 0.062
const DENTES := 8
const AFUNILA := 0.60  # quanto cada anel do redemoinho é menor que o de fora

enum { FOLHA, GOELA, BARRO, ESCURO, CAULE, OSSO, SEIVA, PETALA }
const REGIOES := {
	"placa": [-0.095, 0.095, -0.040, 0.040, 0.0, 530.0 / 1024.0, 0.5, 760.0 / 1024.0],
	"placa_d": [-0.095, 0.095, -0.040, 0.040, 0.0, 780.0 / 1024.0, 0.5, 1010.0 / 1024.0],
	"folha": [0.0, 0.17, -0.042, 0.042, 660.0 / 1024.0, 0.0, 1000.0 / 1024.0, 220.0 / 1024.0],
}
## Casca da cabeça na textura: canto e tamanho.
const UV_CABECA := Rect2(0.0, 0.0, 640.0 / 1024.0, 0.5)

const TONS := """
	vec3(0.08, 0.28, 0.13), vec3(0.14, 0.42, 0.17), vec3(0.26, 0.60, 0.22), vec3(0.45, 0.77, 0.30), vec3(0.82, 0.97, 0.62),
	vec3(0.45, 0.05, 0.27), vec3(0.65, 0.09, 0.38), vec3(0.88, 0.20, 0.52), vec3(0.99, 0.45, 0.67), vec3(1.0, 0.80, 0.88),
	vec3(0.40, 0.21, 0.19), vec3(0.54, 0.31, 0.25), vec3(0.69, 0.43, 0.34), vec3(0.80, 0.57, 0.46), vec3(0.95, 0.80, 0.68),
	vec3(0.20, 0.12, 0.15), vec3(0.30, 0.19, 0.20), vec3(0.42, 0.28, 0.26), vec3(0.48, 0.32, 0.29), vec3(0.70, 0.54, 0.46),
	vec3(0.05, 0.19, 0.13), vec3(0.08, 0.28, 0.16), vec3(0.14, 0.40, 0.20), vec3(0.24, 0.54, 0.26), vec3(0.52, 0.80, 0.42),
	vec3(0.60, 0.54, 0.44), vec3(0.80, 0.74, 0.60), vec3(0.97, 0.93, 0.79), vec3(1.0, 0.98, 0.90), vec3(1.0, 1.0, 1.0),
	vec3(0.40, 0.78, 0.08), vec3(0.55, 0.92, 0.16), vec3(0.70, 1.0, 0.28), vec3(0.85, 1.0, 0.50), vec3(0.98, 1.0, 0.85),
	vec3(0.72, 0.20, 0.50), vec3(0.90, 0.36, 0.64), vec3(1.0, 0.58, 0.78), vec3(1.0, 0.76, 0.87), vec3(1.0, 0.95, 0.97)
"""
const PINTURA := """if (gravada > 0.5) {
		cor = mix(cor, cor_de(4, t), g.r * (1.0 - g.g));
		cor = mix(cor, cor_de(6, max(t, 0.35)), g.g * (1.0 - g.r));
		cor = mix(cor, rgb(0.05, 0.14, 0.09), g.b);
	}
	if (tipo == 2) {
		// ziguezague pintado no lombo do vaso
		float zigue = abs(p.z - 0.066 - (abs(fract(p.x * 22.0) - 0.5) - 0.25) * 0.066);
		cor = mix(cor, cor_de(5, t), step(zigue, 0.0085) * step(0.045, p.y));
	}
	claridade = tipo == 6 ? 0.92 : 0.76;
	if (febre > 0.0) {
		// no Buraco Verde a luz corre do vaso para a boca pelas pintas e pelas nervuras
		float corre = step(0.5, fract(p.z * 6.0 + TIME * 3.0));
		vec3 brasa = mix(rgb(0.55, 1.0, 0.15), rgb(0.95, 1.0, 0.70), corre);
		cor = mix(cor, brasa, febre * g.g * gravada);
		acesa = tipo == 6 ? 1.0 : g.g * gravada;
		}"""

var _cima: MeshInstance3D
var _baixo: MeshInstance3D
var _folhas: MeshInstance3D
var _flor: MeshInstance3D
var _semente: MeshInstance3D
var _redemoinho: MeshInstance3D
var _carregada := true
var _mastiga := false
var _cuspe := 0.0
var _aberta := 0.35  # 0 = boca fechada, 1 = escancarada
var _cheia := 1.0  # tamanho da semente
var _t := 0.0


func _init() -> void:
	_preparar("BiatrixTurbo")
	_parte("Corpo")
	_baixo = _parte("MandibulaBaixo")
	_cima = _parte("MandibulaCima")
	_cima.position = DOBRA
	_baixo.position = DOBRA
	_folhas = _parte("Folhas")
	_folhas.position = PESCOCO
	_flor = _parte("Flor")
	_flor.position = FLOR_LUGAR
	_flor.rotation = Vector3(0.75, -0.55, 0.0)
	_semente = _parte("Semente")
	_semente.position = DOBRA + Vector3(0, 0.0, -0.150)
	_semente.scale = Vector3.ONE * 1.1
	_redemoinho = _parte("Redemoinho")
	_mexer()


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 2, "fosco": ESCURO, "pintura": PINTURA, "faces": "1.0",
		"gravura": preload("res://dados/armas_tex/biatrix_turbo.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _corpo(), "MandibulaCima": _mandibula(1.0), "MandibulaBaixo": _mandibula(-1.0), "Folhas": _fazer_folhas(),
		"Flor": _fazer_flor(), "Semente": _fazer_semente(), "Redemoinho": _fazer_redemoinho()}


func boca() -> Vector3:
	return BOCA


func desce_na_mira() -> float:
	return 0.015


func disparar() -> void:
	_cuspe = 1.0
	_cheia = 0.0


func estado(com_bala: bool, recarregando: bool) -> void:
	_carregada = com_bala
	_mastiga = recarregando


func posar_tiro(ligada: bool) -> void:
	_cuspe = 0.9 if ligada else 0.0
	_cheia = 0.0 if ligada else 1.0
	_mexer()


func acender(quanto: float) -> void:
	super(quanto)
	_mexer()


func _process(dt: float) -> void:
	super(dt)
	_t += dt
	_cuspe = maxf(_cuspe - dt * 3.2, 0.0)
	var alvo := 0.36 if _carregada else 0.0
	if _mastiga:
		alvo = 0.20 + 0.20 * sin(_t * 13.0)
	_aberta = move_toward(_aberta, alvo, dt * 5.0)
	_cheia = move_toward(_cheia, 1.0 if _carregada and _cuspe < 0.4 else 0.0, dt * 4.0)
	_mexer()


func _mexer() -> void:
	var engole := smoothstep(0.0, 1.0, _febre_agora)
	var cospe := sin(minf(_cuspe * 1.35, 1.0) * PI * 0.5)
	var respira := sin(_t * 2.2) * 0.03
	var abre := maxf(maxf(_aberta + respira * (1.0 - engole), cospe), engole * (0.94 + sin(_t * 21.0) * 0.05))
	_cima.rotation.x = 0.03 + abre * 0.62
	_baixo.rotation.x = -0.02 - abre * 0.36
	# estica para cuspir e engorda ao engolir
	var gorda := 1.0 + engole * 0.07 + (0.05 * sin(_t * 13.0) if _mastiga else 0.0)
	_cima.scale = Vector3(gorda, gorda, 1.0 + cospe * 0.10)
	_baixo.scale = _cima.scale
	_folhas.rotation = Vector3(0.0, 0.0, sin(_t * 1.6) * 0.03 + engole * sin(_t * 17.0) * 0.05)
	_folhas.scale = Vector3(1.0, 1.0, 1.0) * (1.0 + cospe * 0.13 + engole * 0.10)
	# botão quase fechado que desabrocha
	var flor := 0.62 + cospe * 0.16 + engole * 0.62
	_flor.scale = Vector3(flor, flor, 1.35 - engole * 0.35)
	_flor.rotation.z = sin(_t * 1.9) * 0.10 + engole * _t * 2.0
	var pulsa := 1.0 + sin(_t * 5.0) * 0.06
	_semente.scale = Vector3.ONE * maxf(_cheia * pulsa * (1.0 - engole), 0.001)
	_semente.visible = _cheia * (1.0 - engole) > 0.02
	_redemoinho.visible = engole > 0.02
	var suga := engole * lerpf(1.0, AFUNILA, fmod(_t * 3.0, 1.0))
	_redemoinho.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(suga, 0.001)), DOBRA + Vector3(0, 0.012, -0.085))

# ------------------------------------------------------------------ malhas
static func _corpo() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	# vaso de barro deitado: fundo para trás, boca com beirada grossa e a terra
	f.torno(0.025, [
		[0.165, 0.0], [0.165, 0.0460], [0.160, 0.0550], [0.148, 0.0600], [-0.024, 0.0770], [-0.024, 0.0870], [-0.031, 0.0930],
		[-0.066, 0.0955], [-0.075, 0.0915], [-0.075, 0.0820], [-0.062, 0.0800],
	], BARRO, 18)
	f.torno(0.025, [[-0.062, 0.0800], [-0.070, 0.0600], [-0.080, 0.0350]], ESCURO, 12)
	# furo do fundo, com a seiva brilhando dentro
	f.torno(0.025, [[0.1665, 0.0225], [0.1705, 0.0190], [0.1705, 0.0140], [0.1650, 0.0130]], ESCURO, 10)
	f.torno(0.025, [[0.1662, 0.0], [0.1660, 0.0140]], SEIVA, 10)
	# caule grosso com anéis, do vaso à dobra das mandíbulas
	f.torno(0.025, [[-0.060, 0.0540], [-0.082, 0.0420], [-0.115, 0.0380], [-0.150, 0.0420], [-0.178, 0.0570], [-0.197, 0.0640],
		[-0.214, 0.0560], [-0.220, 0.0]], CAULE, 14)
	for z: float in [-0.132, -0.152]:
		f.torno(0.025, [[z + 0.007, 0.0395], [z + 0.003, 0.0475], [z - 0.003, 0.0475], [z - 0.007, 0.0415]], FOLHA, 12)
	# plaquinha de jardim de cada lado do vaso, acompanhando a parede inclinada
	for lado: float in [-1.0, 1.0]:
		f.mover = Transform3D(Basis(Vector3.UP, lado * -0.098) * Basis.from_scale(Vector3(0.9, 0.86, 0.86)), Vector3(lado * 0.0715, 0.025, 0.066))
		f.macio([Vector3(-0.095, -0.036, 0.008), Vector3(-0.095, 0.036, 0.008), Vector3(0.095, 0.036, 0.008), Vector3(0.095, -0.036, 0.008)],
			0.0, 0.0100, 0.004, OSSO, "placa", 1)
	f.mover = Transform3D.IDENTITY
	# cipó que abraça o vaso e segura a plaquinha
	for z: float in [0.128, 0.004]:
		var r := lerpf(0.0600, 0.0770, inverse_lerp(0.148, -0.024, z))
		f.torno(0.025, [[z + 0.0070, r], [z + 0.0030, r + 0.0060], [z - 0.0030, r + 0.0060], [z - 0.0070, r + 0.001]], CAULE, 16)
	# cabo de pazinha de jardim, com o gatilho enrolado como gavinha
	f.macio([
		Vector3(-0.044, -0.040, 0.0), Vector3(-0.036, -0.100, 0.03), Vector3(-0.022, -0.182, 0.010), Vector3(0.030, -0.176, 0.012),
		Vector3(0.020, -0.100, 0.04), Vector3(0.034, -0.036, 0.0),
	], 0.0, 0.0225, 0.010, ESCURO)
	f.macio([Vector3(-0.026, -0.174, 0.004), Vector3(-0.024, -0.194, 0.008), Vector3(0.036, -0.188, 0.008), Vector3(0.034, -0.168, 0.004)],
		0.0, 0.0265, 0.007, BARRO, "", 1)
	f.tubo([Vector2(-0.030, -0.060), Vector2(-0.070, -0.078), Vector2(-0.082, -0.104), Vector2(-0.066, -0.122), Vector2(-0.034, -0.118)], 0.0072, 0.0052, CAULE)
	f.tubo([Vector2(-0.050, -0.070), Vector2(-0.058, -0.088), Vector2(-0.050, -0.102)], 0.0062, 0.0048, SEIVA)
	# raiz grossa onde a mão da frente segura
	f.tubo([Vector2(-0.120, 0.010), Vector2(-0.190, -0.048), Vector2(-0.250, -0.104), Vector2(-0.272, -0.160), Vector2(-0.262, -0.200)], 0.0215, 0.0205, CAULE)
	f.bola(Vector3(0, -0.200, -0.262), 0.0225, CAULE)
	# haste da flor
	f.mover = Transform3D(Basis(Vector3.BACK, 0.62), Vector3(-0.012, 0.050, 0.0))
	f.tubo([Vector2(-0.112, 0.0), Vector2(-0.120, 0.036), Vector2(-0.128, 0.068)], 0.0062, 0.0062, FOLHA)
	f.mover = Transform3D.IDENTITY
	return f.fechar()


## Contorno da mandíbula: u de 0 (dobra) a 1 (ponta). Devolve [meia largura, altura] de 0 a 1.
static func _perfil(u: float) -> float:
	return pow(maxf(sin(PI * lerpf(0.10, 0.985, pow(u, 0.86))), 0.0), 0.58)


## Mandíbula com a dobra na origem, a boca virada para o meio. lado = 1 em cima, -1 embaixo.
static func _mandibula(lado: float) -> ArrayMesh:
	const PASSOS := 10
	var f := FormaArma.new()
	f.mover = Transform3D(Basis.from_scale(Vector3(1, lado, 1)), Vector3.ZERO)
	var alto := ALTA if lado > 0.0 else BAIXA
	var fora := func(u: float, v: float) -> Vector3:
		var k := _perfil(u)
		var a := PI * v
		return Vector3(-cos(a) * LARGA * k, sin(a) * alto * k, -COMPRIDA * u)
	var dentro := func(u: float, v: float) -> Vector3:
		var p: Vector3 = fora.call(lerpf(0.03, 0.965, u), v)
		return Vector3(p.x * 0.90, p.y * 0.55, p.z)
	for casca: Array in [[fora, 1.0, FOLHA, 12], [dentro, -1.0, GOELA, 8]]:
		var lugar: Callable = casca[0]
		var gomos: int = casca[3]
		var normal := func(u: float, v: float) -> Vector3:
			var uu := clampf(u, 0.02, 0.98)
			var du: Vector3 = lugar.call(uu + 0.01, v) - lugar.call(uu - 0.01, v)
			var dv: Vector3 = lugar.call(uu, v + 0.01) - lugar.call(uu, v - 0.01)
			var n := du.cross(dv).normalized()
			# a casca olha para longe do meio; o céu da boca, para o meio
			var meio := Vector3(0, 0, -COMPRIDA * uu)
			return n * (signf(n.dot((lugar.call(uu, v) as Vector3) - meio)) * float(casca[1]))
		for i in PASSOS:
			for j in gomos:
				var v: Array = []
				var n: Array = []
				var uv: Array = []
				for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var a := float(q[0]) / PASSOS
					var b := float(q[1]) / gomos
					v.append(lugar.call(a, b))
					n.append(normal.call(a, b))
					uv.append(UV_CABECA.position + UV_CABECA.size * Vector2(a, b) if casca[2] == FOLHA else FormaArma.VAZIO)
				f.quad(v, n, casca[2], uv)
	# beiço gordo em volta da boca
	var beico: Array = []
	for i in 21:
		var s := i / 20.0
		var u := 1.0 - absf(s * 2.0 - 1.0)  # vai pelo lado esquerdo e volta pelo direito
		var p: Vector3 = fora.call(u, 0.0 if s < 0.5 else 1.0)
		beico.append(p)
	_cordao(f, beico, Vector3.UP, 0.0100, GOELA)
	# dentes em volta, os de baixo no vão dos de cima
	for k in DENTES:
		var s := (k + (0.5 if lado > 0.0 else 0.0) + 0.25) / (DENTES + 0.5) * 0.74 + 0.13
		var u := 1.0 - absf(s * 2.0 - 1.0)
		var p: Vector3 = fora.call(u, 0.0 if s < 0.5 else 1.0)
		var para_fora := Vector3(p.x / LARGA, 0, -0.35 - 0.65 * maxf(u - 0.5, 0.0) * 2.0).normalized()
		var rumo := (Vector3.DOWN + para_fora * 0.50).normalized()
		var longo := 0.046 + 0.014 * u
		f.mover = Transform3D(Basis.from_scale(Vector3(1, lado, 1)) * Basis.looking_at(-rumo, Vector3.FORWARD), Vector3(p.x, p.y * lado, p.z))
		f.torno(0.0, [[longo, 0.0], [longo * 0.55, 0.0072], [0.004, 0.0118], [-0.004, 0.0100]], OSSO, 6)
	return f.fechar()


## Tubo redondo por pontos soltos no espaço. cima = direção que nunca fica ao longo do caminho.
static func _cordao(f: FormaArma, pts: Array, cima: Vector3, raio: float, tipo: int, afina := 1.0) -> void:
	const LADOS := 5
	var aneis: Array = []
	for i in pts.size():
		var rumo: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var y := rumo.cross(cima).normalized()
		var x := y.cross(rumo)
		var r := raio * lerpf(1.0, afina, float(i) / (pts.size() - 1))
		var v: Array = []
		var n: Array = []
		for k in LADOS + 1:
			var a := TAU * k / LADOS
			var fora := x * cos(a) + y * sin(a)
			v.append((pts[i] as Vector3) + fora * r)
			n.append(fora)
		aneis.append([v, n])
	for i in pts.size() - 1:
		for k in LADOS:
			var a: Array = aneis[i]
			var b: Array = aneis[i + 1]
			f.quad([a[0][k], a[0][k + 1], b[0][k + 1], b[0][k]], [a[1][k], a[1][k + 1], b[1][k + 1], b[1][k]], tipo)


## Folhas em roda do pescoço, abertas em gola na frente do vaso. Origem no pescoço.
static func _fazer_folhas() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	for q: Array in [[0.62, 1.0], [2.52, 1.0], [-0.45, 0.86], [3.59, 0.86]]:
		# de pé no plano ZY: a face da folha (X) vira para fora do pescoço
		var gira := Basis(Vector3.BACK, float(q[0]))
		var tam: float = q[1]
		var arruma := gira * Basis(Vector3.UP, 1.02) * Basis.from_scale(Vector3.ONE * tam)
		f.mover = Transform3D(arruma, gira * Vector3(0.034, 0, 0))
		f.macio([
			Vector3(0.0, -0.006, 0.0), Vector3(0.0, 0.006, 0.0), Vector3(0.045, 0.036, 0.03), Vector3(0.100, 0.034, 0.05), Vector3(0.165, 0.0, 0.002),
			Vector3(0.100, -0.034, 0.05), Vector3(0.045, -0.036, 0.03),
		], 0.0, 0.0050, 0.003, FOLHA, "folha", 1)
	f.mover = Transform3D.IDENTITY
	return f.fechar()


## Flor de cinco pétalas virada para +Z, com o miolo de seiva.
static func _fazer_flor() -> ArrayMesh:
	var f := FormaArma.new()
	for k in 5:
		# pétala no plano ZY, deitada para a frente da flor e inclinada como taça
		f.mover = Transform3D(Basis(Vector3.BACK, TAU * k / 5.0) * Basis(Vector3.UP, -PI * 0.5 + 0.42), Vector3.ZERO)
		f.macio([
			Vector3(0.006, -0.005, 0.0), Vector3(0.006, 0.005, 0.0), Vector3(0.022, 0.0165, 0.012), Vector3(0.046, 0.0120, 0.008),
			Vector3(0.042, 0.0, 0.004), Vector3(0.046, -0.0120, 0.008), Vector3(0.022, -0.0165, 0.012),
		], 0.0, 0.0040, 0.003, PETALA, "", 1)
	f.mover = Transform3D.IDENTITY
	f.torno(0.0, [[0.018, 0.0], [0.016, 0.0070], [0.008, 0.0110], [-0.004, 0.0085], [-0.012, 0.0]], SEIVA, 8)
	return f.fechar()


## Semente que ela cospe: gorda, com bico na frente.
static func _fazer_semente() -> ArrayMesh:
	var f := FormaArma.new()
	f.torno(0.0, [[0.040, 0.0], [0.034, 0.0180], [0.018, 0.0330], [-0.004, 0.0390], [-0.024, 0.0310], [-0.040, 0.0150], [-0.052, 0.0]], SEIVA, 12)
	return f.fechar()


## Redemoinho: anéis em funil, cada um AFUNILA vezes o de fora. Encolher tudo de 1 até AFUNILA e recomeçar
## dá um funil sem fim entrando na garganta. Origem no fundo da garganta.
static func _fazer_redemoinho() -> ArrayMesh:
	var f := FormaArma.new()
	for k in 4:
		var e := pow(AFUNILA, k)
		f.torno(0.0, [[(-0.330 + 0.017) * e, 0.165 * e], [-0.330 * e, 0.188 * e], [(-0.330 - 0.017) * e, 0.165 * e], [(-0.330 + 0.017) * e, 0.165 * e]],
			SEIVA, 14)
	return f.fechar()
