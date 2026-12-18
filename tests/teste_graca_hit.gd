extends SceneTree
## Depois de um hit, o jogador não leva outro por Horda.GRACA_HIT (cerco não mata de uma vez).
## godot --headless --path . -s tests/teste_graca_hit.gd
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
	h.vida_jogador = 100.0
	h.ferir_jogador(30.0, null)
	_checar(is_equal_approx(h.vida_jogador, 70.0), "1º hit tira vida (%.0f)" % h.vida_jogador)
	for i in 5:
		h.ferir_jogador(30.0, null)  # cinco zumbis batendo junto
	_checar(is_equal_approx(h.vida_jogador, 70.0), "hits no mesmo instante não contam (%.0f)" % h.vida_jogador)
	await _esperar(Horda.GRACA_HIT + 0.15)
	h.ferir_jogador(30.0, null)
	_checar(is_equal_approx(h.vida_jogador, 40.0), "depois da graça volta a doer (%.0f)" % h.vida_jogador)
	print("%d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas > 0 else 0)
