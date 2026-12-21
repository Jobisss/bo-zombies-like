extends SceneTree
## Fotos do Ping lutando (não é teste): tamanho ao lado do jogador, pacote e PING!.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_ping_luta.gd -- <saida>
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
	await _esperar(0.5)
	var p: PingNpc = m.ping
	p.estado = "seguir"
	main.horda.onda = 5
	main.jogador.global_position = Vector3(76.0, 0.0, 33.0)
	p.global_position = Vector3(77.2, 0.1, 31.0)
	await _esperar(1.0)
	await _foto(main, saida, "p1_tamanho", Vector3(73.5, 1.6, 31.8), Vector3(77.0, 1.0, 31.0))
	var z: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(77.0, 0.1, 23.0))
	z._nascendo = 0.01
	z.ritmo = 0.0
	p._t_pulso = 99.0
	Engine.time_scale = 0.03
	p._t_tiro = 0.0
	await _esperar(0.3)
	await _foto(main, saida, "p2_pacote", Vector3(72.5, 1.7, 33.5), Vector3(77.0, 1.0, 26.0))
	Engine.time_scale = 1.0
	z.levar_dano(1e9)
	p._t_tiro = 99.0
	main.jogador.global_position = Vector3(76.0, 0.0, 33.0)
	p.global_position = Vector3(77.2, 0.1, 31.0)
	for d in [Vector3(1.6, 0, -0.8), Vector3(-1.6, 0, -0.6), Vector3(0.4, 0, -1.8)]:
		var a: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(76.0, 0.1, 33.0) + d)
		a._nascendo = 0.01
		a.ritmo = 0.0
	Engine.time_scale = 0.03
	p._t_pulso = 0.0
	await _esperar(0.25)
	print("pulsos ", p.pulsos_dados, " tiros ", p.tiros_dados)
	await _foto(main, saida, "p3_ping_pulso", Vector3(73.0, 3.2, 37.0), Vector3(76.5, 0.5, 31.5))
	quit()
