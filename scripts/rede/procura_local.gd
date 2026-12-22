class_name ProcuraLocal
extends Node
## Acha as salas abertas na rede local: quem procura pergunta para a rede toda (broadcast UDP) e o
## dono de cada sala responde com o código, o nome e quantos estão nela.

signal mudou

const PORTA := 24681
const PERGUNTA := "ondafinal?"
const ESQUECER := 4.0
const A_CADA := 1.0

## ip -> {codigo, nome, quantos, visto}
var salas := {}
var quantos := 1
var aberta := true
var _codigo := ""
var _nome := ""
var _dono: PacketPeerUDP
var _busca: PacketPeerUDP
var _t := 0.0


func anunciar(codigo: String, nome: String) -> void:
	parar_de_anunciar()
	_codigo = codigo
	_nome = nome
	aberta = true
	quantos = 1
	_dono = PacketPeerUDP.new()
	if _dono.bind(PORTA) != OK:
		push_warning("Rede local: a porta %d está em uso; os amigos entram pelo IP." % PORTA)
		_dono = null


func parar_de_anunciar() -> void:
	if _dono:
		_dono.close()
	_dono = null


func procurar(sim: bool) -> void:
	if sim == (_busca != null):
		return
	if sim:
		_busca = PacketPeerUDP.new()
		_busca.set_broadcast_enabled(true)
		_busca.bind(0)
		_t = 0.0
	else:
		_busca.close()
		_busca = null


func ip_do_codigo(codigo: String) -> String:
	for ip: String in salas:
		if salas[ip]["codigo"] == codigo:
			return ip
	return ""


## Endereço deste PC na rede local, para passar para um amigo se a procura não achar.
static func meu_ip() -> String:
	var melhor := ""
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168."):
			return ip
		if ip.begins_with("10.") or (ip.begins_with("172.") and int(ip.get_slice(".", 1)) in range(16, 32)):
			melhor = ip
	return melhor


func _process(delta: float) -> void:
	if _dono:
		while _dono.get_available_packet_count() > 0:
			var p := _dono.get_packet().get_string_from_utf8()
			if p != PERGUNTA or not aberta:
				continue
			_dono.set_dest_address(_dono.get_packet_ip(), _dono.get_packet_port())
			_dono.put_packet(JSON.stringify({"codigo": _codigo, "nome": _nome, "quantos": quantos}).to_utf8_buffer())
	if _busca == null:
		return
	var agora := Time.get_ticks_msec() / 1000.0
	var novo := false
	while _busca.get_available_packet_count() > 0:
		var d: Variant = JSON.parse_string(_busca.get_packet().get_string_from_utf8())
		var ip := _busca.get_packet_ip()
		if d is Dictionary and d.has("codigo") and ip != "":
			novo = novo or not salas.has(ip) or salas[ip]["quantos"] != int(d.get("quantos", 1)) or salas[ip]["codigo"] != d["codigo"]
			salas[ip] = {"codigo": String(d["codigo"]).left(5), "nome": String(d.get("nome", "")).left(Rede.TAM_NOME),
				"quantos": int(d.get("quantos", 1)), "visto": agora}
	for ip: String in salas.keys():
		if agora - float(salas[ip]["visto"]) > ESQUECER:
			salas.erase(ip)
			novo = true
	if novo:
		mudou.emit()
	_t -= delta
	if _t <= 0.0:
		_t = A_CADA
		for destino in ["255.255.255.255", "127.0.0.1"]:
			_busca.set_dest_address(destino, PORTA)
			_busca.put_packet(PERGUNTA.to_utf8_buffer())
