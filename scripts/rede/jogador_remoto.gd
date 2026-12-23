class_name JogadorRemoto
extends CharacterBody3D
## Outro jogador da sala, visto daqui: o personagem dele andando, mirando e atirando, com o nome em
## cima. Não esbarra em ninguém (dois amigos passam na mesma porta) e tiro de amigo não pega. No PC
## do dono é também o alvo das criaturas.

const SUAVE := 14.0
const PULA := 4.0  # m: mais longe que isto é teletransporte, não anda até lá
const CORES := [Color("#F7D154"), Color("#7FE0B4"), Color("#F27BAE"), Color("#B79AE6")]

var id := 0
var nome := ""
## Personagem que ele escolheu (nome do retrato e do modelo).
var pers := ""
var cor := CORES[0]
var estado := HordaRede.Estado.VIVO
var vida := 1.0
var pontos := 0
var abates := 0
var arma := -1
## Já mandou pelo menos um estado (antes disso não está em lugar nenhum).
var chegou := false
## Segundos desde o último estado que chegou dele.
var silencio := 0.0
var avatar: AvatarPessoa
var efeitos: EfeitosAmigo
var drone: DroneAmigo
## Nível do turbo da arma dele: muda o visual dela.
var turbo := 0
var _loja: Loja
var _alvo_pos := Vector3.ZERO
var _alvo_giro := 0.0
var _vel := Vector3.ZERO
var _placa: Label3D
var _socorro: Label3D
var _clarao: MeshInstance3D
var _t_tiro := 0.0
var _t_luz := 0.0


func montar(p_id: int, ficha: Dictionary, vaga: int, loja: Loja, partida: Partida) -> void:
	id = p_id
	nome = String(ficha["nome"])
	pers = String(ficha["pers"])
	cor = CORES[vaga % CORES.size()]
	_loja = loja
	name = "Jogador_%d" % id
	collision_layer = 0
	collision_mask = 0
	visible = false
	avatar = AvatarPessoa.new(String(ficha["pers"]))
	avatar.pose = AvatarPessoa.Pose.ARMADO
	add_child(avatar)
	var fonte := SystemFont.new()
	fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	fonte.font_weight = 800
	_placa = _letra(fonte, nome, 1.98, cor)
	_socorro = _letra(fonte, "AJUDA!", 1.35, Color("#FF8E97"))
	_socorro.no_depth_test = true
	_socorro.visible = false
	efeitos = EfeitosAmigo.new(self, partida, loja.atirador)
	add_child(efeitos)
	_clarao = _brilho(Vector3(0.16, 0.16, 0.16), Color("#FFF3C4"))


func _letra(fonte: Font, texto: String, altura: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font = fonte
	l.font_size = 44
	l.outline_size = 14
	l.pixel_size = 0.0032
	l.modulate = c
	l.outline_modulate = Color("#211C2B")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = altura
	l.render_priority = 20  # por cima do contorno de HQ
	l.outline_render_priority = 19
	add_child(l)
	return l


func _brilho(tam: Vector3, c: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = tam
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = c
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


func vivo() -> bool:
	return chegou and estado == HordaRede.Estado.VIVO


func caido() -> bool:
	return chegou and estado == HordaRede.Estado.CAIDO


## Chegou um estado novo deste jogador (ver Partida._mandar_estado).
func receber(e: Dictionary) -> void:
	silencio = 0.0
	_alvo_pos = e["pos"]
	_alvo_giro = e["giro"]
	_vel = e["vel"]
	avatar.mira = e["mira"]
	avatar.agachado = e["agachado"]
	avatar.no_ar = e["no_ar"]
	avatar.recarregando = e["recarregando"]
	vida = e["vida"]
	pontos = e["pontos"]
	abates = e["abates"]
	if not chegou or global_position.distance_to(_alvo_pos) > PULA:
		global_position = _alvo_pos
		rotation.y = _alvo_giro
	chegou = true
	estado = e["estado"]
	visible = true
	match estado:
		HordaRede.Estado.VIVO:
			avatar.pose = AvatarPessoa.Pose.ARMADO
		HordaRede.Estado.CAIDO:
			avatar.pose = AvatarPessoa.Pose.CAIDO
		_:
			avatar.pose = AvatarPessoa.Pose.FANTASMA
	_socorro.visible = estado == HordaRede.Estado.CAIDO
	_placa.modulate.a = 0.6 if estado == HordaRede.Estado.MORTO else 1.0
	if e["arma"] != arma or e["turbo"] != turbo:
		turbo = e["turbo"]
		_trocar_arma(e["arma"])


func _trocar_arma(i: int) -> void:
	arma = i
	if i < 0 or i >= _loja.atirador.armas.size():
		avatar.por_arma(null)
		return
	var a: Dictionary = _loja.atirador.armas[i]
	var modelo: Node3D = _loja._modelo_arma(String(a["id"]))
	var caixa := Loja._caixa_de(modelo)
	if modelo is MeshInstance3D:
		var pai := Node3D.new()
		pai.add_child(modelo)
		modelo = pai
	VisualTurbo.vestir(modelo, String(a["id"]), turbo)
	avatar.por_arma(modelo, caixa, caixa.size.z < 0.42)


func id_arma() -> String:
	return String(_loja.atirador.armas[arma]["id"]) if arma >= 0 and arma < _loja.atirador.armas.size() else ""


func pegar_drone(meu: Jogador) -> DroneAmigo:
	if drone == null:
		drone = DroneAmigo.new()
		drone.configurar(meu, Callable())
		add_child(drone)
	return drone


## Ele atirou: tranco e, com arma de fogo, clarão na ponta da arma.
func clarao(c: Color, tempo: float) -> void:
	avatar.coice()
	if tempo <= 0.0 or not visible:
		return
	_t_tiro = tempo
	_clarao.global_position = avatar.cano()
	_clarao.rotation = Vector3(randf(), randf(), randf()) * TAU
	((_clarao.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = c
	_clarao.visible = true


func _process(delta: float) -> void:
	if _t_tiro > 0.0:
		_t_tiro -= delta
		if _t_tiro <= 0.0:
			_clarao.visible = false
	if not chegou:
		return
	# segue andando na última velocidade até o próximo estado chegar
	_alvo_pos += _vel * minf(delta, 0.1)
	var k := 1.0 - exp(-SUAVE * delta)
	global_position = global_position.lerp(_alvo_pos, k)
	rotation.y = lerp_angle(rotation.y, _alvo_giro, k)
	velocity = _vel  # Interativos: abre porta andando contra ela
	var l := global_basis.inverse() * _vel
	avatar.andar = Vector2(-l.x, -l.z) if estado == HordaRede.Estado.VIVO else Vector2.ZERO
	if _socorro.visible:
		_socorro.position.y = 1.35 + absf(sin(Time.get_ticks_msec() * 0.005)) * 0.12
	_t_luz -= delta
	if _t_luz <= 0.0:
		_t_luz = 0.25
		Zumbi.aplicar_luz(avatar.material, global_position + Vector3(0, 1.0, 0))
