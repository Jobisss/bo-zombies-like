class_name GritoEstrela
extends Node3D
## O tiro da EscoPTa do 2º turbo: um clarão em estrela na boca da corneta, ondas de som em forma de
## estrela que correm para a frente e o chumbo voando como estrelinhas que estouram onde batem.
## No Tambor Sem Fim (forte) as ondas são mais, maiores e vão mais longe.
## Só visual. Dois desenhos opacos, sem luz e sem transparência: tudo anda na placa de vídeo, e o nó
## some quando não há nada no ar.

const ONDAS := 28
const ESTRELAS := 72
const VELOCIDADE := 58.0
const ESTOURA := 0.24  # tempo da estrelinha depois de bater
const NUNCA := Transform3D(Vector3(-99, 0.01, 0), Vector3.UP, Vector3(-99, 0.01, 0), Vector3.ZERO)

## Contorno de estrela que cresce e afina. A instância diz de onde sai e os lados X e Y; a coluna Z
## leva nascimento e duração (os dados extras têm pouca precisão para o relógio).
## INSTANCE_CUSTOM: raio final, quanto anda (m). COLOR: grossura, giro, cor.
const ONDA := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled;
instance uniform float t = 0.0;
varying flat float qual;
varying float beira;
void vertex() {
	float k = (t - MODEL_MATRIX[2].x) / MODEL_MATRIX[2].y;
	float vivo = step(0.0, k) * step(k, 1.0);
	float abre = 1.0 - pow(1.0 - clamp(k, 0.0, 1.0), 2.2);
	float raio = INSTANCE_CUSTOM.x * (0.16 + 0.84 * abre);
	// UV.y = 0 na borda de dentro, 1 na de fora; some ainda grossa: riscos finos sujam o alvo
	float grossa = COLOR.r * (1.0 - 0.6 * k * k);
	float g = COLOR.g * TAU + k * 0.9;
	vec2 v = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * VERTEX.xy * raio * mix(1.0 - grossa, 1.0, UV.y);
	vec3 x = MODEL_MATRIX[0].xyz;
	vec3 y = MODEL_MATRIX[1].xyz;
	vec3 frente = cross(y, x);
	vec3 lugar = x * v.x + y * v.y + frente * (INSTANCE_CUSTOM.y * abre + (1.0 - UV.y) * 0.12 * raio);
	VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + lugar * vivo, 1.0)).xyz;
	qual = COLOR.b;
	beira = UV.y;
}
void fragment() {
	vec3 cor = qual < 0.3 ? vec3(1.0, 0.52, 0.03) : (qual < 0.6 ? vec3(0.86, 0.03, 0.04) : vec3(1.0, 0.96, 0.62));
	vec3 claro = qual < 0.3 ? vec3(1.0, 0.84, 0.22) : (qual < 0.6 ? vec3(1.0, 0.20, 0.10) : vec3(1.0, 1.0, 0.94));
	ALBEDO = mix(claro, cor, step(0.52, beira));
}
"""
## Estrelinha: sai de um ponto, chega no outro, estoura e cai. A coluna Z da instância é o caminho e
## a X leva nascimento e tempo de voo. INSTANCE_CUSTOM: tamanho, sorte.
const CHUMBO := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, shadows_disabled, fog_disabled;
instance uniform float t = 0.0;
varying flat vec3 cor;
void vertex() {
	float idade = t - MODEL_MATRIX[0].x;
	float voo = max(MODEL_MATRIX[0].y, 0.001);
	float sorte = INSTANCE_CUSTOM.y;
	float k = clamp(idade / voo, 0.0, 1.0);
	float q = clamp((idade - voo) / %ESTOURA%, 0.0, 1.0);
	vec3 rumo = MODEL_MATRIX[2].xyz;
	vec3 lugar = MODEL_MATRIX[3].xyz + rumo * k;
	// depois de bater volta um pouco, abre e cai
	vec3 pula = vec3(sin(sorte * 37.0), 0.9 + sorte, cos(sorte * 53.0)) * 0.9 - normalize(rumo) * 1.6;
	lugar += pula * q * %ESTOURA% - vec3(0.0, 9.0, 0.0) * q * q * %ESTOURA% * %ESTOURA%;
	float tam = INSTANCE_CUSTOM.x * (0.45 + 0.55 * smoothstep(0.0, 0.5, k)) * (1.0 + 1.5 * q) * (1.0 - q * q);
	tam *= step(0.0, idade) * step(q, 0.999);
	// de frente para a câmera, rodopiando, com um balanço para mostrar o volume
	float g = sorte * TAU + idade * (12.0 + sorte * 10.0);
	mat3 rz = mat3(vec3(cos(g), sin(g), 0.0), vec3(-sin(g), cos(g), 0.0), vec3(0.0, 0.0, 1.0));
	float b = sin(g * 0.7) * 0.7;
	mat3 ry = mat3(vec3(cos(b), 0.0, -sin(b)), vec3(0.0, 1.0, 0.0), vec3(sin(b), 0.0, cos(b)));
	VERTEX = (VIEW_MATRIX * vec4(lugar, 1.0)).xyz + ry * rz * VERTEX * tam;
	NORMAL = ry * rz * NORMAL;
	vec3 ouro = NORMAL.y + NORMAL.x * 0.5 > 0.1 ? vec3(1.0, 0.80, 0.18) : vec3(0.95, 0.44, 0.03);
	vec3 rubro = NORMAL.y + NORMAL.x * 0.5 > 0.1 ? vec3(1.0, 0.20, 0.12) : vec3(0.66, 0.02, 0.04);
	cor = mix(sorte > 0.68 ? rubro : ouro, vec3(1.0, 0.98, 0.80), step(0.001, q) * step(q, 0.30));
}
void fragment() {
	ALBEDO = cor;
}
"""

static var _malha_onda: ArrayMesh
static var _malha_estrela: ArrayMesh
static var _mat_onda: ShaderMaterial
static var _mat_chumbo: ShaderMaterial

var _ondas: MultiMeshInstance3D
var _estrelas: MultiMeshInstance3D
var _onda_i := 0
var _estrela_i := 0
var _t := 0.0
var _ate := 0.0  # quando o último desenho acaba


func _init() -> void:
	_preparar()
	_ondas = _grupo(_malha_onda, _mat_onda, ONDAS)
	_estrelas = _grupo(_malha_estrela, _mat_chumbo, ESTRELAS)
	add_child(_ondas)
	add_child(_estrelas)


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_acordar(_ate > _t)


## Parado e pequeno, para a placa de vídeo já conhecer as pinturas (VisualTurbo.aquecer).
static func amostra() -> Node3D:
	_preparar()
	var raiz := Node3D.new()
	for q: Array in [[_malha_onda, _mat_onda], [_malha_estrela, _mat_chumbo]]:
		var g := _grupo(q[0], q[1], 1)
		g.multimesh.set_instance_color(0, Color(0.3, 0, 0))
		g.multimesh.set_instance_transform(0, Transform3D(Vector3(1, 1000, 0), Vector3.UP, Vector3(-1, 1000, 0), Vector3.ZERO))
		g.multimesh.set_instance_custom_data(0, Color(0.1, 0.1, 0))
		raiz.add_child(g)
	return raiz


## de = boca da corneta; pontos = onde cada chumbo bateu (o primeiro dá a direção das ondas).
func soltar(de: Vector3, pontos: PackedVector3Array, forte: bool) -> void:
	if pontos.is_empty() or de.distance_to(pontos[0]) < 0.05:
		return
	if _ate <= _t:
		_t = 0.0  # recomeça do zero para o tempo não perder a precisão
	var rumo := (pontos[0] - de).normalized()
	var base := Basis.looking_at(rumo, Vector3.RIGHT if absf(rumo.y) > 0.98 else Vector3.UP)
	var livre := maxf(de.distance_to(pontos[0]) - 0.15, 0.1)
	var giro := randf() * 0.2
	# clarão: estrela cheia, uma creme dentro de uma laranja
	_onda(de, base, 0.0, 0.085, 0.25 if forte else 0.19, 0.10, 1.0, giro, 0.0)
	_onda(de + rumo * 0.02, base, 0.0, 0.070, 0.16 if forte else 0.12, 0.12, 1.0, giro + 0.05, 1.0)
	# ondas pequenas e perto do cano, para não tapar quem está na mira
	if forte:
		for k in 2:
			_onda(de, base, 0.055 * k, 0.17, 0.95 - 0.25 * k, minf(3.2 - k * 0.5, livre), 0.17, giro + 0.1 * k, 0.0 if k == 0 else 0.5)
	else:
		_onda(de, base, 0.02, 0.12, 0.40, minf(1.5, livre), 0.17, giro, 0.0)
	for p in pontos:
		var longe := de.distance_to(p)
		var voo := clampf(longe / VELOCIDADE, 0.03, 0.6)
		_estrelas.multimesh.set_instance_transform(_estrela_i, Transform3D(Basis(Vector3(_t, voo, 0), Vector3.UP, p - de), de))
		_estrelas.multimesh.set_instance_custom_data(_estrela_i, Color((0.10 if forte else 0.080) * clampf(0.7 + longe * 0.05, 0.7, 1.8), randf(), 0))
		_estrela_i = (_estrela_i + 1) % ESTRELAS
		_ate = maxf(_ate, _t + voo + ESTOURA)
	_acordar(true)


func _onda(de: Vector3, base: Basis, espera: float, dura: float, raio: float, anda: float, grossa: float, giro: float, cor: float) -> void:
	_ondas.multimesh.set_instance_transform(_onda_i, Transform3D(Basis(base.x, base.y, Vector3(_t + espera, dura, 0)), de))
	_ondas.multimesh.set_instance_color(_onda_i, Color(grossa, giro, cor))
	_ondas.multimesh.set_instance_custom_data(_onda_i, Color(raio, anda, 0))
	_onda_i = (_onda_i + 1) % ONDAS
	_ate = maxf(_ate, _t + espera + dura)


func _process(dt: float) -> void:
	_t += dt
	if _t >= _ate:
		_ate = 0.0
		_acordar(false)
		# ninguém pode renascer quando o relógio voltar a zero
		for g: MultiMeshInstance3D in [_ondas, _estrelas]:
			for i in g.multimesh.instance_count:
				g.multimesh.set_instance_transform(i, NUNCA)
	for g: MultiMeshInstance3D in [_ondas, _estrelas]:
		g.set_instance_shader_parameter("t", _t)


func _acordar(sim: bool) -> void:
	visible = sim
	set_process(sim)


static func _grupo(malha: Mesh, mat: Material, quantos: int) -> MultiMeshInstance3D:
	var g := MultiMeshInstance3D.new()
	g.material_override = mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as peças andam na placa de vídeo, longe da origem: sem isto a câmera deixaria de desenhar
	g.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	g.multimesh = MultiMesh.new()
	g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	g.multimesh.use_colors = true
	g.multimesh.use_custom_data = true
	g.multimesh.mesh = malha
	g.multimesh.instance_count = quantos
	for i in quantos:
		g.multimesh.set_instance_transform(i, NUNCA)
		g.multimesh.set_instance_color(i, Color.BLACK)
	return g


static func _preparar() -> void:
	if _malha_onda != null:
		return
	_mat_onda = _pintura(ONDA)
	_mat_chumbo = _pintura(CHUMBO)
	var canto := func(i: int, dentro: float) -> Vector3:
		var a := PI * 0.5 + PI * i / 5.0
		var r := 1.0 if i % 2 == 0 else dentro
		return Vector3(cos(a) * r, sin(a) * r, 0)
	# contorno: duas voltas de pontos iguais; o shader separa a de dentro da de fora
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		for q: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 0.0], [i + 1, 1.0], [i, 1.0]]:
			st.set_uv(Vector2(0, q[1]))
			st.add_vertex(canto.call(q[0], 0.60))
	_malha_onda = st.commit()
	# estrelinha gorda: dez facetas de frente (de costas nunca aparece)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a: Vector3 = canto.call(i, 0.50)
		var b: Vector3 = canto.call(i + 1, 0.50)
		var meio := Vector3(0, 0, 0.34)
		var n := (a - meio).cross(b - meio).normalized()
		for v: Vector3 in [meio, b, a]:
			st.set_normal(n if n.z > 0.0 else -n)
			st.add_vertex(v)
	_malha_estrela = st.commit()


static func _pintura(codigo: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = codigo.replace("%ESTOURA%", "%.3f" % ESTOURA)
	return m
