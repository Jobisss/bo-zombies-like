extends SceneTree
## Fotos dos postos de munição e de cura (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_postos.gd -- <saida> [mapa]
## Todos os postos do mapa, vistos de frente; o primeiro de cada tipo também de perto, de lado e usado.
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
	main.carregar(args[1] if args.size() > 1 else "terreo_expandido")
	main.construtor.modo_cena = false  # a sala1 é cenário de história: aqui usa os postos dela
	await process_frame
	main._entrar_no_teste()
	await create_timer(1.0).timeout
	while is_instance_valid(main._tela_carregando):
		await process_frame
	main.horda.ligada = false
	main.jogador.set_physics_process(false)
	main.atirador.visible = false
	(main.get_node("Hud") as CanvasLayer).visible = false
	var vistos := {}
	var n := 0
	for it: Dictionary in main.loja.itens:
		var no: Node3D = it["no"]
		var nome := "%02d_%s" % [n, it["tipo"]]
		n += 1
		print(nome, " ", no.global_position)
		await _foto(main, nome, no, Vector3(0.6, 1.6, 2.4), Vector3(0, 1.25, 0))
		await create_timer(1.2).timeout  # a sala acende aos poucos (SalasLonge)
		await _foto(main, nome, no, Vector3(0.6, 1.6, 2.4), Vector3(0, 1.25, 0))
		if vistos.has(it["tipo"]):
			continue
		vistos[it["tipo"]] = true
		await _foto(main, nome + "_perto", no, Vector3(0.25, 1.55, 1.25), Vector3(0, 1.28, 0))
		await _foto(main, nome + "_lado", no, Vector3(1.1, 1.6, 0.9), Vector3(0, 1.25, 0))
		main.horda.vida_jogador = 30.0
		var at: Atirador = main.atirador
		var k := at.indice_de("lutogun")
		at.dar_arma(k)
		at.municao[k]["reserva"] = 0
		at.visible = false
		main.loja.usar(it)
		await create_timer(1.0).timeout
		it["t"] *= 0.45
		for f in 3: await process_frame
		await _foto(main, nome + "_usado", no, Vector3(0.25, 1.55, 1.25), Vector3(0, 1.28, 0))
	quit()
