class_name ModeloFibraLaserTurbo
extends ModeloFibraLaser
## Fibra Laser no 2º turbo: a Serra de Luz. O carretel vira um disco de serra com dentes de luz e
## enrola três fibras (rosa, amarela e ciano), que chegam trançadas na caneta e se juntam num cristal
## preso por garras. Cortando, a serra dispara e o cristal roda; no "Corte Real" (G) as garras abrem.

## Nesta paleta três linhas mudam de cor.
const PEROLA := LILAS
const AMARELA := BRANCO
const CIANO := CREME
const CRISTAL := Vector3(0, 0.009, -0.262)
const PONTA_CRISTAL := Vector3(0, 0.009, -0.334)
const TONS_SERRA := """
	vec3(0.55, 0.28, 0.06), vec3(0.86, 0.50, 0.08), vec3(1.0, 0.75, 0.20), vec3(1.0, 0.90, 0.48), vec3(1.0, 1.0, 0.88),
	vec3(0.45, 0.38, 0.62), vec3(0.69, 0.63, 0.83), vec3(0.93, 0.90, 0.99), vec3(0.98, 0.97, 1.0), vec3(1.0, 1.0, 1.0),
	vec3(0.14, 0.05, 0.30), vec3(0.24, 0.10, 0.46), vec3(0.37, 0.18, 0.64), vec3(0.54, 0.33, 0.83), vec3(0.82, 0.68, 1.0),
	vec3(0.58, 0.03, 0.34), vec3(0.86, 0.08, 0.50), vec3(1.0, 0.26, 0.64), vec3(1.0, 0.56, 0.80), vec3(1.0, 0.93, 0.98),
	vec3(0.72, 0.42, 0.02), vec3(0.95, 0.66, 0.06), vec3(1.0, 0.88, 0.26), vec3(1.0, 0.96, 0.60), vec3(1.0, 1.0, 0.92),
	vec3(0.02, 0.36, 0.56), vec3(0.06, 0.62, 0.82), vec3(0.24, 0.88, 1.0), vec3(0.64, 0.97, 1.0), vec3(1.0, 1.0, 1.0),
	vec3(0.05, 0.03, 0.10), vec3(0.09, 0.06, 0.16), vec3(0.15, 0.10, 0.24), vec3(0.24, 0.17, 0.35), vec3(0.40, 0.32, 0.55),
	vec3(0.92, 0.10, 0.52), vec3(1.0, 0.24, 0.64), vec3(1.0, 0.48, 0.78), vec3(1.0, 0.80, 0.92), vec3(1.0, 1.0, 1.0)
"""
const PINTURA_SERRA := """claridade = 0.80;
	float liga = max(sinal, 0.0);
	if (tipo >= 3 && tipo <= 5) {
		float corre = step(0.55, fract(atan(p.y, p.x) * 0.9549 + p.z * 60.0));
		cor = mix(cor, cor_de(tipo, 0.62 + corre * 0.30), liga * 0.9);
		cor = mix(cor, vec3(1.0, 0.30 + corre * 0.25, 0.03), smoothstep(0.55, 1.0, medidor) * 0.7);
		claridade = mix(0.95, 1.15, max(liga, febre));
	}
	if (tipo == 7) {
		float longe = length(p.xy);
		if (longe < 0.045) {
			// cristal: cada faceta com a cor de uma fibra, clareando para a ponta
			float faceta = floor(fract(atan(p.y, p.x) / 6.28318 + 0.0833) * 6.0);
			int fibra = 3 + int(mod(faceta, 3.0));
			cor = cor_de(fibra, 0.62 + 0.30 * step(0.5, fract(p.z * 14.0 - TIME * (0.4 + 2.0 * liga))));
			cor = mix(cor, vec3(1.0), max(0.30 * tom.x, liga * 0.45));
		} else {
			// dentes: a luz corre em volta
			float volta = fract(atan(p.y, p.x) / 6.28318 * 2.0 - TIME * (0.25 + liga));
			cor = mix(cor_de(7, 0.45), cor_de(7, 0.90), smoothstep(0.55, 1.0, volta));
			cor = mix(cor, vec3(1.0, 0.85, 0.30), febre * step(0.5, volta) * 0.8);
		}
		if (sinal < -0.5) cor = mix(cor_de(2, 0.2), cor_de(7, 0.2), step(0.7, fract(TIME * 3.0)));
		claridade = 1.15;
	}
	cor = mix(cor, cor_de(6, 0.4), g.b);
	cor = mix(cor, cor_de(4, 0.7), g.g);
	cor = mix(cor, cor_de(3, 0.7), g.r);"""

var _garras: Array[MeshInstance3D] = []
var _cristal: MeshInstance3D
var _abre := 0.0


func _acrescentar() -> void:
	_cristal = _parte("Cristal")
	_cristal.position = CRISTAL
	for i in 3:
		_garras.append(_parte("Garra", "Garra%d" % i))
		var ang := PI * 0.5 + TAU * i / 3.0
		_garras[i].position = Vector3(cos(ang) * 0.026, PONTA.y + sin(ang) * 0.026, -0.222)
	_mexer(0.0)


func _nome() -> String:
	return "FibraLaserTurbo"


func _cores_do_fio() -> Array[Color]:
	return [ROSA, Color("#FFD23C"), Color("#37DCFF")]


func _receita() -> Dictionary:
	var r := super()
	r["tons"] = TONS_SERRA
	r["pintura"] = PINTURA_SERRA
	return r


func _fazer_malhas() -> Dictionary:
	return {"Caneta": _malha_emissor(), "Cristal": _malha_cristal(), "Garra": _malha_garra(),
		"Punho": _malha_punho_serra(), "Carretel": _malha_serra()}


func boca() -> Vector3:
	return PONTA_CRISTAL


func atualizar(delta: float, calor: float, travado: bool, corta: bool) -> void:
	super(delta, calor, travado, corta)
	rotor.rotation.z += delta * (1.2 + _giro * 0.8)
	_cristal.rotation.z -= delta * (0.8 + _giro * 0.6)
	_mexer(delta)


func _mexer(delta: float) -> void:
	var alvo := maxf(febre, 0.35 if ligado else 0.0)
	_abre = lerpf(_abre, alvo, 1.0 - exp(-10.0 * delta))
	for i in 3:
		_garras[i].basis = Basis(Vector3.BACK, TAU * i / 3.0) * Basis(Vector3.RIGHT, 0.52 * _abre)


func posar_tiro(sim: bool) -> void:
	super(sim)
	_abre = 0.35 if sim else 0.0
	_mexer(0.0)


func acender(quanto: float) -> void:
	super(quanto)
	if _garras.size() == 3:
		_abre = maxf(_abre, quanto)
		_mexer(0.0)


# ------------------------------------------------------------------ malhas
static func _malha_emissor() -> ArrayMesh:
	var f := FormaArma.new()
	var y := PONTA.y
	f.torno(y, [[0.050, 0.0], [0.050, 0.0260], [0.044, 0.0340], [0.032, 0.0375], [-0.110, 0.0375]], PEROLA, 18)
	f.torno(y, [[-0.106, 0.0370], [-0.108, 0.0430], [-0.116, 0.0445], [-0.132, 0.0430], [-0.138, 0.0350]], AMARELO, 18)
	# gomos escuros antes das garras
	for i in 3:
		var z := -0.136 - i * 0.022
		f.torno(y, [[z, 0.0300], [z - 0.003, 0.0375 - i * 0.002], [z - 0.013, 0.0370 - i * 0.002], [z - 0.017, 0.0290]], ROXO, 18)
		f.torno(y, [[z - 0.015, 0.0305], [z - 0.023, 0.0305]], [FIBRA, CIANO, AMARELA][i], 14)
	f.torno(y, [[-0.200, 0.0300], [-0.203, 0.0360], [-0.220, 0.0360], [-0.228, 0.0300], [-0.230, 0.0]], AMARELO, 18)
	# as três fibras correm em relevo pelo corpo
	for i in 3:
		var x := (i - 1) * 0.0135
		var alto := y + 0.0375 * cos(asin(x / 0.0375)) - 0.001
		f.cordao([Vector3(x, alto - 0.008, 0.046), Vector3(x, alto, 0.030), Vector3(x, alto, -0.050), Vector3(x, alto, -0.104)], Vector3.UP, 0.0050, [FIBRA, AMARELA, CIANO][i])
	f.macio([Vector3(0.012, y + 0.026, 0.004), Vector3(0.012, y + 0.0455, 0.005), Vector3(-0.006, y + 0.0455, 0.005), Vector3(-0.006, y + 0.026, 0.004)], 0.0, 0.0240, 0.004, AMARELO, "", 1)
	for lado: float in [-1.0, 1.0]:
		f.macio([Vector3(-0.092, y, 0.004), Vector3(-0.078, y + 0.0165, 0.004), Vector3(-0.020, y + 0.0165, 0.004), Vector3(-0.006, y, 0.004), Vector3(-0.020, y - 0.0165, 0.004), Vector3(-0.078, y - 0.0165, 0.004)],
			lado * 0.0345, 0.0062, 0.003, ROXO, "", 1)
	f.torno(y, [[0.074, 0.0], [0.074, 0.0145], [0.070, 0.0185], [0.054, 0.0190], [0.048, 0.0230]], AMARELO, 12)
	return f.fechar()


## Cristal de seis faces: curto atrás, comprido na frente.
static func _malha_cristal() -> ArrayMesh:
	var f := FormaArma.new()
	f.prisma(0.0, [[0.042, 0.0], [0.016, 0.0240], [-0.016, 0.0265], [-0.072, 0.0]], LUZ, 6)
	return f.fechar()


## Garra que nasce na dobradiça (origem) e abraça o cristal, com a ponta virada para dentro.
static func _malha_garra() -> ArrayMesh:
	var f := FormaArma.new()
	f.macio([Vector3(0.012, -0.004, 0.004), Vector3(0.010, 0.012, 0.006), Vector3(-0.030, 0.0165, 0.010), Vector3(-0.062, 0.0060, 0.008), Vector3(-0.080, -0.0130, 0.002),
		Vector3(-0.056, -0.0030, 0.006), Vector3(-0.028, 0.0055, 0.008), Vector3(-0.004, 0.0020, 0.004)], 0.0, 0.0085, 0.004, AMARELO, "", 1)
	f.macio([Vector3(0.004, 0.006, 0.003), Vector3(0.002, 0.0165, 0.004), Vector3(-0.022, 0.0195, 0.004), Vector3(-0.026, 0.012, 0.003)], 0.0, 0.0110, 0.003, ROXO, "", 1)
	return f.fechar()


static func _malha_punho_serra() -> ArrayMesh:
	var f := FormaArma.new()
	_concha(f, 0.0580, 0.0800, -0.076, 0.072, 142.0, PEROLA, ROXO)
	_concha(f, 0.0600, 0.0840, 0.056, 0.071, 130.0, AMARELO, ROXO)
	_concha(f, 0.0600, 0.0840, -0.075, -0.060, 130.0, AMARELO, ROXO)
	for i in 3:
		_concha(f, 0.0600, 0.0822, 0.040 - i * 0.011, 0.047 - i * 0.011, 134.0, [FIBRA, AMARELA, CIANO][i], ROXO)
	for lado: float in [-1.0, 1.0]:
		_almofada(f, lado * 92.0, 0.0800, 0.030, 0.026, 0.0070, ROXO)
		_almofada(f, lado * 92.0, 0.0800, 0.030, 0.026, 0.0075, ROXO, [0.0, 0.5, 0.5, 1.0] if lado < 0.0 else [0.5, 0.5, 1.0, 1.0])
	f.torno(0.0, [[CARRETEL + 0.006, 0.0], [CARRETEL + 0.006, 0.0640], [CARRETEL + 0.001, 0.0690], [CARRETEL - 0.010, 0.0690], [CARRETEL - 0.030, 0.058]], ROXO, 20)
	_guarda(f)
	f.mover = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(SAIDA_CABO.x, 0, SAIDA_CABO.z))
	f.torno(0.0, [[-0.040, 0.0165], [-0.058, 0.0165], [-0.060, 0.0200], [-0.070, 0.0190], [-0.074, 0.0135], [-0.074, 0.0]], AMARELO, 10)
	f.mover = Transform3D.IDENTITY
	return f.fechar()


## Proteção da serra: meia-lua dourada atrás do disco (o lado do cotovelo), presa em dois pés.
static func _guarda(f: FormaArma) -> void:
	const PASSOS := 10
	var z0 := CARRETEL + 0.030
	var z1 := CARRETEL + 0.052
	for i in PASSOS:
		var a := lerpf(PI * 1.08, PI * 1.92, float(i) / PASSOS)
		var b := lerpf(PI * 1.08, PI * 1.92, float(i + 1) / PASSOS)
		var da := Vector3(cos(a), sin(a), 0)
		var db := Vector3(cos(b), sin(b), 0)
		var corte := [[0.0700, z1, Vector2(0, 1)], [0.0930, z1, Vector2(0.4, 1)], [0.0970, z1 - 0.004, Vector2(1, 0.4)], [0.0970, z0, Vector2(1, 0)], [0.0930, z0 - 0.003, Vector2(0.4, -1)]]
		for k in 4:
			var p: Array = corte[k]
			var q: Array = corte[k + 1]
			var np: Vector2 = (p[2] as Vector2).normalized()
			var nq: Vector2 = (q[2] as Vector2).normalized()
			f.quad([da * p[0] + Vector3.BACK * p[1], db * p[0] + Vector3.BACK * p[1], db * q[0] + Vector3.BACK * q[1], da * q[0] + Vector3.BACK * q[1]],
				[da * np.x + Vector3.BACK * np.y, db * np.x + Vector3.BACK * np.y, db * nq.x + Vector3.BACK * nq.y, da * nq.x + Vector3.BACK * nq.y], AMARELO)
		# por dentro
		f.quad([da * 0.0700 + Vector3.BACK * z1, db * 0.0700 + Vector3.BACK * z1, db * 0.0930 + Vector3.BACK * (z0 - 0.003), da * 0.0930 + Vector3.BACK * (z0 - 0.003)],
			[Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], ROXO)
	for ang: float in [PI * 1.16, PI * 1.84]:
		f.mover = Transform3D(Basis(Vector3.BACK, ang), Vector3(cos(ang), sin(ang), 0) * 0.0860)
		_bloco(f, Vector3(0, 0, CARRETEL + 0.012), Vector3(0.0085, 0.0130, 0.0260), 0.003, AMARELO)
	f.mover = Transform3D.IDENTITY


## Disco de serra: fibras das três cores embaixo, prato branco e dentes de luz inclinados.
static func _malha_serra() -> ArrayMesh:
	const DENTES := 14
	var f := FormaArma.new()
	_voltas(f, [FIBRA, AMARELA, CIANO])
	f.torno(0.0, [[0.0440, 0.0300], [0.0465, 0.0380], [0.0465, 0.0560], [0.0440, 0.0640], [0.0390, 0.0640], [0.0365, 0.0560]], PEROLA, 22)
	f.torno(0.0, [[0.0470, 0.0420], [0.0480, 0.0440], [0.0480, 0.0500], [0.0470, 0.0520]], FIBRA, 22)
	for i in DENTES:
		var a := TAU * i / DENTES
		var passo := TAU / DENTES
		var base0 := Vector3(cos(a), sin(a), 0) * 0.0620
		var base1 := Vector3(cos(a + passo), sin(a + passo), 0) * 0.0620
		var ponta := Vector3(cos(a + passo * 1.02), sin(a + passo * 1.02), 0) * 0.0850
		for lado: float in [-1.0, 1.0]:
			var n := Vector3(0, 0, lado)
			var z := Vector3(0, 0, 0.0415 + lado * 0.0032)
			var zp := Vector3(0, 0, 0.0415 + lado * 0.0010)
			f.tri([base0 + z, base1 + z, ponta + zp], [n, n, n], LUZ)
		var fora := (base0.normalized() + ponta.normalized()).normalized()
		var h := Vector3(0, 0, 0.0032)
		var meio := Vector3(0, 0, 0.0415)
		f.quad([base0 + meio - h, base0 + meio + h, ponta + meio + h * 0.3, ponta + meio - h * 0.3], [fora, fora, fora, fora], LUZ)
		var tras := base1.cross(Vector3.BACK).normalized() * -1.0
		f.quad([base1 + meio - h, base1 + meio + h, ponta + meio + h * 0.3, ponta + meio - h * 0.3], [tras, tras, tras, tras], LUZ)
	# cubo dourado com três parafusos
	f.torno(0.0, [[0.0330, 0.0], [0.0330, 0.0340]], ESCURO, 14)
	f.torno(0.0, [[0.0590, 0.0], [0.0590, 0.0150], [0.0570, 0.0190], [0.0490, 0.0210], [0.0440, 0.0310]], AMARELO, 14)
	f.torno(0.0, [[0.0605, 0.0], [0.0605, 0.0080], [0.0590, 0.0090]], FIBRA, 10)
	for i in 3:
		f.mover = Transform3D(Basis(Vector3.BACK, TAU * i / 3.0), Vector3.ZERO)
		_bloco(f, Vector3(0.0340, 0, 0.0455), Vector3(0.0140, 0.0050, 0.0036), 0.002, ROXO)
	f.mover = Transform3D.IDENTITY
	return f.fechar()
