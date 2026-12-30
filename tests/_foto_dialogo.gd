extends SceneTree
## Fotos da história do mapa 1 (precisa de janela, não roda com --headless):
## godot --path . --resolution 1280x720 -s tests/_foto_dialogo.gd -- <pasta de saída>

var saida := "user://"


func _initialize() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		saida = OS.get_cmdline_user_args()[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main._entrar_no_teste()
	var ce: Cenas = main.cenas
	var j: Jogador = main.jogador
	await create_timer(1.2).timeout
	await _foto("hist_1_acordando.png")
	await create_timer(2.8).timeout
	for k in 3:
		ce.dialogo.avancar()
	await _foto("hist_2_colega1.png")
	for k in 30:
		ce.dialogo.avancar()
	await create_timer(0.5).timeout
	_ir(j, Vector3(-26.4, 9.0, -25.9), 40.0)
	await _foto("hist_3_trabalhando.png")
	_ir(j, Vector3(-9.0, 8.1, -25.3), 0.0)
	await _foto("hist_4_porta.png")
	_ir(j, Vector3(-13.2, 3.2, -10.2), 90.0)
	ce.usar(ce.alvos.filter(func(a: Dictionary) -> bool: return a["id"] == "fabiano")[0])
	await _foto("hist_4b_fabiano_antes.png")
	ce.dialogo.pular()
	ce.marcas["chave_fabiano"] = true
	ce.marcas["falou_gabi"] = true
	_ir(j, Vector3(-13.2, 3.2, -10.2), 90.0)
	ce._t_aviso = 0.0
	await create_timer(0.3).timeout
	ce.usar(ce.alvos.filter(func(a: Dictionary) -> bool: return a["id"] == "fabiano")[0])
	for k in 5:
		ce.dialogo.avancar()
	await _foto("hist_5_matrix.png")
	for k in 40:
		ce.dialogo.avancar()
		if ce.dialogo._tem_opcoes() and ce.dialogo._texto_completo():
			break
	await _foto("hist_6_escolha.png")
	_ir(j, Vector3(-6.3, 3.2, -17.6), 180.0)
	ce.dialogo.pular()
	await create_timer(0.3).timeout
	await _foto("hist_7_gabi.png")
	_ir(j, Vector3(-10.7, 3.2, -4.6), 70.0)
	await _foto("hist_8_renatinho.png")
	quit()


func _ir(j: Jogador, p: Vector3, giro: float) -> void:
	j.global_position = p
	j._seguro = Vector3.INF
	j.rotation.y = deg_to_rad(giro)
	j.definir_inclinacao(-0.1)


func _foto(nome: String) -> void:
	for k in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida.path_join(nome))
	print("foto ", nome)
