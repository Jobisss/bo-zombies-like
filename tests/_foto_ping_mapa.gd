extends SceneTree
## Fotos do Ping no térreo (não é teste): no pedestal da Arena, seguindo o jogador e no elevador.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_ping_mapa.gd -- <saida>
func _foto(main: Node, saida: String, nome: String, de: Vector3, para: Vector3) -> void:
	main.jogador.global_position = de - Vector3(0, 1.6, 0)
	main.jogador.look_at(Vector3(para.x, main.jogador.global_position.y, para.z), Vector3.UP)
	main.jogador.camera.look_at(para)
	for k in 8: await process_frame
	root.get_texture().get_image().save_jpg(saida.path_join(nome + ".jpg"), 0.85)
	var rs := RenderingServer
	print("VISTA %s draws=%d" % [nome, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _esperar(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await process_frame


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
	main.jogador.travado = true
	main.jogador.set_physics_process(false)
	main.atirador.visible = false
	var m = main.missao
	m.definir_energia(true)
	m._ir_para(7)
	m._mostrar_encaixe(true)
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	m.soltar_ping()
	await _esperar(1.0)
	await _foto(main, saida, "g1_ping_livre", Vector3(76.0, 1.6, 31.5), Vector3(76.0, 1.0, 27.0))
	m.ping.estado = "seguir"
	main.jogador.global_position = Vector3(78.0, 0.0, 46.0)
	await _esperar(3.0)
	await _foto(main, saida, "g2_ping_segue", Vector3(78.0, 1.6, 52.0), Vector3(78.0, 0.8, 44.0))
	m.progressao.abrir_pela_missao(m.progressao.porta_entre("Arena", "Retorno"))
	main.jogador.global_position = Vector3(78.0, 0.0, 49.0)
	m._vencer()
	await _esperar(8.0)
	await _foto(main, saida, "g3_ping_elevador", Vector3(78.0, 1.6, 50.0), Vector3(78.0, 1.1, 56.0))
	quit()
