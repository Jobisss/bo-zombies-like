extends "res://tests/teste_chefes_horda.gd"
## godot --headless --path . -s tests/teste_rebote.gd

func _dono(_net: bool) -> void:
	for n in range(1, 25):
		if "rebote" in HordaRede.chefes_da_onda(n):
			conferir("não aparece antes da 25", false)
	conferir("Rebote estreia e entra no rodízio", HordaRede.chefes_da_onda(25) == ["rebote", "no_fantasma"]
		and HordaRede.chefes_da_onda(26) == ["encarregado"] and HordaRede.chefes_da_onda(27) == ["rebote"]
		and HordaRede.chefes_da_onda(28) == ["no_fantasma", "encarregado", "rebote"])
	rede.criar("Dono", true)
	if not await esperar(func() -> bool: return rede.na_sala(), 8.0):
		conferir("sala de teste", false)
		return
	for k in 2:
		var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "tests/teste_multiplayer.gd", "--", "local", "convidado", "127.0.0.1", str(k)]
		if OS.has_environment("ONDA_LOG"):
			args = ["--log-file", OS.get_environment("ONDA_LOG") + str(k) + ".log"] + args
		filhos.append(OS.create_process(OS.get_executable_path(), args))
	if not await esperar(func() -> bool: return rede.jogadores.size() == 3, 40.0):
		conferir("entrada dos convidados", false)
		return
	var a: int = rede.jogadores.keys()[1]
	var b: int = rede.jogadores.keys()[2]
	await la(a, "rede.pedir('coronel', true)")
	await la(b, "rede.pedir('gabi', true)")
	await esperar(func() -> bool: return rede.pode_comecar(), 5.0)
	rede.comecar()
	if not await esperar(func() -> bool: return rede.partida and rede.partida.valendo, 120.0):
		conferir("iniciar partida", false)
		return
	var p := rede.partida
	var h: HordaRede = p.main.horda
	await esperar(func() -> bool: return p.remotos[a].chegou and p.remotos[b].chegou and h.nav_pronta, 15.0)
	h.onda = 24
	h.faltam = 0
	_limpar(h)
	h._t_pausa = 0
	await esperar(func() -> bool: return h.onda == 25, 6.0)
	h.faltam = int(h._chefes_onda[0]["em"])
	_limpar(h)
	h._t_spawn = 0.0
	var nasceu := await esperar(func() -> bool: return _quantos_chefes(h) == 1, 6.0)
	h.esperando_inicio = true
	conferir("Rebote nasce no meio da onda 25", nasceu and h.vivos[0].rebote != null)
	if not nasceu or not h.vivos[0].rebote:
		return
	var s: Zumbi = h.vivos[0]
	var c := s.get_node("Chefe") as ChefeSolto
	var id: int = s.get_meta("id_rede")
	c._espera = 999.0
	s.fixo = true
	s._espera_ataque = 999.0
	s.na_janela = Vector3.INF
	await segundos(1.6)
	conferir("vida escala com onda e três jogadores", is_equal_approx(s.vida_max, Horda.vida_onda(25) * 8.0 * 1.8))
	for conv in [a, b]:
		conferir("convidado recebe Rebote e escudo", await la(conv, "z.has(%d) and z[%d].rebote != null" % [id, id]) == true)
		await la(conv, "m.jogador.set_physics_process(false)")
	var j := h.jogador
	j.set_physics_process(false)
	# Plataforma acima da horda, sem mesas, NPCs ou janelas no caminho.
	var pe := Vector3(25, 24.05, 30)
	var piso := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(40, .1, 40)
	forma.shape = caixa
	piso.add_child(forma)
	h.add_child(piso)
	piso.global_position = pe - Vector3.UP * .10
	s.global_position = pe
	s.alvo = j
	s.rotation.y = 0
	j.global_position = pe + Vector3.FORWARD * 6.0
	h.vida_jogador = 100
	h._t_dano = 1
	await segundos(.5)
	c._mandar("guarda", j.global_position)
	await segundos(.2)
	conferir("duas batidas antes da reflexão", s.rebote.placa.collision_layer == 0)
	await segundos(.65)
	conferir("defesa visível nos clientes", await la(a, "z[%d].rebote.placa.collision_layer" % id) == Zumbi.CAMADA_ACERTO)
	var origem := j.camera.global_position
	var alvo := s.rebote.placa.global_position
	var alvos := {}
	for k in 6:
		p.main.atirador._raio(origem, origem.direction_to(alvo), 14.0, 12.0, 1, alvos, false)
	conferir("escudo intercepta os bagos", alvos.is_empty() and s.rebote._resta > 0)
	await segundos(.5)
	conferir("apenas 20 de retorno por rajada", is_equal_approx(h.vida_jogador, 80.0), h.vida_jogador)
	h._t_dano = 1
	p.main.atirador._raio(origem, origem.direction_to(alvo), 14.0, 30.0, 0, alvos, false)
	j.global_position.x += 1.6
	await segundos(.5)
	conferir("desvio evita o retorno", is_equal_approx(h.vida_jogador, 80.0))
	var costas := {}
	p.main.atirador._raio(pe + Vector3(0, 1, 3), Vector3.FORWARD, 12.0, 20.0, 0, costas, false)
	conferir("a placa não protege as costas", costas.has(s))
	conferir("golpe de perto bate na placa pela frente", SargentoRebote.segura(s, origem) and not SargentoRebote.segura(s, pe + Vector3(0, 1, 3)))
	await _pronto(c, id, [a, b])

	# --- bumerangue
	j.global_position = pe + Vector3.FORWARD * 6.0
	_curar(h)
	c._mandar("mira", j.global_position)
	await esperar(func() -> bool: return s.rebote.voo == "ida", 3.0)
	conferir("escudo solto, corpo vulnerável", s.rebote.placa.collision_layer == 0)
	var antes := s.vida
	await la(b, "z[%d].levar_dano_regioes({'tronco': 30.0})" % id)
	conferir("bumerangue acerta na ida", await esperar(func() -> bool: return is_equal_approx(h.vida_jogador, 78.0), 2.0), h.vida_jogador)
	await esperar(func() -> bool: return s.rebote.voo == "ar", 3.0)
	conferir("o convidado acerta o tronco", s.vida < antes)
	await _pronto(c, id, [a, b])
	conferir("e de novo na volta", is_equal_approx(h.vida_jogador, 56.0), h.vida_jogador)
	conferir("recupera o escudo", s.rebote.voo == "")

	_curar(h)
	c._mandar("mira", j.global_position)
	await _pisca(func() -> void: j.agachado = c.golpe != "", c)
	j.agachado = false
	conferir("agachado passa por cima na ida e na volta", is_equal_approx(h.vida_jogador, 100.0), h.vida_jogador)
	await _pronto(c, id, [a, b])

	j.global_position = pe + Vector3(-3, 0, -7)
	_curar(h)
	c._mandar("mira", j.global_position)
	await _pisca(func() -> void: _andar(j, Vector3(4.5, 0, 0)) if s.rebote.voo in ["", "ida"] else _andar(j, Vector3.ZERO), c, "volta")
	conferir("pega quem anda reto", h.vida_jogador < 79.0, h.vida_jogador)
	await _pronto(c, id, [a, b])

	j.global_position = pe + Vector3(-3, 0, -7)
	_curar(h)
	c._mandar("mira", j.global_position)
	await _pisca(func() -> void: _andar(j, Vector3(0.0 if s.rebote.voo == "ida" else (2.0 if c.golpe == "mira" else -2.0), 0, 0)), c, "volta")
	conferir("mudar de direção desvia da ida", is_equal_approx(h.vida_jogador, 100.0), h.vida_jogador)
	await _pisca(func() -> void: _andar(j, Vector3.ZERO), c)
	conferir("e quem para ali leva a volta", is_equal_approx(h.vida_jogador, 78.0), h.vida_jogador)
	await _pronto(c, id, [a, b])

	var obstaculo := StaticBody3D.new()
	var folha := CollisionShape3D.new()
	var bloco := BoxShape3D.new()
	bloco.size = Vector3(6, 6, .2)
	folha.shape = bloco
	obstaculo.collision_layer = Interativos.CAMADA_PORTA
	obstaculo.add_child(folha)
	h.add_child(obstaculo)
	obstaculo.global_position = pe + Vector3(0, 2, -3)
	await segundos(.1)
	conferir("porta interrompe o arco de salto", not s.rebote._pouso(pe + Vector3.FORWARD * 12.0).is_finite())
	j.global_position = pe + Vector3.FORWARD * 7.0
	_curar(h)
	c._mandar("mira", j.global_position)
	await esperar(func() -> bool: return s.rebote.voo == "ar", 4.0)
	conferir("bumerangue volta antes da porta", s.rebote.placa.global_position.z > pe.z - 3.0, s.rebote.placa.global_position)
	await _pronto(c, id, [a, b])
	conferir("e a porta protege", is_equal_approx(h.vida_jogador, 100.0), h.vida_jogador)
	obstaculo.queue_free()

	# --- guarda acompanha quem dá a volta andando
	s.fixo = false
	c._mandar("guarda", j.global_position)
	await segundos(.8)
	var giro := s.rotation.y
	j.global_position = pe + Vector3(6, 0, 0)
	await segundos(1.0)
	var virou := absf(angle_difference(giro, s.rotation.y))
	conferir("a guarda vira devagar e avança", virou > .6 and virou < 1.4 and s.global_position.distance_to(pe) > .5, [virou, s.global_position])
	await _pronto(c, id, [a, b])
	s.fixo = true
	s.global_position = pe

	# --- fúria e salto
	s.vida = s.vida_max * .29
	conferir("ruge ao entrar em fúria", await esperar(func() -> bool: return c.golpe == "furia", 2.0))
	await segundos(.4)
	conferir("fúria local e remota abaixo dos 30%", is_equal_approx(s.ritmo, 1.3) and await la(a, "z[%d].rebote.furia" % id) == true)
	await _pronto(c, id, [a, b])
	_curar(h)
	_andar(j, Vector3.ZERO)
	j.global_position = pe + Vector3.FORWARD * 12.0
	s.alvo = j
	c._espera = 0.0
	conferir("mira o salto acima de 10m", await esperar(func() -> bool: return c.golpe == "salto", 2.0), c.golpe)
	await esperar(func() -> bool: return c.t_golpe > SargentoRebote.AVISO + .35, 3.0)
	conferir("salto tem arco", s.global_position.y > pe.y + .3, s.global_position)
	# entra na frente dele no meio do voo: antes isso cancelava o golpe
	j.global_position = pe + Vector3.FORWARD * 9.0
	await _pronto(c, id, [a, b])
	conferir("pouso causa 32 de dano, mesmo com alguém no caminho", is_equal_approx(h.vida_jogador, 68.0), [s.global_position, h.vida_jogador])
	conferir("fúria encurta a espera", SargentoRebote.ESPERA_FURIA < SargentoRebote.ESPERA)
	for pulando in [false, true]:
		s.global_position = pe
		j.global_position = pe + Vector3(4.0, .6 if pulando else 0.0, -10.0)
		_curar(h)
		c._mandar("salto", pe + Vector3(0, .04, -10.0))
		await _pronto(c, id, [a, b])
		conferir("onda do pouso: %s" % ("quem pula escapa" if pulando else "14 em quem ficou no chão"),
			is_equal_approx(h.vida_jogador, 100.0 if pulando else 86.0), h.vida_jogador)
	s.levar_dano(1e9)
	await segundos(.4)
	conferir("morte larga o escudo em todos os PCs", s.rebote.placa.collision_layer == 0 and not s.rebote._faixa.visible and await la(a, "z.has(%d)" % id) == false)


func _curar(h: HordaRede) -> void:
	h.vida_jogador = 100
	h._t_dano = 1


func _andar(j: Jogador, vel: Vector3) -> void:
	j.velocity = vel
	j.global_position += vel * root.get_process_delta_time()


## Roda "faz" a cada quadro até o golpe acabar (ou chegar em "ate").
func _pisca(faz: Callable, c: ChefeSolto, ate := "") -> void:
	var fim := Time.get_ticks_msec() + 12000
	while c.golpe != ate and Time.get_ticks_msec() < fim:
		faz.call()
		await process_frame


## Espera o golpe acabar em todos e não deixa ele escolher outro sozinho.
func _pronto(c: ChefeSolto, id: int, ids: Array) -> void:
	await esperar(func() -> bool: return c.golpe == "", 12.0)
	c._espera = 999.0
	await _acabou(c, id, ids)
	c._espera = 999.0
