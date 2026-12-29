class_name PessoaNpc
extends RefCounted
## Modelos 3D das pessoas da equipe no lugar do boneco de caixinhas. Vale para as peças npc,
## npc_cabelo_longo e npc_sentado cujo rótulo está em PESSOAS; as outras continuam de caixinhas.
## Cada pessoa é dados/npcs/<arquivo>.glb (+ .jpg): uma malha, um esqueleto leve de 22 ossos e as
## animações, feitos por ferramentas/animar_npcs.py. Lista das animações: docs/animacoes.md.
## Custo: 1 desenho e 1 textura de 512 por pessoa. Quem decide o que cada um faz é a LugaresNpc.

const PASTA := "res://dados/npcs"
## rótulo -> arquivo, e se tem as animações sentado / em pé.
const PESSOAS := {
	"bia": {"arquivo": "bea", "senta": true},
	"joao": {"arquivo": "joao", "senta": true},
	"gustavo": {"arquivo": "gustavo", "senta": true},
	"salgadinho": {"arquivo": "salgadinho", "senta": true},
	"coronel": {"arquivo": "coronel", "senta": true, "em_pe": true},
	"gabi": {"arquivo": "gabi", "em_pe": true},
	"renatinho": {"arquivo": "renatinho", "em_pe": true},
	"fabiano": {"arquivo": "fabiano", "em_pe": true},
}
## Animações que se repetem (as outras tocam uma vez).
const REPETEM := ["parado", "falando", "bracos_cruzados", "andando", "sentado_digitando", "sentado_lendo",
	"sentado_pensando", "sentado_ouvindo", "sentado_falando"]
## Partes de npc_sentado que são a cadeira (ficam); o resto é o boneco.
const PARTES_CADEIRA := 4
## Daqui para longe (m) nem desenha.
const ALCANCE := 45.0

static var _shader: Shader
static var _cenas := {}
static var _texturas := {}


static func tem(id: String, rotulo: String) -> bool:
	if not PESSOAS.has(rotulo):
		return false
	if id == "npc_sentado":
		return PESSOAS[rotulo].get("senta", false)
	return id in ["npc", "npc_cabelo_longo"] and PESSOAS[rotulo].get("em_pe", false)


## Troca as caixinhas da peça pelo modelo da pessoa (a colisão da peça continua a mesma).
static func vestir(no: Node3D, id: String, rotulo: String, variante := 0) -> void:
	if id == "npc_gato":
		GatoNpc.vestir(no, variante)
		return
	if not tem(id, rotulo):
		return
	var sentado := id == "npc_sentado"
	var arquivo := String(PESSOAS[rotulo]["arquivo"])
	var cena := _cena(arquivo)
	if cena == null:
		return
	var k := 0
	for f in no.get_children():
		if f is MeshInstance3D:
			if not sentado or k >= PARTES_CADEIRA:
				no.remove_child(f)
				f.free()
			k += 1
	var corpo: Node3D = cena.instantiate()
	corpo.name = "Pessoa"
	var mi: MeshInstance3D = corpo.find_children("*", "MeshInstance3D", true, false)[0]
	mi.material_override = _material(arquivo)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = ALCANCE
	mi.set_meta("pessoa", true)  # Construtor.agrupar_malhas deixa fora dos lotes
	var ap: AnimationPlayer = corpo.find_children("*", "AnimationPlayer", true, false)[0]
	for nome in REPETEM:
		if ap.has_animation(nome):
			ap.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	ap.autoplay = "sentado_digitando" if sentado else "parado"
	no.set_meta("pessoa_malha", mi)
	no.set_meta("pessoa_anim", ap)
	no.add_child(corpo)


## A malha da pessoa nesta peça (null = boneco de caixinhas).
static func de(no: Node3D) -> MeshInstance3D:
	return no.get_meta("pessoa_malha") if no.has_meta("pessoa_malha") else null


static func anim(no: Node3D) -> AnimationPlayer:
	return no.get_meta("pessoa_anim") if no.has_meta("pessoa_anim") else null


static func _cena(arquivo: String) -> PackedScene:
	if not _cenas.has(arquivo):
		var caminho := "%s/%s.glb" % [PASTA, arquivo]
		if not ResourceLoader.exists(caminho):
			push_warning("Falta o modelo %s" % caminho)
			return null
		_cenas[arquivo] = load(caminho)
	return _cenas[arquivo]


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
varying vec3 v_luz;
void vertex() {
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
