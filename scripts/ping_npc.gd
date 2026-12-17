class_name PingNpc
extends Node3D
## O Ping em 3D (dados/npcs/ping.glb, modelo do Jobiss; ferramentas/converter_ping.py). Aparece no
## pedestal da Arena quando o Nó Fantasma cai, acena, segue o jogador pela malha de navegação e, no
## fim, entra no elevador do Retorno e acena de lá.
## As poses são feitas em código girando os ossos do esqueleto (o arquivo não tem animação): os
## eixos de "frente", "cima" e "esquerda" saem da própria pose de T do modelo.
## Custo: 1 desenho, 1 textura de 512.

const ARQUIVO := "ping"
const ALTURA := 1.05
const VELOCIDADE := 4.6
const PERTO := 2.6  # para de andar quando fica a esta distância do jogador
const LONGE_DEMAIS := 20.0  # mais longe que isso (ou sem caminho) ele reaparece atrás do jogador

## "parado", "acenar", "seguir", "entrar" (vai até o ponto e acena virado para "olhar")
var estado := "parado"
var jogador: Node3D
var ponto := Vector3.ZERO
var olhar := Vector3.FORWARD
var _esq: Skeleton3D
var _ossos := {}  # nome curto -> índice
var _frente := Vector3.FORWARD
var _cima := Vector3.UP
var _lado := Vector3.RIGHT  # esquerda do personagem
var _unid := 1.0  # quadril até a cabeça, em unidades do esqueleto
var _t := 0.0
var _passo := 0.0  # fase do andar
var _andando := 0.0  # 0..1, mistura parado/andando
var _caminho := PackedVector3Array()
var _t_caminho := 0.0
var _sem_caminho := false
var _t_acenar := 0.0

const NOMES := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "LeftForeArm", "RightArm",
	"RightForeArm", "LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg", "LeftHand", "RightHand"]


func _ready() -> void:
	var cena: PackedScene = load("%s/%s.glb" % [PessoaNpc.PASTA, ARQUIVO])
	if cena == null:
		push_warning("Falta o modelo do Ping")
		return
	var corpo: Node3D = cena.instantiate()
	corpo.name = "Corpo"
	corpo.scale = Vector3.ONE * ALTURA
	add_child(corpo)
	var mi: MeshInstance3D = corpo.find_children("*", "MeshInstance3D", true, false)[0]
	mi.material_override = PessoaNpc._material(ARQUIVO)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("pessoa", true)
	_esq = corpo.find_children("*", "Skeleton3D", true, false)[0]
	for n in NOMES:
		for i in _esq.get_bone_count():
			var nome := _esq.get_bone_name(i)
			if nome == n or nome.ends_with(":" + n) or nome.ends_with("_" + n):
				_ossos[n] = i
	if _ossos.size() < NOMES.size():
		push_warning("Ping: esqueleto sem alguns ossos (%d de %d)" % [_ossos.size(), NOMES.size()])
	# eixos do modelo, no espaço do esqueleto, a partir da pose de T
	var p := func(n: String) -> Vector3: return _esq.get_bone_global_rest(_ossos[n]).origin
	if _ossos.has("Head") and _ossos.has("Hips") and _ossos.has("LeftHand") and _ossos.has("LeftArm"):
		_unid = (p.call("Head") - p.call("Hips")).length()
		_cima = (p.call("Head") - p.call("Hips")).normalized()
		_lado = (p.call("LeftHand") - p.call("LeftArm"))
		_lado = (_lado - _cima * _lado.dot(_cima)).normalized()
		_frente = _lado.cross(_cima).normalized()


func _process(delta: float) -> void:
	if _esq == null:
		return
	_t += delta
	var alvo_andar := 0.0
	match estado:
		"acenar":
			_t_acenar += delta
		"seguir":
			if is_instance_valid(jogador):
				alvo_andar = _seguir(delta, jogador.global_position, PERTO)
		"entrar":
			alvo_andar = _seguir(delta, ponto, 0.15)
			if alvo_andar == 0.0:
				_virar_para(global_position + olhar, delta * 6.0)
				_t_acenar += delta
	_andando = move_toward(_andando, alvo_andar, delta * 5.0)
	if alvo_andar > 0.0 or _t < 0.2:
		_assentar()
	_posar()


## Pé no chão (a malha de navegação fica um pouco acima do piso).
func _assentar() -> void:
	var espaco := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.8, global_position + Vector3.DOWN * 1.2, 1)
	var r := espaco.intersect_ray(q)
	if not r.is_empty():
		global_position.y = (r["position"] as Vector3).y


## Anda até "alvo" pela malha de navegação. Devolve 1 se andou, 0 se já está perto.
func _seguir(delta: float, alvo: Vector3, perto: float) -> float:
	var dist := Vector2(alvo.x - global_position.x, alvo.z - global_position.z).length()
	if dist <= perto:
		_caminho = PackedVector3Array()
		if estado == "seguir" and is_instance_valid(jogador):
			_virar_para(jogador.global_position, delta * 4.0)
		return 0.0
	_t_caminho -= delta
	if _t_caminho <= 0.0 or _caminho.is_empty():
		_t_caminho = 0.5
		_caminho = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, alvo, true)
		if _caminho.size() > 0:
			_caminho.remove_at(0)
		_sem_caminho = _caminho.is_empty()
		if not _sem_caminho:
			var fim := _caminho[_caminho.size() - 1]
			if Vector2(fim.x - alvo.x, fim.z - alvo.z).length() > 1.5:
				if estado == "entrar":
					_caminho.append(alvo)  # a cabine fica fora da malha: o último trecho é reto
				else:
					_sem_caminho = true  # porta fechada no meio
	if estado == "seguir" and (dist > LONGE_DEMAIS or (_sem_caminho and dist > 8.0)):
		_reaparecer()
		return 0.0
	var prox := alvo if _caminho.is_empty() else _caminho[0]
	var d := Vector3(prox.x - global_position.x, 0, prox.z - global_position.z)
	if d.length() < 0.25 and not _caminho.is_empty():
		_caminho.remove_at(0)
		return 1.0
	var passo := minf(VELOCIDADE * delta, d.length())
	global_position += d.normalized() * passo
	_virar_para(global_position + d, delta * 10.0)
	_passo += delta * VELOCIDADE * 2.4
	return 1.0


## Ficou para trás: aparece atrás do jogador, fora da vista.
func _reaparecer() -> void:
	var atras: Vector3 = jogador.global_transform.basis.z.normalized() * 2.2
	var p := jogador.global_position + Vector3(atras.x, 0, atras.z)
	var nav := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, p)
	global_position = nav if nav.distance_to(p) < 1.5 else p
	_caminho = PackedVector3Array()
	_assentar()


func _virar_para(onde: Vector3, peso: float) -> void:
	var d := Vector3(onde.x - global_position.x, 0, onde.z - global_position.z)
	if d.length() < 0.01:
		return
	var alvo := atan2(d.x, d.z)
	rotation.y = lerp_angle(rotation.y, alvo, clampf(peso, 0.0, 1.0))


# ------------------------------------------------------------------ poses
## Cada osso ganha um giro no espaço do esqueleto (eixos tirados da pose de T); os giros se somam
## de pai para filho, e o osso recebe a rotação local que leva até lá.
func _posar() -> void:
	var g := {}
	var resp := sin(_t * 2.2)
	var anda := _andando
	var s := sin(_passo)
	# tronco: respira parado, balança andando
	g["Spine"] = Basis(_lado, deg_to_rad(2.0 * resp + 6.0 * anda))
	g["Head"] = Basis(_cima, deg_to_rad(8.0 * sin(_t * 0.7))) * Basis(_lado, deg_to_rad(-3.0 * resp))
	# braços abaixados da pose de T, balançando ao andar
	var baixo := deg_to_rad(72.0)
	g["LeftArm"] = Basis(_lado, deg_to_rad(-28.0 * s * anda)) * Basis(_frente, -baixo)
	g["RightArm"] = Basis(_lado, deg_to_rad(28.0 * s * anda)) * Basis(_frente, baixo)
	g["LeftForeArm"] = Basis(_cima, deg_to_rad(-12.0))
	g["RightForeArm"] = Basis(_cima, deg_to_rad(12.0))
	var acena := estado == "acenar" or (estado == "entrar" and anda < 0.1)
	if acena:
		# braço direito no alto, mão abanando
		g["RightArm"] = Basis(_lado, deg_to_rad(22.0)) * Basis(_frente, deg_to_rad(-50.0))
		g["RightForeArm"] = Basis(_frente, deg_to_rad(22.0 + 26.0 * sin(_t_acenar * 11.0)))
	# pernas
	g["LeftUpLeg"] = Basis(_lado, deg_to_rad(30.0 * s * anda))
	g["RightUpLeg"] = Basis(_lado, deg_to_rad(-30.0 * s * anda))
	g["LeftLeg"] = Basis(_lado, deg_to_rad(-35.0 * maxf(-s, 0.0) * anda))
	g["RightLeg"] = Basis(_lado, deg_to_rad(-35.0 * maxf(s, 0.0) * anda))
	var acumulado := {}
	for n in NOMES:
		if not _ossos.has(n):
			continue
		var i: int = _ossos[n]
		var pai := _esq.get_bone_parent(i)
		var giro_pai: Basis = Basis()
		var b := pai
		while b >= 0:
			if acumulado.has(b):
				giro_pai = acumulado[b]
				break
			b = _esq.get_bone_parent(b)
		var giro: Basis = giro_pai * (g[n] if g.has(n) else Basis())
		acumulado[i] = giro
		var rest_g := _esq.get_bone_global_rest(i).basis
		var rest_pai := _esq.get_bone_global_rest(pai).basis if pai >= 0 else Basis()
		var local := (giro_pai * rest_pai).inverse() * (giro * rest_g)
		_esq.set_bone_pose_rotation(i, local.get_rotation_quaternion())
	# pulinho do andar no quadril
	if _ossos.has("Hips"):
		var i: int = _ossos["Hips"]
		_esq.set_bone_pose_position(i, _esq.get_bone_rest(i).origin + _cima * _unid * (0.06 * absf(s) * anda + 0.01 * resp))
