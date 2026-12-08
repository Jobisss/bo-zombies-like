extends SceneTree
## Fotos e medidas da luz no mapa da sala de referência (não é teste automático; não vai pro jogo).
## godot --path . --resolution 1280x720 -s tests/_foto_luz2.gd -- <tipo> <mapa.json> <pasta_saida> [ambiente]
const VISTAS := [
	["1_varanda", Vector3(-15, 10.6, -33.8), Vector3(-30, 10.2, -33.2)],
	["2_escritorio", Vector3(-14.5, 10.6, -28.8), Vector3(-30, 9.6, -29.2)],
	["3_corredor_vidro", Vector3(-13.2, 9.7, -25.9), Vector3(0, 9.0, -26.6)],
	["4_escada_alta", Vector3(-2.6, 4.8, -22.5), Vector3(-6.5, 6.6, -15.5)],
	["5_sala_vidro", Vector3(-1.5, 9.7, -30.5), Vector3(-12, 8.8, -28)],
	["6_de_dentro", Vector3(-24, 10.6, -27), Vector3(-20, 10.0, -36)],
	["7_baixo", Vector3(-6.8, 4.8, -5.5), Vector3(3, 4.0, -1)],
	["8_audio", Vector3(0.5, 4.8, -8), Vector3(-6, 4.0, -12)],
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[2]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.aplicar_tipo_luz(args[0], float(args[3]) if args.size() > 3 else 0.25)
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	print("PECAS ", main.construtor.importar(dados))
	if main.has_method("_aplicar_ambientacao"):
		main._aplicar_ambientacao()
	main.aplicar_sombras(true, false)
	main.construtor.set_ativo(false)
	main.construtor.agrupar_malhas(true)
	main.painel.visible = false
	for h in main.get_node("Hud").get_children():
		if h is CanvasItem:
			h.visible = false
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	root.add_child(cam)
	cam.make_current()
	if ResourceLoader.exists("res://scripts/tela_ps1.gd"):  # estilo PS1, se o projeto tiver
		var tela: CanvasLayer = load("res://scripts/tela_ps1.gd").new()
		root.add_child(tela)
		tela.ligar(cam)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var la: LuzAssada = main.luz_assada
	var t0 := Time.get_ticks_msec()
	for k in 40:
		await process_frame
	while la.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	for k in 10:
		await process_frame
	if main.brilhos.visible:
		main.brilhos.reconstruir()
	print("ASSADA ms=%d luzes=%d vertices=%d" % [la.ultimo_ms, la.ultimo_luzes, la.ultimo_vertices])
	var folha := Image.create(1600, 450 * ceili(VISTAS.size() / 2.0), false, Image.FORMAT_RGB8)
	var nf := 0
	for v in VISTAS:
		cam.global_position = v[1]
		cam.look_at(v[2])
		for k in 6:
			await process_frame
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(saida.path_join("%s.png" % v[0]))
		img.resize(800, 450, Image.INTERPOLATE_BILINEAR)
		folha.blit_rect(img, Rect2i(0, 0, 800, 450), Vector2i(800 * (nf % 2), 450 * (nf / 2)))
		nf += 1
		var t := Time.get_ticks_usec()
		for k in 60:
			await process_frame
		print("VISTA %s ms=%.2f draws=%d prims=%d" % [v[0], (Time.get_ticks_usec() - t) / 60000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	folha.save_png(saida.path_join("folha.png"))
	quit()
