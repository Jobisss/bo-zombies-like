class_name GatoEndless
extends Node
## O Gato no mapa do Multiplayer Endless: fica em cima de um móvel, muda de lugar entre as ondas e
## às vezes fala com você (HudGato). Não luta, não apanha, não segura tiro nem criatura.
## Tudo é de cada PC, sem mensagem de rede: o lugar sai do número da onda e das portas abertas, que
## são iguais para todos, então os amigos veem o gato no mesmo móvel. As falas são de cada um.
## As falas ficam em dados/dialogos/gato_endless.txt.

const FALAS := "res://dados/dialogos/gato_endless.txt"
## Lugares por área: [x, z, giro, altura de onde procurar o tampo]. O gato olha para o giro (0 = +Z).
const LUGARES := {
	"Início": [[24.45, 21.0, 180.0, 1.3], [32.15, 31.4, 180.0, 1.3], [30.1, 25.6, 0.0, 1.5]],
	"Recepção": [[9.5, 17.24, 0.0, 1.6]],
	"Copa": [[5.5, 6.5, 40.0, 1.4], [5.6, 0.5, 0.0, 1.3]],
	"Estúdio": [[21.6, 0.55, 0.0, 1.3]],
	"Servidores": [[34.4, 1.75, 0.0, 1.0]],
	"Galpão": [[49.0, 18.2, 25.0, 1.1], [40.7, 13.0, 15.0, 0.9]],
	"Pátio": [[26.45, 53.5, 180.0, 2.2], [58.6, 35.2, -90.0, 1.3]],
	"Retorno": [[70.0, 47.0, 90.0, 1.1], [86.0, 47.0, -90.0, 1.1]],
}
## Segundos entre uma fala e outra: no mínimo isto, seja qual for o momento.
const SILENCIO := 28.0
## Conversa à toa, só com você perto dele.
const PERTO_CADA := Vector2(45.0, 80.0)
const RAIO_CONVERSA := 6.0
## Chance de comentar cada momento (os que não estão aqui: sempre).
const CHANCE := {"onda": 0.3, "respiro": 0.3, "porta": 0.5}
const MARCO_CADA := 10
const POUCA_VIDA := 0.35
const ESPERA_SUMIR := 10.0

var horda: Horda
var progressao: Progressao
var jogador: Jogador
var partida: Partida
var gato: GatoNpc
var hud: HudGato
## Lugares achados neste mapa: [{"area", "pos", "giro"}]
var lugares: Array = []
var atual := -1
## Quantas vezes falou (para os testes) e o último momento.
var faladas := 0
var ultimo := ""

var _falas := {}
var _sobrou := {}  # momento -> linhas que ainda não saíram
var _t := 0.0
var _t_silencio := 8.0
var _t_perto := 20.0
var _t_mudar := -1.0
var _t_apoio := 1.0
var _proximo := -1
var _fila := ""
var _t_fila := 0.0
var _avisou_vida := false
var _limpa := true
var _caidos := {}
var _voz: AudioStreamPlayer
var _vozes: Array[AudioStream] = []
var _miau: AudioStream
var _letras := 0
var _mudando := false


func ligar(p: Partida, h: Horda, prog: Progressao, j: Jogador, tela: CanvasLayer) -> void:
	partida = p
	horda = h
	progressao = prog
	jogador = j
	_falas = ler(FileAccess.get_file_as_string(FALAS))
	for nome in ["voz_1", "voz_2", "voz_3"]:
		_vozes.append(load("%s/%s.ogg" % [SonsCenas.PASTA, nome]))
	_miau = load(SonsCenas.PASTA + "/miau.ogg")
	_voz = AudioStreamPlayer.new()
	_voz.bus = Opcoes.EFEITOS
	add_child(_voz)
	hud = HudGato.new()
	hud.name = "HudGato"
	tela.add_child(hud)
	hud.letra.connect(_letra)
	horda.onda_mudou.connect(_onda)
	horda.caiu.connect(func() -> void: dizer("caiu", 1.0))
	progressao.area_liberada.connect(func(_a: String) -> void: dizer("porta", 1.5))
	gato = GatoNpc.new()
	gato.jogador = j
	gato.visible = false
	add_child(gato)


## {"momento": [[expressão, texto], ...]}
static func ler(txt: String) -> Dictionary:
	var falas := {}
	var momento := ""
	var re := RegEx.create_from_string("^Gato\\s*(?:\\[(\\w+)\\])?\\s*:\\s*(.+)$")
	for bruta in txt.split("\n"):
		var l := bruta.strip_edges()
		if l.begins_with("=="):
			momento = l.trim_prefix("==").strip_edges()
			falas[momento] = []
			continue
		var m := re.search(l)
		if m and momento != "":
			(falas[momento] as Array).append([m.get_string(1), m.get_string(2)])
	return falas


## O tampo de cada lugar sai do próprio mapa: móvel que mudou ou sumiu não deixa o gato no ar.
func achar_lugares() -> void:
	lugares.clear()
	for area: String in LUGARES:
		for l: Array in LUGARES[area]:
			var y := _tampo(Vector3(l[0], l[3], l[1]))
			if y != -INF:
				lugares.append({"area": area, "pos": Vector3(l[0], y, l[1]), "giro": deg_to_rad(l[2])})


func _tampo(de: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(de, Vector3(de.x, -0.3, de.z), 1)
	var r := jogador.get_world_3d().direct_space_state.intersect_ray(q)
	return -INF if r.is_empty() else (r["position"] as Vector3).y


## O mesmo para todos os PCs: depende só da onda e das áreas abertas. Nunca repete o de agora.
func escolher(onda: int) -> int:
	var abertos: Array[int] = []
	for i in lugares.size():
		if progressao.liberadas.has(lugares[i]["area"]):
			abertos.append(i)
	if abertos.is_empty():
		return -1
	# passo ímpar pela lista: em ondas seguidas nunca cai no mesmo
	return abertos[posmod(onda * (1 if abertos.size() < 5 else 3 if abertos.size() % 3 != 0 else 5), abertos.size())]


func _physics_process(delta: float) -> void:
	if not is_instance_valid(gato) or lugares.is_empty() or atual < 0:
		return
	_t_apoio -= delta
	if _t_apoio > 0.0 or _mudando:
		return
	_t_apoio = 1.0
	# cortaram ou levaram o móvel de baixo dele: ele cai em pé
	var p := gato.global_position
	var y := _tampo(p + Vector3.UP * 0.3)
	if y != -INF and y < p.y - 0.08:
		gato.fazer("susto")
		gato.create_tween().tween_property(gato, "position:y", y, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	if not is_instance_valid(jogador) or not is_instance_valid(horda):
		return
	if atual < 0:
		_t += delta
		if _t > 0.3 and jogador.is_inside_tree():  # espera a física do mapa
			_t = 0.0
			achar_lugares()
			atual = escolher(horda.onda)
			if atual >= 0:
				_por(atual)
		return
	gato.falando = hud.escrevendo()
	if not hud.visible:
		gato.conversando = false
		gato.expressao = ""
	_ver_mudanca(delta)
	_ver_momentos(delta)


# ------------------------------------------------------------------ lugar
func _por(i: int) -> void:
	atual = i
	gato.global_position = lugares[i]["pos"]
	gato.rotation.y = lugares[i]["giro"]
	gato.scale = Vector3.ONE
	gato.visible = true


func _ver_mudanca(delta: float) -> void:
	if _proximo < 0 or _mudando or hud.visible:
		return
	_t_mudar -= delta
	var sumido := not visto(gato.global_position) and not visto(lugares[_proximo]["pos"])
	if sumido:
		_por(_proximo)
		_proximo = -1
	elif _t_mudar <= 0.0:
		_saltar()


## Está na tela de quem joga, sem parede no meio?
func visto(p: Vector3) -> bool:
	var cam := jogador.get_viewport().get_camera_3d()
	if cam == null:
		return false
	var alvo := p + Vector3.UP * 0.4
	if cam.global_position.distance_to(alvo) > 35.0 or not cam.is_position_in_frustum(alvo):
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, alvo, 1)
	return cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Tem gente olhando: ele pula e some numa nuvenzinha.
func _saltar() -> void:
	_mudando = true
	gato.fazer("susto")
	var tw := gato.create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(gato, "position:y", gato.position.y + 0.5, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(gato, "scale", Vector3.ONE * 0.05, 0.22).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_nuvem(gato.global_position)
		_por(_proximo)
		_proximo = -1
		_mudando = false)


func _nuvem(p: Vector3) -> void:
	var n := CPUParticles3D.new()
	n.one_shot = true
	n.amount = 9
	n.lifetime = 0.5
	n.explosiveness = 1.0
	n.spread = 180.0
	n.gravity = Vector3.UP * 0.6
	n.initial_velocity_min = 0.5
	n.initial_velocity_max = 1.1
	n.damping_min = 1.5
	n.damping_max = 2.0
	var some := Curve.new()
	some.add_point(Vector2(0, 0.6))
	some.add_point(Vector2(0.3, 1.0))
	some.add_point(Vector2(1, 0.0))
	n.scale_amount_curve = some
	var bola := SphereMesh.new()
	bola.radius = 0.1
	bola.height = 0.2
	bola.radial_segments = 8
	bola.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#FFF0CF")
	bola.material = mat
	n.mesh = bola
	add_child(n)
	n.global_position = p
	n.emitting = true
	get_tree().create_timer(1.0).timeout.connect(n.queue_free)


# ------------------------------------------------------------------ falas
func _onda(n: int) -> void:
	_limpa = false
	if atual >= 0:
		var vai := escolher(n)
		if vai != atual and vai >= 0:
			_proximo = vai
			_t_mudar = ESPERA_SUMIR
	if n == 1:
		dizer("inicio", 3.0)
	elif not HordaRede.chefes_da_onda(n).is_empty():
		dizer("chefe", 3.0)
	elif n % MARCO_CADA == 0:
		dizer("marco", 3.0)
	else:
		dizer("onda", 3.0)


func _ver_momentos(delta: float) -> void:
	_t_silencio -= delta
	if _fila != "":
		_t_fila -= delta
		if _t_fila <= 0.0:
			var m := _fila
			_fila = ""
			falar(m)
	var perto := gato.visible and gato.global_position.distance_to(jogador.global_position) < RAIO_CONVERSA
	if _de_pe():
		if perto:
			_t_perto -= delta
			if _t_perto <= 0.0:
				_t_perto = 4.0
				if visto(gato.global_position) and falar("perto"):
					_t_perto = randf_range(PERTO_CADA.x, PERTO_CADA.y)
		var pouca := horda.vida_jogador < horda.vida_max * POUCA_VIDA
		if pouca and not _avisou_vida:
			_avisou_vida = true
			if randf() < 0.5 or perto:
				dizer("pouca_vida", 0.0)
		elif horda.vida_jogador > horda.vida_max * 0.8:
			_avisou_vida = false
	if horda.onda > 0 and horda.faltam <= 0 and horda.vivos.is_empty():
		if not _limpa:
			_limpa = true
			dizer("respiro", 1.5)
	elif not horda.vivos.is_empty():
		_limpa = false
	if partida:
		for id in partida.remotos:
			var caido: bool = partida.remotos[id].caido()
			if caido and not _caidos.get(id, false) and _de_pe():
				dizer("amigo_caido", 0.5)
			_caidos[id] = caido


func _de_pe() -> bool:
	return horda.vida_jogador > 0.0


## Marca um momento para comentar daqui a "espera" segundos (se der: ver falar).
func dizer(momento: String, espera: float) -> void:
	if randf() < float(CHANCE.get(momento, 1.0)) and (_fila == "" or not CHANCE.has(momento)):
		_fila = momento
		_t_fila = espera


## Fala uma linha do momento. Fica quieto (false) se falou há pouco.
func falar(momento: String) -> bool:
	if _t_silencio > 0.0 or hud.visible or (partida and partida.acabou):
		return false
	var lista: Array = _sobrou.get(momento, [])
	if lista.is_empty():
		lista = (_falas.get(momento, []) as Array).duplicate()
		lista.shuffle()
	if lista.is_empty():
		return false
	var f: Array = lista.pop_back()
	_sobrou[momento] = lista
	ultimo = momento
	faladas += 1
	_t_silencio = SILENCIO
	_letras = 0
	hud.mostrar(String(f[1]).replace("{onda}", str(horda.onda)), f[0])
	gato.conversando = true
	gato.expressao = f[0]
	_tocar(_miau, randf_range(0.95, 1.15), 0.0)
	return true


func _letra(c: String) -> void:
	if c in [" ", ".", ",", "!", "?"]:
		return
	_letras += 1
	if _letras % SonsCenas.LETRAS_POR_SILABA == 0:
		_tocar(_vozes[c.unicode_at(0) % 3], 1.9 * randf_range(0.94, 1.06), -4.0)


## Mais baixo quando ele está longe.
func _tocar(s: AudioStream, tom: float, db: float) -> void:
	var longe := clampf(gato.global_position.distance_to(jogador.global_position) / 30.0, 0.0, 1.0)
	_voz.stream = s
	_voz.pitch_scale = tom
	_voz.volume_db = float(SonsCenas.VOLUME["miau"]) + db - 9.0 * longe
	_voz.play()


func desligar() -> void:
	if is_instance_valid(hud):
		hud.queue_free()
