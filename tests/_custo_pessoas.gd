extends SceneTree
## Quanto custam as pessoas por quadro, por parte (precisa de janela):
## Espera a luz assada terminar (enquanto ela calcula, o quadro fica bem mais lento).
## godot --path . --resolution 1280x720 --disable-vsync -s tests/_custo_pessoas.gd


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main._entrar_no_teste()
	var ce: Cenas = main.cenas
	var j: Jogador = main.jogador
	await create_timer(3.9).timeout
	for k in 40:
		ce.dialogo.avancar()
	await create_timer(22.0).timeout
	j.global_position = Vector3(-31.0, 9.0, -26.1)
	j._seguro = Vector3.INF
	j.rotation.y = deg_to_rad(-102.0)
	j.definir_inclinacao(-0.08)
	await create_timer(1.0).timeout
	for volta in 2:
		print("tudo                 %s" % await _medir())
		ce.lugares.process_mode = Node.PROCESS_MODE_DISABLED
		print("sem a logica         %s" % await _medir())
		for p in ce.lugares._pessoas:
			(p["ap"] as AnimationPlayer).active = false
		print("sem animar           %s" % await _medir())
		for p in ce.lugares._pessoas:
			p["_v"] = (p["mi"] as Node3D).visible
			(p["mi"] as Node3D).visible = false
		print("sem desenhar         %s" % await _medir())
		for p in ce.lugares._pessoas:
			(p["mi"] as Node3D).visible = p["_v"]
			(p["ap"] as AnimationPlayer).active = true
		ce.lugares.process_mode = Node.PROCESS_MODE_INHERIT
	quit()


func _medir() -> String:
	for k in 15:
		await process_frame
	var ini := Time.get_ticks_usec()
	for k in 120:
		await process_frame
	return "%.2f ms por quadro | %d desenhos | %d mil triangulos" % [(Time.get_ticks_usec() - ini) / 120000.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]
