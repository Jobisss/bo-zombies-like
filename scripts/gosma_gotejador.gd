class_name GosmaGotejador
extends Node3D
## O ataque de longe do Gotejador (a menina da gosma): ela mantém distância, anda de lado e joga bolas
## de gosma em arco.
##   - Bola: mira onde a pessoa VAI estar e marca o lugar com um círculo no chão. Pegou: dano e passo
##     lento por um instante. Se erra, fica uma poça grande onde caiu.
##   - A cada LEQUE_CADA ataques joga 3 de uma vez, em leque: sair de lado não basta, tem que ir para a
##     frente ou para trás.
## Desvio: mudar de direção quando o círculo aparece, ou parede no meio. Tonta, ela para o ataque.
## Rede: quem escolhe é o PC do dono; a bola voa igual em todos e cada PC confere só o próprio jogador.
## Bolas e respingos são um MultiMesh só; os círculos, outro.

enum Fase { ANDA, MIRA, JOGA }

## Distância que ela gosta de manter: mais perto recua, no meio anda de lado, mais longe chega.
const PERTO := 5.0
const LONGE := 9.0
const ALCANCE := 14.0
const DESNIVEL := 2.6
const PASSO_LADO := 0.65  # fração da velocidade andando de lado
## O Nó Fantasma da história usa este tipo de criatura: continua com o passo antigo.
const VEL_CHEFE := 1.45

const T_MIRA := 0.55
const T_JOGA := 0.35
const ESPERA := 2.0
const LEQUE_CADA := 3
const LEQUE_ABRE := 2.2  # metros entre as bolas do leque
const LEQUE_ATRASO := 0.12

const VEL_BOLA := 11.0
const VOO_MIN := 0.6
const VOO_MAX := 1.15
const MIRA_VEL_MAX := 7.0  # mais rápido que isto (vantagem de velocidade) ela não acompanha
const RAIO := 1.2
const RAIO_CORPO := 0.45
const DANO := 3.0  # pouco: na horda vêm 5 ou 6 delas juntas (28 e 29/12)
const LENTO := 1.5
## Depois de um passo lento, a próxima bola só machuca: sempre sobra um tempo para fugir.
const FOLEGO := 2.0
## Elas disputam a vez: entre as que estão neste raio (ou miram na mesma pessoa), uma só levanta a
## bola depois deste tempo da anterior, mesmo que quem jogou já tenha morrido (Horda.gosma_vezes).
## Em grupo não tem leque. O ritmo de cada uma sozinha é ESPERA.
const ESPERA_ENTRE := 4.0
const RAIO_VEZ := 12.0
const POCA := 1.8  # tamanho da poça, em poças comuns

const TAM_BOLA := 0.2
const GOTAS := 8
const T_GOTAS := 0.5
const MAX_BOLAS := 3
const VERMELHO := Color("#E8485A")
const CLARO := Color("#FFD0D4")

static var _mat_bola: ShaderMaterial

var z: Zumbi
var fase := Fase.ANDA
var t := 0.0
## Bolas no ar e respingos: {de, ate, t (negativo = espera a vez), dura, alto, chao, grupo, caiu, gotas}
var bolas: Array[Dictionary] = []
## De que ataque a última bola me acertou: o leque só pega uma vez.
var _pegou_grupo := -1
var _grupo := 0
var _ataques := 0
var _espera := 1.2
var _desde := randf_range(50.0, 99.0)  # há quanto tempo levantei a última bola
var _ve := false
var _t_ve := 0.0
var _lado := 1.0
var _t_lado := 0.0
var _alvo_vel := Vector3.ZERO
var _alvo_antes := Vector3.INF
var _mm: MultiMesh
var _mm_aneis: MultiMesh
var _mat_anel: StandardMaterial3D
var _som: AudioStreamPlayer3D


func _init(criatura: Zumbi) -> void:
	z = criatura
	name = "Gosma"
	_lado = 1.0 if randf() < 0.5 else -1.0
	_espera = randf_range(0.8, 1.8)


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 16
	esfera.rings = 7
	esfera.material = _material_bola()
	_mm = _multi("Bolas", esfera, 1 + MAX_BOLAS * GOTAS)
	var anel := TorusMesh.new()
	anel.inner_radius = RAIO - 0.1
	anel.outer_radius = RAIO
	anel.rings = 32
	anel.ring_segments = 4
	_mat_anel = StandardMaterial3D.new()
	_mat_anel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	anel.material = _mat_anel
	_mm_aneis = _multi("Circulos", anel, MAX_BOLAS)
	if z.so_visual:
		return
	_som = AudioStreamPlayer3D.new()
	_som.bus = Opcoes.EFEITOS
	_som.unit_size = 4.0
	_som.max_distance = 24.0
	_som.max_polyphony = 3
	add_child(_som)


## Gosma em 3 tons (sombra embaixo, cor, brilho em cima), sem luz de verdade.
static func _material_bola() -> ShaderMaterial:
	if _mat_bola == null:
		var s := Shader.new()
		s.code = """
shader_type spatial;
render_mode unshaded;
uniform vec3 cor : source_color;
varying vec3 n;
void vertex() {
	n = NORMAL;
}
void fragment() {
	float d = dot(normalize(n), normalize(vec3(0.35, 0.85, 0.4)));
	ALBEDO = mix(cor * vec3(0.5, 0.62, 0.5), cor, step(-0.15, d));
	ALBEDO = mix(ALBEDO, vec3(0.92, 1.0, 0.75), step(0.9, d));
}
"""
		_mat_bola = ShaderMaterial.new()
		_mat_bola.shader = s
		_mat_bola.set_shader_parameter("cor", ModeloZumbi.GOSMA)
	return _mat_bola


func _multi(nome: String, malha: Mesh, quantas: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = quantas
	mm.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.name = nome
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as bolas voam longe da criatura: sem caixa fixa, sumiriam quando ela sai da tela
	no.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(no)
	return mm


## O Nó Fantasma da história tem os golpes dele (Chefes).
func ativa() -> bool:
	return not z.morto and not z.fixo and not z.has_node("Chefe") \
		and not (z.servico and z.servico.modo != ServicoChicote.Modo.NADA)


func atacando() -> bool:
	return fase != Fase.ANDA


## Tem o alvo à vista (as tábuas de uma janela tapam)? Só o PC do dono sabe.
func ve_alvo() -> bool:
	return ativa() and _ve


func _dono() -> bool:
	return is_instance_valid(z.horda) and not (z is ZumbiRemoto)


func _ate_alvo() -> Vector3:
	if not is_instance_valid(z.alvo):
		return Vector3.ZERO
	return (z.alvo.global_position - z.global_position) * Vector3(1, 0, 1)


# ------------------------------------------------------------------ andar (só o PC do dono)
## Direção e fração da velocidade para manter a distância; ZERO = siga o caminho normal até o alvo.
func rumo(dist: float, delta: float) -> Vector3:
	if not ativa() or z.rastejando or dist > LONGE or not _ve:
		return Vector3.ZERO
	_t_lado -= delta
	if _t_lado <= 0.0:
		_t_lado = randf_range(1.2, 2.8)
		_lado = -_lado
	var para := _ate_alvo().normalized()
	var de_lado := Vector3(-para.z, 0, para.x)
	if dist < PERTO:
		for d: Vector3 in [-para, (-para + de_lado * _lado).normalized(), (-para - de_lado * _lado).normalized()]:
			if _tem_chao(d):
				return d
	if _tem_chao(de_lado * _lado):
		return de_lado * _lado * PASSO_LADO
	_lado = -_lado
	_t_lado = randf_range(1.2, 2.8)
	return de_lado * _lado * PASSO_LADO if _tem_chao(de_lado * _lado) else Vector3.ZERO


## Um passo nessa direção continua na malha de navegação? (parede, mesa ou beirada: não)
func _tem_chao(dir: Vector3) -> bool:
	if z.horda == null or z.horda.get("nav_pronta") != true:
		return true
	var p := z.global_position + dir * 0.9
	var perto := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, p)
	return Vector2(perto.x - p.x, perto.z - p.z).length() < 0.2 and absf(perto.y - p.y) < 0.6


# ------------------------------------------------------------------ ataque
func _process(delta: float) -> void:
	if not is_instance_valid(z):
		return
	if not z.so_visual:
		_atacar(delta)
	_voar(delta)
	_desenhar()


func _atacar(delta: float) -> void:
	t += delta
	_espera -= delta
	_desde += delta
	var parado := not ativa() or z._atordoado > 0.0 or (_dono() and z.na_janela != Vector3.INF) \
		or z._escalando >= 0.0 or z._nascendo > 0.0
	if parado:
		if fase != Fase.ANDA:
			comecar("", Vector3.ZERO)
			if _dono() and not z.morto:
				_passar("", Vector3.ZERO)
		return
	if fase == Fase.JOGA and t >= T_JOGA:
		_entrar(Fase.ANDA)
	if not _dono():
		return
	_seguir_alvo(delta)
	_t_ve -= delta
	if _t_ve <= 0.0:
		_t_ve = 0.2
		_ve = is_instance_valid(z.alvo) and linha_livre(z.alvo.global_position)
	match fase:
		Fase.ANDA:
			if _pronta() and _minha_vez():
				z.horda.gosma_vezes.append({"de": z, "pos": z.global_position, "alvo": z.alvo, "t": 0.0})
				_mandar("mira", Vector3.ZERO)
		Fase.MIRA:
			if t >= T_MIRA and is_instance_valid(z.alvo):
				_ataques += 1
				_mandar("leque" if _ataques % LEQUE_CADA == 0 and not _em_grupo() else "bola", _mira())


## Dá para jogar uma bola agora (sem contar a vez das outras)?
func _pronta() -> bool:
	if fase != Fase.ANDA or _espera > 0.0 or not ve_alvo() or z._ataque >= 0.0 or z._atordoado > 0.0 or not is_instance_valid(z.alvo):
		return false
	var d := _ate_alvo().length()
	return d > Zumbi.ALCANCE_PATADA + 0.4 and d < ALCANCE and absf(z.alvo.global_position.y - z.global_position.y) < DESNIVEL


## Disputa a vez comigo: mira na mesma pessoa ou está perto.
func _concorre(alvo: Variant, pos: Vector3) -> bool:
	return (is_instance_valid(alvo) and alvo == z.alvo) or pos.distance_to(z.global_position) <= RAIO_VEZ


## As outras Gotejadoras que disputam a vez comigo.
func _concorrentes() -> Array[Zumbi]:
	return z.horda.vivos.filter(func(outra: Zumbi) -> bool:
		return is_instance_valid(outra) and outra != z and outra.gosma != null and outra.gosma.ativa() \
			and _concorre(outra.alvo, outra.global_position))


func _em_grupo() -> bool:
	return not _concorrentes().is_empty()


## É a minha vez? Nenhuma outra acabou de jogar, e nenhuma pronta espera há mais tempo.
func _minha_vez() -> bool:
	for v: Dictionary in z.horda.gosma_vezes:
		if v["t"] < ESPERA_ENTRE and (not is_instance_valid(v["de"]) or v["de"] != z) and _concorre(v["alvo"], v["pos"]):
			return false
	for outra in _concorrentes():
		if outra.gosma._desde > _desde and outra.gosma._pronta():
			return false
	return true


func _entrar(f: Fase) -> void:
	fase = f
	t = 0.0


## Começa uma parte do ataque (aqui e, pela rede, nos outros PCs). v = onde a bola cai.
func comecar(nome: String, v: Vector3) -> void:
	match nome:
		"":
			_entrar(Fase.ANDA)
			_espera = maxf(_espera, 0.8)
		"mira":
			_entrar(Fase.MIRA)
			_desde = 0.0
			_tocar("cafe_encher", 1.6)
		"bola", "leque":
			_entrar(Fase.JOGA)
			_espera = ESPERA + randf_range(0.0, 0.8)
			_grupo += 1
			_lancar(v, 0.0)
			if nome == "leque":
				var para := ((v - z.global_position) * Vector3(1, 0, 1)).normalized()
				var de_lado := Vector3(-para.z, 0, para.x) * LEQUE_ABRE
				_lancar(v + de_lado, LEQUE_ATRASO)
				_lancar(v - de_lado, LEQUE_ATRASO)
			_tocar("mouse_arremesso", 0.8)


func _mandar(nome: String, v: Vector3) -> void:
	comecar(nome, v)
	_passar(nome, v)


func _passar(nome: String, v: Vector3) -> void:
	var r := z.horda as HordaRede
	if r and is_instance_valid(r.partida):
		r.partida.golpe_chefe(z.get_meta("id_rede"), nome, v)


## Mede o andar do alvo pela posição: vale igual para o jogador daqui e para o amigo de outro PC.
func _seguir_alvo(delta: float) -> void:
	if not is_instance_valid(z.alvo) or delta <= 0.0:
		return
	var p := z.alvo.global_position * Vector3(1, 0, 1)
	if _alvo_antes.is_finite():
		_alvo_vel = _alvo_vel.lerp(((p - _alvo_antes) / delta).limit_length(MIRA_VEL_MAX), 1.0 - exp(-8.0 * delta))
	_alvo_antes = p


static func tempo_voo(dist: float) -> float:
	return clampf(dist / VEL_BOLA, VOO_MIN, VOO_MAX)


## Onde o alvo vai estar quando a bola cair, se continuar como está (sem passar de uma parede).
func _mira() -> Vector3:
	var pe := z.alvo.global_position
	var ate := pe
	for k in 3:
		ate = pe + _alvo_vel * tempo_voo(((ate - z.global_position) * Vector3(1, 0, 1)).length())
	var alto := Vector3.UP * 0.6
	var r := _raio(pe + alto, ate + alto)
	if not r.is_empty():
		ate = pe.move_toward(ate, maxf(pe.distance_to((r["position"] as Vector3) - alto) - 0.3, 0.0))
	return ate


## De onde a bola sai: das mãos, na frente do peito (a cabeça é grande e os braços curtos: em cima dela
## as mãos somem no cabelo). Sem os braços, ela cospe.
func mao() -> Vector3:
	var alto := 1.05
	var frente := 0.62
	if z.rastejando:
		alto = 0.55
		frente = 0.9
	elif z.sem_bracos():
		alto = 1.15
		frente = 0.55
	return z.global_position + Vector3.UP * alto - z.global_basis.z * frente


func linha_livre(pe: Vector3) -> bool:
	return _raio(mao(), pe + Vector3.UP * 1.1).is_empty()


func _raio(de: Vector3, ate: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(de, ate, 1 | Zumbi.mascara_extra)
	# a cápsula do jogador também está na camada do mapa
	if is_instance_valid(z.horda) and is_instance_valid(z.horda.jogador):
		q.exclude = [z.horda.jogador.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _lancar(v: Vector3, atraso: float) -> void:
	if bolas.size() >= MAX_BOLAS:
		bolas.pop_front()
	var de := mao()
	var dist := ((v - de) * Vector3(1, 0, 1)).length()
	bolas.append({"de": de, "ate": v, "pos": de, "t": -atraso, "dura": tempo_voo(dist),
		"alto": 0.25 + dist * 0.06, "grupo": _grupo, "caiu": false, "gotas": []})


func _voar(delta: float) -> void:
	for b in bolas:
		b["t"] += delta
		if b["t"] <= 0.0:
			continue
		if b["caiu"]:
			for g: Dictionary in b["gotas"]:
				g["vel"] += Vector3.DOWN * 12.0 * delta
				g["pos"] += g["vel"] * delta
			continue
		var k := minf(float(b["t"]) / float(b["dura"]), 1.0)
		var antes: Vector3 = b["pos"]
		var pos := (b["de"] as Vector3).lerp(b["ate"], k) + Vector3.UP * 4.0 * float(b["alto"]) * k * (1.0 - k)
		if not z.so_visual:
			var bate := _raio(antes, pos)
			if not bate.is_empty():
				_estourar(b, bate["position"], bate["normal"])
				continue
			if _no_corpo(antes, pos):
				_estourar(b, pos, Vector3.UP)
				continue
		b["pos"] = pos
		if k >= 1.0:
			_estourar(b, pos, Vector3.UP)
	bolas = bolas.filter(func(b: Dictionary) -> bool: return not b["caiu"] or b["t"] < T_GOTAS)


func _vivo_aqui() -> bool:
	var h := z.horda as Horda
	if h == null or not is_instance_valid(h.jogador) or h.jogador.voando or h._caido > 0.0:
		return false
	var r := h as HordaRede
	return r.estado == HordaRede.Estado.VIVO if r else not h.jogador.travado


## A bola passou por dentro do meu jogador no caminho de "a" até "b"?
func _no_corpo(a: Vector3, b: Vector3) -> bool:
	if not _vivo_aqui():
		return false
	var j: Jogador = z.horda.jogador
	var pe := j.global_position
	var alto := Jogador.ALT_AGACHADO if j.agachado else Jogador.ALT_EM_PE
	var par := Geometry3D.get_closest_points_between_segments(a, b, pe + Vector3.UP * 0.3, pe + Vector3.UP * (alto - 0.2))
	return par[0].distance_to(par[1]) < RAIO_CORPO


func _estourar(b: Dictionary, pos: Vector3, normal: Vector3) -> void:
	b["caiu"] = true
	b["t"] = 0.0
	for k in GOTAS:
		var a := TAU * k / GOTAS + randf() * 0.5
		b["gotas"].append({"pos": pos + normal * 0.12, "tam": randf_range(0.05, 0.1),
			"vel": Vector3(cos(a), 0, sin(a)) * randf_range(1.2, 2.6) + normal * randf_range(1.0, 3.0)})
	if z.so_visual:
		return
	_tocar("cafe_impacto", 0.75)
	var meio := pos + normal * 0.2
	var acertou := false
	if _vivo_aqui() and _pegou_grupo != b["grupo"]:
		var j: Jogador = z.horda.jogador
		var d := j.global_position - pos
		# o respingo não atravessa parede; pulando alto, passa por baixo
		if Vector2(d.x, d.z).length() < RAIO and d.y < 0.7 and d.y > -2.0 and not j.invulneravel() \
				and _raio(meio, j.global_position + Vector3.UP * 0.6).is_empty():
			_pegou_grupo = b["grupo"]
			acertou = true
			z.horda.gosma_acertou(LENTO, FOLEGO)
			# no multiplayer é direto em mim: ferir_jogador() mandaria para o alvo da criatura
			if z.horda is HordaRede:
				(z.horda as HordaRede).levar(DANO, z)
			else:
				z.horda.ferir_jogador(DANO, z)
	if acertou:
		return  # sem poça embaixo de quem levou: ela renovaria o passo lento
	var chao := _raio(meio, meio + Vector3.DOWN * 3.5)
	if not chao.is_empty() and (chao["normal"] as Vector3).y > 0.7:
		z.horda.soltar_poca(chao["position"], POCA)


# ------------------------------------------------------------------ desenho
func _desenhar() -> void:
	var i := 0
	var aneis := 0
	if fase == Fase.MIRA and not z.morto:
		var k := clampf(t / T_MIRA, 0.0, 1.0)
		var tam := TAM_BOLA * k * (1.0 + 0.1 * sin(t * 30.0))
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * tam), mao()))
		i += 1
	for b in bolas:
		if b["caiu"]:
			var some := 1.0 - float(b["t"]) / T_GOTAS
			for g: Dictionary in b["gotas"]:
				_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(g["tam"]) * some), g["pos"]))
				i += 1
			continue
		_mm_aneis.set_instance_transform(aneis, Transform3D(Basis(), (b["ate"] as Vector3) + Vector3.UP * 0.07))
		aneis += 1
		# a bola balança mole no ar
		var m := sin(maxf(b["t"], 0.0) * 28.0) * 0.18
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0 + m, 1.0 - m, 1.0 + m) * TAM_BOLA), b["pos"]))
		i += 1
	_mm.visible_instance_count = i
	_mm_aneis.visible_instance_count = aneis
	if aneis > 0:
		_mat_anel.albedo_color = VERMELHO if fmod(t, 0.16) < 0.08 else CLARO


## Giro dos dois braços no ataque: seguram a bola na frente e jogam para cima, em arco.
func braco() -> float:
	if fase == Fase.MIRA:
		# abaixa um pouco no fim, tomando impulso
		return 0.15 - 0.4 * smoothstep(0.7, 1.0, t / T_MIRA)
	return lerpf(-0.25, 0.95, t / 0.1) if t < 0.1 else lerpf(0.95, 0.0, clampf((t - 0.1) / (T_JOGA - 0.1), 0.0, 1.0))


## O tronco se curva sobre a bola e se joga para trás no arremesso.
func tronco() -> float:
	if fase == Fase.MIRA:
		return -0.25 * smoothstep(0.5, 1.0, t / T_MIRA)
	return 0.3 * sin(clampf(t / T_JOGA, 0.0, 1.0) * PI)


func _tocar(nome: String, tom: float) -> void:
	if _som == null:
		return
	_som.stream = load("res://dados/sons/%s.wav" % nome)
	_som.pitch_scale = tom
	_som.play()
