class_name RaioX
extends Node
## Raio X da Latência Zero no 2º turbo: com ela na mão, as criaturas atrás das paredes aparecem como
## silhuetas acesas, no mapa inteiro. Só quem segura a arma vê.
## Leve: não faz conta por criatura a cada quadro. Cada uma ganha uma segunda pintura (a mesma para
## todas) que só pinta onde algo do mapa está na frente dela; sem luz e sem textura.
## Criatura na frente de criatura não conta: a que está à vista nunca é tapada.

## De quanto em quanto tempo procura criaturas novas.
const PASSO := 0.15
const LIGA := 0.25  # segundos para acender ou apagar
const COMUM := Color("#1FFFD0")
const FORTE := Color("#FFC21F")  # no especial (G)
const CHEFE := Color("#FF3D8F")

const SHADER := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_back, fog_disabled, shadows_disabled;
stencil_mode read, compare_not_equal, 7;
uniform sampler2D prof : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 cor : source_color = vec4(1.0);
instance uniform float amostra = 0.0;
global uniform float raio_x;
varying float dentro;
void vertex() {
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	dentro = abs(dot(n, normalize((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)));
}
void fragment() {
	float d = texture(prof, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d * 2.0 - 1.0;
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float mapa = -v.z / v.w;
	// na frente do mapa: a pintura normal já mostra (e criatura à vista fica de fora pelo stencil). Muito perto: é a arma ou a mão do jogador.
	if (amostra < 0.5 && (mapa > -VERTEX.z - 0.05 || mapa < 1.1)) discard;
	// miolo escuro e beira acesa, para ler em sala clara e em sala escura; longe a silhueta fica
	// pequena, então acende inteira. As linhas de varredura sobem.
	float longe = smoothstep(14.0, 45.0, -VERTEX.z);
	float beira = 1.0 - smoothstep(0.25, 0.50 + longe * 0.9, dentro);
	float linha = step(0.5, fract(FRAGCOORD.y * 0.125 + TIME * 1.5));
	ALBEDO = mix(cor.rgb * (0.16 + linha * 0.12), cor.rgb, beira);
	ALPHA = mix(0.62, 0.96, beira) * raio_x;
}
"""

static var _registrado := false
static var _comum: ShaderMaterial
static var _chefe: ShaderMaterial

var forca := 0.0
var _espera := 0.0
var _forte := false
var _pintados: Array[Zumbi] = []


static func _registrar() -> void:
	if _registrado:
		return
	_registrado = true
	RenderingServer.global_shader_parameter_add("raio_x", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	var sh := Shader.new()
	sh.code = SHADER
	_comum = _tinta(sh, COMUM)
	_chefe = _tinta(sh, CHEFE)


static func _tinta(sh: Shader, cor: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("cor", cor)
	m.render_priority = 101  # por cima do Contorno
	return m


func _init() -> void:
	name = "RaioX"
	_registrar()


## Chamado a cada quadro por quem segura a arma. forte: o especial (G) está ligado.
func passo(dt: float, ligado: bool, forte := false) -> void:
	if forte != _forte:
		_forte = forte
		_comum.set_shader_parameter("cor", FORTE if forte else COMUM)
	if not ligado and forca <= 0.0:
		return
	forca = move_toward(forca, 1.0 if ligado else 0.0, dt / LIGA)
	RenderingServer.global_shader_parameter_set("raio_x", forca)
	if forca <= 0.0:
		apagar()
		return
	_espera -= dt
	if _espera <= 0.0:
		_espera = PASSO
		_procurar()


func _procurar() -> void:
	for i in range(_pintados.size() - 1, -1, -1):
		var z := _pintados[i]
		if not is_instance_valid(z):
			_pintados.remove_at(i)
		elif z.morto:
			z.pintar_por_cima(null)
			_pintados.remove_at(i)
	for b in get_tree().get_nodes_in_group("bonecos"):
		var z := b as Zumbi
		if z and not z.morto and not z.tem_pintura_por_cima():
			z.pintar_por_cima(_chefe if z.has_node("Chefe") else _comum)
			_pintados.append(z)


func apagar() -> void:
	for z in _pintados:
		if is_instance_valid(z):
			z.pintar_por_cima(null)
	_pintados.clear()
	_espera = 0.0
	forca = 0.0
	RenderingServer.global_shader_parameter_set("raio_x", 0.0)


func quantos() -> int:
	return _pintados.size()


func _exit_tree() -> void:
	_comum.set_shader_parameter("cor", COMUM)
	apagar()


## Para aquecer o shader antes do primeiro uso.
static func amostra() -> Node3D:
	_registrar()
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.material_override = _comum
	mi.set_instance_shader_parameter("amostra", 1.0)
	return mi
