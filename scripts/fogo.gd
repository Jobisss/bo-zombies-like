class_name Fogo
extends Node3D
## O fogo do lança-chamas, no estilo de gibi: o jato de bolas de fogo, o fogo que envolve quem queima
## e o que fica no chão. Só visual; as regras ficam em LancaChamas.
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
## Uma língua de fogo de base redonda e ponta fina que se curva; q.x de -1 a 1, q.y de 0 a 1.
const GOTA := """
float gota(vec2 q, float r, float curva) {
	float sobe = clamp((q.y - 0.30) / 0.70, 0.0, 1.0);
	float x = q.x - curva * sobe * sobe;
	float desce = clamp((0.30 - q.y) / 0.25, 0.0, 1.0);
	float larga = 0.60 * pow(1.0 - sobe, 0.85) * sqrt(1.0 - desce * desce);
	return (larga - abs(x)) * 0.95 - sobe * 0.10 + (r - 0.5) * 0.30 * min(larga * 3.0, 1.0);
}
"""
## O fogo de quem queima, em três camadas: a pele em chamas (o shader do Zumbi), uma capa de fogo atrás do
## corpo, com um contorno só, e línguas pequenas que nascem no corpo, sobem e somem. No chão, a capa fica baixa.
## Coluna X: nascimento, duração, semente; Y: largura, altura, azul; Z.x: 1 = no chão.
## COLOR.r = altura da língua no corpo; COLOR.g = tamanho; COLOR.b = 1 na capa; UV2 = lugar (lado, frente).
const LABAREDA := """
varying vec2 q;
varying flat float fase;
varying flat float vivo;
varying flat float chao;
varying flat float capa;
varying flat float curva;
varying float funda_capa;
void vertex() {
	float idade = t - MODEL_MATRIX[0].x;
	float dura = MODEL_MATRIX[0].y;
	vivo = step(0.0, idade) * smoothstep(0.0, 0.30, idade) * (1.0 - smoothstep(dura - 0.40, dura, idade));
	capa = COLOR.b;
	chao = MODEL_MATRIX[2].x;
	fase = fract(MODEL_MATRIX[0].z + UV2.x * 3.1 + UV2.y * 5.7 + COLOR.r * 2.3);
	azul = MODEL_MATRIX[1].z;
	float largura = MODEL_MATRIX[1].x;
	float altura = MODEL_MATRIX[1].y;
	vec3 cima = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 pe = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 lado = normalize(cross(cima, pe));
	vec3 olho = pe / max(length(pe), 0.001);
	vec3 c = pe;
	if (capa > 0.5) {
		q = vec2(VERTEX.x * 0.60, VERTEX.y * 1.55 - mix(0.05, 0.24, chao));
		lado = mix(lado, vec3(1.0, 0.0, 0.0), chao);
		VERTEX = pe + (lado * q.x + cima * q.y) * altura;
		// atrás do corpo inteiro; a do chão vem um pouco para a frente, senão o piso corta a base dela
		funda_capa = VERTEX.z + olho.z * mix(0.30, -0.30, chao);
	} else {
		// cada volta a língua nasce num lugar, sobe e se apaga
		float volta = t * (1.25 + 0.5 * fract(fase * 9.0)) + fase * 7.0;
		float k = fract(volta);
		float outra = fract(sin(floor(volta) * 12.99 + fase * 78.2) * 437.5);
		float tam = COLOR.g * vivo * altura * smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.55, 1.0, k)) * (0.8 + 0.4 * outra);
		float x = (UV2.x + (outra - 0.5) * 0.5) * mix(1.0, 0.6, chao);
		float y = mix(COLOR.r + (k - 0.2) * 0.26, 0.02 + k * 0.10, chao);
		c = pe + lado * x * largura + cima * y * altura - olho * largura * UV2.y;
		q = VERTEX.xy;
		curva = (outra - 0.5) * 0.9 + 0.22 * sin(t * 9.0 + fase * 6.2832);
		VERTEX = c + (lado * q.x * 0.50 + cima * (q.y - 0.25)) * tam;
		fundo = vec2(funda(PROJECTION_MATRIX, c + olho * 0.03), funda(PROJECTION_MATRIX, c - olho * 0.05));
	}
}
void fragment() {
	float v;
	if (capa > 0.5) {
		vec2 p = q;
		p.x += sin(p.y * 5.0 - t * 6.5 + fase * 6.2832) * 0.045 * p.y;
		// línguas estreitas e compridas: o ruído corre para cima esticado, e cada camada numa pressa
		float r = texture(relevo, vec2(p.x * 0.80 + fase, p.y * 0.24 + fase * 3.0 - t * 0.55)).g * 0.52
			+ texture(relevo, vec2(p.x * 1.75 - fase, p.y * 0.46 + fase - t * 0.95)).g * 0.48;
		if (chao > 0.5) {
			// poça de fogo: larga embaixo, com línguas que sobem dela
			float meia = sqrt(max(1.0 - p.x * p.x / 0.38, 0.0));
			float topo = 0.16 + meia * 0.62 * smoothstep(0.30, 0.72, r) * 1.5;
			v = min((topo * vivo - p.y) * 1.1, (p.y + 0.20 * meia) * 1.6) * step(0.02, meia) + (meia - 0.65) * 0.12;
		} else {
			// distância até um boneco de cabeça grande; para cima ela cresce devagar, e o fogo se estica
			float raio = mix(0.17, 0.25, smoothstep(0.20, 0.62, p.y));
			vec2 d = vec2(p.x, p.y - clamp(p.y, 0.26, 0.72));
			d.y *= d.y > 0.0 ? 0.54 : 1.5;
			float longe = length(d) - raio;
			v = 0.15 - longe * 2.1 + (r - 0.53) * (0.55 + 1.7 * smoothstep(0.1, 0.9, p.y)) - (1.0 - vivo) * 0.9;
		}
	} else {
		float r = texture(relevo, vec2(q.x * 0.16 + fase, q.y * 0.30 + fase * 3.0 - t * 0.8)).g;
		// duas pontas na mesma base, uma maior; sem a linha de nanquim, para se fundir com a pele em chamas
		float lado = curva > 0.0 ? -1.0 : 1.0;
		v = max(gota(q * vec2(1.25, 1.0), r, curva), gota((q - vec2(0.34 * lado, 0.06)) * vec2(1.7, 1.55), r, -curva * 0.7)) + 0.06;
		v *= step(0.08, v);
	}
	if (v < mix(0.03, 0.038, capa)) discard;
	ALBEDO = cor_do_fogo(v);
	if (capa > 0.5) {
		float z = funda_capa - 0.12 * (1.0 - min(v * 1.6, 1.0));
		DEPTH = (PROJECTION_MATRIX[2][2] * z + PROJECTION_MATRIX[3][2]) / -z * 0.5 + 0.5;
	} else {
		DEPTH = mix(fundo.x, fundo.y, min(v * 1.6, 1.0));
	}
	ALPHA = 1.0;
}
"""

## Chama pequena e parada, presa numa peça (o bico piloto da arma): a mesma língua, virada para a câmera.
const PILOTO := """
varying vec2 q;
void vertex() {
	q = VERTEX.xy;
	float tam = length(MODEL_MATRIX[0].xyz) * 0.066;
	vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 cima = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 lado = normalize(cross(cima, c));
	VERTEX = c + (lado * q.x * 0.52 + cima * (q.y * (0.94 + 0.10 * sin(TIME * 17.0)) - 0.16)) * tam;
	azul = 0.0;
}
void fragment() {
	float r = texture(relevo, vec2(q.x * 0.16 + 0.3, q.y * 0.30 - TIME * 0.8)).g;
	float v = gota(q, r, 0.30 * sin(TIME * 11.0));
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
	_labareda.multimesh.set_instance_transform(_vaga_livre(), Transform3D(Vector3(agora, segundos, randf()), Vector3(raio, raio * 1.35, float(azul)), Vector3(1, 0, 0), onde))
	_ate = maxf(_ate, _t + segundos + 0.1)
	_acordar(true)


func limpar() -> void:
	for info: Dictionary in _acesos.values():
		var alvo := (info["alvo"] as WeakRef).get_ref() as Node3D
		if alvo is Zumbi:
			alvo.em_chamas(0.0, false)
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
			if alvo is Zumbi:
				alvo.em_chamas(0.0, false)
			continue
		var falta := float(info["fim"]) - _t
		var morto: bool = alvo.get("morto") == true
		if morto and falta > 0.7:  # caiu: a chama baixa e se apaga em cima do corpo
			info["fim"] = _t + 0.7
			falta = 0.7
		if alvo is Zumbi:
			alvo.tostar(minf(alvo.tostado + dt * 0.25, 0.55))
			alvo.em_chamas(minf(falta / 0.4, minf((_t - float(info["nasceu"])) / 0.35, 1.0)), info["azul"])
		var meio: Vector3 = alvo.centro() if alvo.has_method("centro") else alvo.global_position + Vector3.UP
		var pe := alvo.global_position
		var alto := maxf((meio.y - pe.y) * 2.0, 0.6)
		if morto:
			alto *= 0.55
		_labareda.multimesh.set_instance_transform(info["vaga"], Transform3D(Vector3(info["nasceu"], float(info["fim"]) - float(info["nasceu"]), info["semente"]),
			Vector3(alto * 0.20, alto, float(info["azul"])), Vector3(float(morto), 0, 0), pe))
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
		m.shader.code = CORES + ("" if codigo == JATO else GOTA) + codigo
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
	# lado, frente, altura e tamanho; a primeira é a capa atrás do corpo
	for l: Array in [[0.0, 0.0, 0.0, 1.0, 1.0], [-0.75, 0.9, 0.42, 0.34, 0.0], [0.80, 0.8, 0.30, 0.32, 0.0], [0.10, 1.1, 0.16, 0.28, 0.0], [-0.95, 0.2, 0.66, 0.36, 0.0], [0.95, 0.2, 0.70, 0.34, 0.0]]:
		for q: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			linguas.set_uv2(Vector2(l[0], l[1]))
			linguas.set_color(Color(l[2], l[3], l[4]))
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
