shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D cor : source_color, filter_linear_mipmap;
uniform float guarda = 0.0;
// a mesma luz do lugar que o Zumbi recebe
uniform vec3 luz_amb = vec3(0.82);
uniform vec3 luz_cor = vec3(0.32);
uniform vec3 luz_dir = vec3(0.35, 0.85, 0.4);
// tiro na placa: anel claro que corre a partir de "onde" ("batida" = segundos desde o tiro)
uniform vec3 onde = vec3(0.0);
uniform float batida = 1.0;
varying vec3 v_luz;
varying vec3 v_pos;

void vertex() {
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_luz = luz_amb * (0.84 + 0.1 * n.y) + luz_cor * max(dot(n, normalize(luz_dir)), 0.0);
	v_pos = VERTEX;
}

void fragment() {
	vec3 base = texture(cor, UV).rgb;
	float seta = smoothstep(.16, .52, min(base.b, base.g) - base.r);
	vec3 c = min(base * v_luz, base * 1.12 + 0.03) * (1.0 - .55 * seta) + guarda * seta * vec3(.34, 1.25, 1.45);
	float anel = 1.0 - smoothstep(0.0, 0.13, abs(distance(v_pos, onde) - batida * 4.0));
	ALBEDO = c + vec3(.55, .95, 1.0) * anel * max(0.0, 1.0 - batida * 3.5);
}
