extends SceneTree
## Fotos do NOC (etapa 3; não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_noc.gd -- <saida>
const VISTAS := [
	["n1_corredor_sem_energia", Vector3(33.0, 1.6, 5.75), Vector3(60.0, 1.4, 6.5)],
	["n2_gerador_sem_energia", Vector3(55.0, 1.6, 5.5), Vector3(62.9, 1.0, 8.5)],
	["ENERGIA"],
	["n3_corredor_com_energia", Vector3(33.0, 1.6, 5.75), Vector3(60.0, 1.4, 6.5)],
	["n4_gerador_radar", Vector3(55.0, 1.6, 5.5), Vector3(63.0, 1.3, 6.0)],
	["n5_mesa_radar", Vector3(56.0, 1.6, 4.5), Vector3(62.0, 1.2, 1.5)],
	["n6_descanso", Vector3(33.2, 1.6, 6.5), Vector3(34.4, 0.7, 0.6)],
	["n7_racks_perto", Vector3(41.0, 1.6, 5.0), Vector3(37.0, 1.2, 3.2)],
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
	main.missao._ir_para(4)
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
			main.missao.definir_energia(true)
			var t1 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t1 < 4000:
				await process_frame
			print("LUZES NOC acesas: %d de %d" % [main.missao.luzes_noc_acesas(), main.missao._luzes_noc.size()])
			continue
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		main.jogador.look_at(Vector3(v[2].x, main.jogador.global_position.y, v[2].z), Vector3.UP)
		main.jogador.camera.look_at(v[2])
		for k in 8: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join(v[0] + ".jpg"), 0.85)
		var rs := RenderingServer
		print("VISTA %s draws=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
