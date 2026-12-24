extends SceneTree
## Fotos do Pátio (não é teste). xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_patio.gd -- <saida> [só esta vista...]
const VISTAS := [
	["41_da_recepcao", Vector3(6.0, 0, 33.0), Vector3(30.0, 1.0, 47.0)],
	["42_do_galpao", Vector3(54.0, 0, 33.2), Vector3(32.0, 0.8, 47.0)],
	["43_leste", Vector3(57.0, 0, 46.5), Vector3(30.0, 1.0, 48.0)],
	["44_oeste", Vector3(3.0, 0, 48.0), Vector3(30.0, 1.0, 46.0)],
	["45_fachada", Vector3(30.0, 0, 51.5), Vector3(30.0, 1.8, 32.0)],
	["46_vagas", Vector3(27.0, 0, 42.0), Vector3(36.0, 0.8, 54.0)],
	["47_alto", Vector3(32.0, 17.0, 62.0), Vector3(32.0, 0.0, 43.0)],
	["48_farol", Vector3(16.6, 0, 47.6), Vector3(18.8, 0.5, 53.0), "carro"],
	["49_equipe", Vector3(51.6, 0, 40.2), Vector3(46.5, 0.5, 44.0)],
	["50_vagas_leste", Vector3(30.0, 0, 47.0), Vector3(41.0, 0.8, 53.0)],
	["52_toldo", Vector3(10.0, 0, 41.0), Vector3(7.5, 1.6, 32.0)],
	["51_carga", Vector3(50.0, 0, 42.0), Vector3(57.0, 0.8, 36.0)],
]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("noite", 0.42)
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	var j: Jogador = main.jogador
	j.travado = true
	j.set_physics_process(false)
	for p in main.progressao.portas:
		if not p["aberta"]: main.progressao._abrir(p)
	if main.missao: main.missao.definir_energia(true)
	var luz: LuzAssada = main.luz_assada
	luz.pressa = true
	var todas: Array = []
	for z in main.construtor.zonas_vis: todas.append(z["nome"])
	luz.pedir_zonas(todas)
	while not luz.zonas_prontas(todas) or is_instance_valid(main._tela_carregando) or luz.assando() or not luz._faltam().is_empty():
		await process_frame
	print("LUZ ms=%d vertices=%d" % [luz.ultimo_ms, luz.ultimo_vertices])
	main.atirador.visible = false
	var rs := RenderingServer
	for v in VISTAS:
		if a.size() > 1 and not a.slice(1).has(String(v[0]).left(2)): continue
		j.global_position = v[1]
		j.olhar_para(v[2])
		main._atualizar_zonas(false)
		if main.salas_longe: main.salas_longe.terminar()
		for k in 10: await process_frame
		if v.size() > 3:
			for r in main.interativos.reacoes._todas:
				if r["tipo"] == "carro" and (r["centro"] as Vector3).distance_to(v[1]) < 6.4:
					main.interativos.reacoes.reagir(r, r["centro"], Vector3.RIGHT)
			await create_timer(0.35).timeout
		root.get_texture().get_image().save_png(a[0].path_join(v[0] + ".png"))
		print("VISTA %s draws=%d tris=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
