class_name ModeloLancaChamasTurbo
extends ModeloLancaChamas
## Lança-Chamas do 2º turbo: o extintor vira um dragãozinho. O cano é o pescoço, a corneta é a cabeça
## (o fogo sai da boca) e as asas batem enquanto sopra. No Sopro do Dragão (G) as asas abrem inteiras e
## tudo que é brasa fica azul. O tanque continua saindo inteiro na recarga.

const BOCA_DRAGAO := Vector3(0, 0.002, -0.470)
const EIXO_QUEIXO := Vector3(0, -0.012, -0.315)
const OLHO := Vector3(0.036, 0.088, -0.350)
const EIXO_ASA := Vector3(0.030, 0.026, -0.090)
const COBRE_DRAGAO := "vec3(0.20, 0.06, 0.30), vec3(0.34, 0.10, 0.46), vec3(0.54, 0.20, 0.64), vec3(0.76, 0.40, 0.80), vec3(1.0, 0.80, 1.0),"
const VERMELHO_DRAGAO := "vec3(0.24, 0.03, 0.20), vec3(0.46, 0.05, 0.20), vec3(0.76, 0.10, 0.18), vec3(1.0, 0.32, 0.22), vec3(1.0, 0.84, 0.56),"
const PINTURA_DRAGAO := """if (gravada > 0.5 && p.z > -0.04) {
		cor = mix(cor, cor_de(3, t), g.r);
		cor = mix(cor, cor_de(7, t), g.g);
		cor = mix(cor, cor_de(4, t), g.b);
	}
	claridade = 0.78;
	vec3 brasa = mix(rgb(1.0, 0.62, 0.12), rgb(0.36, 0.86, 1.0), sinal);
	if (tipo == 0 && p.z < -0.10 && p.z > -0.46) {
		// escamas em meia lua no pescoço e na cabeça; soprando, a brasa corre por baixo delas
		vec2 e = vec2(p.z * 30.0, atan(p.x, p.y - 0.012) * 2.55);
		e.y += 0.5 * mod(floor(e.x), 2.0);
		vec2 d = fract(e) - vec2(0.18, 0.5);
		float r2 = dot(d, d);
		float risco = step(0.17, r2) * step(r2, 0.29) * step(0.0, d.x);
		float corre = step(0.45, fract(p.z * 7.0 + TIME * 3.0));
		cor = mix(cor, mix(cor_de(0, t - 0.42), brasa, febre * corre), risco);
		acesa = risco * corre;
	}
	if (tipo == 6) {
		acesa = 0.35;
		cor = mix(cor, brasa, febre * 0.35);
	}
	if (tipo == 5) {
		cor = mix(cor, brasa, febre);
		acesa = 1.0;
	}
	if (tipo == 7 && sinal > 0.0) {
		// chifres, olhos e filetes acendem no Sopro do Dragão
		cor = mix(cor, brasa, sinal * 0.75);
		acesa = sinal;
	}
	"""

var _queixo: Node3D
var _olhos: MeshInstance3D
var _asas: Array[Node3D] = []
var _abre := 0.0
var _larga := 0.0
var _t := 0.0
var _gesto := 3.0
var _espia := 0.0
var _olhar := 0.0
var _azul := 0.0


func _init() -> void:
	_preparar("LancaChamasTurbo")
	_montar_partes()
	_chama.position = Vector3(0, -0.004, -0.452)
	_queixo = _parte("Queixo")
	_queixo.position = EIXO_QUEIXO
	_olhos = _parte("Olhos")
	_olhos.position = Vector3(0, OLHO.y, OLHO.z)
	for lado: float in [-1.0, 1.0]:
		var asa := _parte("AsaE" if lado < 0.0 else "AsaD")
		asa.position = Vector3(lado * EIXO_ASA.x, EIXO_ASA.y, EIXO_ASA.z)
		_asas.append(asa)
	_mexer()


func _receita() -> Dictionary:
	var r := super()
	var linhas: Array = TONS.split("\n")
	linhas[1] = VERMELHO_DRAGAO
	linhas[7] = COBRE_DRAGAO
	r["tons"] = "\n".join(linhas)
	r["pintura"] = String(r["pintura"]).replace(PINTURA, PINTURA_DRAGAO)
	r["gravura"] = preload("res://dados/armas_tex/lanca_chamas_turbo.png")
	return r


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _malha_dragao(), "Tanque": _malha_tanque(), "Alavanca": _malha_alavanca(), "Queixo": _malha_queixo(),
		"Olhos": _malha_olhos(), "AsaE": _malha_asa(-1.0), "AsaD": _malha_asa(1.0)}


func boca() -> Vector3:
	return BOCA_DRAGAO


func desce_na_mira() -> float:
	return 0.0


func posar_tiro(ligada: bool) -> void:
	super(ligada)
	_abre = 1.0 if ligada else 0.0
	_larga = _abre
	_mexer()


## O Atirador liga "febre" no especial; aqui ela é a cor azul, e a brasa do sopro é outra coisa.
func acender(quanto: float) -> void:
	super(quanto)
	if not is_inside_tree() or not is_processing():
		_azul = quanto
		_mat.set_shader_parameter("sinal", quanto)
		_abre = quanto
		_larga = quanto
		_mexer()


func _brasa(soprando: bool) -> void:
	_sopra = soprando


var _sopra := false


func _process(dt: float) -> void:
	_t += dt
	# febre chega como "o especial está ligado"
	var sopro := febre > 0.5
	_azul = move_toward(_azul, 1.0 if sopro else 0.0, dt * 4.0)
	var quente := 1.0 if _sopra else (0.55 if sopro else 0.0)
	if not is_equal_approx(quente, _febre_agora):
		_febre_agora = move_toward(_febre_agora, quente, dt * 6.0)
		_mat.set_shader_parameter("febre", _febre_agora)
	_mat.set_shader_parameter("sinal", _azul)
	_abre = lerpf(_abre, 1.0 if _sopra else 0.0, 1.0 - exp(-16.0 * dt))
	_larga = lerpf(_larga, 1.0 if sopro else (0.55 if _sopra else 0.0), 1.0 - exp(-7.0 * dt))
	_gesto -= dt
	if _gesto <= 0.0:
		_gesto = randf_range(3.0, 7.0)
		if not _sopra and randf() < 0.5:
			_espia = 1.0
	_espia = maxf(_espia - dt, 0.0)
	_olhar = move_toward(_olhar, 1.0 if _espia > 0.0 and not _sopra else 0.0, dt * 7.0)
	_mexer()


func _mexer() -> void:
	_queixo.rotation.x = -(0.10 + 0.025 * sin(_t * 2.0) + _abre * (0.46 + 0.05 * sin(_t * 41.0)))
	_olhos.rotation.x = 2.3 * smoothstep(0.0, 1.0, _olhar)
	var bate := sin(_t * lerpf(2.2, 21.0, _abre)) * lerpf(0.05, 0.16, _abre)
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		_asas[i].rotation = Vector3(0.0, -lado * lerpf(0.95, 0.12, _larga), lado * (lerpf(0.10, 0.42, _larga) + bate))


# ------------------------------------------------------------------ malhas
static func _malha_dragao() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	_cabo(f)
	f.torno(0.0, [[-0.040, 0.0], [-0.040, 0.034], [-0.044, 0.038], [-0.058, 0.038], [-0.062, 0.034]], AMARELO, 12)
	f.macio([Vector3(-0.122, -0.026, 0.008), Vector3(-0.122, 0.034, 0.010), Vector3(-0.058, 0.040, 0.008), Vector3(-0.058, -0.030, 0.008)], 0.0, 0.027, 0.007, VERMELHO)
	# mostrador do tanque
	f.mover = Transform3D(Basis.from_euler(GIRO_RELOGIO), RELOGIO)
	f.torno(0.0, [[0.002, 0.0238], [0.005, 0.0290], [-0.002, 0.0325], [-0.014, 0.0325], [-0.022, 0.024], [-0.022, 0.0]], AMARELO, 14)
	f.torno(0.0, [[0.0002, 0.0], [0.0, 0.0245]], LUZ, 14)
	f.mover = Transform3D.IDENTITY
	f.cordao([RELOGIO + Vector3(0.004, -0.010, -0.018), Vector3(-0.026, 0.040, -0.088), Vector3(-0.018, 0.020, -0.092)], Vector3.RIGHT, 0.0095, COBRE)
	# pescoço e cabeça numa peça só; a boca fica aberta embaixo do focinho
	f.casco([
		[-0.508, 0.016, 0.022, 0.044], [-0.500, 0.030, 0.015, 0.055], [-0.478, 0.037, 0.011, 0.062], [-0.445, 0.034, 0.012, 0.057],
		[-0.412, 0.037, 0.008, 0.064], [-0.380, 0.046, 0.000, 0.080], [-0.345, 0.051, -0.012, 0.091], [-0.310, 0.048, -0.026, 0.087],
		[-0.282, 0.039, -0.030, 0.066], [-0.255, 0.034, -0.030, 0.050], [-0.200, 0.033, -0.028, 0.044], [-0.150, 0.036, -0.030, 0.046], [-0.112, 0.034, -0.026, 0.040],
	], 0.80, [VERMELHO, VERMELHO, CREME], "", 16)
	# garganta em brasa
	f.torno(-0.004, [[-0.420, 0.0], [-0.424, 0.016], [-0.440, 0.022]], LUZ, 10)
	for lado: float in [-1.0, 1.0]:
		# narinas, arcada e chifres
		f.bola(Vector3(lado * 0.019, 0.058, -0.484), 0.0125, VERMELHO, 8, 4, 3)
		f.bola(Vector3(lado * 0.021, 0.064, -0.491), 0.0058, ESCURO, 6, 4)
		f.bola(Vector3(lado * OLHO.x, OLHO.y - 0.010, OLHO.z + 0.006), 0.0285, VERMELHO, 10, 6, 4)
		f.cordao([Vector3(lado * 0.024, 0.080, -0.318), Vector3(lado * 0.040, 0.106, -0.292), Vector3(lado * 0.054, 0.120, -0.254), Vector3(lado * 0.058, 0.122, -0.212), Vector3(lado * 0.052, 0.130, -0.176)],
			Vector3(0.2, 1.0, 0.1), 0.0135, AMARELO, 0.12)
		# orelha em leque atrás da bochecha
		for i in 3:
			f.espinho(Vector3(lado * 0.044, 0.030 - i * 0.020, -0.302), Vector3(lado * (0.082 - i * 0.008), 0.052 - i * 0.034, -0.250 + i * 0.006), 0.0095, COBRE)
		# dentes de cima, os da frente maiores
		for i in 6:
			var k := i / 5.0
			var x := lado * lerpf(0.022, 0.040, k)
			f.espinho(Vector3(x, 0.017 - 0.008 * k, lerpf(-0.494, -0.386, k)), Vector3(x * 1.04, 0.017 - 0.008 * k - (0.030 if i == 1 else 0.018), lerpf(-0.496, -0.384, k)), 0.0066, CREME)
		# bigode de dragão
		f.cordao([Vector3(lado * 0.030, 0.034, -0.492), Vector3(lado * 0.058, 0.040, -0.496), Vector3(lado * 0.080, 0.028, -0.470), Vector3(lado * 0.088, 0.004, -0.430), Vector3(lado * 0.098, -0.004, -0.396), Vector3(lado * 0.112, 0.008, -0.372)],
			Vector3(0.1, 1.0, 0.2), 0.0056, AMARELO, 0.35)
	# crista da nuca até a válvula
	for i in 6:
		var k := i / 5.0
		var alto: float = [0.088, 0.066, 0.052, 0.046, 0.045, 0.046][i]
		var z := lerpf(-0.300, -0.132, k)
		f.espinho(Vector3(0, alto - 0.006, z), Vector3(0, alto + lerpf(0.030, 0.018, k), z + 0.022), 0.0100, COBRE)
	# apoio da mão esquerda e mangueira
	f.macio([Vector3(-0.300, -0.030, 0.006), Vector3(-0.292, -0.062, 0.012), Vector3(-0.222, -0.066, 0.012), Vector3(-0.212, -0.026, 0.006)], 0.0, 0.021, 0.008, GRAFITE)
	f.cordao([Vector3(-0.020, -0.004, -0.084), Vector3(-0.046, -0.010, -0.086), Vector3(-0.060, -0.030, -0.108), Vector3(-0.056, -0.048, -0.144), Vector3(-0.036, -0.050, -0.176), Vector3(-0.012, -0.030, -0.196)],
		Vector3(0.3, 1.0, 0.2), 0.0105, GRAFITE)
	# rabo enrolado do lado direito, com ponta de lança
	var rabo: Array = [Vector3(0.024, -0.030, -0.070), Vector3(0.056, -0.052, -0.030), Vector3(0.078, -0.056, 0.040), Vector3(0.084, -0.046, 0.090), Vector3(0.082, -0.022, 0.126), Vector3(0.078, 0.008, 0.138)]
	f.cordao(rabo, Vector3(1.0, 0.1, 0.1), 0.0155, VERMELHO, 0.42)
	f.espinho(Vector3(0.079, 0.002, 0.137), Vector3(0.074, 0.044, 0.130), 0.0160, AMARELO)
	return f.fechar()


static func _malha_queixo() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(Basis.IDENTITY, -EIXO_QUEIXO)
	f.casco([
		[-0.488, 0.014, -0.022, -0.010], [-0.480, 0.026, -0.030, -0.006], [-0.450, 0.031, -0.035, -0.006], [-0.400, 0.034, -0.040, -0.008],
		[-0.350, 0.040, -0.044, -0.008], [-0.310, 0.038, -0.042, -0.010], [-0.288, 0.024, -0.032, -0.014],
	], 0.70, [COBRE, VERMELHO, CREME], "", 14)
	for lado: float in [-1.0, 1.0]:
		for i in 5:
			var k := i / 4.0
			var x := lado * lerpf(0.020, 0.033, k)
			f.espinho(Vector3(x, -0.010, lerpf(-0.476, -0.382, k)), Vector3(x * 1.05, -0.010 + (0.026 if i == 0 else 0.016), lerpf(-0.478, -0.380, k)), 0.0060, CREME)
	# barbicha
	for i in 3:
		f.espinho(Vector3(0, -0.036 - 0.002 * i, -0.462 + i * 0.034), Vector3(0, -0.066 + 0.004 * i, -0.440 + i * 0.036), 0.0075, COBRE)
	return f.fechar()


static func _malha_olhos() -> ArrayMesh:
	var f := FormaArma.new()
	for lado: float in [-1.0, 1.0]:
		f.bola(Vector3(lado * OLHO.x, 0, 0), 0.0235, AMARELO, 12, 8)
		f.mover = Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3(0.30, 0.86, 0.5)), Vector3(lado * (OLHO.x + 0.004), 0.0045, -0.0140))
		f.bola(Vector3.ZERO, 0.0192, ESCURO, 8, 6)
		f.mover = Transform3D.IDENTITY
		f.bola(Vector3(lado * OLHO.x - 0.007, 0.0120, -0.0182), 0.0046, CREME, 6, 4)
	return f.fechar()


## Asa de morcego: três dedos e a pele entre eles. Aberta para o lado, com a origem no ombro.
static func _malha_asa(lado: float) -> ArrayMesh:
	var f := FormaArma.new()
	var ombro := Vector3(0, 0, 0)
	var punho := Vector3(0.062, 0.070, 0.012)
	var pontas: Array[Vector3] = [Vector3(0.150, 0.098, 0.030), Vector3(0.146, 0.036, 0.040), Vector3(0.104, -0.012, 0.042), Vector3(0.036, -0.022, 0.030)]
	var m := func(v: Vector3) -> Vector3: return Vector3(v.x * lado, v.y, v.z)
	f.cordao([m.call(ombro), m.call(Vector3(0.028, 0.046, 0.002)), m.call(punho)], Vector3(0, 0.1, 1), 0.0088, VERMELHO, 0.8)
	for i in 3:
		f.cordao([m.call(punho), m.call(punho.lerp(pontas[i], 0.55) + Vector3(0.004, 0.008, 0.0)), m.call(pontas[i])], Vector3(0, 0.1, 1), 0.0060, VERMELHO, 0.4)
	f.espinho(m.call(punho), m.call(punho + Vector3(0.002, 0.030, -0.008)), 0.0062, AMARELO)
	# pele com a beirada em arcos, dos dois lados
	var borda: Array[Vector3] = [pontas[0]]
	for i in 3:
		borda.append(pontas[i].lerp(pontas[i + 1], 0.5).lerp(punho, 0.26))
		borda.append(pontas[i + 1])
	borda.append(ombro)
	for face: float in [-1.0, 1.0]:
		var n := Vector3(-0.15 * lado, 0.25, 1.0).normalized() * face
		for i in borda.size() - 1:
			f.tri([m.call(punho) + n * 0.0012, m.call(borda[i]) + n * 0.0012, m.call(borda[i + 1]) + n * 0.0012], [n, n, n], COBRE)
	return f.fechar()
