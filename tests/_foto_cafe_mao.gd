extends SceneTree
## Fotos da Xícara Escaldante na mão, no estande (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_cafe_mao.gd -- <pasta> [nível do turbo]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0]
	var nivel := int(args[1]) if args.size() > 1 else 0
	DirAccess.make_dir_recursive_absolute(pasta)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.abrir_estande()
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	await create_timer(1.0).timeout
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 2)
	j.olhar_para(Vector3(0, 1.1, -6))
	var at: Atirador = main.atirador
	var i := at.indice_de(Atirador.ID_CAFE)
	at.trocar_para(i)
	for n in nivel:
		Turbo.subir(at.armas[i])
	at.vestir_turbo()
	await create_timer(0.7).timeout
	at.set_process(false)
	await _foto(pasta, "parada_%d" % nivel)
	if "_gole" in at:
		for g in [0.3, 0.55]:
			at._gole = g
			for k in 30:
				at._animar_modelo(0.0001 if k > 0 else 0.0, 0.0)
				at._modelo.position = at._modelo.position
			await _foto(pasta, "gole_%d_%d" % [nivel, int(g * 100)])
		at._gole = -1.0
	at.municao[i]["pente"] = 0
	at.recarregando = true
	at._duracao_passo_recarga = 1.0
	for g in [0.55]:
		at._tempo_recarga = 1.0 - g
		for k in 30:
			at._animar_modelo(0.02, 0.0)
		await _foto(pasta, "servindo_%d_%d" % [nivel, int(g * 100)])
	quit()


func _foto(pasta: String, nome: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
