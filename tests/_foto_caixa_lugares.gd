extends SceneTree
## Fotos de cada lugar da Caixa da Bitonet no térreo (ativa) e um marcador (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_caixa_lugares.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 30: await process_frame
	main.horda.ligada = false
	var cx: CaixaBitonet = main.loja.caixa
	for k in cx.baus.size():
		cx.ativo = k
		cx._colocar_feixe()
		cx._atualizar_ativos()
		var no: Node3D = cx.baus[k]["no"]
		var frente := no.global_basis.z
		var de := no.global_position + frente * 3.2 + Vector3.UP * 1.7
		var para := no.global_position + Vector3.UP * 0.4
		main.jogador.global_position = de - Vector3(0, 1.6, 0)
		main.jogador.look_at(Vector3(para.x, main.jogador.global_position.y, para.z), Vector3.UP)
		main.jogador.camera.look_at(para)
		for f in 8: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join("lugar_%d.jpg" % k), 0.8)
	# um marcador visto de perto
	cx.ativo = 0
	cx._atualizar_ativos()
	var no2: Node3D = cx.baus[1]["no"]
	var de2 := no2.global_position + no2.global_basis.z * 1.6 + Vector3.UP * 1.7
	main.jogador.global_position = de2 - Vector3(0, 1.6, 0)
	main.jogador.look_at(Vector3(no2.global_position.x, main.jogador.global_position.y, no2.global_position.z), Vector3.UP)
	main.jogador.camera.look_at(no2.global_position)
	print("MARCA ", cx.baus[1]["marca"].visible, " ", cx.baus[1]["marca"].global_position)
	for f in 8: await process_frame
	root.get_texture().get_image().save_jpg(saida.path_join("marcador.jpg"), 0.85)
	quit()
