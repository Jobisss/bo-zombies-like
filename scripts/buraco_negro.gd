class_name BuracoNegro
extends Node3D
## O buraco negro da BIATRIX do 2º turbo (tiro e Buraco Verde). Só desenho: quem puxa e fere é
## MecanicasTurbo.implodir e EspeciaisArmas._buraco, com os mesmos tempos.
## Uma bola preta voa do cano, abre, gira um disco de luz em faixas, arranca pedaços do chão e solta
## raios; no fim encolhe até um ponto e estoura.
## Tudo opaco (o contorno de nanquim sai sozinho pela profundidade), sem luz e sem copiar a tela: são
## 9 desenhos de poucas centenas de triângulos, e os pedaços andam na própria placa de vídeo.

const VIOLETA := Color("#8B4DFF")
const VERDE := Color("#74FF38")
const VEL_VOO := 110.0
const ABRE := 0.22
const FECHA := 0.16
const ESTOURO := 0.5
const PEDACOS := 26

## Faixas de um disco: cada faixa tem arcos com cabeça grossa e cauda fina, girando na sua velocidade.
const DISCO := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float t = 0.0;
uniform float faixas = 5.0;
uniform vec2 gira = vec2(1.6, 0.5); // voltas por segundo por dentro e por fora
uniform vec2 cheio = vec2(1.5, 0.6); // grossura do arco por dentro e por fora
uniform float espiral = 0.0;
uniform float entra = 0.0; // faixas por segundo andando para o meio
uniform float some = 0.0; // 0 = inteiro, 1 = sumiu (de fora para dentro)
void fragment() {
	float alto = UV.y * faixas + t * entra;
	float faixa = floor(alto);
	float dentro = 1.0 - UV.y;
	float vel = mix(gira.y, gira.x, clamp(entra > 0.0 ? 0.5 : 1.0 - (faixa + 0.5) / faixas, 0.0, 1.0));
	float arcos = 2.0 + mod(faixa, 2.0);
	float q = fract((UV.x + t * vel + UV.y * espiral) * arcos + faixa * 0.381);
	float grossa = min(1.0 - q, q * 14.0) * mix(cheio.y, cheio.x, dentro);
	float longe = abs(fract(alto) - 0.5) * 2.0;
	if (longe > grossa || grossa < 0.09 || UV.y > 1.0 - some) {
		discard;
	}
	float luz = dentro * 1.25 + (1.0 - q) * 0.42 - longe * 0.22;
	vec3 cor = vec3(0.13, 0.05, 0.27);
	cor = mix(cor, vec3(0.36, 0.15, 0.78), step(0.42, luz));
	cor = mix(cor, vec3(0.10, 0.62, 0.12), step(0.66, luz));
	cor = mix(cor, vec3(0.28, 1.0, 0.07), step(0.88, luz));
	cor = mix(cor, vec3(0.84, 1.0, 0.45), step(1.14, luz));
	cor = mix(cor, vec3(1.0, 1.0, 0.92), step(1.38, luz));
	ALBEDO = cor;
}
"""
## Bola preta com a beirada acesa: a luz que dá a volta por trás.
const BOLA := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform float t = 0.0;
void fragment() {
	float beira = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float ang = atan(NORMAL.y, NORMAL.x);
	beira += 0.07 * sin(ang * 3.0 + t * 7.0) + 0.04 * sin(ang * 5.0 - t * 11.0);
	vec3 cor = vec3(0.004, 0.0, 0.012);
	cor = mix(cor, vec3(0.10, 0.03, 0.22), step(0.50, beira));
	cor = mix(cor, vec3(0.32, 0.12, 0.72), step(0.70, beira));
	cor = mix(cor, vec3(0.30, 1.0, 0.10), step(0.86, beira));
	ALBEDO = cor;
}
"""
## Pedaços do chão subindo em caracol. INSTANCE_CUSTOM: ângulo, fase, velocidade, tamanho.
const PEDACO := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform float t = 0.0;
uniform float raio = 4.0;
uniform float chao = -1.0;
uniform float estoura = 0.0; // 0 = sendo puxado; 0 a 1 = voando para fora
uniform float vivo = 1.0;
varying vec3 cor;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float k = fract(t * (0.55 + c.z * 0.6) + c.y);
	float r = raio * pow(1.0 - k, 0.8);
	float a = c.x * TAU + k * k * 7.0;
	vec3 lugar = vec3(cos(a) * r, mix(chao + 0.05, 0.0, smoothstep(0.15, 1.0, k)) + sin(c.y * 40.0) * 0.35 * k * (1.0 - k), sin(a) * r);
	float tam = c.w * smoothstep(0.0, 0.12, k) * (1.0 - k * k * 0.8);
	if (estoura > 0.0) {
		float alto = c.y * 2.2 - 0.6;
		vec3 fora = normalize(vec3(cos(c.x * TAU), alto, sin(c.x * TAU)));
		lugar = fora * raio * (0.25 + c.z * 0.9) * (1.0 - pow(1.0 - estoura, 3.0)) - vec3(0.0, estoura * estoura * 1.6, 0.0);
		tam = c.w * (1.0 - estoura);
	}
	float g = t * (5.0 + c.z * 9.0) + c.x * 20.0;
	mat3 ry = mat3(vec3(cos(g), 0.0, -sin(g)), vec3(0.0, 1.0, 0.0), vec3(sin(g), 0.0, cos(g)));
	mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(g * 0.7), sin(g * 0.7)), vec3(0.0, -sin(g * 0.7), cos(g * 0.7)));
	vec3 n = ry * rx * NORMAL;
	VERTEX = lugar + ry * rx * VERTEX * tam * vivo;
	// pedra de longe, tingida de verde ao chegar perto do buraco
	vec3 pedra = c.w > 0.17 ? vec3(0.36, 0.31, 0.44) : (c.z > 0.5 ? vec3(0.30, 1.0, 0.10) : vec3(0.45, 0.20, 0.90));
	float claro = n.y > 0.45 ? 1.35 : (n.x > 0.2 ? 1.0 : 0.68);
	cor = mix(pedra * claro, vec3(0.62, 1.0, 0.30) * claro, step(0.62, k) * step(estoura, 0.0));
}
void fragment() {
	ALBEDO = cor;
}
"""
## Estrela e anel do estouro: abre, e o meio vai sendo comido até sumir.
const CLARAO := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float come = 0.0;
void fragment() {
	if (UV.y < come) {
		discard;
	}
	float resto = (UV.y - come) / max(1.0 - come, 0.01);
	vec3 cor = mix(vec3(1.0, 1.0, 0.90), vec3(0.80, 1.0, 0.36), step(0.30, UV.y + come * 0.5));
	cor = mix(cor, vec3(0.28, 1.0, 0.07), step(0.56, UV.y + come * 0.4));
	cor = mix(cor, vec3(0.36, 0.15, 0.78), step(0.86, UV.y) * step(0.5, resto));
	ALBEDO = cor;
}
"""

static var _sombras := {}
static var _malhas := {}

var _voo := 0.0
var _dura := 1.0
var _raio := 5.0
var _tam := 1.0
var _de := Vector3.ZERO
var _ate := Vector3.ZERO
var _t := 0.0
var _mats: Array[ShaderMaterial] = []
var _bola: MeshInstance3D
var _halo: MeshInstance3D
var _disco: MeshInstance3D
var _chao: MeshInstance3D
var _pedacos: MultiMeshInstance3D
var _raios: Array[MeshInstance3D] = []
var _estrela: MeshInstance3D
var _onda: MeshInstance3D
var _t_raio := 0.0


## Segundos que a bola leva do cano até o ponto.
static func voo(de: Vector3, ate: Vector3) -> float:
	return clampf(de.distance_to(ate) / VEL_VOO, 0.03, 0.3)


## de = cano; ate = meio do buraco; raio = até onde puxa; dura = segundos aberto; chao = altura do
## chão em relação ao meio (negativa; 0 = sem chão por perto); tam = tamanho da bola em metros.
func _init(de: Vector3, ate: Vector3, raio: float, dura: float, chao: float, tam: float) -> void:
	_de = de
	_ate = ate
	_raio = raio
	_dura = dura
	_tam = tam
	_voo = voo(de, ate)
	_bola = _peca(_esfera(), _pintura(BOLA))
	_halo = _peca(_anel("halo", 40, 1.04, 1.62, 0), _pintura(DISCO, {"faixas": 2.0, "gira": Vector2(0.9, 0.5), "cheio": Vector2(1.7, 0.85)}))
	_disco = _peca(_anel("disco", 56, 1.35, 4.3, 0), _pintura(DISCO, {"faixas": 6.0, "gira": Vector2(1.5, 0.45), "cheio": Vector2(2.3, 0.75)}))
	if chao < 0.0:
		_chao = _peca(_anel("chao", 64, 0.10, 1.0, 0), _pintura(DISCO, {"faixas": 4.0, "gira": Vector2(0.42, 0.42), "cheio": Vector2(0.62, 0.20),
			"espiral": 0.55, "entra": 2.6}))
		_chao.position.y = chao + 0.07
	for k in 4:
		_raios.append(_peca(_raio_malha(k % 2), _pintura(CLARAO)))
	_estrela = _peca(_anel("estrela", 44, 0.0, 1.0, 11), _pintura(CLARAO))
	_onda = _peca(_anel("onda", 48, 0.62, 1.0, 0), _pintura(CLARAO))
	_onda.position.y = maxf(chao, -1.2) + 0.12 if chao < 0.0 else -0.3
	_pedacos = MultiMeshInstance3D.new()
	_pedacos.multimesh = _montar_pedacos()
	_pedacos.material_override = _pintura(PEDACO, {"raio": raio * 0.72, "chao": chao if chao < 0.0 else -0.8})
	_pedacos.custom_aabb = AABB(Vector3(-raio, -6, -raio), Vector3(raio * 2.0, 12, raio * 2.0))
	_pedacos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pedacos)


func _ready() -> void:
	top_level = true
	global_transform = Transform3D(Basis.IDENTITY, _de)
	_posar()


## Uma de cada pintura, parada e aberta, para a placa de vídeo já conhecer (VisualTurbo.aquecer).
static func amostra() -> Node3D:
	var no := Node3D.new()
	for codigo: String in [DISCO, BOLA, CLARAO]:
		var mi := MeshInstance3D.new()
		mi.mesh = _esfera()
		mi.material_override = _pintura_nova(codigo, {})
		no.add_child(mi)
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = _montar_pedacos()
	mm.material_override = _pintura_nova(PEDACO, {"t": 0.5})
	no.add_child(mm)
	return no


func _process(dt: float) -> void:
	_t += dt
	if _t > _voo + _dura + ESTOURO:
		queue_free()
		return
	_posar()


func _posar() -> void:
	var cam := get_viewport().get_camera_3d()
	var aberto := _t - _voo
	var fim := aberto - _dura
	global_position = _de.lerp(_ate, clampf(_t / _voo, 0.0, 1.0))
	for m in _mats:
		m.set_shader_parameter("t", _t)
	# tamanho: nasce no voo, abre com um tranco, respira e no fim encolhe até um ponto
	var abre := clampf(aberto / ABRE, 0.0, 1.0)
	var cresce := 1.0 + 1.9 * pow(abre - 1.0, 3.0) + 0.9 * pow(abre - 1.0, 2.0) if aberto > 0.0 else 0.0
	var fecha := 1.0 - pow(clampf(1.0 + fim / FECHA, 0.0, 1.0), 2.0)
	var pulsa := 1.0 + 0.05 * sin(_t * 23.0) + 0.10 * clampf(_dura / 2.0, 1.0, 3.0) * clampf(aberto / _dura, 0.0, 1.0)  # o que dura mais cresce mais
	var vivo := fim < 0.0
	var bola := _tam * maxf(lerpf(0.34, 1.0, cresce) * fecha * pulsa, 0.02)
	_bola.visible = vivo
	_bola.scale = Vector3.ONE * bola
	_halo.visible = vivo
	_disco.visible = vivo and aberto > 0.0
	_pedacos.visible = aberto > 0.0
	if cam:
		_halo.global_basis = Basis.looking_at(cam.global_position - global_position, Vector3.UP).scaled(Vector3.ONE * bola)
		# o disco fica sempre meio de lado para quem olha, para aparecer inteiro
		var plano := (cam.global_position - global_position).slide(Vector3.UP)
		if plano.length() > 0.1:
			var base := Basis.looking_at(plano, Vector3.UP)
			var inclina := 0.36 + 0.08 * sin(_t * 2.6)
			_disco.global_basis = (base * Basis(Vector3.RIGHT, -PI * 0.5 + inclina) * Basis(Vector3.BACK, 0.0)).scaled(Vector3.ONE * maxf(bola * cresce, 0.02))
			_disco.global_basis = Basis(base.z, 0.30) * _disco.global_basis
			_estrela.global_basis = Basis.looking_at(cam.global_position - global_position, Vector3.UP)
	if _chao:
		_chao.visible = vivo and aberto > 0.0
		var r := maxf(_raio * minf(cresce, 1.0) * (0.35 + 0.65 * fecha), 0.02)
		_chao.basis = Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(r, 1.0, r))
	# raios quebrados que saltam de lugar
	_t_raio -= get_process_delta_time()
	if _t_raio <= 0.0:
		_t_raio = 0.055
		for mi in _raios:
			mi.visible = vivo and aberto > 0.05 and randf() < 0.75
			var alcance := _tam * randf_range(2.6, 5.2)
			mi.basis = Basis(Vector3(randf() - 0.5, randf() - 0.35, randf() - 0.5).normalized(), randf() * TAU).scaled(Vector3.ONE * alcance)
	if not vivo:
		var e := clampf(fim / ESTOURO, 0.0, 1.0)
		var solta := 1.0 - pow(1.0 - e, 4.0)
		for mi in _raios:
			mi.visible = false
		(_pedacos.material_override as ShaderMaterial).set_shader_parameter("estoura", maxf(e, 0.001))
		_estrela.visible = e < 0.62
		_estrela.scale = Vector3.ONE * maxf(_tam * 6.4 * (0.35 + 0.65 * solta), 0.02)
		(_estrela.material_override as ShaderMaterial).set_shader_parameter("come", clampf(e / 0.62, 0.0, 1.0) * 1.0)
		_onda.visible = e < 0.95
		var ro := maxf(_raio * 0.95 * solta, 0.05)
		_onda.basis = Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(ro, 1.0, ro))
		(_onda.material_override as ShaderMaterial).set_shader_parameter("come", clampf(e * 1.05, 0.0, 1.0))
	else:
		_estrela.visible = false
		_onda.visible = false


# ------------------------------------------------------------------ peças
func _peca(malha: Mesh, pintura: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = pintura
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _pintura(codigo: String, valores := {}) -> ShaderMaterial:
	var m := _pintura_nova(codigo, valores)
	if codigo != CLARAO:
		_mats.append(m)
	return m


static func _pintura_nova(codigo: String, valores: Dictionary) -> ShaderMaterial:
	if not _sombras.has(codigo):
		var s := Shader.new()
		s.code = codigo
		_sombras[codigo] = s
	var m := ShaderMaterial.new()
	m.shader = _sombras[codigo]
	for k: String in valores:
		m.set_shader_parameter(k, valores[k])
	return m


static func _esfera() -> Mesh:
	if not _malhas.has("bola"):
		var e := SphereMesh.new()
		e.radius = 1.0
		e.height = 2.0
		e.radial_segments = 20
		e.rings = 10
		_malhas["bola"] = e
	return _malhas["bola"]


## Coroa no plano XY. UV = (volta de 0 a 1, de dentro para fora). pontas > 0 = estrela.
static func _anel(nome: String, lados: int, r0: float, r1: float, pontas: int) -> ArrayMesh:
	if _malhas.has(nome):
		return _malhas[nome]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in lados + 1:
		var u := float(i) / lados
		var fora := r1
		if pontas > 0:  # quatro passos por ponta: vale, subida, bico, subida; bicos desiguais
			var passo := i % 4
			fora = r1 * [0.46, 0.55, 1.0 - 0.28 * float((i / 4 * 5) % 3) * 0.5, 0.55][passo]
		var d := Vector3(cos(u * TAU), sin(u * TAU), 0.0)
		st.set_uv(Vector2(u, 0.0))
		st.add_vertex(d * r0)
		st.set_uv(Vector2(u, 1.0))
		st.add_vertex(d * fora)
	_malhas[nome] = st.commit()
	return _malhas[nome]


## Raio quebrado de comprimento 1 saindo do meio, em duas fitas cruzadas (aparece de qualquer lado).
static func _raio_malha(qual: int) -> ArrayMesh:
	var nome := "raio%d" % qual
	if _malhas.has(nome):
		return _malhas[nome]
	var desvio: Array = [[0.0, 0.11, -0.08, 0.13, -0.04, 0.08, 0.0], [0.0, -0.09, 0.05, -0.15, 0.02, -0.10, -0.02]][qual]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lado: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		for i in 6:
			var q: Array = []
			for j: int in [i, i + 1]:
				var z := 0.18 + 0.82 * j / 6.0
				var meio := Vector3(desvio[j], desvio[(j + 2) % 7] * 0.7, -z)
				var meia := 0.030 * (1.0 - float(j) / 6.0) + 0.004
				q.append_array([meio - lado * meia, meio + lado * meia])
			for k: int in [0, 1, 3, 0, 3, 2]:
				st.set_uv(Vector2(0.0, 0.15 + 0.45 * (i + int(k > 1)) / 6.0))
				st.add_vertex(q[k])
	_malhas[nome] = st.commit()
	return _malhas[nome]


static func _montar_pedacos() -> MultiMesh:
	if _malhas.has("pedacos"):
		return _malhas["pedacos"]
	var caixa := BoxMesh.new()
	caixa.size = Vector3(1.0, 0.7, 0.8)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = caixa
	mm.instance_count = PEDACOS
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 4099
	for i in PEDACOS:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(sorte.randf(), float(i) / PEDACOS, sorte.randf(), sorte.randf_range(0.07, 0.25)))
	_malhas["pedacos"] = mm
	return mm
