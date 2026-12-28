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
	e.keycode = KEY_Q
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
	# muitas armas: páginas de 8 no scroll
	for i in at.armas.size():
		at.possui[i] = i < 10  # este caso exercita uma página final com só duas fatias
	while at.armas.size() < 10:
		var extra: Dictionary = at.armas[1].duplicate(true)
		extra["id"] = "teste_%d" % at.armas.size()
		at.armas.append(extra)
		at.municao.append({"pente": 1, "reserva": 1})
		at.possui.append(true)
	_tecla(r, true)
	_checar(r.paginas() == 2 and r.da_pagina().size() == RadialArmas.POR_PAGINA, "10 armas = 2 páginas de 8")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_DOWN
	e.pressed = true
	r._input(e)
	_checar(r.pagina == 1 and r.da_pagina().size() == 2 and r.escolha in r.da_pagina(), "scroll leva à página 2")
	r._mouse = Vector2.ZERO
	_mouse(r, Vector2(0, 900))  # bem fora da roda, para baixo = 2ª fatia de 2
	_checar(r.escolha == r.da_pagina()[1], "fora da roda vale o ângulo")
	_tecla(r, false)
	for i in at.armas.size():
		at.possui[i] = true
	_tecla(r, true)
	_checar(r.pagina == 1 and r.da_pagina() == at.donas().slice(8, 16), "arsenal completo reabre na página da arma equipada")
	_tecla(r, false)
	# toda arma do jogo tem foto de verdade (sem modelo ela viraria uma caixa cinza)
	var sem_foto: Array[String] = []
	for a in Armas.carregar():
		var modelo := RadialArmas.modelo_da_arma(String(a["id"]))
		var tri := 0
		for mi: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh:
				tri += mi.mesh.get_faces().size() / 3
		if tri < 50:
			sem_foto.append(String(a["id"]))
		modelo.free()
	_checar(sem_foto.is_empty(), "todas as armas têm foto no radial %s" % [sem_foto])
	print("\n%d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas else 0)
