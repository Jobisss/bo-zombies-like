class_name ModeloPistolaOuro
extends ModeloTurbo
## Pistola RD do 2º turbo: canhão de mão todo de ouro, com esmalte roxo, cabo de madrepérola e
## fibras gravadas que acendem na Febre do Ouro. Modelo próprio, não usa nada da pistola verde.
## Tudo que é risco (letras, ranhuras, respiros, frente do ferrolho) tem a mesma inclinação.
## 3 malhas (corpo, ferrolho que recua, cão que arma), um material só. Frente = -Z, medidas em metros.

const BOCA := Vector3(0, 0.008, -0.360)
const INCLINA := 0.38
## Recuo do ferrolho no tiro e giro do cão armado.
const CURSO := 0.034
const GIRO_CAO := -0.62
const EIXO_CAO := Vector3(0, 0.014, 0.066)

enum { OURO, OURO_VELHO, ESMALTE, PEROLA, METAL, LETRA }
## Pedaços da textura: [z frente, z trás, y baixo, y cima, u0, v0, u1, v1]
## (iguais aos de ferramentas/gerar_textura_pistola_ouro.py).
const REGIOES := {
	"ferrolho": [-0.200, 0.080, -0.025, 0.050, 0.0, 0.0, 1.0, 274.0 / 512.0],
	"cano": [-0.355, -0.155, -0.030, 0.045, 0.0, 280.0 / 512.0, 600.0 / 1024.0, 505.0 / 512.0],
}

const TONS := """
	vec3(0.45, 0.22, 0.09), vec3(0.76, 0.49, 0.12), vec3(0.94, 0.70, 0.17), vec3(1.0, 0.85, 0.36), vec3(1.0, 0.97, 0.78),
	vec3(0.33, 0.15, 0.09), vec3(0.55, 0.31, 0.10), vec3(0.74, 0.48, 0.14), vec3(0.90, 0.68, 0.27), vec3(1.0, 0.89, 0.56),
	vec3(0.17, 0.08, 0.25), vec3(0.24, 0.12, 0.35), vec3(0.32, 0.17, 0.47), vec3(0.42, 0.25, 0.60), vec3(0.70, 0.52, 0.88),
	vec3(0.62, 0.49, 0.58), vec3(0.80, 0.68, 0.72), vec3(0.95, 0.87, 0.82), vec3(1.0, 0.95, 0.88), vec3(1.0, 1.0, 1.0),
	vec3(0.09, 0.06, 0.12), vec3(0.14, 0.10, 0.18), vec3(0.22, 0.17, 0.27), vec3(0.33, 0.27, 0.40), vec3(0.62, 0.56, 0.70),
	vec3(0.86, 0.55, 0.17), vec3(1.0, 0.78, 0.30), vec3(1.0, 0.92, 0.66), vec3(1.0, 0.96, 0.78), vec3(1.0, 1.0, 0.94)"""
const PINTURA := """if (tipo == 3) {
		// madrepérola: veios largos creme, rosa e menta
		float v = fract(p.y * 13.0 + sin(p.z * 55.0) * 0.30 + sin(p.y * 90.0) * 0.10 + r.x * 0.35);
		cor = v < 0.30 ? rgb(0.98, 0.80, 0.80) : (v < 0.48 ? rgb(0.80, 0.93, 0.87) : (v < 0.60 ? rgb(0.86, 0.80, 0.95) : rgb(1.0, 0.95, 0.86)));
		cor *= t > 0.34 ? 1.0 : 0.62;
	}
	if (gravada > 0.5) {
		cor = mix(cor, rgb(0.27, 0.10, 0.12), g.b);
		cor = mix(cor, cor_de(2, t * 0.9), g.r);
		cor = mix(cor, cor_de(5, max(t, 0.5)), g.g);
	}
	claridade = tipo == 5 ? 0.90 : 0.74;
	if (febre > 0.0) {
		// Febre do Ouro: o esmalte vira ouro derretido, correndo da coronha para a boca
		float derrete = (tipo == 2 ? 1.0 : g.r) * (1.0 - g.g);
		float onda = sin(p.z * 70.0 + p.y * 30.0 + TIME * 11.0) + sin(p.z * 31.0 - p.y * 55.0 + TIME * 6.0);
		vec3 quente = onda > 0.9 ? vec3(1.0, 0.70, 0.12) : (onda > -0.3 ? vec3(1.0, 0.33, 0.03) : vec3(0.72, 0.10, 0.02));
		cor = mix(cor, quente, derrete * febre);
		acesa = max(derrete, tipo == 5 ? 1.0 : g.g);
	}"""

var _recuo := 0.0
var _ferrolho: MeshInstance3D
var _cao: MeshInstance3D


func _init() -> void:
	_preparar("PistolaOuro")
	_parte("Corpo")
	_ferrolho = _parte("Ferrolho")
	_cao = _parte("Cao")
	_cao.position = EIXO_CAO


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 2, "fosco": METAL, "pintura": PINTURA,
		"gravura": preload("res://dados/armas_tex/pistola_ouro.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _corpo(), "Ferrolho": _fazer_ferrolho(), "Cao": _fazer_cao()}


func boca() -> Vector3:
	return BOCA


## Tiro: o ferrolho recua, arma o cão e volta.
func disparar() -> void:
	_recuo = 1.0


func posar_tiro(ligada: bool) -> void:
	_ferrolho.position.z = CURSO if ligada else 0.0
	_cao.rotation.x = GIRO_CAO if ligada else 0.0


func _process(dt: float) -> void:
	super(dt)
	if _recuo > 0.0:
		_recuo = maxf(_recuo - dt * 7.5, 0.0)
		# vai para trás de uma vez e volta macio
		_ferrolho.position.z = CURSO * smoothstep(0.0, 0.75, _recuo)
		_cao.rotation.x = GIRO_CAO * smoothstep(0.0, 0.5, _recuo)


# ------------------------------------------------------------------ malhas
static func _corpo() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	# armação: trilho embaixo do cano, frente inclinada, rabo de castor atrás
	f.macio([
		Vector3(-0.262, -0.016, 0.004), Vector3(-0.249, -0.049, 0.010), Vector3(-0.100, -0.049, 0.012), Vector3(-0.088, -0.041, 0.010),
		Vector3(0.050, -0.041, 0.012), Vector3(0.064, -0.050, 0.010), Vector3(0.090, -0.037, 0.010), Vector3(0.078, -0.016, 0.009),
	], 0.0, 0.034, 0.009, OURO_VELHO)
	# cano pesado, com o trilho de mira em cima
	f.macio([
		Vector3(-0.120, -0.022, 0.012), Vector3(-0.330, -0.022, 0.012), Vector3(-0.330, 0.036, 0.016), Vector3(-0.120, 0.036, 0.016),
	], 0.0, 0.029, 0.015, OURO, "cano", 4)
	f.macio([
		Vector3(-0.150, 0.030, 0.0), Vector3(-0.350, 0.030, 0.0), Vector3(-0.343, 0.0465, 0.004), Vector3(-0.150, 0.046, 0.0),
	], 0.0, 0.011, 0.004, OURO_VELHO, "", 2)
	# freio de boca: bloco gordo, inclinado atrás como o ferrolho, com a garganta escura
	f.macio([
		Vector3(-0.308, -0.027, 0.009), Vector3(-0.352, -0.027, 0.011), Vector3(-0.352, 0.041, 0.014), Vector3(-0.282, 0.041, 0.010),
	], 0.0, 0.034, 0.011, OURO, "cano", 4)
	f.torno(0.008, [[-0.350, 0.0235], [-0.3555, 0.0225], [-0.3570, 0.0200], [-0.3555, 0.0170]], LETRA, 14)
	f.torno(0.008, [[-0.3555, 0.0170], [-0.3528, 0.0155], [-0.3528, 0.0]], METAL, 14)
	# massa de mira com ponto claro virado para o jogador
	f.macio([
		Vector3(-0.334, 0.044, 0.0), Vector3(-0.327, 0.0605, 0.002), Vector3(-0.319, 0.0605, 0.002), Vector3(-0.309, 0.044, 0.0),
	], 0.0, 0.0045, 0.0015, OURO, "", 2)
	f.bola(Vector3(0, 0.0555, -0.3165), 0.0033, LETRA)
	# guarda-mato: um arco só, mais fino embaixo, e o gatilho
	f.tubo([Vector2(-0.098, -0.044), Vector2(-0.106, -0.066), Vector2(-0.100, -0.088), Vector2(-0.078, -0.099),
		Vector2(-0.050, -0.099), Vector2(-0.026, -0.090), Vector2(-0.012, -0.074)], 0.0105, 0.0062, OURO)
	f.tubo([Vector2(-0.050, -0.040), Vector2(-0.046, -0.056), Vector2(-0.050, -0.070), Vector2(-0.060, -0.080)], 0.0060, 0.0050, ESMALTE)
	# cabo: alma de ouro, talas de madrepérola com medalha, sapata
	f.macio([
		Vector3(-0.026, -0.036, 0.004), Vector3(-0.018, -0.075, 0.03), Vector3(0.004, -0.140, 0.006), Vector3(0.078, -0.140, 0.008),
		Vector3(0.060, -0.080, 0.05), Vector3(0.060, -0.036, 0.006),
	], 0.0, 0.029, 0.011, OURO_VELHO)
	for lado in [-1.0, 1.0]:
		f.macio([
			Vector3(-0.012, -0.050, 0.008), Vector3(-0.007, -0.078, 0.02), Vector3(0.012, -0.133, 0.007), Vector3(0.067, -0.133, 0.009),
			Vector3(0.050, -0.080, 0.04), Vector3(0.050, -0.050, 0.009),
		], lado * 0.028, 0.0075, 0.006, PEROLA)
		f.disco(lado, Vector2(0.028, -0.116), 0.0115, 0.0340, 0.0385, OURO)
		f.disco(lado, Vector2(0.028, -0.116), 0.0085, 0.0380, 0.0390, ESMALTE)
		f.disco(lado, Vector2(0.028, -0.116), 0.0048, 0.0388, 0.0400, LETRA)
	f.macio([
		Vector3(-0.004, -0.137, 0.004), Vector3(-0.006, -0.154, 0.007), Vector3(0.086, -0.154, 0.008), Vector3(0.081, -0.137, 0.005),
	], 0.0, 0.036, 0.0075, OURO)
	return f.fechar()


static func _fazer_ferrolho() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	# frente e traseira inclinadas como as letras, ombros redondos
	f.macio([
		Vector3(-0.196, -0.020, 0.010), Vector3(-0.170, 0.049, 0.014), Vector3(0.050, 0.049, 0.014), Vector3(0.077, 0.018, 0.018),
		Vector3(0.074, -0.020, 0.010),
	], 0.0, 0.040, 0.014, OURO, "ferrolho", 5, 0.20)
	# nervura em cima, continuando o trilho do cano, e o rasgo do cão atrás
	f.macio([
		Vector3(-0.158, 0.044, 0.0), Vector3(-0.150, 0.0525, 0.004), Vector3(0.016, 0.0525, 0.0), Vector3(0.016, 0.044, 0.0),
	], 0.0, 0.011, 0.003, OURO_VELHO, "", 2)
	f.macio([
		Vector3(0.048, 0.030, 0.0), Vector3(0.058, 0.0435, 0.004), Vector3(0.0790, 0.0180, 0.012), Vector3(0.0765, -0.0150, 0.004), Vector3(0.060, -0.0150, 0.0),
	], 0.0, 0.0125, 0.002, ESMALTE, "", 2)
	# alça de mira: dois ombros com pontos claros
	f.macio([
		Vector3(0.012, 0.046, 0.0), Vector3(0.022, 0.0560, 0.003), Vector3(0.046, 0.0560, 0.003), Vector3(0.050, 0.046, 0.0),
	], 0.0, 0.021, 0.003, OURO_VELHO, "", 2)
	for lado in [-1.0, 1.0]:
		f.macio([
			Vector3(0.026, 0.054, 0.0), Vector3(0.031, 0.0635, 0.002), Vector3(0.045, 0.0635, 0.002), Vector3(0.047, 0.054, 0.0),
		], lado * 0.0140, 0.0065, 0.002, OURO_VELHO, "", 2)
		f.bola(Vector3(lado * 0.0140, 0.0585, 0.0455), 0.0034, LETRA)
		_letras(f, lado, 0.0398)
	return f.fechar()


## Cão com esporão para o polegar, na origem do eixo dele.
static func _fazer_cao() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	f.macio([
		Vector3(-0.006, -0.014, 0.004), Vector3(-0.002, 0.012, 0.010), Vector3(0.008, 0.0265, 0.008), Vector3(0.0265, 0.0315, 0.004),
		Vector3(0.0285, 0.0235, 0.004), Vector3(0.0165, 0.0145, 0.008), Vector3(0.0165, -0.012, 0.005),
	], 0.0, 0.0085, 0.0035, OURO)
	return f.fechar()


## "RD" em relevo, inclinado, sem espelhar no lado direito.
static func _letras(f: FormaArma, lado: float, x: float) -> void:
	const ALTURA := 0.0315
	const BASE := -0.0065
	const LARGURA := 0.0315
	const FUNDO_Z := -0.0905
	# cada letra em pedaços convexos num quadro 0..1 (x para a direita de quem lê, y para cima)
	var r := [
		[[0.0, 0.0], [0.27, 0.0], [0.27, 1.0], [0.0, 1.0]],
		[[0.27, 0.76], [0.99, 0.76], [0.80, 1.0], [0.27, 1.0]], [[0.72, 0.60], [0.99, 0.60], [0.99, 0.76], [0.72, 0.76]],
		[[0.27, 0.36], [0.80, 0.36], [0.99, 0.60], [0.27, 0.60]], [[0.40, 0.36], [0.70, 0.36], [1.0, 0.0], [0.69, 0.0]],
	]
	var d := [
		[[0.0, 0.0], [0.27, 0.0], [0.27, 1.0], [0.0, 1.0]],
		[[0.27, 0.77], [1.0, 0.70], [0.74, 1.0], [0.27, 1.0]], [[0.27, 0.0], [0.74, 0.0], [1.0, 0.30], [0.27, 0.23]],
		[[0.72, 0.28], [1.0, 0.30], [1.0, 0.70], [0.72, 0.72]],
	]
	for i in 2:
		for pedaco: Array in ([r, d][i] as Array):
			var base: Array[Vector3] = []
			var topo: Array[Vector3] = []
			for q: Array in pedaco:
				var u: float = (q[0] - 0.5) * LARGURA + (i - 0.5) * 0.0385 + (q[1] - 0.5) * ALTURA * INCLINA
				# quem olha o lado esquerdo vê a boca (-Z) à esquerda; no direito, à direita
				var z := FUNDO_Z + u * -lado
				var y := BASE + float(q[1]) * ALTURA
				base.append(Vector3(lado * x, y, z))
				topo.append(Vector3(lado * (x + 0.0026), y, z))
			var fora := Vector3(lado, 0, 0)
			f.face(topo, fora, LETRA)
			var meio := Vector3.ZERO
			for v in topo:
				meio += v / topo.size()
			for k in base.size():
				var j := (k + 1) % base.size()
				var n := (topo[j] - topo[k]).cross(fora).normalized()
				if n.dot(topo[k] - meio) < 0.0:
					n = -n
				f.quad([base[k], base[j], topo[j], topo[k]], [n, n, n, n], OURO_VELHO)
