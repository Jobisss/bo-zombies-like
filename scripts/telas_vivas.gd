class_name TelasVivas
extends RefCounted
## Telas e LEDs que reagem sozinhos no shader (nada na CPU):
##   - monitor: 16 programas desenhados (telas_monitor.png, de ferramentas/textura_telas.py). Cada monitor
##     sorteia o seu pelo lugar em que está e troca sozinho a cada 14 a 26 s, com um chuvisco rápido.
##   - leds_rack: as luzinhas piscam; um tiro ou explosão perto deixa todas vermelhas por um instante
##     (global "abalo", reacoes.gd).

const COMECO := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_disable;
global uniform vec4 abalo;
varying vec3 v_m;
varying vec3 v_nm;
varying flat vec2 v_id;
%s
void vertex() {
	v_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_escuro = escuro_no_ponto(v_m, v_nm);
	// o meio da tela (0,568 x 0,308 m) é igual nos 4 cantos: vira o número do monitor, mesmo dentro de um lote
	vec3 meio = v_m - normalize(cross(vec3(0.0, 1.0, 0.0), v_nm) + 0.00001) * (UV.x - 0.5) * 0.568;
	v_id = floor(vec2(meio.x + meio.z * 0.37, meio.z - meio.x * 0.21) * 5.0 + 0.137);
}
float acaso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
"""

const SHADERS := {
	"monitor": """
vec3 programa(float qual, vec2 uv) {
	qual = min(floor(qual * 16.0), 15.0);
	return texture(tex, (vec2(mod(qual, 4.0), floor(qual / 4.0)) + clamp(uv, 0.008, 0.992)) * 0.25).rgb;
}
void fragment() {
	float h = acaso(v_id);
	float t = TIME / mix(14.0, 26.0, h) + h * 40.0;
	float vez = floor(t);
	float passou = fract(t) * mix(14.0, 26.0, h);
	// troca: faixas da tela pulam para o programa novo uma a uma
	float faixa = acaso(vec2(floor(UV.y * 18.0), vez));
	float novo = step(faixa * 0.35, passou);
	vec2 uv = UV + vec2((faixa - 0.5) * 0.12 * step(passou, 0.35), 0.0);
	// passo 7 (primo com 16): o mesmo monitor passa por todos sem repetir seguido
	float base = floor(h * 16.0);
	vec3 c = programa(mod(base + (vez - 1.0 + novo) * 7.0, 16.0) / 16.0 + 0.01, uv);
	c *= 0.95 + 0.05 * step(0.5, fract(UV.y * 48.0));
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
	var codigo := (COMECO % SalasLonge.TRECHO) + String(SHADERS[nome])
	if nome == "monitor":
		var telas := Catalogo.com_mipmap(Catalogo.imagem(Catalogo.PASTA_TEXTURAS_PECAS, "telas_monitor"))
		if telas != null:
			tex = telas
		codigo = codigo.replace("filter_nearest_mipmap", "filter_linear_mipmap")
	var sh := Shader.new()
	sh.code = codigo
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", tex)
	return m
