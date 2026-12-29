extends SceneTree
## Fotos do lado de fora do mapa: chão, ruas e calçadas (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_fora.gd -- <saida>
## DIA=1 fotografa o clima claro; MAPA=<nome> troca o mapa; SO=<prefixo> tira só algumas.
const VISTAS := [
	["f1_sul", Vector3(30.0, 1.6, 71.0), Vector3(58.0, 2.5, 78.0)],
	["f2_oeste", Vector3(-7.0, 1.6, 50.0), Vector3(-14.0, 2.0, 14.0)],
	["f3_canto", Vector3(-9.0, 1.6, 72.0), Vector3(16.0, 2.0, 62.0)],
	["f4_norte", Vector3(20.0, 1.6, -7.0), Vector3(52.0, 2.0, -12.0)],
	["f5_leste", Vector3(98.0, 1.6, 30.0), Vector3(104.0, 2.0, 62.0)],
	["f6_arena", Vector3(72.0, 1.6, 26.0), Vector3(98.0, 1.2, 28.0)],
	["f7_patio", Vector3(24.0, 1.6, 44.0), Vector3(12.0, 3.0, 70.0)],
	["f8_de_cima", Vector3(-14.0, 22.0, 84.0), Vector3(30.0, 0.0, 40.0)],
	["f9_longe", Vector3(-7.0, 1.6, -6.0), Vector3(-60.0, 2.0, -50.0)],
]
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var mapa := OS.get_environment("MAPA")
	main.carregar(mapa if mapa else "terreo_expandido")
	main.aplicar_tipo_luz("assada" if OS.get_environment("DIA") else "noite", 0.42)
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	main.jogador.travado = true
	main.jogador.set_physics_process(false)
	main.atirador.visible = false
	main.get_node("Hud").visible = false
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	for v in VISTAS:
		if not String(v[0]).begins_with(OS.get_environment("SO")):
			continue
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		main.jogador.look_at(Vector3(v[2].x, main.jogador.global_position.y, v[2].z), Vector3.UP)
		main.jogador.camera.look_at(v[2])
		for k in 6: await process_frame
		while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 60000:
			await process_frame
		for k in 4: await process_frame
		var t := Time.get_ticks_usec()
		for k in 6: await process_frame
		t = (Time.get_ticks_usec() - t) / 6
		root.get_texture().get_image().save_jpg(saida.path_join(v[0] + ".jpg"), 0.9)
		var rs := RenderingServer
		print("VISTA %s draws=%d tris=%d quadro=%.1f ms" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), t / 1000.0])
	quit()
