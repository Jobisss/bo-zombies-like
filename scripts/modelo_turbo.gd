class_name ModeloTurbo
extends Node3D
## Base das armas com modelo próprio no 2º turbo (Pistola RD de ouro, Metralhaping...).
## Todas usam a mesma pintura: tons chapados por material, reflexo em faixas inclinadas que correm
## com o movimento, fio claro nas quinas e gravuras numa textura. Cada arma só diz as suas cores
## (tons), o que as gravuras viram e o que acende com a tecla G (pintura).
## Frente = -Z, medidas em metros. As malhas são feitas uma vez por arma com FormaArma.

const SHADER := """shader_type spatial;
render_mode blend_mix, cull_back, specular_disabled;
uniform sampler2D gravura : filter_linear_mipmap;
uniform float febre = 0.0;
varying vec3 p;
varying vec3 nm;
// cinco tons por material, do escuro ao brilho
const vec3 TONS[%QUANTOS%] = vec3[%QUANTOS%](%TONS%);
vec3 rgb(float r, float g, float b) { return pow(vec3(r, g, b), vec3(2.2)); }
vec3 cor_de(int tipo, float t) {
	int k = t > 0.86 ? 4 : (t > 0.60 ? 3 : (t > 0.34 ? 2 : (t > 0.14 ? 1 : 0)));
	return pow(TONS[tipo * 5 + k], vec3(2.2));
}
void vertex() { p = VERTEX; nm = NORMAL; }
void fragment() {
	int tipo = int(COLOR.r * 8.0 + 0.5);
	vec3 n = normalize(NORMAL);
	vec3 mundo = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// tom pela altura da face no mundo e um pouco pelo lado: claro em cima, escuro embaixo
	float t = 0.50 + mundo.y * 0.36 + n.x * -0.05 + n.z * 0.03;
	// reflexo em faixas inclinadas que correm pela peça quando a arma mexe
	vec3 r = reflect(-VIEW, n);
	float f = fract(p.z * 5.2 - p.y * 2.0 + r.x * 1.1 + r.y * 0.7);
	float lustro = step(0.60, f) * step(f, 0.80) + step(0.86, f) * step(f, 0.90);
	bool lustra = tipo < %LUSTRAM%;
	t += lustro * (lustra ? 0.27 : 0.0);
	// filete claro nas quinas arredondadas viradas para cima ou para o lado
	t += (lustra ? 0.45 : 0.0) * step(0.62, COLOR.g) * step(-0.35, mundo.y);
	// brilho que varre a arma de tempos em tempos
	float varre = fract(TIME * 0.22) * 6.0 - (p.z - p.y * 0.38 + 0.36) * 2.6;
	t += (tipo == %FOSCO% ? 0.0 : 0.5) * step(0.0, varre) * step(varre, 0.075);
	vec3 cor = cor_de(tipo, t);
	vec3 g = texture(gravura, UV, -1.3).rgb * step(0.6, abs(normalize(nm).x));
	float claridade = 0.62;
	float acesa = 0.0;
	%PINTURA%
	ALBEDO = cor;
	EMISSION = cor * mix(claridade, 1.15, acesa * febre);
}
void light() {
	// o tom já vem pintado: a luz do lugar só clareia ou escurece por igual
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * (0.34 + 0.16 * max(dot(NORMAL, LIGHT), 0.0));
}
"""

static var _prontos := {}  # nome da arma -> {"malhas", "shader", "gravura"}

## 0 a 1: o especial está ligado (tecla G).
var febre := 0.0
var _febre_agora := 0.0
var _mat: ShaderMaterial


## Ponta do cano, para o clarão e os efeitos do tiro.
func boca() -> Vector3:
	return Vector3.ZERO


## Um tiro saiu: cada arma mexe a sua peça.
func disparar() -> void:
	pass


## Pose parada do meio do tiro, para as fotos.
func posar_tiro(_ligada: bool) -> void:
	pass


## {"malhas": Dictionary, "tons": String, "lustram": int, "fosco": int, "pintura": String, "gravura": Texture2D}.
func _receita() -> Dictionary:
	return {}


func _preparar(nome: String) -> void:
	name = nome
	if not _prontos.has(nome):
		var receita := _receita()
		var shader := Shader.new()
		var tons: String = receita["tons"]
		shader.code = SHADER.replace("%QUANTOS%", str(tons.count("vec3("))).replace("%TONS%", tons) \
			.replace("%LUSTRAM%", str(receita["lustram"])).replace("%FOSCO%", str(receita["fosco"])) \
			.replace("%PINTURA%", receita["pintura"])
		# os .import não vão para o git: as cópias menores são feitas aqui, senão os filetes serrilham
		var img := (receita["gravura"] as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		_prontos[nome] = {"malhas": receita["malhas"], "shader": shader, "gravura": ImageTexture.create_from_image(img)}
	_mat = ShaderMaterial.new()
	_mat.shader = _prontos[nome]["shader"]
	_mat.set_shader_parameter("gravura", _prontos[nome]["gravura"])


func _parte(malha: String, nome := "", pai: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = malha if nome == "" else nome
	for pronto: Dictionary in _prontos.values():
		if pronto["shader"] == _mat.shader:
			mi.mesh = pronto["malhas"][malha]
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(pai if pai else self).add_child(mi)
	return mi


func _process(dt: float) -> void:
	if not is_equal_approx(_febre_agora, febre):
		acender(move_toward(_febre_agora, febre, dt * 4.0))


## Acende na hora, sem esperar (fotos e ícones).
func acender(quanto: float) -> void:
	_febre_agora = quanto
	_mat.set_shader_parameter("febre", quanto)
