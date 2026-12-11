extends SceneTree
## As peças de 2026-12-11 dentro do jogo (luz assada, modo de teste) numa sala pequena.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_pecas_jogo.gd -- <pasta_saida>

func _foto(saida: String, nome: String) -> void:
	root.get_texture().get_image().save_png(saida.path_join(nome + ".png"))
	print("FOTO ", nome, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if args.size() > 0 else "/tmp/fotos_pecas_jogo"
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	var c: Construtor = main.construtor
	c.limpar()
	var lista: Array = []
	for ix in 7:
		for iz in 6:
			lista.append({"id": "chao", "x": -6.0 + ix * 2.0, "y": 0.0, "z": -7.0 + iz * 2.0})
	for ix in 7:
		lista.append({"id": "parede", "x": -6.0 + ix * 2.0, "y": 0.0, "z": -8.1})
	lista.append({"id": "telao_noc", "x": -3.0, "y": 0.0, "z": -8.0 + 0.06})
	lista.append({"id": "video_wall_noc", "x": 2.5, "y": 0.0, "z": -8.0 + 0.06})
	lista.append({"id": "bancada_marceneiro", "x": -4.5, "y": 0.0, "z": -5.5})
	lista.append({"id": "serra_bancada", "x": -1.5, "y": 0.0, "z": -5.0})
	lista.append({"id": "pilha_tabuas", "x": 3.5, "y": 0.0, "z": -5.0})
	lista.append({"id": "carro_hatch_escada", "x": -3.5, "y": 0.0, "z": -1.0, "giro": 90.0, "variante": 1})
	lista.append({"id": "caminhonete_madeira", "x": 2.5, "y": 0.0, "z": -1.5, "giro": 70.0})
	lista.append({"id": "spawn_jogador", "x": 0.0, "y": 0.0, "z": 3.5})
	c.adicionar_varias(lista)
	await process_frame
	main._entrar_no_teste()
	main._hud_tiro.visible = false
	main.atirador.visible = false
	var t0 := Time.get_ticks_msec()
	for k in 40:
		await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var j: Jogador = main.jogador
	j.global_position = Vector3(0, 0.1, 4.0)
	j.olhar_para(Vector3(0, 1.2, -6))
	for k in 20:
		await process_frame
	_foto(saida, "1_sala")
	j.global_position = Vector3(-1.0, 0.1, -3.5)
	j.olhar_para(Vector3(-2.5, 1.6, -8))
	for k in 20:
		await process_frame
	_foto(saida, "2_telao")
	quit()
