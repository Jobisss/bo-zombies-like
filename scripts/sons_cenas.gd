class_name SonsCenas
extends Node
## Sons das cenas de conversa (dados/sons/cenas, feitos por ferramentas/gerar_sons_cenas.py).
##   - Voz: sílabas curtas enquanto a fala aparece; o tom de cada um é "voz" no personagens.json.
##   - Ambiente do escritório em repetição, servidores perto dos racks, teclado dos colegas (3D).
##   - Passos do jogador e de quem anda, cadeira, porta, chave, Matrix, acordar, luz branca, gato.
## Ajuste de volume: VOLUME (dB).

const PASTA := "res://dados/sons/cenas"
const VOLUME := {
	"ambiente_escritorio": -24.0, "servidores": -8.0, "teclado": -9.0, "matrix": -13.0, "voz": -13.0,
	"passo": -14.0, "passo_npc": -4.0, "cadeira": -6.0, "passar": -12.0, "escolher": -8.0, "confirmar": -14.0,
	"porta_abre": -4.0, "porta_trancada": -6.0, "chave": -5.0, "glitch": -12.0, "luz_branca": -8.0,
	"acordar": -8.0, "miau": -9.0, "ronronar": -7.0, "ding": -6.0,
	# térreo expandido (ferramentas/gerar_sons_terreo.py)
	"amb_interno": -26.0, "amb_externo": -20.0, "gerador_liga": -6.0, "gerador": -10.0, "cafe": -8.0,
	"perk": -9.0, "retransmissor": -8.0, "pulso_aviso": -10.0, "pulso": -5.0, "pisada": -4.0,
	"portao_enrolar": -7.0, "ping_tiro": -14.0,
}
const METROS_POR_PASSO := 1.9
const LETRAS_POR_SILABA := 3

var jogador: Jogador
var cenas: Cenas
var _streams := {}
var _soltos: Array[AudioStreamPlayer] = []
var _k := 0
var _voz: AudioStreamPlayer
var _matrix: AudioStreamPlayer
var _andou := 0.0
var _antes := Vector3.INF
var _letras := 0
var _passo := 0


## O tocador de sons do mapa aberto (ou null), para quem não tem o Cenas na mão.
static func de(no: Node) -> SonsCenas:
	if no == null or not no.is_inside_tree():
		return null
	return no.get_tree().get_first_node_in_group("sons_cenas") as SonsCenas


func ligar(c: Construtor, j: Jogador, ce: Cenas) -> void:
	add_to_group("sons_cenas")
	jogador = j
	cenas = ce
	for k in 6:
		var s := AudioStreamPlayer.new()
		s.bus = Opcoes.EFEITOS
		add_child(s)
		_soltos.append(s)
	_voz = AudioStreamPlayer.new()
	_voz.bus = Opcoes.EFEITOS
	add_child(_voz)
	_matrix = AudioStreamPlayer.new()
	_matrix.bus = Opcoes.EFEITOS
	_matrix.stream = _som("matrix", true)
	_matrix.volume_db = VOLUME["matrix"]
	add_child(_matrix)
	if c.modo_cena:
		var amb := AudioStreamPlayer.new()
		amb.bus = Opcoes.EFEITOS
		amb.stream = _som("ambiente_escritorio", true)
		amb.volume_db = VOLUME["ambiente_escritorio"]
		add_child(amb)
		amb.play()
		_ligar_servidores(c)
	var d := ce.dialogo
	d.fala_comecou.connect(_fala_comecou)
	d.letra.connect(_letra)
	d.passou.connect(func() -> void: tocar("passar"))
	d.escolheu.connect(func() -> void: tocar("escolher"))
	d.confirmou.connect(func() -> void: tocar("confirmar"))
	ce.cena_comecou.connect(_cena_comecou)
	ce.cena_acabou.connect(func(_id: String) -> void: _matrix.stop())


## Um som só por grupo de racks (os que estão a menos de 6 m um do outro).
func _ligar_servidores(c: Construtor) -> void:
	var grupos: Array = []
	for i in c.pecas.size():
		if not String(c.pecas[i]["id"]).begins_with("rack_servidor"):
			continue
		var p := c._nos[i].global_position + Vector3.UP
		var achou := false
		for g in grupos:
			if (g["p"] as Vector3).distance_to(p) < 6.0:
				g["p"] = ((g["p"] as Vector3) * g["n"] + p) / (g["n"] + 1)
				g["n"] += 1
				achou = true
				break
		if not achou:
			grupos.append({"p": p, "n": 1})
	for g in grupos:
		var s := criar_3d("servidores", 9.0, true)
		add_child(s)
		s.global_position = g["p"]
		s.play()


## Tocador preso a um lugar (quem chama põe na árvore). alcance em metros.
func criar_3d(nome: String, alcance: float, repete: bool = false) -> AudioStreamPlayer3D:
	var s := AudioStreamPlayer3D.new()
	s.bus = Opcoes.EFEITOS
	s.stream = _som(nome, repete)
	s.volume_db = VOLUME.get(nome, -8.0)
	s.unit_size = 2.0
	s.max_distance = alcance
	s.attenuation_filter_cutoff_hz = 20500.0  # sem filtro: mais leve
	return s


func tocar(nome: String, tom: float = 1.0) -> void:
	var st := _som(nome)
	if st == null or _soltos.is_empty():
		return
	var s := _soltos[_k]
	_k = (_k + 1) % _soltos.size()
	s.stream = st
	s.pitch_scale = tom
	s.volume_db = VOLUME.get(nome, -8.0)
	s.play()


## Um dos quatro passos, sem repetir o anterior.
func proximo_passo() -> AudioStream:
	_passo = (_passo + 1 + randi() % 3) % 4
	return _som("passo_%d" % (_passo + 1))


func _som(nome: String, repete: bool = false) -> AudioStream:
	if not _streams.has(nome):
		var caminho := "%s/%s.ogg" % [PASTA, nome]
		_streams[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
		if _streams[nome] == null:
			push_warning("Falta o som %s" % caminho)
	var st: AudioStream = _streams[nome]
	if repete and st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	return st


func _cena_comecou(_id: String) -> void:
	var ef: Array = cenas._cena.get("efeitos", [])
	if ef.has("matrix") and not _matrix.playing:
		tocar("glitch")
		_matrix.play()
	if ef.has("acordar"):
		tocar("acordar")


func _fala_comecou(f: Dictionary) -> void:
	_letras = 0
	if String(f.get("som", "")) != "":
		tocar(String(f["som"]))
	elif Cenas.chave_de(String(f.get("nome", ""))) == "gato" and String(f["texto"]).to_lower().contains("miau"):
		tocar("miau", randf_range(0.95, 1.1))


## Uma sílaba a cada LETRAS_POR_SILABA letras; narração não tem voz.
func _letra(f: Dictionary, letra: String) -> void:
	if String(f.get("nome", "")) == "" or letra in [" ", ".", ",", "!", "?"]:
		return
	_letras += 1
	if _letras % LETRAS_POR_SILABA != 1:
		return
	_voz.stream = _som("voz_%d" % (1 + letra.unicode_at(0) % 3))
	_voz.pitch_scale = float(f.get("voz", 1.0)) * randf_range(0.94, 1.06)
	_voz.volume_db = VOLUME["voz"]
	_voz.play()


func _process(_delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	var p := jogador.global_position
	if _antes != Vector3.INF and jogador.is_on_floor() and not jogador.voando:
		var d := Vector2(p.x - _antes.x, p.z - _antes.z).length()
		if d < 1.0:  # mais que isso é teletransporte
			_andou += d
		if _andou >= METROS_POR_PASSO * (0.7 if jogador.agachado else 1.0):
			_andou = 0.0
			var s := _soltos[_k]
			_k = (_k + 1) % _soltos.size()
			s.stream = proximo_passo()
			s.pitch_scale = randf_range(0.93, 1.07)
			s.volume_db = VOLUME["passo"] - (7.0 if jogador.agachado else 0.0)
			s.play()
	_antes = p
