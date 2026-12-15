extends SceneTree
## Fotos do estilo HQ (contorno + luz em tons) no jogo de verdade, com criaturas e a arma na mão.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_hq.gd -- <mapa> <pasta>
## Variáveis: CONTORNO=0 e CEL=0 desligam cada parte (para comparar com o antes).

const VISTAS := [
	# nome, onde o jogador fica, para onde olha, onde as criaturas nascem
	["1_salao", Vector3(18.0, 0.0, 27.0), Vector3(30, 1.4, 18), Vector3(24.5, 0.05, 22.5)],
	["2_estudio", Vector3(29.0, 0.0, 9.5), Vector3(18, 1.3, 4), Vector3(23.0, 0.05, 6.5)],
	["3_galpao", Vector3(61.0, 0.0, 29.0), Vector3(46, 1.8, 16), Vector3(54.0, 0.05, 23.0)],
]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz(OS.get_environment("LUZ") if OS.get_environment("LUZ") != "" else "assada", 0.42)
	main.aplicar_estilo_hq(OS.get_environment("CONTORNO") != "0", OS.get_environment("CEL") != "0")
	main.carregar(a[0].get_file().get_basename())
	await process_frame
	var t0 := Time.get_ticks_msec()
	main._entrar_no_teste()
	var h: Horda = main.horda
	while not h.nav_pronta and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	h.alternar()
	await create_timer(2.5).timeout  # o aviso "ondas desligadas" some
	h.vida_jogador = 1e9
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	main.atirador.visible = true
	var rs := RenderingServer
	for v in VISTAS:
		j.global_position = v[1]
		j.olhar_para(v[2])
		for i in 4:
			var p: Vector3 = v[3] + Vector3((i % 2) * 1.4 - 0.7, 0, float(i / 2) * 1.3 - 0.6)
			var zz := h.nascer([0, 1, 2, 3][i], false, p)
			zz._nascendo = 0.01
		await create_timer(1.2).timeout
		root.get_texture().get_image().save_png(a[1].path_join(v[0] + ".png"))
		print("FOTO %s draws=%d fps=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Engine.get_frames_per_second()])
	quit()
