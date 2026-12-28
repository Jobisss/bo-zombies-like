class_name MaoMouse
extends MeshInstance3D
## A mão direita do Mouse Bumerangue: palma para cima, dedos articulados. No espaço dela os
## dedos apontam para -Z, a palma olha para +Y e o polegar fica em +X.
## As poses (segurar, soltar, esperar) são malhas prontas trocadas quadro a quadro, com os
## passos do meio já calculados: uma chamada de desenho e nenhuma conta de osso durante o jogo.

## Lugar da mão no espaço da arma, embaixo do mouse (Atirador._modelo).
const PEGADA := Vector3(0.050, -0.062, 0.050)
const GIRO := Vector3(0.10, 0.72, -0.10)
const TAMANHO := 1.18
## Onde o antebraço encosta na mão, e de onde sai o fio no punho (espaço do punho).
const PULSO := Vector3(0.0, -0.004, 0.092)
const NO_DO_FIO := Vector3(-0.054, -0.006, 0.010)

const LUVA := Color("#525763")
const PALMA := Color("#6B7181")
const DOBRA := Color("#454A57")
const REFORCO := Color("#7A8090")
const PUNHO := Color("#818367")

const PASSOS := 5
enum Pose { SEGURA, SOLTA, ESPERA }

## Dedos: raiz, abertura lateral, comprimento das 3 falanges, raio na raiz.
const DEDOS := [
	[Vector3(0.0335, 0.002, -0.040), -0.10, [0.036, 0.024, 0.018], 0.0150],
	[Vector3(0.0115, 0.004, -0.046), -0.02, [0.040, 0.026, 0.019], 0.0154],
	[Vector3(-0.0112, 0.003, -0.043), 0.07, [0.037, 0.024, 0.018], 0.0148],
	[Vector3(-0.0325, 0.000, -0.034), 0.19, [0.029, 0.019, 0.015], 0.0132],
]
const RAIZ_POLEGAR := Vector3(0.028, 0.002, 0.026)
const FALANGES_POLEGAR := [0.032, 0.028, 0.021]

## Por pose: dobra das 3 juntas de cada dedo (indicador ao mínimo), quanto os dedos abrem de
## lado, e do polegar o rumo e a dobra.
const POSES := {
	Pose.SEGURA: {
		"dedos": [[0.18, 0.62, 0.50], [0.16, 0.62, 0.52], [0.18, 0.66, 0.54], [0.24, 0.70, 0.55]],
		"leque": 1.3, "polegar": Vector3(0.52, 0.84, -0.05), "dobra": 0.50,
	},
	Pose.SOLTA: {
		"dedos": [[-0.16, 0.05, 0.02], [-0.10, 0.08, 0.05], [-0.04, 0.12, 0.08], [0.02, 0.16, 0.10]],
		"leque": 2.1, "polegar": Vector3(0.90, 0.10, -0.42), "dobra": -0.06,
	},
	Pose.ESPERA: {
		"dedos": [[0.16, 0.34, 0.26], [0.20, 0.42, 0.32], [0.26, 0.48, 0.36], [0.32, 0.54, 0.40]],
		"leque": 1.7, "polegar": Vector3(0.84, 0.30, -0.46), "dobra": 0.24,
	},
}

static var _malhas: Dictionary = {}
static var _punho: ArrayMesh
static var _mat: StandardMaterial3D


func _init() -> void:
	name = "MaoMouse"
	scale = Vector3.ONE * TAMANHO
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mostrar(Pose.SEGURA, Pose.SEGURA, 0.0)


## Prepara uma pose por quadro ao pegar a arma: nada engasga na troca nem no primeiro arremesso.
func _process(_delta: float) -> void:
	for par: Array in [[Pose.SEGURA, Pose.SOLTA], [Pose.SOLTA, Pose.ESPERA], [Pose.SEGURA, Pose.ESPERA]]:
		for p in PASSOS + 1:
			var antes := _malhas.size()
			_pose(par[0], par[1], p)
			if _malhas.size() > antes:
				return
	set_process(false)


## Pose no caminho entre a e b (t de 0 a 1).
func mostrar(a: Pose, b: Pose, t: float) -> void:
	if a > b:
		var troca := a
		a = b
		b = troca
		t = 1.0 - t
	var nova := _pose(a, b, roundi(clampf(t, 0.0, 1.0) * PASSOS))
	if mesh != nova:
		mesh = nova


## Boca da luva, mais comprida que a das outras armas (a mão fica de palma para cima e o pulso
## aparece inteiro), com o fio do mouse dando a volta por cima.
static func punho() -> ArrayMesh:
	if _punho == null:
		var m := MalhaSuave.new()
		var aneis: Array[PackedVector3Array] = []
		var cores: Array = []
		for s: Array in [[-0.090, 0.046, 0.1], [-0.040, 0.050, 0.0], [0.000, 0.050, 0.0],
				[0.012, 0.051, 0.0], [0.014, 0.055, 0.22], [0.025, 0.054, 0.22], [0.028, 0.042, 0.35]]:
			aneis.append(MalhaSuave.circulo(Vector3.UP * float(s[0]), Vector3.RIGHT * float(s[1]), Vector3.BACK * float(s[1]) * 0.86, 14))
			cores.append(PUNHO.darkened(s[2]))
		m.peca(aneis, cores, true, true)
		for volta in 2:
			var linha := PackedVector3Array()
			for i in 18:
				var ang := TAU * i / 18.0
				linha.append(Vector3(cos(ang) * 0.056, -0.006 - volta * 0.0135 + sin(ang + volta) * 0.003, sin(ang) * 0.048))
			m.tubo(linha, 0.0070, 6, ModeloMouseBumerangue.CINZA.darkened(volta * 0.08), true)
		_punho = m.fechar()
		_punho.surface_set_material(0, _pintura())
	return _punho


static func _pintura() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.roughness = 1.0
	return m


static func _pose(a: Pose, b: Pose, passo: int) -> ArrayMesh:
	var chave := Vector3i(a, b, passo)
	if a == b or passo == 0:
		chave = Vector3i(a, a, 0)
	elif passo == PASSOS:
		chave = Vector3i(b, b, 0)
	if not _malhas.has(chave):
		_malhas[chave] = _montar(POSES[chave.x], POSES[chave.y], float(chave.z) / PASSOS)
	return _malhas[chave]


static func _montar(a: Dictionary, b: Dictionary, t: float) -> ArrayMesh:
	var m := MalhaSuave.new()
	_palma(m)
	var leque := lerpf(a["leque"], b["leque"], t)
	for i in DEDOS.size():
		var d: Array = DEDOS[i]
		var dobras: Array[float] = []
		for k in 3:
			dobras.append(lerpf(a["dedos"][i][k], b["dedos"][i][k], t))
		var rumo := Vector3.FORWARD.rotated(Vector3.UP, float(d[1]) * leque)
		_dedo(m, d[0], rumo, Vector3.UP, d[2], dobras, d[3])
	var polegar := (a["polegar"] as Vector3).slerp(b["polegar"], t).normalized()
	var dobra := lerpf(a["dobra"], b["dobra"], t)
	# o polegar dobra para dentro da palma, não para cima como os outros
	var dentro := Vector3(-0.80, 0.40, -0.45)
	_dedo(m, RAIZ_POLEGAR, polegar, dentro, FALANGES_POLEGAR, [0.0, dobra, dobra * 0.9], 0.0190)
	var malha := m.fechar()
	if _mat == null:
		_mat = _pintura()
		# mesma luzinha própria das outras luvas, para a mão não sumir no escuro
		_mat.emission_enabled = true
		_mat.emission = LUVA
		_mat.emission_energy_multiplier = 0.22
	malha.surface_set_material(0, _mat)
	return malha


## Da boca da luva até a raiz dos dedos, com a almofada do polegar e a do mindinho.
static func _palma(m: MalhaSuave) -> void:
	var aneis: Array[PackedVector3Array] = []
	var cores: Array = []
	# z, centro x, centro y, meia largura, meia altura
	for s: Array in [[0.092, 0.0, -0.004, 0.024, 0.018], [0.078, 0.0, -0.003, 0.031, 0.022],
			[0.062, 0.001, -0.002, 0.034, 0.023], [0.044, 0.002, -0.002, 0.040, 0.024],
			[0.018, 0.002, -0.002, 0.047, 0.023], [-0.012, 0.001, -0.001, 0.047, 0.020],
			[-0.034, 0.0, 0.001, 0.044, 0.0165], [-0.046, 0.0, 0.002, 0.038, 0.012]]:
		var anel := PackedVector3Array()
		var tons := PackedColorArray()
		for i in 14:
			var ang := TAU * i / 14.0
			var c := cos(ang)
			var sn := sin(ang)
			var p := Vector3(float(s[1]) + signf(c) * pow(absf(c), 0.8) * float(s[3]),
				float(s[2]) + signf(sn) * pow(absf(sn), 0.8) * float(s[4]), s[0])
			if sn > 0.0:
				# concha da palma: funda no meio, com as almofadas dos lados
				var meio := exp(-pow((p.x + 0.004) / 0.020, 2.0)) * exp(-pow((p.z - 0.002) / 0.032, 2.0))
				p.y -= 0.008 * meio
			anel.append(p)
			tons.append(DOBRA if float(s[0]) > 0.07 else (PALMA if sn > 0.35 else LUVA))
		aneis.append(anel)
		cores.append(tons)
	m.peca(aneis, cores, true, true)
	# reforço costurado nas costas da mão e almofadas dos nós dos dedos
	for d: Array in DEDOS:
		var raiz: Vector3 = d[0]
		_almofada(m, raiz + Vector3(0.0, -0.0135, 0.004), Vector3(0.0088, 0.0055, 0.0105), REFORCO)
	_almofada(m, Vector3(0.026, 0.0085, 0.022), Vector3(0.020, 0.013, 0.029), PALMA)
	_almofada(m, Vector3(-0.028, 0.0085, 0.020), Vector3(0.015, 0.010, 0.027), PALMA)


static func _almofada(m: MalhaSuave, centro: Vector3, meia: Vector3, cor: Color) -> void:
	var aneis: Array[PackedVector3Array] = []
	var cores: Array = []
	for i in 5:
		var ang := PI * i / 4.0
		var r := sin(ang)
		aneis.append(MalhaSuave.circulo(centro + Vector3(0, 0, cos(ang) * meia.z),
			Vector3.RIGHT * meia.x * r, Vector3.UP * meia.y * r, 8))
		cores.append(cor)
	m.peca(aneis, cores)


## Dedo em 3 falanges: engrossa de leve nas juntas, afina até a ponta redonda. A dobra vai na
## direção de `dentro`, o lado da palma, que é mais claro.
static func _dedo(m: MalhaSuave, raiz: Vector3, rumo: Vector3, dentro: Vector3, falanges: Array,
		dobras: Array, raio: float) -> void:
	var dir := rumo.normalized()
	var eixo := dir.cross(dentro).normalized()
	var aneis: Array[PackedVector3Array] = []
	var cores: Array = []
	var p := raiz - dir * 0.012
	var r := raio
	aneis.append(_secao(p, dir, eixo, r))
	cores.append(_tons(LUVA))
	p = raiz
	for k in 3:
		# na junta o anel fica no meio da dobra, então o dedo curva sem amassar
		var meia := dir.rotated(eixo, float(dobras[k]) * 0.5)
		aneis.append(_secao(p, meia, eixo, r * 1.05))
		cores.append(_tons(DOBRA if k > 0 else LUVA))
		dir = dir.rotated(eixo, float(dobras[k]))
		var comp: float = falanges[k]
		var fino := raio * (1.0 - 0.10 * (k + 1))
		aneis.append(_secao(p + dir * comp * 0.24, dir, eixo, r * 0.99))
		cores.append(_tons(LUVA))
		aneis.append(_secao(p + dir * comp * 0.74, dir, eixo, fino))
		cores.append(_tons(LUVA))
		p += dir * comp
		r = fino
	# ponta redonda
	for c: Vector2 in [Vector2(0.10, 0.90), Vector2(0.55, 0.62), Vector2(0.78, 0.0)]:
		aneis.append(_secao(p + dir * r * (c.x - 0.25), dir, eixo, r * c.y))
		cores.append(_tons(LUVA))
	m.peca(aneis, cores)


static func _secao(centro: Vector3, dir: Vector3, eixo: Vector3, raio: float) -> PackedVector3Array:
	return MalhaSuave.circulo(centro, eixo * raio, eixo.cross(dir) * raio * 0.94, 8)


## Lado da palma (índices 1 a 3 do anel) mais claro que as costas do dedo.
static func _tons(cor: Color) -> PackedColorArray:
	var tons := PackedColorArray()
	for i in 8:
		tons.append(cor.lerp(PALMA, 0.75) if i in [1, 2, 3] else cor)
	return tons
