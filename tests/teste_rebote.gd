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
	await _acabou(c, id, [a,b])
	j.global_position = pe + Vector3.FORWARD * 6.0
	h._t_dano = 1
	h.vida_jogador = 100
	c._mandar("bumerangue", j.global_position + Vector3.UP)
	await segundos(1.0)
	conferir("escudo solto, corpo vulnerável", s.rebote._soltou and s.rebote.placa.collision_layer == 0)
	var antes := s.vida
	await la(b, "z[%d].levar_dano_regioes({'tronco': 30.0})" % id)
	await segundos(.6)
	conferir("o convidado acerta o tronco", s.vida < antes)
	conferir("bumerangue acerta na ida", h.vida_jogador <= 78.1, h.vida_jogador)
	await _acabou(c, id, [a,b])
	conferir("recupera o escudo", not s.rebote._soltou)
	# Sai da linha de ida e cruza a curva na volta.
	var mira := pe + Vector3(0, 1.05, -9)
	j.global_position = pe + Vector3(4, 0, -5)
	h.vida_jogador = 100
	h._t_dano = 1
	c._mandar("bumerangue", mira)
	var voltou := await esperar(func() -> bool: return s.rebote._retorno, 3.0)
	conferir("desvia da ida sem dano", voltou and is_equal_approx(h.vida_jogador, 100))
	j.global_position = pe + Vector3(1.15, 0, -5.5)
	await _acabou(c, id, [a,b])
	conferir("a curva de volta acerta uma vez", is_equal_approx(h.vida_jogador, 78.0), h.vida_jogador)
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
	c._mandar("bumerangue", mira)
	await esperar(func() -> bool: return s.rebote._retorno, 3.0)
	conferir("bumerangue volta antes da porta", s.rebote._retorno and s.rebote._inicio.z > pe.z - 3.0)
	await _acabou(c, id, [a,b])
	obstaculo.queue_free()
	s.vida = s.vida_max * .29
	await segundos(.4)
	conferir("fúria local e remota abaixo dos 30%", is_equal_approx(s.ritmo, 1.3) and await la(a, "z[%d].rebote.furia" % id) == true)
	h.vida_jogador = 100
	h._t_dano = 1
	j.global_position = pe + Vector3.FORWARD * 12.0
	s.alvo = j
	c._espera = 0.0
	var saltou := await esperar(func() -> bool: return c.golpe == "salto", 2.0)
	conferir("mira o salto acima de 10m", saltou, c.golpe)
	if saltou:
		await segundos(1.4)
		conferir("salto tem arco", s.global_position.y > pe.y + .3, s.global_position)
		await segundos(.7)
		conferir("pouso causa 32 de dano", is_equal_approx(h.vida_jogador, 68.0), [s.global_position, h.vida_jogador])
		await _acabou(c, id, [a,b])
		conferir("fúria encurta a espera", c._espera <= 3.5)
	s.levar_dano(1e9)
	await segundos(.4)
	conferir("morte limpa o escudo em todos os PCs", not s.rebote.visible and await la(a, "z.has(%d)" % id) == false)
