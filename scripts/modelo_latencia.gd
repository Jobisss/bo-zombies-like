class_name ModeloLatencia
extends ModeloTurbo
## Latência Zero: um rifle de brinquedo feito de roteador. O cano é uma antena, o visor redondo
## mostra o ping e a recarga é a troca do cartão SIM, na tampa do lado esquerdo.
## No tiro o cano entra na luva, as anteninhas do lado balançam e o ping estoura; ele volta a 0 ms
## (com as ondas do sinal acendendo no visor) bem na hora em que dá para atirar de novo.

const BOCA := Vector3(0, 0.034, -0.729)
const APOIO := Vector3(-0.013, -0.031, -0.288)
const PEGA := Vector3(0.004, -0.080, 0.021)
const POS_SIM := Vector3(-0.0500, 0.036, -0.141)
const POS_TAMPA := POS_SIM + Vector3(-0.001, 0.027, 0)
const PEGA_SIM := Vector3(0.012, -0.046, 0.032)
const VISOR := Vector3(0, 0.148, -0.020)
const ANTENA := Vector3(0.040, 0.066, -0.372)
const PING_TIRO := 999.0
## Quanto o ping demora para voltar a zero: o tempo entre dois tiros (75 por minuto).
const VOLTA := 0.80
const TINTA := Color("#2A1B2E")

enum { MENTA, BRANCO, LILAS, BORRACHA, OURO, CREME, ESCURO, LUZ }
const REGIOES := {
	"lado": [-0.42, 0.08, -0.045, 0.095, 0.0, 2.0 / 584.0, 1.0, 289.0 / 584.0],
	"lado_d": [-0.42, 0.08, -0.045, 0.095, 0.0, 294.0 / 584.0, 1.0, 581.0 / 584.0],
}
const TONS := """
	vec3(0.13, 0.40, 0.42), vec3(0.33, 0.69, 0.61), vec3(0.58, 0.88, 0.76), vec3(0.78, 0.97, 0.88), vec3(1.0, 1.0, 1.0),
	vec3(0.42, 0.38, 0.56), vec3(0.66, 0.63, 0.78), vec3(0.91, 0.90, 0.96), vec3(0.98, 0.98, 1.0), vec3(1.0, 1.0, 1.0),
	vec3(0.30, 0.17, 0.50), vec3(0.49, 0.33, 0.74), vec3(0.70, 0.54, 0.91), vec3(0.86, 0.75, 0.99), vec3(1.0, 0.97, 1.0),
	vec3(0.08, 0.19, 0.22), vec3(0.16, 0.33, 0.33), vec3(0.27, 0.48, 0.44), vec3(0.42, 0.64, 0.56), vec3(0.72, 0.88, 0.80),
	vec3(0.58, 0.30, 0.07), vec3(0.86, 0.53, 0.08), vec3(1.0, 0.78, 0.20), vec3(1.0, 0.92, 0.48), vec3(1.0, 1.0, 0.86),
	vec3(0.70, 0.58, 0.60), vec3(0.90, 0.80, 0.72), vec3(1.0, 0.95, 0.83), vec3(1.0, 0.98, 0.91), vec3(1.0, 1.0, 1.0),
	vec3(0.05, 0.03, 0.10), vec3(0.09, 0.06, 0.16), vec3(0.15, 0.10, 0.24), vec3(0.24, 0.17, 0.35), vec3(0.40, 0.32, 0.55),
	vec3(0.10, 0.62, 0.72), vec3(0.20, 0.80, 0.86), vec3(0.36, 0.95, 0.92), vec3(0.70, 1.0, 0.96), vec3(1.0, 1.0, 1.0)
"""
## medidor = quanto o sinal já voltou (0 logo depois do tiro, 1 pronto).
const PINTURA := """claridade = 0.80;
	if (tipo == 7) {
		// ondas do sinal no visor: acendem uma a uma, de dentro para fora
		float longe = length(p.xy);
		float qual = longe < 0.0080 ? 0.25 : (longe < 0.0170 ? 0.60 : 0.98);
		float liga = step(qual, medidor);
		cor = mix(cor_de(5, 0.15), cor_de(6, 0.3), liga);
	}
	if (tipo == 5) claridade = 1.0;  // a tela do visor é acesa
	if (gravada > 0.5) {
		cor = mix(cor, cor_de(6, 0.4), g.b);
		cor = mix(cor, cor_de(5, max(t, 0.5)), g.g);
		float corre = step(0.35, fract(p.z * 22.0 + TIME * 1.6));
		cor = mix(cor, cor_de(7, mix(0.2, 0.75, corre)), g.r);
		claridade = mix(claridade, 1.05, g.r);
	}"""

var tampa: MeshInstance3D
var cartao: MeshInstance3D
var _cano: MeshInstance3D
var _antenas: Array[MeshInstance3D] = []
var _ping: Label3D
var _desde := VOLTA  # segundos desde o tiro


static func criar() -> ModeloLatencia:
	return ModeloLatencia.new()


func _init() -> void:
	_preparar(_nome())
	_parte("Corpo", "Carcaca")
	_cano = _parte("Cano")
	for i in 2:
		_antenas.append(_parte("Antena", "AntenaE" if i == 0 else "AntenaD"))
		_antenas[i].position = ANTENA * Vector3(-1.0 if i == 0 else 1.0, 1, 1)
	_parte("Sinal").position = VISOR + Vector3(0, 0.008, 0.0225)
	tampa = _parte("Tampa", "TampaSIM")
	tampa.position = POS_TAMPA
	cartao = _parte("Cartao", "CartaoSIM")
	_ping = Label3D.new()
	_ping.name = "MedidorDePing"
	_ping.font_size = 40
	_ping.outline_size = 0
	_ping.double_sided = false
	_ping.modulate = TINTA
	_ping.position = VISOR + Vector3(0, -0.020, 0.0235)
	add_child(_ping)
	_acrescentar()
	animar_sim(0.0)
	_mexer()


## O que só o modelo do 2º turbo tem.
func _acrescentar() -> void:
	pass


func _nome() -> String:
	return "LatenciaZero"


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 5, "fosco": LUZ, "pintura": PINTURA,
		"gravura": preload("res://dados/armas_tex/latencia_zero.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _malha_corpo(), "Cano": _malha_cano(), "Antena": _malha_antena(), "Sinal": _malha_sinal(),
		"Tampa": _malha_tampa(), "Cartao": _malha_cartao()}


# ------------------------------------------------------------------ movimento
func boca() -> Vector3:
	return BOCA


func disparar() -> void:
	_desde = 0.0
	_mexer()


## Ping que o visor (e a luneta) mostra agora.
func ping() -> int:
	return roundi(PING_TIRO * pow(1.0 - clampf(_desde / VOLTA, 0.0, 1.0), 2.4))


func posar_tiro(ligada: bool) -> void:
	_desde = 0.05 if ligada else VOLTA
	_mexer()


func animar_sim(progresso: float) -> void:
	var aberta := smoothstep(0.09, 0.28, progresso) * (1.0 - smoothstep(0.76, 0.96, progresso))
	var troca := smoothstep(0.25, 0.43, progresso) * (1.0 - smoothstep(0.51, 0.76, progresso))
	tampa.rotation.z = -1.75 * aberta
	cartao.position = POS_SIM + Vector3(-0.004 - 0.085 * troca, -0.026 * troca, 0.019 * troca)
	cartao.rotation.z = -0.35 * troca
	cartao.visible = aberta > 0.12


func _process(dt: float) -> void:
	super(dt)
	if _desde < VOLTA:
		_desde = minf(_desde + dt, VOLTA)
		_mexer()


func _mexer() -> void:
	var t := _desde / VOLTA
	_mat.set_shader_parameter("medidor", t)
	var ms := ping()
	_ping.text = "%d ms" % ms
	_ping.pixel_size = 0.00072 if ms < 100 else 0.00058
	# o cano entra de uma vez e sai devagar
	_cano.position.z = 0.085 * pow(1.0 - t, 3.0)
	var balanco := sin(_desde * 38.0) * exp(-_desde * 7.0) * 0.55 * (1.0 - t) - 0.30 * pow(1.0 - t, 4.0)
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		_antenas[i].rotation = Vector3(0.62 - balanco, 0, -lado * (0.62 + balanco * 0.5))


# ------------------------------------------------------------------ malhas
static func _malha_corpo() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	_carcaca(f, MENTA, "lado")
	_ferragens(f)
	_empunhadura(f)
	_coronha(f)
	_visor(f, LILAS, CREME)
	return f.fechar()


## Corpo gordo de roteador: sobe do cano até o visor e desce na coronha.
static func _carcaca(f: FormaArma, tipo: int, regiao: String) -> void:
	f.macio([Vector3(-0.408, -0.014, 0.014), Vector3(-0.412, 0.058, 0.016), Vector3(-0.350, 0.082, 0.020), Vector3(-0.230, 0.092, 0.024),
		Vector3(-0.030, 0.088, 0.018), Vector3(0.052, 0.066, 0.018), Vector3(0.070, 0.020, 0.016), Vector3(0.056, -0.026, 0.014),
		Vector3(-0.060, -0.036, 0.016), Vector3(-0.250, -0.026, 0.014)], 0.0, 0.049, 0.019, tipo, regiao, 2)


static func _ferragens(f: FormaArma) -> void:
	# luva do cano: sino dourado com anel escuro
	f.torno(BOCA.y, [[-0.386, 0.0], [-0.392, 0.0470], [-0.420, 0.0400], [-0.436, 0.0330], [-0.449, 0.0300], [-0.452, 0.0235], [-0.452, 0.0]], OURO, 16)
	f.torno(BOCA.y, [[-0.4535, 0.0205], [-0.4535, 0.0]], ESCURO, 14)
	# capa de baixo, onde vai a mão esquerda
	f.macio([Vector3(-0.384, -0.010, 0.008), Vector3(-0.350, -0.050, 0.016), Vector3(-0.216, -0.054, 0.016), Vector3(-0.150, -0.022, 0.010)], 0.0, 0.034, 0.010, BORRACHA, "", 1)
	for i in 4:
		var z := -0.336 + i * 0.034
		f.macio([Vector3(z, -0.058, 0.003), Vector3(z, -0.030, 0.004), Vector3(z + 0.014, -0.030, 0.004), Vector3(z + 0.014, -0.058, 0.003)], 0.0, 0.0365, 0.004, ESCURO, "", 1)
	for lado: float in [-1.0, 1.0]:
		f.disco(lado, Vector2(ANTENA.z, ANTENA.y), 0.0125, 0.036, 0.0500, OURO)
		f.disco(lado, Vector2(0.034, 0.030), 0.0155, 0.044, 0.0550, OURO)
	# nicho do SIM
	f.macio([Vector3(-0.172, 0.008, 0.004), Vector3(-0.172, 0.066, 0.004), Vector3(-0.110, 0.066, 0.004), Vector3(-0.110, 0.008, 0.004)], -0.0490, 0.0022, 0.001, ESCURO, "", 1)
	# guarda-mato lilás e gatilho
	f.tubo([Vector2(-0.024, -0.030), Vector2(-0.040, -0.070), Vector2(-0.090, -0.082), Vector2(-0.120, -0.058), Vector2(-0.112, -0.028)], 0.0095, 0.0075, LILAS)
	f.tubo([Vector2(-0.066, -0.030), Vector2(-0.063, -0.050), Vector2(-0.076, -0.066)], 0.0072, 0.0058, OURO)


static func _empunhadura(f: FormaArma) -> void:
	f.macio([Vector3(-0.034, -0.026, 0.008), Vector3(-0.022, -0.090, 0.020), Vector3(-0.002, -0.150, 0.010), Vector3(0.066, -0.146, 0.012),
		Vector3(0.050, -0.080, 0.020), Vector3(0.046, -0.020, 0.010)], 0.0, 0.0290, 0.013, MENTA)
	for i in 3:
		var y := -0.058 - i * 0.027
		var z := -0.016 + i * 0.0075
		f.macio([Vector3(z, y - 0.008, 0.006), Vector3(z, y + 0.008, 0.006), Vector3(z + 0.046, y + 0.002, 0.006), Vector3(z + 0.046, y - 0.013, 0.006)], 0.0, 0.0315, 0.005, BORRACHA, "", 1)
	f.macio([Vector3(-0.008, -0.142, 0.007), Vector3(-0.002, -0.164, 0.009), Vector3(0.068, -0.160, 0.009), Vector3(0.071, -0.136, 0.007)], 0.0, 0.0330, 0.007, OURO, "", 1)


static func _coronha(f: FormaArma) -> void:
	# pescoço dourado e a pá de borracha, com o rebaixo dos dois lados
	f.torno(0.022, [[0.092, 0.0], [0.092, 0.026], [0.084, 0.036], [0.066, 0.038], [0.050, 0.030]], OURO, 14)
	f.macio([Vector3(0.078, 0.006, 0.012), Vector3(0.082, 0.040, 0.012), Vector3(0.158, 0.046, 0.030), Vector3(0.214, 0.078, 0.020),
		Vector3(0.252, 0.070, 0.022), Vector3(0.266, -0.068, 0.022), Vector3(0.234, -0.098, 0.020), Vector3(0.194, -0.088, 0.022), Vector3(0.146, -0.028, 0.030)], 0.0, 0.0350, 0.014, BORRACHA)
	for lado: float in [-1.0, 1.0]:
		f.macio([Vector3(0.166, 0.016, 0.012), Vector3(0.216, 0.044, 0.012), Vector3(0.238, 0.038, 0.012), Vector3(0.244, -0.050, 0.012), Vector3(0.216, -0.066, 0.012)], lado * 0.0340, 0.0045, 0.0030, BORRACHA, "", 1)


## Visor redondo virado para quem atira, preso em duas garras.
static func _visor(f: FormaArma, aro: int, tela: int) -> void:
	for lado: float in [-1.0, 1.0]:
		f.macio([Vector3(-0.054, 0.078, 0.006), Vector3(-0.046, 0.126, 0.010), Vector3(0.000, 0.126, 0.010), Vector3(0.010, 0.074, 0.006)], lado * 0.041, 0.0105, 0.005, OURO, "", 1)
	f.torno(VISOR.y, [[VISOR.z + 0.019, 0.0505], [VISOR.z + 0.028, 0.0550], [VISOR.z + 0.025, 0.0610], [VISOR.z + 0.012, 0.0650], [VISOR.z - 0.012, 0.0620], [VISOR.z - 0.028, 0.038], [VISOR.z - 0.030, 0.0]], aro, 22)
	f.torno(VISOR.y, [[VISOR.z + 0.0210, 0.0], [VISOR.z + 0.0200, 0.0515]], tela, 22)


## Cano: antena de roteador em três gomos, com anéis dourados e a ponta redonda.
static func _malha_cano() -> ArrayMesh:
	var f := FormaArma.new()
	var y := BOCA.y
	f.torno(y, [[-0.420, 0.0225], [-0.550, 0.0205]], BRANCO, 14)
	f.torno(y, [[-0.536, 0.0200], [-0.540, 0.0235], [-0.548, 0.0235], [-0.560, 0.0215], [-0.560, 0.0]], OURO, 14)
	f.torno(y, [[-0.558, 0.0185], [-0.650, 0.0165]], BRANCO, 14)
	f.torno(y, [[-0.638, 0.0160], [-0.642, 0.0190], [-0.648, 0.0190], [-0.656, 0.0175], [-0.656, 0.0]], OURO, 14)
	f.torno(y, [[-0.654, 0.0150], [-0.704, 0.0140]], BRANCO, 14)
	f.torno(y, [[-0.696, 0.0165], [-0.706, 0.0175], [-0.720, 0.0150], [-0.728, 0.0080], [-0.729, 0.0]], LILAS, 14)
	return f.fechar()


## Anteninha de cima: nasce na dobradiça e sobe (+Y).
static func _malha_antena() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	f.casco([[-0.128, 0.004, -0.004, 0.004], [-0.122, 0.0085, -0.0075, 0.0075], [-0.100, 0.0095, -0.0085, 0.0085]], 0.8, [LILAS, LILAS, LILAS], "", 10)
	f.casco([[-0.102, 0.0085, -0.0078, 0.0078], [-0.022, 0.0105, -0.0095, 0.0095]], 0.8, [BRANCO, BRANCO, BRANCO], "", 10)
	f.casco([[-0.026, 0.0125, -0.0115, 0.0115], [-0.006, 0.0125, -0.0115, 0.0115], [0.008, 0.0080, -0.0070, 0.0070]], 0.8, [LILAS, LILAS, LILAS], "", 10)
	return f.fechar()


## Ondas do sinal no visor.
static func _malha_sinal(tipo := LUZ) -> ArrayMesh:
	var f := FormaArma.new()
	f.bola(Vector3.ZERO, 0.0050, tipo, 8, 4)
	for r: float in [0.0125, 0.0215]:
		var pts: Array = []
		for i in 8:
			var a := lerpf(-0.85, 0.85, i / 7.0)
			pts.append(Vector3(sin(a) * r, cos(a) * r, 0))
		f.cordao(pts, Vector3.BACK, 0.0030, tipo)
	return f.fechar()


static func _malha_tampa() -> ArrayMesh:
	var f := FormaArma.new()
	f.macio([Vector3(-0.032, -0.052, 0.006), Vector3(-0.032, 0.0, 0.006), Vector3(0.032, 0.0, 0.006), Vector3(0.032, -0.052, 0.006)], -0.0010, 0.0040, 0.002, OURO, "", 1)
	# o chip desenhado: trilhas em relevo
	for q: Array in [[-0.006, 0.006, -0.036, -0.016], [-0.026, -0.010, -0.024, -0.020], [-0.026, -0.010, -0.034, -0.030], [0.010, 0.026, -0.024, -0.020], [0.010, 0.026, -0.034, -0.030]]:
		f.macio([Vector3(q[0], q[2], 0.001), Vector3(q[0], q[3], 0.001), Vector3(q[1], q[3], 0.001), Vector3(q[1], q[2], 0.001)], -0.0046, 0.0012, 0.0005, ESCURO, "", 1)
	return f.fechar()


static func _malha_cartao() -> ArrayMesh:
	var f := FormaArma.new()
	f.macio([Vector3(-0.024, -0.020, 0.003), Vector3(-0.024, 0.014, 0.003), Vector3(-0.014, 0.022, 0.002), Vector3(0.024, 0.022, 0.003), Vector3(0.024, -0.020, 0.003)], 0.0, 0.0022, 0.001, BRANCO, "", 1)
	f.macio([Vector3(-0.012, -0.010, 0.003), Vector3(-0.012, 0.010, 0.003), Vector3(0.012, 0.010, 0.003), Vector3(0.012, -0.010, 0.003)], -0.0016, 0.0014, 0.0007, OURO, "", 1)
	return f.fechar()
