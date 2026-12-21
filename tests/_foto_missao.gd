extends SceneTree
## Fotos da etapa 2 (não é teste): HUD do objetivo, marcador, roteador da Bitonet, Retransmissor.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_missao.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	var m: Missao = main.missao
	var fotos := [
		["m1_salao_sem_energia", Vector3(22, 0, 30), Vector3(18.6, 1.0, 26.4), ""],
		["m2_roteador_fibra", Vector3(10.2, 0, 28.6), Vector3(10.2, 1.1, 31.4), ""],
		["m3_pap_estudio", Vector3(19, 0, 7.6), Vector3(19, 1.0, 5.3), "energia"],
		["m4_chefe", Vector3(46, 0, 20), Vector3(52, 1.2, 24), "chefe"],
	]
	for f in fotos:
		if f[3] == "energia":
			m.definir_energia(true)
			for k in 90: await process_frame
			main.perks.ganhar("Fibra Blindada")
			main.perks.ganhar("Ping Baixo")
		if f[3] == "chefe":
			m.contagem = -1.0
			m._chamar_chefe("encarregado")
			for k in 120: await process_frame
		j.global_position = f[1]
		j.look_at(Vector3(f[2].x, j.global_position.y, f[2].z), Vector3.UP)
		j.camera.look_at(f[2])
		for k in 20: await process_frame
		root.get_texture().get_image().save_png(saida.path_join(f[0] + ".png"))
		print("FOTO ", f[0])
	quit()
