class_name ModeloTurbo
extends Node3D
## Base das armas com modelo próprio no 2º turbo (Pistola RD de ouro, Metralhaping...).
## Todas usam a mesma pintura: tons chapados por material, reflexo em faixas inclinadas que correm
## com o movimento, fio claro nas quinas e gravuras numa textura. Cada arma só diz as suas cores
## (tons), o que as gravuras viram e o que acende com a tecla G (pintura).
## Frente = -Z, medidas em metros. As malhas são feitas uma vez por arma com FormaArma.

## Feita para placa fraca (GT 710): tudo que muda devagar pela peça (tom, reflexo, luz) é calculado
## por vértice, e a cor sai pronta de uma textura pequena (paleta). Por pixel sobra uma leitura da
## paleta e uma da gravura; o que é do especial só roda com ele ligado.
const SHADER := """shader_type spatial;
render_mode blend_mix, cull_back, vertex_lighting, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D gravura : filter_linear_mipmap;
uniform sampler2D paleta : filter_nearest, repeat_disable;
uniform float febre = 0.0;
uniform float medidor = 0.0; // tanque que enche (canal da katana)
uniform float sinal = 0.0; // outro liga e desliga da arma (o fogo azul do dragão)
varying vec3 p;
varying vec4 tom; // tom, faixa do reflexo, brilho que varre, lustre da quina
varying vec3 r;
varying float gravada;
varying flat int tipo;
vec3 cor_de(int qual, float t) {
	return textureLod(paleta, vec2(t, (float(qual) + 0.5) / 8.0), 0.0).rgb;
}
void vertex() {
	p = VERTEX;
	tipo = int(COLOR.r * 8.0 + 0.5);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float alto = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	r = reflect(normalize((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz), n);
	bool lustra = tipo < %LUSTRAM%;
	// tom pela altura da face no mundo e um pouco pelo lado: claro em cima, escuro embaixo
	tom.x = 0.50 + alto * 0.36 + n.x * -0.05 + n.z * 0.03;
	// reflexo em faixas inclinadas que correm pela peça quando a arma mexe
	tom.y = lustra ? VERTEX.z * 5.2 - VERTEX.y * 2.0 + r.x * 1.1 + r.y * 0.7 : 0.0;
	// brilho que varre a arma de tempos em tempos
	tom.z = tipo == %FOSCO% ? -9.0 : fract(TIME * 0.22) * 6.0 - (VERTEX.z - VERTEX.y * 0.38 + 0.36) * 2.6;
	// filete claro nas quinas arredondadas viradas para cima ou para o lado
	tom.w = lustra && alto > -0.35 ? COLOR.g : 0.0;
	gravada = step(0.6, %FACES%);
}
void fragment() {
	float f = fract(tom.y);
	float t = tom.x + (step(0.60, f) * step(f, 0.80) + step(0.86, f) * step(f, 0.90)) * 0.27
		+ step(0.62, tom.w) * 0.45 + step(0.0, tom.z) * step(tom.z, 0.075) * 0.5;
	vec3 cor = cor_de(tipo, t);
	vec3 g = texture(gravura, UV, -1.0).rgb * gravada;
	float claridade = 0.74;
	float acesa = 0.0;
	%PINTURA%
	// o tom já vem pintado: a luz do lugar só clareia ou escurece por igual
	ALBEDO = cor;
	ROUGHNESS = 1.0;
	EMISSION = cor * mix(claridade, 1.15, acesa * febre);
}
"""
const PASTA := "res://dados/armas_turbo"
## Onde cada tom começa na paleta (do escuro ao brilho).
const DEGRAUS := [0.14, 0.34, 0.60, 0.86]

static var _prontos := {}  # nome da arma -> {"malhas", "material"}

## 0 a 1: o especial está ligado (tecla G).
var febre := 0.0
var _febre_agora := 0.0
var _mat: ShaderMaterial
var _malhas := {}


## Ponta do cano, para o clarão e os efeitos do tiro.
func boca() -> Vector3:
	return Vector3.ZERO


## Quanto a arma desce (m) para o alto dela não tapar a mira.
func desce_na_mira() -> float:
	return 0.0


## Letreiros com o nome que muda a cada morte (LutoGun).
func visores() -> Array[Label3D]:
	return []


## Se há bala pronta no pente e se está recarregando (a cada quadro, na mão).
func estado(_com_bala: bool, _recarregando: bool) -> void:
	pass


## Um tiro saiu: cada arma mexe a sua peça.
func disparar() -> void:
	pass


## Pose parada do meio do tiro, para as fotos.
func posar_tiro(_ligada: bool) -> void:
	pass


## As malhas ficam em _fazer_malhas(). Aqui: {"tons": String, "lustram": int, "fosco": int, "pintura": String, "gravura": Texture2D} e,
## se a gravura não fica só nas laterais, "faces": quanto a face está virada para um lado gravado (0 a 1).
func _receita() -> Dictionary:
	return {}


func _preparar(nome: String) -> void:
	name = nome
	if not _prontos.has(nome):
		var assado := "%s/%s.res" % [PASTA, nome]
		var receita := _receita()
		var pacote: Resource = load(assado) if ResourceLoader.exists(assado) else assar()
		var shader := Shader.new()
		shader.code = SHADER.replace("%LUSTRAM%", str(receita["lustram"])).replace("%FOSCO%", str(receita["fosco"])) \
			.replace("%FACES%", receita.get("faces", "abs(NORMAL.x)")).replace("%PINTURA%", _cores_prontas(receita["pintura"]))
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("gravura", pacote.get_meta("gravura"))
		mat.set_shader_parameter("paleta", _paleta(receita["tons"]))
		_prontos[nome] = {"malhas": pacote.get_meta("malhas"), "material": mat}
	_malhas = _prontos[nome]["malhas"]
	_mat = (_prontos[nome]["material"] as ShaderMaterial).duplicate()


## Malhas e gravura prontas para guardar em PASTA (ferramentas/assar_armas_turbo.gd): montar tudo
## na hora travava o jogo por um instante. Mexeu no modelo ou na gravura, asse de novo.
func assar() -> Resource:
	var pacote := Resource.new()
	pacote.set_meta("malhas", _fazer_malhas())
	# as cópias menores vão junto, senão os filetes serrilham de longe
	var img := (_receita()["gravura"] as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	pacote.set_meta("gravura", ImageTexture.create_from_image(img))
	return pacote


func _fazer_malhas() -> Dictionary:
	return {}


## Uma linha por material, com os cinco tons já em cor linear.
static func _paleta(tons: String) -> ImageTexture:
	const LARGURA := 128
	var cores := _achar_cores(tons, "vec3")
	var img := Image.create_empty(LARGURA, 8, false, Image.FORMAT_RGBAH)
	for y in cores.size() / 5:
		for x in LARGURA:
			var t := (x + 0.5) / LARGURA
			var k := 0
			for d: float in DEGRAUS:
				k += int(t > d)
			img.set_pixel(x, y, cores[y * 5 + k].srgb_to_linear())
	return ImageTexture.create_from_image(img)


static func _achar_cores(texto: String, funcao: String) -> Array[Color]:
	var achadas: Array[Color] = []
	for m in RegEx.create_from_string(funcao + "\\(([^()]+)\\)").search_all(texto):
		var c := m.get_string(1).split_floats(",")
		achadas.append(Color(c[0], c[1], c[2]))
	return achadas


## rgb(...) das pinturas é cor de tela: vira a cor linear já calculada.
static func _cores_prontas(codigo: String) -> String:
	for m in RegEx.create_from_string("rgb\\([^()]+\\)").search_all(codigo):
		var c := _achar_cores(m.get_string(), "rgb")[0].srgb_to_linear()
		codigo = codigo.replace(m.get_string(), "vec3(%.4f, %.4f, %.4f)" % [c.r, c.g, c.b])
	return codigo


func _parte(malha: String, nome := "", pai: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = malha if nome == "" else nome
	mi.mesh = _malhas[malha]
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
