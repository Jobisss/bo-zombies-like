extends SceneTree
## Fotos do rack de servidores (não é teste automático; não vai pro jogo).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_rack.gd -- <tipo> <mapa.json> <pasta_saida>

const VISTAS := [
	["rack_geral", Vector3(1.6, 1.7, 0.6), Vector3(-1.3, 1.0, -3.3)],
	["rack_aberto", Vector3(0.2, 1.3, -1.2), Vector3(-1.2, 1.0, -3.3)],
	["rack_perto", Vector3(-2.0, 1.2, -1.9), Vector3(-2.6, 0.9, -3.3)],
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var tipo: String = args[0] if args.size() > 0 else "assada"
	var mapa: String = args[1] if args.size() > 1 else ""
	var saida: String = args[2] if args.size() > 2 else "/tmp/fotos"
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.aplicar_tipo_luz(tipo, 0.42)
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(mapa))
	print("PECAS ", main.construtor.importar(dados))
	main.construtor.set_ativo(false)
	main.construtor.agrupar_malhas(true)
	main.painel.visible = false
	for h in main.get_node("Hud").get_children():
		if h is CanvasItem:
			h.visible = false
	var cam := Camera3D.new()
	cam.fov = 60.0
	root.add_child(cam)
	cam.make_current()
	var t0 := Time.get_ticks_msec()
	for k in 40:
		await process_frame
	for n in main.get_children():
		if n.has_method("assando"):
			while n.assando() and Time.get_ticks_msec() - t0 < 30000:
				await process_frame
	for k in 10:
		await process_frame
	for v in VISTAS:
		cam.global_position = v[1]
		cam.look_at(v[2])
		for k in 6:
			await process_frame
		root.get_texture().get_image().save_png(saida.path_join("%s_%s.png" % [v[0], tipo]))
		var rs := RenderingServer
		print("VISTA %s draws=%d prims=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
