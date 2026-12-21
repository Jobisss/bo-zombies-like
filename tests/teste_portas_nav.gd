extends SceneTree
## Portas e malha de navegação: refazer a malha não empilha regiões, palete caído vira buraco (e
## fecha quando some), e um grupo parado atrás da porta grande passa logo que ela abre.
## godot --headless --fixed-fps 60 --path . -s tests/teste_portas_nav.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _assada(h: Horda) -> void:
	await physics_frame
	while h._assando or h._de_novo:
		await physics_frame
	for k in 10:
		await physics_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	h.ligada = false
	main.missao.set_process(false)
	var j: Jogador = main.jogador
	j.travado = true
	while not h.nav_pronta:
		await physics_frame
	await _assada(h)
	var mapa := h.get_world_3d().navigation_map

	# paletes da luta do Encarregado
	var z := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3(52, 0, 24), 0.0)
	var ch := Chefes.vestir(z, "encarregado", h)
	ch.acordado = false
	z.fixo = true
	var onde := Vector3(50, 0, 17)
	for p in [onde, Vector3(45, 0, 18), Vector3(56, 0, 18)]:
		ch.soltar_palete(p)
		for k in 150:
			await physics_frame
		await _assada(h)
	_checar(NavigationServer3D.map_get_regions(mapa).size() == 1, "3 paletes depois ainda há 1 malha só")
	var d := NavigationServer3D.map_get_closest_point(mapa, onde) - onde
	_checar(Vector2(d.x, d.z).length() > 0.6, "a malha desvia do palete caído")
	h.vivos.erase(z)
	z.queue_free()
	for n in get_nodes_in_group("palete_chefe"):
		n.queue_free()
	await physics_frame
	h._montar_nav()
	await _assada(h)
	d = NavigationServer3D.map_get_closest_point(mapa, onde) - onde
	_checar(Vector2(d.x, d.z).length() < 0.2, "sem palete, a malha volta")

	var pior_ms := 0
	# grupo misto parado atrás de cada porta grande; ela abre na hora
	for porta in main.progressao.portas:
		if String(porta["area"]) in ["Copa", "Servidores"]:
			continue
		var pd: Dictionary = main.construtor.pecas[int(porta["i"])]
		var c := Vector3(pd["x"], 0, pd["z"])
		var b := Basis(Vector3.UP, deg_to_rad(float(pd["giro"])))
		j.global_position = c + b * Vector3(0, 0.1, -4)
		var zs: Array = []
		for k in 10:
			var t: int = [ModeloZumbi.Tipo.ERRANTE, ModeloZumbi.Tipo.PESADO, ModeloZumbi.Tipo.CORREDOR][k % 3]
			var q := h.nascer(t, false, c + b * Vector3((k % 5 - 2) * 0.8, 0, 1.2 + (k / 5) * 1.0), 0.0)
			q._nascendo = 0.0
			zs.append(q)
		if not porta["aberta"]:
			main.progressao._abrir(porta)
			# a malha é refeita em segundos de verdade e aqui o jogo corre acelerado: espera parado
			h.pausar(true)
			for k in 12:
				await physics_frame
			var t0 := Time.get_ticks_msec()
			await _assada(h)
			pior_ms = maxi(pior_ms, Time.get_ticks_msec() - t0)
			h.pausar(false)
		var passaram := {}
		var t := 0
		while t < 60 * 10 and passaram.size() < zs.size():
			await physics_frame
			t += 1
			h.vida_jogador = 1000.0
			for q in zs:
				if (b.inverse() * (q.global_position - c)).z < -0.6:
					passaram[q] = true
		_checar(passaram.size() == zs.size(), "porta %s (%.0f, %.0f): %d de %d passaram em %.1f s" % [porta["area"], c.x, c.z, passaram.size(), zs.size(), t / 60.0])
		for q in zs:
			if not passaram.has(q):
				print("    ficou: tipo %d em %s, próximo ponto %s, volta %s" % [q.tipo, b.inverse() * (q.global_position - c), b.inverse() * (q._agente.get_next_path_position() - c), q._volta_malha])
			h.vivos.erase(q)
			q.queue_free()
		await _assada(h)
	print("malha refeita em até %d ms" % pior_ms)
	print("teste_portas_nav: %d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas > 0 else 0)
