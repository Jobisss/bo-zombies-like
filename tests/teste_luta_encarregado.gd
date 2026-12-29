extends SceneTree
## Luta nova do Encarregado: espera no Galpão, a onda para e as portas fecham, investida que bate
## na parede (preso), costas x2, fases, ajudantes, paletes, agarrão e golpe final (QTE), cair na
## luta volta na fase.
## godot --headless --path . -s tests/teste_luta_encarregado.gd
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


func _chefe(m: Missao) -> Chefes:
	return m._chefe.get_node_or_null("Chefe") if is_instance_valid(m._chefe) else null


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
	var j: Jogador = main.jogador
	h.ligada = true
	h.esperando_inicio = false
	h.onda = 9
	j.global_position = Vector3(30, 0.1, 22)  # Salão, fora do Galpão
	m._chamar_chefe("encarregado")
	for k in 3:
		await process_frame
	var ce := _chefe(m)
	m._chefe._nascendo = 0.0
	_checar(ce != null and not ce.acordado and m._chefe.fixo, "Encarregado espera parado no Galpão")
	_checar(m._chefe.find_children("Colete", "MeshInstance3D", true, false).size() == 1, "colete com a bolsa de ferramentas")
	# entra no Galpão
	j.global_position = Vector3(52, 0.1, 17)
	for k in 4:
		await process_frame
	_checar(m.em_luta and h.em_luta and ce.acordado, "entrar no Galpão começa a luta")
	_checar(m._barreiras.size() == 4, "as 4 portas do Galpão fecham (%d)" % m._barreiras.size())
	_checar(Engine.time_scale < 1.0, "a entrada deixa o tempo lento")
	await _esperar(1.3)
	_checar(is_equal_approx(Engine.time_scale, 1.0), "o tempo volta ao normal")
	var vivos0 := h.vivos.size()
	await _esperar(1.0)
	_checar(h.vivos.size() == vivos0, "na luta a onda não manda ninguém (%d -> %d)" % [vivos0, h.vivos.size()])
	# costas x2
	m._chefe.global_position = Vector3(52, 0.05, 24)
	m._chefe.rotation.y = 0.0  # frente para -Z
	ce.golpe = "rugido"
	ce.t_golpe = 5.0
	j.global_position = Vector3(52, 0.1, 28)  # atrás dele (+Z)
	for k in 2:
		await process_frame
	_checar(is_equal_approx(m._chefe.mult_dano, 2.0), "tiro pelas costas vale x2")
	j.global_position = Vector3(52, 0.1, 19)
	for k in 2:
		await process_frame
	_checar(is_equal_approx(m._chefe.mult_dano, 1.0), "de frente vale x1")
	# investida na parede oeste (x 40): o jogador do outro lado, no Salão
	m._chefe.global_position = Vector3(43.5, 0.05, 25)
	j.global_position = Vector3(37.5, 0.1, 25)
	ce.golpe = ""
	ce._espera = 0.0
	await _esperar(0.1)
	_checar(ce.golpe == "aviso", "bate o pé antes da investida")
	var t0 := Time.get_ticks_msec()
	var viu_golpe := false
	while Time.get_ticks_msec() - t0 < 2500 and ce.golpe != "preso":
		if ce.golpe == "golpe":
			viu_golpe = true
		await process_frame
	_checar(viu_golpe and ce.golpe == "preso", "investida bate na parede e ele fica preso (%s)" % ce.golpe)
	await process_frame
	_checar(is_equal_approx(m._chefe.mult_dano, 2.0) and ce._rotulo_x2.visible, "preso leva x2 (rótulo x2)")
	# fase 2
	j.global_position = Vector3(52, 0.1, 17)
	m._chefe.global_position = Vector3(52, 0.05, 24)
	ce.golpe = ""
	m._chefe.mult_dano = 1.0
	m._chefe.vida = m._chefe.vida_max * 0.6
	for k in 3:
		await process_frame
	_checar(ce.fase_luta == 2 and ce.golpe == "rugido", "com 66% muda para a fase 2 (ruge)")
	await _esperar(0.3)
	var ajud := 0
	for z in h.vivos:
		if z != m._chefe and z.find_children("Colete", "MeshInstance3D", true, false).size() == 1:
			ajud += 1
	_checar(ajud == Chefes.AJUDANTES, "apito: %d ajudantes de colete" % ajud)
	# palete caindo em cima do jogador
	h._t_dano = 99.0
	var vida0 := h.vida_jogador
	ce.soltar_palete(j.global_position)
	await _esperar(Chefes.PALETE_AVISO + 1.1)
	var paletes := get_nodes_in_group("palete_chefe")
	_checar(paletes.size() == 1, "o palete cai e fica no chão")
	_checar(h.vida_jogador < vida0, "palete em cima machuca (%.0f -> %.0f)" % [vida0, h.vida_jogador])
	var cs: CollisionShape3D = paletes[0].find_children("*", "CollisionShape3D", true, false)[0] if paletes.size() > 0 else null
	_checar(cs != null and not cs.disabled, "o palete vira cobertura (colide)")
	var dj := Vector2(j.global_position.x - paletes[0].global_position.x, j.global_position.z - paletes[0].global_position.z).length() if paletes.size() > 0 else 0.0
	_checar(dj > 1.2, "o jogador sai de baixo do palete (%.2f m)" % dj)
	# com o chefe em cima de uma pilha, o palete ainda vai para o chão, e nunca um dentro do outro
	var pos0 := m._chefe.global_position
	m._chefe.global_position.y = 1.2
	var lugar := ce.lugar_do_palete(Vector3(52, 1.2, 20))
	_checar(lugar != Vector3.INF and is_zero_approx(lugar.y), "chefe no alto: o palete cai no chão (%s)" % lugar)
	m._chefe.global_position = pos0
	if paletes.size() > 0:
		var onde: Vector3 = (paletes[0] as Node3D).global_position
		var outro := ce.lugar_do_palete(onde)
		_checar(outro == Vector3.INF or outro.distance_to(onde) > 1.3, "palete não cai em cima de outro (%.2f m)" % outro.distance_to(onde))
	# ajudante abatido devolve munição
	var at: Atirador = main.atirador
	var arma := at.indice
	at.municao[arma]["reserva"] = 0
	for z in h.vivos.duplicate():
		if z != m._chefe:
			z.levar_dano(1e9)
			break
	for k in 3:
		await process_frame
	_checar(int(at.municao[arma]["reserva"]) > 0 or at.infinita(), "ajudante abatido devolve munição")
	# agarrão: acerta o QTE
	h.vida_jogador = 100.0
	ce._comecar_agarrao(j)
	_checar(m._qte.em_andamento() and j.travado and Engine.time_scale < 1.0, "agarrão: QTE na tela, jogador preso, tempo lento")
	for k in Chefes.AGARRAO_VEZES:
		m._qte.apertar(KEY_E)
	await process_frame
	_checar(not j.travado and ce.golpe == "cansado" and is_equal_approx(Engine.time_scale, 1.0), "soltou-se do agarrão: ele fica cansado (x2)")
	_checar(h.vida_jogador == 100.0, "acertar o QTE não machuca")
	# agarrão: deixa o tempo acabar
	ce._comecar_agarrao(j)
	await _esperar(Chefes.AGARRAO_TEMPO + 0.3)
	_checar(not j.travado and h.vida_jogador <= 100.0 - Chefes.AGARRAO_DANO + 0.1, "falhou o agarrão: leva %d (vida %.0f)" % [Chefes.AGARRAO_DANO, h.vida_jogador])
	# cair na luta: volta esperando, na fase 2
	h._cair()
	for k in 2:
		await process_frame
	_checar(not m.em_luta and not h.em_luta and m._barreiras.is_empty(), "cair abre as portas e acaba a luta")
	h._caido = 0.0
	h._levantar()
	for k in 4:
		await process_frame
	ce = _chefe(m)
	_checar(ce != null and not ce.acordado and ce.fase_luta == 2 and absf(m._chefe.vida / m._chefe.vida_max - 0.66) < 0.01, "volta esperando, com a vida do começo da fase 2")
	m._chefe._nascendo = 0.0
	j.global_position = Vector3(52, 0.1, 17)
	for k in 4:
		await process_frame
	_checar(m.em_luta and ce.acordado, "entrar de novo recomeça a luta")
	await _esperar(1.3)
	# fase 3 e golpe final
	m._chefe.vida = m._chefe.vida_max * 0.3
	for k in 3:
		await process_frame
	_checar(ce.fase_luta == 3 and m._chefe.vida_minima > 0.0, "com 33% muda para a fase 3")
	ce.golpe = ""
	m._chefe.levar_dano(1e9)
	_checar(not m._chefe.morto, "na fase 3 ele não morre só no tiro")
	for k in 3:
		await process_frame
	_checar(ce.golpe == "final" and m._qte.em_andamento() and m._qte.modo == "seq", "ajoelha: QTE do golpe final")
	# erra a tecla
	var errada := KEY_W if m._qte.teclas[0] != KEY_W else KEY_A
	m._qte.apertar(errada)
	await process_frame
	_checar(not m._chefe.morto and absf(m._chefe.vida / m._chefe.vida_max - Chefes.FINAL_VOLTA) < 0.01, "errou: ele levanta com 20%")
	await _esperar(1.4)
	m._chefe.levar_dano(1e9)
	for k in 3:
		await process_frame
	_checar(ce.golpe == "final" and ce.finais == 2, "de novo no chão: outro golpe final")
	ce.soltar_palete(Vector3(56, 0, 20))
	ce._caindo[-1]["t"] = 0.0
	ce._atualizar_caindo(0.0)  # já no ar quando ele morre
	var no_ar: Node3D = ce._caindo[-1]["caixa"]
	for k in m._qte.teclas.duplicate():
		m._qte.apertar(k)
	await process_frame
	_checar(m._chefe == null or m._chefe.morto, "acertou a sequência: o Encarregado cai")
	for k in 3:
		await process_frame
	_checar(m.fase == "" and not m.em_luta and not h.em_luta and m._barreiras.is_empty(), "vencido: portas abrem, trégua antes da onda")
	_checar(h._tregua > 10.0, "trégua de %.0f s" % h._tregua)
	await _esperar(1.2)
	_checar(is_equal_approx(Engine.time_scale, 1.0), "câmera lenta da vitória acaba")
	await _esperar(1.0)
	_checar(not is_instance_valid(no_ar) or is_zero_approx(no_ar.global_position.y), "palete no ar termina de cair depois da vitória")
	print("%d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas > 0 else 0)
