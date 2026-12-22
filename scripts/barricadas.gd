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
## Leve: todas as tábuas do mapa são 1 MultiMesh (1 desenho só).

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
## Tábua fina e com vão: dá para ver quem está do lado de fora.
const ALTURA_TABUA := 0.075
const GROSSURA_TABUA := 0.03
## Quanto a tábua passa do vão, para ser pregada na parede dos dois lados.
const SOBRA_TABUA := 0.3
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

## Luz da tábua: a luz assada é por vértice e não chega no MultiMesh, então cada tábua leva a cor da
## luz medida na janela: INSTANCE_CUSTOM do lado de dentro, COLOR do lado de fora (_iluminar). O alfa do
## INSTANCE_CUSTOM escolhe a faixa da textura. Escurece com as salas distantes (SalasLonge), cada face
## pela sala do lado dela.
const SHADER_TABUA := """
shader_type spatial;
render_mode unshaded;
global uniform sampler2D salas_mapa : filter_nearest, repeat_disable;
global uniform vec4 salas_ret;
global uniform vec3 salas_cor;
global uniform float salas_t;
global uniform float luz_brilho;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
varying float v_escuro;
varying vec3 v_luz;
varying vec2 v_uv;
void vertex() {
	float lado = VERTEX.z >= 0.0 ? 1.0 : -1.0;
	vec2 m = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	vec2 f = normalize(MODEL_MATRIX[2].xz + vec2(1e-5));
	vec2 e = textureLod(salas_mapa, (m + f * 0.8 * lado - salas_ret.xy) * salas_ret.zw, 0.0).rg;
	v_escuro = mix(e.r, e.g, salas_t);
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	// frente e fundo com a luz cheia; quina de cima clara, de baixo e das pontas escura
	float tom = abs(NORMAL.z) > 0.5 ? 1.12 : 0.76 + 0.44 * n.y;
	v_luz = (lado > 0.0 ? INSTANCE_CUSTOM.rgb : COLOR.rgb) * tom * luz_brilho;
	v_uv = vec2(UV.x, (UV.y + floor(INSTANCE_CUSTOM.a * 4.0)) * 0.25);
}
void fragment() {
	ALBEDO = mix(texture(tex, v_uv).rgb * v_luz, salas_cor, v_escuro);
}
"""

var _mm: MultiMeshInstance3D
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
			"tabuas": TABUAS, "queda": [], "z": float(no.get_meta("face_dentro", 0.12))}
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
	var sh := Shader.new()
	sh.code = SHADER_TABUA
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("tex", _textura())
	var malha := _malha_tabua()
	malha.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = janelas.size() * TABUAS
	_mm = MultiMeshInstance3D.new()
	_mm.name = "Tabuas"
	_mm.multimesh = mm
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mm)
	for a in janelas.size():
		_por_luz(a, Color(0.7, 0.7, 0.74), Color(0.7, 0.7, 0.74))
		for k in TABUAS:
			mm.set_instance_transform(a * TABUAS + k, _xf_tabua(janelas[a], k, -1.0))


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


## Tábua de 1 m (a largura vem da escala) com as pontas lascadas.
static func _malha_tabua() -> ArrayMesh:
	var a := ALTURA_TABUA * 0.5
	var g := GROSSURA_TABUA * 0.5
	# volta da tábua, no sentido anti-horário vista de dentro (+Z)
	var volta := PackedVector2Array([
		Vector2(-0.488, -a), Vector2(0.494, -a), Vector2(0.5, -a * 0.35), Vector2(0.485, -a * 0.1),
		Vector2(0.497, a * 0.45), Vector2(0.49, a), Vector2(-0.496, a), Vector2(-0.484, a * 0.3),
		Vector2(-0.5, a * 0.05), Vector2(-0.492, -a * 0.5)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(volta)
	for lado: float in [1.0, -1.0]:
		for t in range(0, tris.size(), 3):
			var v: Array[Vector2] = [volta[tris[t]], volta[tris[t + 1]], volta[tris[t + 2]]]
			# no Godot a frente é no sentido horário
			if ((v[1] - v[0]).cross(v[2] - v[0]) > 0.0) == (lado > 0.0):
				v.reverse()
			for q in v:
				st.set_normal(Vector3(0, 0, lado))
				st.set_uv(Vector2(q.x + 0.5, 0.5 - q.y / ALTURA_TABUA))
				st.add_vertex(Vector3(q.x, q.y, g * lado))
	for k in volta.size():
		var p := volta[k]
		var r := volta[(k + 1) % volta.size()]
		var n := Vector3(r.y - p.y, p.x - r.x, 0).normalized()
		for c: Array in [[p, g], [p, -g], [r, -g], [p, g], [r, -g], [r, g]]:
			var q: Vector2 = c[0]
			st.set_normal(n)
			# um pouco para dentro: a quina pega a madeira, não o contorno pintado da borda
			st.set_uv(Vector2(clampf(q.x * 0.97 + 0.5, 0.0, 1.0), 0.5 - q.y * 0.7 / ALTURA_TABUA))
			st.add_vertex(Vector3(q.x, q.y, c[1]))
	return st.commit()


## Tábua k da janela (k = 0 embaixo). queda >= 0: segundos desde que foi arrancada.
func _xf_tabua(jan: Dictionary, k: int, queda: float) -> Transform3D:
	var xf: Transform3D = jan["xf"]
	var h: float = jan["h"]
	# cada tábua pregada do seu jeito, sempre igual na mesma janela
	var acaso := RandomNumberGenerator.new()
	acaso.seed = int(jan["i"]) * 31 + k * 7 + 1
	var y := PEITORIL + 0.15 + float(k) * (h - PEITORIL - 0.33) / float(TABUAS - 1) + acaso.randf_range(-0.012, 0.012)
	var inclina := acaso.randf_range(0.015, 0.06) * (1.0 if k % 2 == 0 else -1.0)
	var comprido := float(jan["w"]) + SOBRA_TABUA + acaso.randf_range(-0.06, 0.06)
	var fina := acaso.randf_range(0.9, 1.12)
	var base := Basis(Vector3.BACK, inclina) * Basis.from_scale(Vector3(comprido, fina, 1))
	# encostada na parede do lado de dentro, por cima da moldura
	var pos := Vector3(acaso.randf_range(-0.03, 0.03), y, float(jan["z"]) + GROSSURA_TABUA * 0.5 + 0.002 * float(k % 2))
	var local := Transform3D(base, pos)
	if queda >= 0.0:
		if queda >= TEMPO_QUEDA:
			return Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -5, 0))
		var t := queda / TEMPO_QUEDA
		# empurrada de fora: solta da parede, gira e cai para dentro
		var giro := Basis(Vector3.BACK, t * acaso.randf_range(0.3, 0.8) * (1.0 if k % 2 == 0 else -1.0)) * Basis(Vector3.RIGHT, t * 1.5)
		local = Transform3D(giro * base, pos + Vector3(0, -t * t * y, 0.08 + t * 0.6))
	return xf * local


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
	for k in TABUAS:
		var faixa := float((int(janelas[a]["i"]) + k * 3) % 4)
		_mm.multimesh.set_instance_custom_data(a * TABUAS + k, Color(dentro.r, dentro.g, dentro.b, (faixa + 0.5) / 4.0))
		_mm.multimesh.set_instance_color(a * TABUAS + k, Color(fora.r, fora.g, fora.b))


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
	var mm := _mm.multimesh
	for a in janelas.size():
		var jan: Dictionary = janelas[a]
		var q: Array[float] = jan["queda"]
		for k in TABUAS:
			if q[k] >= 0.0 and q[k] < TEMPO_QUEDA:
				q[k] += delta
				mm.set_instance_transform(a * TABUAS + k, _xf_tabua(jan, k, q[k]))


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
	var a := janelas.find(jan)
	var q: Array[float] = jan["queda"]
	q[n] = -1.0
	_mm.multimesh.set_instance_transform(a * TABUAS + n, _xf_tabua(jan, n, -1.0))
	jan["tabuas"] = n + 1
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
