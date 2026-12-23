extends "res://tests/teste_multiplayer.gd"
## Chefes no meio da horda do Multiplayer Endless (ChefeSolto), numa partida de verdade: dono e 2 convidados.
##   godot --headless --path . -s tests/teste_chefes_horda.gd


func _quantos_chefes(h: Horda) -> int:
	return h.vivos.filter(func(z: Zumbi) -> bool: return z.has_node("Chefe")).size()


func _limpar(h: Horda) -> void:
	for z: Zumbi in h.vivos.duplicate():
		z.levar_dano(1e7)
		if not z.morto:  # ainda nascendo
			z._morrer()


func _por(id: int, p: Vector3) -> void:
	await la(id, "m.jogador.set('global_position', Vector3(%f, %f, %f))" % [p.x, p.y, p.z])


## Chefe parado e pronto em "onde", sem escolher golpe sozinho.
func _parado(h: HordaRede, nome: String, onde: Vector3) -> Zumbi:
	var z := h.nascer_chefe(nome, onde)
	(z.get_node("Chefe") as ChefeSolto)._espera = 9999.0
	z.fixo = true
	z._nascendo = 0.0
	z._espera_ataque = 9999.0
	await segundos(1.4)  # nos convidados ele ainda está saindo do chão
	z.global_position = onde
	await segundos(0.4)
	return z


## Espera o golpe acabar aqui e nos convidados (em máquina lenta o jogo deles anda mais devagar que o relógio).
func _acabou(ch: ChefeSolto, id_chefe: int, ids: Array) -> bool:
	var fim := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < fim:
		var parados := ch.golpe == ""
		for id: int in ids:
			parados = parados and await la(id, "z[%d].get_node('Chefe').golpe" % id_chefe) == ""
		if parados:
			return true
		await segundos(0.1)
	return false


func _dono(_net: bool) -> void:
	# --- tabela das ondas
	for n in range(1, HordaRede.CHEFE_DESDE):
		if not HordaRede.chefes_da_onda(n).is_empty():
			conferir("sem chefe antes da onda %d" % HordaRede.CHEFE_DESDE, false, n)
	conferir("primeira vez: 1 Encarregado; na seguinte, o Nó Fantasma", HordaRede.chefes_da_onda(7) == ["encarregado"]
		and HordaRede.chefes_da_onda(8).is_empty() and HordaRede.chefes_da_onda(10) == ["no_fantasma"])
	conferir("da 16 em diante toda onda tem chefe, no máximo 3", range(16, 80).all(func(n: int) -> bool:
		return HordaRede.chefes_da_onda(n).size() in [1, 2, 3]) and HordaRede.chefes_da_onda(28).size() == 3)

	rede.criar("Dono", true)
	await esperar(func() -> bool: return rede.na_sala(), 10.0)
	for k in 2:
		filhos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"-s", "tests/teste_multiplayer.gd", "--", "local", "convidado", "127.0.0.1", str(k)]))
	await esperar(func() -> bool: return rede.jogadores.size() == 3, 40.0)
	var a: int = rede.jogadores.keys()[1]
	var b: int = rede.jogadores.keys()[2]
	await la(a, "rede.pedir('coronel', true)")
	await la(b, "rede.pedir('gabi', true)")
	await esperar(func() -> bool: return rede.pode_comecar(), 5.0)
	rede.comecar()
	await esperar(func() -> bool: return rede.partida and rede.partida.valendo, 120.0)
	var p := rede.partida
	var m: Node3D = p.main
	var h: HordaRede = m.horda
	await esperar(func() -> bool: return p.remotos[a].chegou and p.remotos[b].chegou and h.nav_pronta, 15.0)
	h._t_dano = -9999.0
	for id in [a, b]:
		await la(id, "m.horda.set('_t_dano', -9999.0)")

	# --- entra no meio da onda 7
	h.faltam = 0
	_limpar(h)  # em máquina lenta a onda 1 já começou
	h.onda = 6
	h._t_pausa = 0.0
	await esperar(func() -> bool: return h.onda == 7, 5.0)
	var total := h.faltam + h.vivos.size()
	conferir("a onda 7 não começa pelo chefe", _quantos_chefes(h) == 0)
	h.faltam = int(h._chefes_onda[0]["em"])
	_limpar(h)
	h._t_spawn = 0.0
	conferir("o chefe nasce no meio da onda", await esperar(func() -> bool: return _quantos_chefes(h) == 1, 5.0) and total > 40, total)
	conferir("a horda não para por causa dele", not h.em_luta and await esperar(func() -> bool: return h.vivos.size() >= 3, 6.0))
	var solto: Zumbi = h.vivos.filter(func(z: Zumbi) -> bool: return z.has_node("Chefe"))[0]
	var sid: int = solto.get_meta("id_rede")
	await segundos(0.4)
	conferir("os convidados veem o mesmo chefe", await la(a, "z[%d].get_node('Chefe').qual" % sid) == "encarregado"
		and absf(float(await la(b, "z[%d].vida" % sid)) - solto.vida_max) < 2.0)
	# atravessa o mapa sozinho até um jogador (a pé, com portas e janelas)
	var de := solto.global_position
	var trazido := h.reposicionados
	conferir("anda pelo mapa até chegar em alguém", await esperar(func() -> bool:
		if not is_instance_valid(solto) or not is_instance_valid(solto.alvo):
			return false
		return solto.global_position.distance_to(solto.alvo.global_position) < 2.5, 45.0),
		[de, solto.global_position, h.reposicionados - trazido])
	h.faltam = 0
	h.esperando_inicio = true
	_limpar(h)
	await segundos(0.3)

	# --- golpes: cada PC confere o próprio jogador
	var c: Vector3 = m.jogador.global_position
	var mapa := h.get_world_3d().navigation_map
	var livre := func(q: Vector3) -> bool:  # chão aberto em volta
		for k in 8:
			var r := q + Vector3(3.5, 0, 0).rotated(Vector3.UP, TAU * k / 8.0)
			if NavigationServer3D.map_get_closest_point(mapa, r).distance_to(r) > 0.35:
				return false
			var ray := PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.5, 0), r + Vector3(0, 0.5, 0), 1)
			if not h.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				return false
		return true
	var praca := Vector3.INF
	for x in range(1, 88):
		for y in range(1, 56):
			var q := NavigationServer3D.map_get_closest_point(mapa, Vector3(x, 0, y))
			if q.y < 0.3 and Vector2(q.x - x, q.z - y).length() < 0.3 and q.distance_to(c) < praca.distance_to(c) and livre.call(q):
				praca = q
	conferir("achei um lugar aberto para os golpes", praca != Vector3.INF, praca)
	print("  praça ", praca)
	m.jogador.global_position = praca + Vector3(0, 0.05, 30)
	m.jogador.set_physics_process(false)
	await _por(a, praca + Vector3(3, 0.05, 0))
	await _por(b, praca + Vector3(0, 0.05, 3))
	await la(b, "m.jogador.set_physics_process(false)")
	await _por(b, praca + Vector3(0, 0.9, 3))  # no alto: como quem pulou
	var no := await _parado(h, "no_fantasma", praca)
	var nid: int = no.get_meta("id_rede")
	var ch: ChefeSolto = no.get_node("Chefe")
	for id in [a, b]:
		await la(id, "m.horda.set('vida_jogador', 100.0)")
		await la(id, "m.horda.set('_t_dano', 1.0)")
	ch._mandar("pulso_aviso")
	await segundos(0.3)
	conferir("o convidado vê o golpe", await la(a, "z[%d].get_node('Chefe').golpe" % nid) == "pulso_aviso"
		and await la(a, "z[%d].get_node('Chefe')._anel.visible" % nid) == true)
	var acabou := await _acabou(ch, nid, [a, b])
	var va: float = await la(a, "m.horda.vida_jogador")
	conferir("pulso pega em quem ficou no chão", absf(va - 78.0) < 1.0, va)
	conferir("e não pega em quem pulou", await la(b, "m.horda.vida_jogador") == 100.0)
	conferir("o golpe acaba sozinho nos dois lados", acabou)
	await la(a, "m.horda.set('vida_jogador', 100.0)")
	await la(a, "m.horda.set('_t_dano', 1.0)")
	ch._mandar("raio", praca + Vector3(3, 0, 0))
	await segundos(0.3)
	await _acabou(ch, nid, [a, b])
	va = await la(a, "m.horda.vida_jogador")
	conferir("raio pega em quem ficou no círculo", absf(va - 74.0) < 1.0, va)
	conferir("e só nele", await la(b, "m.horda.vida_jogador") == 100.0)

	# --- escolhe golpe sozinho contra o dono também, e parede protege
	conferir("enxerga quem está na frente e parede tapa", ch.ve(no.centro(), praca + Vector3(3, 0, 0)) and not ch.ve(no.centro(), praca + Vector3(60, 0, 0)))
	m.jogador.global_position = praca + Vector3(-3, 0.05, 0)
	h._t_alvo = 9999.0
	no.alvo = m.jogador
	ch._espera = 0.0
	conferir("ataca o dono da sala", await esperar(func() -> bool: return ch.golpe in ["pulso_aviso", "raio"], 2.0), ch.golpe)
	await esperar(func() -> bool: return ch.golpe == "", 5.0)
	ch._espera = 9999.0
	h._t_alvo = 0.0
	m.jogador.global_position = praca + Vector3(0, 0.05, 30)

	# --- anda, leva tiro de convidado e não perde membro
	var antes := no.vida
	await la(a, "z[%d].levar_dano_regioes({'perna_e': 400.0}, Vector3(0,0,1), 1.0)" % nid)
	await segundos(0.4)
	conferir("tiro do convidado tira vida", is_equal_approx(no.vida, antes - 300.0), [antes, no.vida])
	conferir("chefe não perde perna", no.soltos.is_empty() and not no.rastejando)
	var pts: int = m.progressao.pontos
	var pts_b: int = await la(b, "m.progressao.pontos")
	await la(a, "z[%d].levar_dano(1000000.0)" % nid)
	await segundos(0.6)
	conferir("morto pelo convidado: sai da onda e todos ganham pontos", h.vivos.is_empty() and m.progressao.pontos == pts + ChefeSolto.PONTOS
		and await la(b, "m.progressao.pontos") == pts_b + ChefeSolto.PONTOS)

	# --- apoio do Nó: escudo e cura iguais nos dois lados
	var no2 := await _parado(h, "no_fantasma", praca)
	var n2: int = no2.get_meta("id_rede")
	var c2: ChefeSolto = no2.get_node("Chefe")
	c2._t_apoio = 9999.0
	c2._t_copias = 9999.0
	var amigos: Array[Zumbi] = []
	for k in 2:
		var e := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, praca + Vector3(-1.5 + 3.0 * k, 0, -1.5))
		e.fixo = true
		e._espera_ataque = 9999.0
		amigos.append(e)
	await segundos(1.4)
	var e0: int = amigos[0].get_meta("id_rede")
	c2._mandar("apoio")
	conferir("o convidado vê que ele vai ajudar", await esperar(func() -> bool: return amigos[0].escudo_no != null and amigos[0].escudo_no.ligado(), 3.0))
	await segundos(0.3)
	conferir("escudo nos dois, aqui e no convidado", amigos[1].escudo_no.ligado() and await la(a, "z[%d].escudo_no.carga" % e0) > 0.0)
	conferir("ele não protege a si mesmo", no2.escudo_no == null)
	var v0 := amigos[0].vida
	await la(a, "z[%d].levar_dano_regioes({'tronco': %f}, Vector3(0,0,1), 1.0)" % [e0, amigos[0].escudo_no.carga * 0.5])
	await segundos(0.4)
	conferir("tiro do convidado gasta o escudo e não a vida", is_equal_approx(amigos[0].vida, v0)
		and amigos[0].escudo_no.ligado() and amigos[0].escudo_no.carga < amigos[0].escudo_no._carga_cheia * 0.6, amigos[0].escudo_no.carga)
	await la(a, "z[%d].levar_dano(100000.0)" % e0)
	await segundos(0.4)
	conferir("e quebra para todos", not amigos[0].escudo_no.ligado() and not amigos[0].morto
		and await la(b, "z[%d].escudo_no.carga" % e0) == 0.0)
	await la(a, "z[%d].levar_dano(%f)" % [e0, amigos[0].vida_max * 0.6])
	await segundos(0.4)
	var ferido := amigos[0].vida
	c2._mandar("apoio")
	await segundos(1.4)
	var la_vida: float = await la(b, "z[%d].vida" % e0)
	conferir("cura o ferido, e os convidados veem a mesma vida", ferido < v0 and amigos[0].vida > ferido + 1.0 and absf(la_vida - amigos[0].vida) < 1.0, [ferido, amigos[0].vida, la_vida])

	# --- cópias
	var onde := no2.global_position
	c2._mandar("copias")
	conferir("nascem 2 cópias", await esperar(func() -> bool: return c2.copias.size() == 2, 3.0), c2.copias.size())
	await segundos(0.8)
	if c2.copias.size() == 2:
		var cid: int = c2.copias[0].get_meta("id_rede")
		conferir("o convidado vê a cópia", await la(a, "z[%d].get_node('Chefe').qual" % cid) == "copia_no")
		var pl: Vector3 = await la(a, "z[%d].global_position" % n2)
		conferir("e o verdadeiro no mesmo lugar que aqui", pl.distance_to(no2.global_position) < 0.6, [onde, no2.global_position, pl])
		var pb: int = m.progressao.pontos
		await la(b, "z[%d].levar_dano(100000.0)" % cid)
		await segundos(0.4)
		conferir("a cópia cai fácil e não dá o prêmio do chefe", (not is_instance_valid(c2.copias[0]) or c2.copias[0].morto) and m.progressao.pontos == pb)
		no2.levar_dano(1e7)
		await segundos(0.5)
		conferir("sem o verdadeiro as outras somem", _quantos_chefes(h) == 0)
		conferir("e nos convidados também", await la(a, "m.horda.vivos.size()") == h.vivos.size(), [h.vivos.size()])
	_limpar(h)
	await segundos(0.5)

	# --- investida e bolsa das costas
	var en := await _parado(h, "encarregado", praca + Vector3(-2.5, 0, 0))
	var eid: int = en.get_meta("id_rede")
	var ce: ChefeSolto = en.get_node("Chefe")
	await la(a, "m.horda.set('vida_jogador', 100.0)")
	await la(a, "m.horda.set('_t_dano', 1.0)")
	en.alvo = p.remotos[a]
	h._t_alvo = 9999.0
	ce._mandar("aviso")
	conferir("investida corre", await esperar(func() -> bool: return ce.golpe == "corre", 2.0))
	await esperar(func() -> bool: return ce.golpe in ["preso", "tonto"], 3.0)
	await segundos(0.6)
	va = await la(a, "m.horda.vida_jogador")
	conferir("investida machuca o convidado no caminho", absf(va - 70.0) < 1.0, va)
	conferir("depois ele fica exposto (x2) para todos", en.mult_dano == 2.0 and await la(a, "z[%d].mult_dano" % eid) == 2.0, [ce.golpe, en.mult_dano])
	await esperar(func() -> bool: return ce.golpe == "", 5.0)
	conferir("e volta a perseguir", ce.golpe == "" and en.ritmo == 1.0)
	en.levar_dano(1e7)
	await segundos(0.3)
	h._t_alvo = 0.0
	h.esperando_inicio = false
	h._t_pausa = 0.2
	conferir("a onda seguinte vem normal", await esperar(func() -> bool: return h.onda == 8, 5.0))
