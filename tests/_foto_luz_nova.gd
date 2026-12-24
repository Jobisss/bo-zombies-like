extends SceneTree
## Fotos da luz do térreo em 9 lugares, com arma, HUD e criaturas (não é teste), para comparar antes e depois.
## ENERGIA=0: sem energia (como o jogo começa). AMB: "Luz do ambiente" do painel (padrão 0.42).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_luz_nova.gd -- <saida> [tipo] [só esta vista...]
const VISTAS := [
	["1_salao_galpao", Vector3(34.0, 0, 28.5), Vector3(39.0, 1.5, 21.5), Vector3(35.5, 0, 23.0)],
	["2_salao", Vector3(17.0, 0, 28.5), Vector3(32.0, 1.5, 18.0), Vector3(22.0, 0, 24.5)],
	["3_copa", Vector3(12.0, 0, 3.0), Vector3(3.0, 1.3, 9.5), Vector3(8.0, 0, 8.0)],
	["4_patio", Vector3(6.0, 0, 34.5), Vector3(24.0, 1.8, 50.0), Vector3(11.0, 0, 41.0)],
	["5_estudio", Vector3(30.0, 0, 10.0), Vector3(19.0, 1.3, 4.0), Vector3(25.0, 0, 7.0)],
	["6_galpao", Vector3(61.0, 0, 29.0), Vector3(46.0, 1.8, 16.0), Vector3(54.5, 0, 23.5)],
	["7_noc", Vector3(35.0, 0, 6.0), Vector3(56.0, 1.4, 6.0), Vector3(39.5, 0, 6.0)],
	["8_arena", Vector3(68.0, 0, 37.0), Vector3(82.0, 1.8, 20.0), Vector3(73.0, 0, 31.0)],
	["9_recepcao", Vector3(12.5, 0, 30.0), Vector3(3.0, 1.4, 16.0), Vector3(8.0, 0, 25.0)],
]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz(a[1] if a.size() > 1 else "noite", float(OS.get_environment("AMB")) if OS.get_environment("AMB") != "" else 0.42)
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	h.ligada = false
	h.vida_jogador = 1e9
	var j: Jogador = main.jogador
	j.travado = true
	j.set_physics_process(false)
	for p in main.progressao.portas:
		if not p["aberta"]: main.progressao._abrir(p)
	if main.missao: main.missao.definir_energia(OS.get_environment("ENERGIA") != "0")
	var luz: LuzAssada = main.luz_assada
	luz.pressa = true
	if OS.get_environment("REBOTE") == "0": luz.com_rebote = false
	var todas: Array = []
	for z in main.construtor.zonas_vis: todas.append(z["nome"])
	luz.pedir_zonas(todas)
	while not luz.zonas_prontas(todas) or is_instance_valid(main._tela_carregando) or luz.assando() or not luz._faltam().is_empty():
		await process_frame
	print("LUZ ms=%d luzes=%d vertices=%d" % [luz.ultimo_ms, luz.ultimo_luzes, luz.ultimo_vertices])
	var rs := RenderingServer
	for v in VISTAS:
		if a.size() > 2 and not a.slice(2).has(v[0]): continue
		j.global_position = v[1]
		j.olhar_para(v[2])
		main.atirador.visible = true
		main._atualizar_zonas(false)
		if main.salas_longe: main.salas_longe.terminar()
		var bichos: Array = []
		for i in 3:
			var z := h.nascer(i, false, v[3] + Vector3((i % 2) * 1.6 - 0.8, 0.05, float(i / 2) * 1.5))
			z._nascendo = 0.01
			bichos.append(z)
		for k in 14: await process_frame
		for z in bichos: z.set_physics_process(false)
		for k in 6: await process_frame
		root.get_texture().get_image().save_png(a[0].path_join(v[0] + ".png"))
		var t := Time.get_ticks_usec()
		for k in 25: await process_frame
		print("VISTA %s ms=%.0f draws=%d tris=%d" % [v[0], (Time.get_ticks_usec() - t) / 25000.0, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		for z in bichos: h.vivos.erase(z); z.queue_free()
	quit()
