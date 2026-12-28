class_name Rede
extends Node
## Sala do multiplayer: quem está nela, o personagem de cada um, quem está pronto e o começo da
## partida. Fica em /root/Rede (Rede.pegar), fora das cenas, para sobreviver à troca menu -> jogo.
## Duas formas de ligar, as duas com o dono da sala mandando (id 1):
##   - internet: código da sala, pelo servidor de salas (ParSalas);
##   - rede local: direto entre os PCs (ENet), achados sozinhos na rede (ProcuraLocal) ou pelo IP.
## Durante o jogo quem conversa é a Partida (filha deste nó, mesmo caminho em todos os PCs).

signal sala_mudou
signal erro(texto: String)
## A sala acabou (o dono saiu, a conexão caiu, fui tirado). texto vazio = eu mesmo saí.
signal fechou(texto: String)
signal comecou
## O dono criou a sala (já tem código) ou eu entrei nela.
signal entrei

const VERSAO := 19  # 3: o tipo RAMAL; 4: os golpes do telefone dele; 5: ele mira num ponto do chão; 6: o Curto e seu escudo; 7: o bote dele; 8: o escudo só cai com ele; 9: ele corre em zigue-zague e agarra na cara; 10: escudo, cura e cópias do Nó Fantasma. 11: gosma do Gotejador; 13: Sargento Rebote (12: a mistura feita no PC). 14: criaturas plugadas pelo Chicote. 15: escorregão no café. 16: efeitos do rato. 17: tiro da Latência Zero que atravessa parede. 18: Corte Real da Fibra Laser. 19: bolas mais fracas do Gotejador, com o dano contado em cada PC.
const MAX_JOGADORES := 4
const PORTA := 24680
const TAM_NOME := 14
const TEMPO_LIGAR := 12.0
## Montar o mapa trava o jogo por vários segundos (mais num PC fraco): sem esta folga o ENet acha que
## a pessoa caiu. Quem cai de verdade durante a partida é a Partida que percebe (SILENCIO).
const FOLGA_ENET := 90000
const ARQUIVO := "res://dados/rede.json"
const OPCOES := "user://opcoes.cfg"
const LETRAS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
## Só as pessoas do mundo normal (nada de criatura, chefe, Ping ou Pong). "Você" ainda não tem modelo.
const PERSONAGENS := ["bia", "joao", "coronel", "gustavo", "salgadinho", "gabi", "renatinho", "fabiano"]
const NOMES := {"bia": "Bia", "joao": "João", "coronel": "Coronel", "gustavo": "Gustavo",
	"salgadinho": "Salgadinho", "gabi": "Gabi", "renatinho": "Renatinho", "fabiano": "Fabiano"}
const ERROS := {
	"nao_achei": "Não achei sala com esse código.",
	"cheia": "Essa sala já está cheia (máximo 4).",
	"comecou": "Essa partida já começou.",
	"versao": "Os jogos estão em versões diferentes. Atualizem para a mesma versão.",
	"lotado": "O servidor de salas está lotado agora. Tente daqui a pouco.",
	"sem_servidor": "Não consegui falar com o servidor de salas. Confira a internet.",
	"dono_saiu": "O dono da sala saiu.",
	"caiu": "A conexão com a sala caiu.",
	"sem_resposta": "O PC do dono da sala não respondeu.",
	"porta": "Não consegui abrir a sala na rede local (a porta %d já está em uso)." % PORTA,
	"sem_endereco": "O servidor de salas ainda não foi configurado. Use a rede local por enquanto.",
}

## id -> {nome, pers, pronto, carregou}
var jogadores := {}
var codigo := ""
var local := false
var em_partida := false
var partida: Partida
var procura: ProcuraLocal
## Testes locais usam outra porta e não anunciam a sala na rede do jogador.
var porta_teste := 0
var _meu_nome := ""
var _par: MultiplayerPeer
var _ligando := 0.0
var _saindo := false


static func pegar(arvore: SceneTree) -> Rede:
	var r := arvore.root.get_node_or_null("Rede") as Rede
	if r == null:
		r = Rede.new()
		r.name = "Rede"
		arvore.root.add_child(r)
	return r


## A partida multiplayer que está rolando (null = história, estande, montador...).
static func partida_de(no: Node) -> Partida:
	var r := no.get_tree().root.get_node_or_null("Rede") as Rede
	return r.partida if r and is_instance_valid(r.partida) else null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	procura = ProcuraLocal.new()
	procura.name = "Procura"
	add_child(procura)
	multiplayer.peer_connected.connect(_ao_ligar)
	multiplayer.peer_disconnected.connect(_ao_desligar)
	multiplayer.connected_to_server.connect(_ao_entrar)
	multiplayer.connection_failed.connect(func() -> void: cair("sem_resposta"))
	multiplayer.server_disconnected.connect(func() -> void: cair("dono_saiu"))


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_WM_CLOSE_REQUEST:
		sair()


func _process(delta: float) -> void:
	if _ligando > 0.0:
		_ligando -= delta
		if _ligando <= 0.0:
			cair("sem_resposta")


# ------------------------------------------------------------------ criar, entrar e sair
## Endereço do servidor de salas: dados/rede.json; [rede] servidor em user://opcoes.cfg passa na frente.
static func endereco() -> String:
	var amb := OS.get_environment("ONDA_SERVIDOR")
	if amb != "":
		return amb
	var cfg := ConfigFile.new()
	cfg.load(OPCOES)
	var meu := String(cfg.get_value("rede", "servidor", ""))
	if meu != "":
		return meu
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO)) if FileAccess.file_exists(ARQUIVO) else null
	return String((d as Dictionary).get("servidor", "")) if d is Dictionary else ""


func na_sala() -> bool:
	return jogadores.has(meu_id())


func sou_dono() -> bool:
	return _ligado() and multiplayer.is_server()


func meu_id() -> int:
	return multiplayer.get_unique_id() if _ligado() else 0


func _ligado() -> bool:
	return _par != null and _par.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func criar(nome: String, na_rede_local: bool) -> void:
	sair()
	_meu_nome = _limpar_nome(nome)
	local = na_rede_local
	if local:
		var enet := ENetMultiplayerPeer.new()
		if porta_teste:
			enet.set_bind_ip("127.0.0.1")
		if enet.create_server(porta_teste if porta_teste else PORTA, MAX_JOGADORES - 1) != OK:
			erro.emit(ERROS["porta"])
			return
		_usar(enet)
		codigo = _codigo_novo()
		_sala_pronta()
		return
	var url := endereco()
	if url == "":
		erro.emit(ERROS["sem_endereco"])
		return
	var par := _par_salas()
	par.sala_criada.connect(func(c: String) -> void:
		codigo = c
		_sala_pronta())
	if par.ligar(url) != OK:
		erro.emit(ERROS["sem_servidor"])
		return
	_usar(par)


## destino: código da sala, ou o IP de um PC da rede local. Sala da rede local também entra pelo
## código, se ela já apareceu na procura.
func entrar(nome: String, destino: String) -> void:
	sair()
	_meu_nome = _limpar_nome(nome)
	destino = destino.strip_edges().to_upper()
	var ip := destino if destino.is_valid_ip_address() else procura.ip_do_codigo(destino)
	if ip != "":
		local = true
		var enet := ENetMultiplayerPeer.new()
		if enet.create_client(ip, porta_teste if porta_teste else PORTA) != OK:
			erro.emit(ERROS["sem_resposta"])
			return
		_ligando = TEMPO_LIGAR
		_usar(enet)
		return
	local = false
	if destino.length() != 5:
		erro.emit(ERROS["nao_achei"])
		return
	var url := endereco()
	if url == "":
		erro.emit(ERROS["nao_achei"] + " " + ERROS["sem_endereco"])
		return
	codigo = destino
	var par := _par_salas()
	if par.ligar(url, destino) != OK:
		erro.emit(ERROS["sem_servidor"])
		return
	_usar(par)


func sair() -> void:
	if _par != null:
		_fechar("")


func _par_salas() -> ParSalas:
	var par := ParSalas.new()
	par.falhou.connect(func(motivo: String) -> void: cair.call_deferred(motivo))
	return par


func _usar(par: MultiplayerPeer) -> void:
	_par = par
	_saindo = false
	multiplayer.multiplayer_peer = par


func cair(motivo: String) -> void:
	if _par == null or _saindo:
		return
	_fechar(ERROS.get(motivo, ERROS["caiu"]))


func _fechar(texto: String) -> void:
	_saindo = true
	_ligando = 0.0
	var estava := not jogadores.is_empty()
	var jogando := em_partida
	procura.parar_de_anunciar()
	var par := _par
	_par = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	par.close()
	jogadores.clear()
	codigo = ""
	em_partida = false
	_soltar_partida()
	if texto != "" and not estava:
		erro.emit(texto)
	else:
		fechou.emit(texto)
	if jogando:
		ModoJogo.recado = texto
		ModoJogo.voltar_ao_menu(get_tree())


func _soltar_partida() -> void:
	if is_instance_valid(partida):
		partida.name = "PartidaVelha"
		partida.queue_free()
	partida = null


static func _codigo_novo() -> String:
	var c := ""
	for k in 5:
		c += LETRAS[randi() % LETRAS.length()]
	return c


static func _limpar_nome(nome: String) -> String:
	var limpo := ""
	for letra in nome.strip_edges():
		if letra.unicode_at(0) >= 32:
			limpo += letra
	return limpo.left(TAM_NOME).strip_edges() if limpo.strip_edges() != "" else "Jogador"


## Muda quando muda alguma coisa que os PCs precisam ter igual (mapa ou armas).
static func assinatura() -> String:
	var mapa := FileAccess.get_file_as_string("res://mapas/%s.json" % ModoJogo.MAPA_ENDLESS)
	var armas := FileAccess.get_file_as_string("res://dados/armas.json")
	# o git do Windows troca o fim de linha: não conta como diferença
	return "%d-%s" % [VERSAO, (mapa + armas).replace("\r", "").md5_text().left(12)]


# ------------------------------------------------------------------ a sala (o dono decide)
func _sala_pronta() -> void:
	jogadores = {1: _ficha(_meu_nome, PERSONAGENS[0])}
	if local and not porta_teste:
		procura.anunciar(codigo, _meu_nome)
	entrei.emit()
	_espalhar()


static func _ficha(nome: String, pers: String) -> Dictionary:
	return {"nome": nome, "pers": pers, "pronto": false, "carregou": false}


func _ao_ligar(id: int) -> void:
	if _par is ENetMultiplayerPeer and (id == 1 or sou_dono()):
		var ligacao := (_par as ENetMultiplayerPeer).get_peer(id)
		if ligacao:
			ligacao.set_timeout(0, FOLGA_ENET, FOLGA_ENET)
	if sou_dono() and (em_partida or jogadores.size() >= MAX_JOGADORES):
		_recusar(id, "comecou" if em_partida else "cheia")


func _ao_entrar() -> void:
	_ligando = 0.0
	_apresentar.rpc_id(1, assinatura(), _meu_nome)


func _recusar(id: int, motivo: String) -> void:
	_recusado.rpc_id(id, motivo)
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if sou_dono() and id in multiplayer.get_peers() and not jogadores.has(id):
			multiplayer.multiplayer_peer.disconnect_peer(id))


func _ao_desligar(id: int) -> void:
	if not sou_dono():
		return
	if not jogadores.has(id):
		return
	var nome: String = jogadores[id]["nome"]
	jogadores.erase(id)
	if is_instance_valid(partida):
		partida.jogador_saiu(id, nome)
	_espalhar()


func _livre(pers: String, menos := 0) -> bool:
	for id: int in jogadores:
		if id != menos and jogadores[id]["pers"] == pers:
			return false
	return true


func _espalhar() -> void:
	if not sou_dono():
		return
	_sala.rpc(codigo, jogadores)
	if local:
		procura.quantos = jogadores.size()
	sala_mudou.emit()


## Troco de personagem ou digo se estou pronto.
func pedir(pers: String, pronto: bool) -> void:
	if sou_dono():
		_atender(1, pers, pronto)
	elif na_sala():
		_pedido.rpc_id(1, pers, pronto)


func _atender(id: int, pers: String, pronto: bool) -> void:
	if not jogadores.has(id) or em_partida:
		return
	if pers in PERSONAGENS and _livre(pers, id):
		jogadores[id]["pers"] = pers
	jogadores[id]["pronto"] = pronto
	_espalhar()


## Todos os convidados disseram que estão prontos? (o dono só aperta Começar)
func pode_comecar() -> bool:
	if not sou_dono() or em_partida:
		return false
	for id: int in jogadores:
		if id != 1 and not jogadores[id]["pronto"]:
			return false
	return true


func comecar() -> void:
	if not pode_comecar():
		return
	_trancar(true)
	_comecar.rpc()


## Fim de jogo: todos de volta para a sala.
func voltar_para_sala() -> void:
	if sou_dono():
		_voltar.rpc()


func _trancar(sim: bool) -> void:
	if _par is ParSalas:
		(_par as ParSalas).trancar(sim)
	else:
		procura.aberta = not sim


# ------------------------------------------------------------------ mensagens
@rpc("any_peer", "call_remote", "reliable")
func _apresentar(assina: String, nome: String) -> void:
	if not sou_dono():
		return
	var id := multiplayer.get_remote_sender_id()
	if jogadores.has(id):
		return
	if em_partida:
		_recusar(id, "comecou")
	elif jogadores.size() >= MAX_JOGADORES:
		_recusar(id, "cheia")
	elif assina != assinatura():
		_recusar(id, "versao")
	else:
		for p: String in PERSONAGENS:
			if _livre(p):
				jogadores[id] = _ficha(_limpar_nome(nome), p)
				break
		_espalhar()


@rpc("authority", "call_remote", "reliable")
func _recusado(motivo: String) -> void:
	cair(motivo)


@rpc("authority", "call_remote", "reliable")
func _sala(cod: String, lista: Dictionary) -> void:
	var novo := not na_sala()
	codigo = cod
	jogadores = lista
	if novo and na_sala():
		entrei.emit()
	sala_mudou.emit()


@rpc("any_peer", "call_remote", "reliable")
func _pedido(pers: String, pronto: bool) -> void:
	if sou_dono():
		_atender(multiplayer.get_remote_sender_id(), pers, pronto)


@rpc("authority", "call_local", "reliable")
func _comecar() -> void:
	if not na_sala():
		return
	em_partida = true
	for id: int in jogadores:
		jogadores[id]["carregou"] = false
	_soltar_partida()
	partida = Partida.new()
	partida.name = "Partida"
	partida.rede = self
	add_child(partida)
	comecou.emit()
	ModoJogo.abrir(get_tree(), ModoJogo.ENDLESS)


@rpc("authority", "call_local", "reliable")
func _voltar() -> void:
	em_partida = false
	for id: int in jogadores:
		jogadores[id]["pronto"] = false
	_soltar_partida()
	if sou_dono():
		_trancar(false)
	ModoJogo.voltar_ao_menu(get_tree())
