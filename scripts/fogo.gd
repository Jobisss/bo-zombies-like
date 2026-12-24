class_name Fogo
extends Node3D
## O fogo do lança-chamas, no estilo de gibi: o jato de bolas de fogo, as labaredas em cima de quem
## pega fogo e as que ficam no chão. Só visual; as regras ficam em LancaChamas.
## Feito para placa fraca: sem luz e sem transparência de verdade. Um MultiMesh para o jato e um para as
## labaredas; o processador só escreve quando uma peça nasce (ou anda), o resto é a placa de vídeo que mexe.
## As cores são faixas chapadas cortadas do relevo de dados/efeitos/fogo.png. Onde duas bolas se cruzam
## ganha a mais quente (é a profundidade que decide), então o jato vira uma chama só, com um contorno só.

const BOLAS := 110
const LABAREDAS := 40
const NUNCA := Transform3D(Vector3(-99, 0.01, 0), Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
const VELOCIDADE := 15.0
## Uma bola a cada tanto (s) enquanto o jato está ligado.
const CADENCIA := 0.026
const BRASA := Color("#FF7A1E")
const AZUL := Color("#5BC8FF")

const CORES := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_always;
uniform sampler2D relevo : filter_linear_mipmap, repeat_enable;
instance uniform float t = 0.0;
varying flat float azul;
varying flat vec2 fundo; // profundidade da beirada e do miolo
vec3 cor_do_fogo(float v) {
	// nanquim, vermelho, laranja, amarelo e creme; no Sopro do Dragão, do anil ao branco
	vec3 c = mix(vec3(0.030, 0.004, 0.012), vec3(0.016, 0.006, 0.065), azul);
	c = mix(c, mix(vec3(0.68, 0.030, 0.014), vec3(0.10, 0.045, 0.62), azul), step(0.055, v));
	c = mix(c, mix(vec3(1.0, 0.19, 0.012), vec3(0.060, 0.26, 1.0), azul), step(0.13, v));
	c = mix(c, mix(vec3(1.0, 0.58, 0.045), vec3(0.16, 0.74, 1.0), azul), step(0.27, v));
	return mix(c, mix(vec3(1.0, 0.95, 0.60), vec3(0.86, 1.0, 1.0), azul), step(0.45, v));
}
float funda(mat4 tela, vec3 v) {
	vec4 c = tela * vec4(v, 1.0);
	return c.z / c.w * 0.5 + 0.5;
}
"""
## Coluna X da instância: nascimento, duração, semente; Y: raio no fim, azul, quanto sobe; Z: o caminho.
const JATO := """
varying vec2 lugar;
varying flat float corte;
void vertex() {
	float k = (t - MODEL_MATRIX[0].x) / MODEL_MATRIX[0].y;
	float vivo = step(0.0, k) * step(k, 1.0);
	k = clamp(k, 0.0, 1.0);
	float semente = MODEL_MATRIX[0].z;
	float andou = 1.0 - pow(1.0 - k, 1.5);
	vec3 p = MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz * andou;
	p.y += MODEL_MATRIX[1].z * k * k;
	vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	// sai fininha do cano e engorda; perto da câmera nunca fica grande a ponto de tapar a mira
	float raio = min(MODEL_MATRIX[1].x * (0.16 + 0.84 * smoothstep(0.0, 0.75, k)), 0.125 * length(c)) * vivo;
	float g = semente * 6.2832 + k * (fract(semente * 7.7) - 0.5) * 3.4;
	vec2 v = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * VERTEX.xy;
	vec3 olho = c / max(length(c), 0.001);
	VERTEX = c - olho * raio * 0.3 + vec3(v * raio, 0.0);
	float qual = floor(semente * 3.999);
	lugar = (UV + vec2(mod(qual, 2.0), floor(qual * 0.5))) * 0.5;
	corte = 0.62 * smoothstep(0.42, 1.0, k) - 0.10 * (1.0 - smoothstep(0.0, 0.3, k));
	azul = MODEL_MATRIX[1].y;
	fundo = vec2(funda(PROJECTION_MATRIX, c + olho * raio * 0.9), funda(PROJECTION_MATRIX, c - olho * raio * 0.7));
}
void fragment() {
	float v = texture(relevo, lugar).r;
	v -= corte * smoothstep(0.0, 0.05, v);
	if (v < 0.02) discard;
	ALBEDO = cor_do_fogo(v);
	DEPTH = mix(fundo.x, fundo.y, min(v * 1.6, 1.0));
	ALPHA = 1.0;
}
"""
## Coluna X: nascimento, duração, semente; Y: largura, altura, azul. UV2 = lugar da língua no corpo (x, z);
## COLOR.r = altura dela; COLOR.g = tamanho.
const LABAREDA := """
varying vec2 q;
varying flat float fase;
varying flat float forca;
void vertex() {
	float idade = t - MODEL_MATRIX[0].x;
	float dura = MODEL_MATRIX[0].y;
	float vivo = step(0.0, idade) * smoothstep(0.0, 0.18, idade) * (1.0 - smoothstep(dura - 0.35, dura, idade));
	fase = fract(MODEL_MATRIX[0].z + UV2.x * 3.1 + UV2.y * 5.7 + COLOR.r * 2.3);
	vec3 p = MODEL_MATRIX[3].xyz + vec3(UV2.x * MODEL_MATRIX[1].x, COLOR.r * MODEL_MATRIX[1].y, UV2.y * MODEL_MATRIX[1].x);
	float pulsa = 0.86 + 0.14 * sin(t * 13.0 + fase * 6.2832);
	float alto = COLOR.g * vivo * pulsa;
	vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 cima = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 lado = normalize(cross(cima, c));
	q = vec2(VERTEX.x, VERTEX.y);
	float danca = sin(t * 7.0 + fase * 6.2832) * 0.16 * q.y * q.y;
	vec3 olho = c / max(length(c), 0.001);
	vec3 meio = c - olho * 0.10;
	VERTEX = meio + (lado * (q.x * 0.52 + danca) + cima * (q.y - 0.12)) * alto;
	azul = MODEL_MATRIX[1].z;
	forca = vivo;
	fundo = vec2(funda(PROJECTION_MATRIX, c + olho * 0.10), funda(PROJECTION_MATRIX, c - olho * (0.18 + alto * 0.3)));
}
void fragment() {
	// gota de fogo de ponta fina, com o ruído subindo por dentro
	float r = texture(relevo, vec2(q.x * 0.20 + fase, q.y * 0.42 + fase * 3.0 - t * 0.95)).g;
	float x = abs(q.x) / max(1.0 - pow(q.y, 1.3), 0.02) + max(0.16 - q.y, 0.0) * 1.3;
	float v = (1.0 - x) * 0.78 - q.y * 0.20 + (r - 0.52) * (0.55 + q.y * 0.9);
	if (v < 0.02) discard;
	ALBEDO = cor_do_fogo(v);
	DEPTH = mix(fundo.x, fundo.y, min(v * 1.6, 1.0));
	ALPHA = 1.0;
}
"""

## Chama pequena e parada, presa numa peça (o bico piloto da arma): a mesma gota, virada para a câmera.
const PILOTO := """
varying vec2 q;
void vertex() {
	q = VERTEX.xy;
	float tam = length(MODEL_MATRIX[0].xyz) * 0.062;
	vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 cima = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 lado = normalize(cross(cima, c));
	float danca = sin(TIME * 11.0) * 0.12 * q.y * q.y;
	VERTEX = c + (lado * (q.x * 0.42 + danca) + cima * (q.y * (0.94 + 0.10 * sin(TIME * 17.0)) - 0.12)) * tam;
	azul = 0.0;
}
void fragment() {
	float r = texture(relevo, vec2(q.x * 0.20 + 0.3, q.y * 0.42 - TIME * 0.95)).g;
	float x = abs(q.x) / max(1.0 - pow(q.y, 1.3), 0.02) + max(0.16 - q.y, 0.0) * 1.3;
	float v = (1.0 - x) * 0.78 - q.y * 0.20 + (r - 0.52) * (0.40 + q.y * 0.7);
	if (v < 0.02) discard;
	ALBEDO = cor_do_fogo(v);
	ALPHA = 1.0;
}
"""

static var _malhas: Array[ArrayMesh] = []
static var _gota: ArrayMesh
static var _mats: Array[ShaderMaterial] = []

var _jato: MultiMeshInstance3D
var _labareda: MultiMeshInstance3D
var _bola := 0
var _vaga := 0
var _t := 0.0
var _ate := 0.0
## Quem está em chamas: id do nó -> {"alvo": WeakRef, "vaga", "nasceu", "fim", "semente", "azul"}
var _acesos := {}


func _init() -> void:
	name = "Fogo"
	_preparar()
	_jato = _grupo(0, BOLAS)
	_labareda = _grupo(1, LABAREDAS)
	add_child(_jato)
	add_child(_labareda)


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_acordar(_ate > _t)


## Parado e pequeno, para a placa de vídeo já conhecer as pinturas (VisualTurbo.aquecer).
static func amostra() -> Node3D:
	_preparar()
	var raiz := Node3D.new()
	for i in 2:
		var g := _grupo(i, 1)
		g.multimesh.set_instance_transform(0, Transform3D(Vector3(-0.5, 1000, 0), Vector3(0.1, 0.1, 0), Vector3(0, 0, -0.1), Vector3.ZERO))
		raiz.add_child(g)
	return raiz


## Jato ligado: chame a cada quadro. Devolve o que sobrou do tempo, para passar de novo em "sobra".
func jorrar(dt: float, sobra: float, de: Vector3, ate: Vector3, largura := 1.0, azul := false) -> float:
	sobra += minf(dt, 0.1)
	var caminho := ate - de
	var longe := caminho.length()
	if longe < 0.05:
		return 0.0
	while sobra >= CADENCIA:
		sobra -= CADENCIA
		var fora := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.050 * longe * largura
		var raio := (0.24 + 0.055 * longe) * largura * randf_range(0.82, 1.12)
		var dura := (longe / VELOCIDADE + 0.17) * randf_range(0.9, 1.1)
		_soltar(de, caminho + fora, raio, dura, 0.10 * longe * randf_range(0.4, 1.0), azul, -sobra)
	return sobra


## Estouro: bolas para todo lado e uma no meio.
func estourar(onde: Vector3, raio: float, azul := false) -> void:
	_soltar(onde, Vector3(0, 0.15, 0), raio * 0.62, 0.42, 0.2, azul)
	var gira := randf() * TAU
	for i in 9:
		var a := gira + TAU * i / 9.0
		var rumo := Vector3(cos(a), randf_range(0.05, 0.75), sin(a)) * raio * randf_range(0.62, 0.9)
		_soltar(onde, rumo, raio * randf_range(0.30, 0.42), randf_range(0.36, 0.55), 0.35, azul)


## Acende alguém (ou estica o fogo de quem já queima). As labaredas seguem o corpo.
func acender(alvo: Node3D, segundos: float, azul := false) -> void:
	var id := alvo.get_instance_id()
	var info: Dictionary = _acesos.get(id, {})
	if info.is_empty():
		if _acesos.size() >= LABAREDAS - 8:
			return  # já tem fogo de sobra na tela; quem passa da conta queima só com a pele em brasa
		info = {"alvo": weakref(alvo), "vaga": _vaga_livre(), "nasceu": _agora(), "semente": randf(), "azul": azul}
		_acesos[id] = info
	info["azul"] = azul
	info["fim"] = _t + segundos
	_ate = maxf(_ate, float(info["fim"]) + 0.1)
	_acordar(true)


func apagar(alvo: Object) -> void:
	var info: Dictionary = _acesos.get(alvo.get_instance_id(), {})
	if not info.is_empty():
		info["fim"] = minf(info["fim"], _t + 0.3)


## Fogo no chão.
func no_chao(onde: Vector3, raio: float, segundos: float, azul := false) -> void:
	var agora := _agora()
	_labareda.multimesh.set_instance_transform(_vaga_livre(), Transform3D(Vector3(agora, segundos, randf()), Vector3(raio, 0.02, float(azul)), Vector3.ZERO, onde))
	_ate = maxf(_ate, _t + segundos + 0.1)
	_acordar(true)


func limpar() -> void:
	_acesos.clear()
	_ate = 0.0
	_apagar_tudo()


func _soltar(de: Vector3, caminho: Vector3, raio: float, dura: float, sobe: float, azul: bool, atraso := 0.0) -> void:
	_jato.multimesh.set_instance_transform(_bola, Transform3D(Vector3(_agora() + atraso, dura, randf()), Vector3(raio, float(azul), sobe), caminho, de))
	_bola = (_bola + 1) % BOLAS
	_ate = maxf(_ate, _t + dura + 0.05)
	_acordar(true)


## Próxima vaga que não é de alguém em chamas.
func _vaga_livre() -> int:
	var usadas := _acesos.values().map(func(i: Dictionary) -> int: return i["vaga"])
	for i in LABAREDAS:
		_vaga = (_vaga + 1) % LABAREDAS
		if _vaga not in usadas:
			break
	return _vaga


func _agora() -> float:
	if _ate <= _t:
		_t = 1.0  # do começo, para o tempo não perder a precisão
	return _t


func _process(dt: float) -> void:
	_t += dt
	if _t >= _ate:
		_ate = 0.0
		_apagar_tudo()
		return
	for id: int in _acesos.keys():
		var info: Dictionary = _acesos[id]
		var alvo := (info["alvo"] as WeakRef).get_ref() as Node3D
		if alvo == null or not alvo.is_inside_tree() or _t >= float(info["fim"]):
			_labareda.multimesh.set_instance_transform(info["vaga"], NUNCA)
			_acesos.erase(id)
			continue
		if alvo is Zumbi and alvo.tostado < 0.55:
			alvo.tostar(minf(alvo.tostado + dt * 0.25, 0.55))
		var meio: Vector3 = alvo.centro() if alvo.has_method("centro") else alvo.global_position + Vector3.UP
		var pe := alvo.global_position
		var alto := maxf((meio.y - pe.y) * 2.0, 0.6)
		_labareda.multimesh.set_instance_transform(info["vaga"], Transform3D(Vector3(info["nasceu"], float(info["fim"]) - float(info["nasceu"]), info["semente"]),
			Vector3(alto * 0.20, alto, float(info["azul"])), Vector3.ZERO, pe))
	_jato.set_instance_shader_parameter("t", _t)
	_labareda.set_instance_shader_parameter("t", _t)


## Ninguém pode renascer quando o relógio voltar ao começo.
func _apagar_tudo() -> void:
	for g: MultiMeshInstance3D in [_jato, _labareda]:
		for i in g.multimesh.instance_count:
			g.multimesh.set_instance_transform(i, NUNCA)
	_acordar(false)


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
	g.multimesh.mesh = _malhas[qual]
	g.multimesh.instance_count = quantos
	for i in quantos:
		g.multimesh.set_instance_transform(i, NUNCA)
	return g


static func _preparar() -> void:
	if not _malhas.is_empty():
		return
	for codigo: String in [JATO, LABAREDA, PILOTO]:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = CORES + codigo
		if codigo == PILOTO:  # não precisa de relógio próprio nem de profundidade
			m.shader.code = m.shader.code.replace("instance uniform float t = 0.0;\n", "").replace("varying flat vec2 fundo; // profundidade da beirada e do miolo\n", "")
		m.set_shader_parameter("relevo", preload("res://dados/efeitos/fogo.png"))
		m.render_priority = 101  # depois do Contorno (100), que riscaria cada bola por dentro
		_mats.append(m)
	var bola := SurfaceTool.new()
	bola.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		bola.set_uv(q * 0.5 + Vector2(0.5, 0.5))
		bola.add_vertex(Vector3(q.x, q.y, 0))
	var linguas := SurfaceTool.new()
	linguas.begin(Mesh.PRIMITIVE_TRIANGLES)
	# x, z, altura e tamanho de cada língua (largura e altura do corpo = 1)
	for l: Array in [[0.0, 0.0, 0.80, 0.90], [-0.95, 0.35, 0.50, 0.62], [0.90, -0.40, 0.58, 0.66], [0.35, 0.95, 0.30, 0.58], [-0.45, -0.85, 0.20, 0.60]]:
		for q: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			linguas.set_uv2(Vector2(l[0], l[1]))
			linguas.set_color(Color(l[2], l[3], 0))
			linguas.add_vertex(Vector3(q.x, q.y, 0))
	_malhas = [bola.commit(), linguas.commit()]
	var gota := SurfaceTool.new()
	gota.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1)]:
		gota.add_vertex(Vector3(q.x, q.y, 0))
	_gota = gota.commit()


static func chama_piloto() -> MeshInstance3D:
	_preparar()
	var mi := MeshInstance3D.new()
	mi.name = "ChamaPiloto"
	mi.mesh = _gota
	mi.material_override = _mats[2]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-0.1, -0.05, -0.1), Vector3(0.2, 0.2, 0.2))
	return mi
