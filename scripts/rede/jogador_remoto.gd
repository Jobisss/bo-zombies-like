class_name JogadorRemoto
extends CharacterBody3D
## Outro jogador da sala, visto daqui: o personagem dele andando, mirando e atirando, com o nome em
## cima. Não esbarra em ninguém (dois amigos passam na mesma porta) e tiro de amigo não pega. No PC
## do dono é também o alvo das criaturas.

const SUAVE := 14.0
const PULA := 4.0  # m: mais longe que isto é teletransporte, não anda até lá
const CORES := [Color("#F7D154"), Color("#7FE0B4"), Color("#F27BAE"), Color("#B79AE6")]
const TEMPO_TRACO := 0.05

var id := 0
var nome := ""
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
var _loja: Loja
var _alvo_pos := Vector3.ZERO
var _alvo_giro := 0.0
var _vel := Vector3.ZERO
var _placa: Label3D
var _socorro: Label3D
var _som: AudioStreamPlayer3D
var _clarao: MeshInstance3D
var _traco: MeshInstance3D
var _t_tiro := 0.0
var _t_luz := 0.0


func montar(p_id: int, ficha: Dictionary, vaga: int, loja: Loja) -> void:
	id = p_id
	nome = String(ficha["nome"])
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
	_som = AudioStreamPlayer3D.new()
	_som.unit_size = 6.0
	_som.max_distance = 60.0
	_som.max_polyphony = 4
	add_child(_som)
	_clarao = _brilho(Vector3(0.16, 0.16, 0.16), Color("#FFF3C4"))
	_traco = _brilho(Vector3(0.018, 0.018, 1.0), Color("#FFE58A"))
	_traco.top_level = true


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
			avatar.pose = AvatarPessoa.Pose.MORTO
	_socorro.visible = estado == HordaRede.Estado.CAIDO
	_placa.visible = estado != HordaRede.Estado.MORTO
	if e["arma"] != arma:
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
	avatar.por_arma(modelo, caixa, caixa.size.z < 0.42)
	var caminho := "res://dados/sons/%s.wav" % String(a["som"])
	_som.stream = load(caminho) if ResourceLoader.exists(caminho) else null


## Ele atirou (ou deu um golpe): tranco, som e, com arma de fogo, clarão e traço até onde a mira bate.
func atirar(com_traco: bool) -> void:
	avatar.coice()
	if _som.stream:
		_som.pitch_scale = randf_range(0.95, 1.05)
		_som.play()
	if not com_traco or not visible:
		return
	_t_tiro = TEMPO_TRACO
	var de := avatar.cano()
	var olho := global_position + Vector3(0, 1.6, 0)
	var dir := Basis.from_euler(Vector3(avatar.mira, _alvo_giro, 0)) * Vector3.FORWARD
	var q := PhysicsRayQueryParameters3D.create(olho, olho + dir * 45.0, 1 | Zumbi.CAMADA)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var ate: Vector3 = r["position"] if not r.is_empty() else olho + dir * 45.0
	_clarao.global_position = de
	_clarao.rotation = Vector3(randf(), randf(), randf()) * TAU
	_clarao.visible = true
	if de.distance_to(ate) > 1.0:
		var cima := Vector3.RIGHT if absf(dir.y) > 0.98 else Vector3.UP
		_traco.global_transform = Transform3D(Basis.looking_at(ate - de, cima).scaled_local(Vector3(1, 1, de.distance_to(ate))), (de + ate) * 0.5)
		_traco.visible = true


func _process(delta: float) -> void:
	if _t_tiro > 0.0:
		_t_tiro -= delta
		if _t_tiro <= 0.0:
			_clarao.visible = false
			_traco.visible = false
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
