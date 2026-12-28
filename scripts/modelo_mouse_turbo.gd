class_name ModeloMouseTurbo
extends ModeloMouseBumerangue
## Mouse Bumerangue do 2º turbo: o mouse virou rato. O casco escuro ganha focinho, dentes de ouro,
## bigode e orelhas; os botões e a rodinha continuam nas costas dele e o fio sai de trás, como rabo.
## As orelhas mexem sozinhas, abaixam no voo e levantam na pegada. O neon dos vãos corre em volta e
## dispara no "Selecionar Tudo" (G).

const SAIDA_RABO := Vector3(0.0, -0.016, 0.139)
const ORELHA := Vector3(0.056, 0.036, 0.046)
const OLHO := Vector3(0.0560, 0.004, -0.0880)
const FOCINHO := Vector3(0.0, -0.012, -0.150)
const TONS_RATO := """
	vec3(0.09, 0.05, 0.22), vec3(0.17, 0.10, 0.38), vec3(0.29, 0.18, 0.58), vec3(0.46, 0.33, 0.80), vec3(0.86, 0.78, 1.0),
	vec3(0.50, 0.07, 0.40), vec3(0.78, 0.17, 0.55), vec3(1.0, 0.36, 0.68), vec3(1.0, 0.62, 0.82), vec3(1.0, 0.94, 0.97),
	vec3(0.04, 0.30, 0.50), vec3(0.09, 0.53, 0.72), vec3(0.28, 0.84, 0.95), vec3(0.64, 0.97, 1.0), vec3(1.0, 1.0, 1.0),
	vec3(0.56, 0.22, 0.44), vec3(0.78, 0.38, 0.58), vec3(0.96, 0.58, 0.74), vec3(1.0, 0.77, 0.87), vec3(1.0, 1.0, 1.0),
	vec3(0.06, 0.04, 0.14), vec3(0.10, 0.07, 0.22), vec3(0.16, 0.11, 0.32), vec3(0.24, 0.17, 0.44), vec3(0.40, 0.32, 0.62),
	vec3(0.04, 0.03, 0.08), vec3(0.07, 0.05, 0.12), vec3(0.11, 0.08, 0.17), vec3(0.16, 0.12, 0.23), vec3(0.30, 0.25, 0.40),
	vec3(0.40, 0.95, 1.0), vec3(0.40, 0.95, 1.0), vec3(0.40, 0.95, 1.0), vec3(0.40, 0.95, 1.0), vec3(0.40, 0.95, 1.0),
	vec3(0.60, 0.30, 0.05), vec3(0.88, 0.52, 0.08), vec3(1.0, 0.77, 0.20), vec3(1.0, 0.91, 0.50), vec3(1.0, 1.0, 0.88)
"""
const PINTURA_RATO := """claridade = 0.80;
	// neon que corre em volta do casco; no G ele dispara e clareia
	float corre = fract(atan(p.x, -p.z) * 0.318 + p.y * 3.0 - TIME * mix(0.35, 1.8, febre));
	vec3 neon = mix(rgb(0.30, 0.93, 1.0), rgb(1.0, 0.38, 0.76), step(0.5, corre));
	neon = mix(neon, rgb(1.0, 0.96, 0.62), step(0.93, corre));
	if (gravada > 0.5 && tipo < 2) {
		cor = mix(cor, neon, g.r * float(tipo == 0));
		acesa = g.r * float(tipo == 0);
		cor = mix(cor, cor_de(5, t), g.b);
		cor = mix(cor, vec3(1.0), g.g);
		claridade = mix(claridade, 1.0, max(g.r, g.g));
	}
	if (tipo == 6) {
		cor = neon;
		claridade = 1.0;
		acesa = 1.0;
	}
	if (tipo == 2) {
		claridade = 0.95;
		acesa = 0.6;
	}
	"""

var _orelhas: Array[Node3D] = []
var _baixa := 0.0
var _tique := [0.0, 0.0]
var _proximo := 1.0
## No ar as orelhas deitam para trás.
var voando := false


static func criar() -> ModeloMouseBumerangue:
	return ModeloMouseTurbo.new()


func _nome() -> String:
	return "MouseTurbo"


func _montar_partes() -> void:
	super()
	for lado: float in [-1.0, 1.0]:
		var o := _parte("OrelhaE" if lado < 0.0 else "OrelhaD")
		o.position = ORELHA * Vector3(lado, 1, 1)
		_orelhas.append(o)
	_por_orelhas()


func _receita() -> Dictionary:
	return {"tons": TONS_RATO, "lustram": 4, "fosco": ESCURO, "pintura": PINTURA_RATO, "faces": "NORMAL.y * 1.4",
		"gravura": preload("res://dados/armas_tex/mouse_turbo.png")}


func _fazer_malhas() -> Dictionary:
	var m := super()
	m["Casco"] = _malha_rato()
	m["BotaoE"] = _botao_neon(-1.0)
	m["BotaoD"] = _botao_neon(1.0)
	m["Laco"] = _malha_rabo()
	m["OrelhaE"] = _malha_orelha(-1.0)
	m["OrelhaD"] = _malha_orelha(1.0)
	return m


func saida() -> Vector3:
	return SAIDA_RABO


func rumo_do_fio() -> Vector3:
	return Vector3.BACK


func clicar(qual: int) -> void:
	super(qual)
	_tique[qual] = 1.0


func disparar() -> void:
	clicar(0)


func _process(dt: float) -> void:
	super(dt)
	if febre > 0.0:
		_gira = maxf(_gira, 1.0)
	_proximo -= dt
	if _proximo <= 0.0:
		_proximo = randf_range(1.2, 4.0)
		_tique[randi() % 2] = 1.0
	_baixa = move_toward(_baixa, 1.0 if voando else 0.0, dt * (9.0 if voando else 4.0))
	for i in 2:
		_tique[i] = maxf(_tique[i] - dt * 3.2, 0.0)
	_por_orelhas()


func _por_orelhas() -> void:
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var treme: float = sin(_tique[i] * TAU * 1.5) * _tique[i] * 0.30
		_orelhas[i].rotation = Vector3(-0.30 - 0.95 * _baixa, lado * (0.18 + treme), -lado * (0.42 + treme * 0.5))


# ------------------------------------------------------------------ malhas
static func _botao_neon(lado: float) -> ArrayMesh:
	var f := FormaArma.new()
	_placa(f, _contorno_botao(lado), 0.0055, 0.0095, 0.0040, BOTAO, LUZ, DOBRA)
	return f.fechar()


static func _malha_rato() -> ArrayMesh:
	var f := FormaArma.new()
	_casco(f)
	_vao_da_roda(f)
	_saida_do_fio(f, 1.0)
	_embaixo(f)
	# friso de neon no lugar da emenda
	f.pele([_anel_casco(0.0200, 1.004), _anel_casco(0.0240, 1.004)], [LUZ], Vector3.ZERO)
	_cara(f)
	# patas da frente e de trás, com os dedinhos para fora
	for q: Array in [[Vector3(0.050, -0.046, -0.084), 0.35], [Vector3(0.062, -0.046, 0.066), 1.0]]:
		for lado: float in [-1.0, 1.0]:
			var pe: Vector3 = q[0] * Vector3(lado, 1, 1)
			f.mover = Transform3D(Basis(Vector3.UP, -lado * float(q[1])) * Basis.from_scale(Vector3(1.0, 0.55, 1.25)), pe)
			f.bola(Vector3.ZERO, 0.0155, CABO, 7, 4)
			for d in 3:
				f.bola(Vector3((d - 1) * 0.0100, -0.002, -0.0145 + absf(d - 1) * 0.0025), 0.0062, CABO, 5, 3)
	f.mover = Transform3D.IDENTITY
	return f.fechar()


static func _cara(f: FormaArma) -> void:
	# focinho gordo que nasce da parede da frente, com a barriguinha clara das bochechas
	f.casco([[FOCINHO.z - 0.004, 0.010, -0.018, 0.000], [FOCINHO.z + 0.003, 0.0185, -0.026, 0.006], [FOCINHO.z + 0.016, 0.0260, -0.032, 0.0095],
		[FOCINHO.z + 0.034, 0.0350, -0.037, 0.0100], [FOCINHO.z + 0.056, 0.0430, -0.041, 0.0080]], 0.85, [CASCO, CASCO, CASCO], "", 14)
	for lado: float in [-1.0, 1.0]:
		f.bola(Vector3(lado * 0.0150, -0.0210, FOCINHO.z + 0.0060), 0.0165, CABO, 9, 5)
		# bigode de neon, três fios de cada lado
		for i in 3:
			var alto := 0.010 - i * 0.012
			f.cordao([Vector3(lado * 0.022, -0.020 + alto * 0.35, FOCINHO.z + 0.002), Vector3(lado * 0.056, -0.018 + alto, FOCINHO.z - 0.010 + i * 0.004),
				Vector3(lado * 0.086, -0.024 + alto * 1.9, FOCINHO.z + 0.006 + i * 0.008)], Vector3(0.1, 1.0, 0.2), 0.0021, LUZ, 0.4)
		# dentões de ouro
		f.mover = Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, -0.030, FOCINHO.z + 0.006))
		f.macio([Vector3(-0.0045, 0.006, 0.0), Vector3(-0.0045, -0.026, 0.003), Vector3(0.0035, -0.026, 0.002), Vector3(0.0035, 0.006, 0.0)], lado * 0.0073, 0.0066, 0.0025, ENFEITE)
		f.mover = Transform3D.IDENTITY
		_olho(f, lado)
	f.bola(FOCINHO + Vector3(0, 0.0045, -0.0040), 0.0125, BOTAO, 8, 5)


## Olho bravo: globo claro no canto da frente, pupila em fenda e a pálpebra caindo para dentro.
static func _olho(f: FormaArma, lado: float) -> void:
	var c := OLHO * Vector3(lado, 1, 1)
	var olha := Vector3(lado * 0.50, 0.24, -0.84).normalized()
	f.bola(c, 0.0230, RODA, 10, 7)
	var base := Basis.looking_at(olha, Vector3.UP)
	f.mover = Transform3D(base * Basis.from_scale(Vector3(0.42, 0.92, 0.36)), c + olha * 0.0178)
	f.bola(Vector3.ZERO, 0.0165, ESCURO, 8, 6)
	f.mover = Transform3D(base, c + olha * 0.0228)
	f.bola(Vector3(-0.0045, 0.0070, 0.0), 0.0036, CABO, 6, 4)
	# pálpebra: meia casca inclinada, mais baixa do lado do focinho
	f.mover = Transform3D(Basis(olha, lado * 0.42) * Basis(base.x, 0.62), c)
	f.bola(Vector3.ZERO, 0.0250, CASCO, 10, 8, 4)
	f.mover = Transform3D.IDENTITY


## Orelha redonda e grossa, rosa por dentro. A origem é a raiz; aberta para cima, virada para a frente.
static func _malha_orelha(lado: float) -> ArrayMesh:
	var f := FormaArma.new()
	var meio := Vector3(lado * 0.012, 0.040, 0.0)
	f.mover = Transform3D(Basis.from_scale(Vector3(1.0, 1.06, 1.0)), meio)
	f.torno(0.0, [[0.0075, 0.0], [0.0085, 0.022], [0.0060, 0.037], [0.0, 0.0425], [-0.0055, 0.0405], [-0.0070, 0.0345], [-0.0035, 0.0300]], CASCO, 16)
	f.torno(0.0, [[-0.0035, 0.0300], [0.0005, 0.018], [0.0010, 0.0]], CABO, 16)
	# mordida de briga na beirada de uma delas
	if lado > 0.0:
		f.torno(0.0, [[-0.0078, 0.0335], [-0.0078, 0.0370]], ENFEITE, 16)
	f.mover = Transform3D.IDENTITY
	f.bola(Vector3(lado * 0.004, 0.004, 0.001), 0.0145, CASCO, 8, 4)
	return f.fechar()


## O rabo enrolado para o lado (menu de armas e loja).
static func _malha_rabo() -> ArrayMesh:
	var f := FormaArma.new()
	var c := Curve3D.new()
	c.bake_interval = 0.014
	c.add_point(SAIDA_RABO, Vector3.ZERO, Vector3(0, 0, 0.045))
	c.add_point(SAIDA_RABO + Vector3(0.062, 0.008, 0.060), Vector3(-0.030, 0, 0.020), Vector3(0.030, 0.004, -0.020))
	c.add_point(SAIDA_RABO + Vector3(0.110, 0.034, 0.010), Vector3(-0.004, -0.020, 0.018), Vector3(0.004, 0.022, -0.016))
	c.add_point(SAIDA_RABO + Vector3(0.092, 0.078, 0.000), Vector3(0.018, -0.006, -0.004), Vector3(-0.012, 0.004, 0.004))
	f.cordao(Array(c.get_baked_points()), Vector3(0.2, 1.0, 0.3), 0.0085, CABO, 0.35)
	return f.fechar()
