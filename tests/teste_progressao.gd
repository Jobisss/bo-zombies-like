extends SceneTree
## Teste automático da progressão por áreas: godot --headless --path . -s tests/teste_progressao.gd
## Porta paga fecha a passagem, aviso aparece perto, sem pontos não abre, com pontos abre e afunda,
## pontos de nascimento só valem nas áreas liberadas, acerto dá pontos, divisória de vidro larga é sólida
## e ao sair do teste tudo volta para o Montador.

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHOU  ", msg)
		_erros += 1


func _peca(id: String, x: float, y: float, z: float, extra := {}) -> Dictionary:
	var d := {"id": id, "x": x, "y": y, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}
	d.merge(extra, true)
	return d


func _quadros(n: int) -> void:
	for k in n:
		await physics_frame
	await process_frame


func _livre(espaco: PhysicsDirectSpaceState3D, de: Vector3, ate: Vector3) -> bool:
	return espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, 1)).is_empty()


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var c: Construtor = main.construtor
	main.aplicar_tipo_luz("classica", 0.42)

	var lista: Array = []
	for gx in range(-3, 4):
		for gz in range(-3, 4):
			lista.append(_peca("chao", gx * 2.0, 0.0, gz * 2.0))
	lista.append(_peca("spawn_jogador", 0.0, 0.05, -4.0))
	lista.append(_peca("porta_paga", 0.0, 0.05, 0.0, {"rotulo": "Copa", "preco": 900}))
	lista.append(_peca("ponto_nascimento", -3.0, 0.05, -4.0))  # Início
	lista.append(_peca("ponto_nascimento", 3.0, 0.05, 4.0, {"rotulo": "Copa"}))
	lista.append(_peca("porta_vidro", 4.0, 0.05, -2.0, {"sx": 2.5}))  # divisória
	c.importar({"pecas": lista})
	var i_porta := -1
	var i_vidro := -1
	for i in c.pecas.size():
		match c.pecas[i]["id"]:
			"porta_paga": i_porta = i
			"porta_vidro": i_vidro = i

	main._entrar_no_teste()
	await _quadros(3)
	var pr: Progressao = main.progressao
	_confere(pr != null, "modo de teste cria a progressão")
	_confere(pr.portas.size() == 1 and pr.portas[0]["area"] == "Copa" and pr.portas[0]["preco"] == 900, "porta paga lida com área e preço")
	_confere(pr.areas() == ["Início", "Copa"], "áreas: Início e Copa (%s)" % str(pr.areas()))
	_confere(pr.pontos == Progressao.PONTOS_INICIAIS, "começa com %d pontos" % Progressao.PONTOS_INICIAIS)
	_confere(pr.pontos_ativos().size() == 1, "só o ponto de nascimento do Início está ativo")
	_confere(pr.get_children().filter(func(n: Node) -> bool: return n is Boneco).size() == 1, "um monstro de treino no ponto ativo")
	var espaco: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	_confere(not _livre(espaco, Vector3(0, 1.2, -1), Vector3(0, 1.2, 1)), "porta paga fechada bloqueia a passagem")
	_confere(not _livre(espaco, Vector3(4, 1.2, -3), Vector3(4, 1.2, -1)), "divisória de vidro larga é sólida")

	# ---- perto da porta, sem pontos
	var j: Jogador = main.jogador
	j.global_position = Vector3(0, 0.05, -1.3)
	j.look_at(Vector3(0, j.global_position.y, 1), Vector3.UP)
	await _quadros(2)
	_confere(not pr._porta_perto.is_empty(), "perto da porta, ela fica marcada para usar")
	_confere(pr._aviso.visible and pr._aviso.text.contains("precisa de 900"), "aviso diz que faltam pontos (%s)" % pr._aviso.text)
	_confere(not pr.comprar(pr._porta_perto), "sem pontos a porta não abre")

	# ---- acertos dão pontos
	main.atirador.acertou.emit("corpo", 20)
	main.atirador.acertou.emit("morte", 40)
	_confere(pr.pontos == Progressao.PONTOS_INICIAIS + Progressao.PONTOS_ACERTO + Progressao.PONTOS_ABATE, "acerto e abate dão pontos (%d)" % pr.pontos)
	pr.dar_pontos(1000)
	await _quadros(1)
	_confere(pr._aviso.text.begins_with("E: abrir Copa"), "com pontos o aviso oferece abrir (%s)" % pr._aviso.text)
	var antes := pr.pontos
	_confere(pr.comprar(pr._porta_perto), "com pontos a porta abre")
	_confere(pr.pontos == antes - 900, "o preço sai dos pontos")
	_confere(pr.liberadas.has("Copa"), "a área Copa foi liberada")
	await _quadros(70)
	_confere(_livre(espaco, Vector3(0, 1.2, -1), Vector3(0, 1.2, 1)), "porta aberta deixa passar")
	_confere(not c._nos[i_porta].visible, "a porta afundou e sumiu")
	_confere(pr.pontos_ativos().size() == 2, "ponto de nascimento da Copa ficou ativo")
	_confere(pr.get_children().filter(func(n: Node) -> bool: return n is Boneco).size() == 2, "nasceu o monstro de treino da Copa")
	_confere(pr._aviso.visible == false, "sem porta fechada perto, o aviso some")

	# ---- sair do teste
	main._sair_do_teste()
	await _quadros(3)
	_confere(main.progressao == null, "ao sair do teste a progressão é apagada")
	var porta: Node3D = c._nos[i_porta]
	_confere(porta.visible and is_equal_approx(porta.position.y, 0.05), "porta paga volta para o lugar no Montador")
	var marcadores := true
	for i in c.pecas.size():
		if c.pecas[i]["id"] in ["ponto_nascimento", "spawn_jogador"]:
			marcadores = marcadores and c._nos[i].visible
	_confere(marcadores, "marcadores voltam a aparecer no Montador")
	_confere(c._nos[i_vidro].get_node_or_null("VidroSolido") == null, "divisória refeita sem corpos extras")

	# ---- o mapa da Referência Digital tem a progressão montada
	main.carregar("sala1_referencia_otimizada")
	await _quadros(2)
	main._entrar_no_teste()
	await _quadros(3)
	pr = main.progressao
	_confere(pr.areas() == ["Início", "Recepção", "1º andar", "Térreo"], "mapa: 4 áreas em ordem (%s)" % str(pr.areas()))
	_confere(pr.nascimentos.size() >= 12, "mapa: pontos de nascimento espalhados (%d)" % pr.nascimentos.size())
	_confere(main.jogador.global_position.y > 8.5, "mapa: começa lá em cima (3º andar)")
	main._sair_do_teste()
	await _quadros(2)

	print("TESTE PROGRESSAO: ", "PASSOU" if _erros == 0 else "%d FALHAS" % _erros)
	quit(1 if _erros > 0 else 0)
