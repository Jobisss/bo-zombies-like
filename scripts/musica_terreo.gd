class_name MusicaTerreo
extends Node
## Músicas do térreo expandido (feitas pelo Jobiss, em dados/musicas; .ogg tirado dos .mp3 dele):
##   - entre_ondas_1 / entre_ondas_2: antes da 1ª onda e na pausa entre ondas (alterna as duas);
##   - estase: com a onda correndo, segurando o gerador e na luta do Encarregado;
##   - no_fantasma: na luta do Nó Fantasma;
##   - fuga: esperando o elevador e na vitória.
## Troca com fade (TROCA s) e baixa o volume durante as conversas. Todas tocam em laço.
## DESLIGADA por enquanto (pedido do Jobiss, 2026-12-23): a lógica continua escolhendo a faixa,
## mas nada toca. Para religar, troque LIGADA para true. Os .ogg seguem em dados/musicas.

const PASTA := "res://dados/musicas"
## Liga/desliga todas as músicas do jogo (térreo e endless). Efeitos sonoros não dependem disso.
const LIGADA := false
const TROCA := 2.0
const VOLUME := -9.0
const VOLUME_CONVERSA := -17.0
const SILENCIO := -60.0

var missao: Missao
## Faixa que está tocando agora ("" = nenhuma).
var atual := ""
var _tocadores: Array[AudioStreamPlayer] = []
var _vez := 0  # qual tocador está na frente
var _t := 0.0
var _entre := 1  # qual "entre ondas" vem
var _era_onda := false
static var _cache := {}


func ligar(m: Missao) -> void:
	missao = m
	for k in 2:
		var p := AudioStreamPlayer.new()
		p.bus = Opcoes.MUSICA
		p.volume_db = SILENCIO
		add_child(p)
		_tocadores.append(p)


static func faixa(nome: String) -> AudioStream:
	if _cache.has(nome):
		return _cache[nome]
	var caminho := "%s/%s.ogg" % [PASTA, nome]
	var s: AudioStream = load(caminho) if ResourceLoader.exists(caminho) else null
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_cache[nome] = s
	return s


## Qual faixa combina com o momento.
func escolher() -> String:
	var m := missao
	var h := m.horda
	if m.vitoria or m.fase == "fuga":
		return "fuga"
	if m.fase == "no_fantasma" and m.em_luta:
		return "no_fantasma"
	if m.fase == "encarregado" and m.em_luta:
		return "estase"
	if m.fase == "defesa":
		return "estase"
	var onda := h.ligada and not h.esperando_inicio and h.onda > 0 and (h.faltam > 0 or not h.vivos.is_empty())
	if onda:
		_era_onda = true
		return "estase"
	if _era_onda:
		# a onda acabou: a próxima pausa usa a outra versão do "entre ondas"
		_era_onda = false
		_entre = 2 if _entre == 1 else 1
	return "entre_ondas_%d" % _entre


func _process(delta: float) -> void:
	if missao == null or _tocadores.is_empty():
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		var quer := escolher()
		if quer != atual:
			_trocar(quer)
	var alvo := VOLUME_CONVERSA if missao.horda.pausada else VOLUME
	for i in _tocadores.size():
		var p := _tocadores[i]
		var meta := alvo if i == _vez and atual != "" else SILENCIO
		p.volume_db = move_toward(p.volume_db, meta, delta * (SILENCIO * -1.0) / TROCA)
		if i != _vez and p.playing and p.volume_db <= SILENCIO + 0.5:
			p.stop()


func _trocar(nome: String) -> void:
	var s := faixa(nome)
	atual = nome if s != null else ""
	if s == null or not LIGADA:
		return
	_vez = 1 - _vez
	var p := _tocadores[_vez]
	p.stream = s
	p.volume_db = SILENCIO
	p.play()
