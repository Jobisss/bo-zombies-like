extends SceneTree
## Teste automático do mapa térreo (estilo modo zumbi): godot --headless --path . -s tests/teste_terreo.gd
## Mapa num andar só com 7 zonas, portas pagas ligando as zonas, janelas com barricada,
## criatura que para na janela e arranca as tábuas, conserto com pontos, jogador que não passa
## pela janela, tiro que passa, nascimento só na zona do jogador e nas vizinhas abertas,
## e caminho da malha de navegação de toda janela até o começo.

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHOU  ", msg)
		_erros += 1


func _quadros(n: int) -> void:
	for k in n:
		await physics_frame
	await process_frame


func _areas_ativas(pr: Progressao) -> Array:
	var a: Array = []
	for n in pr.pontos_ativos():
		if not a.has(n["area"]):
			a.append(n["area"])
	a.sort()
	return a


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	_confere(main.MAPA_JOGO == "referencia_terreo", "o jogo (depois do cenário de conversa) é o mapa térreo")
	main.carregar("referencia_terreo")
	await _quadros(2)
	var c: Construtor = main.construtor
	var alturas := {}
	for d in c.pecas:
		if d["id"] == "chao":
			alturas[snappedf(d["y"], 0.01)] = true
	_confere(alturas.size() == 1, "um piso só (alturas de chão: %s)" % str(alturas.keys()))
	main._entrar_no_teste()
	await _quadros(3)
	var pr: Progressao = main.progressao
	var b: Barricadas = main.barricadas
	var h: Horda = main.horda
	h.ligada = false  # o teste faz nascer quem precisa
	_confere(pr.zonas.size() == 7, "7 zonas (%d)" % pr.zonas.size())
	_confere(pr.ligacoes.size() == 10, "10 portas pagas ligando zonas (%d)" % pr.ligacoes.size())
	_confere(b.janelas.size() == 19, "19 janelas com barricada (%d)" % b.janelas.size())
	_confere(pr.nascimentos.size() == 19, "1 ponto de nascimento por janela (%d)" % pr.nascimentos.size())
	_confere(pr.zona_jogador == "Início", "começa no Salão (zona Início)")
	_confere(_areas_ativas(pr) == ["Início"], "no começo só nascem criaturas nas janelas do Salão (%s)" % str(_areas_ativas(pr)))
	for p in pr.portas:
		_confere(p["preco"] >= 750 and p["preco"] <= 2000, "porta %s custa %d" % [p["area"], p["preco"]])
		break

	# ---- toda janela tem um caminho até o começo (com tudo aberto)
	for area in pr.areas():
		pr.liberar(area)
	var t0 := Time.get_ticks_msec()
	await _quadros(5)
	while (not h.nav_pronta or h._assando) and Time.get_ticks_msec() - t0 < 30000:
		await _quadros(5)
	await create_timer(Progressao.TEMPO_ABRIR + 0.6).timeout
	t0 = Time.get_ticks_msec()
	while h._assando and Time.get_ticks_msec() - t0 < 30000:
		await _quadros(5)
	await _quadros(5)
	var mapa_nav: RID = main.get_world_3d().navigation_map
	var inicio := c.posicao_inicio()
	var sem_caminho: Array = []
	for n in pr.nascimentos:
		var cam := NavigationServer3D.map_get_path(mapa_nav, n["pos"], inicio, true)
		if cam.is_empty() or cam[cam.size() - 1].distance_to(inicio) > 1.0:
			sem_caminho.append(n["area"] + " " + str(n["pos"]))
	_confere(sem_caminho.is_empty(), "toda janela tem caminho até o começo (sem caminho: %s)" % str(sem_caminho))

	# ---- zonas: no Galpão, ativas = Galpão + vizinhas com porta aberta
	main.jogador.global_position = Vector3(52, 0.1, 28)
	await _quadros(2)
	_confere(pr.zona_jogador == "Galpão", "jogador no Galpão (%s)" % pr.zona_jogador)
	var ativas := _areas_ativas(pr)
	_confere(ativas.has("Galpão") and ativas.has("Pátio") and ativas.has("Servidores") and ativas.has("Início"), "no Galpão nascem no Galpão e nas vizinhas (%s)" % str(ativas))
	_confere(not ativas.has("Copa") and not ativas.has("Recepção"), "longe (Copa, Recepção) não nasce (%s)" % str(ativas))

	# ---- janela do Salão: a criatura para, arranca as tábuas e entra
	main.jogador.global_position = inicio
	await _quadros(2)
	var jan: Dictionary = {}
	for j in b.janelas:
		var o: Vector3 = (j["xf"] as Transform3D).origin
		if absf(o.x - 27.0) < 0.1 and absf(o.z - 32.0) < 0.1:
			jan = j
	_confere(not jan.is_empty(), "achou a janela do meio do Salão")
	var xf: Transform3D = jan["xf"]
	_confere(xf.basis.z.dot(Vector3(0, 0, -1)) > 0.9, "a janela aponta para dentro do Salão")
	var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, xf.origin - xf.basis.z * 2.5)
	z._nascendo = 0.0
	var parou := false
	var tabuas_min: int = jan["tabuas"]
	var entrou := false
	t0 = Time.get_ticks_msec()
	for k in 60 * 20:
		await physics_frame
		if z.na_janela != Vector3.INF:
			if not parou:
				for w in 30: await physics_frame
				_confere(not b._criatura_na_janela(jan), "dá para consertar enquanto a criatura arranca lá fora")
			parou = true
		tabuas_min = mini(tabuas_min, int(jan["tabuas"]))
		if Barricadas.local_de(jan, z.global_position).z > 1.0:
			entrou = true
			break
	_confere(parou, "a criatura parou na janela")
	_confere(tabuas_min == 0, "arrancou todas as tábuas (sobrou %d)" % tabuas_min)
	_confere(entrou, "depois entrou no Salão")
	h.criatura_morreu(z)
	z.queue_free()
	await _quadros(2)

	# ---- conserto: +10 por tábua, até 6
	var antes := pr.pontos
	for k in 8:
		b.pregar(jan)
	_confere(int(jan["tabuas"]) == Barricadas.TABUAS, "consertou até %d tábuas" % Barricadas.TABUAS)
	_confere(pr.pontos - antes == Barricadas.TABUAS * Barricadas.PONTOS_TABUA, "ganhou %d pontos consertando" % (pr.pontos - antes))
	await _quadros(2)

	# ---- o jogador não sai pela janela (nem sem tábuas); o tiro passa
	for k in Barricadas.TABUAS:
		b.arrancar(jan)
	await _quadros(2)
	var jog: Jogador = main.jogador
	var dentro := xf.origin + xf.basis.z * 1.0 + Vector3(0, 0.1, 0)
	var bate := jog.test_move(Transform3D(Basis(), dentro), -xf.basis.z * 2.5)
	_confere(bate, "o jogador não passa pela janela aberta")
	var espaco: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(dentro + Vector3(0, 1.2, 0), dentro + Vector3(0, 1.2, 0) - xf.basis.z * 3.0, Atirador.MASCARA_TIRO)
	_confere(espaco.intersect_ray(q).is_empty(), "o tiro atravessa a janela")
	q.collision_mask = Sangue.MASCARA_MAPA
	_confere(espaco.intersect_ray(q).is_empty(), "o sangue não gruda no vão da janela")
	for k in Barricadas.TABUAS:
		b.pregar(jan)

	main._sair_do_teste()
	await _quadros(3)
	_confere(Zumbi.mascara_extra == 0, "ao sair, as criaturas voltam a bater só no mapa")
	var visiveis := true
	for i in c.pecas.size():
		if c.pecas[i]["id"] == "barricada":
			visiveis = visiveis and c._nos[i].visible
	_confere(visiveis, "as barricadas voltam a aparecer no Montador")
	print("TESTE TERREO: ", "PASSOU" if _erros == 0 else "%d FALHAS" % _erros)
	quit(1 if _erros > 0 else 0)
