extends SceneTree
## Fotos dos cômodos do térreo na altura dos olhos (não é teste), para comparar antes e depois.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_comodos.gd -- <saida> [só estas vistas...]
## ENERGIA=0: antes do gerador.
const VISTAS := [
	["01_salao_so", Vector3(15.5, 0, 31), Vector3(24, 1.2, 21)],
	["02_salao_no", Vector3(16, 0, 14), Vector3(28, 1.1, 20)],
	["03_salao_leste", Vector3(38.5, 0, 30.5), Vector3(31, 1.2, 22)],
	["04_salao_corredor", Vector3(38, 0, 23.6), Vector3(38, 1.4, 13)],
	["11_rec_entrada", Vector3(1.2, 0, 25), Vector3(10.5, 1.3, 14)],
	["12_rec_sul", Vector3(12.8, 0, 14), Vector3(4, 1.0, 28)],
	["13_rec_espera", Vector3(9, 0, 24.5), Vector3(0.5, 1.0, 30.5)],
	["21_copa_a", Vector3(13, 0, 11), Vector3(3, 1.2, 1.5)],
	["22_copa_b", Vector3(1.2, 0, 1.6), Vector3(11, 1.1, 10)],
	["31_est_a", Vector3(31, 0, 9), Vector3(20, 1.2, 4)],
	["32_est_b", Vector3(15, 0, 1.2), Vector3(26, 1.2, 9)],
	["33_est_leste", Vector3(23, 0, 6.5), Vector3(31.5, 1.2, 4)],
	["41_noc_oeste", Vector3(33, 0, 10.5), Vector3(44, 1.2, 4.5)],
	["42_noc_leste", Vector3(54, 0, 6), Vector3(64, 1.3, 6)],
	["43_noc_meio", Vector3(46, 0, 6), Vector3(34, 1.2, 3)],
	["51_gal_norte", Vector3(54, 0, 13), Vector3(50, 1.6, 30)],
	["52_gal_no", Vector3(48.5, 0, 22), Vector3(41, 1.4, 13)],
	["53_gal_se", Vector3(56, 0, 20), Vector3(63.5, 1.6, 29)],
	["54_gal_sul", Vector3(54, 0, 30.5), Vector3(54, 2.4, 12)],
	["14_rec_mural", Vector3(5.5, 0, 24), Vector3(14, 1.6, 16.5)],
	["05_salao_sul", Vector3(27, 0, 26.8), Vector3(25, 1.4, 32)],
	["44_noc_sul", Vector3(50, 0, 4), Vector3(45, 1.3, 12)],
	["23_copa_pia", Vector3(6.4, 0, 5.2), Vector3(5, 1.4, 0)],
	["34_est_discos", Vector3(27, 0, 8), Vector3(21.5, 1.5, 11.9)],
	["83_ret_norte", Vector3(76, 0, 50), Vector3(71.5, 1.5, 40)],
	["84_ret_elevador", Vector3(75, 0, 46), Vector3(78.5, 1.4, 56)],
	["61_pat", Vector3(4, 0, 53), Vector3(26, 1.6, 40)],
	["71_arena", Vector3(66, 0, 38), Vector3(80, 2.0, 22)],
	["72_arena_norte", Vector3(86, 0, 14), Vector3(70, 1.6, 30)],
	["81_ret_a", Vector3(66, 0, 42), Vector3(80, 1.3, 53)],
	["82_ret_b", Vector3(86.5, 0, 42), Vector3(70, 1.2, 53)],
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
	if main.missao: main.missao.definir_energia(OS.get_environment("ENERGIA") != "0")
	var luz: LuzAssada = main.luz_assada
	luz.pressa = true
	RenderingServer.render_loop_enabled = false   # não desenha enquanto a luz assa: bem mais rápido sem placa de vídeo
	var todas: Array = []
	for z in main.construtor.zonas_vis: todas.append(z["nome"])
	luz.pedir_zonas(todas)
	while not luz.zonas_prontas(todas) or is_instance_valid(main._tela_carregando) or luz.assando() or not luz._faltam().is_empty():
		await process_frame
	RenderingServer.render_loop_enabled = true
	print("LUZ ms=%d luzes=%d vertices=%d" % [luz.ultimo_ms, luz.ultimo_luzes, luz.ultimo_vertices])
	main.atirador.visible = false
	for c in main.get_children():
		if c is CanvasLayer and c.name != "TelaPS1": c.visible = c.get_script() != null and "tela_ps1" in String(c.get_script().resource_path)
	var rs := RenderingServer
	for v in VISTAS:
		if a.size() > 1 and not a.slice(1).has(String(v[0]).left(2)): continue
		j.global_position = v[1]
		j.olhar_para(v[2])
		main._atualizar_zonas(false)
		if main.salas_longe: main.salas_longe.terminar()
		for k in 10: await process_frame
		root.get_texture().get_image().save_png(a[0].path_join(v[0] + ".png"))
		print("VISTA %s draws=%d tris=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
