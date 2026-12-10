extends SceneTree
## Fotos e medição da horda no mapa (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_horda.gd -- <mapa> <pasta> [qtd]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var qtd := int(a[2]) if a.size() > 2 else 24
	DirAccess.make_dir_recursive_absolute(a[1])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar(a[0])
	await process_frame
	var t0 := Time.get_ticks_msec()
	main._entrar_no_teste()
	var h: Horda = main.horda
	while not h.nav_pronta and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	print("NAV pronta em %d ms" % (Time.get_ticks_msec() - t0))
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	h.alternar()  # desliga as ondas: a foto controla quem nasce
	h.vida_jogador = 1e9
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	main.atirador.visible = true
	# jogador no fim do escritório olhando para o corredor
	j.global_position = Vector3(-21.0, 9.0, -26.6)
	j.olhar_para(Vector3(-28, 9.9, -27.0))
	var tipos := [0, 0, 1, 2, 3, 0, 1, 0, 2, 3, 0, 0]
	for i in qtd:
		var p := Vector3(-29.5 + (i % 6) * 0.75 - 1.6 * float(i / 12), 9.05, -27.8 + float(i / 6 % 2) * 1.3)
		var z := h.nascer(tipos[i % tipos.size()], false, p)
		z._nascendo = 0.01
	await create_timer(0.3).timeout
	var rs := RenderingServer
	for k in 3:
		await create_timer(1.3).timeout
		root.get_texture().get_image().save_png(a[1].path_join("horda_%d.png" % k))
		print("FOTO %d draws=%d tris=%d fps=%d vivos=%d" % [k, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Engine.get_frames_per_second(), h.vivos.size()])
	# custo de CPU da horda: tempo de física e processo
	var fis := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var pro := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	print("TEMPO fisica=%.2f ms processo=%.2f ms" % [fis, pro])
	quit()
