extends SceneTree
## Fotos do mapa interativo (não é teste automático; não vai pro jogo).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_interativos.gd -- <pasta_saida>

func _foto(saida: String, nome: String) -> void:
	root.get_texture().get_image().save_png(saida.path_join(nome + ".png"))
	print("FOTO ", nome, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if args.size() > 0 else "/tmp/fotos_int"
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	var c: Construtor = main.construtor
	main._entrar_no_teste()
	main._hud_tiro.visible = false
	var it: Interativos = main.interativos
	var t0 := Time.get_ticks_msec()
	for k in 40:
		await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	# um monitor com outros perto
	var mon: Dictionary = {}
	for o in it._objetos:
		if c.pecas[o["i"]]["id"] == "monitor":
			mon = o
			break
	var alvo: Vector3 = (mon["no"] as Node3D).global_position
	var frente: Vector3 = (mon["no"] as Node3D).global_basis.z
	var j: Jogador = main.jogador
	j.global_position = Vector3(alvo.x, alvo.y - 0.75, alvo.z) + frente * 2.6 + (mon["no"] as Node3D).global_basis.x * 0.8
	j.olhar_para(alvo + Vector3(0, 0.1, 0))
	main.atirador.visible = false
	for k in 20:
		await process_frame
	_foto(saida, "1_antes")
	var perto := it._objetos.filter(func(o: Dictionary) -> bool: return (o["no"] as Node3D).global_position.distance_to(alvo) < 3.0)
	for o in perto:
		var corpo: RigidBody3D = o["corpo"]
		it.levar_tiro(corpo, corpo.global_position + Vector3.UP * 0.35, (corpo.global_position - j.camera.global_position).normalized(), 120.0)
	for k in 9:
		await physics_frame
	await process_frame
	_foto(saida, "2_voando")
	for k in 120:
		await physics_frame
	await process_frame
	_foto(saida, "3_depois")
	# uma porta aberta
	var p: Dictionary = it._portas[it._portas.size() - 1]
	var piv: Node3D = p["piv"]
	it._empurrar_porta(p, (p["no"] as Node3D).global_basis.z, false)
	j.global_position = piv.global_position + (p["no"] as Node3D).global_basis.z * -3.0 + (p["no"] as Node3D).global_basis.x * 0.5
	j.global_position.y = (p["no"] as Node3D).global_position.y
	j.olhar_para(piv.global_position + Vector3(0, 1.2, 0) + (p["no"] as Node3D).global_basis.x * 0.5)
	for k in 30:
		await physics_frame
	await process_frame
	_foto(saida, "4_porta")
	quit()
