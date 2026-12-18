extends SceneTree
## Menu radial de armas: Q abre (tempo lento), mouse escolhe a fatia, soltar Q troca.
## godot --headless --path . -s tests/teste_radial.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _tecla(r: RadialArmas, apertada: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = RadialArmas.TECLA
	e.pressed = apertada
	r._input(e)


func _mouse(r: RadialArmas, rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = rel
	r._input(e)


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 5:
		await process_frame
	var r: RadialArmas = main.radial
	var at: Atirador = main.atirador
	main.horda.ligada = false
	_checar(r != null, "menu radial no HUD")
	_tecla(r, true)
	_checar(not r.aberto, "com 1 arma só, não abre")
	_tecla(r, false)
	for id in ["katana", "smg", "escopta"]:
		for i in at.armas.size():
			if at.armas[i]["id"] == id:
				at.possui[i] = true
	var lista := at.donas()
	_checar(lista.size() == 4, "4 armas (%d)" % lista.size())
	_tecla(r, true)
	_checar(r.aberto and is_equal_approx(Engine.time_scale, RadialArmas.TEMPO_LENTO), "Q abre e deixa o tempo lento")
	_checar(r.escolha == at.indice, "começa na arma atual")
	_mouse(r, Vector2(0, -80))  # para cima = 1ª arma
	_checar(r.escolha == lista[0], "mouse para cima = 1ª arma")
	_mouse(r, Vector2(160, 80))  # direita = 2ª de 4
	_checar(r.escolha == lista[1], "mouse para a direita = 2ª arma (%d)" % r.escolha)
	var katana := -1
	for i in at.armas.size():
		if at.armas[i]["id"] == "katana":
			katana = i
	var j := lista.find(katana)
	var ang := TAU / 4.0 * j
	r._mouse = Vector2.ZERO
	_mouse(r, Vector2(sin(ang), -cos(ang)) * 120.0)
	_checar(r.escolha == katana, "aponta para a Katana")
	_tecla(r, false)
	_checar(not r.aberto and is_equal_approx(Engine.time_scale, 1.0), "solta Q: fecha e o tempo volta")
	_checar(at.indice == katana, "trocou para a Katana")
	_tecla(r, true)
	_tecla(r, false)
	_checar(at.indice == katana, "abrir e soltar sem mexer fica na mesma arma")
	print("\n%d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas else 0)
