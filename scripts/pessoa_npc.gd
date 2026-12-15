class_name PessoaNpc
extends RefCounted
## Modelos 3D das pessoas da equipe no lugar do boneco de caixinhas. Vale para as peças npc,
## npc_cabelo_longo e npc_sentado cujo rótulo está em PESSOAS; as outras continuam
## de caixinhas. Para dar modelo a alguém: ponha <arquivo>.glb e .jpg em
## dados/npcs (ferramentas/preparar_npcs.py e preparar_npcs_sentados.py) e uma linha em PESSOAS.
## Custo: 1 malha, 1 textura de 512 e 1 desenho por pessoa, sem esqueleto. Nas sentadas a cor do
## vértice diz quanto ele acompanha a cabeça (R) e os antebraços (G); o shader mexe os dois.
## Quem anda (o Coronel) tem outra malha em pé, com o peso dos braços (G) e das pernas (B).

const PASTA := "res://dados/npcs"
## rótulo -> arquivo; para quem senta, a altura e a frente da base da cabeça; para quem anda, a
## altura do quadril e do ombro (m). Os scripts de preparar mostram esses números.
const PESSOAS := {
	"bia": {"arquivo": "bea", "pescoco": Vector3(0, 1.12, -0.04)},
	"joao": {"arquivo": "joao", "pescoco": Vector3(0, 1.15, -0.09)},
	"gustavo": {"arquivo": "gustavo", "pescoco": Vector3(0, 1.25, -0.03)},
	"salgadinho": {"arquivo": "salgadinho", "pescoco": Vector3(0, 1.16, -0.09)},
	"coronel": {"arquivo": "coronel", "pescoco": Vector3(0, 1.21, -0.07), "juntas": Vector2(0.87, 1.32)},
	"gabi": {"arquivo": "gabi"},
	"renatinho": {"arquivo": "renatinho"},
	"fabiano": {"arquivo": "fabiano"},
}
## Partes de npc_sentado que são a cadeira (ficam); o resto é o boneco.
const PARTES_CADEIRA := 4
## Daqui para longe (m) nem desenha.
const ALCANCE := 45.0

static var _shader: Shader
static var _malhas := {}
static var _texturas := {}


static func tem(id: String, rotulo: String) -> bool:
	if not PESSOAS.has(rotulo):
		return false
	return id in ["npc", "npc_cabelo_longo"] or (id == "npc_sentado" and PESSOAS[rotulo].has("pescoco"))


## Troca as caixinhas da peça pelo modelo da pessoa (a colisão da peça continua a mesma).
static func vestir(no: Node3D, id: String, rotulo: String) -> void:
	if not tem(id, rotulo):
		return
	var sentado := id == "npc_sentado"
	var arquivo := String(PESSOAS[rotulo]["arquivo"])
	var anda: bool = not sentado and PESSOAS[rotulo].has("juntas")
	var malha := _malha(arquivo + ("_sentado" if sentado else ("_andando" if anda else "")))
	if malha == null:
		return
	var k := 0
	for f in no.get_children():
		if f is MeshInstance3D:
			if not sentado or k >= PARTES_CADEIRA:
				no.remove_child(f)
				f.free()
			k += 1
	var mi := MeshInstance3D.new()
	mi.name = "Pessoa"
	mi.mesh = malha
	mi.material_override = _material(arquivo)
	if sentado:
		mi.material_override.set_shader_parameter("pescoco", PESSOAS[rotulo]["pescoco"])
	elif anda:
		mi.material_override.set_shader_parameter("juntas", PESSOAS[rotulo]["juntas"])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = ALCANCE
	if not sentado and not anda:
		mi.rotation.y = PI  # o modelo em pé olha para -Z; a frente da peça é +Z
	mi.set_meta("pessoa", true)  # Construtor.agrupar_malhas deixa fora dos lotes
	no.add_child(mi)


## A malha da pessoa nesta peça (null = boneco de caixinhas).
static func de(no: Node3D) -> MeshInstance3D:
	for f in no.get_children():
		if f is MeshInstance3D and f.has_meta("pessoa"):
			return f
	return null


static func _malha(arquivo: String) -> Mesh:
	if not _malhas.has(arquivo):
		var caminho := "%s/%s.glb" % [PASTA, arquivo]
		if not ResourceLoader.exists(caminho):
			push_warning("Falta o modelo %s" % caminho)
			return null
		var cena := (load(caminho) as PackedScene).instantiate()
		_malhas[arquivo] = (cena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		cena.free()
	return _malhas[arquivo]


## Com mipmaps, para o rosto e a roupa não chiarem de longe.
static func _textura(arquivo: String) -> Texture2D:
	if not _texturas.has(arquivo):
		var img := (load("%s/%s.jpg" % [PASTA, arquivo]) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		_texturas[arquivo] = ImageTexture.create_from_image(img)
	return _texturas[arquivo]


## Um material por pessoa: a luz assada do lugar entra por Zumbi.aplicar_luz (mesmos nomes).
static func _material(arquivo: String) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
uniform sampler2D pele : source_color, filter_linear_mipmap;
uniform vec3 luz_amb = vec3(0.82);
uniform vec3 luz_cor = vec3(0.32);
uniform vec3 luz_dir = vec3(0.35, 0.85, 0.4);
uniform vec3 pescoco = vec3(0.0);  // zero = em pe, nada se mexe
uniform vec2 cabeca = vec2(0.0);   // giro para o lado e para baixo (rad)
uniform float digitar = 0.0;       // uma mao sobe e a outra desce (m)
uniform float descanso = 0.0;      // 1 = conversando, maos nas coxas (desvio no UV2 e na cor B)
uniform vec2 juntas = vec2(0.0);   // altura do quadril e do ombro; zero = nao anda
uniform float passo = 0.0;         // angulo da perna esquerda (rad); o resto acompanha
varying vec3 v_luz;
void vertex() {
	if (juntas.x > 0.0) {
		float lado = clamp(VERTEX.x / 0.05, -1.0, 1.0);
		float g = passo * lado * (COLOR.b - 0.8 * COLOR.g);
		float y0 = COLOR.g > COLOR.b ? juntas.y : juntas.x;
		mat3 r = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(g), sin(g)), vec3(0.0, -sin(g), cos(g)));
		VERTEX = r * (VERTEX - vec3(0.0, y0, 0.0)) + vec3(0.0, y0, 0.0);
		NORMAL = r * NORMAL;
	}
	if (pescoco.y > 0.0) {
		VERTEX += descanso * vec3((COLOR.b * 255.0 - 128.0) / 127.0 * 0.4, UV2.x, UV2.y);
		float a = cabeca.x * COLOR.r;
		float b = cabeca.y * COLOR.r;
		mat3 ry = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
		mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(b), sin(b)), vec3(0.0, -sin(b), cos(b)));
		VERTEX = ry * rx * (VERTEX - pescoco) + pescoco;
		NORMAL = ry * rx * NORMAL;
		VERTEX.y += digitar * COLOR.g * sign(VERTEX.x);
	}
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float d = max(dot(n, normalize(luz_dir)), 0.0);
	v_luz = luz_amb * (0.78 + 0.22 * (n.y * 0.5 + 0.5)) + luz_cor * d;
}
void fragment() {
	vec3 cor = texture(pele, UV).rgb;
	ALBEDO = min(cor * v_luz * 1.35, cor * 1.12 + 0.03);  // a foto da textura ja e escura
}
"""
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("pele", _textura(arquivo))
	return m
