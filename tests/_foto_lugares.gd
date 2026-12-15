extends SceneTree
## Fotos dos colegas nos lugares deles (precisa de janela, não roda com --headless):
## godot --path . --resolution 1280x720 -s tests/_foto_lugares.gd -- <pasta de saída>
## Também mede quantos desenhos (draw calls) os colegas custam na vista do corredor.

var saida := "res://.godot"


func _initialize() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		saida = OS.get_cmdline_user_args()[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main._entrar_no_teste()
	var ce: Cenas = main.cenas
	var j: Jogador = main.jogador
	await create_timer(4.0).timeout
	await _foto("lugares_1_intro_coronel.png")
	for k in 40:
		ce.dialogo.avancar()
	_ir(j, Vector3(-20.0, 9.0, -31.0), 90.0)  # tira o jogador da frente das fotos
	var cam := Camera3D.new()
	cam.fov = 70.0
	root.add_child(cam)
	cam.current = true
	var ps1: Node = main.get("_tela_ps1")
	if ps1:
		ps1.set("_origem", cam)  # a tela PS1 desenha pela câmera que ela segue
	# o Coronel contornando a mesa pela ponta do ar-condicionado
	await create_timer(6.5).timeout
	cam.global_position = Vector3(-14.3, 11.4, -25.6)
	cam.look_at(Vector3(-19.5, 9.2, -30.0))
	await _foto("lugares_0_coronel_andando.png")
	# espera ele sentar (e a luz assada terminar)
	await create_timer(12.0).timeout
	# o seu lugar, do mesmo ângulo da foto do Jobiss: atrás da sua cadeira vazia
	cam.global_position = Vector3(-24.96, 10.75, -31.2)
	cam.look_at(Vector3(-24.96, 9.7, -27.2))
	await _foto("lugares_5_meu_pc.png")
	cam.global_position = Vector3(-22.4, 11.5, -25.3)
	cam.look_at(Vector3(-23.2, 9.0, -29.0))
	await _foto("lugares_2_de_cima.png")
	cam.global_position = Vector3(-14.4, 11.0, -28.4)
	cam.look_at(Vector3(-24.0, 9.3, -28.4))
	await _foto("lugares_3_do_ar_condicionado.png")
	cam.current = false
	j.camera.current = true
	if ps1:
		ps1.set("_origem", j.camera)
	_ir(j, Vector3(-31.0, 9.0, -26.1), -100.0)
	await create_timer(0.6).timeout
	await _foto("lugares_4_corredor.png")
	var com := _desenhos()
	ce.lugares.process_mode = Node.PROCESS_MODE_DISABLED
	for s in ce.lugares.sentados:
		(s["no"] as Node3D).visible = false
	for k in 4:
		await process_frame
	var sem := _desenhos()
	print("draw calls na vista do corredor: com colegas %d, sem %d (colegas custam %d)" % [com, sem, com - sem])
	quit()


func _desenhos() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _ir(j: Jogador, p: Vector3, giro: float) -> void:
	j.global_position = p
	j._seguro = Vector3.INF
	j.rotation.y = deg_to_rad(giro)
	j.definir_inclinacao(-0.12)


func _foto(nome: String) -> void:
	for k in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var caminho := saida.path_join(nome)
	if caminho.begins_with("res://"):
		caminho = ProjectSettings.globalize_path(caminho)
	root.get_texture().get_image().save_png(caminho)
	print("foto ", caminho)
