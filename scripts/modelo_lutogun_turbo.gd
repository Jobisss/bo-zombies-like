class_name ModeloLutogunTurbo
extends ModeloTurbo
## LutoGun do 2º turbo: um caixão que atira. O fantasminha sai pela ponta e cospe as balas; as tampas
## batem a cada tiro. No Último Adeus (G) elas abrem como asas, com as almas brilhando no forro.
## Duas velas em cima e uma lápide de soleira. O nome de quem morreu aparece nas tampas e na lápide.
## 7 malhas (corpo, fantasma, duas tampas, duas chamas), um material só.

const BOCA := Vector3(0, -0.003, -0.352)
const EIXO_FANTASMA := Vector3(0, -0.003, -0.226)
## Dobradiça de cada tampa (linha ao longo de Z, em cima) e quanto abre no G.
const DOBRADICA := Vector3(0.031, 0.056, 0)
const ABERTA := 2.15
const VELA := Vector3(0.017, 0.0, 0.012)
const TOPO_VELA := 0.0915

enum { LACA, ROSA, OSSO, ESCURO, PEDRA, ALMA, CHAMA }
## Caixão visto de lado: (z, y, raio). Igual ao de ferramentas/gerar_textura_lutogun_turbo.py.
const CAIXAO := [
	Vector3(-0.235, -0.036, 0.008), Vector3(-0.235, 0.030, 0.008), Vector3(0.030, 0.062, 0.012),
	Vector3(0.125, 0.036, 0.010), Vector3(0.125, -0.046, 0.010), Vector3(0.030, -0.066, 0.012),
]
## Pedaços da textura: [z frente, z trás, y baixo, y cima, u0, v0, u1, v1]
const REGIOES := {
	"tampa": [-0.245, 0.135, -0.075, 0.070, 0.0, 0.0, 1.0, 390.0 / 1024.0],
	"tampa_d": [-0.245, 0.135, -0.075, 0.070, 0.0, 394.0 / 1024.0, 1.0, 784.0 / 1024.0],
	"dentro": [-0.245, 0.135, -0.075, 0.070, 0.0, 790.0 / 1024.0, 610.0 / 1024.0, 1022.0 / 1024.0],
	"lapide": [-0.045, 0.045, -0.075, 0.045, 640.0 / 1024.0, 790.0 / 1024.0, 814.0 / 1024.0, 1022.0 / 1024.0],
}

const TONS := """
	vec3(0.12, 0.06, 0.20), vec3(0.20, 0.11, 0.33), vec3(0.31, 0.18, 0.50), vec3(0.48, 0.32, 0.70), vec3(0.84, 0.74, 1.0),
	vec3(0.40, 0.09, 0.27), vec3(0.62, 0.16, 0.40), vec3(0.87, 0.30, 0.55), vec3(0.98, 0.52, 0.69), vec3(1.0, 0.83, 0.90),
	vec3(0.52, 0.45, 0.56), vec3(0.74, 0.67, 0.69), vec3(0.93, 0.88, 0.80), vec3(1.0, 0.97, 0.89), vec3(1.0, 1.0, 0.98),
	vec3(0.07, 0.05, 0.12), vec3(0.12, 0.09, 0.19), vec3(0.19, 0.15, 0.29), vec3(0.31, 0.26, 0.44), vec3(0.62, 0.55, 0.80),
	vec3(0.33, 0.31, 0.42), vec3(0.48, 0.46, 0.57), vec3(0.65, 0.63, 0.73), vec3(0.81, 0.80, 0.88), vec3(0.97, 0.97, 1.0),
	vec3(0.60, 0.50, 0.90), vec3(0.74, 0.65, 0.98), vec3(0.88, 0.82, 1.0), vec3(0.96, 0.94, 1.0), vec3(1.0, 1.0, 1.0),
	vec3(1.0, 0.42, 0.12), vec3(1.0, 0.58, 0.14), vec3(1.0, 0.74, 0.22), vec3(1.0, 0.88, 0.45), vec3(1.0, 1.0, 0.86)
"""
const PINTURA := """float luz = 0.0;
	if (gravada > 0.5) {
		luz = smoothstep(0.55, 0.85, min(g.r, g.g));
		cor = mix(cor, cor_de(1, t), g.r * (1.0 - g.g));
		cor = mix(cor, cor_de(2, max(t, 0.45)), g.g * (1.0 - g.r));
		cor = mix(cor, rgb(0.08, 0.04, 0.14), g.b);
		// as almas do forro acendem uma depois da outra
		cor = mix(cor, mix(rgb(0.80, 0.70, 1.0), vec3(1.2), step(0.0, sin(p.z * 26.0 + TIME * 9.0))), luz);
	}
	claridade = tipo == 6 ? 0.95 : (tipo == 5 ? 0.85 : 0.74 + 0.14 * luz);
	if (febre > 0.0) {
		// no Último Adeus o fogo das velas vira fogo-fátuo e as faixas claras sobem pelo fantasma
		if (tipo == 6) cor = mix(cor, mix(rgb(0.55, 0.42, 1.0), rgb(0.92, 0.86, 1.0), step(0.5, t)), febre);
		if (tipo == 5) cor = mix(cor, vec3(1.25), febre * step(0.62, fract(p.z * 16.0 + p.y * 9.0 + TIME * 3.0)));
		acesa = tipo >= 5 ? 1.0 : max(luz, g.r * 0.6);
	}"""

var _fantasma: MeshInstance3D
var _tampas: Array[MeshInstance3D] = []
var _chamas: Array[MeshInstance3D] = []
var _visores: Array[Label3D] = []
var _cuspe := 0.0
var _calma := 0.0  # segundos sem atirar
var _olhada := 0.0  # 0 = virado para a frente, 1 = espiando quem segura a arma
var _t := 0.0


func _init() -> void:
	_preparar("LutogunTurbo")
	_parte("Corpo")
	_fantasma = _parte("Fantasma")
	_fantasma.position = EIXO_FANTASMA
	for lado in [-1.0, 1.0]:
		var tampa := _parte("TampaEsquerda" if lado < 0.0 else "TampaDireita")
		tampa.position = Vector3(lado * DOBRADICA.x, DOBRADICA.y, DOBRADICA.z)
		_tampas.append(tampa)
		_letreiro(tampa, Vector3(lado * 0.0186, -0.002 - DOBRADICA.y, 0.053), lado * PI * 0.5, 0.000158)
		var chama := _parte("Chama", "ChamaEsquerda" if lado < 0.0 else "ChamaDireita")
		chama.position = Vector3(lado * VELA.x, TOPO_VELA, VELA.z)
		_chamas.append(chama)
	_letreiro(self, Vector3(0, -0.034, 0.2135), 0.0, 0.000115)
	_mexer()


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 2, "fosco": ESCURO, "pintura": PINTURA,
		"faces": "max(abs(NORMAL.x), abs(NORMAL.z))",
		"gravura": preload("res://dados/armas_tex/lutogun_turbo.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _corpo(), "Fantasma": _fazer_fantasma(), "Chama": _fazer_chama(),
		"TampaEsquerda": _fazer_tampa(-1.0), "TampaDireita": _fazer_tampa(1.0)}


func boca() -> Vector3:
	return BOCA


func desce_na_mira() -> float:
	return 0.024


func visores() -> Array[Label3D]:
	return _visores


func disparar() -> void:
	_cuspe = 1.0
	_calma = 0.0
	_olhada = 0.0


func posar_tiro(ligada: bool) -> void:
	_cuspe = 0.75 if ligada else 0.0
	_mexer()


func acender(quanto: float) -> void:
	super(quanto)
	_mexer()


func _process(dt: float) -> void:
	super(dt)
	_t += dt
	_cuspe = maxf(_cuspe - dt * 8.0, 0.0)
	# sem tiro ele fica curioso: vira para espiar, volta, vira de novo
	_calma += dt
	_olhada = move_toward(_olhada, 1.0 if _calma > 0.8 and fmod(_calma, 5.0) < 3.4 else 0.0, dt * 2.6)
	_mexer()


func _mexer() -> void:
	# fantasma: estica para cuspir, flutua devagar parado e cresce no G
	var puxa := sin(_cuspe * PI)
	var cheio := 1.0 + _febre_agora * 0.16
	_fantasma.scale = Vector3(cheio * (1.0 - puxa * 0.13), cheio * (1.0 - puxa * 0.13), 1.0 + puxa * 0.10)
	_fantasma.rotation = Vector3(sin(_t * 2.3) * 0.035, sin(_t * 1.7) * 0.045 + smoothstep(0.0, 1.0, _olhada) * 0.85, 0.0)
	# tampas: batem no tiro; no G abrem com um balanço de asa
	var abre := smoothstep(0.0, 1.0, _febre_agora)
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var bate := puxa * 0.13 * (1.0 - abre)
		_tampas[i].rotation.z = lado * (bate + abre * (ABERTA + sin(_t * 7.0) * 0.07 + puxa * 0.10))
		var c := _chamas[i]
		var tremula := sin(_t * 19.0 + i * 2.1) * 0.10 + sin(_t * 31.0 + i) * 0.06
		c.scale = Vector3(1.0, 1.0 + tremula + _febre_agora * 0.7, 1.0) * (1.0 - puxa * 0.25)
		c.rotation.x = 0.10 * sin(_t * 5.0 + i) + puxa * 0.8


func _letreiro(pai: Node3D, pos: Vector3, giro: float, ponto: float) -> void:
	var l := Label3D.new()
	l.name = "Visor%d" % _visores.size()
	l.text = "Kevin"
	l.font_size = 96
	l.pixel_size = ponto
	l.outline_size = 0
	l.modulate = Color("#F0E4FF") if pai != self else Color("#2A1B3A")
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.position = pos
	l.rotation.y = giro
	pai.add_child(l)
	_visores.append(l)


# ------------------------------------------------------------------ malhas
## Caixão com m para dentro (contorno paralelo) e fora do lugar em "desce".
static func _caixao(m: float, desce := 0.0) -> Array:
	var c: Array = FormaArma.contorno(CAIXAO.map(func(q: Vector3) -> Vector3: return Vector3(q.x, q.y, 0.0)), m)[0]
	var sai: Array = []
	for i in CAIXAO.size():
		var q: Vector2 = c[i * (c.size() / CAIXAO.size())]
		sai.append(Vector3(q.x, q.y - desce, (CAIXAO[i] as Vector3).z))
	return sai


static func _corpo() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	# a caixa: forro rosa dos dois lados, que só aparece com as tampas abertas
	f.macio(_caixao(0.003), 0.0, 0.030, 0.006, LACA, "dentro", 1)
	# friso de osso no meio, em volta de tudo, e dobradiças em cima
	f.macio(_caixao(-0.0015), 0.0, 0.0075, 0.003, OSSO, "", 1)
	for z in [-0.165, -0.060]:
		f.macio([
			Vector3(z - 0.013, 0.030 + (z + 0.235) * 0.1208 - 0.004, 0.002), Vector3(z - 0.013, 0.030 + (z + 0.235) * 0.1208 + 0.005, 0.003),
			Vector3(z + 0.013, 0.033 + (z + 0.235) * 0.1208 + 0.005, 0.003), Vector3(z + 0.013, 0.033 + (z + 0.235) * 0.1208 - 0.004, 0.002),
		], 0.0, 0.036, 0.003, OSSO, "", 1)
	# colarinho por onde o fantasma sai
	f.torno(-0.003, [[-0.222, 0.0300], [-0.2400, 0.0320], [-0.2445, 0.0300], [-0.2445, 0.0220]], ROSA, 14)
	f.torno(-0.003, [[-0.2445, 0.0220], [-0.2400, 0.0200], [-0.2400, 0.0]], ESCURO, 14)
	# telha onde a mão esquerda segura
	f.macio([
		Vector3(-0.226, -0.036, 0.0), Vector3(-0.212, -0.074, 0.012), Vector3(-0.134, -0.074, 0.012), Vector3(-0.118, -0.044, 0.0),
	], 0.0, 0.026, 0.009, ESCURO)
	f.macio([
		Vector3(-0.222, -0.050, 0.003), Vector3(-0.218, -0.060, 0.003), Vector3(-0.129, -0.060, 0.003), Vector3(-0.124, -0.050, 0.003),
	], 0.0, 0.0285, 0.0035, ROSA, "", 1)
	# pente curvo com costelas de osso
	f.macio([
		Vector3(-0.112, -0.046, 0.0), Vector3(-0.060, -0.052, 0.0), Vector3(-0.071, -0.102, 0.06), Vector3(-0.092, -0.150, 0.06),
		Vector3(-0.128, -0.206, 0.007), Vector3(-0.166, -0.186, 0.007), Vector3(-0.136, -0.136, 0.06), Vector3(-0.119, -0.092, 0.06),
	], 0.0, 0.0195, 0.008, ESCURO)
	for q: Array in [[Vector2(-0.0945, -0.096), 0.26, 0.030], [Vector2(-0.107, -0.130), 0.42, 0.030], [Vector2(-0.126, -0.164), 0.54, 0.029]]:
		var c: Vector2 = q[0]
		var d := Vector2(cos(q[1]), -sin(q[1])) * float(q[2])
		var n := Vector2(sin(q[1]), cos(q[1])) * 0.0052
		f.macio([
			Vector3(c.x - d.x - n.x, c.y - d.y - n.y, 0.003), Vector3(c.x - d.x + n.x, c.y - d.y + n.y, 0.003),
			Vector3(c.x + d.x + n.x, c.y + d.y + n.y, 0.003), Vector3(c.x + d.x - n.x, c.y + d.y - n.y, 0.003),
		], 0.0, 0.0235, 0.004, OSSO, "", 1)
	# guarda-mato e gatilho
	f.tubo([Vector2(-0.050, -0.054), Vector2(-0.053, -0.078), Vector2(-0.042, -0.096), Vector2(-0.018, -0.102),
		Vector2(0.010, -0.098), Vector2(0.030, -0.084)], 0.0095, 0.0058, OSSO)
	f.tubo([Vector2(-0.010, -0.058), Vector2(-0.006, -0.072), Vector2(-0.010, -0.083), Vector2(-0.018, -0.091)], 0.0058, 0.0050, ROSA)
	# cabo escuro com tala rosa e sapata de osso
	f.macio([
		Vector3(0.022, -0.056, 0.004), Vector3(0.028, -0.094, 0.04), Vector3(0.050, -0.152, 0.006), Vector3(0.102, -0.140, 0.008),
		Vector3(0.080, -0.090, 0.05), Vector3(0.074, -0.050, 0.004),
	], 0.0, 0.0245, 0.010, ESCURO)
	for lado in [-1.0, 1.0]:
		f.macio([
			Vector3(0.036, -0.074, 0.007), Vector3(0.042, -0.098, 0.03), Vector3(0.058, -0.138, 0.006), Vector3(0.089, -0.131, 0.007),
			Vector3(0.071, -0.092, 0.04), Vector3(0.066, -0.070, 0.007),
		], lado * 0.0235, 0.0060, 0.005, ROSA, "", 1)
	f.macio([
		Vector3(0.046, -0.148, 0.004), Vector3(0.048, -0.163, 0.006), Vector3(0.112, -0.149, 0.007), Vector3(0.105, -0.134, 0.005),
	], 0.0, 0.029, 0.007, OSSO, "", 1)
	# haste da coronha
	f.macio([
		Vector3(0.118, 0.012, 0.0), Vector3(0.198, 0.010, 0.0), Vector3(0.198, -0.016, 0.0), Vector3(0.118, -0.018, 0.0),
	], 0.0, 0.0150, 0.006, ESCURO, "", 1)
	_lapide(f)
	for lado in [-1.0, 1.0]:
		_vela(f, lado)
	return f.fechar()


## Lápide de pé atrás, de frente para quem segura a arma.
static func _lapide(f: FormaArma) -> void:
	# deitada na conta (z -> x) e girada para olhar para trás
	f.mover = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0, 0.2025))
	f.macio([
		Vector3(-0.036, -0.070, 0.004), Vector3(-0.036, 0.046, 0.034), Vector3(0.036, 0.046, 0.034), Vector3(0.036, -0.070, 0.004),
	], 0.0, 0.0100, 0.0045, PEDRA, "lapide")
	f.macio([
		Vector3(-0.042, -0.078, 0.004), Vector3(-0.042, -0.062, 0.005), Vector3(0.042, -0.062, 0.005), Vector3(0.042, -0.078, 0.004),
	], 0.0, 0.0145, 0.004, PEDRA, "", 1)
	f.mover = Transform3D.IDENTITY


## Vela derretida, com escorridos e o pavio.
static func _vela(f: FormaArma, lado: float) -> void:
	# de pé: o torno gira em volta de Z, então Z vira para cima
	f.mover = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(lado * VELA.x, 0.0, VELA.z))
	f.torno(0.0, [[0.086, 0.0], [0.0850, 0.0060], [0.0835, 0.0092], [0.0790, 0.0100], [0.0540, 0.0100]], OSSO, 9)
	f.torno(0.0, [[0.0635, 0.0095], [0.0620, 0.0135], [0.0560, 0.0150], [0.0500, 0.0150]], OSSO, 9)
	f.torno(0.0, [[0.0915, 0.0], [0.0915, 0.0012], [0.0840, 0.0012]], ESCURO, 5)
	f.mover = Transform3D.IDENTITY
	for a: float in [0.9, 2.9, 5.0]:
		var c := Vector3(lado * VELA.x + cos(a) * 0.0088, 0.0, VELA.z + sin(a) * 0.0088)
		f.mover = Transform3D(Basis.from_scale(Vector3(1.0, 2.2, 1.0)), c + Vector3(0, 0.0765 - 0.0035 * sin(a * 3.0), 0))
		f.bola(Vector3.ZERO, 0.0032, OSSO)
		f.mover = Transform3D.IDENTITY


static func _fazer_chama() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	f.torno(0.0, [[0.0240, 0.0], [0.0170, 0.0026], [0.0095, 0.0060], [0.0040, 0.0068], [-0.0005, 0.0045], [-0.0020, 0.0]], CHAMA, 8)
	return f.fechar()


## Tampa com o avesso de cetim. Origem na dobradiça.
static func _fazer_tampa(lado: float) -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	f.mover = Transform3D(Basis.IDENTITY, -Vector3(lado * DOBRADICA.x, DOBRADICA.y, 0))
	f.macio(_caixao(0.0), lado * 0.0365, 0.0060, 0.0050, LACA, "", 1)
	# degrau de cima, com as gravuras só no lado de fora
	var degrau := FormaArma.new({"tampa": REGIOES["tampa_d" if lado > 0.0 else "tampa"], "dentro": REGIOES["dentro"]})
	degrau.st = f.st
	degrau.mover = f.mover
	degrau.macio(_caixao(0.006), lado * 0.0445, 0.0048, 0.0042, LACA, "tampa")
	# almofada do avesso
	f.macio(_caixao(0.008), lado * 0.0310, 0.0030, 0.0025, ROSA, "", 1)
	return f.fechar()


## Fantasminha: sai do colarinho, engorda na cabeça e termina no bico por onde sai a bala.
## Origem no pescoço; frente = -Z.
static func _fazer_fantasma() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(Basis.from_scale(Vector3(1.0, 1.10, 1.0)), Vector3.ZERO)
	f.torno(0.0, [
		[0.006, 0.0190], [-0.014, 0.0215], [-0.030, 0.0285], [-0.046, 0.0385], [-0.062, 0.0445], [-0.076, 0.0455],
		[-0.090, 0.0425], [-0.101, 0.0355], [-0.108, 0.0275], [-0.112, 0.0215],
	], ALMA, 16)
	# boca em bico, redonda, com o escuro dentro
	f.torno(0.0, [[-0.108, 0.0215], [-0.118, 0.0215], [-0.1235, 0.0190], [-0.1240, 0.0155], [-0.1210, 0.0125]], ALMA, 14)
	f.torno(0.0, [[-0.1210, 0.0125], [-0.1130, 0.0110], [-0.1130, 0.0]], ESCURO, 12)
	f.mover = Transform3D.IDENTITY
	for lado in [-1.0, 1.0]:
		# olhos grandes de lado, com brilho, bochecha rosa e bracinho no ar
		_olho(f, Vector3(lado * 0.86, 0.34, -0.42), 0.0125, 0.0185, 0.0075, 0.0, ESCURO)
		_olho(f, Vector3(lado * 0.84, 0.52, -0.40), 0.0048, 0.0060, 0.0040, 0.0040, ALMA)
		_olho(f, Vector3(lado * 0.93, -0.30, -0.42), 0.0095, 0.0062, 0.0045, 0.0, ROSA)
		f.mover = Transform3D(Basis(Vector3.UP, lado * -0.5) * Basis(Vector3.BACK, lado * 0.75), Vector3(lado * 0.036, -0.010, -0.052))
		f.mover.basis = f.mover.basis * Basis.from_scale(Vector3(1.9, 0.95, 1.1))
		f.bola(Vector3(lado * 0.0045, 0, 0), 0.0090, ALMA)
		f.mover = Transform3D.IDENTITY
	return f.fechar()


## Mancha oval na cabeça do fantasma, virada para "dir"; "alto" tem que passar da curva da cabeça.
static func _olho(f: FormaArma, dir: Vector3, rx: float, ry: float, alto: float, sai: float, tipo: int) -> void:
	const CABECA := Vector3(0.0455, 0.0500, 0.0400)
	var d := dir.normalized()
	var frente := (d / CABECA).normalized()
	var centro := Vector3(0, 0, -0.074) + d / (d / CABECA).length() + frente * (sai - 0.0015)
	f.mover = Transform3D(Basis.looking_at(-frente, Vector3.UP) * Basis.from_scale(Vector3(rx, ry, alto) * 100.0), centro)
	f.bola(Vector3.ZERO, 0.01, tipo)
	f.mover = Transform3D.IDENTITY
