extends SceneTree
## Fotos da Copa (etapa 3; não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_copa.gd -- <saida>
const VISTAS := [
	["c1_da_porta_sul", Vector3(6.5, 1.6, 11.3), Vector3(7.0, 1.0, 1.0)],
	["c2_maquina_desligada", Vector3(10.6, 1.6, 3.4), Vector3(12.6, 1.3, 0.4)],
	["c3_mesa", Vector3(9.2, 1.6, 9.4), Vector3(5.5, 0.8, 6.5)],
	["c4_geladeira", Vector3(4.5, 1.6, 4.0), Vector3(0.5, 1.1, 10.0)],
	["c5_armario_fechado", Vector3(10.4, 1.6, 9.9), Vector3(11.0, 1.3, 11.9)],
	["FUSIVEL"],
	["c6_armario_aberto", Vector3(10.4, 1.6, 9.9), Vector3(11.0, 1.3, 11.9)],
	["c7_maquina_pronta", Vector3(10.6, 1.6, 3.4), Vector3(12.6, 1.3, 0.4)],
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
		if v.size() == 1:
			for p in main.perks.postos:
				if p["tipo"] == "fusivel":
					main.perks.colocar_fusivel(p)
			for k in 40: await process_frame
			continue
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		main.jogador.look_at(Vector3(v[2].x, main.jogador.global_position.y, v[2].z), Vector3.UP)
		main.jogador.camera.look_at(v[2])
		for k in 8: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join(v[0] + ".jpg"), 0.85)
		var rs := RenderingServer
		print("VISTA %s draws=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
