class_name PessoaNpc
extends RefCounted
## Modelos 3D das pessoas da equipe no lugar do boneco de caixinhas. Vale para as peças npc,
## npc_cabelo_longo e npc_sentado cujo rótulo está em PESSOAS; as outras continuam de caixinhas.
## Cada pessoa é dados/npcs/<arquivo>.glb (+ .jpg): uma malha, um esqueleto leve de 22 ossos e as
## animações, feitos por ferramentas/animar_npcs.py. Lista das animações: docs/animacoes.md.
## Custo: 1 desenho e 1 textura de 512 por pessoa. Quem decide o que cada um faz é a LugaresNpc.

const PASTA := "res://dados/npcs"
## rótulo -> arquivo, e se tem as animações sentado / em pé. "senta_como": o .glb não tem as animações
## de sentado e usa as de outra pessoa (o esqueleto é igual; só a altura do quadril é acertada).
const PESSOAS := {
	"bia": {"arquivo": "bea", "senta": true},
	"joao": {"arquivo": "joao", "senta": true},
	"gustavo": {"arquivo": "gustavo", "senta": true},
	"salgadinho": {"arquivo": "salgadinho", "senta": true},
	"coronel": {"arquivo": "coronel", "senta": true, "em_pe": true},
	"gabi": {"arquivo": "gabi", "em_pe": true},
	"renatinho": {"arquivo": "renatinho", "senta": true, "em_pe": true, "senta_como": "gustavo"},
	"fabiano": {"arquivo": "fabiano", "em_pe": true},
	# recepção do térreo: só trabalham, não conversam (modelos dos transeuntes)
	"zilda": {"arquivo": "transeuntes/zilda", "senta": true, "senta_como": "bea", "figurante": true},
	"nina": {"arquivo": "transeuntes/nina", "senta": true, "senta_como": "bea", "figurante": true},
	"raul": {"arquivo": "transeuntes/raul", "senta": true, "senta_como": "gustavo", "figurante": true},
	"vitor": {"arquivo": "transeuntes/vitor", "senta": true, "senta_como": "gustavo", "figurante": true},
}
## Animações que se repetem (as outras tocam uma vez).
const REPETEM := ["parado", "falando", "bracos_cruzados", "andando", "sentado_digitando", "sentado_lendo",
	"sentado_pensando", "sentado_ouvindo", "sentado_falando"]
## Partes de npc_sentado que são a cadeira (ficam); o resto é o boneco.
const PARTES_CADEIRA := 4
const BRACO_DIREITO := ["RightShoulder", "RightArm", "RightForeArm", "RightHand"]
## Daqui para longe (m) nem desenha.
const ALCANCE := 45.0

static var _shader: Shader
static var _cenas := {}
static var _texturas := {}
static var _bibliotecas := {}  # arquivo -> AnimationLibrary do .glb
static var _quadris := {}  # arquivo -> altura do quadril no esqueleto
static var _sentados := {}  # arquivo -> biblioteca já com as animações emprestadas


static func tem(id: String, rotulo: String) -> bool:
	if not PESSOAS.has(rotulo):
		return false
	if id == "npc_sentado":
		return PESSOAS[rotulo].get("senta", false)
	return id in ["npc", "npc_cabelo_longo"] and PESSOAS[rotulo].get("em_pe", false)


## Só enfeite: trabalha no lugar dela, sem conversa.
static func figurante(rotulo: String) -> bool:
	return PESSOAS.get(rotulo, {}).get("figurante", false)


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
	var aps := corpo.find_children("*", "AnimationPlayer", true, false)
	var ap: AnimationPlayer
	if aps.is_empty():  # os transeuntes vêm sem animação no arquivo
		ap = AnimationPlayer.new()
		corpo.add_child(ap)
	else:
		ap = aps[0]
	if sentado and PESSOAS[rotulo].has("senta_como"):
		_emprestar_sentado(ap, arquivo, String(PESSOAS[rotulo]["senta_como"]))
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


## As animações de "de" para o corpo de "arquivo": os giros são os mesmos, a altura do quadril muda.
static func emprestar(arquivo_glb: String, de: String, nomes: Array) -> AnimationLibrary:
	var nova := AnimationLibrary.new()
	var fonte := _anims(de)
	var escala := _altura_quadril(arquivo_glb) / _altura_quadril(de)
	for nome in nomes:
		if not fonte.has_animation(nome):
			continue
		var a: Animation = fonte.get_animation(nome).duplicate()
		for t in a.get_track_count():
			if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
				for k in a.track_get_key_count(t):
					a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) * escala)
		if nome in REPETEM:
			a.loop_mode = Animation.LOOP_LINEAR
		nova.add_animation(nome, a)
	return nova


## Soma às animações dele as de sentado de outra pessoa. "sentado_entregando" = as pernas de quem
## escuta sentado com o braço direito de quem entrega algo em pé.
static func _emprestar_sentado(ap: AnimationPlayer, arquivo: String, de: String) -> void:
	if not _sentados.has(arquivo):
		var nomes := []
		for n in _anims(de).get_animation_list():
			if String(n).begins_with("senta"):
				nomes.append(String(n))
		var lib := emprestar(arquivo, de, nomes)
		var minha := ap.get_animation_library("") if ap.has_animation_library("") else AnimationLibrary.new()
		for n in minha.get_animation_list():
			lib.add_animation(n, minha.get_animation(n))
		if minha.has_animation("entregando") and lib.has_animation("sentado_ouvindo"):
			var braco: Animation = minha.get_animation("entregando")
			var a: Animation = lib.get_animation("sentado_ouvindo").duplicate()
			a.loop_mode = Animation.LOOP_NONE
			a.length = braco.length
			for t in range(a.get_track_count() - 1, -1, -1):
				if a.track_get_path(t).get_concatenated_subnames() in BRACO_DIREITO:
					a.remove_track(t)
			for t in braco.get_track_count():
				if braco.track_get_path(t).get_concatenated_subnames() in BRACO_DIREITO:
					braco.copy_track(t, a)
			lib.add_animation("sentado_entregando", a)
		_sentados[arquivo] = lib
	if ap.has_animation_library(""):
		ap.remove_animation_library("")
	ap.add_animation_library("", _sentados[arquivo])


static func _anims(arquivo: String) -> AnimationLibrary:
	if not _bibliotecas.has(arquivo):
		_medir(arquivo)
	return _bibliotecas[arquivo]


static func _altura_quadril(arquivo: String) -> float:
	if not _quadris.has(arquivo):
		_medir(arquivo)
	return _quadris[arquivo]


static func _medir(arquivo: String) -> void:
	var no := _cena(arquivo).instantiate()
	var esq: Skeleton3D = no.find_children("*", "Skeleton3D", true, false)[0]
	_quadris[arquivo] = esq.get_bone_global_rest(esq.find_bone("Hips")).origin.y
	var aps := no.find_children("*", "AnimationPlayer", true, false)
	_bibliotecas[arquivo] = (aps[0] as AnimationPlayer).get_animation_library("") if aps.size() > 0 else null
	no.free()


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
