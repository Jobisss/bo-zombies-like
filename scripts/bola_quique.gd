class_name BolaQuique
extends Node3D
## O tiro da Ping & Pong do 2º turbo: uma bolinha com rabo de cometa na cor da pistola, um estouro de
## gibi onde ela bate e os letreiros (PING!, PONG!, a contagem da Partida Relâmpago e PONTO!).
## Só visual. Três desenhos opacos, sem luz e sem transparência: tudo anda na placa de vídeo, e o nó
## some quando não há nada no ar.

const BOLAS := 24
const ESTOUROS := 32
const LETRAS := 12
const VELOCIDADE := 70.0
const RABO := 0.055  # quantos segundos de caminho o rabo mostra
const NUNCA := Transform3D(Vector3(-99, 0.01, 0), Vector3.UP, Vector3(-99, 0.01, 0), Vector3.ZERO)
const PONTO := 2  # letreiro PONTO!; a contagem vem depois dele

## Bola e rabo numa malha só: cada anel fica um pouco atrás no caminho, então o rabo faz a curva.
## Coluna X da instância: nascimento, tempo de voo, altura do arco; coluna Z: o caminho; Y.x: raio.
## COLOR.r: 0 = Ping, 1 = Pong; COLOR.g = Partida Relâmpago (rabo de fogo).
const BOLA := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, shadows_disabled, fog_disabled;
instance uniform float t = 0.0;
varying vec3 cor;
varying flat vec3 tinta;
vec3 lugar(float k, vec3 rumo, float arco) {
	return rumo * k + vec3(0.0, arco * 4.0 * k * (1.0 - k), 0.0);
}
void vertex() {
	vec3 rumo = MODEL_MATRIX[2].xyz;
	float voo = max(MODEL_MATRIX[0].y, 0.001);
	float k = (t - MODEL_MATRIX[0].x) / voo;
	float arco = MODEL_MATRIX[0].z;
	float raio = MODEL_MATRIX[1].x;
	// UV.x = quanto este anel fica para trás (0 = bola, 1 = ponta do rabo)
	float meu = clamp(k - UV.x * %RABO% / voo, 0.0, 1.0);
	vec3 p = MODEL_MATRIX[3].xyz + lugar(meu, rumo, arco);
	vec3 frente = normalize(rumo + vec3(0.0, arco * 4.0 * (1.0 - 2.0 * meu), 0.0) + vec3(0.0001));
	vec3 lado = normalize(cross(frente, abs(frente.y) > 0.98 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 cima = cross(lado, frente);
	vec3 fora = lado * NORMAL.x + cima * NORMAL.y + frente * NORMAL.z;
	// some quando a ponta do rabo chega; a bola em si já virou estouro
	float vivo = step(0.0, k) * step(k, 1.0 + %RABO% / voo) * (UV.x < 0.01 ? step(k, 1.0) : 1.0);
	// fina perto do cano e maior longe: do tamanho certo na tela, sem tapar a mira
	float gorda = clamp(distance(p, CAMERA_POSITION_WORLD) * 0.20, 0.16, 1.9);
	VERTEX = (VIEW_MATRIX * vec4(p + fora * UV.y * raio * gorda * vivo, 1.0)).xyz;
	float luz = fora.y * 0.8 + 0.2;
	bool pong = COLOR.r > 0.5;
	vec3 rastro = pong ? vec3(0.36, 0.18, 0.92) : vec3(0.05, 0.62, 0.36);
	vec3 claro = pong ? vec3(0.66, 0.46, 1.0) : vec3(0.38, 1.0, 0.66);
	if (COLOR.g > 0.5) {
		rastro = pong ? vec3(0.08, 0.34, 1.0) : vec3(1.0, 0.20, 0.06);
		claro = pong ? vec3(0.24, 0.86, 1.0) : vec3(1.0, 0.66, 0.10);
	}
	tinta = rastro;
	cor = UV.x < 0.01 ? (luz > 0.55 ? vec3(1.0, 0.93, 0.74) : (luz > -0.15 ? vec3(1.0, 0.60, 0.14) : vec3(0.90, 0.34, 0.04)))
		: mix(claro, rastro, step(0.42, UV.x));
}
void fragment() {
	ALBEDO = cor;
}
"""
## Estouro de gibi de frente para a câmera: estrela cheia que abre e vira um aro que some ainda grosso.
## Coluna X: nascimento, duração, giro; Y.x: raio. COLOR.r: 0 = Ping, 1 = Pong.
const ESTOURO := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled;
instance uniform float t = 0.0;
varying flat vec3 borda;
varying float dentro;
varying flat float fura;
void vertex() {
	float k = (t - MODEL_MATRIX[0].x) / MODEL_MATRIX[0].y;
	float vivo = step(0.0, k) * step(k, 1.0);
	float g = MODEL_MATRIX[0].z + k * 0.5;
	float raio = MODEL_MATRIX[1].x * clamp(distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD) * 0.14, 0.7, 1.7) * (0.35 + 0.65 * (1.0 - pow(1.0 - clamp(k, 0.0, 1.0), 3.0)));
	vec2 v = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * VERTEX.xy * raio * vivo;
	// um palmo para a câmera, para não entrar no corpo de quem levou
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	c -= normalize(c) * min(0.28, length(c) * 0.3);
	VERTEX = c + vec3(v, 0.0);
	borda = COLOR.r > 0.5 ? vec3(0.45, 0.24, 1.0) : vec3(0.04, 0.72, 0.42);
	dentro = UV.y;
	fura = smoothstep(0.35, 1.0, k) * 0.62;
}
void fragment() {
	if (dentro < fura) discard;
	ALBEDO = dentro > 0.80 ? borda : (dentro > 0.46 ? vec3(1.0, 0.72, 0.16) : vec3(1.0, 0.97, 0.84));
}
"""
## Letreiro: quadro da textura que pula, segura e cai para trás. Coluna X: nascimento, duração, tombo;
## Y.x: altura em metros. COLOR.r: 0 = Ping, 1 = Pong, 0,5 = PONTO!; INSTANCE_CUSTOM.r: quadro.
const LETRA := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled;
instance uniform float t = 0.0;
uniform sampler2D letras : filter_linear_mipmap;
varying flat vec3 tom;
void vertex() {
	float k = (t - MODEL_MATRIX[0].x) / MODEL_MATRIX[0].y;
	float vivo = step(0.0, k) * step(k, 1.0);
	float abre = k < 0.16 ? mix(0.3, 1.25, k / 0.16) : mix(1.25, 1.0, smoothstep(0.16, 0.34, k));
	abre *= 1.0 - smoothstep(0.80, 1.0, k);
	float g = MODEL_MATRIX[0].z;
	vec2 v = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * VERTEX.xy * MODEL_MATRIX[1].x * abre * vivo;
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + vec3(0.0, 0.22 * smoothstep(0.0, 0.5, k), 0.0), 1.0)).xyz;
	c -= normalize(c) * min(0.45, length(c) * 0.3);
	// cresce com a distância, para dar para ler de longe
	VERTEX = c + vec3(v * clamp(length(c) * 0.17, 0.7, 2.6), 0.0);
	float q = floor(INSTANCE_CUSTOM.r + 0.5);
	UV = (vec2(mod(q, 4.0), floor(q / 4.0)) + UV) / vec2(4.0, 5.0);
	tom = COLOR.r > 0.75 ? vec3(0.70, 0.52, 1.0) : (COLOR.r > 0.25 ? vec3(1.0, 0.80, 0.16) : vec3(0.30, 1.0, 0.62));
}
void fragment() {
	vec3 g = texture(letras, UV, -0.7).rgb;
	if (g.g < 0.5) discard;
	ALBEDO = mix(vec3(0.035, 0.022, 0.06), mix(tom, vec3(1.0), 0.45 * step(fract(UV.y * 5.0), 0.50)), step(0.5, g.r));
}
"""

static var _malhas: Array[ArrayMesh] = []
static var _mats: Array[ShaderMaterial] = []

var _grupos: Array[MultiMeshInstance3D] = []
var _proximo: Array[int] = [0, 0, 0]
var _t := 0.0
var _ate := 0.0  # quando o último desenho acaba


func _init() -> void:
	_preparar()
	for i in 3:
		var g := _grupo(i, [BOLAS, ESTOUROS, LETRAS][i])
		add_child(g)
		_grupos.append(g)


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_acordar(_ate > _t)


## Parado e pequeno, para a placa de vídeo já conhecer as pinturas (VisualTurbo.aquecer).
static func amostra() -> Node3D:
	_preparar()
	var raiz := Node3D.new()
	for i in 3:
		var g := _grupo(i, 1)
		g.multimesh.set_instance_transform(0, Transform3D(Vector3(-0.5, 1000, 0), Vector3(0.1, 1, 0), Vector3(0, 0, 0.1), Vector3.ZERO))
		raiz.add_child(g)
	return raiz


## A bola sai de "de", chega em "ate" depois do voo e estoura. qual: 0 = Ping, 1 = Pong. Devolve o tempo de voo.
func lancar(de: Vector3, ate: Vector3, qual: int, forte := false, voo := 0.0, arco := 0.0) -> float:
	var longe := de.distance_to(ate)
	if longe < 0.05:
		return 0.0
	_recomecar()
	if voo <= 0.0:
		voo = clampf(longe / VELOCIDADE, 0.045, 0.7)
	var raio := 0.115 if forte else 0.090
	_por(0, Transform3D(Basis(Vector3(_t, voo, arco), Vector3(raio, 1, 0), ate - de), de), Color(qual, float(forte), 0), Color(0, 0, 0))
	# sopro na boca do cano, no lugar do clarão das armas de pólvora
	_por(1, Transform3D(Basis(Vector3(_t, 0.07, randf() * TAU), Vector3(0.034, 1, 0), Vector3.BACK), de), Color(qual, 0, 0), Color(0, 0, 0))
	var estouro := raio * (4.4 if forte else 3.6)
	_por(1, Transform3D(Basis(Vector3(_t + voo, 0.24 if forte else 0.17, randf() * TAU), Vector3(estouro, 1, 0), Vector3.BACK), ate), Color(qual, 0, 0), Color(0, 0, 0))
	_ate = maxf(_ate, _t + voo + maxf(RABO, 0.24))
	_acordar(true)
	return voo


## quadro: 0 = PING!, 1 = PONG!, PONTO, ou PONTO + n para o número n (1 a 14).
func escrever(onde: Vector3, quadro: int, altura: float, dura := 0.5, espera := 0.0) -> void:
	_recomecar()
	# cor da pistola que bateu: a Ping fica com os números ímpares
	var cor := 0.5 if quadro == PONTO else (float(quadro) if quadro < PONTO else float((quadro - PONTO) % 2 == 0))
	_por(2, Transform3D(Basis(Vector3(_t + espera, dura, randf_range(-0.12, 0.12)), Vector3(altura, 1, 0), Vector3.BACK), onde),
		Color(cor, 0, 0), Color(quadro, 0, 0))
	_ate = maxf(_ate, _t + espera + dura)
	_acordar(true)


func _recomecar() -> void:
	if _ate <= _t:
		_t = 0.0  # do zero, para o tempo não perder a precisão


func _por(grupo: int, lugar: Transform3D, cor: Color, extra: Color) -> void:
	var mm := _grupos[grupo].multimesh
	var i := _proximo[grupo]
	mm.set_instance_transform(i, lugar)
	mm.set_instance_color(i, cor)
	mm.set_instance_custom_data(i, extra)
	_proximo[grupo] = (i + 1) % mm.instance_count


func _process(dt: float) -> void:
	_t += dt
	if _t >= _ate:
		_ate = 0.0
		_acordar(false)
		# ninguém pode renascer quando o relógio voltar a zero
		for g in _grupos:
			for i in g.multimesh.instance_count:
				g.multimesh.set_instance_transform(i, NUNCA)
	for g in _grupos:
		g.set_instance_shader_parameter("t", _t)


func _acordar(sim: bool) -> void:
	visible = sim
	set_process(sim)


static func _grupo(qual: int, quantos: int) -> MultiMeshInstance3D:
	var g := MultiMeshInstance3D.new()
	g.material_override = _mats[qual]
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as peças andam na placa de vídeo, longe da origem: sem isto a câmera deixaria de desenhar
	g.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	g.multimesh = MultiMesh.new()
	g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	g.multimesh.use_colors = true
	g.multimesh.use_custom_data = true
	g.multimesh.mesh = _malhas[qual]
	g.multimesh.instance_count = quantos
	for i in quantos:
		g.multimesh.set_instance_transform(i, NUNCA)
		g.multimesh.set_instance_color(i, Color.BLACK)
	return g


static func _preparar() -> void:
	if not _malhas.is_empty():
		return
	for codigo: String in [BOLA, ESTOURO, LETRA]:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = codigo.replace("%RABO%", "%.3f" % RABO)
		_mats.append(m)
	_mats[2].set_shader_parameter("letras", preload("res://dados/armas_tex/pingpong_letras.png"))
	_malhas = [_malha_bola(), _malha_estouro(), _malha_letra()]


## NORMAL = para que lado o ponto sai do caminho; UV = (atraso, raio).
static func _malha_bola() -> ArrayMesh:
	const L := 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anel := func(aneis: Array) -> void:
		for i in aneis.size() - 1:
			for k in L:
				for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
					var a: Array = aneis[int(q[0])]  # [atraso, raio, ângulo da frente]
					var g: float = TAU * float(q[1]) / L
					var c := cos(float(a[2]))
					st.set_normal(Vector3(cos(g) * c, sin(g) * c, sin(float(a[2]))))
					st.set_uv(Vector2(a[0], a[1]))
					st.add_vertex(Vector3(cos(g) * c, sin(g) * c, sin(float(a[2]))))
	var casca: Array = []
	for j in 6:
		casca.append([0.0, 1.0, PI * 0.5 - PI * j / 5.0])
	anel.call(casca)
	var rabo: Array = []
	for j in 6:
		var u := j / 5.0
		rabo.append([maxf(u, 0.02), 0.80 * pow(1.0 - u, 0.8), 0.0])
	anel.call(rabo)
	return st.commit()


## Doze pontas desiguais; UV.y = 0 no meio e 1 na beirada.
static func _malha_estouro() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ponta := func(i: int) -> Vector3:
		var a := TAU * i / 16.0
		return Vector3(cos(a), sin(a), 0) * (0.60 if i % 2 == 1 else [1.0, 0.82, 0.94, 0.78][(i / 2) % 4])
	for i in 16:
		st.set_uv(Vector2.ZERO)
		st.add_vertex(Vector3.ZERO)
		for k in [i, i + 1]:
			st.set_uv(Vector2(0, 1))
			st.add_vertex(ponta.call(k % 16))
	return st.commit()


## Um quadro de 2 por 1, com o pé da letra um pouco abaixo da origem.
static func _malha_letra() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_uv(q)
		st.add_vertex(Vector3((q.x - 0.5) * 2.0, 0.5 - q.y, 0))
	return st.commit()
