extends SceneTree
## Fotos das salas do mapa térreo para comparar texturas (não vai pro jogo).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_texturas.gd -- <mapa.json> <pasta_saida>

const VISTAS := [
	["1_salao", Vector3(16.5, 1.6, 29.5), Vector3(32, 1.3, 16)],
	["2_salao_parede", Vector3(24, 1.6, 22), Vector3(15, 1.2, 30)],
	["3_recepcao", Vector3(12.5, 1.6, 30.5), Vector3(2, 1.2, 14)],
	["4_copa", Vector3(12.5, 1.6, 10.5), Vector3(2, 1.0, 2)],
	["5_estudio", Vector3(30, 1.6, 10.5), Vector3(16, 1.2, 2)],
	["6_servidores", Vector3(62, 1.6, 10.5), Vector3(40, 1.2, 2)],
	["7_galpao", Vector3(62, 1.8, 30), Vector3(42, 2.5, 14)],
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var mapa: String = args[0]
	var saida: String = args[1]
	var so: String = args[2] if args.size() > 2 else ""
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.aplicar_tipo_luz(OS.get_environment("LUZ") if OS.get_environment("LUZ") != "" else "assada", 0.42)
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(mapa))
	main.construtor.importar(dados)
	main.construtor.set_ativo(false)
	main.construtor.agrupar_malhas(true)
	main.painel.visible = false
	for h in main.get_node("Hud").get_children():
		if h is CanvasItem:
			h.visible = false
	# estilo HQ: CONTORNO=0 desliga o contorno, CEL=0 desliga a luz em tons
	main.aplicar_estilo_hq(OS.get_environment("CONTORNO") != "0", OS.get_environment("CEL") != "0")
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	root.add_child(cam)
	cam.make_current()
	# PS1=360 (ou 540/720): desenha o mundo baixo como no jogo
	if OS.get_environment("PS1") != "":
		var TelaPS1 = load("res://scripts/tela_ps1.gd")
		TelaPS1.altura = int(OS.get_environment("PS1"))
		var tp = TelaPS1.new()
		root.add_child(tp)
		tp.ligar(cam)
		main._tela_ps1 = tp
	var t0 := Time.get_ticks_msec()
	for k in 40:
		await process_frame
	for n in main.get_children():
		if n.has_method("assando"):
			while n.assando() and Time.get_ticks_msec() - t0 < 60000:
				await process_frame
	for k in 10:
		await process_frame
	# VISTAS='[["nome",[x,y,z],[x,y,z]],...]' troca as vistas (outro mapa)
	var vistas: Array = VISTAS
	if OS.get_environment("VISTAS") != "":
		vistas = []
		for v in JSON.parse_string(OS.get_environment("VISTAS")):
			vistas.append([v[0], Vector3(v[1][0], v[1][1], v[1][2]), Vector3(v[2][0], v[2][1], v[2][2])])
	for v in vistas:
		if so != "" and not String(v[0]).begins_with(so):
			continue
		cam.global_position = v[1]
		cam.look_at(v[2])
		cam.make_current()
		for k in 6:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png(saida.path_join(v[0] + ".png"))
	quit()
