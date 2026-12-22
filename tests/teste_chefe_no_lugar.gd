extends SceneTree
## O Encarregado espera parado no Galpão: a rede de segurança da Horda não pode levá-lo para outro
## ponto de nascimento, e se ele sair da zona dele a Missão o põe de volta. Barreira da luta fecha.
## godot --headless --path . -s tests/teste_chefe_no_lugar.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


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
	var pr: Progressao = main.progressao
	h.ligada = true
	h.esperando_inicio = false
	h.onda = 9
	main.jogador.global_position = Vector3(25, 0.1, 20)  # Salão, longe do Galpão
	m._chamar_chefe("encarregado")
	for k in 3:
		await process_frame
	var c: Zumbi = m._chefe
	c._nascendo = 0.0
	_checar(pr.zona_em(c.global_position) == "Galpão", "Encarregado nasce no Galpão")
	for k in 4:
		h._vigiar_travados(11.0)  # parado bem mais que PARADA_MAX, longe e fora de vista
	_checar(pr.zona_em(c.global_position) == "Galpão", "rede de segurança não leva o chefe para fora (%s)" % pr.zona_em(c.global_position))
	c.global_position = Vector3(25, 0.05, 40)  # fora do Galpão (no Pátio)
	for k in 3:
		await process_frame
	_checar(pr.zona_em(c.global_position) == "Galpão", "chefe fora da zona volta para o Galpão")
	m._fechar_arena("Galpão")
	_checar(m._barreiras.size() >= 2, "luta fecha as portas do Galpão (%d)" % m._barreiras.size())
	var tem_cortina := true
	for b in m._barreiras:
		tem_cortina = tem_cortina and b.has_node("Cortina")
	_checar(tem_cortina, "cada barreira é um portão que desce")
	m._abrir_arena()
	print("\n%s (%d ok, %d falhas)" % ["PASSOU" if _falhas == 0 else "FALHOU", _ok, _falhas])
	quit(1 if _falhas > 0 else 0)
