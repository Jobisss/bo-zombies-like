extends SceneTree
## Fotos de perto da Caixa da Bitonet no térreo: fechada, de lado, de longe e com a luz de cada raridade (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_caixa_perto.gd -- <saida> [indice do baú]
var _saida: String


func _foto(main: Node, nome: String, no: Node3D, de: Vector3, para: Vector3) -> void:
	var j: Jogador = main.jogador
	var olho := no.global_transform * de
	var alvo := no.global_transform * para
	j.global_position = olho - Vector3(0, 1.6, 0)
	j.look_at(Vector3(alvo.x, j.global_position.y, alvo.z), Vector3.UP)
	j.camera.look_at(alvo)
	for k in 6: await process_frame
	root.get_texture().get_image().save_png(_saida.path_join(nome + ".png"))


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	await create_timer(7.0).timeout  # tela de carregamento
	main.horda.ligada = false
	main.jogador.set_physics_process(false)
	main.atirador.visible = false
	(main.get_node("Hud") as CanvasLayer).visible = false
	var cx: CaixaBitonet = main.loja.caixa
	if args.size() > 1:
		cx.ativo = int(args[1])
	cx._colocar_feixe()
	cx._atualizar_ativos()
	var no: Node3D = cx.baus[cx.ativo]["no"]
	print("chao ", no.global_position)
	await _foto(main, "1_frente", no, Vector3(0.45, 1.05, 1.7), Vector3(0, 0.15, 0))
	await _foto(main, "2_lado", no, Vector3(-1.2, 0.9, 1.0), Vector3(0, 0.42, 0))
	await _foto(main, "3_longe", no, Vector3(1.0, 1.7, 5.5), Vector3(0, 1.1, 0))
	cx._abrir()
	for r: String in ["incomum", "rara", "lendaria"]:
		for i in cx.sorteio:
			if CaixaBitonet.raridade(main.atirador.armas[i]) == r:
				cx.sorteada = i
		cx.t = 0.0
		cx.estado = "girando"
		await create_timer(0.9).timeout
		cx._suporte.rotation.y = no.global_rotation.y + 0.25
		await _foto(main, "4_" + r, no, Vector3(0.5, 1.6, 2.0), Vector3(0, 0.3, 0))
	quit()
