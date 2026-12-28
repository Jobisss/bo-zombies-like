class_name FeixeLaser
extends MeshInstance3D
## O feixe da Fibra Laser: linha rosa de miolo branco com pulsos correndo, clarão na ponta da caneta e
## a estrela onde ele bate. No 2º turbo as três fibras vêm trançadas em volta e mais dois feixes saem
## do ponto de impacto para as criaturas ao lado; no "Corte Real" (G) ele engrossa.
## Uma malha só (7 quadrados) dobrada no shader: 1 desenho, sem luz. Um por atirador.

const RAMOS := 2
const SHADER := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform vec3 de; uniform vec3 ate;
uniform vec3 ramo0; uniform vec3 ramo1;
uniform vec2 ramos = vec2(0.0); // quanto cada ramo aparece
uniform float t = 0.0;
uniform float calor = 0.0;
uniform float turbo = 0.0;
uniform float corte = 0.0;
varying vec2 q;       // -1 a 1 na largura; metros ao longo (ou -1 a 1 nas estrelas)
varying flat int qual;
varying flat float some;
void vertex() {
	qual = int(COLOR.r * 8.0 + 0.5);
	vec3 a = (VIEW_MATRIX * vec4(de, 1.0)).xyz;
	vec3 b = (VIEW_MATRIX * vec4(ate, 1.0)).xyz;
	some = 1.0;
	if (qual <= 2) {
		float raio = mix(0.030, 0.052, corte);
		if (qual > 0) {
			a = b;
			b = (VIEW_MATRIX * vec4(qual == 1 ? ramo0 : ramo1, 1.0)).xyz;
			some = qual == 1 ? ramos.x : ramos.y;
			raio = 0.026 * some;
		}
		vec3 p = mix(a, b, UV.y);
		vec3 rumo = normalize(b - a + vec3(0.0, 0.0, 0.0001));
		vec3 lado = normalize(cross(rumo, normalize(p)));
		// de longe não fica mais fino que um fio; perto do olho não vira uma faixa
		raio = clamp(-p.z * 0.0052, raio * 0.42, max(raio, -p.z * 0.0024));
		q = vec2(VERTEX.x, UV.y * distance(a, b));
		VERTEX = p + lado * VERTEX.x * raio;
	} else {
		// estrelas: 3 = impacto, 4 = ponta da caneta, 5 e 6 = fim dos ramos
		vec3 c = qual == 3 ? b : (qual == 4 ? a : (VIEW_MATRIX * vec4(qual == 5 ? ramo0 : ramo1, 1.0)).xyz);
		some = qual == 5 ? ramos.x : (qual == 6 ? ramos.y : 1.0);
		float longe = -c.z;
		float tam = qual == 4 ? 0.040 : clamp(longe * 0.034, 0.05, 0.20) * (qual == 3 ? 1.0 + corte * 0.5 : 0.7);
		tam *= some * (0.86 + 0.14 * sin(t * 61.0 + float(qual)));
		q = VERTEX.xy;
		float g = t * (qual == 4 ? 9.0 : 5.0);
		vec2 v = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * VERTEX.xy;
		VERTEX = c * (1.0 - 0.06 / max(longe, 0.2)) + vec3(v * tam, 0.0);
	}
}
void fragment() {
	if (some < 0.02) discard;
	vec3 rosa = mix(vec3(1.0, 0.030, 0.30), vec3(1.0, 0.16, 0.05), calor * calor * 0.8);
	vec3 claro = vec3(1.0, 0.90, 0.96);
	float a = 1.0;
	vec3 cor = rosa;
	if (qual <= 2) {
		if (qual == 1) rosa = vec3(1.0, 0.62, 0.05);
		if (qual == 2) rosa = vec3(0.03, 0.60, 1.0);
		float x = abs(q.x);
		// pulsos: gomos de luz que correm para o alvo
		float onda = fract(q.y * 1.15 - t * 7.0);
		float gomo = smoothstep(0.0, 0.10, onda) * (1.0 - smoothstep(0.10, 0.34, onda));
		float corpo = 0.50 + 0.22 * gomo + 0.03 * sin(q.y * 41.0 - t * 90.0);
		float miolo = 0.20 + 0.16 * gomo + 0.12 * corte;
		cor = x < miolo ? claro : rosa;
		a = x < corpo ? 1.0 : 0.30 * step(x, corpo + 0.30);
		if (qual == 0 && turbo > 0.5) {
			// as outras duas fibras dando voltas em torno do feixe
			float volta = q.y * 7.0 - t * 26.0;
			float d1 = abs(q.x - 0.80 * sin(volta));
			float d2 = abs(q.x - 0.80 * sin(volta + 3.14159));
			float g = 0.15;
			if (d1 < g && (cos(volta) > 0.0 || x > miolo)) { cor = vec3(1.0, 0.68, 0.04); a = 1.0; }
			if (d2 < g && (cos(volta) < 0.0 || x > miolo)) { cor = vec3(0.04, 0.68, 1.0); a = 1.0; }
		}
	} else {
		if (qual == 5) rosa = vec3(1.0, 0.62, 0.05);
		if (qual == 6) rosa = vec3(0.03, 0.60, 1.0);
		// estrela de quatro pontas compridas e quatro curtas
		float r = length(q);
		float g = atan(q.y, q.x);
		float pontas = pow(abs(cos(g * 2.0)), 9.0) * 0.72 + pow(abs(sin(g * 2.0)), 9.0) * 0.34;
		float borda = 0.24 + pontas;
		if (r > borda) discard;
		cor = r < borda * 0.52 ? claro : rosa;
	}
	ALBEDO = cor;
	ALPHA = a;
}
"""

static var _malha: ArrayMesh
static var _shader: Shader

var _mat: ShaderMaterial
var _t := 0.0
var _ramo := [0.0, 0.0]
var _ramo_ate := [Vector3.ZERO, Vector3.ZERO]


func _init() -> void:
	name = "Feixe"
	if _malha == null:
		_malha = _montar()
		_shader = Shader.new()
		_shader.code = SHADER
	mesh = _malha
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.render_priority = 102  # depois do Contorno, senão a linha fina some
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	top_level = true
	hide()


## Pequeno e parado, para a placa de vídeo já conhecer a pintura (VisualTurbo.aquecer).
static func amostra() -> Node3D:
	var f := FeixeLaser.new()
	f._mat.set_shader_parameter("de", Vector3(0, 1000, 0))
	f._mat.set_shader_parameter("ate", Vector3(0, 1000, -0.1))
	f.show()
	return f


func mostrar(de: Vector3, ate: Vector3, calor: float, turbo: bool, corte: bool) -> void:
	global_transform = Transform3D.IDENTITY
	_mat.set_shader_parameter("de", de)
	_mat.set_shader_parameter("ate", ate)
	_mat.set_shader_parameter("calor", calor)
	_mat.set_shader_parameter("turbo", 1.0 if turbo else 0.0)
	_mat.set_shader_parameter("corte", 1.0 if corte else 0.0)
	show()


## Feixe que sai do impacto para outra criatura. Some sozinho se ninguém renovar.
func ramificar(i: int, ate: Vector3) -> void:
	_ramo[i] = 1.0
	_ramo_ate[i] = ate


func apagar() -> void:
	hide()
	_ramo = [0.0, 0.0]


func _process(dt: float) -> void:
	if not visible:
		return
	_t = fmod(_t + dt, 100.0)
	_mat.set_shader_parameter("t", _t)
	for i in RAMOS:
		if _ramo[i] > 0.0:
			_ramo[i] = maxf(_ramo[i] - dt * 5.0, 0.0)
			_mat.set_shader_parameter("ramo%d" % i, _ramo_ate[i])
	_mat.set_shader_parameter("ramos", Vector2(minf(_ramo[0] * 2.0, 1.0), minf(_ramo[1] * 2.0, 1.0)))


static func _montar() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		for c: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(Color(k / 8.0, 0, 0))
			st.set_uv(Vector2(0, c.y))
			st.add_vertex(Vector3(c.x, c.y * 2.0 - 1.0, 0))
	return st.commit()
