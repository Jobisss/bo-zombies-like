extends SceneTree
## Fotos da Caixa da Bitonet no estande e das criaturas vindo do fundo (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_caixa.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.abrir_estande()
	main.horda.ligada = false
	await create_timer(1.0).timeout
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var loja: Loja = main.loja
	var cx := loja.caixa
	var no: Node3D = cx.baus[0]["no"]
	var frente := no.global_basis.z.normalized()
	var alvo := no.global_position + Vector3(0, 0.7, 0)
	var olho := no.global_position + frente * 2.0 + Vector3(0, 1.62, 0) + no.global_basis.x * 0.6
	j.global_position = olho - Vector3(0, 1.62, 0)
	var d := alvo - olho
	j.rotation.y = atan2(-d.x, -d.z)
	j._inclinacao = atan2(d.y, Vector2(d.x, d.z).length())
	for k in 20: await process_frame
	root.get_texture().get_image().save_png(saida.path_join("1_fechada.png"))
	print("aviso: ", loja.texto_do_aviso(loja._perto)[0])
	loja.usar(loja._perto)
	await create_timer(1.2).timeout
	root.get_texture().get_image().save_png(saida.path_join("2_girando.png"))
	await create_timer(2.4).timeout
	root.get_texture().get_image().save_png(saida.path_join("3_sorteada.png"))
	print("sorteada: ", loja.atirador.armas[cx.sorteada]["nome"], " | ", loja.texto_do_aviso(loja._perto)[0])
	loja.usar(loja._perto)
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png(saida.path_join("4_na_mao.png"))
	# criaturas vindo do fundo do corredor
	j.global_position = Vector3(0, 0.05, -2)
	j.rotation.y = 0.0
	j._inclinacao = -0.05
	main.horda.ligada = true
	for k in 4:
		main.horda.nascer(k, false, main.progressao.pontos_ativos()[k % 2]["pos"])
	await create_timer(6.0).timeout
	root.get_texture().get_image().save_png(saida.path_join("5_horda.png"))
	print("vivos: ", main.horda.vivos.size())
	quit()
