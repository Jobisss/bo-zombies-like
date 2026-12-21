extends SceneTree
## Fotos da etapa 5 (não é teste): portinhola aberta, coração no teclado, patinha, placas.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_balanco.gd -- <saida>
func _foto(main: Node, saida: String, nome: String, de: Vector3, para: Vector3) -> void:
	main.jogador.global_position = de - Vector3(0, 1.6, 0)
	main.jogador.look_at(Vector3(para.x, main.jogador.global_position.y, para.z), Vector3.UP)
	main.jogador.camera.look_at(para)
	for k in 6: await process_frame
	root.get_texture().get_image().save_jpg(saida.path_join(nome + ".jpg"), 0.85)
	var rs := RenderingServer
	var alvo: Dictionary = main.cenas._alvo_na_frente()
	print("VISTA %s draws=%d alvo=%s" % [nome, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), alvo.get("id", "-")])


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
	var s: Segredos = main.segredos
	m.definir_energia(true)
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	await _foto(main, saida, "b1_katana_noc", Vector3(49.0, 1.6, 3.0), Vector3(49.0, 1.4, 0.2))
	await _foto(main, saida, "b2_metralhaping_patio", Vector3(47.5, 1.6, 35.0), Vector3(47.5, 1.4, 32.2))
	await _foto(main, saida, "b3_retorno", Vector3(68.0, 1.6, 50.0), Vector3(64.2, 1.3, 47.0))
	quit()
