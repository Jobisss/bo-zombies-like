class_name CordaMouse
extends MeshInstance3D
## O fio do Mouse Bumerangue: uma corda mole, presa no punho e no mouse. Poucos pontos perseguem uma
## curva com barriga, cada um com mola e embalo: por isso ela atrasa, balança e nunca dá nó. A malha
## é um tubo parado que a placa de vídeo curva por esses pontos.

const PONTOS := 16
const GOMOS := 5  # anéis da malha entre dois pontos
const LADOS := 6
const PASSO := 1.0 / 60.0
## Mola que puxa cada ponto para a curva, o freio do embalo e quanto os vizinhos se alisam.
const MOLA := 150.0
const FREIO := 9.0
const LISO := 0.22
const SHADER := """shader_type spatial;
render_mode vertex_lighting, diffuse_lambert_wrap, specular_disabled, cull_back, shadows_disabled, world_vertex_coords;
uniform vec3 pontos[16];
uniform float raio = 0.0075;
uniform float afina = 1.0; // grossura na ponta do mouse
uniform vec3 escuro : source_color;
uniform vec3 cor : source_color;
uniform vec3 claro : source_color;
uniform vec3 pulso : source_color; // luz que corre pelo rabo do 2º turbo
uniform float listra = 0.0;
uniform float onda = 0.0; // o caracol que corre pelo fio enquanto ele voa
uniform float comprido = 1.0;
uniform vec3 lado = vec3(1.0, 0.0, 0.0);
varying float alto;
varying float k;
vec3 linha(float t) {
	float s = clamp(t, 0.0, 1.0) * 15.0;
	int i = min(int(s), 14);
	float f = s - float(i);
	vec3 a = pontos[max(i - 1, 0)];
	vec3 b = pontos[i];
	vec3 c = pontos[i + 1];
	vec3 d = pontos[min(i + 2, 15)];
	vec3 p = 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
	float fase = t * min(comprido * 3.4, 23.0) - TIME * 15.0;
	return p + (lado * sin(fase) + vec3(0.0, 0.75, 0.0) * cos(fase)) * onda * min(min(t * 5.0, (1.0 - t) * 3.5), 1.0);
}
void vertex() {
	k = UV2.x;
	vec3 aqui = linha(k);
	vec3 rumo = normalize(linha(k + 0.012) - linha(k - 0.012) + vec3(0.00001));
	vec3 x = normalize(cross(rumo, abs(rumo.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 n = x * UV.x + cross(x, rumo) * UV.y;
	// longe, o fio engorda um pouco para não virar um risco falhado
	float r = raio * mix(1.0, afina, k) * max(1.0, distance(aqui, CAMERA_POSITION_WORLD) * 0.16);
	r *= 1.0 + 0.16 * listra * step(0.5, fract(k * 34.0));
	VERTEX = aqui + n * r;
	NORMAL = n;
	alto = n.y;
}
void fragment() {
	%CORTE%
	vec3 c = mix(mix(escuro, cor, step(-0.30, alto)), claro, step(0.55, alto));
	c = mix(c, escuro, listra * step(0.5, fract(k * 34.0)) * 0.75);
	float corre = listra * step(0.86, fract(k * 2.0 - TIME * 1.3));
	c = mix(c, pulso, corre);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * mix(0.78, 1.1, corre);
}
"""

static var _tubo: ArrayMesh
static var _sombras: Array[Shader] = []

## A barriga da curva (m, no meio dela).
var barriga := Vector3.ZERO
## Altura do chão; o fio que sobra descansa nele.
var chao := -INF
var _agora := PackedVector3Array()
var _embalo := PackedVector3Array()
var _pontas: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _sobra := 0.0
var _mat: ShaderMaterial
var _por_cima: ShaderMaterial


func _init() -> void:
	name = "CordaMouse"
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _tubo == null:
		_tubo = _fazer_tubo()
		# de perto o Contorno da tela risca a volta dele; de longe ele cobriria o fio de preto, então
		# a segunda passada pinta por cima (prioridade 101, depois do Contorno)
		for corte: String in ["", "if (VERTEX.z > -0.95) discard;\n\tALPHA = 1.0;"]:
			var s := Shader.new()
			s.code = SHADER.replace("%CORTE%", corte)
			_sombras.append(s)
	mesh = _tubo
	_mat = ShaderMaterial.new()
	_mat.shader = _sombras[0]
	_por_cima = ShaderMaterial.new()
	_por_cima.shader = _sombras[1]
	_por_cima.render_priority = 101
	_mat.next_pass = _por_cima
	material_override = _mat
	_agora.resize(PONTOS)
	_embalo.resize(PONTOS)
	pintar(false)


## turbo: vira rabo de rato, rosa, em anéis, com luz correndo.
func pintar(turbo: bool) -> void:
	_por("escuro", Color("#9C3F78") if turbo else Color("#8B879B"))
	_por("cor", Color("#F07FB4") if turbo else Color("#C7C3CF"))
	_por("claro", Color("#FFC2DC") if turbo else Color("#F2F0F8"))
	_por("pulso", Color("#8DF3FF"))
	_por("listra", 1.0 if turbo else 0.0)
	_por("afina", 1.0)


func grossura(raio: float) -> void:
	_por("raio", raio)


## Caracol correndo pelo fio: tamanho (m) e para que lado ele abre.
func ondular(quanto: float, lado: Vector3, comprimento: float) -> void:
	_por("onda", quanto)
	_por("lado", lado)
	_por("comprido", comprimento)


func _por(nome: String, valor: Variant) -> void:
	_mat.set_shader_parameter(nome, valor)
	_por_cima.set_shader_parameter(nome, valor)


## Recomeça parada, já na curva.
func reiniciar(de: Vector3, ate: Vector3, rumo := Vector3.ZERO) -> void:
	for i in PONTOS:
		_agora[i] = _curva(de, ate, rumo, float(i) / (PONTOS - 1))
		_embalo[i] = Vector3.ZERO
	_pontas = [de, ate]
	_sobra = 0.0


## de = punho, ate = mouse. rumo = para onde o fio sai do mouse, com o tamanho do trecho reto (zero = solto).
func atualizar(dt: float, de: Vector3, ate: Vector3, rumo := Vector3.ZERO) -> void:
	# quem anda ou vira carrega o fio junto quase todo; o resto é o atraso que faz ele balançar
	var anda_de := (de - _pontas[0]) * 0.92
	var anda_ate := (ate - _pontas[1]) * 0.92
	_pontas = [de, ate]
	var guia := PackedVector3Array()
	for i in PONTOS:
		var s := float(i) / (PONTOS - 1)
		_agora[i] += anda_de.lerp(anda_ate, s)
		guia.append(_curva(de, ate, rumo, s))
	_sobra = minf(_sobra + dt, PASSO * 3.0)
	while _sobra >= PASSO * 0.5:
		_sobra -= PASSO
		for i in range(1, PONTOS - 1):
			var v := _embalo[i] + ((guia[i] - _agora[i]) * MOLA - _embalo[i] * FREIO) * PASSO
			_embalo[i] = v
			_agora[i] = _agora[i] + v * PASSO
			var meio := (_agora[i - 1] + _agora[i + 1] - guia[i - 1] - guia[i + 1]) * 0.5
			_agora[i] = _agora[i].lerp(guia[i] + meio, LISO)
			if _agora[i].y < chao:
				_agora[i].y = chao
				_embalo[i].y = 0.0
	_agora[0] = de
	_agora[PONTOS - 1] = ate
	_mat.set_shader_parameter("pontos", _agora)
	_por_cima.set_shader_parameter("pontos", _agora)
	custom_aabb = AABB(de, Vector3.ZERO).expand(ate).expand(de + barriga).grow(0.6)


func _curva(de: Vector3, ate: Vector3, rumo: Vector3, s: float) -> Vector3:
	var a := de.lerp(ate, 0.28) + barriga * 1.33
	var b := de.lerp(ate, 0.72) + barriga * 1.33 if rumo == Vector3.ZERO else ate + rumo + barriga * 0.35
	return de.bezier_interpolate(a, b, ate, s)


## Tubo em pé: UV2.x diz em que ponto do fio cada anel está, UV o lado.
static func _fazer_tubo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var aneis := (PONTOS - 1) * GOMOS
	for i in aneis + 1:
		for k in LADOS:
			var ang := TAU * k / LADOS
			st.set_uv(Vector2(cos(ang), sin(ang)))
			st.set_uv2(Vector2(float(i) / aneis, 0.0))
			st.set_normal(Vector3(cos(ang), sin(ang), 0.0))
			st.add_vertex(Vector3(cos(ang), sin(ang), 0.0))
	for i in aneis:
		for k in LADOS:
			var a := i * LADOS + k
			var b := i * LADOS + (k + 1) % LADOS
			for v: int in [a, b, b + LADOS, a, b + LADOS, a + LADOS]:
				st.add_index(v)
	return st.commit()
