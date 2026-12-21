extends SceneTree
## Mede a tela de carregamento da luz por zona e tira fotos com a visibilidade por zona (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_medir_luz_zonas.gd -- <mapa> <saida>
const VISTAS := [
	["z01_salao", Vector3(21.0, 1.6, 30.0), Vector3(27.0, 1.2, 18.0)],
	["z02_salao_janela", Vector3(30.0, 1.6, 27.0), Vector3(36.0, 1.2, 40.0)],
	["z03_recepcao", Vector3(12.0, 1.6, 30.0), Vector3(3.0, 1.2, 14.0)],
	["z04_copa", Vector3(12.0, 1.6, 10.0), Vector3(3.0, 1.0, 1.0)],
	["z05_noc", Vector3(34.0, 1.6, 6.0), Vector3(62.0, 1.2, 8.0)],
	["z06_galpao", Vector3(42.0, 1.6, 14.0), Vector3(60.0, 1.0, 30.0)],
	["z07_patio", Vector3(4.0, 1.6, 36.0), Vector3(40.0, 1.0, 48.0)],
	["z08_patio_leste", Vector3(56.0, 1.6, 50.0), Vector3(70.0, 1.0, 26.0)],
	["z09_arena_galpao", Vector3(86.0, 1.6, 26.0), Vector3(40.0, 1.0, 22.0)],
	["z10_retorno", Vector3(66.0, 1.6, 42.0), Vector3(80.0, 1.2, 55.0)],
]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var mapa: String = a[0]
	var saida: String = a[1]
	if a.size() > 2 and a[2] == "sem_zonas":
		load("res://scripts/main.gd").zonas_ligadas = false
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar(mapa)
	await process_frame
	var t0 := Time.get_ticks_msec()
	main._entrar_no_teste()
	print("zonas: ", main.construtor.zonas_vis.map(func(z): return z["nome"]))
	print("lotes: ", main.construtor.qtd_lotes())
	var shot := false
	while is_instance_valid(main._tela_carregando) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
		if not shot and Time.get_ticks_msec() - t0 > 1500:
			shot = true
			root.get_texture().get_image().save_png(saida.path_join("z00_carregando.png"))
	print("CARREGOU em %d ms (zonas prontas: %s)" % [Time.get_ticks_msec() - t0, main.luz_assada._zonas_feitas.keys()])
	while not main.luz_assada._faltam().is_empty() or main.luz_assada._thread != null:
		await process_frame
	print("VIZINHAS prontas em %d ms (pedidas: %s)" % [Time.get_ticks_msec() - t0, main.luz_assada._zonas_pedidas.keys()])
	main.jogador.travado = true
	main.jogador.set_physics_process(false)
	main.atirador.visible = false
	main.horda.ligada = false
	for h in main.get_node("Hud").get_children():
		if h is CanvasItem: h.visible = false
	# libera tudo (como se tivesse aberto todas as portas) para as fotos terem luz
	for p in main.progressao.portas:
		main.progressao.liberadas[p["area"]] = true
	for k in 3: await process_frame
	var t1 := Time.get_ticks_msec()
	main._atualizar_zonas(false)
	while not main.luz_assada._faltam().is_empty() or main.luz_assada._thread != null:
		await process_frame
	print("RESTO do mapa em %d ms" % (Time.get_ticks_msec() - t1))
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.near = 0.03
	root.add_child(cam)
	for v in VISTAS:
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		cam.global_position = v[1]
		cam.look_at(v[2])
		cam.make_current()
		main._atualizar_zonas(false)
		for k in 6: await process_frame
		root.get_texture().get_image().save_png(saida.path_join(v[0] + ".png"))
		var rs := RenderingServer
		print("VISTA %s zona=%s draws=%d tris=%d" % [v[0], main._zona_em(v[1]), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
