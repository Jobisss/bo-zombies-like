class_name ModeloPistolaOuro
extends Node3D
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
const VAZIO := Vector2(0.98, 0.98)

const SHADER := """shader_type spatial;
render_mode blend_mix, cull_back, specular_disabled;
uniform sampler2D gravura : filter_linear_mipmap;
uniform float febre = 0.0;
varying vec3 p;
varying vec3 nm;
// cinco tons por material, do escuro ao brilho
const vec3 TONS[30] = vec3[30](
	vec3(0.45, 0.22, 0.09), vec3(0.76, 0.49, 0.12), vec3(0.94, 0.70, 0.17), vec3(1.0, 0.85, 0.36), vec3(1.0, 0.97, 0.78),
	vec3(0.33, 0.15, 0.09), vec3(0.55, 0.31, 0.10), vec3(0.74, 0.48, 0.14), vec3(0.90, 0.68, 0.27), vec3(1.0, 0.89, 0.56),
	vec3(0.17, 0.08, 0.25), vec3(0.24, 0.12, 0.35), vec3(0.32, 0.17, 0.47), vec3(0.42, 0.25, 0.60), vec3(0.70, 0.52, 0.88),
	vec3(0.62, 0.49, 0.58), vec3(0.80, 0.68, 0.72), vec3(0.95, 0.87, 0.82), vec3(1.0, 0.95, 0.88), vec3(1.0, 1.0, 1.0),
	vec3(0.09, 0.06, 0.12), vec3(0.14, 0.10, 0.18), vec3(0.22, 0.17, 0.27), vec3(0.33, 0.27, 0.40), vec3(0.62, 0.56, 0.70),
	vec3(0.86, 0.55, 0.17), vec3(1.0, 0.78, 0.30), vec3(1.0, 0.92, 0.66), vec3(1.0, 0.96, 0.78), vec3(1.0, 1.0, 0.94));
vec3 cor_de(int tipo, float t) {
	int k = t > 0.86 ? 4 : (t > 0.60 ? 3 : (t > 0.34 ? 2 : (t > 0.14 ? 1 : 0)));
	return pow(TONS[tipo * 5 + k], vec3(2.2));
}
void vertex() { p = VERTEX; nm = NORMAL; }
void fragment() {
	int tipo = int(COLOR.r * 8.0 + 0.5);
	vec3 n = normalize(NORMAL);
	vec3 mundo = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// tom pela altura da face no mundo e um pouco pelo lado: ouro claro em cima, quente embaixo
	float t = 0.50 + mundo.y * 0.36 + n.x * -0.05 + n.z * 0.03;
	// reflexo em faixas inclinadas que correm pela peça quando a arma mexe
	vec3 r = reflect(-VIEW, n);
	float f = fract(p.z * 5.2 - p.y * 2.0 + r.x * 1.1 + r.y * 0.7);
	float lustro = step(0.60, f) * step(f, 0.80) + step(0.86, f) * step(f, 0.90);
	bool ouro = tipo <= 1;
	t += lustro * (ouro ? 0.27 : 0.0);
	// filete claro nas quinas arredondadas viradas para cima ou para o lado
	t += (ouro ? 0.45 : 0.0) * step(0.62, COLOR.g) * step(-0.35, mundo.y);
	// brilho que varre a arma de tempos em tempos
	float varre = fract(TIME * 0.22) * 6.0 - (p.z - p.y * 0.38 + 0.36) * 2.6;
	t += (tipo == 4 ? 0.0 : 0.5) * step(0.0, varre) * step(varre, 0.075);
	vec3 cor = cor_de(tipo, t);
	if (tipo == 3) {
		// madrepérola: veios largos creme, rosa e menta
		float v = fract(p.y * 13.0 + sin(p.z * 55.0) * 0.30 + sin(p.y * 90.0) * 0.10 + r.x * 0.35);
		vec3 veio = v < 0.30 ? vec3(0.98, 0.80, 0.80) : (v < 0.48 ? vec3(0.80, 0.93, 0.87) : (v < 0.60 ? vec3(0.86, 0.80, 0.95) : vec3(1.0, 0.95, 0.86)));
		cor = pow(veio, vec3(2.2)) * (t > 0.34 ? 1.0 : 0.62);
	}
	vec3 g = texture(gravura, UV, -1.3).rgb * step(0.6, abs(normalize(nm).x));
	cor = mix(cor, pow(vec3(0.27, 0.10, 0.12), vec3(2.2)), g.b);
	cor = mix(cor, cor_de(2, t * 0.9), g.r);
	cor = mix(cor, cor_de(5, max(t, 0.5)), g.g);
	// Febre do Ouro: o esmalte vira ouro derretido, correndo da coronha para a boca
	float derrete = max(g.r, tipo == 2 ? 1.0 : 0.0) * (1.0 - g.g);
	float onda = sin(p.z * 70.0 + p.y * 30.0 + TIME * 11.0) + sin(p.z * 31.0 - p.y * 55.0 + TIME * 6.0);
	vec3 quente = onda > 0.9 ? vec3(1.0, 0.70, 0.12) : (onda > -0.3 ? vec3(1.0, 0.33, 0.03) : vec3(0.72, 0.10, 0.02));
	cor = mix(cor, quente, derrete * febre);
	ALBEDO = cor;
	float acesa = max(derrete, max(g.g, tipo == 5 ? 1.0 : 0.0));
	EMISSION = cor * mix(tipo == 5 ? 0.85 : 0.62, 1.15, acesa * febre);
}
void light() {
	// o tom já vem pintado: a luz do lugar só clareia ou escurece por igual
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * (0.34 + 0.16 * max(dot(NORMAL, LIGHT), 0.0));
}
"""

static var _malhas := {}
static var _shader: Shader
static var _gravura: ImageTexture

## 0 a 1: as fibras gravadas acendem (tecla G).
var febre := 0.0
var _recuo := 0.0
var _mat: ShaderMaterial
var _ferrolho: MeshInstance3D
var _cao: MeshInstance3D


func _init() -> void:
	name = "PistolaOuro"
	if _malhas.is_empty():
		_malhas = {"Corpo": _corpo(), "Ferrolho": _fazer_ferrolho(), "Cao": _fazer_cao()}
		_shader = Shader.new()
		_shader.code = SHADER
		# os .import não vão para o git: as cópias menores são feitas aqui, senão os filetes serrilham
		var img := preload("res://dados/armas_tex/pistola_ouro.png").get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		_gravura = ImageTexture.create_from_image(img)
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("gravura", _gravura)
	_parte("Corpo")
	_ferrolho = _parte("Ferrolho")
	_cao = _parte("Cao")
	_cao.position = EIXO_CAO


func _parte(nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = _malhas[nome]
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Tiro: o ferrolho recua, arma o cão e volta.
func disparar() -> void:
	_recuo = 1.0


func _process(dt: float) -> void:
	if _recuo > 0.0:
		_recuo = maxf(_recuo - dt * 7.5, 0.0)
		# vai para trás de uma vez e volta macio
		_ferrolho.position.z = CURSO * smoothstep(0.0, 0.75, _recuo)
		_cao.rotation.x = GIRO_CAO * smoothstep(0.0, 0.5, _recuo)
	var brilho: float = _mat.get_shader_parameter("febre") if _mat.get_shader_parameter("febre") != null else 0.0
	if not is_equal_approx(brilho, febre):
		_mat.set_shader_parameter("febre", move_toward(brilho, febre, dt * 4.0))


# ------------------------------------------------------------------ malhas
static func _novo() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _fechar(st: SurfaceTool) -> ArrayMesh:
	st.index()
	return st.commit()


static func _corpo() -> ArrayMesh:
	var st := _novo()
	# armação: trilho embaixo do cano, frente inclinada, rabo de castor atrás
	_macio(st, [
		Vector3(-0.262, -0.016, 0.004), Vector3(-0.249, -0.049, 0.010), Vector3(-0.100, -0.049, 0.012), Vector3(-0.088, -0.041, 0.010),
		Vector3(0.050, -0.041, 0.012), Vector3(0.064, -0.050, 0.010), Vector3(0.090, -0.037, 0.010), Vector3(0.078, -0.016, 0.009),
	], 0.0, 0.034, 0.009, OURO_VELHO)
	# cano pesado, com o trilho de mira em cima
	_macio(st, [
		Vector3(-0.120, -0.022, 0.012), Vector3(-0.330, -0.022, 0.012), Vector3(-0.330, 0.036, 0.016), Vector3(-0.120, 0.036, 0.016),
	], 0.0, 0.029, 0.015, OURO, "cano", 4)
	_macio(st, [
		Vector3(-0.150, 0.030, 0.0), Vector3(-0.350, 0.030, 0.0), Vector3(-0.343, 0.0465, 0.004), Vector3(-0.150, 0.046, 0.0),
	], 0.0, 0.011, 0.004, OURO_VELHO, "", 2)
	# freio de boca: bloco gordo, inclinado atrás como o ferrolho, com a garganta escura
	_macio(st, [
		Vector3(-0.308, -0.027, 0.009), Vector3(-0.352, -0.027, 0.011), Vector3(-0.352, 0.041, 0.014), Vector3(-0.282, 0.041, 0.010),
	], 0.0, 0.034, 0.011, OURO, "cano", 4)
	_torno(st, 0.008, [[-0.350, 0.0235], [-0.3555, 0.0225], [-0.3570, 0.0200], [-0.3555, 0.0170]], LETRA, 18)
	_torno(st, 0.008, [[-0.3555, 0.0170], [-0.3528, 0.0155], [-0.3528, 0.0]], METAL, 18)
	# massa de mira com ponto claro virado para o jogador
	_macio(st, [
		Vector3(-0.334, 0.044, 0.0), Vector3(-0.327, 0.0605, 0.002), Vector3(-0.319, 0.0605, 0.002), Vector3(-0.309, 0.044, 0.0),
	], 0.0, 0.0045, 0.0015, OURO, "", 2)
	_bola(st, Vector3(0, 0.0555, -0.3165), 0.0033, LETRA)
	# guarda-mato: um arco só, mais fino embaixo, e o gatilho
	_tubo(st, [Vector2(-0.098, -0.044), Vector2(-0.106, -0.066), Vector2(-0.100, -0.088), Vector2(-0.078, -0.099),
		Vector2(-0.050, -0.099), Vector2(-0.026, -0.090), Vector2(-0.012, -0.074)], 0.0105, 0.0062, OURO)
	_tubo(st, [Vector2(-0.050, -0.040), Vector2(-0.046, -0.056), Vector2(-0.050, -0.070), Vector2(-0.060, -0.080)], 0.0060, 0.0050, ESMALTE)
	# cabo: alma de ouro, talas de madrepérola com medalha, sapata
	_macio(st, [
		Vector3(-0.026, -0.036, 0.004), Vector3(-0.018, -0.075, 0.03), Vector3(0.004, -0.140, 0.006), Vector3(0.078, -0.140, 0.008),
		Vector3(0.060, -0.080, 0.05), Vector3(0.060, -0.036, 0.006),
	], 0.0, 0.029, 0.011, OURO_VELHO)
	for lado in [-1.0, 1.0]:
		_macio(st, [
			Vector3(-0.012, -0.050, 0.008), Vector3(-0.007, -0.078, 0.02), Vector3(0.012, -0.133, 0.007), Vector3(0.067, -0.133, 0.009),
			Vector3(0.050, -0.080, 0.04), Vector3(0.050, -0.050, 0.009),
		], lado * 0.028, 0.0075, 0.006, PEROLA)
		_disco(st, lado, Vector2(0.028, -0.116), 0.0115, 0.0340, 0.0385, OURO)
		_disco(st, lado, Vector2(0.028, -0.116), 0.0085, 0.0380, 0.0390, ESMALTE)
		_disco(st, lado, Vector2(0.028, -0.116), 0.0048, 0.0388, 0.0400, LETRA)
	_macio(st, [
		Vector3(-0.004, -0.137, 0.004), Vector3(-0.006, -0.154, 0.007), Vector3(0.086, -0.154, 0.008), Vector3(0.081, -0.137, 0.005),
	], 0.0, 0.036, 0.0075, OURO)
	return _fechar(st)


static func _fazer_ferrolho() -> ArrayMesh:
	var st := _novo()
	# frente e traseira inclinadas como as letras, ombros redondos
	_macio(st, [
		Vector3(-0.196, -0.020, 0.010), Vector3(-0.170, 0.049, 0.014), Vector3(0.050, 0.049, 0.014), Vector3(0.077, 0.018, 0.018),
		Vector3(0.074, -0.020, 0.010),
	], 0.0, 0.040, 0.014, OURO, "ferrolho", 5, 0.20)
	# nervura em cima, continuando o trilho do cano, e o rasgo do cão atrás
	_macio(st, [
		Vector3(-0.158, 0.044, 0.0), Vector3(-0.150, 0.0525, 0.004), Vector3(0.016, 0.0525, 0.0), Vector3(0.016, 0.044, 0.0),
	], 0.0, 0.011, 0.003, OURO_VELHO, "", 2)
	_macio(st, [
		Vector3(0.048, 0.030, 0.0), Vector3(0.058, 0.0435, 0.004), Vector3(0.0790, 0.0180, 0.012), Vector3(0.0765, -0.0150, 0.004), Vector3(0.060, -0.0150, 0.0),
	], 0.0, 0.0125, 0.002, ESMALTE, "", 2)
	# alça de mira: dois ombros com pontos claros
	_macio(st, [
		Vector3(0.012, 0.046, 0.0), Vector3(0.022, 0.0560, 0.003), Vector3(0.046, 0.0560, 0.003), Vector3(0.050, 0.046, 0.0),
	], 0.0, 0.021, 0.003, OURO_VELHO, "", 2)
	for lado in [-1.0, 1.0]:
		_macio(st, [
			Vector3(0.026, 0.054, 0.0), Vector3(0.031, 0.0635, 0.002), Vector3(0.045, 0.0635, 0.002), Vector3(0.047, 0.054, 0.0),
		], lado * 0.0140, 0.0065, 0.002, OURO_VELHO, "", 2)
		_bola(st, Vector3(lado * 0.0140, 0.0585, 0.0455), 0.0034, LETRA)
		_letras(st, lado, 0.0398)
	return _fechar(st)


## Cão com esporão para o polegar, na origem do eixo dele.
static func _fazer_cao() -> ArrayMesh:
	var st := _novo()
	_macio(st, [
		Vector3(-0.006, -0.014, 0.004), Vector3(-0.002, 0.012, 0.010), Vector3(0.008, 0.0265, 0.008), Vector3(0.0265, 0.0315, 0.004),
		Vector3(0.0285, 0.0235, 0.004), Vector3(0.0165, 0.0145, 0.008), Vector3(0.0165, -0.012, 0.005),
	], 0.0, 0.0085, 0.0035, OURO)
	return _fechar(st)


## "RD" em relevo, inclinado, sem espelhar no lado direito.
static func _letras(st: SurfaceTool, lado: float, x: float) -> void:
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
			_face(st, topo, fora, LETRA)
			var meio := Vector3.ZERO
			for v in topo:
				meio += v / topo.size()
			for k in base.size():
				var j := (k + 1) % base.size()
				var n := (topo[j] - topo[k]).cross(fora).normalized()
				if n.dot(topo[k] - meio) < 0.0:
					n = -n
				_quad(st, [base[k], base[j], topo[j], topo[k]], [n, n, n, n], OURO_VELHO)


# ------------------------------------------------------------------ ferramentas de forma
static func _vert(st: SurfaceTool, v: Vector3, n: Vector3, tipo: int, uv := VAZIO, borda := 0.0) -> void:
	st.set_color(Color(tipo / 8.0, borda, 0))
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(v)


## Triângulo com normais prontas; a ordem sai das normais.
static func _tri(st: SurfaceTool, v: Array, n: Array, tipo: int, uv: Array = [VAZIO, VAZIO, VAZIO],
		borda: Array = [0.0, 0.0, 0.0]) -> void:
	var face: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
	if face.length_squared() < 1e-16:
		return
	for k in ([0, 2, 1] if face.dot(n[0] + n[1] + n[2]) > 0.0 else [0, 1, 2]):
		_vert(st, v[k], n[k], tipo, uv[k], borda[k])


static func _quad(st: SurfaceTool, v: Array, n: Array, tipo: int, uv: Array = [VAZIO, VAZIO, VAZIO, VAZIO],
		borda: Array = [0.0, 0.0, 0.0, 0.0]) -> void:
	_tri(st, [v[0], v[1], v[2]], [n[0], n[1], n[2]], tipo, [uv[0], uv[1], uv[2]], [borda[0], borda[1], borda[2]])
	_tri(st, [v[0], v[2], v[3]], [n[0], n[2], n[3]], tipo, [uv[0], uv[2], uv[3]], [borda[0], borda[2], borda[3]])


static func _face(st: SurfaceTool, v: Array[Vector3], n: Vector3, tipo: int) -> void:
	for i in range(1, v.size() - 1):
		_tri(st, [v[0], v[i], v[i + 1]], [n, n, n], tipo)


static func _uv(regiao: String, z: float, y: float) -> Vector2:
	if regiao == "":
		return VAZIO
	var r: Array = REGIOES[regiao]
	return Vector2(lerpf(r[4], r[6], inverse_lerp(r[0], r[1], z)), lerpf(r[7], r[5], inverse_lerp(r[2], r[3], y)))


## Contorno visto de lado (z, y, raio do canto) encolhido em "dentro", com os cantos em arco.
## Devolve [pontos, normais], sempre com a mesma quantidade para o mesmo desenho.
static func _contorno(cantos: Array, dentro: float) -> Array:
	const ARCO := 5
	var n := cantos.size()
	var area := 0.0
	for i in n:
		var a: Vector3 = cantos[i]
		var b: Vector3 = cantos[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	var sinal := signf(area)
	var pts := PackedVector2Array()
	var nor := PackedVector2Array()
	for i in n:
		var c := Vector2(cantos[i].x, cantos[i].y)
		var d0 := (c - Vector2(cantos[i - 1].x, cantos[i - 1].y)).normalized()
		var prox: Vector3 = cantos[(i + 1) % n]
		var d1 := (Vector2(prox.x, prox.y) - c).normalized()
		var n0 := Vector2(d0.y, -d0.x) * sinal
		var n1 := Vector2(d1.y, -d1.x) * sinal
		var m := (n0 + n1) / (1.0 + n0.dot(n1))  # canto do contorno encolhido
		var q := c - m * dentro
		var convexo := d0.cross(d1) * sinal > 0.0
		var raio: float = maxf(cantos[i].z - dentro, 0.0) if convexo else float(cantos[i].z) + dentro
		var centro := q - m * raio if convexo else q + m * raio
		var ang := n0.angle_to(n1)
		for k in ARCO + 1:
			var nn := n0.rotated(ang * k / ARCO)
			pts.append(centro + nn * raio if convexo else centro - nn * raio)
			nor.append(nn)
	return [pts, nor]


## Peça gorda: o contorno de lado com espessura 2 * meia em volta de x, e a borda arredondada.
## afina: quanto a peça estreita do meio para cima.
static func _macio(st: SurfaceTool, cantos: Array, x: float, meia: float, borda: float, tipo: int,
		regiao := "", passos := 3, afina := 0.0) -> void:
	var y1 := -INF
	for c: Vector3 in cantos:
		y1 = maxf(y1, c.y)
	var aneis: Array = []
	for j in passos + 1:
		var a := PI * 0.5 * j / passos
		var c := _contorno(cantos, borda * (1.0 - cos(a)))
		aneis.append([c[0], c[1], meia - borda + borda * sin(a), a])
	var estreita := func(v: Vector3, n: Vector3) -> Array:
		if afina <= 0.0:
			return [v, n]
		var alto := clampf(v.y / y1, 0.0, 1.0)
		var f := 1.0 - afina * alto * alto
		return [Vector3(v.x * f, v.y, v.z), Vector3(n.x, n.y + absf(n.x) * 2.0 * afina * alto * meia / y1, n.z).normalized()]
	var faz := func(j: int, i: int, lado: float) -> Array:
		var anel: Array = aneis[j]
		var q: Vector2 = anel[0][i]
		var nn: Vector2 = anel[1][i]
		var cosseno := cos(float(anel[3]))
		var vn: Array = estreita.call(Vector3(lado * float(anel[2]), q.y, q.x), Vector3(lado * sin(float(anel[3])), nn.y * cosseno, nn.x * cosseno))
		return [vn[0] + Vector3(x, 0, 0), vn[1], _uv(regiao, q.x, q.y)]
	var total: int = (aneis[0][0] as PackedVector2Array).size()
	for i in total:
		var k := (i + 1) % total
		var a: Array = faz.call(0, i, -1.0)
		var b: Array = faz.call(0, k, -1.0)
		var c: Array = faz.call(0, k, 1.0)
		var d: Array = faz.call(0, i, 1.0)
		_quad(st, [a[0], b[0], c[0], d[0]], [a[1], b[1], c[1], d[1]], tipo)
		for lado in [-1.0, 1.0]:
			for j in passos:
				a = faz.call(j, i, lado)
				b = faz.call(j, k, lado)
				c = faz.call(j + 1, k, lado)
				d = faz.call(j + 1, i, lado)
				var claro0 := 1.0 if j == passos / 2 else 0.0
				var claro1 := 1.0 if j + 1 == passos / 2 else 0.0
				_quad(st, [a[0], b[0], c[0], d[0]], [a[1], b[1], c[1], d[1]], tipo, [a[2], b[2], c[2], d[2]], [claro0, claro0, claro1, claro1])
	# tampa: pontos repetidos (canto sem raio) atrapalham a triangulação
	var limpos := PackedVector2Array()
	var idx: Array[int] = []
	for i in total:
		var q: Vector2 = aneis[passos][0][i]
		if limpos.is_empty() or (q.distance_to(limpos[-1]) > 1e-5 and (i < total - 1 or q.distance_to(limpos[0]) > 1e-5)):
			limpos.append(q)
			idx.append(i)
	var tris := Geometry2D.triangulate_polygon(limpos)
	for lado in [-1.0, 1.0]:
		for t in range(0, tris.size(), 3):
			var v: Array = [faz.call(passos, idx[tris[t]], lado), faz.call(passos, idx[tris[t + 1]], lado), faz.call(passos, idx[tris[t + 2]], lado)]
			_tri(st, [v[0][0], v[1][0], v[2][0]], [v[0][1], v[1][1], v[2][1]], tipo, [v[0][2], v[1][2], v[2][2]])


## Peça de torno em volta de Z na altura y: [[z, raio], ...] da parte de fora para dentro.
static func _torno(st: SurfaceTool, y: float, perfil: Array, tipo: int, lados: int) -> void:
	for s in perfil.size() - 1:
		var a := Vector2(perfil[s][0], perfil[s][1])
		var b := Vector2(perfil[s + 1][0], perfil[s + 1][1])
		var d := (b - a).normalized()
		var nr := -d.x
		var nz := d.y
		for i in lados:
			var v: Array = []
			var n: Array = []
			for q: Array in [[a, i], [a, i + 1], [b, i + 1], [b, i]]:
				var ang := TAU * float(q[1]) / lados
				var raio := Vector3(cos(ang), sin(ang), 0)
				v.append(Vector3(0, y, 0) + raio * (q[0] as Vector2).y + Vector3(0, 0, (q[0] as Vector2).x))
				n.append((raio * nr + Vector3(0, 0, nz)).normalized())
			_quad(st, v, n, tipo)


## Tubo achatado que segue um caminho visto de lado (z, y). rx = meia largura, ry = meia espessura.
static func _tubo(st: SurfaceTool, pts: Array, rx: float, ry: float, tipo: int) -> void:
	const LADOS := 8
	var fechado: bool = (pts[0] as Vector2).distance_to(pts[-1]) < 1e-4
	var caminho := Curve2D.new()
	for i in pts.size():
		var antes: Vector2 = pts[i - 1] if i > 0 else (pts[-2] if fechado else pts[0])
		var depois: Vector2 = pts[i + 1] if i < pts.size() - 1 else (pts[1] if fechado else pts[-1])
		var tan := (depois - antes) / 6.0
		caminho.add_point(pts[i], -tan, tan)
	var passos := (pts.size() - 1) * 2
	var aneis: Array = []
	for s in passos + 1:
		var u := float(s) / passos * (pts.size() - 1)
		var i := mini(int(u), pts.size() - 2)
		var c := caminho.sample(i, u - i)
		var t := (caminho.sample(i, minf(u - i + 0.02, 1.0)) - caminho.sample(i, maxf(u - i - 0.02, 0.0))).normalized()
		var lado := Vector2(-t.y, t.x)
		var v: Array = []
		var n: Array = []
		for k in LADOS + 1:
			var ang := TAU * k / LADOS
			var fora := lado * sin(ang)
			v.append(Vector3(cos(ang) * rx, c.y + fora.y * ry, c.x + fora.x * ry))
			n.append(Vector3(cos(ang) / rx, fora.y / ry, fora.x / ry).normalized())
		aneis.append([v, n])
	for s in passos:
		for k in LADOS:
			var a: Array = aneis[s]
			var b: Array = aneis[s + 1]
			_quad(st, [a[0][k], a[0][k + 1], b[0][k + 1], b[0][k]], [a[1][k], a[1][k + 1], b[1][k + 1], b[1][k]], tipo)
	if not fechado:
		for ponta in [0, passos]:
			var anel: Array = aneis[ponta]
			var viz: Array = aneis[1 if ponta == 0 else passos - 1]
			var fora: Vector3 = (anel[0][0] - viz[0][0]).normalized()
			for k in range(1, LADOS - 1):
				_tri(st, [anel[0][0], anel[0][k], anel[0][k + 1]], [fora, fora, fora], tipo)


## Medalha redonda na lateral, de x0 a x1.
static func _disco(st: SurfaceTool, lado: float, c: Vector2, raio: float, x0: float, x1: float, tipo: int) -> void:
	const LADOS := 14
	for i in LADOS:
		var a := Vector2.from_angle(TAU * i / LADOS)
		var b := Vector2.from_angle(TAU * (i + 1) / LADOS)
		var na := Vector3(0, a.y, a.x)
		var nb := Vector3(0, b.y, b.x)
		var meio := Vector3(0, c.y, c.x)
		var fora := Vector3(lado, 0, 0)
		var p0 := meio + na * raio
		var p1 := meio + nb * raio
		_quad(st, [p0 + fora * x0, p1 + fora * x0, p1 + fora * x1, p0 + fora * x1], [na, nb, nb, na], tipo)
		_tri(st, [meio + fora * x1, p0 + fora * x1, p1 + fora * x1], [fora, fora, fora], tipo)


static func _bola(st: SurfaceTool, c: Vector3, raio: float, tipo: int) -> void:
	const L := 8
	const A := 4
	for i in A:
		for k in L:
			var n: Array = []
			for q: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var fi := PI * float(q[0]) / A
				var te := TAU * float(q[1]) / L
				n.append(Vector3(sin(fi) * cos(te), cos(fi), sin(fi) * sin(te)))
			_quad(st, n.map(func(v: Vector3) -> Vector3: return c + v * raio), n, tipo)
