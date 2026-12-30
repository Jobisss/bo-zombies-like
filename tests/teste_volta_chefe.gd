extends SceneTree
## Morrer no chefe da história: o jogador levanta DENTRO da sala dele, longe do chefe e com as
## portas abertas, e a luta recomeça. Aqui a queda corre no tempo do jogo (sem chamar _levantar na
## mão): era a ordem dos quadros que fechava as portas com o jogador do lado de fora.
## godot --headless --path . --fixed-fps 60 -s tests/teste_volta_chefe.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _quadros(n: int) -> void:
	for k in n:
		await physics_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	await _quadros(5)
	var m: Missao = main.missao
	var h: Horda = main.horda
	var pr: Progressao = main.progressao
	var j: Jogador = main.jogador
	h.ligada = true
	h.esperando_inicio = false
	h.onda = 13
	for caso in [["encarregado", 5, Vector3(52, 0.1, 17)], ["no_fantasma", 7, Vector3(76, 0.1, 20)]]:
		var qual: String = caso[0]
		var zona: String = Missao.CHEFES[qual]["zona"]
		print(qual)
		m._ir_para(int(caso[1]))
		j.global_position = caso[2]
		j.esquecer_seguro()
		m._chamar_chefe(qual)
		await _quadros(60)
		_checar(m.em_luta and m._barreiras.size() >= 2, "entrar na sala começa a luta")
		for vez in 2:
			h._t_dano = 99.0
			h.ferir_jogador(9999.0, m._chefe)
			await process_frame
			_checar(h._caido > 0.0 and m._barreiras.is_empty(), "caiu: a luta para")
			while h._caido > 0.0:
				await process_frame
			_checar(pr.zona_em(j.global_position) == zona, "levanta dentro da sala (%s, %s)" % [pr.zona_em(j.global_position), j.global_position])
			_checar(h.vida_jogador == h.vida_max and not j.travado, "levanta com a vida cheia e solto")
			await _quadros(20)
			_checar(is_instance_valid(m._chefe) and m._chefe.global_position.distance_to(j.global_position) > 5.0, "longe do chefe")
			var vida := h.vida_jogador
			await _quadros(90)
			_checar(h.vida_jogador == vida, "não apanha assim que levanta")
			_checar(m.em_luta == not m._barreiras.is_empty(), "portas fechadas só com a luta acontecendo")
			_checar(m.em_luta and h.em_luta and m._chefe_no.acordado, "a luta recomeça")
			_checar(j.global_position.y < 0.3 and pr.zona_em(j.global_position) == zona, "continua no chão da sala")
			var livres := 0
			for lado in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				if not j.test_move(j.global_transform.translated(Vector3.UP * 0.05), lado):
					livres += 1
			_checar(livres >= 3, "tem espaço para andar (%d lados)" % livres)
		m._acabar_luta(false)
		h.vivos.erase(m._chefe)
		m._chefe.queue_free()
		m._chefe = null
		m._chefes_mortos[qual] = true
		m.fase = ""
	print("fora da luta")
	j.global_position = Vector3(30, 0.1, 22)
	h._cair()
	while h._caido > 0.0:
		await process_frame
	_checar(j.global_position.distance_to(main.construtor.posicao_inicio()) < 0.5, "queda comum volta ao início do mapa")
	print("\n%s (%d ok, %d falhas)" % ["PASSOU" if _falhas == 0 else "FALHOU", _ok, _falhas])
	quit(1 if _falhas > 0 else 0)
