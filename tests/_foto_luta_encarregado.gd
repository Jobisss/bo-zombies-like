extends SceneTree
## Fotos da luta nova do Encarregado (não é teste): portas fechadas, bolsa nas costas com x2,
## palete caindo, agarrão e golpe final (QTE).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_luta_encarregado.gd -- <saida>
func _foto(main: Node, saida: String, nome: String, de: Vector3, para: Vector3, quadros := 8) -> void:
	_mirar(main, de, para)
	for k in quadros: await process_frame
	_salvar(saida, nome)


func _mirar(main: Node, de: Vector3, para: Vector3) -> void:
	main.jogador.global_position = de - Vector3(0, 1.6, 0)
	main.jogador.look_at(Vector3(para.x, main.jogador.global_position.y, para.z), Vector3.UP)
	main.jogador.camera.look_at(para)


func _salvar(saida: String, nome: String) -> void:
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
	for k in 30: await process_frame
	var m: Missao = main.missao
	var h: Horda = main.horda
	var j: Jogador = main.jogador
	h.ligada = true
	h.esperando_inicio = false
	h.onda = 9
	j.global_position = Vector3(30, 0.1, 22)
	m._chamar_chefe("encarregado")
	for k in 3: await process_frame
	m._chefe._nascendo = 0.01
	var ce: Chefes = m._chefe.get_node("Chefe")
	j.global_position = Vector3(52, 0.1, 17)
	for k in 4: await process_frame
	await _esperar(1.5)
	# segura o chefe parado para as fotos
	ce.golpe = "rugido"
	ce.t_golpe = 999.0
	m._chefe.global_position = Vector3(52, 0.05, 23)
	m._chefe.rotation.y = 0.0
	await _foto(main, saida, "1_luta_comeca", Vector3(52, 1.7, 16.5), Vector3(52, 1.4, 23))
	for pt in main.progressao.portas:
		if not pt["aberta"]:
			main.progressao._abrir(pt)
	m._fechar_arena("Galpão")
	await _esperar(1.0)
	await _foto(main, saida, "2_porta_fechada", Vector3(46, 1.7, 21), Vector3(40, 1.4, 22))
	ce.golpe = "preso"
	ce.t_golpe = 999.0
	m._chefe.rotation.y = 0.0
	ce._giro_travado = 0.0
	await _foto(main, saida, "3_costas_x2", Vector3(51.2, 1.8, 27.2), Vector3(52, 1.3, 23))
	# fase 2 + palete caindo
	ce.golpe = "rugido"
	m._chefe.vida = m._chefe.vida_max * 0.6
	for k in 3: await process_frame
	ce.golpe = "rugido"
	ce.t_golpe = 999.0
	_mirar(main, Vector3(52, 1.7, 16), Vector3(51, 0.8, 20.5))
	ce.soltar_palete(Vector3(51, 0, 20.5))
	await _esperar(0.6)
	_salvar(saida, "4_sombra_palete")
	await _esperar(0.5)
	Engine.time_scale = 0.03
	for k in 10: await process_frame
	_salvar(saida, "5_palete_caindo")
	Engine.time_scale = 1.0
	await _esperar(1.0)
	await _foto(main, saida, "6_palete_cobertura", Vector3(52, 1.7, 16), Vector3(51, 0.6, 20.5))
	# agarrão
	m._chefe.global_position = Vector3(52, 0.05, 19.5)
	_mirar(main, Vector3(52, 1.7, 17.8), Vector3(52, 1.6, 19.5))
	ce._comecar_agarrao(j)
	for k in 4:
		m._qte.apertar(KEY_E)
	for k in 6: await process_frame
	_salvar(saida, "7_qte_agarrao")
	for k in Chefes.AGARRAO_VEZES:
		m._qte.apertar(KEY_E)
	await _esperar(0.3)
	# golpe final
	ce.golpe = ""
	m._chefe.vida = m._chefe.vida_max * 0.3
	for k in 3: await process_frame
	ce.golpe = ""
	m._chefe.levar_dano(1e9)
	for k in 3: await process_frame
	_mirar(main, Vector3(52, 1.7, 17.6), Vector3(52, 1.0, 19.5))
	m._qte.apertar(m._qte.teclas[0])
	for k in 10: await process_frame
	_salvar(saida, "8_qte_golpe_final")
	Engine.time_scale = 1.0
	quit()
