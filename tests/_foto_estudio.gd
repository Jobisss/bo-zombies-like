extends SceneTree
## Fotos do Estúdio (etapa 3; não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_estudio.gd -- <saida>
const VISTAS := [
	["e1_da_porta_copa", Vector3(14.8, 1.6, 6.0), Vector3(24.0, 1.2, 8.0)],
	["e2_cabine_apagada", Vector3(19.0, 1.6, 2.2), Vector3(19.0, 1.2, 11.0)],
	["e3_mesa_de_som", Vector3(21.5, 1.6, 3.2), Vector3(19.0, 0.9, 5.2)],
	["SINTONIZA"],
	["e4_retransmissor_sintonizando", Vector3(19.0, 1.6, 8.4), Vector3(19.0, 1.4, 11.5)],
	["ENERGIA"],
	["e5_retransmissor_pronto", Vector3(19.0, 1.6, 8.4), Vector3(19.0, 1.4, 11.5)],
	["e6_cabine_pronta", Vector3(25.0, 1.6, 4.0), Vector3(19.0, 1.2, 10.0)],
	["e7_gravador_leste", Vector3(27.5, 1.6, 7.0), Vector3(31.5, 0.9, 10.6)],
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
	main.missao.definir_energia(false)
	main.missao._ir_para(3)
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
			if v[0] == "SINTONIZA":
				main.missao._ir_para(4)
			else:
				main.missao.definir_energia(true)
			for k in 20: await process_frame
			continue
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		main.jogador.look_at(Vector3(v[2].x, main.jogador.global_position.y, v[2].z), Vector3.UP)
		main.jogador.camera.look_at(v[2])
		for k in 8: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join(v[0] + ".jpg"), 0.85)
		var rs := RenderingServer
		print("VISTA %s draws=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
