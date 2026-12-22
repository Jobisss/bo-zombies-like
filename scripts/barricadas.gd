class_name Barricadas
extends Node3D
## Janelas com barricada (estilo sobrevivência por ondas), no modo de teste.
##   - Cada peça "Barricada" do mapa vira uma janela com TABUAS tábuas. O +Z da peça aponta para
##     DENTRO (onde o jogador fica); o ponto de nascimento fica lá fora, na frente dela.
##   - A criatura que chega pelo lado de fora para na janela e arranca 1 tábua a cada
##     TEMPO_ARRANCAR segundos. Sem tábuas, ela entra.
##   - O jogador, do lado de dentro, segura E para pregar as tábuas de volta (+PONTOS_TABUA cada).
##     Dá para consertar com criatura arrancando do lado de fora (como no modo zumbi); só não
##     dá com uma criatura passando pelo vão.
##   - O jogador nunca passa pela janela (corpo na CAMADA_JANELA, que só ele enxerga).
##     As tábuas seguram as criaturas (CAMADA_TABUAS) enquanto existir pelo menos uma.
##   - A malha de navegação (máscara 1) ignora as duas camadas: o caminho passa pela janela
##     e quem segura a criatura é a tábua.
## Leve: 1 desenho por janela à vista (as tábuas de pé são uma malha só); o que está fora da tela não
## é desenhado. A tábua que cai é uma malha solta por TEMPO_QUEDA.

const CAMADA_JANELA := 16
const CAMADA_TABUAS := 32
const TABUAS := 6
const TEMPO_ARRANCAR := 1.5
const TEMPO_CONSERTAR := 0.55
const PONTOS_TABUA := 10
const DIST_CONSERTAR := 1.8
## Até quantos metros do lado de fora a criatura "está na janela".
const DIST_ARRANCAR := 0.95
const TEMPO_QUEDA := 0.7
const GROSSURA_TABUA := 0.04
## Quanto a face da frente entra em relação à borda (o chanfro que dá volume).
const CHANFRO := 0.012
## A textura cobre 1,8 m x 14 cm de tábua, em 4 madeiras.
const COMP_TEXTURA := 1.8
const ALT_TEXTURA := 0.14
const RAIO_PREGO := 0.013
## Jeitos de fechar a janela, de baixo para cima (a última é a primeira a cair). Cada tábua:
## [altura do meio (0 = parapeito, 1 = verga), inclinação, largura em m, tipo, madeira].
## Tipos: inteira; esq e dir = quebrada, só o toco daquele lado; meio = partida, com um buraco no meio;
## cruz = atravessada por cima das outras. Os tocos e os buracos ficam na altura da cabeça das criaturas.
const ARRANJOS := [
	[[0.07, 0.02, 0.142, "inteira", 0], [0.30, -0.05, 0.132, "meio", 2], [0.52, 0.04, 0.137, "dir", 1],
		[0.74, -0.03, 0.132, "inteira", 3], [0.94, 0.02, 0.137, "inteira", 1], [0.50, 0.50, 0.117, "cruz", 0]],
	[[0.08, -0.03, 0.137, "inteira", 1], [0.29, 0.05, 0.132, "esq", 0], [0.50, -0.02, 0.142, "meio", 3],
		[0.71, 0.05, 0.127, "inteira", 2], [0.93, -0.02, 0.142, "inteira", 0], [0.47, -0.52, 0.117, "cruz", 3]],
	[[0.07, 0.03, 0.132, "inteira", 3], [0.28, -0.04, 0.142, "inteira", 0], [0.50, 0.05, 0.132, "esq", 2],
		[0.57, -0.06, 0.127, "dir", 1], [0.78, 0.03, 0.137, "inteira", 3], [0.96, -0.02, 0.132, "inteira", 1]],
	[[0.08, 0.02, 0.142, "inteira", 2], [0.30, 0.05, 0.132, "dir", 3], [0.51, -0.04, 0.132, "inteira", 0],
		[0.73, 0.03, 0.137, "meio", 1], [0.93, -0.03, 0.132, "inteira", 3], [0.45, 0.46, 0.112, "cruz", 2]],
]
## A luz de uma janela é medida de novo de tanto em tanto (energia, luz que acabou de assar).
const LUZ_A_CADA := 0.1
const LUZ_MINIMA := 0.1
## Janela de verdade (e não porta): parede baixa até o PEITORIL, moldura em volta e um parapeito.
## O peitoril só existe para o desenho e para o jogador (CAMADA_JANELA): a malha de navegação
## continua passando pelo vão, e a criatura "pula" por cima (Zumbi.altura_peitoril).
const PEITORIL := 0.9
const COR_MOLDURA := Color("#F6EBDD")
## Até quantos metros do meio da parede a criatura já está subindo no peitoril.
const ALCANCE_PULO := 0.75

var construtor: Construtor
var jogador: Jogador
var progressao: Progressao
var horda: Horda
## [{i, xf (Transform3D, origem no chão no meio da janela), w, h, tabuas, forma_tab, queda: Array[float]}]
var janelas: Array = []

## A luz assada do mapa não chega aqui (as tábuas mudam no jogo): cada janela tem a cor da luz medida
## dentro e fora dela (_iluminar). Escurece com as salas distantes (SalasLonge), cada face pela sala do
## lado dela. COLOR: cor que multiplica a madeira; alfa 0 = cor pura (prego).
const SHADER_TABUA := """
shader_type spatial;
render_mode unshaded;
global uniform sampler2D salas_mapa : filter_nearest, repeat_disable;
global uniform vec4 salas_ret;
global uniform vec3 salas_cor;
global uniform float salas_t;
global uniform float luz_brilho;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 luz_dentro = vec3(0.7, 0.7, 0.74);
uniform vec3 luz_fora = vec3(0.7, 0.7, 0.74);
varying float v_escuro;
varying vec3 v_luz;
void vertex() {
	float lado = NORMAL.z > -0.5 ? 1.0 : -1.0;
	vec2 m = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	vec2 f = normalize(MODEL_MATRIX[2].xz + vec2(1e-5));
	vec2 e = textureLod(salas_mapa, (m + f * 0.8 * lado - salas_ret.xy) * salas_ret.zw, 0.0).rg;
	v_escuro = mix(e.r, e.g, salas_t);
	// volume: face da frente cheia, chanfro de cima claro, o de baixo e as pontas na sombra
	float cima = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	float tom = mix(0.95 + 0.45 * cima, 1.25, smoothstep(0.8, 0.95, abs(NORMAL.z)));
	v_luz = (lado > 0.0 ? luz_dentro : luz_fora) * tom * luz_brilho;
}
void fragment() {
	vec3 c = COLOR.a < 0.5 ? COLOR.rgb : texture(tex, UV).rgb * COLOR.rgb;
	ALBEDO = mix(c * v_luz, salas_cor, v_escuro);
}
"""

var _shader: Shader
var _tex: Texture2D
static var _modelos: Dictionary = {}  # medidas da janela + arranjo -> {tabuas: [{malha, meio}], de_pe: [n -> malha]}
var _aviso: Label
var _perto: Dictionary = {}
var _t_conserto := 0.0
var _t_arranca: Dictionary = {}  # id da criatura -> segundos na janela
var _fonte := SystemFont.new()
var _t_luz := 0.0
var _luz_da_vez := 0


## Some com o rascunho do Montador antes de juntar as malhas (no jogo as tábuas são o MultiMesh).
## E põe o peitoril e a moldura de cada janela DENTRO da peça de parede do vão: assim eles entram
## no mesmo lote da parede (mesmo material = nenhum desenho a mais) e recebem a luz assada.
static func esconder(c: Construtor) -> void:
	for i in c.pecas.size():
		if String(c.pecas[i]["id"]) == "barricada":
			c._nos[i].visible = false
			_montar_peitoril(c, i)


## Tira os peitoris (chamado ao voltar para o Montador, depois de desfazer os lotes).
static func tirar_peitoris(c: Construtor) -> void:
	for no in c._nos:
		if not is_instance_valid(no):
			continue
		var p := no.get_node_or_null("PeitorilJanela")
		if p:
			no.remove_child(p)
			p.queue_free()


## Peças de parede em volta da janela i: a parede com o vão (uma por "pele": a de dentro e a de
## fora) e as faixas baixas (meia-parede, rodapé) que param nos lados do vão.
## Cada item: [índice da peça, é a do vão].
static func _paredes_da_janela(c: Construtor, i: int, xf: Transform3D, w: float) -> Array:
	var lista: Array = []
	for k in c.pecas.size():
		var d: Dictionary = c.pecas[k]
		if String(d["id"]) != "parede" or float(d["y"]) > PEITORIL - 0.05:
			continue
		var no := c._nos[k]
		if not is_instance_valid(no):
			continue
		var l := xf.affine_inverse() * no.global_position
		if absf(l.z) > 0.35 or absf(l.y) > 0.3:
			continue
		var paralela := absf(xf.basis.z.normalized().dot(no.global_basis.z.normalized())) > 0.95
		if not paralela:
			continue
		var vao := String(d.get("ab_tipo", "")) != ""
		var meia := Catalogo.aabb("parede", c._esc(d)).size.x * 0.5
		if vao and absf(l.x) < 0.3:
			lista.append([k, true])
		elif not vao and absf(l.x) - meia < w * 0.5 + 0.1 and absf(l.x) < w * 0.5 + 1.5:
			lista.append([k, false])  # faixa que encosta no lado do vão
	return lista


static func _montar_peitoril(c: Construtor, i: int) -> void:
	var no_b := c._nos[i]
	var esc := c._esc(c.pecas[i])
	var w := 1.6 * esc.x
	var h := 2.2 * esc.y
	var xf := no_b.global_transform.orthonormalized()
	var pecas: Array = []  # [tamanho, posição (no espaço da janela), material, nó pai]
	var z0 := INF
	var z1 := -INF
	var feitas := {}
	var pai: Node3D = null
	for item in _paredes_da_janela(c, i, xf, w):
		var k: int = item[0]
		var d: Dictionary = c.pecas[k]
		var no := c._nos[k]
		if no.get_node_or_null("PeitorilJanela"):
			return  # já tem (duas barricadas no mesmo vão)
		var cx := Catalogo.aabb("parede", c._esc(d))
		var mat: Material = null
		for mi in no.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).material_override:
				mat = (mi as MeshInstance3D).material_override
				break
		if mat == null:
			continue
		var y := float(d["y"])
		var alt := minf(cx.size.y, PEITORIL - y) if not item[1] else PEITORIL
		var prof := maxf(cx.size.z, 0.04)
		var zc := (xf.affine_inverse() * no.global_position).z
		var chave := "%d_%.2f_%.2f_%.2f" % [mat.get_instance_id(), y, alt, zc]
		if alt < 0.02 or feitas.has(chave):
			continue
		feitas[chave] = true
		pecas.append([Vector3(w, alt, prof), Vector3(0, y + alt * 0.5, zc), mat, no])
		z0 = minf(z0, zc - prof * 0.5)
		z1 = maxf(z1, zc + prof * 0.5)
		if item[1] and pai == null:
			pai = no
	if pecas.is_empty():
		# janela sem parede em volta: um peitoril de reboco na própria barricada
		pecas.append([Vector3(w, PEITORIL, 0.2), Vector3(0, PEITORIL * 0.5, 0), Catalogo.material(Color("#E9E1D6")), no_b])
		z0 = -0.1
		z1 = 0.1
	if pai == null:
		pai = pecas[0][3]
	no_b.set_meta("face_dentro", z1 + 0.02)
	# parapeito (sai um pouco para os dois lados) e moldura (laterais e verga) da parede inteira
	var moldura := Catalogo.material(COR_MOLDURA)
	var prof_m := z1 - z0 + 0.04
	var zm := (z0 + z1) * 0.5
	pecas.append([Vector3(w + 0.16, 0.05, z1 - z0 + 0.14), Vector3(0, PEITORIL + 0.025, zm), moldura, pai])
	pecas.append([Vector3(0.07, h - PEITORIL, prof_m), Vector3(-w * 0.5 + 0.035, (h + PEITORIL) * 0.5, zm), moldura, pai])
	pecas.append([Vector3(0.07, h - PEITORIL, prof_m), Vector3(w * 0.5 - 0.035, (h + PEITORIL) * 0.5, zm), moldura, pai])
	pecas.append([Vector3(w, 0.08, prof_m), Vector3(0, h - 0.04, zm), moldura, pai])
	for p in pecas:
		var dono: Node3D = p[3]
		var raiz: Node3D = dono.get_node_or_null("PeitorilJanela")
		if raiz == null:
			raiz = Node3D.new()
			raiz.name = "PeitorilJanela"
			dono.add_child(raiz)
			raiz.global_transform = xf
		var mi := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = p[0]
		Catalogo.subdividir(m)
		mi.mesh = m
		mi.position = p[1]
		mi.material_override = p[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)


static func tem_barricadas(c: Construtor) -> bool:
	for d in c.pecas:
		if String(d["id"]) == "barricada":
			return true
	return false


func ligar(c: Construtor, j: Jogador, prog: Progressao, h: Horda, hud: CanvasLayer) -> void:
	construtor = c
	jogador = j
	progressao = prog
	horda = h
	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		if String(d["id"]) != "barricada":
			continue
		var no := c._nos[i]
		var esc := c._esc(d)
		var jan := {"i": i, "xf": no.global_transform.orthonormalized(), "w": 1.6 * esc.x, "h": 2.2 * esc.y,
			"tabuas": TABUAS, "queda": [], "z": float(no.get_meta("face_dentro", 0.12)), "soltas": {}}
		var q: Array[float] = []
		q.resize(TABUAS)
		q.fill(-1.0)
		jan["queda"] = q
		_corpo(jan, CAMADA_JANELA, 0.3)
		jan["forma_tab"] = _corpo(jan, CAMADA_TABUAS, 0.2)
		janelas.append(jan)
	if janelas.is_empty():
		return
	jogador.collision_mask |= CAMADA_JANELA
	Zumbi.mascara_extra = CAMADA_TABUAS
	_montar_tabuas()
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 700
	_aviso = Label.new()
	_aviso.name = "AvisoJanela"
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aviso.offset_left = -360
	_aviso.offset_right = 360
	_aviso.offset_top = 100
	_aviso.offset_bottom = 140
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.add_theme_font_override("font", _fonte)
	_aviso.add_theme_font_size_override("font_size", 20)
	_aviso.add_theme_color_override("font_color", Color("#FFF0CF"))
	_aviso.add_theme_color_override("font_outline_color", Color("#211C2B"))
	_aviso.add_theme_constant_override("outline_size", 8)
	_aviso.visible = false
	hud.add_child(_aviso)


func desligar() -> void:
	Zumbi.mascara_extra = 0
	if is_instance_valid(jogador):
		jogador.collision_mask &= ~CAMADA_JANELA
	if is_instance_valid(_aviso):
		_aviso.queue_free()
	if construtor:
		for jan in janelas:
			var i: int = jan["i"]
			if i < construtor._nos.size():
				construtor._nos[i].visible = true
				construtor._aplicar_vis(construtor._nos[i], construtor.pecas[i])
	janelas.clear()


func _corpo(jan: Dictionary, camada: int, esp: float) -> CollisionShape3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = camada
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(jan["w"], jan["h"], esp)
	forma.shape = caixa
	corpo.add_child(forma)
	add_child(corpo)
	var xf: Transform3D = jan["xf"]
	corpo.global_transform = Transform3D(xf.basis, xf.origin + xf.basis.y * (float(jan["h"]) * 0.5))
	return forma


func _montar_tabuas() -> void:
	SalasLonge.registrar()
	_shader = Shader.new()
	_shader.code = SHADER_TABUA
	_tex = _textura()
	for a in janelas.size():
		var jan: Dictionary = janelas[a]
		jan["modelo"] = _modelo(float(jan["w"]), float(jan["h"]), float(jan["z"]), a % ARRANJOS.size())
		var mat := ShaderMaterial.new()
		mat.shader = _shader
		mat.set_shader_parameter("tex", _tex)
		jan["mat"] = mat
		var mi := _no_tabua(jan)
		mi.name = "Tabuas_%d" % a
		jan["no"] = mi
		_mostrar_de_pe(jan)


func _no_tabua(jan: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.material_override = jan["mat"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = jan["xf"]
	return mi


func _mostrar_de_pe(jan: Dictionary) -> void:
	var n: int = jan["tabuas"]
	(jan["no"] as MeshInstance3D).mesh = null if n == 0 else jan["modelo"]["de_pe"][n]


## Com mipmap mesmo quando a importação veio sem (de longe o veio não pode chuviscar).
static func _textura() -> Texture2D:
	var tex := Catalogo.imagem(Catalogo.PASTA_TEXTURAS_PECAS, "tabuas_janela")
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null or img.has_mipmaps():
		return tex
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Malhas de um arranjo, no espaço da janela. As janelas do mesmo tamanho dividem as mesmas malhas.
static func _modelo(w: float, h: float, z: float, arranjo: int) -> Dictionary:
	var chave := "%.2f_%.2f_%.2f_%d" % [w, h, z, arranjo]
	if _modelos.has(chave):
		return _modelos[chave]
	var tabuas: Array = []
	var de_pe: Array = [null]
	var soma: Array = []
	for k in TABUAS:
		var t := _tabua(w, h, z, arranjo, k)
		tabuas.append({"malha": _malha(t["arrays"]), "meio": t["meio"], "partes": t["partes"]})
		if soma.is_empty():
			soma = (t["arrays"] as Array).duplicate(true)
		else:
			for c in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR]:
				soma[c].append_array(t["arrays"][c])
		de_pe.append(_malha(soma))
	_modelos[chave] = {"tabuas": tabuas, "de_pe": de_pe}
	return _modelos[chave]


static func _malha(arrays: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Uma tábua do arranjo: {arrays, meio (Vector3), partes: [contorno de cada pedaço, no plano da janela]}.
static func _tabua(w: float, h: float, z: float, arranjo: int, k: int) -> Dictionary:
	var d: Array = ARRANJOS[arranjo][k]
	var acaso := RandomNumberGenerator.new()
	acaso.seed = arranjo * 100 + k + 7
	var y0 := PEITORIL + 0.05
	var meio := Vector2(0, lerpf(y0, h - 0.08, float(d[0])))
	var inclina: float = d[1]
	var larga: float = d[2]
	var tipo: String = d[3]
	# até onde vai para cada lado: passa do vão e prega na parede
	var ponta := (w * 0.5 + acaso.randf_range(0.12, 0.19)) / cos(inclina)
	var pedacos: Array = []  # [x inicial, x final, ponta esquerda quebrada?, ponta direita quebrada?]
	match tipo:
		"esq": pedacos = [[-ponta, w * acaso.randf_range(-0.06, 0.04), false, true]]
		"dir": pedacos = [[w * acaso.randf_range(-0.04, 0.06), ponta, true, false]]
		"meio": pedacos = [[-ponta, -w * acaso.randf_range(0.1, 0.16), false, true], [w * acaso.randf_range(0.1, 0.16), ponta, true, false]]
		_: pedacos = [[-ponta, ponta, false, false]]
	var zt := z + GROSSURA_TABUA * 0.5 + (GROSSURA_TABUA + 0.004 if tipo == "cruz" else 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var partes: Array = []
	for p: Array in pedacos:
		var volta := _contorno(p[0], p[1], larga, p[2], p[3], acaso)
		# o pedaço quebrado cede um pouco
		var cede := acaso.randf_range(0.02, 0.05) * (1.0 if p[2] else -1.0) if p[2] or p[3] else 0.0
		var preso := Vector2(p[1] if p[2] else p[0], 0)
		var plano := Transform2D(inclina, meio) * Transform2D(0, preso) * Transform2D(cede, Vector2.ZERO) * Transform2D(0, -preso)
		_extrudar(st, volta, larga, plano, zt, int(d[4]), acaso.randf())
		for lado: float in [-1.0, 1.0]:
			if (lado < 0.0 and p[2]) or (lado > 0.0 and p[3]):
				continue
			var xp: float = p[0] if lado < 0.0 else p[1]
			_prego(st, plano * Vector2(xp - lado * acaso.randf_range(0.04, 0.06), larga * acaso.randf_range(0.16, 0.26)), zt)
			_prego(st, plano * Vector2(xp - lado * acaso.randf_range(0.055, 0.09), -larga * acaso.randf_range(0.16, 0.26)), zt)
		partes.append(plano * volta)
	return {"arrays": st.commit_to_arrays(), "meio": Vector3(meio.x, meio.y, zt), "partes": partes}


## Contorno de um pedaço, no sentido anti-horário: beiradas tortas com lascas, ponta serrada ou quebrada.
static func _contorno(x0: float, x1: float, larga: float, quebra0: bool, quebra1: bool, acaso: RandomNumberGenerator) -> PackedVector2Array:
	var m := larga * 0.5
	var v := PackedVector2Array()
	var dentro0 := 0.13 if quebra0 else 0.02
	var dentro1 := 0.13 if quebra1 else 0.02
	var passos := maxi(2, roundi((x1 - x0) / 0.42))
	for i in passos + 1:  # beirada de baixo
		var x := lerpf(x0 + dentro0, x1 - dentro1, float(i) / passos)
		v.append(Vector2(x, -m + acaso.randf_range(0.0, 0.007)))
	_ponta(v, x1, m, 1.0, quebra1, acaso)
	var lasca := acaso.randi_range(1, passos - 1)
	for i in passos + 1:  # beirada de cima, com uma lasca arrancada
		var x := lerpf(x1 - dentro1, x0 + dentro0, float(i) / passos)
		if i == lasca:
			v.append(Vector2(x + 0.05, m - 0.002))
			v.append(Vector2(x + 0.02, m - larga * 0.16))
			v.append(Vector2(x - 0.045, m - 0.004))
		else:
			v.append(Vector2(x, m - acaso.randf_range(0.0, 0.007)))
	_ponta(v, x0, m, -1.0, quebra0, acaso)
	return v


static func _ponta(v: PackedVector2Array, x: float, m: float, lado: float, quebrada: bool, acaso: RandomNumberGenerator) -> void:
	# de baixo para cima na direita (lado 1), de cima para baixo na esquerda
	if not quebrada:
		v.append(Vector2(x + lado * acaso.randf_range(-0.012, 0.004), -m * 0.55 * lado))
		v.append(Vector2(x - lado * acaso.randf_range(0.012, 0.024), m * acaso.randf_range(-0.1, 0.15) * lado))
		v.append(Vector2(x + lado * acaso.randf_range(-0.008, 0.006), m * 0.6 * lado))
		return
	# farpas: compridas e curtas alternadas
	var fundo := [0.02, 0.1, 0.0, 0.085, 0.045, 0.12]
	for i in fundo.size():
		var y := lerpf(-0.78, 0.8, float(i) / (fundo.size() - 1)) * m * lado
		v.append(Vector2(x - lado * (float(fundo[i]) + acaso.randf_range(-0.012, 0.012)), y))


## Frente recuada na altura (chanfro), beirada e fundo de um contorno.
static func _extrudar(st: SurfaceTool, volta: PackedVector2Array, larga: float, plano: Transform2D, z: float, madeira: int, desloc: float) -> void:
	var g := GROSSURA_TABUA * 0.5
	var enc := 1.0 - CHANFRO * 2.0 / larga
	var tris := Geometry2D.triangulate_polygon(volta)
	var uv := func(p: Vector2, fora: bool) -> Vector2:
		# a beirada pega a madeira logo ao lado, sem cair na faixa vizinha
		var alto := clampf(0.5 - p.y / ALT_TEXTURA, 0.03, 0.97) if not fora else clampf(0.5 - p.y * 1.12 / ALT_TEXTURA, 0.02, 0.98)
		return Vector2(p.x / COMP_TEXTURA + desloc, (alto + madeira) * 0.25)
	var ponto := func(p: Vector2, zz: float) -> Vector3:
		var q := plano * p
		return Vector3(q.x, q.y, z + zz)
	for lado: float in [1.0, -1.0]:
		st.set_color(Color.WHITE if lado > 0.0 else Color(0.8, 0.76, 0.78))
		for t in range(0, tris.size(), 3):
			var v: Array[Vector2] = [volta[tris[t]], volta[tris[t + 1]], volta[tris[t + 2]]]
			# no Godot a frente é no sentido horário
			if ((v[1] - v[0]).cross(v[2] - v[0]) > 0.0) == (lado > 0.0):
				v.reverse()
			for q in v:
				st.set_normal(Vector3(0, 0, lado))
				var p := Vector2(q.x, q.y * enc) if lado > 0.0 else q
				st.set_uv(uv.call(p, false))
				st.add_vertex(ponto.call(p, g * lado))
	for k in volta.size():
		var p := volta[k]
		var r := volta[(k + 1) % volta.size()]
		var n2 := plano.basis_xform(Vector2(r.y - p.y, p.x - r.x)).normalized()
		var pd := Vector2(p.x, p.y * enc)
		var rd := Vector2(r.x, r.y * enc)
		# chanfro (frente) e beirada
		st.set_color(Color.WHITE)
		_faixa(st, ponto, uv, pd, rd, p, r, g, g - CHANFRO, Vector3(n2.x, n2.y, 0.75).normalized())
		st.set_color(Color(0.72, 0.66, 0.68))
		_faixa(st, ponto, uv, p, r, p, r, g - CHANFRO, -g, Vector3(n2.x, n2.y, 0))


static func _faixa(st: SurfaceTool, ponto: Callable, uv: Callable, a: Vector2, b: Vector2, c: Vector2, d: Vector2, z0: float, z1: float, n: Vector3) -> void:
	for q: Array in [[a, z0, false], [c, z1, true], [d, z1, true], [a, z0, false], [d, z1, true], [b, z0, false]]:
		st.set_normal(n)
		st.set_uv(uv.call(q[0], q[2]))
		st.add_vertex(ponto.call(q[0], q[1]))


## Cabeça de prego em relevo, com um anel escuro em volta.
static func _prego(st: SurfaceTool, c: Vector2, z: float) -> void:
	var f := z + GROSSURA_TABUA * 0.5
	var anel := func(raio: float, zz: float, i: int) -> Vector3:
		var a := TAU * i / 6.0 + 0.3
		return Vector3(c.x + cos(a) * raio, c.y + sin(a) * raio, zz)
	st.set_uv(Vector2.ZERO)
	for i in 6:
		st.set_normal(Vector3(0, 0, 1))
		st.set_color(Color(0.2, 0.12, 0.16, 0.0))
		for p: Vector3 in [Vector3(c.x, c.y - 0.003, f + 0.001), anel.call(RAIO_PREGO * 1.5, f + 0.001, i + 1), anel.call(RAIO_PREGO * 1.5, f + 0.001, i)]:
			st.add_vertex(p)
		st.set_color(Color(0.62, 0.6, 0.68, 0.0))
		var a := TAU * (i + 0.5) / 6.0 + 0.3
		st.set_normal(Vector3(cos(a), sin(a), 0.9).normalized())
		for p: Vector3 in [Vector3(c.x, c.y, f + 0.011), anel.call(RAIO_PREGO, f + 0.003, i + 1), anel.call(RAIO_PREGO, f + 0.003, i)]:
			st.add_vertex(p)


## Tábua k caindo há "queda" segundos, no espaço da janela: solta da parede, gira e cai para dentro.
static func _xf_queda(jan: Dictionary, k: int, queda: float) -> Transform3D:
	var meio: Vector3 = jan["modelo"]["tabuas"][k]["meio"]
	var t := clampf(queda / TEMPO_QUEDA, 0.0, 1.0)
	var vira := t * (0.4 + 0.12 * float(k % 3)) * (1.0 if k % 2 == 0 else -1.0)
	var giro := Basis(Vector3.BACK, vira) * Basis(Vector3.RIGHT, t * 1.5)
	return Transform3D(giro, meio + Vector3(0, -t * t * meio.y, 0.06 + t * 0.6)) * Transform3D(Basis(), -meio)


# ------------------------------------------------------------------ luz
## Mede a luz dos dois lados da janela "a" e passa para as tábuas dela.
func _iluminar(a: int) -> void:
	var cores := _luz_da_janela(a)
	if not cores.is_empty():
		_por_luz(a, cores[0], cores[1])


## [dentro, fora]; vazio enquanto a luz do mapa ainda está assando.
func _luz_da_janela(a: int) -> Array[Color]:
	if Zumbi.luz == null or not Catalogo.luz_assada:
		return []
	var xf: Transform3D = janelas[a]["xf"]
	var meio := xf.origin + Vector3.UP * (PEITORIL + float(janelas[a]["h"])) * 0.5
	var cores: Array[Color] = []
	for lado: float in [1.0, -1.0]:
		var n := xf.basis.z * lado
		var p := meio + n * 0.6
		var l := Zumbi.luz.amostrar(p)
		if l.is_empty():
			return []
		var frente := clampf((l["dir"] as Vector3).dot(n), 0.0, 1.0)
		var c: Color = l["ambiente"] + l["direta"] * (0.35 + 0.65 * frente)
		# o escuro das salas distantes já entra no shader, aos poucos
		c = c / (1.0 - SalasLonge.escuro_em(p) * 0.85)
		var mx := maxf(c.r, maxf(c.g, c.b))
		if mx > 1.0:
			c = c / mx
		cores.append(Color(maxf(c.r, LUZ_MINIMA), maxf(c.g, LUZ_MINIMA), maxf(c.b, LUZ_MINIMA)))
	return cores


func _por_luz(a: int, dentro: Color, fora: Color) -> void:
	var mat: ShaderMaterial = janelas[a]["mat"]
	mat.set_shader_parameter("luz_dentro", Vector3(dentro.r, dentro.g, dentro.b))
	mat.set_shader_parameter("luz_fora", Vector3(fora.r, fora.g, fora.b))


func _process(delta: float) -> void:
	if janelas.is_empty() or not is_instance_valid(jogador):
		return
	_animar_quedas(delta)
	_conserto(delta)
	# uma janela por vez: a volta toda leva poucos segundos e não pesa
	_t_luz -= delta
	if _t_luz <= 0.0:
		_t_luz = LUZ_A_CADA
		_luz_da_vez = (_luz_da_vez + 1) % janelas.size()
		_iluminar(_luz_da_vez)


func _animar_quedas(delta: float) -> void:
	for jan in janelas:
		var soltas: Dictionary = jan["soltas"]
		if soltas.is_empty():
			continue
		var q: Array[float] = jan["queda"]
		for k: int in soltas.keys():
			q[k] += delta
			var mi: MeshInstance3D = soltas[k]
			if q[k] >= TEMPO_QUEDA:
				mi.queue_free()
				soltas.erase(k)
			else:
				mi.global_transform = (jan["xf"] as Transform3D) * _xf_queda(jan, k, q[k])


## Posição de um ponto no "espaço da janela" (x = ao longo, z > 0 = dentro).
static func local_de(jan: Dictionary, p: Vector3) -> Vector3:
	return (jan["xf"] as Transform3D).affine_inverse() * p


func _conserto(delta: float) -> void:
	_perto = {}
	var pj := jogador.global_position
	for jan in janelas:
		if int(jan["tabuas"]) >= TABUAS:
			continue
		var l := local_de(jan, pj)
		if l.z > 0.0 and l.z < DIST_CONSERTAR and absf(l.x) < float(jan["w"]) * 0.5 + 0.6 and absf(l.y) < 1.5:
			_perto = jan
			break
	var bloqueada := not _perto.is_empty() and _criatura_na_janela(_perto)
	if is_instance_valid(_aviso):
		_aviso.visible = not _perto.is_empty()
		if _aviso.visible:
			_aviso.text = "Criatura passando pela janela!" if bloqueada else "Segure E: consertar a janela (+%d por tábua)" % PONTOS_TABUA
	if _perto.is_empty() or bloqueada or not Input.is_physical_key_pressed(KEY_E) or jogador.travado:
		_t_conserto = 0.0
		return
	_t_conserto += delta
	if _t_conserto >= TEMPO_CONSERTAR:
		_t_conserto = 0.0
		pregar(_perto)


func _criatura_na_janela(jan: Dictionary) -> bool:
	if horda == null:
		return false
	for z in horda.vivos:
		if not is_instance_valid(z) or z.morto:
			continue
		var l := local_de(jan, z.global_position)
		if absf(l.x) < float(jan["w"]) * 0.5 + 0.2 and l.z > -0.3 and l.z < 0.5:
			return true
	return false


## Prega 1 tábua de volta. Devolve true se pregou.
func pregar(jan: Dictionary) -> bool:
	var n: int = jan["tabuas"]
	if n >= TABUAS:
		return false
	var q: Array[float] = jan["queda"]
	q[n] = -1.0
	if jan["soltas"].has(n):
		(jan["soltas"][n] as Node).queue_free()
		jan["soltas"].erase(n)
	jan["tabuas"] = n + 1
	_mostrar_de_pe(jan)
	(jan["forma_tab"] as CollisionShape3D).set_deferred("disabled", false)
	if progressao:
		progressao.dar_pontos(PONTOS_TABUA)
	return true


## Arranca a tábua de cima. Devolve quantas sobraram.
func arrancar(jan: Dictionary) -> int:
	var n: int = jan["tabuas"]
	if n <= 0:
		return 0
	n -= 1
	var q: Array[float] = jan["queda"]
	q[n] = 0.0
	jan["tabuas"] = n
	_mostrar_de_pe(jan)
	var solta := _no_tabua(jan)
	solta.mesh = jan["modelo"]["tabuas"][n]["malha"]
	jan["soltas"][n] = solta
	if n == 0:
		(jan["forma_tab"] as CollisionShape3D).set_deferred("disabled", true)
	return n


func _physics_process(delta: float) -> void:
	if janelas.is_empty() or horda == null:
		return
	for z in horda.vivos:
		if not is_instance_valid(z) or z.morto:
			continue
		var achou: Dictionary = {}
		var pulo := 0.0
		for jan in janelas:
			var l := local_de(jan, z.global_position)
			if absf(l.x) < float(jan["w"]) * 0.5 + 0.3 and absf(l.z) < ALCANCE_PULO and absf(l.y) < 1.0:
				# passando pelo vão: sobe no peitoril, passa e desce do outro lado
				var t := clampf((ALCANCE_PULO - absf(l.z)) / 0.4, 0.0, 1.0)
				pulo = maxf(pulo, PEITORIL * smoothstep(0.0, 1.0, t) if int(jan["tabuas"]) <= 0 else 0.0)
			if int(jan["tabuas"]) <= 0:
				continue
			if l.z < 0.05 and l.z > -DIST_ARRANCAR - 0.25 and absf(l.x) < float(jan["w"]) * 0.5 + 0.35 and absf(l.y) < 1.0:
				achou = jan
				break
		z.altura_peitoril = pulo
		var id := z.get_instance_id()
		if achou.is_empty():
			z.na_janela = Vector3.INF
			_t_arranca.erase(id)
			continue
		var xf: Transform3D = achou["xf"]
		z.na_janela = xf.origin
		var t: float = _t_arranca.get(id, 0.0) + delta
		if t >= TEMPO_ARRANCAR:
			t = 0.0
			arrancar(achou)
		_t_arranca[id] = t
