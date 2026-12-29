class_name AmbienteTerreo
extends Node
## Som de fundo do térreo expandido (etapa 5): zumbido de prédio dentro, vento e grilos no Pátio e
## na Arena (troca devagar quando passa a porta); o gerador do NOC engasga e pega quando a energia
## volta, e fica roncando ali perto. Sons em dados/sons/cenas (ferramentas/gerar_sons_terreo.py).

const TROCA := 1.2  # segundos para um ambiente dar lugar ao outro
const ALCANCE_GERADOR := 14.0

var missao: Missao
var sons: SonsCenas
var _dentro: AudioStreamPlayer
var _fora: AudioStreamPlayer
var _gerador: AudioStreamPlayer3D
var _mistura := 0.0  # 0 = dentro, 1 = fora
var _pos_gerador := Vector3.INF


func ligar(m: Missao) -> void:
	missao = m
	sons = m.cenas.sons if m.cenas else null
	if sons == null:
		return
	_dentro = _tocador("amb_interno")
	_fora = _tocador("amb_externo")
	for i in m.construtor.pecas.size():
		if m.construtor.pecas[i]["id"] == "gerador_noc":
			_pos_gerador = (m.construtor._nos[i] as Node3D).global_position + Vector3.UP
	if _pos_gerador != Vector3.INF:
		_gerador = sons.criar_3d("gerador", ALCANCE_GERADOR, true)
		add_child(_gerador)
		_gerador.global_position = _pos_gerador
	m.energia_mudou.connect(_energia)
	_mistura = 1.0 if fora(m.jogador.global_position) else 0.0
	_aplicar()


func _tocador(nome: String) -> AudioStreamPlayer:
	var s := AudioStreamPlayer.new()
	s.bus = Opcoes.EFEITOS
	s.stream = sons._som(nome, true)
	s.volume_db = -80.0
	add_child(s)
	s.play()
	return s


## Pátio e Arena são a céu aberto.
static func fora(p: Vector3) -> bool:
	return (p.z > 32.0 and p.x < 64.0) or (p.x > 64.0 and p.z > 12.0 and p.z < 40.0)


func _energia(ligada: bool) -> void:
	if not is_instance_valid(_gerador):
		return
	if ligada:
		var liga := sons.criar_3d("gerador_liga", ALCANCE_GERADOR + 6.0)
		add_child(liga)
		liga.global_position = _pos_gerador
		liga.play()
		liga.finished.connect(liga.queue_free)
		get_tree().create_timer(3.3).timeout.connect(func() -> void:
			if is_instance_valid(_gerador) and missao.energia:
				_gerador.play())
	else:
		_gerador.stop()


func _process(delta: float) -> void:
	if missao == null or not is_instance_valid(missao.jogador) or _dentro == null:
		return
	var alvo := 1.0 if fora(missao.jogador.global_position) else 0.0
	_mistura = move_toward(_mistura, alvo, delta / TROCA)
	_aplicar()


func _aplicar() -> void:
	var vi: float = SonsCenas.VOLUME["amb_interno"]
	var vf: float = SonsCenas.VOLUME["amb_externo"]
	_dentro.volume_db = vi + linear_to_db(maxf(1.0 - _mistura, 0.001))
	_fora.volume_db = vf + linear_to_db(maxf(_mistura, 0.001))
