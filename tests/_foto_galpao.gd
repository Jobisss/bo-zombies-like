extends SceneTree
## Fotos do Galpão (etapa 3; não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_galpao.gd -- <saida>
const VISTAS := [
	["g1_da_porta_noc", Vector3(54.0, 1.6, 12.8), Vector3(54.0, 1.6, 31.0)],
	["g2_lado_oeste", Vector3(54.0, 1.6, 22.0), Vector3(45.0, 1.0, 16.0)],
	["g3_empilhadeira", Vector3(55.0, 1.6, 22.0), Vector3(61.5, 1.0, 28.0)],
	["g4_manutencao", Vector3(48.0, 1.6, 20.0), Vector3(42.0, 1.2, 13.0)],
	["MODULO"],
	["g5_modulo_no_chao", Vector3(53.0, 1.6, 24.5), Vector3(54.5, 0.2, 27.0)],
	["ABRE"],
	["g6_portao_aberto", Vector3(54.0, 1.6, 20.0), Vector3(54.0, 1.6, 34.0)],
]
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
	main.missao.definir_energia(true)
	main.missao._ir_para(5)
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.near = 0.03
	root.add_child(cam)
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	for v in VISTAS:
		if v.size() == 1:
			if v[0] == "MODULO":
				main.missao._soltar_modulo(Vector3(54.5, 0.05, 27.0))
			else:
				main.progressao.abrir_pela_missao(main.progressao.porta_entre("Galpão", "Pátio"))
				var t1 := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t1 < 3000:
					await process_frame
			for k in 10: await process_frame
			continue
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		main.jogador.look_at(Vector3(v[2].x, main.jogador.global_position.y, v[2].z), Vector3.UP)
		main.jogador.camera.look_at(v[2])
		for k in 8: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join(v[0] + ".jpg"), 0.85)
		var rs := RenderingServer
		print("VISTA %s draws=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
