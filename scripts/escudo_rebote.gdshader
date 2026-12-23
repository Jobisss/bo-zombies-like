shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D cor : source_color, filter_linear_mipmap;
uniform float guarda = 0.0;

void fragment() {
	vec3 base = texture(cor, UV).rgb;
	float seta = smoothstep(.16, .52, min(base.b, base.g) - base.r);
	float luz = .74 + .26 * max(0.0, dot(NORMAL, normalize(vec3(.3,.7,.6))));
	ALBEDO = base * luz * (1.0 - .55 * seta) + guarda * seta * vec3(.34, 1.25, 1.45);
}
