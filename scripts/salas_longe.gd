class_name SalasLonge
extends Node3D
## Salas distantes: em vez de a zona sumir e deixar um buraco (o céu aparecia pela porta), ela escurece
## aos poucos e vira uma versão borrada e escura dela mesma (pedido do Jobiss, 22/12).
##   - Mapa de escuridão: uma textura pequena (1 ponto por metro) que os shaders da luz assada leem no
##     vértice. A troca vai de "antes" para "depois" em TROCA segundos, e a textura das peças perde o
##     foco junto (mipmap mais baixo, sem custo).
##   - Silhueta: 1 malha por zona, só com paredes, piso, teto e móveis grandes em caixas lisas, sem
##     textura nem contorno visível. Perto da porta ainda dá para ver a cor; no fundo é quase escuro.
## Os lotes de verdade só saem de cena quando a zona já escureceu, e a silhueta entra no mesmo quadro.
## Custo: 1 desenho por zona escondida e poucos triângulos; 1 leitura de textura por vértice.

const TROCA := 0.7
## Escuridão na borda com a parte visível e a partir de FUNDO metros para dentro.
const BORDA := 0.4
const FUNDO_ESCURO := 0.9
const FUNDO := 12.0
const FOLGA := 3  # metros claros em volta do mapa
## Roxo da mesma família da tinta do contorno (#2A1B2E), sem chegar no preto.
const COR_ESCURO := Color("#33274A")
const ESTRUTURA := ["parede", "chao", "laje"]
## Partes que abrem ou correm no jogo: na silhueta tapariam a passagem para sempre.
const MEXE := ["cortina", "folha_esq", "folha_dir", "porta_elev_esq", "porta_elev_dir", "porta_abre", "folha_porta"]

## Para os shaders próprios (radar, vista da janela): escuro_no_ponto no vertex e mix com salas_cor; quem usa a luz assada já tem o mesmo no shader dela.
const TRECHO := """
global uniform sampler2D salas_mapa : filter_nearest, repeat_disable;
global uniform vec4 salas_ret;
global uniform vec3 salas_cor;
global uniform float salas_t;
varying float v_escuro;
float escuro_no_ponto(vec3 m, vec3 n) {
	vec2 e = textureLod(salas_mapa, (m.xz + n.xz * 0.6 - salas_ret.xy) * salas_ret.zw, 0.0).rg;
	return mix(e.r, e.g, salas_t);
}
"""

const SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
global uniform sampler2D salas_mapa : filter_nearest, repeat_disable;
global uniform vec4 salas_ret;
global uniform vec3 salas_cor;
global uniform float luz_brilho;
varying vec3 v_cor;
varying vec2 v_uv;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = (m.xz - salas_ret.xy) * salas_ret.zw;
	// cor média da peça, já com um tom por lado (cima clara, lados médios, baixo escuro)
	v_cor = COLOR.rgb * luz_brilho;
}
void fragment() {
	// 4 pontos em volta: a passagem para o escuro fica macia mesmo com 1 ponto por metro
	vec2 p = salas_ret.zw * 0.75;
	float e = texture(salas_mapa, v_uv + p).g + texture(salas_mapa, v_uv - p).g
		+ texture(salas_mapa, v_uv + vec2(p.x, -p.y)).g + texture(salas_mapa, v_uv + vec2(-p.x, p.y)).g;
	ALBEDO = mix(v_cor, salas_cor, max(e * 0.25, #BORDA#));
}
"""

static var _globais := false
static var _agora: SalasLonge  # para escuro_em
static var _cores_tex: Dictionary = {}

var construtor: Construtor
var _zonas: Array = []  # Construtor.zonas_vis
var _silhuetas: Dictionary = {}  # nome -> MeshInstance3D
var _mapas: Dictionary = {}  # chave das zonas visíveis -> PackedByteArray (R8)
var _orig := Vector2.ZERO
var _tam := Vector2i.ONE
var _de := PackedByteArray()
var _para := PackedByteArray()
var _vis: Dictionary = {}  # zonas mostradas (destino da troca atual)
var _fila: Variant = null  # próxima troca, pedida no meio de outra
var _t := -1.0  # < 0 = parado
var _tex: ImageTexture
var _soltas: Array = []  # [GeometryInstance3D, zona, alcance original]: letreiros e armas de parede
var _soltas_vis: Dictionary = {}


static func registrar() -> void:
	if _globais:
		return
	_globais = true
	var c := COR_ESCURO  # os shaders do mundo já trabalham com a cor final, sem converter
	RenderingServer.global_shader_parameter_add("salas_mapa", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, _vazio())
	RenderingServer.global_shader_parameter_add("salas_ret", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, 0, 0, 0))
	RenderingServer.global_shader_parameter_add("salas_cor", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(c.r, c.g, c.b))
	RenderingServer.global_shader_parameter_add("salas_t", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 1.0)


static var _tex_vazia: ImageTexture
static func _vazio() -> ImageTexture:
	if _tex_vazia == null:
		_tex_vazia = ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RG8))
	return _tex_vazia


## Escuridão (0 a 1) num ponto, para quem não usa o shader das peças (criaturas, NPCs).
static func escuro_em(p: Vector3) -> float:
	if not is_instance_valid(_agora) or _agora._para.is_empty():
		return 0.0
	var x := floori(p.x - _agora._orig.x)
	var z := floori(p.z - _agora._orig.y)
	if x < 0 or z < 0 or x >= _agora._tam.x or z >= _agora._tam.y:
		return 0.0
	return _agora._para[z * _agora._tam.x + x] / 255.0


## Depois de agrupar_malhas: monta as silhuetas e o mapa.
func ligar(c: Construtor) -> void:
	construtor = c
	_zonas = c.zonas_vis
	_agora = self
	var caixa: Rect2 = _zonas[0]["r"]
	for z in _zonas:
		caixa = caixa.merge(z["r"])
	_orig = (caixa.position - Vector2(FOLGA, FOLGA)).floor()
	_tam = Vector2i((caixa.end + Vector2(FOLGA, FOLGA) - _orig).ceil())
	RenderingServer.global_shader_parameter_set("salas_ret", Vector4(_orig.x, _orig.y, 1.0 / _tam.x, 1.0 / _tam.y))
	_montar_silhuetas()


func _exit_tree() -> void:
	if _agora == self:
		_agora = null
		RenderingServer.global_shader_parameter_set("salas_mapa", _vazio())
		RenderingServer.global_shader_parameter_set("salas_t", 1.0)


## Zonas que devem aparecer (nome -> true). Troca aos poucos; na 1ª vez, na hora.
func mostrar(vis: Dictionary) -> void:
	if _t >= 0.0:
		_fila = null if vis == _vis else vis.duplicate()
		return
	if vis == _vis:
		return
	var primeira := _vis.is_empty()
	var antes := _vis
	_vis = vis.duplicate()
	_de = _para
	_para = _mapa(_vis)
	if primeira:
		_de = _para
	_enviar()
	# durante a troca aparecem as de antes e as de depois
	var juntas := antes.duplicate()
	juntas.merge(_vis)
	_aplicar(juntas)
	_t = 0.0
	_passo(0.0)
	if primeira:
		terminar()


## Acaba a troca agora (fotos, testes, teletransporte).
func terminar() -> void:
	while _t >= 0.0:
		_passo(TROCA)


func _process(delta: float) -> void:
	if _t >= 0.0:
		_passo(delta)


func _passo(delta: float) -> void:
	_t += delta
	var k := clampf(_t / TROCA, 0.0, 1.0)
	if k >= 0.5 and _soltas_vis != _vis:
		_mostrar_soltas()
	RenderingServer.global_shader_parameter_set("salas_t", smoothstep(0.0, 1.0, k))
	if k < 1.0:
		return
	_t = -1.0
	_aplicar(_vis)
	if _fila != null:
		var f: Dictionary = _fila
		_fila = null
		mostrar(f)


func _aplicar(vis: Dictionary) -> void:
	construtor.mostrar_zonas(vis)
	for n in _silhuetas:
		(_silhuetas[n] as Node3D).visible = not vis.has(n)


## Letreiros e armas na parede não passam pelo shader das peças e brilhariam no escuro. O alcance
## de visão curto esconde sem mexer em "visible", que é de quem criou a peça.
func juntar_soltas(raizes: Array) -> void:
	_soltas.clear()
	for raiz: Node in raizes:
		var lista: Array = raiz.find_children("*", "Label3D", true, false)
		if raiz is Perks:
			lista = raiz.find_children("*", "GeometryInstance3D", true, false)
		elif raiz is Loja:
			lista = raiz.find_children("*", "GeometryInstance3D", true, false)
			# o baú da Bitonet muda de lugar: fica sempre por conta dele
			var bau := (raiz as Loja).caixa
			lista = lista.filter(func(n: Node) -> bool: return bau == null or not bau.is_ancestor_of(n))
		for n: GeometryInstance3D in lista:
			var zi := construtor._zona_lote(n.global_position)
			if zi >= 0:
				_soltas.append([n, _zonas[zi]["nome"], n.visibility_range_end])
	_mostrar_soltas()


func _mostrar_soltas() -> void:
	_soltas_vis = _vis.duplicate()
	for s in _soltas:
		if is_instance_valid(s[0]):
			(s[0] as GeometryInstance3D).visibility_range_end = s[2] if _vis.has(s[1]) else 0.01


func _enviar() -> void:
	var rg := PackedByteArray()
	rg.resize(_para.size() * 2)
	for i in _para.size():
		rg[i * 2] = _de[i]
		rg[i * 2 + 1] = _para[i]
	var img := Image.create_from_data(_tam.x, _tam.y, false, Image.FORMAT_RG8, rg)
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
		RenderingServer.global_shader_parameter_set("salas_mapa", _tex)
	else:
		_tex.update(img)


## Escuridão de cada metro: 0 nas zonas visíveis e fora do prédio; nas outras cresce para longe delas.
func _mapa(vis: Dictionary) -> PackedByteArray:
	var nomes := vis.keys()
	nomes.sort()
	var chave := ",".join(nomes)
	if _mapas.has(chave):
		return _mapas[chave]
	var m := PackedByteArray()
	m.resize(_tam.x * _tam.y)
	var claras: Array[Rect2] = []
	for z in _zonas:
		if vis.has(z["nome"]):
			claras.append(z["r"])
	for z in _zonas:
		if vis.has(z["nome"]):
			continue
		var r: Rect2 = z["r"]
		for x in range(floori(r.position.x), ceili(r.end.x)):
			for y in range(floori(r.position.y), ceili(r.end.y)):
				var p := Vector2(x + 0.5, y + 0.5)
				var d := FUNDO
				for c in claras:
					var q := p.clamp(c.position, c.end)
					d = minf(d, p.distance_to(q))
				var e := lerpf(BORDA, FUNDO_ESCURO, smoothstep(0.0, FUNDO, d))
				m[(y - int(_orig.y)) * _tam.x + x - int(_orig.x)] = int(e * 255.0)
	_mapas[chave] = m
	return m


# ------------------------------------------------------------------ silhuetas
func _montar_silhuetas() -> void:
	var sts := {}
	var sh := Shader.new()
	sh.code = SHADER.replace("#BORDA#", str(BORDA))
	var mat := ShaderMaterial.new()
	mat.shader = sh
	for i in construtor._nos.size():
		var d: Dictionary = construtor.pecas[i]
		var zi := construtor._zona_lote(Vector3(float(d["x"]), 0.0, float(d["z"])))
		if zi < 0:
			continue
		if String(d["id"]) == "porta_paga":
			continue
		var estrutura: bool = String(d["id"]) in ESTRUTURA
		for filho in construtor._nos[i].find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if not mi.has_meta("agrupada") or mi.mesh == null or MEXE.any(func(k: String) -> bool: return mi.has_meta(k)):
				continue
			var cor := _cor_media(mi.material_override)
			if cor.a < 0.9:
				continue  # vidro
			var cx := mi.get_aabb()
			var t := cx.size
			var maior := maxf(t.x, maxf(t.y, t.z))
			# moldura, rodapé e enfeite não fazem falta de longe
			if maior < (0.5 if estrutura else 0.7) or (not estrutura and t.x * t.y * t.z < 0.02):
				continue
			var nome: String = _zonas[zi]["nome"]
			if not sts.has(nome):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				sts[nome] = st
			_caixa(sts[nome], mi.global_transform, cx, cor)
	for nome in sts:
		var mi := MeshInstance3D.new()
		mi.name = "Longe_%s" % nome
		mi.mesh = (sts[nome] as SurfaceTool).commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_silhuetas[nome] = mi


static func _caixa(st: SurfaceTool, g: Transform3D, cx: AABB, cor: Color) -> void:
	var c := cx.get_center()
	var h := cx.size * 0.5
	for n: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3(n.y, n.z, n.x)
		var v := n.cross(u)
		var nm := (g.basis * n).normalized()
		var tom := 0.88 if nm.y > 0.5 else (0.7 if nm.y < -0.5 else 0.8)
		st.set_color(Color(cor.r * tom, cor.g * tom, cor.b * tom))
		var q: Array[Vector3] = []
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append(g * (c + (n + u * s.x + v * s.y) * h))
		for k in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(q[k])


## Cor da peça vezes a cor média da textura (alfa 0 = não entra na silhueta).
static func _cor_media(m: Material) -> Color:
	var sm := m as ShaderMaterial
	if sm == null or not (sm.get_shader_parameter("cor") is Color) or not Catalogo.shader_com_luz(sm):
		return Color(0, 0, 0, 0)
	var cor: Color = sm.get_shader_parameter("cor")
	var tex := sm.get_shader_parameter("tex") as Texture2D
	if tex == null:
		return cor
	if not _cores_tex.has(tex):
		var img := tex.get_image()
		if img == null:
			return cor
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
		_cores_tex[tex] = Color(img.get_pixel(0, 0), 1.0)
	var t: Color = _cores_tex[tex]
	return Color(cor.r * t.r, cor.g * t.g, cor.b * t.b, cor.a)
