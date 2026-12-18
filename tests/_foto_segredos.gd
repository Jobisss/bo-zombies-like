extends SceneTree
## Fotos da etapa 5 (não é teste): portinhola aberta, coração no teclado, patinha, placas.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_segredos.gd -- <saida>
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
	# objetos das secundárias (mira de quem chega perto)
	await _foto(main, saida, "s1_fita", Vector3(30.0, 1.6, 10.4), Vector3(31.0, 0.85, 10.6))
	await _foto(main, saida, "s2_log", Vector3(59.0, 1.6, 2.4), Vector3(59.0, 0.85, 0.95))
	await _foto(main, saida, "s3_portinhola_fechada", Vector3(36.6, 1.6, 2.4), Vector3(36.6, 1.1, 0.2))
	s.abrir_portinhola()
	await _esperar(1.0)
	await _foto(main, saida, "s4_portinhola_aberta", Vector3(36.0, 1.5, 1.7), Vector3(36.6, 1.0, 0.2))
	await _foto(main, saida, "s5_teclado_jjjj", Vector3(29.2, 1.5, 29.0), Vector3(29.2, 1.1, 27.6))
	m.soltar_ping()
	await _esperar(0.3)
	await _foto(main, saida, "s6_teclado_coracao", Vector3(29.2, 1.5, 29.0), Vector3(29.2, 1.1, 27.6))
	s.achar_gato()
	await _esperar(0.8)
	await _foto(main, saida, "s7_patinha_hud", Vector3(12.5, 1.6, 45.0), Vector3(10.5, 0.5, 42.6))
	# placas de direção
	await _foto(main, saida, "s8_placas_galpao", Vector3(53.5, 1.7, 17.0), Vector3(50.5, 2.3, 12.0))
	await _foto(main, saida, "s9_placas_copa", Vector3(9.0, 1.7, 6.0), Vector3(14.0, 2.3, 7.5))
	await _foto(main, saida, "s10_placa_retorno", Vector3(78.0, 1.7, 45.5), Vector3(76.0, 2.3, 40.0))
	quit()
