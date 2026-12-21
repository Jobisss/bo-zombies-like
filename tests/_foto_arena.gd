extends SceneTree
## Fotos da Arena das Antenas (etapa 3; não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_arena.gd -- <saida>
const VISTAS := [
	["a1_entrada_patio", Vector3(65.5, 1.6, 36.5), Vector3(80.0, 2.0, 24.0)],
	["a2_anel_pedestal", Vector3(76.0, 3.2, 37.0), Vector3(76.0, 0.5, 26.0)],
	["a3_rele_r1", Vector3(71.5, 1.6, 33.0), Vector3(68.0, 1.4, 31.0)],
	["a4_casa_maquinas", Vector3(76.0, 1.6, 30.0), Vector3(78.0, 2.0, 40.0)],
	["a5_torre_norte", Vector3(74.0, 1.6, 34.0), Vector3(80.0, 9.0, 4.0)],
	["a6_alambrado_leste", Vector3(70.0, 1.6, 26.0), Vector3(90.0, 4.0, 28.0)],
	["ENCAIXA"],
	["a7_reles_ligados", Vector3(80.0, 1.6, 26.0), Vector3(84.0, 1.4, 21.0)],
	["a8_porta_aberta", Vector3(78.0, 1.6, 32.0), Vector3(78.0, 1.8, 42.0)],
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
	main.missao._ir_para(7)
	main.missao._mostrar_encaixe(true)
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
			for r in main.missao._reles:
				main.missao.ligar_rele(r)
			main.progressao.abrir_pela_missao(main.progressao.porta_entre("Arena", "Retorno"))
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
