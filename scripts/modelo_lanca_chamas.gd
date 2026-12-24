class_name ModeloLancaChamas
extends ModeloTurbo
## Lança-Chamas: um extintor de incêndio deitado que faz o contrário do que o rótulo manda. O cilindro
## vermelho é o tanque (sai inteiro na recarga), a corneta preta é a boca e um bico de cobre segura a
## chama piloto. O manômetro mostra quanto tem no tanque.
## Usa a mesma pintura das armas do 2º turbo (ModeloTurbo), que já é feita para placa fraca.

const BOCA := Vector3(0, 0.008, -0.470)
const PILOTO := Vector3(0, -0.052, -0.492)
const EIXO := 0.008  # altura do cano
const RELOGIO := Vector3(-0.036, 0.066, -0.060)
const GIRO_RELOGIO := Vector3(-0.50, -0.30, 0.0)
## Onde a mão esquerda pega o tanque na recarga (MaosArma).
const PEGA_TANQUE := Vector3(-0.030, -0.062, 0.120)

enum { VERMELHO, ACO, GRAFITE, CREME, ESCURO, LUZ, COBRE, AMARELO }
const REGIOES := {
	"tanque": [-0.030, 0.228, -0.052, 0.060, 0.0, 0.0, 1.0, 500.0 / 1024.0],
	"tanque_d": [-0.030, 0.228, -0.052, 0.060, 0.0, 510.0 / 1024.0, 1.0, 1010.0 / 1024.0],
}
const TONS := """
	vec3(0.36, 0.05, 0.16), vec3(0.62, 0.08, 0.15), vec3(0.90, 0.17, 0.17), vec3(1.0, 0.40, 0.30), vec3(1.0, 0.86, 0.74),
	vec3(0.32, 0.33, 0.46), vec3(0.52, 0.55, 0.67), vec3(0.76, 0.79, 0.87), vec3(0.93, 0.95, 1.0), vec3(1.0, 1.0, 1.0),
	vec3(0.10, 0.09, 0.16), vec3(0.17, 0.15, 0.25), vec3(0.27, 0.25, 0.37), vec3(0.42, 0.40, 0.55), vec3(0.82, 0.82, 0.95),
	vec3(0.66, 0.50, 0.40), vec3(0.86, 0.73, 0.56), vec3(0.99, 0.92, 0.74), vec3(1.0, 0.97, 0.85), vec3(1.0, 1.0, 1.0),
	vec3(0.05, 0.04, 0.08), vec3(0.09, 0.06, 0.12), vec3(0.14, 0.10, 0.17), vec3(0.20, 0.15, 0.24), vec3(0.34, 0.28, 0.40),
	vec3(0.42, 0.10, 0.06), vec3(0.55, 0.14, 0.06), vec3(0.72, 0.21, 0.07), vec3(0.88, 0.32, 0.10), vec3(1.0, 0.55, 0.25),
	vec3(0.46, 0.17, 0.12), vec3(0.70, 0.30, 0.16), vec3(0.92, 0.51, 0.24), vec3(1.0, 0.72, 0.42), vec3(1.0, 0.94, 0.78),
	vec3(0.66, 0.33, 0.04), vec3(0.90, 0.53, 0.06), vec3(1.0, 0.75, 0.15), vec3(1.0, 0.89, 0.42), vec3(1.0, 0.98, 0.80)
"""
## Mostrador do tanque: gomos em arco, vermelho vazio e verde cheio, e o ponteiro.
const MOSTRADOR := """if (tipo == 5 && p.z > -0.12) {
		vec2 q = vec2(dot(p - vec3%RELOGIO%, vec3%RELOGIO_X%), dot(p - vec3%RELOGIO%, vec3%RELOGIO_Y%));
		float volta = atan(q.x, -q.y) / 6.2832; // -0.5 a 0.5, com o zero embaixo
		volta = volta < 0.0 ? -volta : 1.0 - volta;
		float cheio = (volta - 0.12) / 0.76;
		float longe = length(q);
		vec3 gomo = mix(rgb(1.0, 0.24, 0.20), rgb(1.0, 0.76, 0.12), step(0.26, cheio));
		gomo = mix(gomo, rgb(0.24, 0.86, 0.42), step(0.56, cheio));
		gomo = mix(rgb(0.24, 0.20, 0.32), gomo, step(cheio, medidor));
		float dentro = step(0.0115, longe) * step(0.0, cheio) * step(cheio, 1.0) * step(0.18, fract(cheio * 7.0));
		cor = mix(rgb(0.98, 0.93, 0.78), rgb(0.12, 0.09, 0.18), step(0.0105, longe));
		cor = mix(cor, gomo, dentro);
		float mira = 6.2832 * (0.12 + 0.76 * medidor);
		vec2 seta = vec2(-sin(mira), -cos(mira));
		float reta = dot(q, seta);
		cor = mix(cor, rgb(0.86, 0.10, 0.20), step(abs(q.x * seta.y - q.y * seta.x), 0.0022) * step(-0.004, reta) * step(reta, 0.0190));
		acesa = 0.0;
		claridade = 1.0;
	}"""
const PINTURA := """if (gravada > 0.5) {
		cor = mix(cor, cor_de(3, t), g.r);
		cor = mix(cor, cor_de(7, t), g.g);
		cor = mix(cor, cor_de(4, t), g.b);
	}
	claridade = 0.78;
	if (tipo == 2 && p.z < -0.130 && p.z > -0.302 && p.y > -0.03) {
		// furos da capa do cano, em fileiras desencontradas; com o jato ligado aparece a brasa
		vec2 furo = vec2((p.z + 0.302) * 26.0, atan(p.x, p.y - 0.008) * 1.60);
		furo.y += 0.5 * mod(floor(furo.x), 2.0);
		vec2 d = (fract(furo) - 0.5) * vec2(1.0, 0.95);
		float r2 = dot(d, d);
		cor = mix(cor, mix(rgb(0.07, 0.05, 0.11), rgb(1.0, 0.55, 0.10), febre), step(r2, 0.085));
		acesa = step(r2, 0.085);
	}
	if (tipo == 5) {
		// garganta da corneta: apagada é ferrugem, soprando é brasa
		cor = mix(cor, rgb(1.0, 0.62, 0.12), febre);
		acesa = 1.0;
	}
	"""

var _tanque: Node3D
var _alavanca: Node3D
var _chama: MeshInstance3D
var _cheio := 1.0
var _aperto := 0.0


func _init() -> void:
	_preparar("LancaChamas")
	_montar_partes()


static func criar() -> ModeloLancaChamas:
	return ModeloLancaChamas.new()


func _montar_partes() -> void:
	_parte("Corpo", "Extintor")
	_tanque = _parte("Tanque")
	_alavanca = _parte("Alavanca")
	_alavanca.position = Vector3(0, 0.040, -0.098)
	_chama = Fogo.chama_piloto()
	_chama.position = PILOTO
	add_child(_chama)
	_mat.set_shader_parameter("medidor", 1.0)


func _receita() -> Dictionary:
	var b := Basis.from_euler(GIRO_RELOGIO)
	var mostrador := MOSTRADOR.replace("%RELOGIO%", str(RELOGIO)).replace("%RELOGIO_X%", str(b.x)).replace("%RELOGIO_Y%", str(b.y))
	return {"tons": TONS, "lustram": 3, "fosco": ESCURO, "pintura": PINTURA + mostrador, "faces": "abs(NORMAL.x) * 1.35",
		"gravura": preload("res://dados/armas_tex/lanca_chamas.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _malha_corpo(), "Tanque": _malha_tanque(), "Alavanca": _malha_alavanca()}


func boca() -> Vector3:
	return BOCA


func posar_tiro(ligada: bool) -> void:
	acender(1.0 if ligada else 0.0)


## A cada quadro, na mão. cheio e recarga de 0 a 1 (0 = não está recarregando); mao = mão esquerda.
func animar(dt: float, soprando: bool, cheio: float, recarga: float, mao: Vector3) -> void:
	_aperto = move_toward(_aperto, 1.0 if soprando else 0.0, dt * 9.0)
	_alavanca.rotation.x = -0.20 * _aperto
	_brasa(soprando)
	# o ponteiro cai com o tanque e sobe num pulo quando o novo encaixa
	var alvo := cheio if recarga <= 0.0 else (0.0 if recarga < 0.80 else 1.0)
	_cheio = lerpf(_cheio, alvo, 1.0 - exp(-10.0 * dt))
	_mat.set_shader_parameter("medidor", _cheio)
	_chama.visible = cheio > 0.0 and (recarga <= 0.0 or recarga > 0.85)
	_chama.scale = Vector3.ONE * (1.0 + 0.5 * _aperto)
	# o vazio cai para trás; o novo vem na mão e encaixa
	_tanque.visible = recarga <= 0.0 or recarga < 0.24 or recarga > 0.34
	if recarga <= 0.0 or recarga >= 0.80:
		_tanque.position = Vector3.ZERO
		_tanque.rotation = Vector3.ZERO
	elif recarga < 0.30:
		var k := recarga / 0.24
		_tanque.position = Vector3(0, -0.55 * k * k, 0.16 * k)
		_tanque.rotation.x = 1.1 * k * k
	else:
		_tanque.position = mao - PEGA_TANQUE
		_tanque.rotation.x = 0.35 * (1.0 - smoothstep(0.45, 0.78, recarga))


## Boca em brasa enquanto sopra.
func _brasa(soprando: bool) -> void:
	febre = 1.0 if soprando else 0.0


# ------------------------------------------------------------------ malhas
static func _malha_tanque() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	# cilindro de ombros redondos
	f.casco([
		[-0.026, 0.026, -0.026, 0.026], [-0.021, 0.040, -0.040, 0.040], [-0.008, 0.053, -0.053, 0.053], [0.012, 0.0605, -0.0605, 0.0605], [0.035, 0.063, -0.063, 0.063],
		[0.196, 0.063, -0.063, 0.063], [0.212, 0.060, -0.060, 0.060], [0.224, 0.050, -0.050, 0.050],
	], 1.0, [VERMELHO, VERMELHO, VERMELHO], "tanque", 20)
	# colarinho de cobre que rosqueia na válvula, e o pé de borracha
	f.torno(0.0, [[-0.018, 0.030], [-0.030, 0.031], [-0.034, 0.028], [-0.046, 0.028], [-0.048, 0.018], [-0.048, 0.0]], COBRE, 12)
	f.torno(0.0, [[0.234, 0.0], [0.234, 0.046], [0.238, 0.050], [0.238, 0.060], [0.232, 0.0655], [0.206, 0.0665], [0.200, 0.0625]], GRAFITE, 20)
	f.torno(0.0, [[0.0330, 0.0628], [0.0310, 0.0650], [0.0230, 0.0645], [0.0210, 0.0608]], AMARELO, 20)
	return f.fechar()


static func _malha_corpo() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	_cabo(f)
	# válvula de aço com a rosca do tanque
	f.torno(0.0, [[-0.040, 0.0], [-0.040, 0.034], [-0.044, 0.038], [-0.058, 0.038], [-0.062, 0.034]], ACO, 12)
	f.macio([Vector3(-0.122, -0.026, 0.008), Vector3(-0.122, 0.034, 0.010), Vector3(-0.058, 0.040, 0.008), Vector3(-0.058, -0.030, 0.008)], 0.0, 0.027, 0.007, ACO)
	# mostrador do tanque, virado para quem atira
	f.mover = Transform3D(Basis.from_euler(GIRO_RELOGIO), RELOGIO)
	f.torno(0.0, [[0.002, 0.0238], [0.005, 0.0290], [-0.002, 0.0325], [-0.014, 0.0325], [-0.022, 0.024], [-0.022, 0.0]], AMARELO, 14)
	f.torno(0.0, [[0.0002, 0.0], [0.0, 0.0245]], LUZ, 14)
	f.mover = Transform3D.IDENTITY
	f.cordao([RELOGIO + Vector3(0.004, -0.010, -0.018), Vector3(-0.026, 0.040, -0.088), Vector3(-0.018, 0.020, -0.092)], Vector3.RIGHT, 0.0095, COBRE)
	# cano com a capa furada
	f.torno(EIXO, [[-0.110, 0.019], [-0.345, 0.019]], ACO, 10)
	f.torno(EIXO, [[-0.128, 0.022], [-0.130, 0.034], [-0.302, 0.034], [-0.304, 0.022]], GRAFITE, 14)
	for z: float in [-0.128, -0.292]:
		f.torno(EIXO, [[z + 0.002, 0.033], [z, 0.0375], [z - 0.012, 0.0375], [z - 0.014, 0.033]], AMARELO, 14)
	_boca_da_arma(f)
	# mangueira preta: sai da válvula, dá a volta por fora e entra embaixo do cano
	f.cordao([Vector3(-0.020, -0.004, -0.084), Vector3(-0.046, -0.008, -0.086), Vector3(-0.062, -0.026, -0.108), Vector3(-0.060, -0.046, -0.144), Vector3(-0.040, -0.052, -0.176),
		Vector3(-0.016, -0.040, -0.196), Vector3(-0.006, -0.018, -0.204)], Vector3(0.3, 1.0, 0.2), 0.0115, GRAFITE)
	f.cordao([Vector3(-0.014, -0.004, -0.084), Vector3(-0.034, -0.006, -0.085)], Vector3.UP, 0.0155, COBRE)
	# apoio de espuma para a mão esquerda
	f.macio([Vector3(-0.300, -0.030, 0.006), Vector3(-0.292, -0.062, 0.012), Vector3(-0.222, -0.066, 0.012), Vector3(-0.212, -0.030, 0.006)], 0.0, 0.021, 0.008, GRAFITE)
	# bico piloto: cano fino de cobre por baixo
	f.cordao([Vector3(0.012, -0.020, -0.112), Vector3(0.022, -0.040, -0.150), Vector3(0.022, -0.050, -0.230), Vector3(0.020, -0.062, -0.330), Vector3(0.012, -0.072, -0.420),
		Vector3(0.0, -0.072, -0.462), Vector3(0.0, -0.062, -0.484)], Vector3.RIGHT, 0.0062, COBRE)
	f.torno(-0.062, [[-0.474, 0.0], [-0.474, 0.0115], [-0.492, 0.0125], [-0.494, 0.008], [-0.488, 0.0]], AMARELO, 8)
	return f.fechar()


## Cabo de pistola, gatilho e guarda-mato.
static func _cabo(f: FormaArma) -> void:
	f.macio([
		Vector3(-0.060, -0.022, 0.0), Vector3(-0.060, -0.058, 0.010), Vector3(0.004, -0.074, 0.0), Vector3(0.080, -0.074, 0.004), Vector3(0.150, -0.070, 0.006),
		Vector3(0.150, -0.052, 0.0), Vector3(0.020, -0.052, 0.0), Vector3(-0.040, -0.022, 0.0),
	], 0.0, 0.019, 0.006, GRAFITE)
	f.macio([
		Vector3(0.012, -0.066, 0.0), Vector3(0.078, -0.066, 0.0), Vector3(0.092, -0.094, 0.02), Vector3(0.112, -0.166, 0.012), Vector3(0.104, -0.182, 0.008),
		Vector3(0.052, -0.182, 0.010), Vector3(0.040, -0.156, 0.012), Vector3(0.027, -0.138, 0.004), Vector3(0.031, -0.122, 0.004), Vector3(0.019, -0.108, 0.004),
		Vector3(0.023, -0.094, 0.004), Vector3(0.012, -0.082, 0.004),
	], 0.0, 0.024, 0.010, GRAFITE)
	f.macio([Vector3(0.044, -0.170, 0.004), Vector3(0.048, -0.190, 0.008), Vector3(0.108, -0.190, 0.008), Vector3(0.114, -0.170, 0.004)], 0.0, 0.028, 0.007, AMARELO)
	f.tubo([Vector2(0.010, -0.120), Vector2(-0.028, -0.124), Vector2(-0.052, -0.100), Vector2(-0.050, -0.060)], 0.0085, 0.0045, GRAFITE)
	f.tubo([Vector2(-0.014, -0.066), Vector2(-0.006, -0.084), Vector2(-0.014, -0.100)], 0.0065, 0.0050, AMARELO)


## Corneta de extintor: abre em sino, com dois frisos e a garganta em brasa.
static func _boca_da_arma(f: FormaArma) -> void:
	f.torno(EIXO, [[-0.318, 0.0], [-0.318, 0.024], [-0.324, 0.028], [-0.340, 0.028], [-0.346, 0.024]], COBRE, 12)
	f.torno(EIXO, [[-0.340, 0.022], [-0.362, 0.027], [-0.392, 0.036], [-0.424, 0.048], [-0.454, 0.061], [-0.462, 0.066], [-0.472, 0.067], [-0.477, 0.062], [-0.474, 0.055]], GRAFITE, 16)
	f.torno(EIXO, [[-0.474, 0.055], [-0.440, 0.040], [-0.400, 0.024], [-0.385, 0.0]], LUZ, 16)
	for q: Array in [[-0.390, 0.036], [-0.426, 0.0495]]:
		f.torno(EIXO, [[q[0] + 0.006, q[1] - 0.004], [q[0] + 0.003, q[1] + 0.0035], [q[0] - 0.005, q[1] + 0.0065], [q[0] - 0.009, q[1] + 0.001]], ACO, 16)


## Alavanca dupla de extintor, com a argola do pino. A origem é o eixo dela.
static func _malha_alavanca() -> ArrayMesh:
	var f := FormaArma.new()
	f.macio([Vector3(-0.012, -0.008, 0.004), Vector3(-0.012, 0.014, 0.008), Vector3(0.050, 0.040, 0.02), Vector3(0.128, 0.052, 0.006), Vector3(0.132, 0.040, 0.006),
		Vector3(0.056, 0.024, 0.02), Vector3(0.012, -0.006, 0.006)], 0.012, 0.012, 0.004, GRAFITE)
	for lado: float in [-1.0, 1.0]:
		f.disco(lado, Vector2(0.0, 0.004), 0.009, 0.012 if lado < 0.0 else 0.022, 0.018 if lado < 0.0 else 0.028, AMARELO)
	# argola do pino de segurança
	var aro: Array = []
	for i in 11:
		var a := TAU * i / 10.0
		aro.append(Vector3(0.036 + 0.004 * sin(a), 0.004 + cos(a) * 0.013, 0.012 + sin(a) * 0.013))
	f.cordao(aro, Vector3.RIGHT, 0.0028, AMARELO)
	return f.fechar()
