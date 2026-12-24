class_name TelasVivas
extends RefCounted
## Telas e LEDs que reagem sozinhos no shader (nada na CPU):
##   - monitor: de longe mostra o sistema; quando o jogador chega perto, o gato Bit aparece na tela
##     e os olhos dele seguem a câmera. Pisca de vez em quando.
##   - leds_rack: as luzinhas piscam; um tiro ou explosão perto deixa todas vermelhas por um instante
##     (global "abalo", reacoes.gd).

const COMECO := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_disable;
global uniform vec4 abalo;
varying vec3 v_m;
varying vec3 v_nm;
%s
void vertex() {
	v_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_escuro = escuro_no_ponto(v_m, v_nm);
}
float acaso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
"""

const SHADERS := {
	"monitor": """
float elipse(vec2 p, vec2 c, vec2 r) { return length((p - c) / r) - 1.0; }
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	// linha de texto sendo digitada
	c = mix(c, vec3(0.62, 0.85, 1.0), step(abs(UV.y - 0.62), 0.012) * step(0.26, UV.x) * step(UV.x, 0.26 + 0.55 * fract(TIME * 0.22)));
	vec3 cam = CAMERA_POSITION_WORLD - v_m;
	float d = length(cam);
	float perto = smoothstep(2.9, 2.5, d + (acaso(floor(UV * vec2(1.0, 24.0)) + floor(TIME * 9.0)) - 0.5) * 0.35);
	if (perto > 0.5) {
		vec2 p = (UV - 0.5) * vec2(1.78, -1.0) * 2.0;
		vec3 dc = cam / max(d, 0.01);
		vec3 dir = cross(vec3(0.0, 1.0, 0.0), v_nm);
		vec2 olha = clamp(vec2(dot(dc, dir), dc.y - 0.1), -0.8, 0.8);
		vec3 g = vec3(0.16, 0.22, 0.40) + 0.05 * step(0.5, fract((p.x + p.y) * 2.2 + TIME * 0.15));
		vec2 f = p - olha * 0.07 + vec2(0.0, 0.16);
		// orelhas, cabeça, focinho
		vec2 o = vec2(abs(f.x) - 0.42, f.y - 0.42);
		float orelha = max(abs(o.x) * 1.5 + o.y - 0.4, -o.y - 0.25);
		float cab = min(elipse(f, vec2(0.0, 0.0), vec2(0.72, 0.56)), orelha * 2.0);
		g = mix(g, vec3(0.13, 0.09, 0.19), step(cab, 0.09));
		g = mix(g, vec3(0.73, 0.63, 0.86), step(cab, 0.0));
		g = mix(g, vec3(0.96, 0.66, 0.72), step(max(abs(o.x) * 1.5 + o.y - 0.24, -o.y - 0.1), 0.0));
		float pisca = step(0.96, fract(TIME * 0.27)) ;
		vec2 e = vec2(abs(f.x) - 0.3, (f.y - 0.06) * mix(1.0, 7.0, pisca));
		g = mix(g, vec3(0.13, 0.09, 0.19), step(length(e) , 0.2));
		g = mix(g, vec3(0.98, 0.93, 0.55), step(length(e), 0.165));
		vec2 pu = vec2(f.x - sign(f.x) * 0.3, e.y) - olha * 0.085;
		g = mix(g, vec3(0.13, 0.09, 0.19), step(length(pu * vec2(1.7, 1.0)), 0.115) * step(length(e), 0.165));
		g = mix(g, vec3(0.93, 0.45, 0.55), step(elipse(f, vec2(0.0, -0.13), vec2(0.06, 0.04)), 0.0));
		float boca = abs(length(vec2(abs(f.x) - 0.075, f.y + 0.17)) - 0.075);
		g = mix(g, vec3(0.13, 0.09, 0.19), step(boca, 0.016) * step(f.y, -0.17));
		c = g;
	}
	c *= 0.94 + 0.06 * step(0.5, fract(UV.y * 48.0));
	ALBEDO = mix(c, salas_cor, v_escuro);
}
""",
	"leds_rack": """
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float led = step(0.6, max(c.r, max(c.g, c.b)));
	vec2 cel = floor((UV * vec2(64.0, 160.0) - vec2(6.0, 4.0)) / vec2(7.0, 10.0)) + floor(v_m.xz / 0.78 + 0.01) * 17.0;
	float h = acaso(cel);
	float acende = step(0.35, fract(h * 7.0 + TIME * (0.25 + h * 1.6)));
	c = mix(c, c * mix(0.35, 1.25, acende), led);
	float susto = abalo.w * smoothstep(2.6, 1.6, distance(v_m, abalo.xyz));
	c = mix(c, vec3(1.0, 0.22, 0.2) * (0.4 + 0.9 * step(0.5, fract(TIME * 9.0 + h))), led * step(0.02, susto));
	ALBEDO = mix(c, salas_cor, v_escuro);
}
""",
}


static func material(nome: String, tex: Texture2D) -> ShaderMaterial:
	Catalogo.registrar_globais_luz()
	var sh := Shader.new()
	sh.code = (COMECO % SalasLonge.TRECHO) + String(SHADERS[nome])
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", tex)
	return m
