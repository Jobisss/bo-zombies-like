extends SceneTree
## Fotos das salas distantes pelas portas abertas em fila (não é teste): o que se vê onde a sala saiu
## de cena, antes e depois da troca, e quanto custa.
## troca: a passagem de clara para escura quadro a quadro, do NOC do Estúdio visto da Copa.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_longe.gd -- <saida> [tudo] [zoom] [troca]
const VISTAS := [
	["l1_recepcao_leste", Vector3(3.0, 1.6, 22.0), Vector3(60.0, 1.4, 22.0)],
	["l2_copa_sul", Vector3(6.0, 1.6, 4.0), Vector3(6.0, 1.4, 40.0)],
	["l3_copa_leste", Vector3(8.0, 1.6, 6.0), Vector3(50.0, 1.4, 6.0)],
	["l4_salao_leste", Vector3(30.0, 1.6, 22.0), Vector3(70.0, 1.4, 22.0)],
	["l5_noc_sul", Vector3(54.0, 1.6, 4.0), Vector3(54.0, 1.4, 45.0)],
	["l6_arena_oeste", Vector3(70.0, 1.6, 22.0), Vector3(10.0, 1.4, 22.0)],
	["l7_retorno_norte", Vector3(78.0, 1.6, 50.0), Vector3(66.0, 1.4, 20.0)],
	["l8_patio", Vector3(30.0, 1.6, 40.0), Vector3(80.0, 2.2, 30.0)],
]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var saida: String = a[0]
	if a.has("tudo"):
		load("res://scripts/main.gd").zonas_ligadas = false
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	main.jogador.travado = true
	main.jogador.set_physics_process(false)
	main.atirador.visible = false
	main.horda.ligada = false
	for h in main.get_node("Hud").get_children():
		if h is CanvasItem: h.visible = false
	for p in main.progressao.portas:
		if not p["aberta"]: main.progressao._abrir(p)
	if main.missao: main.missao.definir_energia(true)
	var luz: LuzAssada = main.luz_assada
	luz.pressa = true
	while is_instance_valid(main._tela_carregando) or luz.assando() or not luz._faltam().is_empty():
		await process_frame
	for k in 40: await process_frame
	var cam: Camera3D = main.jogador.camera
	if a.has("troca"):
		var v: Array = VISTAS[2]
		var perto := Camera3D.new()
		perto.fov = 22.0
		root.add_child(perto)
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		main.jogador.olhar_para(v[2])
		perto.global_transform = cam.global_transform
		main._tela_ps1._origem = perto
		var sl: SalasLonge = main.salas_longe
		main.set_process(false)
		sl.set_process(false)
		main._atualizar_zonas(false)
		sl.terminar()
		var fim: Dictionary = sl._vis.duplicate()
		var todas := {}
		for z in main.construtor.zonas_vis: todas[z["nome"]] = true
		sl.mostrar(todas)
		sl.terminar()
		sl.mostrar(fim)
		for i in 6:
			# 0 a 80% da troca, 99% (peças de verdade) e o fim (silhueta)
			var alvo: float = [0.0, 0.3, 0.5, 0.7, 0.99, 1.0][i] * SalasLonge.TROCA
			if i > 0: sl._passo(alvo - sl._t)
			for k in 3: await process_frame
			root.get_texture().get_image().save_jpg(saida.path_join("l%d_troca.jpg" % i), 0.9)
		quit()
		return
	for v in VISTAS:
		if a.has("zoom") and v[0] in ["l4_salao_leste", "l7_retorno_norte", "l8_patio"]: continue
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		main.jogador.olhar_para(v[2])
		main._atualizar_zonas(false)
		if main.get("salas_longe"): main.salas_longe.terminar()
		for k in 5: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join(v[0] + ".jpg"), 0.9)
		if a.has("zoom"):
			var perto := Camera3D.new()
			perto.fov = 22.0
			root.add_child(perto)
			perto.global_transform = cam.global_transform
			main._tela_ps1._origem = perto
			for k in 3: await process_frame
			root.get_texture().get_image().save_jpg(saida.path_join(v[0] + "_zoom.jpg"), 0.9)
			main._tela_ps1._origem = cam
			perto.queue_free()
		var rs := RenderingServer
		print("VISTA %s zona=%s draws=%d tris=%d" % [v[0], main._zona_em(v[1]), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
