extends SceneTree
## Fotos dos chefes no meio da horda (Multiplayer Endless), sozinho na sala. Uso:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_chefes_horda.gd -- <pasta>

var saida := ""


func _initialize() -> void:
	_rodar.call_deferred()


func _quadros(n: int) -> void:
	for k in n:
		await process_frame


func _foto(nome: String) -> void:
	await _quadros(3)
	root.get_texture().get_image().save_jpg(saida.path_join(nome + ".jpg"), 0.88)
	print("%s draws=%d tris=%d" % [nome, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


func _rodar() -> void:
	saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var rede := Rede.pegar(self)
	rede.criar("Rafa", true)
	await _quadros(5)
	rede.pedir("bia", true)
	rede.comecar()
	while rede.partida == null or not rede.partida.valendo:
		await process_frame
	var m: Node3D = rede.partida.main
	var h: HordaRede = m.horda
	h._t_dano = -9999.0
	h.esperando_inicio = true
	h.onda = 10
	m.jogador.travado = true
	m.jogador.set_physics_process(false)
	var praca := Vector3(18, 0, 35)
	m.jogador.global_position = praca + Vector3(0, 0.02, 4.5)
	m.jogador.rotation.y = 0.0
	m.jogador.definir_inclinacao(-0.08)
	for k in 5:
		h.nascer([0, 1, 0, 3, 0][k], k == 1, praca + Vector3(k * 1.3 - 2.6, 0, -2.5))
	var t := Time.get_ticks_usec()
	var en := h.nascer_chefe("encarregado", praca + Vector3(-1.4, 0, 0))
	print("nascer encarregado: %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	t = Time.get_ticks_usec()
	var no := h.nascer_chefe("no_fantasma", praca + Vector3(1.4, 0, 0))
	print("nascer nó: %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	for z: Zumbi in h.vivos:
		z._nascendo = 0.02
		z.fixo = true
		z._espera_ataque = 9999.0
		z.alvo = m.jogador
	var ce: ChefeSolto = en.get_node("Chefe")
	var cn: ChefeSolto = no.get_node("Chefe")
	ce._espera = 9999.0
	cn._espera = 9999.0
	await create_timer(2.5).timeout
	await _foto("1_na_horda")
	cn.comecar("pulso", Vector3.ZERO)
	await create_timer(0.35).timeout
	await _foto("2_pulso")
	cn.comecar("raio", praca + Vector3(0.2, 0, 1.6))
	await create_timer(0.7).timeout
	await _foto("3_raio_aviso")
	cn.comecar("", Vector3.ZERO)
	ce.comecar("preso", Vector3.ZERO)
	await create_timer(0.4).timeout
	await _foto("4_preso")
	cn._t_copias = 9999.0
	for k in 2:  # dois na frente, para ver o escudo de perto
		h.vivos[k].global_position = praca + Vector3(-0.9 + k * 1.1, 0, 1.6 - k)
	cn.comecar("apoio", Vector3.ZERO)
	await create_timer(0.75).timeout
	await _foto("5_apoio_cabo")
	await create_timer(1.0).timeout
	await _foto("6_escudos")
	h.vivos[0].levar_dano(1e5)
	await create_timer(0.08).timeout
	await _foto("6b_quebra")
	ce.comecar("", Vector3.ZERO)
	en._morrer()
	cn.comecar("copias", Vector3.ZERO)
	await create_timer(1.5).timeout
	for c in cn.copias:
		c.fixo = true
	await _foto("7_copias")
	quit()
