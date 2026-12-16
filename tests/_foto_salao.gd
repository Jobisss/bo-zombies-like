extends SceneTree
## Fotos do Salão mobiliado (etapa 3; não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_salao.gd -- <saida>
const VISTAS := [
	["s1_chegada", Vector3(21.0, 1.6, 30.5), Vector3(21.0, 1.0, 25.0)],
	["s2_sos", Vector3(21.0, 1.55, 27.0), Vector3(21.0, 1.0, 25.2)],
	["s3_operacoes", Vector3(23.0, 1.6, 23.5), Vector3(22.0, 0.9, 17.0)],
	["s4_reuniao", Vector3(29.0, 1.6, 23.5), Vector3(34.0, 0.9, 18.5)],
	["s5_projetos", Vector3(26.0, 1.6, 30.0), Vector3(31.0, 0.9, 25.5)],
	["s6_espera_mural", Vector3(19.0, 1.6, 23.0), Vector3(14.5, 1.0, 20.0)],
	["s7_impressao", Vector3(22.0, 1.6, 17.0), Vector3(22.0, 1.0, 12.5)],
	["s8_apoio", Vector3(34.0, 1.6, 23.5), Vector3(39.5, 1.0, 16.0)],
	["s9_geral_leste", Vector3(39.0, 1.7, 30.5), Vector3(20.0, 0.8, 16.0)],
]
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "sem_paleta":
		main.construtor.usar_paleta = false
	main._entrar_no_teste()
	main.horda.ligada = false
	main.jogador.travado = true
	main.jogador.set_physics_process(false)
	main.atirador.visible = false
	if main.missao:
		main.missao.definir_energia(true)
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.near = 0.03
	root.add_child(cam)
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	for v in VISTAS:
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		cam.global_position = v[1]
		cam.look_at(v[2])
		cam.make_current()
		for k in 8: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join(v[0] + ".jpg"), 0.85)
		var rs := RenderingServer
		print("VISTA %s draws=%d tris=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
