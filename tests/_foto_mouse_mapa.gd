extends SceneTree
## Mouse Bumerangue no mapa de verdade, com zumbis na frente (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 \
##   -s tests/_foto_mouse_mapa.gd -- <mapa> <pasta>


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar(a[0])
	await process_frame
	var t0 := Time.get_ticks_msec()
	# sem desenhar enquanto carrega: bem mais rápido
	RenderingServer.render_loop_enabled = false
	main._entrar_no_teste()
	var h: Horda = main.horda
	while (not h.nav_pronta or main.luz_assada.assando()) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	h.alternar()
	h.vida_jogador = 1e9
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(18.0, 0.0, 27.0)
	j.olhar_para(Vector3(30, 1.2, 18))
	for i in 3:
		var z := h.nascer(0, false, Vector3(23.4 + i * 1.3, 0.05, 23.4 - i * 1.2))
		z._nascendo = 0.01
		z.set_physics_process(false)
		z.rotation.y = atan2(12.0, -9.0)
	var at: Atirador = main.atirador
	at.possui[at.indice_de(Atirador.ID_MOUSE)] = true
	at.trocar_para(at.indice_de(Atirador.ID_MOUSE))
	for i in 170:
		await process_frame
	RenderingServer.render_loop_enabled = true
	await _foto(a[1], "0_parado")
	at._disparar()
	for q in 60:
		await process_frame
		if q in [2, 5, 9, 16, 24, 34, 44]:
			await _foto(a[1], "1_voo_%02d" % q)
		if not at._voo_mouse.em_voo:
			break
	await _foto(a[1], "2_pegou")
	quit()


func _foto(pasta: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	var rs := RenderingServer
	print("FOTO %s draws=%d" % [nome, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
