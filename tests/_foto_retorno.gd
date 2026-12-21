extends SceneTree
## Fotos do Vestíbulo de Retorno (etapa 3; não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_retorno.gd -- <saida>
const VISTAS := [
	["r1_entrada_arena", Vector3(78.0, 1.6, 41.0), Vector3(78.0, 1.5, 56.0)],
	["r2_hall_lado", Vector3(66.0, 1.6, 42.5), Vector3(80.0, 1.2, 54.0)],
	["r3_painel", Vector3(80.0, 1.6, 53.6), Vector3(80.5, 1.3, 56.0)],
	["CHAMA"],
	["r4_contador", Vector3(80.0, 1.6, 53.6), Vector3(80.5, 1.3, 56.0)],
	["CHEGA"],
	["r5_elevador_aberto", Vector3(78.0, 1.6, 50.5), Vector3(78.0, 1.4, 56.0)],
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
	main.missao._ir_para(8)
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
			if v[0] == "CHAMA":
				main.missao.fase = "fuga"
				main.missao.contagem = 73.4
				main.missao._estado_elevador(1)
			else:
				main.missao.fase = ""
				main.missao._vencer()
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
