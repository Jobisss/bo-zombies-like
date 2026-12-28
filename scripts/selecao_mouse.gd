class_name SelecaoMouse
extends Node3D
## Os efeitos do rato (Mouse Bumerangue do 2º turbo), todos de computador: rastro de ponteiros no voo,
## caixa de seleção andando em volta de quem está marcado, o retângulo que o "Selecionar Tudo" (G)
## arrasta sobre a horda, a janela "Excluir seleção?" e os arquivos em que a criatura se desfaz.
## Só visual, sem luz nem transparência: três MultiMesh. As figuras andam na placa de vídeo; o
## processador só muda as caixas de lugar. O nó some quando não há nada no ar.
## Pintado depois do Contorno (prioridade 101), como RaioSaltador.

const PECAS := 160
const NA_TELA := 8
const CAIXAS := 40
const NUNCA := Transform3D(Vector3(-99, 0.01, 0), Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
enum { PONTEIRO, ARQUIVO, PIXEL, LIXEIRA, JANELA }
enum { PARADO, VOA, NA_JANELA }
## Tempos do "Selecionar Tudo", contados do aperto (o dano sai em EXCLUI).
const ARRASTA := 0.34
const ABRE_JANELA := 0.36
const CLICA := 0.68
const EXCLUI := 0.75
const JANELA_DURA := 0.62
## Onde o ponteiro para na janela, em larguras dela, a partir do centro: em cima do "Sim".
const NO_SIM := Vector2(-0.17, -0.115)

## Coluna X da instância: nascimento, duração, até onde do tempo o ponteiro anda; Y: tamanho e o ponto
## de saída na tela; Z: o caminho (VOA) ou o ponto de chegada na tela (NA_JANELA).
## COLOR: figura / 4, semente, jeito / 2.
const FIGURA := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never%s;
uniform sampler2D figuras : source_color, filter_linear, repeat_disable;
instance uniform float t = 0.0;
varying flat vec3 tinta;
varying flat float aperta;
varying vec2 lugar;
void vertex() {
	float idade = t - MODEL_MATRIX[0].x;
	float k = idade / MODEL_MATRIX[0].y;
	float vivo = step(0.0, k) * step(k, 1.0);
	k = clamp(k, 0.0, 1.0);
	int qual = int(COLOR.r * 4.0 + 0.5);
	int jeito = int(COLOR.b * 2.0 + 0.5);
	float semente = COLOR.g;
	float raio = MODEL_MATRIX[1].x * vivo;
	vec3 p = MODEL_MATRIX[3].xyz;
	vec2 v = VERTEX.xy;
	vec2 anda = vec2(0.0);
	tinta = vec3(1.0);
	aperta = 0.0;
	lugar = vec2((UV.x + float(qual)) * 0.125, 0.8 + UV.y * 0.2);
	if (qual == 4) {
		// a janela pula aberta e, no clique, fecha como tela de TV
		lugar = vec2(UV.x, UV.y * 0.8);
		v.y *= 0.5;
		float abre = clamp(idade / 0.13, 0.0, 1.0);
		v *= abre * (1.0 + 0.55 * sin(abre * 3.1416));
		aperta = step(MODEL_MATRIX[0].z, k);
		float fecha = smoothstep(0.86, 1.0, k);
		v *= vec2(1.0 + fecha * 0.25, 1.0 - fecha * 0.97);
	} else if (qual == 0) {
		v += vec2(0.42, -0.44); // a ponta do ponteiro é o ponto dele
	}
	if (jeito == 0) {
		// rastro: some aos degraus, como o rastro do ponteiro no computador
		raio *= 1.0 - floor(k * 5.0) * 0.17;
	} else if (jeito == 1) {
		float g = semente * 6.2832 + idade * (semente - 0.5) * 22.0;
		v = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * v;
		p += MODEL_MATRIX[2].xyz * (1.0 - pow(1.0 - k, 2.0)) + vec3(0.0, -2.6 * idade * idade, 0.0);
		raio *= (0.4 + 0.6 * smoothstep(0.0, 0.12, k)) * (1.0 - smoothstep(0.55, 1.0, k));
		if (qual == 2) {
			tinta = semente < 0.34 ? vec3(0.10, 0.76, 0.96) : (semente < 0.67 ? vec3(1.0, 0.13, 0.42) : vec3(0.16, 0.06, 0.52));
		}
	} else if (qual == 0) {
		float chega = smoothstep(0.0, MODEL_MATRIX[0].z, k);
		anda = mix(MODEL_MATRIX[1].yz, MODEL_MATRIX[2].xy, chega);
		// o tranquinho do clique
		raio *= 1.0 - 0.28 * smoothstep(MODEL_MATRIX[0].z, MODEL_MATRIX[0].z + 0.05, k) * (1.0 - smoothstep(MODEL_MATRIX[0].z + 0.05, MODEL_MATRIX[0].z + 0.14, k));
	}
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(v * raio + anda, 0.0);
}
void fragment() {
	vec2 u = lugar;
	// "Sim" apertado: o botão desce e escurece
	bool sim = aperta > 0.5 && u.x > 0.118 && u.x < 0.468 && u.y > 0.49 && u.y < 0.71;
	vec4 c = texture(figuras, u);
	if (c.a < 0.5) discard;
	ALBEDO = c.rgb * tinta;
	if (sim) ALBEDO = mix(ALBEDO, vec3(0.10, 0.60, 0.90), step(0.5, ALBEDO.r) * step(ALBEDO.g, 0.5));
	ALPHA = 1.0;
}
"""
## Moldura de frente para a câmera. Coluna X: nascimento, duração, jeito (0 = caixa em volta da
## criatura, 1 = retângulo que o ponteiro arrasta); Y: meia largura e meia altura.
## VERTEX.xy = canto (-1 ou 1); UV = para onde a grossura vai; UV2.y = se é alça.
const MOLDURA := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
instance uniform float t = 0.0;
varying float anda;
varying vec2 alca;
varying flat float eh_alca;
varying flat vec3 viva;
void vertex() {
	float idade = t - MODEL_MATRIX[0].x;
	float resta = MODEL_MATRIX[0].y - idade;
	float vivo = step(0.0, idade) * step(0.0, resta);
	float arrasta = MODEL_MATRIX[0].z;
	vec2 meia = MODEL_MATRIX[1].xy;
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float longe = length(c);
	// meio metro para a câmera, para não entrar no corpo; encolhe junto e parece no mesmo lugar
	float puxa = max(1.0 - 0.55 / max(longe, 0.01), 0.35);
	vec2 canto = VERTEX.xy;
	if (arrasta > 0.5) {
		// cresce do canto de cima à esquerda, seguindo o ponteiro
		float cresce = smoothstep(0.0, 0.30, idade);
		canto = vec2(mix(-1.0, canto.x, canto.x > 0.0 ? cresce : 1.0), mix(1.0, canto.y, canto.y < 0.0 ? cresce : 1.0));
	} else {
		// fecha em cima da criatura com um tranco; no fim pisca e some
		float entra = clamp(idade / 0.14, 0.0, 1.0);
		canto *= 1.0 + 0.9 * (1.0 - entra) * (1.0 - entra);
		vivo *= resta < 0.5 ? step(0.5, fract(resta * 8.0)) : 1.0;
	}
	float grossa = clamp(longe * 0.0034, 0.0075, 0.045) * (1.0 + 0.7 * arrasta);
	viva = arrasta > 0.5 ? vec3(0.0, 0.42, 0.90) : vec3(1.0, 0.045, 0.38);
	vec2 v = canto * meia + UV * grossa;
	VERTEX = c * puxa + vec3(v * puxa * vivo, 0.0);
	eh_alca = UV2.y;
	alca = UV;
	anda = (canto.x * meia.x - canto.y * meia.y) / clamp(longe * 0.020, 0.05, 0.28);
}
void fragment() {
	if (eh_alca > 0.5) {
		ALBEDO = max(abs(alca.x), abs(alca.y)) > 1.9 ? vec3(0.030, 0.012, 0.090) : vec3(1.0);
	} else {
		// formiguinhas andando
		ALBEDO = fract(anda - t * 2.2) < 0.55 ? vec3(1.0) : viva;
	}
	ALPHA = 1.0;
}
"""

static var _malhas: Array[Mesh] = []
static var _mats: Array[ShaderMaterial] = []
static var _unica: SelecaoMouse

var _grupos: Array[MultiMeshInstance3D] = []
var _proximo: Array[int] = [0, 0]
var _presas := {}  # criatura -> {i, nasce, ate, solta (só o retângulo não tem criatura)}
var _livres: Array[int] = []
var _apagando := {}  # criatura -> até quando a gente espera ela morrer para sumir com o corpo
var _t := 0.0
var _ate := 0.0


## A do mundo onde "no" está: uma só para todos, porque a caixa é da criatura e não de quem marcou.
static func de(no: Node) -> SelecaoMouse:
	var tela := no.get_viewport()
	if not is_instance_valid(_unica) or _unica.is_queued_for_deletion() or _unica.get_parent() != tela:
		if is_instance_valid(_unica):
			_unica.queue_free()
		_unica = SelecaoMouse.new()
		_unica.name = "SelecaoMouse"
		tela.add_child(_unica)
	return _unica


func _init() -> void:
	_preparar()
	for i in 3:
		var g := _grupo(i, [PECAS, NA_TELA, CAIXAS][i])
		add_child(g)
		_grupos.append(g)
	for i in CAIXAS:
		_livres.append(CAIXAS - 1 - i)


func _ready() -> void:
	top_level = true
	_acordar(_ate > _t)


## Parado e pequeno, para a placa de vídeo já conhecer as pinturas (VisualTurbo.aquecer).
static func amostra() -> Node3D:
	_preparar()
	var raiz := Node3D.new()
	for i in 3:
		var g := _grupo(i, 1)
		g.multimesh.set_instance_transform(0, Transform3D(Vector3(-0.5, 1000, 0), Vector3(0.1, 0.1, 0), Vector3.ZERO, Vector3.ZERO))
		raiz.add_child(g)
	return raiz


# ------------------------------------------------------------------ o que o Atirador e o voo chamam
## Um ponteiro que fica para trás enquanto o rato voa.
func rastro(ponto: Vector3, olho: Vector3) -> void:
	_figura(PONTEIRO, PARADO, ponto, 0.34, clampf(ponto.distance_to(olho) * 0.052, 0.07, 0.48))


## Caixa de seleção que acompanha a criatura por "dura" segundos.
func marcar(z: Node3D, dura: float) -> void:
	_comecar()
	if _presas.has(z):
		var velha: Dictionary = _presas[z]
		velha["ate"] = maxf(velha["ate"], _t + dura)
		_ate = maxf(_ate, velha["ate"])
		return
	if _livres.is_empty():
		return
	_presas[z] = {"i": _livres.pop_back(), "nasce": _t, "ate": _t + dura}
	_ate = maxf(_ate, _t + dura)
	_seguir()


## O retângulo que o ponteiro arrasta. medida: meia largura e meia altura.
func arrastar(meio: Vector3, medida: Vector2) -> void:
	_comecar()
	if _livres.is_empty():
		return
	var i: int = _livres.pop_back()
	_presas[i] = {"i": i, "nasce": _t, "ate": _t + ARRASTA}
	_ate = maxf(_ate, _t + ARRASTA)
	_caixa(i, Transform3D(Basis(Vector3(_t, ARRASTA, 1), Vector3(medida.x, medida.y, 0), Vector3.ZERO), meio))
	var de_onde := Vector2(-medida.x, medida.y)
	_na_tela(PONTEIRO, meio, ARRASTA, clampf(medida.x * 0.16, 0.10, 0.6), de_onde, Vector2(medida.x, -medida.y), 0.88)


## A janela "Excluir seleção?" e o ponteiro que vai no "Sim".
func abrir_janela(meio: Vector3, largura: float) -> void:
	_comecar()
	var clica := (CLICA - ABRE_JANELA) / JANELA_DURA
	_na_tela(JANELA, meio, JANELA_DURA, largura, Vector2.ZERO, Vector2.ZERO, clica)
	_na_tela(PONTEIRO, meio, JANELA_DURA * 0.92, largura * 0.26, Vector2(0.42, -0.46) * largura, NO_SIM * largura, clica / 0.92)


## A criatura vira arquivos e pixels. Se ela morrer, o corpo some junto: foi excluída.
func apagar(z: Variant, ponto: Vector3) -> void:
	for i in 9:
		var g := i * TAU / 9.0 + randf()
		var vai := Vector3(cos(g) * randf_range(0.35, 0.85), randf_range(0.7, 1.5), sin(g) * randf_range(0.35, 0.85))
		var de_onde := ponto + Vector3(cos(g) * 0.18, randf_range(-0.55, 0.45), sin(g) * 0.18)
		if i % 3 == 0:
			_figura(ARQUIVO, VOA, de_onde, randf_range(0.65, 0.85), 0.36, vai)
		else:
			_figura(PIXEL, VOA, de_onde, randf_range(0.5, 0.75), randf_range(0.13, 0.24), vai)
	_figura(LIXEIRA, VOA, ponto + Vector3.UP * 0.4, 0.85, 0.40, Vector3(0, 1.3, 0))
	if is_instance_valid(z):
		_apagando[z] = _t + 0.5


# ------------------------------------------------------------------ por dentro
func _comecar() -> void:
	if _ate <= _t:
		_t = 0.0  # do zero, para o tempo não perder a precisão
		_ate = 0.0
	_acordar(true)


func _figura(qual: int, jeito: int, ponto: Vector3, dura: float, tamanho: float, vai := Vector3.ZERO) -> void:
	_comecar()
	_por(0, Transform3D(Basis(Vector3(_t, dura, 0), Vector3(tamanho, 0, 0), vai), ponto), Color(qual / 4.0, randf(), jeito / 2.0))
	_ate = maxf(_ate, _t + dura + 0.05)


func _na_tela(qual: int, meio: Vector3, dura: float, tamanho: float, de_onde: Vector2, ate: Vector2, chega: float) -> void:
	_por(1, Transform3D(Basis(Vector3(_t, dura, chega), Vector3(tamanho, de_onde.x, de_onde.y), Vector3(ate.x, ate.y, 0)), meio),
		Color(qual / 4.0, 0, NA_JANELA / 2.0))
	_ate = maxf(_ate, _t + dura + 0.05)


func _por(grupo: int, lugar: Transform3D, cor: Color) -> void:
	var mm := _grupos[grupo].multimesh
	var i := _proximo[grupo]
	mm.set_instance_transform(i, lugar)
	mm.set_instance_color(i, cor)
	_proximo[grupo] = (i + 1) % mm.instance_count


func _caixa(i: int, lugar: Transform3D) -> void:
	_grupos[2].multimesh.set_instance_transform(i, lugar)


func _process(dt: float) -> void:
	_t += dt
	_seguir()
	for z: Variant in _apagando.keys():
		if not is_instance_valid(z) or _t > _apagando[z]:
			_apagando.erase(z)
		elif z.morto:
			z.visible = false
			_apagando.erase(z)
	if _t >= _ate and _apagando.is_empty():
		_acordar(false)
		# ninguém pode renascer quando o relógio voltar a zero
		for g in _grupos:
			for i in g.multimesh.instance_count:
				g.multimesh.set_instance_transform(i, NUNCA)
	for g in _grupos:
		g.set_instance_shader_parameter("t", _t)


## Põe cada caixa em volta da criatura dela e solta as que acabaram.
func _seguir() -> void:
	for z: Variant in _presas.keys():
		var p: Dictionary = _presas[z]
		var acabou: bool = _t >= p["ate"]
		if not z is int:
			acabou = acabou or not is_instance_valid(z) or z.morto or not z.is_inside_tree()
		if acabou:
			_presas.erase(z)
			_livres.append(p["i"])
			_caixa(p["i"], NUNCA)
		elif not z is int:
			var esc: float = z._esc if z is Zumbi else 1.0
			_caixa(p["i"], Transform3D(Basis(Vector3(p["nasce"], p["ate"] - p["nasce"], 0), Vector3(0.44, 0.88, 0) * esc, Vector3.ZERO),
				z.centro() + Vector3.UP * 0.10 * esc))


func _acordar(sim: bool) -> void:
	visible = sim
	set_process(sim)


static func _grupo(qual: int, quantos: int) -> MultiMeshInstance3D:
	var g := MultiMeshInstance3D.new()
	g.material_override = _mats[qual]
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as peças andam na placa de vídeo, longe da origem: sem isto a câmera deixaria de desenhar
	g.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	g.multimesh = MultiMesh.new()
	g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	g.multimesh.use_colors = true
	g.multimesh.mesh = _malhas[mini(qual / 2, 1)]
	g.multimesh.instance_count = quantos
	for i in quantos:
		g.multimesh.set_instance_transform(i, NUNCA)
		g.multimesh.set_instance_color(i, Color.BLACK)
	return g


static func _preparar() -> void:
	if not _malhas.is_empty():
		return
	# a janela aparece por cima de tudo, para o teto não cortar
	for codigo: String in [FIGURA % "", FIGURA % ", depth_test_disabled", MOLDURA]:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = codigo
		m.render_priority = 101 + _mats.size() % 2  # depois do Contorno (100); a janela, por último
		if codigo != MOLDURA:
			m.set_shader_parameter("figuras", preload("res://dados/armas_tex/mouse_efeitos.png"))
		_mats.append(m)
	_malhas = [QuadMesh.new(), _malha_moldura()]


## Quatro tiras e quatro alças nos cantos (16 triângulos).
static func _malha_moldura() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cantos := [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
	for i in 4:
		var a: Vector2 = cantos[i]
		var b: Vector2 = cantos[(i + 1) % 4]
		var fora := (a + b) * 0.5
		_quadro(st, [a, a, b, b], [-fora, fora, fora, -fora], 0.0)
	for c: Vector2 in cantos:
		_quadro(st, [c, c, c, c], [Vector2(-3, -3), Vector2(-3, 3), Vector2(3, 3), Vector2(3, -3)], 1.0)
	return st.commit()


static func _quadro(st: SurfaceTool, onde: Array, grossura: Array, alca: float) -> void:
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(grossura[k])
		st.set_uv2(Vector2(0, alca))
		st.add_vertex(Vector3(onde[k].x, onde[k].y, 0))
