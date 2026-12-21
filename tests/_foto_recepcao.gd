extends SceneTree
## Fotos da Recepção (etapa 3; não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_recepcao.gd -- <saida>
const VISTAS := [
	["r1_da_porta_salao", Vector3(13.0, 1.6, 22.0), Vector3(4.0, 1.0, 18.0)],
	["r2_balcao", Vector3(9.5, 1.6, 22.5), Vector3(9.5, 1.3, 14.0)],
	["r3_registro", Vector3(9.5, 1.65, 19.0), Vector3(9.5, 1.0, 17.9)],
	["r4_espera", Vector3(8.0, 1.6, 24.0), Vector3(1.0, 0.8, 30.0)],
	["r5_entrada", Vector3(11.0, 1.6, 26.0), Vector3(0.0, 1.4, 21.0)],
	["r6_atras_balcao", Vector3(12.5, 1.6, 13.5), Vector3(6.0, 1.0, 20.0)],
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
	main.missao._ir_para(2)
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
		main.jogador.look_at(Vector3(v[2].x, main.jogador.global_position.y, v[2].z), Vector3.UP)
		main.jogador.camera.look_at(v[2])
		for k in 8: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join(v[0] + ".jpg"), 0.85)
		var rs := RenderingServer
		print("VISTA %s draws=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
