extends SceneTree
## Fotos da Pong (não é teste): saindo junto com o Ping no pedestal da Arena, e o PONG! curando.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_pong.gd -- <saida>
func _mirar(main: Node, de: Vector3, para: Vector3) -> void:
	main.jogador.global_position = de - Vector3(0, 1.6, 0)
	main.jogador.look_at(Vector3(para.x, main.jogador.global_position.y, para.z), Vector3.UP)
	main.jogador.camera.look_at(para)


func _salvar(saida: String, nome: String) -> void:
	root.get_texture().get_image().save_jpg(saida.path_join(nome + ".jpg"), 0.85)
	var rs := RenderingServer
	print("VISTA %s draws=%d" % [nome, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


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
	var m: Missao = main.missao
	main.horda.ligada = false
	_mirar(main, Vector3(75.2, 1.7, 31.5), Vector3(75.4, 1.3, 27.2))
	m.soltar_ping()
	for k in 40: await process_frame
	_salvar(saida, "1_ping_e_pong")
	# PONG! curando
	var p: PongNpc = m.pong
	p.global_position = Vector3(77.5, 0.1, 28.8)
	p.rotation.y = PI * 0.8
	m.ping.global_position = Vector3(73.5, 0.1, 28.5)
	_mirar(main, Vector3(75.5, 1.7, 33.5), Vector3(76, 1.0, 29))
	main.horda.vida_jogador = 30.0
	for k in 10: await process_frame
	p.curar()
	Engine.time_scale = 0.03
	for k in 12: await process_frame
	_salvar(saida, "2_pong_cura")
	Engine.time_scale = 1.0
	quit()
