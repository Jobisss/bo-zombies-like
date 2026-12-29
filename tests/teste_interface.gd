extends SceneTree
## Opções, controles, pausa com confirmação, avisos em adesivo e a fileira de armas:
## godot --headless --path . -s tests/teste_interface.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _esc() -> InputEventKey:
	return _tecla(KEY_ESCAPE)


func _tecla(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	return e


func _quadros(n: int) -> void:
	for k in n:
		await process_frame


func _botao(pai: Node, texto: String) -> Button:
	for b: Button in pai.find_children("*", "Button", true, false):
		if b.text == texto and b.is_visible_in_tree():
			return b
	return null


func _initialize() -> void:
	Opcoes.gravar = false
	Opcoes._valores = Opcoes.PADRAO.duplicate()
	_leitura_dos_avisos()
	_contas()
	await _menu()
	await _jogo()
	print("\n%d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas else 0)


func _leitura_dos_avisos() -> void:
	var p := AvisoAcao.ler("E: comprar EscoPTa  (1500 pts)  •  no lugar de Pistola RD")
	_checar(p["tecla"] == "E" and p["titulo"] == "Comprar EscoPTa" and p["preco"] == 1500 and not p["falta"]
		and p["sub"] == ["no lugar de Pistola RD"], "compra: tecla, nome, preço e troca %s" % p)
	p = AvisoAcao.ler("Copa: precisa de 900 pts")
	_checar(p["tecla"] == "" and p["titulo"] == "Copa: precisa de" and p["preco"] == 900 and p["falta"], "sem pontos %s" % p)
	p = AvisoAcao.ler("Segure E: consertar a janela (+10 por tábua)")
	_checar(p["segura"] and p["tecla"] == "E" and p["preco"] == -1 and p["titulo"].ends_with("(+10 por tábua)"), "segurar %s" % p)
	p = AvisoAcao.ler("E: turbo em Pistola RD  (5000 pts)\nDano 20\nEspecial")
	_checar(p["preco"] == 5000 and p["sub"].size() == 2, "várias linhas %s" % p)
	_checar(AvisoAcao.ler("Munição cheia")["titulo"] == "Munição cheia", "aviso sem tecla")


func _contas() -> void:
	var r := Vector2(10, 4)
	_checar(Opcoes.giro(r, 0.0025).is_equal_approx(r * 0.0025), "padrão: mouse igual ao de antes")
	Opcoes.mudar("mouse/sensibilidade", 2.0)
	Opcoes.mudar("mouse/mirando", 0.5)
	Opcoes.mudar("mouse/inverter", true)
	_checar(Opcoes.giro(r, 0.0025).is_equal_approx(Vector2(10, -4) * 0.005), "sensibilidade e eixo invertido")
	_checar(Opcoes.giro(r, 0.0025, 1.0).is_equal_approx(Vector2(10, -4) * 0.0025), "mirando")
	Opcoes.mudar("som/musica", 0.0)
	Opcoes.mudar("som/efeitos", 0.5)
	var m := AudioServer.get_bus_index(Opcoes.MUSICA)
	var e := AudioServer.get_bus_index(Opcoes.EFEITOS)
	_checar(m > 0 and AudioServer.is_bus_mute(m), "música no zero fica muda")
	_checar(e > 0 and absf(AudioServer.get_bus_volume_db(e) - linear_to_db(0.5)) < 0.1, "efeitos pela metade")


func _menu() -> void:
	var menu: Menu = load(ModoJogo.MENU).instantiate()
	root.add_child(menu)
	await _quadros(4)
	_botao(menu, "Opções").pressed.emit()
	await _quadros(2)
	var t: TelaOpcoes = menu._ui.get_child(-1)
	_checar(not menu._tela.visible and t.linhas.size() == Opcoes.PADRAO.size(), "Opções tem um controle para cada opção")
	(t.linhas["mouse/sensibilidade"] as HSlider).value = 1.5
	_checar(is_equal_approx(Opcoes.pegar("mouse/sensibilidade"), 1.5), "o controle muda a opção na hora")
	t._tudo_padrao()
	_checar(Opcoes._valores == Opcoes.PADRAO, "voltar ao padrão")
	_checar(is_equal_approx((t.linhas["mouse/sensibilidade"] as HSlider).value, 1.0), "e a tela mostra o padrão")
	root.push_input(_esc())
	await _quadros(2)
	_checar(menu._tela.visible and not is_instance_valid(t), "Esc fecha as Opções")
	menu._tela_multiplayer()
	await _quadros(2)
	root.push_input(_esc())
	await _quadros(2)
	_checar(_botao(menu, "MODO HISTÓRIA") != null, "Esc volta do Multiplayer")
	menu.queue_free()
	await _quadros(2)


func _jogo() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	await _quadros(5)
	var at: Atirador = main.atirador
	var fila: HudArmas = main._hud_armas
	_checar(not fila.mostrando(), "só com a pistola não há fileira")
	at.possui[at.indice_de("escopta")] = true
	at.trocar_para(at.indice_de("escopta"))
	_checar(fila.mostrando() and fila.vagas().size() == 2 and fila.vagas()[0][0] == 1, "trocar mostra a fileira %s" % [fila.vagas()])
	at.possui.fill(true)
	at.trocar_para(at.armas.size() - 1)
	_checar(fila.vagas().size() == HudArmas.MAX and fila.vagas().any(func(v: Array) -> bool: return v[1] == at.indice), "muitas armas: a atual aparece")

	# dois avisos juntos não se cobrem
	var a := AvisoAcao.new("A")
	var b := AvisoAcao.new("B")
	for x: AvisoAcao in [a, b]:
		main.get_node("Hud").add_child(x)
		x.text = "E: abrir Copa  (900 pts)"
		x.show()
	await _quadros(2)
	_checar(b._y >= a._y + a.altura(), "avisos empilhados (%s, %s)" % [a._y, b._y])

	# pausa: opções por cima, campo de visão na hora, confirmação antes de sair
	ModoJogo.atual = ModoJogo.HISTORIA
	var pontos: int = main.progressao.pontos
	var ligada: bool = main.horda.ligada
	for k in Partida.TECLAS_DE_TESTE:
		root.push_input(_tecla(k))
	await _quadros(2)
	_checar(main.progressao.pontos == pontos and main.horda.ligada == ligada and not main.jogador.voando
		and main.horda.vivos.is_empty() and main.em_teste and not main._ajuste.visible, "história: teclas de teste não fazem nada")
	ModoJogo.atual = ""
	root.push_input(_tecla(KEY_P))
	await _quadros(2)
	_checar(main.progressao.pontos == pontos + 1000, "no Montador elas continuam")
	ModoJogo.atual = ModoJogo.HISTORIA
	main._abrir_pausa()
	await _quadros(2)
	var p: MenuPausa = main._pausa
	var saiu := [false]
	for c in p.sair.get_connections():
		p.sair.disconnect(c["callable"])
	p.sair.connect(func() -> void: saiu[0] = true)
	_botao(p, "Opções").pressed.emit()
	await _quadros(2)
	((p._por_cima as TelaOpcoes).linhas["camera/campo"] as HSlider).value = 95.0
	_checar(is_equal_approx(main.jogador.camera.fov, 95.0), "campo de visão muda com o jogo pausado")
	root.push_input(_esc())
	await _quadros(2)
	_checar(is_instance_valid(main._pausa) and _botao(p, "Continuar") != null, "Esc nas Opções volta à pausa, não ao jogo")
	_botao(p, "Voltar ao menu").pressed.emit()
	await _quadros(2)
	_checar(not saiu[0] and _botao(p, "Ficar no jogo") != null, "sair pede confirmação")
	_botao(p, "Ficar no jogo").pressed.emit()
	await _quadros(2)
	_botao(p, "Voltar ao menu").pressed.emit()
	await _quadros(2)
	_botao(p, "Sair").pressed.emit()
	_checar(saiu[0], "confirmar sai")
	root.push_input(_esc())
	await _quadros(3)
	_checar(not is_instance_valid(main._pausa) and not paused, "Esc na pausa continua o jogo")
	_checar(is_equal_approx(main.jogador.camera.fov, 95.0), "campo de visão fica depois da pausa (%.1f)" % main.jogador.camera.fov)
	ModoJogo.atual = ""
