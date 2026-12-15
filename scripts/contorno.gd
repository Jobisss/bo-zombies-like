class_name Contorno
extends MeshInstance3D
## Contorno grosso de nanquim em tudo (mapa, criaturas, armas), estilo HQ.
## Um só passe de tela: lê a profundidade e pinta de escuro onde a superfície muda
## de repente (borda de objeto) ou dobra (quina de parede, degrau). Não lê a cor da tela,
## então não precisa copiar a imagem: só 5 leituras de profundidade por pixel.
## A grossura acompanha a altura da tela (2 px em 720 linhas).

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D prof : hint_depth_texture, filter_nearest;
global uniform float contorno_px;
global uniform vec4 contorno_cor;
global uniform float contorno_dobra;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

float z_vista(vec2 uv, mat4 inv_proj) {
	float d = texture(prof, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d * 2.0 - 1.0;
#endif
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	if (contorno_px <= 0.0) {
		discard;
	}
	vec2 p = contorno_px / VIEWPORT_SIZE;
	float c = z_vista(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = z_vista(SCREEN_UV - vec2(p.x, 0.0), INV_PROJECTION_MATRIX);
	float r = z_vista(SCREEN_UV + vec2(p.x, 0.0), INV_PROJECTION_MATRIX);
	float u = z_vista(SCREEN_UV - vec2(0.0, p.y), INV_PROJECTION_MATRIX);
	float d = z_vista(SCREEN_UV + vec2(0.0, p.y), INV_PROJECTION_MATRIX);
	// num plano, 1/z muda em linha reta na tela: a curvatura de 1/z só aparece em borda e quina
	float ic = 1.0 / c;
	float lap = abs(1.0 / l + 1.0 / r - 2.0 * ic) + abs(1.0 / u + 1.0 / d - 2.0 * ic);
	float k = lap / ic;
	// borda (salto grande de distância) e dobra (quina): a dobra pede bem menos
	float borda = smoothstep(0.03, 0.08, k);
	float dobra = smoothstep(contorno_dobra, contorno_dobra * 2.0, k);
	// o lado de trás do salto (o fundo) não pinta, senão a linha engorda para fora
	float mais_perto = step(c, min(min(l, r), min(u, d)) + c * 0.02);
	// peça fina (barra de chapa furada, perna de cadeira, trilho de spot): os vizinhos dos dois
	// lados ficam longe. Não contorna, senão a chapa furada vira uma mancha preta listrada.
	float lim = c * 1.08;
	float longe = step(lim, l) + step(lim, r) + step(lim, u) + step(lim, d);
	float fina = step(2.5, longe) + step(lim, l) * step(lim, r) + step(lim, u) * step(lim, d);
	float a = max(borda * mais_perto, dobra) * (1.0 - clamp(fina, 0.0, 1.0));
	// longe a linha some devagar, para o fundo não virar um borrão
	a *= 1.0 - smoothstep(18.0, 40.0, c);
	if (a < 0.02) {
		discard;
	}
	ALBEDO = contorno_cor.rgb;
	ALPHA = a * contorno_cor.a;
}
"""

static var _registrado := false


static func registrar() -> void:
	if _registrado:
		return
	_registrado = true
	RenderingServer.global_shader_parameter_add("contorno_px", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 2.0)
	RenderingServer.global_shader_parameter_add("contorno_cor", RenderingServer.GLOBAL_VAR_TYPE_COLOR, Color("#2A1B2E"))
	RenderingServer.global_shader_parameter_add("contorno_dobra", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.012)


func _init() -> void:
	registrar()
	name = "Contorno"
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	mesh = q
	# a malha é desenhada na tela inteira pelo shader: nunca pode ser cortada pela câmera
	custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 100
	material_override = m


## Grossura em pixels para uma tela desta altura (2 px em 720 linhas, nunca menos de 1).
static func ajustar_altura(altura_px: float, grossura_720: float = 2.0) -> void:
	registrar()
	var g := 0.0 if grossura_720 <= 0.0 else maxf(1.0, grossura_720 * altura_px / 720.0)
	RenderingServer.global_shader_parameter_set("contorno_px", g)
