extends SceneTree
## Luz das telas ao vivo: foto da fileira de monitores, derruba alguns e tira outra (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_telas.gd -- <saida> [clima]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	if args.size() > 1:
		main.aplicar_tipo_luz(args[1], 0.42)
	await process_frame
	main._entrar_no_teste()
	main.horda.alternar()
	main._hud_tiro.visible = false
	var it: Interativos = main.interativos
	var c: Construtor = main.construtor
	var t0 := Time.get_ticks_msec()
	for k in 40: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	# monitores da mesa grande do 3º andar (perto de x -21, z -28)
	var mons: Array = []
	for o in it._objetos:
		var id: String = c.pecas[o["i"]]["id"]
		var p: Vector3 = (o["no"] as Node3D).global_position
		if id.begins_with("monitor") and p.y > 9.0 and Vector2(p.x + 21.0, p.z + 28.0).length() < 5.0:
			mons.append(o)
	print("monitores perto: ", mons.size(), " telas acesas: ", main.telas.telas_acesas().size())
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var olho := Vector3(-18.0, 10.5, -25.6)
	var alvo := Vector3(-20.5, 9.75, -28.2)
	j.global_position = olho - Vector3(0, 1.62, 0)
	var d := alvo - olho
	j.rotation.y = atan2(-d.x, -d.z)
	j._inclinacao = atan2(d.y, Vector2(d.x, d.z).length())
	main.atirador.visible = false
	for k in 30: await process_frame
	root.get_texture().get_image().save_png(saida.path_join("1_antes.png"))
	# derruba metade dos monitores com tiro (alguns apagam a tela)
	var n := 0
	for o in mons:
		if n % 2 == 0:
			var corpo: RigidBody3D = o["corpo"]
			it.levar_tiro(corpo, corpo.global_position + Vector3(0, 0.2, 0), Vector3(0.3, 0.1, 1.0).normalized(), 90.0)
		n += 1
	await create_timer(2.5).timeout
	root.get_texture().get_image().save_png(saida.path_join("2_depois.png"))
	print("telas acesas depois: ", main.telas.telas_acesas().size())
	quit()
