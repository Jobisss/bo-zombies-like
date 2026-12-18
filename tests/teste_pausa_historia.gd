extends SceneTree
## A 1ª onda espera o SOS; conversa no meio da onda congela a horda; entre ondas a conversa dá respiro.
## godot --headless --path . -s tests/teste_pausa_historia.gd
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
	var h: Horda = main.horda
	var cn: Cenas = main.cenas
	h.ligada = true
	_checar(h.esperando_inicio, "1ª onda esperando o SOS")
	await _esperar(Horda.PRIMEIRA_ESPERA + 1.0)
	_checar(h.onda == 0, "sem onda antes da conversa (onda %d)" % h.onda)
	cn.tocar("terreo_1", false, true)
	await _esperar(0.3)
	_checar(h.pausada, "conversa pausa a horda")
	cn.dialogo.acabou.emit("")
	await _esperar(0.3)
	_checar(not h.pausada and not h.esperando_inicio, "acabou a conversa: horda solta")
	_checar(h._t_pausa >= Horda.TEMPO_ENTRE_ONDAS - 0.5, "respiro inteiro antes da 1ª onda (%.1f s)" % h._t_pausa)
	await _esperar(h._t_pausa + 2.5)
	_checar(h.onda == 1 and h.vivos.size() > 0, "onda 1 veio depois (vivos %d)" % h.vivos.size())
	var z: Zumbi = h.vivos[0]
	cn.tocar("terreo_2", false, true)
	await _esperar(0.2)
	var p0 := z.global_position
	var faltam0 := h.faltam
	await _esperar(1.5)
	_checar(z.process_mode == Node.PROCESS_MODE_DISABLED and z.global_position.distance_to(p0) < 0.01, "zumbi congelado na conversa")
	_checar(h.faltam == faltam0, "nada nasce durante a conversa")
	cn.dialogo.acabou.emit("")
	await _esperar(0.3)
	_checar(z.process_mode == Node.PROCESS_MODE_INHERIT, "zumbi volta a andar")
	print("\n%d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas else 0)
