extends SceneTree
## godot --path . --resolution 1280x720 --disable-vsync --audio-driver Dummy -s tests/medir_combate.gd
## Compara a mesma câmera, HUD nativo e iluminação assada. IA fixa para repetir o enquadramento.
func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://.godot/juice")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	var j: Jogador = main.jogador
	var h: Horda = main.horda
	j.set_physics_process(false)
	j.global_position = Vector3(18.6, 0.05, 30)
	j.olhar_para(Vector3(18.6, 1.1, 23))
	var limite := Time.get_ticks_msec() + 90000
	while (paused or main.luz_assada.assando() or not h.nav_pronta) and Time.get_ticks_msec() < limite:
		await process_frame
	if paused or not h.nav_pronta or main.luz_assada.assando():
		push_error("Iluminação ou navegação ainda em preparação")
		quit(1)
		return
	print("GPU ", RenderingServer.get_video_adapter_name(), " / janela ", root.size)
	for quantidade in [0, 24]:
		for i in quantidade:
			var fila := floori(i / 4.0)
			var pos := Vector3(17.1 + (i % 4) * 0.95 + (fila % 2) * 0.35, 0.04, 26.8 - fila * 1.45)
			var z := h.nascer(i % 4, false, pos)
			z.global_position = pos
			z.rotation.y = PI
			# Deixa terminar a animação de saída do chão antes de medir.
			z.set_physics_process(false)
		for altura in [720, 540, 360]:
			main._tela_ps1.definir_altura(altura)
			var t := Time.get_ticks_usec()
			while Time.get_ticks_usec() - t < 1500000:
				await process_frame
			var amostras: Array[float] = []
			var chamadas := 0
			t = Time.get_ticks_usec()
			var anterior := t
			while anterior - t < 3000000:
				await process_frame
				var agora := Time.get_ticks_usec()
				amostras.append((agora - anterior) / 1000.0)
				anterior = agora
				chamadas = maxi(chamadas, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			amostras.sort()
			var p95 := amostras[ceili(amostras.size() * 0.95) - 1]
			print("criaturas=%d altura=%d fps=%.1f p95_ms=%.2f chamadas=%d" % [quantidade,
				main._tela_ps1.altura_visor(), amostras.size() * 1000000.0 / (anterior - t), p95, chamadas])
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/juice/sala_%d_%d.png" % [quantidade, altura])
	main._sair_do_teste()
	await process_frame
	quit()
