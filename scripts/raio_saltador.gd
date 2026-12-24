class_name RaioSaltador
extends Node3D
## O tiro das pistolas de raio (Ping & Pong do 2º turbo): um raio de gibi em ziguezague, com galhos, que
## muda de forma enquanto some, e um estouro pequeno onde bate. Serve para o tiro, para o salto entre
## criaturas e para os raios que caem na Partida Relâmpago.
## Só visual e sem luz: tudo anda na placa de vídeo, e o nó some quando não há nada no ar. São pintados
## por cima do Contorno (o traço de nanquim engolia a fita fina), por isso não escrevem profundidade.

const RAIOS := 32
const ESTOUROS := 32
const NUNCA := Transform3D(Vector3(-99, 0.01, 0), Vector3.UP, Vector3(-99, 0.01, 0), Vector3.ZERO)
enum { TIRO, SALTO, QUEDA, ELO }  # ELO: a faísca entre as duas pistolas, sem estouro
const DURA := [0.13, 0.18, 0.24, 0.12]
const GROSSO := [0.062, 0.066, 0.120, 0.050]
const ESTOURO_RAIO := [0.26, 0.24, 0.36]

## Fita virada para a câmera. Coluna X da instância: nascimento, duração, semente; coluna Z: o
## caminho; Y: meia largura e o quanto o ziguezague abre. COLOR.r: 0 = Ping, 1 = Pong.
## UV.x = lugar no raio (0 a 1), UV.y = lado (-1 ou 1), UV2.x = galho (0 = tronco), UV2.y = lugar no galho.
const RAIO := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
instance uniform float t = 0.0;
varying flat vec3 borda;
varying float lado;
const float NOS = 13.0;
float sorte(float a, float b) {
	return fract(sin(a * 12.9898 + b * 78.233) * 43758.5453) * 2.0 - 1.0;
}
// k = lugar na tela; perto = distâncias das duas pontas até a câmera. Os nós ficam espaçados por igual
// para quem olha: sem isto o tiro, que sai colado na câmera, parecia uma linha reta.
vec3 no(float k, vec3 rumo, vec3 x, vec3 y, float abre, float semente, vec2 perto) {
	// quinas alternadas: o raio vai e volta, e as pontas ficam presas no lugar
	float i = floor(k * NOS + 0.5);
	float solta = min(k * 6.0, 1.0) * min((1.0 - k) * 6.0, 1.0);
	float vai = mod(i, 2.0) * 2.0 - 1.0;
	float longe = perto.x * perto.y / mix(perto.y, perto.x, k);
	return rumo * (k * perto.x / mix(perto.y, perto.x, k))
		+ (x * (vai * 0.6 + sorte(i, semente)) + y * sorte(i + 31.0, semente)) * abre * solta * longe / max(perto.x, perto.y);
}
void vertex() {
	float idade = t - MODEL_MATRIX[0].x;
	float k = idade / MODEL_MATRIX[0].y;
	float vivo = step(0.0, k) * step(k, 1.0);
	// três formas diferentes enquanto some
	float semente = MODEL_MATRIX[0].z + floor(k * 3.0) * 7.13;
	vec3 de = MODEL_MATRIX[3].xyz;
	vec3 rumo = MODEL_MATRIX[2].xyz;
	vec3 frente = normalize(rumo + vec3(0.0001));
	vec3 x = normalize(cross(frente, abs(frente.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 y = cross(x, frente);
	float abre = MODEL_MATRIX[1].y;
	float passo = 1.0 / NOS;
	vec2 perto = max(vec2(distance(de, CAMERA_POSITION_WORLD), distance(de + rumo, CAMERA_POSITION_WORLD)), vec2(0.3));
	vec3 p; vec3 anda;
	float fina = 1.0;
	if (UV2.x < 0.5) {
		p = no(UV.x, rumo, x, y, abre, semente, perto);
		anda = no(min(UV.x + passo, 1.0), rumo, x, y, abre, semente, perto) - no(max(UV.x - passo, 0.0), rumo, x, y, abre, semente, perto);
		fina = 1.0 - 0.35 * UV.x;
	} else {
		// galho: sai de um nó do tronco para o lado e vai afinando até a ponta
		float nasce = (UV2.x * 3.0 + floor(abs(sorte(UV2.x, semente)) * 2.0)) * passo;
		vec3 rumo2 = normalize(frente * 0.9 + x * sorte(UV2.x + 5.0, semente) * 1.4 + y * sorte(UV2.x + 9.0, semente) * 1.4) * abre * 3.6 * perto.x * perto.y / mix(perto.y, perto.x, nasce) / max(perto.x, perto.y);
		float quina = (mod(floor(UV2.y * 3.0 + 0.5), 2.0) - 0.5) * length(rumo2) * 0.22 * step(0.1, UV2.y) * step(UV2.y, 0.9);
		p = no(nasce, rumo, x, y, abre, semente, perto) + rumo2 * UV2.y + y * quina;
		anda = rumo2;
		fina = 0.62 * (1.0 - UV2.y);
	}
	p += de;
	// fino perto do cano e mais largo longe: do tamanho certo na tela, sem tapar a mira
	float gordo = clamp(distance(p, CAMERA_POSITION_WORLD) * 0.17, 0.13, 2.2);
	// nasce grosso, afina e some
	float meia = MODEL_MATRIX[1].x * gordo * fina * mix(1.0, 0.30, clamp(k, 0.0, 1.0)) * vivo;
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec2 d = (VIEW_MATRIX * vec4(anda, 0.0)).xy;
	// na direção do olho a fita some de lado: usa também a mudança de profundidade
	d = d * -v.z + v.xy * (VIEW_MATRIX * vec4(anda, 0.0)).z;
	d = normalize(d + vec2(0.00001, 0.0));
	VERTEX = v + vec3(-d.y, d.x, 0.0) * meia * UV.y;
	lado = UV.y;
	borda = COLOR.r > 0.5 ? vec3(0.42, 0.14, 1.0) : vec3(0.0, 0.66, 0.52);
}
void fragment() {
	ALBEDO = abs(lado) < 0.50 ? vec3(1.0, 1.0, 0.92) : borda;
	ALPHA = 1.0;
}
"""
## Estouro de gibi de frente para a câmera: estrela que abre e vira um aro que some ainda grosso.
## Coluna X: nascimento, duração, giro; Y.x: raio. COLOR.r: 0 = Ping, 1 = Pong.
const ESTOURO := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
instance uniform float t = 0.0;
varying flat vec3 borda;
varying float dentro;
varying flat float fura;
void vertex() {
	float k = (t - MODEL_MATRIX[0].x) / MODEL_MATRIX[0].y;
	float vivo = step(0.0, k) * step(k, 1.0);
	float g = MODEL_MATRIX[0].z + floor(k * 3.0) * 2.1;
	float raio = MODEL_MATRIX[1].x * clamp(distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD) * 0.14, 0.7, 1.7) * (0.45 + 0.55 * (1.0 - pow(1.0 - clamp(k, 0.0, 1.0), 3.0)));
	vec2 v = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * VERTEX.xy * raio * vivo;
	// um palmo para a câmera, para não entrar no corpo de quem levou
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	c -= normalize(c) * min(0.28, length(c) * 0.3);
	VERTEX = c + vec3(v, 0.0);
	borda = COLOR.r > 0.5 ? vec3(0.42, 0.14, 1.0) : vec3(0.0, 0.66, 0.52);
	dentro = UV.y;
	fura = smoothstep(0.30, 1.0, k) * 0.66;
}
void fragment() {
	if (dentro < fura) discard;
	ALBEDO = dentro > 0.62 ? borda : vec3(1.0, 1.0, 0.92);
	ALPHA = 1.0;
}
"""

static var _malhas: Array[ArrayMesh] = []
static var _mats: Array[ShaderMaterial] = []

var _grupos: Array[MultiMeshInstance3D] = []
var _proximo: Array[int] = [0, 0]
var _t := 0.0
var _ate := 0.0  # quando o último desenho acaba


func _init() -> void:
	_preparar()
	for i in 2:
		var g := _grupo(i, [RAIOS, ESTOUROS][i])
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
	for i in 2:
		var g := _grupo(i, 1)
		g.multimesh.set_instance_transform(0, Transform3D(Vector3(-0.5, 1000, 0), Vector3(0.1, 0.1, 0), Vector3(0, 0, 0.1), Vector3.ZERO))
		raiz.add_child(g)
	return raiz


## Um raio de "de" até "ate" daqui a "espera" segundos. qual: 0 = Ping, 1 = Pong; tipo: TIRO, SALTO, QUEDA ou ELO.
func cair(de: Vector3, ate: Vector3, qual: int, tipo := TIRO, espera := 0.0) -> void:
	var longe := de.distance_to(ate)
	if longe < 0.05:
		return
	if _ate <= _t:
		_t = 0.0  # do zero, para o tempo não perder a precisão
	var cor := Color(qual, 0, 0)
	var nasce := _t + espera
	var abre := clampf(longe * (0.060 if tipo == TIRO else 0.055), 0.02, 0.42)
	_por(0, Transform3D(Basis(Vector3(nasce, DURA[tipo], randf() * 50.0), Vector3(GROSSO[tipo], abre, 0), ate - de), de), cor)
	if tipo != ELO:
		_por(1, Transform3D(Basis(Vector3(nasce, DURA[tipo] + 0.03, randf() * TAU), Vector3(ESTOURO_RAIO[tipo], 1, 0), Vector3.BACK), ate), cor)
	if tipo == TIRO:  # estalo na boca, no lugar do clarão das armas de pólvora
		_por(1, Transform3D(Basis(Vector3(nasce, 0.08, randf() * TAU), Vector3(0.050, 1, 0), Vector3.BACK), de), cor)
	_ate = maxf(_ate, nasce + DURA[tipo] + 0.05)
	_acordar(true)


func _por(grupo: int, lugar: Transform3D, cor: Color) -> void:
	var mm := _grupos[grupo].multimesh
	var i := _proximo[grupo]
	mm.set_instance_transform(i, lugar)
	mm.set_instance_color(i, cor)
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
	g.multimesh.mesh = _malhas[qual]
	g.multimesh.instance_count = quantos
	for i in quantos:
		g.multimesh.set_instance_transform(i, NUNCA)
		g.multimesh.set_instance_color(i, Color.BLACK)
	return g


static func _preparar() -> void:
	if not _malhas.is_empty():
		return
	for codigo: String in [RAIO, ESTOURO]:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = codigo
		m.render_priority = 101  # depois do Contorno (100)
		_mats.append(m)
	_malhas = [_malha_raio(), _malha_estouro()]


## Tronco de 13 pedaços e 3 galhos de 3 pedaços.
static func _malha_raio() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for galho in 4:
		var partes := 13 if galho == 0 else 3
		for i in partes:
			for q: Array in [[i, -1], [i + 1, -1], [i + 1, 1], [i, -1], [i + 1, 1], [i, 1]]:
				var u := float(q[0]) / partes
				st.set_uv(Vector2(u, q[1]))
				st.set_uv2(Vector2(galho, u))
				st.add_vertex(Vector3(u, q[1], galho))
	return st.commit()


## Estrela de oito pontas desiguais; UV.y = 0 no meio e 1 na beirada.
static func _malha_estouro() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ponta := func(i: int) -> Vector3:
		var a := TAU * i / 16.0
		return Vector3(cos(a), sin(a), 0) * (0.42 if i % 2 == 1 else [1.0, 0.70, 0.88, 0.62][(i / 2) % 4])
	for i in 16:
		st.set_uv(Vector2.ZERO)
		st.add_vertex(Vector3.ZERO)
		for k in [i, i + 1]:
			st.set_uv(Vector2(0, 1))
			st.add_vertex(ponta.call(k % 16))
	return st.commit()
