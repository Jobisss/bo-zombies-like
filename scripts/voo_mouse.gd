class_name VooMouse
extends Node3D
## Um único mouse por jogador. O corpo do voo e o fio são reutilizados a cada arremesso.

signal atingiu(alvo: Node3D, colisao: Object, ponto: Vector3, normal: Vector3, direcao: Vector3, dano: float)
signal pegou

const VELOCIDADE_IDA := 17.0
const VELOCIDADE_VOLTA := 19.0
const VELOCIDADE_RICOCHETE := 12.0
const RAIO_PEGA := 0.16
const TEMPO_REFLEXO := 0.18
## Tamanho na mão e no ar: longe ele cresce um pouco, para dar para acompanhar o voo.
const ESCALA_MAO := 0.71
const ESCALA_VOO := 1.15
## O fio balança como corda; a malha é um tubo reto e a curva é feita na placa de vídeo.
const SHADER_FIO := """shader_type spatial;
render_mode vertex_lighting, cull_back, shadows_disabled;
uniform vec3 de;
uniform vec3 ate;
uniform vec3 lado;
uniform float folga;
uniform float onda;
uniform float fase;
uniform vec3 cor : source_color;

vec3 linha(float t) {
	float barriga = 4.0 * t * (1.0 - t);
	vec3 p = mix(de, ate, t);
	p.y -= folga * barriga;
	p += lado * sin(t * 8.5 - fase) * onda * barriga;
	return p;
}

void vertex() {
	float t = UV2.x;
	vec3 dir = normalize(linha(t + 0.01) - linha(t - 0.01));
	vec3 a = normalize(cross(dir, abs(dir.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 n = a * VERTEX.x + cross(a, dir) * VERTEX.y;
	VERTEX = linha(t) + n * 0.0072;
	NORMAL = n;
}

void fragment() {
	ALBEDO = cor;
	ROUGHNESS = 1.0;
}
"""
## Distância do caminho que ainda conta como acerto (m).
const RAIO_ACERTO := 0.45

var em_voo := false
var voltando := false
var ricocheteou := false
var _direcao: Vector3
var _lado: Vector3
var _alcance: float
var _percorreu: float
var _retorno_t: float
var _reflexo_t: float
var _reflexo: Vector3
var _giro: float
var _dano: float
var _mascara: int
var _jogador: RID
var _mao: Callable
var _pulso: Callable
var _atingidos: Dictionary = {}
var _mouse: MeshInstance3D
var _fio: MeshInstance3D
var _mat_fio: ShaderMaterial
var _tempo := 0.0
var _esfera := SphereShape3D.new()


func _ready() -> void:
	top_level = true
	_esfera.radius = RAIO_ACERTO
	_mouse = ModeloMouseBumerangue.criar()
	add_child(_mouse)
	_fio = MeshInstance3D.new()
	_fio.name = "FioEsticado"
	_fio.mesh = _malha_fio()
	_mat_fio = ShaderMaterial.new()
	_mat_fio.shader = Shader.new()
	_mat_fio.shader.code = SHADER_FIO
	_mat_fio.set_shader_parameter("cor", ModeloMouseBumerangue.CINZA)
	_fio.material_override = _mat_fio
	_fio.top_level = true
	_fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fio)
	visible = false
	set_physics_process(false)


func configurar(mao: Callable, pulso: Callable, jogador: RID, mascara: int) -> void:
	_mao = mao
	_pulso = pulso
	_jogador = jogador
	_mascara = mascara


func lancar(origem: Vector3, direcao: Vector3, alcance: float, dano: float, giro := 0.0) -> void:
	global_position = origem
	_direcao = direcao.normalized()
	_lado = _direcao.cross(Vector3.UP).normalized()
	_alcance = maxf(1.0, alcance)
	_dano = dano
	_percorreu = 0.0
	_retorno_t = 0.0
	_reflexo_t = 0.0
	_giro = giro
	_tempo = 0.0
	_atingidos.clear()
	voltando = false
	ricocheteou = false
	em_voo = true
	visible = true
	_atualizar_visual(0.0)
	set_physics_process(true)


func recolher() -> void:
	em_voo = false
	visible = false
	_atingidos.clear()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var destino: Vector3
	if voltando:
		_retorno_t += delta
		var mao: Vector3 = _mao.call()
		var para_mao := mao - global_position
		var vel := VELOCIDADE_RICOCHETE if ricocheteou else VELOCIDADE_VOLTA
		if para_mao.length() <= maxf(RAIO_PEGA, vel * delta) or _retorno_t > 3.0:
			recolher()
			pegou.emit()
			return
		# O vetor refletido afasta o mouse da parede antes de ele retomar a curva.
		var curva := 0.065 * (1.0 - smoothstep(0.10, 0.42, _retorno_t))
		var rumo := (para_mao.normalized() + _lado * curva).normalized()
		var desvio := pow(_reflexo_t / TEMPO_REFLEXO, 2.0)
		_direcao = rumo.lerp(_reflexo, desvio).normalized()
		_reflexo_t = maxf(_reflexo_t - delta, 0.0)
		destino = global_position + _direcao * vel * delta
	else:
		var passo := minf(VELOCIDADE_IDA * delta, _alcance - _percorreu)
		var arco_antes := sin(PI * _percorreu / _alcance)
		_percorreu += passo
		var arco := sin(PI * _percorreu / _alcance)
		destino = global_position + _direcao * passo + _lado * ((arco - arco_antes) * 0.22)
	var impacto := _varrer(global_position, destino)
	if not impacto.is_empty():
		var normal: Vector3 = impacto["normal"]
		if normal.is_zero_approx():
			normal = -_direcao
		global_position = (impacto["position"] as Vector3) + normal * 0.045
		_direcao = _direcao.bounce(normal).normalized()
		_reflexo = _direcao
		_reflexo_t = TEMPO_REFLEXO
		ricocheteou = true
		if not voltando:
			_iniciar_volta()
	else:
		global_position = destino
		if not voltando and _percorreu >= _alcance:
			_iniciar_volta()
	_atualizar_visual(delta)


func _iniciar_volta() -> void:
	voltando = true
	_atingidos.clear()


func _varrer(origem: Vector3, destino: Vector3) -> Dictionary:
	if origem.is_equal_approx(destino):
		return {}
	var espaco := get_world_3d().direct_space_state
	var ignorar: Array[RID] = [_jogador]
	var dir := (destino - origem).normalized()
	_varrer_em_volta(destino, dir)
	for tentativa in 16:
		var consulta := PhysicsRayQueryParameters3D.create(origem, destino, _mascara, ignorar)
		consulta.hit_from_inside = true
		var r := espaco.intersect_ray(consulta)
		if r.is_empty():
			return {}
		var colisao: Object = r["collider"]
		if not colisao.has_meta("boneco"):
			return r
		var alvo: Node3D = colisao.get_meta("boneco")
		ignorar.append(r["rid"])
		if not is_instance_valid(alvo):
			continue
		ignorar.append_array(alvo.corpos_rids())
		var id := alvo.get_instance_id()
		if not _atingidos.has(id) and not alvo.morto:
			_atingidos[id] = true
			atingiu.emit(alvo, colisao, r["position"], r["normal"], dir, _dano)
	return {}


## O raio é fino: pega também quem está colado no caminho (raio RAIO_ACERTO), para o mouse
## atravessar a fila e acertar vários zumbis lado a lado, na ida e na volta.
func _varrer_em_volta(ponto: Vector3, dir: Vector3) -> void:
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = _esfera
	consulta.transform = Transform3D(Basis(), ponto)
	consulta.collision_mask = Zumbi.CAMADA | Zumbi.CAMADA_ACERTO
	consulta.exclude = [_jogador]
	for r in get_world_3d().direct_space_state.intersect_shape(consulta, 32):
		var colisao: Object = r["collider"]
		if colisao == null or not colisao.has_meta("boneco"):
			continue
		var alvo: Node3D = colisao.get_meta("boneco")
		if not is_instance_valid(alvo) or alvo.morto:
			continue
		var id := alvo.get_instance_id()
		if _atingidos.has(id) or SargentoRebote.segura(alvo, ponto):
			continue
		_atingidos[id] = true
		var c: Vector3 = alvo.centro() if alvo.has_method("centro") else alvo.global_position
		# parede entre o mouse e o zumbi: não acerta
		var muro := PhysicsRayQueryParameters3D.create(ponto, c, 1, [_jogador])
		if not get_world_3d().direct_space_state.intersect_ray(muro).is_empty():
			continue
		var no := colisao as Node3D
		var p := c if colisao == alvo or no == null else no.global_position
		atingiu.emit(alvo, colisao, p, -dir, dir, _dano)


## De 0 (longe) a 1 (na mão) enquanto ele volta: a mão se prepara para pegar.
func chegando() -> float:
	if not em_voo or not voltando:
		return 0.0
	return 1.0 - smoothstep(0.6, 3.2, global_position.distance_to(_mao.call()))


func _atualizar_visual(delta: float) -> void:
	_tempo += delta
	_giro += delta * (24.0 if not ricocheteou else 16.0)
	var solto := smoothstep(0.0, 0.10, _tempo)
	var origem: Vector3 = _pulso.call()
	var escala := lerpf(ESCALA_MAO, ESCALA_VOO, smoothstep(0.3, 2.2, global_position.distance_to(origem)))
	_mouse.rotation = Vector3(sin(_giro) * 0.24, _giro, 0.19) * Vector3(solto, 1.0, solto)
	_mouse.scale = Vector3.ONE * escala
	var ponta := _mouse.to_global(ModeloMouseBumerangue.SAIDA_CABO)
	var comprimento := origem.distance_to(ponta)
	_fio.visible = comprimento > 0.005
	if not _fio.visible:
		return
	# na ida o fio desenrola ondulando; na volta ele sobra e faz barriga
	_fio.global_transform = Transform3D.IDENTITY
	_fio.custom_aabb = AABB(origem, Vector3.ZERO).expand(ponta).grow(0.6)
	_mat_fio.set_shader_parameter("de", origem)
	_mat_fio.set_shader_parameter("ate", ponta)
	_mat_fio.set_shader_parameter("lado", _lado)
	_mat_fio.set_shader_parameter("fase", _tempo * 26.0)
	_mat_fio.set_shader_parameter("folga", minf(comprimento * (0.075 if voltando else 0.03), 0.42))
	_mat_fio.set_shader_parameter("onda", minf(comprimento * 0.045, 0.13) * \
		(1.0 - 0.75 * smoothstep(0.10, 0.50, _tempo)))


## Tubo de 20 gomos em pé: UV2.x diz em que ponto do fio cada anel está.
static func _malha_fio() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const GOMOS := 20
	const LADOS := 6
	for i in GOMOS + 1:
		for k in LADOS:
			var ang := TAU * k / LADOS
			st.set_uv2(Vector2(float(i) / GOMOS, 0.0))
			st.set_normal(Vector3(cos(ang), sin(ang), 0.0))
			st.add_vertex(Vector3(cos(ang), sin(ang), 0.0))
	for i in GOMOS:
		for k in LADOS:
			var a := i * LADOS + k
			var b := i * LADOS + (k + 1) % LADOS
			for v: int in [a, b, b + LADOS, a, b + LADOS, a + LADOS]:
				st.add_index(v)
	return st.commit()
