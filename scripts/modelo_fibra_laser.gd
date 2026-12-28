class_name ModeloFibraLaser
extends ModeloTurbo
## Fibra Laser: um carretel de fibra óptica preso no antebraço e uma caneta laser na mão, ligados pelo
## fio rosa. Enquanto corta, o carretel gira e a luz corre pelo fio; com o calor ele fica em brasa, e
## travado roda solto soltando fumaça. O feixe em si é desenhado por FeixeLaser.
## O punho tem o próprio eixo: Y ao longo do braço (para a mão) e Z para fora do braço.

const PEGA := Vector3(0, -0.022, -0.015)
const PONTA := Vector3(0, 0.009, -0.268)
const CONECTOR := Vector3(0, 0.009, 0.070)
const SAIDA_CABO := Vector3(-0.030, 0.068, 0.097)
const CARRETEL := 0.082  # altura onde ele assenta no punho
const CORTE := Color("#FF62AD")
const ROSA := Color("#FF3297")

enum { AMARELO, LILAS, ROXO, FIBRA, BRANCO, CREME, ESCURO, LUZ }
const TONS := """
	vec3(0.55, 0.28, 0.06), vec3(0.86, 0.52, 0.09), vec3(1.0, 0.78, 0.22), vec3(1.0, 0.91, 0.50), vec3(1.0, 1.0, 0.88),
	vec3(0.32, 0.18, 0.52), vec3(0.50, 0.34, 0.76), vec3(0.70, 0.55, 0.92), vec3(0.86, 0.76, 0.99), vec3(1.0, 0.97, 1.0),
	vec3(0.14, 0.07, 0.24), vec3(0.22, 0.13, 0.36), vec3(0.33, 0.21, 0.50), vec3(0.46, 0.32, 0.66), vec3(0.70, 0.58, 0.88),
	vec3(0.58, 0.03, 0.34), vec3(0.86, 0.08, 0.50), vec3(1.0, 0.26, 0.64), vec3(1.0, 0.56, 0.80), vec3(1.0, 0.93, 0.98),
	vec3(0.46, 0.40, 0.58), vec3(0.70, 0.66, 0.80), vec3(0.93, 0.91, 0.97), vec3(0.98, 0.98, 1.0), vec3(1.0, 1.0, 1.0),
	vec3(0.70, 0.58, 0.60), vec3(0.90, 0.80, 0.72), vec3(1.0, 0.95, 0.83), vec3(1.0, 0.98, 0.91), vec3(1.0, 1.0, 1.0),
	vec3(0.05, 0.03, 0.10), vec3(0.09, 0.06, 0.16), vec3(0.15, 0.10, 0.24), vec3(0.24, 0.17, 0.35), vec3(0.40, 0.32, 0.55),
	vec3(0.92, 0.10, 0.52), vec3(1.0, 0.24, 0.64), vec3(1.0, 0.48, 0.78), vec3(1.0, 0.80, 0.92), vec3(1.0, 1.0, 1.0)
"""
## medidor = calor (0 a 1); sinal = cortando agora (1), parada (0) ou travada (-1).
const PINTURA := """claridade = 0.80;
	if (tipo == 3) {
		// as voltas de fibra acendem no corte e viram brasa com o calor
		float corre = step(0.55, fract(atan(p.y, p.x) * 0.9549 + p.z * 60.0));
		cor = mix(cor, cor_de(7, 0.45 + corre * 0.3), max(sinal, 0.0) * 0.8);
		cor = mix(cor, vec3(1.0, 0.30 + corre * 0.25, 0.03), smoothstep(0.45, 1.0, medidor) * 0.85);
		claridade = mix(claridade, 1.1, max(max(sinal, 0.0), medidor));
	}
	if (tipo == 0) cor = mix(cor, cor * vec3(1.0, 0.38, 0.24) + vec3(0.10, 0.0, 0.0), smoothstep(0.35, 1.0, medidor) * 0.8);
	if (tipo == 7) {
		cor = sinal < -0.5 ? cor_de(2, 0.2) : cor_de(7, 0.5 + 0.4 * max(sinal, 0.0));
		claridade = sinal < -0.5 ? 0.7 : 1.15;
	}
	cor = mix(cor, cor_de(6, 0.4), g.b);
	cor = mix(cor, cor_de(5, max(t, 0.5)), g.g);
	cor = mix(cor, cor_de(7, 0.6), g.r);"""

const FIO := """shader_type spatial;
render_mode unshaded, cull_back;
// tubo reto dobrado aqui mesmo por quatro pontos: o braço mexe e o processador não refaz nada
uniform vec3 a; uniform vec3 b; uniform vec3 c; uniform vec3 d;
uniform vec3 tinta1 : source_color; uniform vec3 tinta2 : source_color; uniform vec3 tinta3 : source_color;
uniform float raio = 0.0080;
uniform float sinal = 0.0;
varying float alto;
varying vec2 onde;
void vertex() {
	float t = VERTEX.z; float u = 1.0 - t;
	vec3 p = u * u * u * a + 3.0 * u * u * t * b + 3.0 * u * t * t * c + t * t * t * d;
	vec3 rumo = normalize(3.0 * u * u * (b - a) + 6.0 * u * t * (c - b) + 3.0 * t * t * (d - c));
	vec3 x = normalize(cross(rumo, vec3(0.31, 0.12, 0.94)));
	vec3 y = cross(x, rumo);
	vec3 n = x * VERTEX.x + y * VERTEX.y;
	NORMAL = n;
	VERTEX = p + n * raio;
	alto = normalize(MODEL_NORMAL_MATRIX * n).y;
	onde = vec2(UV.x, t);
}
void fragment() {
	// as três fibras trançadas (na versão normal são da mesma cor)
	float f = fract(onde.x + onde.y * 2.2) * 3.0;
	vec3 cor = f < 1.0 ? tinta1 : (f < 2.0 ? tinta2 : tinta3);
	cor *= alto > 0.45 ? 1.15 : (alto > -0.35 ? 0.92 : 0.62);
	cor = mix(cor, vec3(1.0, 0.86, 0.95), step(0.80, alto));
	float pulso = step(0.80, fract(onde.y * 1.6 - TIME * 3.2));
	cor = mix(cor, vec3(1.0, 0.93, 0.98), pulso * max(sinal, 0.0));
	ALBEDO = cor;
}
"""

static var _malha_fio: ArrayMesh
static var _shader_fio: Shader

var punho: MeshInstance3D
var rotor: Node3D
var ligado := false
var _fumaca: CPUParticles3D
var _mat_fio: ShaderMaterial
var _giro := 0.0


static func criar(equipada := false) -> ModeloFibraLaser:
	var m := ModeloFibraLaser.new()
	if equipada:
		m._montar_fumaca()
	return m


func _init() -> void:
	_preparar(_nome())
	_parte("Caneta", "Ponteira")
	punho = _parte("Punho", "Bracelete")
	rotor = _parte("Carretel", "Carretel", punho)
	rotor.position.z = CARRETEL
	var fio := MeshInstance3D.new()
	fio.name = "Fio"
	fio.mesh = _tubo_reto()
	if _shader_fio == null:
		_shader_fio = Shader.new()
		_shader_fio.code = FIO
	_mat_fio = ShaderMaterial.new()
	_mat_fio.shader = _shader_fio
	var cores := _cores_do_fio()
	for i in 3:
		_mat_fio.set_shader_parameter("tinta%d" % (i + 1), cores[i])
	fio.material_override = _mat_fio
	fio.custom_aabb = AABB(Vector3(-0.3, -0.3, -0.3), Vector3(0.6, 0.6, 0.8))
	fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fio)
	_acrescentar()
	# na vitrine: o punho atrás da caneta, meio de lado
	ajustar_punho(Transform3D(Basis(Vector3.RIGHT, -1.13), Vector3(0.072, -0.026, 0.165)))


## O que só o modelo do 2º turbo tem.
func _acrescentar() -> void:
	pass


func _nome() -> String:
	return "FibraLaser"


func _cores_do_fio() -> Array[Color]:
	return [ROSA, ROSA, Color("#FF62AD")]


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 5, "fosco": LUZ, "pintura": PINTURA, "faces": "1.0",
		"gravura": preload("res://dados/armas_tex/fibra_laser.png")}


func _fazer_malhas() -> Dictionary:
	return {"Caneta": _malha_caneta(), "Punho": _malha_punho(), "Carretel": _malha_carretel()}


func boca() -> Vector3:
	return PONTA


# ------------------------------------------------------------------ movimento
func ajustar_punho(montagem: Transform3D) -> void:
	punho.transform = montagem
	var inicio := montagem * SAIDA_CABO
	_mat_fio.set_shader_parameter("a", inicio)
	_mat_fio.set_shader_parameter("b", inicio + montagem.basis.y * 0.085 + montagem.basis.z * 0.030)
	_mat_fio.set_shader_parameter("c", CONECTOR + Vector3(-0.012, 0.030, 0.110))
	_mat_fio.set_shader_parameter("d", CONECTOR)


func atualizar(delta: float, calor: float, travado: bool, corta: bool) -> void:
	ligado = corta
	_giro = lerpf(_giro, 24.0 if travado else (13.0 if corta else 0.0), 1.0 - exp(-8.0 * delta))
	rotor.rotation.z += delta * _giro
	var sinal := -1.0 if travado else (1.0 if corta else 0.0)
	_mat.set_shader_parameter("medidor", calor)
	_mat.set_shader_parameter("sinal", sinal)
	_mat_fio.set_shader_parameter("sinal", sinal)
	if _fumaca:
		_fumaca.emitting = calor > 0.76


func posar_tiro(sim: bool) -> void:
	atualizar(0.0, 0.0, false, sim)


## Bolinhas de vapor chapadas que encolhem: sem transparência.
func _montar_fumaca() -> void:
	_fumaca = CPUParticles3D.new()
	_fumaca.name = "Fumaca"
	_fumaca.emitting = false
	_fumaca.local_coords = true
	_fumaca.amount = 9
	_fumaca.lifetime = 0.67
	_fumaca.direction = Vector3(0, 0.3, 1).normalized()
	_fumaca.gravity = Vector3(0, 0, 0.20)
	_fumaca.spread = 24.0
	_fumaca.initial_velocity_min = 0.10
	_fumaca.initial_velocity_max = 0.23
	_fumaca.scale_amount_min = 0.50
	_fumaca.scale_amount_max = 1.35
	var encolhe := Curve.new()
	encolhe.add_point(Vector2(0, 0.4))
	encolhe.add_point(Vector2(0.35, 1.0))
	encolhe.add_point(Vector2(1, 0.0))
	_fumaca.scale_amount_curve = encolhe
	var gomo := SphereMesh.new()
	gomo.radius = 0.018
	gomo.height = 0.036
	gomo.radial_segments = 6
	gomo.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#E8D3E6")
	gomo.material = mat
	_fumaca.mesh = gomo
	_fumaca.position = Vector3(0, 0, CARRETEL + 0.05)
	_fumaca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	punho.add_child(_fumaca)


# ------------------------------------------------------------------ malhas
static func _tubo_reto() -> ArrayMesh:
	const PASSOS := 14
	const LADOS := 6
	if _malha_fio == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in PASSOS:
			for k in LADOS:
				for q: Array in [[k, i], [k, i + 1], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k + 1, i]]:
					var ang := TAU * float(q[0]) / LADOS
					st.set_uv(Vector2(float(q[0]) / LADOS, 0))
					st.set_normal(Vector3(cos(ang), sin(ang), 0))
					st.add_vertex(Vector3(cos(ang), sin(ang), float(q[1]) / PASSOS))
		_malha_fio = st.commit()
	return _malha_fio


## Caneta gorda: bico, anel, corpo com o desenho em relevo e o prendedor em cima.
static func _malha_caneta() -> ArrayMesh:
	var f := FormaArma.new()
	var y := PONTA.y
	f.torno(y, [[0.050, 0.0], [0.050, 0.0250], [0.044, 0.0320], [0.034, 0.0365], [-0.128, 0.0365]], LILAS, 18)
	f.torno(y, [[-0.120, 0.0360], [-0.122, 0.0415], [-0.128, 0.0430], [-0.154, 0.0410], [-0.160, 0.0390], [-0.162, 0.0340]], AMARELO, 18)
	f.torno(y, [[-0.158, 0.0360], [-0.200, 0.0320], [-0.240, 0.0235], [-0.252, 0.0220], [-0.262, 0.0205], [-0.264, 0.0150]], LILAS, 18)
	f.torno(y, [[-0.236, 0.0238], [-0.238, 0.0268], [-0.246, 0.0262], [-0.249, 0.0222]], ESCURO, 18)
	f.torno(y, [[-0.2635, 0.0160], [-0.2660, 0.0110], [-0.2680, 0.0]], LUZ, 12)
	# botões dos lados, como na arte
	for lado: float in [-1.0, 1.0]:
		f.macio([Vector3(-0.098, y, 0.004), Vector3(-0.082, y + 0.0165, 0.004), Vector3(-0.030, y + 0.0165, 0.004), Vector3(-0.014, y, 0.004), Vector3(-0.030, y - 0.0165, 0.004), Vector3(-0.082, y - 0.0165, 0.004)],
			lado * 0.0335, 0.0062, 0.003, ROXO, "", 1)
		f.macio([Vector3(-0.090, y, 0.003), Vector3(-0.078, y + 0.0115, 0.003), Vector3(-0.034, y + 0.0115, 0.003), Vector3(-0.022, y, 0.003), Vector3(-0.034, y - 0.0115, 0.003), Vector3(-0.078, y - 0.0115, 0.003)],
			lado * 0.0365, 0.0048, 0.002, LILAS, "", 1)
	# prendedor
	f.macio([Vector3(0.028, y + 0.030, 0.004), Vector3(0.030, y + 0.054, 0.010), Vector3(-0.088, y + 0.058, 0.010), Vector3(-0.104, y + 0.050, 0.006), Vector3(-0.100, y + 0.041, 0.004), Vector3(0.004, y + 0.044, 0.004), Vector3(0.002, y + 0.030, 0.003)],
		0.0, 0.0135, 0.005, AMARELO, "", 2)
	# conector do fio
	f.torno(y, [[0.072, 0.0], [0.072, 0.0125], [0.068, 0.0160], [0.054, 0.0165], [0.048, 0.0200]], ROXO, 12)
	f.torno(y, [[0.064, 0.0160], [0.062, 0.0195], [0.056, 0.0195], [0.054, 0.0165]], AMARELO, 12)
	return f.fechar()


static func _malha_punho() -> ArrayMesh:
	var f := FormaArma.new()
	_concha(f, 0.0580, 0.0800, -0.076, 0.072, 142.0, AMARELO, ROXO)
	# beiras lilás na frente e atrás, e a emenda no meio
	_concha(f, 0.0600, 0.0835, 0.056, 0.070, 128.0, LILAS, ROXO)
	_concha(f, 0.0600, 0.0835, -0.074, -0.060, 128.0, LILAS, ROXO)
	for lado: float in [-1.0, 1.0]:
		_almofada(f, lado * 96.0, 0.0800, 0.030, 0.038, 0.0065, LILAS, [0.0, 0.0, 0.5, 0.5] if lado < 0.0 else [0.5, 0.0, 1.0, 0.5])
	_mesa_do_carretel(f, LILAS, AMARELO)
	return f.fechar()


## Base onde o carretel assenta, com as quatro garras e a saída do fio.
static func _mesa_do_carretel(f: FormaArma, base: int, garra: int) -> void:
	f.torno(0.0, [[CARRETEL + 0.006, 0.0], [CARRETEL + 0.006, 0.0690], [CARRETEL + 0.001, 0.0740], [CARRETEL - 0.010, 0.0740], [CARRETEL - 0.030, 0.060]], base, 20)
	for i in 4:
		var ang := PI * 0.25 + PI * 0.5 * i
		# a garra sobe por fora e dobra por cima da roda
		f.mover = Transform3D(Basis(Vector3.BACK, ang), Vector3(cos(ang) * 0.0690, sin(ang) * 0.0690, 0))
		_bloco(f, Vector3(0, 0, CARRETEL + 0.024), Vector3(0.0075, 0.0135, 0.0290), 0.004, garra)
		_bloco(f, Vector3(-0.0095, 0, CARRETEL + 0.0500), Vector3(0.0150, 0.0135, 0.0050), 0.003, garra)
	f.mover = Transform3D.IDENTITY
	# saída do fio, apontada para a mão
	f.mover = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(SAIDA_CABO.x, 0, SAIDA_CABO.z))
	f.torno(0.0, [[-0.040, 0.0150], [-0.060, 0.0150], [-0.062, 0.0185], [-0.072, 0.0175], [-0.074, 0.0125], [-0.074, 0.0]], base, 10)
	f.mover = Transform3D.IDENTITY


static func _malha_carretel() -> ArrayMesh:
	var f := FormaArma.new()
	_voltas(f, [FIBRA, FIBRA, FIBRA, FIBRA])
	_roda(f, AMARELO, LILAS)
	return f.fechar()


## Voltas de fibra empilhadas (Z = altura).
static func _voltas(f: FormaArma, tipos: Array) -> void:
	var h := 0.0290 / tipos.size()
	for i in tipos.size():
		var z := 0.0370 - i * h
		f.torno(0.0, [[z, 0.0500], [z - h * 0.22, 0.0575], [z - h * 0.5, 0.0595], [z - h * 0.78, 0.0575], [z - h, 0.0500]], tipos[i], 20)


## Roda de cima: aro, quatro raios e o cubo; pelos vãos se vê a fibra enrolada.
static func _roda(f: FormaArma, aro: int, cubo: int) -> void:
	f.torno(0.0, [[0.0340, 0.0400], [0.0470, 0.0410], [0.0495, 0.0440], [0.0495, 0.0600], [0.0470, 0.0640], [0.0390, 0.0650], [0.0360, 0.0620], [0.0355, 0.0400]], aro, 22)
	# fundo: as voltas de dentro, em degraus
	f.torno(0.0, [[0.0330, 0.0], [0.0330, 0.0160], [0.0350, 0.0200], [0.0330, 0.0240], [0.0350, 0.0280], [0.0330, 0.0320], [0.0350, 0.0360], [0.0330, 0.0420]], FIBRA, 18)
	for i in 4:
		f.mover = Transform3D(Basis(Vector3.BACK, PI * 0.5 * i), Vector3.ZERO)
		_bloco(f, Vector3(0.0290, 0, 0.0430), Vector3(0.0170, 0.0075, 0.0050), 0.0025, aro)
	f.mover = Transform3D.IDENTITY
	f.torno(0.0, [[0.0580, 0.0], [0.0580, 0.0130], [0.0560, 0.0165], [0.0480, 0.0180], [0.0360, 0.0190]], cubo, 14)


## Bloco de quinas arredondadas: centro e meias medidas.
static func _bloco(f: FormaArma, c: Vector3, m: Vector3, borda: float, tipo: int) -> void:
	f.macio([Vector3(c.z - m.z, c.y - m.y, borda), Vector3(c.z - m.z, c.y + m.y, borda), Vector3(c.z + m.z, c.y + m.y, borda), Vector3(c.z + m.z, c.y - m.y, borda)],
		c.x, m.x, borda, tipo, "", 1)


## Casca em C em volta de Y, aberta para -Z: raio de dentro e de fora, de y0 a y1, até "abre" graus de cada lado.
static func _concha(f: FormaArma, r0: float, r1: float, y0: float, y1: float, abre: float, fora: int, dentro: int) -> void:
	const PASSOS := 16
	var corte := FormaArma.contorno([Vector3(r1, y0, 0.007), Vector3(r1, y1, 0.007), Vector3(r0, y1, 0.0), Vector3(r0, y0, 0.0)], 0.0)
	var pts: PackedVector2Array = corte[0]
	var nor: PackedVector2Array = corte[1]
	for i in PASSOS:
		var a := deg_to_rad(lerpf(-abre, abre, float(i) / PASSOS))
		var b := deg_to_rad(lerpf(-abre, abre, float(i + 1) / PASSOS))
		var da := Vector3(sin(a), 0, cos(a))
		var db := Vector3(sin(b), 0, cos(b))
		for k in pts.size():
			var m := (k + 1) % pts.size()
			if pts[k].distance_to(pts[m]) < 1e-5:
				continue
			var interno := (nor[k] + nor[m]).x < -0.5
			f.quad([da * pts[k].x + Vector3.UP * pts[k].y, db * pts[k].x + Vector3.UP * pts[k].y, db * pts[m].x + Vector3.UP * pts[m].y, da * pts[m].x + Vector3.UP * pts[m].y],
				[da * nor[k].x + Vector3.UP * nor[k].y, db * nor[k].x + Vector3.UP * nor[k].y, db * nor[m].x + Vector3.UP * nor[m].y, da * nor[m].x + Vector3.UP * nor[m].y],
				dentro if interno else fora)
	for lado: float in [-1.0, 1.0]:
		var a := deg_to_rad(abre * lado)
		var d := Vector3(sin(a), 0, cos(a))
		var n := Vector3(cos(a), 0, -sin(a)) * lado
		var v: Array[Vector3] = [d * r0 + Vector3.UP * y0, d * r1 + Vector3.UP * y0, d * r1 + Vector3.UP * y1, d * r0 + Vector3.UP * y1]
		f.face(v, n, dentro)


## Almofada colada na casca, no ângulo "graus" (0 = em cima). Leva o pedaço "uv" da gravura.
static func _almofada(f: FormaArma, graus: float, r: float, larga: float, alta: float, alto: float, tipo: int, uv := []) -> void:
	f.mover = Transform3D(Basis(Vector3.UP, deg_to_rad(graus)), Vector3.ZERO)
	_bloco(f, Vector3(0, 0, r - 0.004), Vector3(larga, alta, alto + 0.004), 0.004, tipo)
	if not uv.is_empty():
		var z := r + alto + 0.0004
		var x := larga - 0.005
		var y := alta - 0.005
		f.quad([Vector3(-x, -y, z), Vector3(-x, y, z), Vector3(x, y, z), Vector3(x, -y, z)], [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK], tipo,
			[Vector2(uv[0], uv[3]), Vector2(uv[0], uv[1]), Vector2(uv[2], uv[1]), Vector2(uv[2], uv[3])])
	f.mover = Transform3D.IDENTITY
