extends SceneTree
## O Ping ajuda na luta: pacote no zumbi mais perto e PING! quando cercam o jogador.
## godot --headless --path . -s tests/teste_ping_luta.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _esperar(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await process_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 5:
		await process_frame
	var m: Missao = main.missao
	var h: Horda = main.horda
	h.ligada = false
	h.onda = 5
	main.jogador.global_position = Vector3(76, 0.1, 33)
	m.soltar_ping()
	await process_frame
	var p: PingNpc = m.ping
	_checar(p.horda == h, "Ping sabe da horda")
	_checar(PingNpc.ALTURA >= 1.45, "Ping maior (escala %.2f)" % PingNpc.ALTURA)
	p.estado = "seguir"
	p.global_position = Vector3(76, 0.1, 30.5)
	# um zumbi longe do jogador, na frente do Ping
	var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(76, 0.1, 22.5))
	z._nascendo = 0.0
	z.ritmo = 0.0
	var vida0 := z.vida
	await _esperar(2.0)
	_checar(p.tiros_dados > 0, "Ping disparou pacotes (%d)" % p.tiros_dados)
	_checar(z.vida < vida0 or z.morto, "pacote tirou vida (%.0f de %.0f)" % [z.vida, vida0])
	var esperado := Horda.vida_onda(5) * PingNpc.TIRO_FRACAO
	_checar(z.morto or is_equal_approx(fmod(vida0 - z.vida, esperado), 0.0) or vida0 - z.vida >= esperado - 0.1, "dano do pacote acompanha a onda (%.0f)" % esperado)
	if is_instance_valid(z) and not z.morto:
		z.levar_dano(1e9)
	# cercam o jogador: PING!
	p._t_pulso = 0.0
	var a := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, main.jogador.global_position + Vector3(1.5, 0, 0))
	var b := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, main.jogador.global_position + Vector3(-1.5, 0, 0))
	a._nascendo = 0.0
	b._nascendo = 0.0
	await _esperar(0.5)
	_checar(p.pulsos_dados >= 1, "PING! quando 2 zumbis chegam perto (%d)" % p.pulsos_dados)
	_checar((is_instance_valid(a) and (a.morto or a.ritmo == 0.0)) and (is_instance_valid(b) and (b.morto or b.ritmo == 0.0)), "PING! deixa tonto")
	await _esperar(PingNpc.PULSO_TONTO + 0.5)
	_checar(a.morto or a.ritmo == 1.0, "tontura passa")
	print("\n%d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas else 0)
