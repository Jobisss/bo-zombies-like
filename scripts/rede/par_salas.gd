class_name ParSalas
extends MultiplayerPeerExtension
## Liga o multiplayer do Godot ao servidor de salas (servidor/servidor.js) por WebSocket: o dono cria
## a sala e recebe um código; os amigos entram pelo código. Todos só fazem conexão de saída, então
## não precisa abrir porta no roteador. Quem manda na partida continua sendo o dono (id 1).
## O WebSocket é sempre confiável e em ordem: o que o jogo pede como "sem garantia" chega assim também.

signal sala_criada(codigo: String)
## "nao_achei", "cheia", "comecou", "versao", "lotado", "sem_servidor", "dono_saiu", "caiu"
signal falhou(motivo: String)

const PROTOCOLO := 1
## Hospedagem de graça costuma dormir sem uso e levar perto de 1 minuto para acordar.
const TEMPO_LIGAR := 80.0
const MAX_PACOTE := 60 * 1024
## Pacote de estado (sem garantia) é descartado se a conexão já está atrasada mais que isto.
const FILA_MAX := 24 * 1024

var codigo := ""
var _ws := WebSocketPeer.new()
var _dono := false
var _pediu := false
var _id := 0
var _estado := MultiplayerPeer.CONNECTION_CONNECTING
var _limite := 0
var _para := 0
var _modo := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _canal := 0
var _recusando := false
var _chegaram: Array = []  # [[de, PackedByteArray]]
var _ligados := {}
var _falhou := false


## codigo_sala vazio = cria uma sala nova.
func ligar(url: String, codigo_sala := "") -> Error:
	_dono = codigo_sala == ""
	codigo = codigo_sala.strip_edges().to_upper()
	_ws.inbound_buffer_size = 1 << 19
	_ws.outbound_buffer_size = 1 << 19
	_limite = Time.get_ticks_msec() + int(TEMPO_LIGAR * 1000.0)
	return _ws.connect_to_url(url)


## Ninguém mais entra (a partida começou) ou volta a poder entrar.
func trancar(sim: bool) -> void:
	if _dono and _estado == CONNECTION_CONNECTED:
		_dizer({"t": "trancar", "sim": sim})


func _dizer(m: Dictionary) -> void:
	_ws.send_text(JSON.stringify(m))


func _falhar(motivo: String) -> void:
	if _falhou:
		return
	_falhou = true
	_ws.close()
	var estava := _estado == CONNECTION_CONNECTED
	_estado = CONNECTION_DISCONNECTED
	falhou.emit(motivo)
	if estava:
		for id: int in _ligados.keys():
			peer_disconnected.emit(id)
	_ligados.clear()


func _mensagem(m: Dictionary) -> void:
	match String(m.get("t", "")):
		"sala":
			codigo = String(m["codigo"])
			_id = 1
			_estado = CONNECTION_CONNECTED
			sala_criada.emit(codigo)
		"entrou":
			_id = int(m["id"])
			_estado = CONNECTION_CONNECTED
			_ligados[1] = true
			peer_connected.emit(1)
		"chegou":
			_ligados[int(m["id"])] = true
			peer_connected.emit(int(m["id"]))
		"saiu":
			if _ligados.erase(int(m["id"])):
				peer_disconnected.emit(int(m["id"]))
		"erro":
			_falhar(String(m.get("motivo", "caiu")))


# ------------------------------------------------------------------ o que o Godot chama
func _poll() -> void:
	if _estado == CONNECTION_DISCONNECTED:
		return
	_ws.poll()
	var e := _ws.get_ready_state()
	if e == WebSocketPeer.STATE_OPEN and not _pediu:
		_pediu = true
		_dizer({"t": "criar", "v": PROTOCOLO} if _dono else {"t": "entrar", "v": PROTOCOLO, "codigo": codigo})
	while _ws.get_available_packet_count() > 0:
		var p := _ws.get_packet()
		if _ws.was_string_packet():
			var m: Variant = JSON.parse_string(p.get_string_from_utf8())
			if m is Dictionary:
				_mensagem(m)
		elif p.size() > 4:
			_chegaram.append([p.decode_s32(0), p.slice(4)])
		if _estado == CONNECTION_DISCONNECTED:
			return
	if e == WebSocketPeer.STATE_CLOSED:
		if _estado == CONNECTION_CONNECTING:
			_falhar("sem_servidor")
		else:
			_falhar("dono_saiu" if _ws.get_close_code() == 4003 else "caiu")
	elif _estado == CONNECTION_CONNECTING and Time.get_ticks_msec() > _limite:
		_falhar("sem_servidor")


func _put_packet_script(dados: PackedByteArray) -> Error:
	if _estado != CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	if _modo != TRANSFER_MODE_RELIABLE and _ws.get_current_outbound_buffered_amount() > FILA_MAX:
		return OK  # atrasado: o próximo estado já vem mais novo
	var p := PackedByteArray()
	p.resize(4)
	p.encode_s32(0, _para)
	p.append_array(dados)
	return _ws.send(p)


func _get_packet_script() -> PackedByteArray:
	return PackedByteArray() if _chegaram.is_empty() else _chegaram.pop_front()[1]


func _get_available_packet_count() -> int:
	return _chegaram.size()


func _get_packet_peer() -> int:
	return 0 if _chegaram.is_empty() else int(_chegaram[0][0])


func _get_packet_mode() -> TransferMode:
	return TRANSFER_MODE_RELIABLE


func _get_packet_channel() -> int:
	return 0


func _get_max_packet_size() -> int:
	return MAX_PACOTE


func _set_target_peer(id: int) -> void:
	_para = id


func _set_transfer_mode(modo: TransferMode) -> void:
	_modo = modo


func _get_transfer_mode() -> TransferMode:
	return _modo


func _set_transfer_channel(canal: int) -> void:
	_canal = canal


func _get_transfer_channel() -> int:
	return _canal


func _get_unique_id() -> int:
	return _id


func _get_connection_status() -> ConnectionStatus:
	return _estado


func _is_server() -> bool:
	return _dono


func _is_server_relay_supported() -> bool:
	return true


func _set_refuse_new_connections(sim: bool) -> void:
	_recusando = sim


func _is_refusing_new_connections() -> bool:
	return _recusando


func _disconnect_peer(id: int, _forcar: bool) -> void:
	if _dono:
		_dizer({"t": "tirar", "id": id})
	else:
		_close()


func _close() -> void:
	if _estado == CONNECTION_DISCONNECTED:
		return
	_falhou = true
	_estado = CONNECTION_DISCONNECTED
	_ws.close()
	_chegaram.clear()
	_ligados.clear()
