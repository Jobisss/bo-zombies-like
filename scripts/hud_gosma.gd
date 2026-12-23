class_name HudGosma
extends ColorRect
## Gosma nas bordas da tela enquanto o jogador está lento por causa de uma bola do Gotejador.
## A forma vem pronta de dados/hud/gosma_tela.png (ferramentas/gerar_gosma_tela.py) como altura do
## líquido; o shader corta numa altura, dá contorno e brilho, faz escorrer e, no fim, derreter.

const DURACAO := GosmaGotejador.LENTO
const T_ENTRA := 0.16
const T_SAI := 0.9

static var _shader: Shader

var _t := 0.0
var _mat := ShaderMaterial.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -1
	visible = false
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type canvas_item;
uniform sampler2D forma : filter_linear, repeat_disable;
uniform float corte = 0.3;    // altura em que o líquido aparece (sobe = derrete)
uniform float escorre = 0.0;  // quanto os pingos já desceram (fração da tela)
uniform vec2 vira = vec2(0.0);
uniform vec3 cor : source_color = vec3(0.67, 0.89, 0.31);

float altura(vec2 uv) {
	uv.x = mix(uv.x, 1.0 - uv.x, vira.x);
	// cada coluna escorre num ritmo
	float ritmo = 0.65 + 0.35 * sin(uv.x * 37.0);
	return texture(forma, uv - vec2(0.0, escorre * 0.12 * ritmo)).r + texture(forma, uv - vec2(0.0, escorre * ritmo)).g;
}

void fragment() {
	float h = altura(UV);
	if (h < corte) {
		discard;
	}
	vec2 p = vec2(6.0 / 960.0, 6.0 / 540.0);
	vec2 g = vec2(altura(UV + vec2(p.x, 0.0)) - h, altura(UV + vec2(0.0, p.y)) - h);
	vec3 n = normalize(vec3(-g * 4.6, 0.35));
	float fundo = h - corte;
	float luz = dot(n, normalize(vec3(-0.45, -0.75, 0.55)));
	vec3 c = mix(cor * vec3(0.46, 0.66, 0.42), cor, smoothstep(0.08, 0.24, luz));  // sombra embaixo
	c = mix(c, cor * vec3(1.12, 1.06, 1.35), smoothstep(0.72, 0.78, luz) * 0.7);   // lado claro
	c = mix(c, vec3(0.97, 1.0, 0.86), smoothstep(0.955, 0.975, luz) * step(0.05, fundo));  // brilho molhado
	c = mix(vec3(0.13, 0.24, 0.09), c, smoothstep(0.045, 0.06, fundo));  // contorno de HQ
	COLOR = vec4(c, 0.94 * smoothstep(0.0, 0.012, fundo));
}
"""
	_mat.shader = _shader
	_mat.set_shader_parameter("forma", load("res://dados/hud/gosma_tela.png"))
	_mat.set_shader_parameter("cor", ModeloZumbi.GOSMA)
	material = _mat


func sujar() -> void:
	_t = DURACAO
	visible = true
	_mat.set_shader_parameter("vira", Vector2(randi() % 2, 0))
	_atualizar()


func limpar() -> void:
	_t = 0.0
	visible = false


func _process(delta: float) -> void:
	if _t <= 0.0:
		return
	_t -= delta
	visible = _t > 0.0
	_atualizar()


func _atualizar() -> void:
	var passou := DURACAO - _t
	# espalha de uma vez (passa um pouco do ponto e volta), fica, e derrete
	var entra := clampf(passou / T_ENTRA, 0.0, 1.0)
	var corte := lerpf(0.75, 0.3, ease(entra, 0.3)) - 0.05 * sin(entra * PI)
	corte = lerpf(corte, 1.05, pow(clampf(1.0 - _t / T_SAI, 0.0, 1.0), 1.6))
	_mat.set_shader_parameter("corte", corte)
	_mat.set_shader_parameter("escorre", 0.24 * (1.0 - exp(-passou * 0.9)))
