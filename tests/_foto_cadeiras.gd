extends SceneTree
## Foto de perto da cadeira do Gustavo (para ver se o pé com rodinhas encosta no piso):
## godot --path . --resolution 1280x720 -s tests/_foto_cadeiras.gd -- <nome.png>

func _initialize() -> void:
	var nome := "cadeiras.png"
	if OS.get_cmdline_user_args().size() > 0:
		nome = OS.get_cmdline_user_args()[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main._entrar_no_teste()
	var ce: Cenas = main.cenas
	await create_timer(3.0).timeout
	for k in 40:
		ce.dialogo.avancar()
	main.jogador.global_position = Vector3(-27.0, 9.0, -31.0)
	var cam := Camera3D.new()
	cam.fov = 60.0
	root.add_child(cam)
	cam.current = true
	var ps1: Node = main.get("_tela_ps1")
	if ps1:
		ps1.set("_origem", cam)
	cam.global_position = Vector3(-17.7, 9.75, -31.2)
	cam.look_at(Vector3(-19.4, 9.25, -29.6))
	await create_timer(6.0).timeout  # luz assada
	for k in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var caminho := ProjectSettings.globalize_path("res://.godot").path_join(nome)
	root.get_texture().get_image().save_png(caminho)
	print("foto ", caminho)
	quit()
