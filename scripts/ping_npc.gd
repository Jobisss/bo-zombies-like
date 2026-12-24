class_name PingNpc
extends Node3D
## O Ping em 3D (dados/npcs/ping.glb, modelo do Jobiss; ferramentas/converter_ping.py). Aparece no
## pedestal da Arena quando o Nó Fantasma cai, acena, segue o jogador pela malha de navegação e, no
## fim, entra no elevador do Retorno e acena de lá.
## As poses são feitas em código girando os ossos do esqueleto (o arquivo não tem animação): os
## eixos de "frente", "cima" e "esquerda" saem da própria pose de T do modelo.
## Custo: 1 desenho, 1 textura de 512.

const ARQUIVO := "ping"
const ALTURA := 1.75  # era 1,05: o Jobiss achou pequeno demais (agora da altura dos zumbis)
const VELOCIDADE := 4.6
const PERTO := 2.6  # para de andar quando fica a esta distância do jogador
const LONGE_DEMAIS := 20.0  # mais longe que isso (ou sem caminho) ele reaparece atrás do jogador

## "parado", "acenar", "seguir", "entrar" (vai até o ponto e acena virado para "olhar")
var estado := "parado"
## No "entrar": anda reto até o ponto, sem a malha de navegação (sair da cabine do elevador).
var reto := false
## Qual modelo de dados/npcs (a Pong usa o mesmo esqueleto: scripts/pong_npc.gd).
var arquivo := ARQUIVO
## Distância em que para atrás do jogador (a Pong fica um pouco mais longe para não encostar no Ping).
var perto := PERTO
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
	var cena: PackedScene = load("%s/%s.glb" % [PessoaNpc.PASTA, arquivo])
	if cena == null:
		push_warning("Falta o modelo %s" % arquivo)
		return
	var corpo: Node3D = cena.instantiate()
	corpo.name = "Corpo"
	corpo.scale = Vector3.ONE * ALTURA
	add_child(corpo)
	var mi: MeshInstance3D = corpo.find_children("*", "MeshInstance3D", true, false)[0]
	mi.material_override = PessoaNpc._material(arquivo)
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
				alvo_andar = _seguir(delta, jogador.global_position, perto)
				_lutar(delta)
		"entrar":
			alvo_andar = _seguir(delta, ponto, 0.15)
			if alvo_andar == 0.0:
				_virar_para(global_position + olhar, delta * 6.0)
				_t_acenar += delta
	_braco = move_toward(_braco, 0.0, delta * 2.5)
	_bracos_cima = move_toward(_bracos_cima, 0.0, delta * 1.8)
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
	if reto:
		_caminho = PackedVector3Array()
	elif _t_caminho <= 0.0 or _caminho.is_empty():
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
	if _braco > 0.0:
		# aponta o braço direito para o alvo do pacote
		var aponta := Basis(_cima, deg_to_rad(82.0)) * Basis(_frente, deg_to_rad(8.0))
		g["RightArm"] = g["RightArm"].slerp(aponta, minf(_braco * 1.6, 1.0))
		g["RightForeArm"] = Basis()
	if _bracos_cima > 0.0:
		# PING!: os dois braços para cima
		var k := minf(_bracos_cima * 2.0, 1.0)
		g["LeftArm"] = g["LeftArm"].slerp(Basis(_frente, deg_to_rad(55.0)), k)
		g["RightArm"] = g["RightArm"].slerp(Basis(_frente, deg_to_rad(-55.0)), k)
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


# ------------------------------------------------------------------ luta
## O Ping ajuda (só no estado "seguir"):
##   - Pacote: de TIRO_ESPERA em TIRO_ESPERA segundos aponta e dispara uma bolinha ciano no zumbi
##     mais perto que ele enxerga (até TIRO_ALCANCE m); tira TIRO_FRACAO da vida de um zumbi comum
##     da onda (acompanha a curva de vida da Horda).
##   - PING!: quando 2 ou mais zumbis chegam perto do jogador (PULSO_PERTO m), levanta os braços e
##     solta um anel ciano: quem estiver até PULSO_RAIO m dele leva dano e fica tonto PULSO_TONTO s.
##     Espera PULSO_ESPERA s até o próximo. Chefes levam dano, mas não ficam tontos.
## Abate do Ping não dá pontos (a economia fica no jogador).
const TIRO_ESPERA := 0.9
const TIRO_ALCANCE := 14.0
const TIRO_FRACAO := 0.3
const TIRO_VEL := 24.0
const PULSO_ESPERA := 8.0
const PULSO_PERTO := 3.5
const PULSO_RAIO := 6.5
const PULSO_FRACAO := 0.2
const PULSO_TONTO := 1.6
const COR_PING := Color("#7FF0FF")

var horda: Horda
var tiros_dados := 0
var pulsos_dados := 0
var _t_tiro := 0.6
var _t_pulso := 2.0
var _braco := 0.0
var _bracos_cima := 0.0
var _alvo: Zumbi
var _tiros: Array = []  # {"no", "alvo", "dano"}
var _tontos: Dictionary = {}  # Zumbi -> segundos
static var _malha_tiro: SphereMesh
static var _mat_tiro: StandardMaterial3D


func _lutar(delta: float) -> void:
	if horda == null or horda.pausada:
		return
	_mover_tiros(delta)
	for z in _tontos.keys():
		_tontos[z] -= delta
		if not is_instance_valid(z) or z.morto:
			_tontos.erase(z)
		elif _tontos[z] <= 0.0:
			z.ritmo = 1.0
			_tontos.erase(z)
	if is_instance_valid(_alvo) and _braco > 0.2:
		_virar_para(_alvo.global_position, delta * 14.0)
	_t_tiro -= delta
	if _t_tiro <= 0.0:
		_t_tiro = 0.25
		var z := _mais_perto()
		if z:
			_atirar(z)
			_t_tiro = TIRO_ESPERA
	_t_pulso -= delta
	if _t_pulso <= 0.0:
		_t_pulso = 0.4
		var perto := 0
		for z in horda.vivos:
			if is_instance_valid(z) and not z.morto and z.global_position.distance_to(jogador.global_position) < PULSO_PERTO:
				perto += 1
		if perto >= 2:
			_pulso()
			_t_pulso = PULSO_ESPERA


func _dano_base() -> float:
	return Horda.vida_onda(maxi(horda.onda, 1))


func _peito() -> Vector3:
	return global_position + Vector3.UP * 0.75 * ALTURA


func _mais_perto() -> Zumbi:
	var melhor: Zumbi = null
	var melhor_d := TIRO_ALCANCE
	var olho := _peito()
	var espaco := get_world_3d().direct_space_state
	for z in horda.vivos:
		if not is_instance_valid(z) or z.morto or z.escudo or z._nascendo > 0.6:
			continue
		var d := olho.distance_to(z.centro())
		if d >= melhor_d:
			continue
		var q := PhysicsRayQueryParameters3D.create(olho, z.centro(), 1)
		if not espaco.intersect_ray(q).is_empty():
			continue  # parede no meio
		melhor = z
		melhor_d = d
	return melhor


func _atirar(z: Zumbi) -> void:
	_alvo = z
	_braco = 1.0
	tiros_dados += 1
	if _malha_tiro == null:
		_malha_tiro = SphereMesh.new()
		_malha_tiro.radius = 0.14
		_malha_tiro.height = 0.28
		_malha_tiro.radial_segments = 8
		_malha_tiro.rings = 4
		_mat_tiro = StandardMaterial3D.new()
		_mat_tiro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_tiro.albedo_color = COR_PING
	var no := MeshInstance3D.new()
	no.mesh = _malha_tiro
	no.material_override = _mat_tiro
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(no)
	var dir := (z.centro() - _peito()).normalized()
	no.global_position = _peito() + Vector3.UP * 0.25 + dir * 0.45
	_tiros.append({"no": no, "alvo": z, "dano": _dano_base() * TIRO_FRACAO})
	_som("ping_tiro")


func _mover_tiros(delta: float) -> void:
	for k in range(_tiros.size() - 1, -1, -1):
		var t: Dictionary = _tiros[k]
		var no: MeshInstance3D = t["no"]
		var z: Variant = t["alvo"]  # sem tipo: a criatura pode ter sumido da cena (começo de luta de chefe, queda do jogador)
		if not is_instance_valid(z) or z.morto:
			no.queue_free()
			_tiros.remove_at(k)
			continue
		var para: Vector3 = z.centro() - no.global_position
		var passo := TIRO_VEL * delta
		if para.length() <= passo + 0.2:
			z.levar_dano(float(t["dano"]))
			no.queue_free()
			_tiros.remove_at(k)
		else:
			no.global_position += para.normalized() * passo


func _pulso() -> void:
	_bracos_cima = 1.0
	pulsos_dados += 1
	_som("pulso", 1.5)
	var centro := global_position
	var dano := _dano_base() * PULSO_FRACAO
	var lista: Array[Zumbi] = horda.vivos.duplicate()
	for z in lista:
		if not is_instance_valid(z) or z.morto or z.na_equipe():
			continue
		var p: Vector3 = z.global_position
		if Vector2(p.x - centro.x, p.z - centro.z).length() > PULSO_RAIO:
			continue
		if not z.has_node("Chefe"):
			z.ritmo = 0.0
			_tontos[z] = PULSO_TONTO
		z.levar_dano(dano)
	# anel ciano crescendo no chão
	var anel := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.8
	tor.outer_radius = 1.0
	tor.rings = 24
	tor.ring_segments = 4
	anel.mesh = tor
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = COR_PING
	anel.material_override = m
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(anel)
	anel.global_position = centro + Vector3.UP * 0.12
	anel.scale = Vector3(0.6, 1.0, 0.6)
	var tw := anel.create_tween().set_parallel(true)
	tw.tween_property(anel, "scale", Vector3(PULSO_RAIO, 1.0, PULSO_RAIO), 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.35).set_delay(0.3)
	tw.chain().tween_callback(anel.queue_free)
	var rotulo := Label3D.new()
	rotulo.text = "PING!"
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.font_size = 72
	rotulo.outline_size = 14
	rotulo.pixel_size = 0.006
	rotulo.modulate = COR_PING
	rotulo.outline_modulate = Color("#211C2B")
	add_child(rotulo)
	rotulo.position = Vector3.UP * 2.0 * ALTURA
	var tw2 := rotulo.create_tween()
	tw2.tween_property(rotulo, "position:y", rotulo.position.y + 0.6, 0.9)
	tw2.parallel().tween_property(rotulo, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw2.tween_callback(rotulo.queue_free)


func _som(nome: String, tom: float = 1.0) -> void:
	var s := SonsCenas.de(self)
	if s:
		s.tocar(nome, tom)


func _exit_tree() -> void:
	for t in _tiros:
		if is_instance_valid(t["no"]):
			t["no"].queue_free()
	_tiros.clear()
	for z in _tontos:
		if is_instance_valid(z):
			z.ritmo = 1.0
	_tontos.clear()
