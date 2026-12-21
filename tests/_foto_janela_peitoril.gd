extends SceneTree
## Fotos da janela com peitoril no térreo expandido e da criatura pulando por cima (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_janela_peitoril.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	h.ligada = false
	main.jogador.travado = true
	main.atirador.visible = false
	main.jogador.set_physics_process(false)
	for hh in main.get_node("Hud").get_children():
		if hh is CanvasItem: hh.visible = false
	var t0 := Time.get_ticks_msec()
	for k in 5: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 300000:
		await process_frame
	print("LUZ pronta em %d ms" % (Time.get_ticks_msec() - t0))
	while not h.nav_pronta: await process_frame
	# janela J2 (27, 32) do Salão: de dentro
	_olhar(main, Vector3(26.2, 1.4, 29.6), Vector3(27.0, 0.9, 32.0))
	for k in 8: await process_frame
	root.get_texture().get_image().save_png(saida.path_join("p1_janela_dentro.png"))
	# arranca todas as tábuas e põe uma criatura vindo de fora
	var b: Barricadas = main.barricadas
	var jan: Dictionary = {}
	for j in b.janelas:
		if (j["xf"] as Transform3D).origin.distance_to(Vector3(27, 0, 32)) < 0.5: jan = j
	while int(jan["tabuas"]) > 0: b.arrancar(jan)
	main.jogador.global_position = Vector3(27.0, 0.05, 27.5)
	var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(27.0, 0, 34.2))
	z._nascendo = 0.0
	z.alvo = main.jogador
	_olhar(main, Vector3(28.6, 1.5, 29.4), Vector3(27.0, 1.0, 32.0))
	var foto := 0
	var maior := 0.0
	for k in 60 * 6:
		await physics_frame
		maior = maxf(maior, z._peitoril_aplicado)
		if foto == 0 and z._peitoril_aplicado > 0.85:
			foto = 1
			Engine.time_scale = 0.01
			for q in 3: await process_frame
			Engine.time_scale = 1.0
			root.get_texture().get_image().save_png(saida.path_join("p2_pulando.png"))
	print("pulo maior = %.2f  posicao final = %s" % [maior, z.global_position])
	root.get_texture().get_image().save_png(saida.path_join("p3_dentro.png"))
	_olhar(main, Vector3(27.0, 1.6, 36.0), Vector3(27.0, 1.2, 32.0))
	for k in 8: await process_frame
	root.get_texture().get_image().save_png(saida.path_join("p4_janela_fora.png"))
	quit()


func _olhar(main: Node, olho: Vector3, alvo: Vector3) -> void:
	var j: Node3D = main.jogador
	j.global_position = olho - Vector3(0, 1.6, 0)
	j.look_at(Vector3(alvo.x, j.global_position.y, alvo.z), Vector3.UP)
	var cam: Camera3D = main.jogador.camera
	cam.look_at(alvo, Vector3.UP)
