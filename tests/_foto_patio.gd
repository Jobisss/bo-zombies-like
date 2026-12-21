extends SceneTree
## Fotos do Pátio (etapa 3; não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_patio.gd -- <saida>
const VISTAS := [
	["p1_saindo_do_galpao", Vector3(54.0, 1.6, 33.5), Vector3(40.0, 1.6, 50.0)],
	["p2_ilha_trem", Vector3(14.0, 1.6, 40.0), Vector3(32.0, 1.0, 46.0)],
	["p3_ceu_sul", Vector3(30.0, 1.6, 36.0), Vector3(30.0, 3.0, 60.0)],
	["p4_pegadas_bau", Vector3(4.5, 1.6, 34.0), Vector3(10.5, 0.3, 42.0)],
	["p5_cacamba_postes", Vector3(14.0, 1.6, 48.0), Vector3(3.0, 1.2, 54.0)],
	["p6_portao_arena_fechado", Vector3(57.5, 1.6, 34.0), Vector3(63.7, 1.3, 35.0)],
	["ENCAIXA"],
	["p7_modulo_encaixado", Vector3(61.0, 1.6, 33.0), Vector3(63.7, 1.2, 33.8)],
	["p8_portao_aberto", Vector3(57.5, 1.6, 34.0), Vector3(66.0, 1.6, 36.0)],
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
	main.missao._ir_para(6)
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
			main.missao._mostrar_encaixe(true)
			main.progressao.abrir_pela_missao(main.progressao.porta_entre("Pátio", "Arena"))
			var t1 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t1 < 2500:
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
