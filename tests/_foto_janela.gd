extends SceneTree
## Fotos das criaturas arrancando as tábuas (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_janela.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("referencia_terreo")
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	h.ligada = false
	main.jogador.global_position = Vector3(30.5, 0.1, 27.0)
	main.jogador.travado = true
	main.atirador.visible = false
	main.jogador.set_physics_process(false)
	for hh in main.get_node("Hud").get_children():
		if hh is CanvasItem and not hh.name in ["Pontos"]: hh.visible = false
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	while not h.nav_pronta: await process_frame
	for dx in [-0.5, 0.4, 1.2]:
		var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(27.0 + dx, 0, 34.5 + absf(dx)))
		z._nascendo = 0.0
	_olhar(main, Vector3(25.0, 0.05, 28.6), Vector3(27.0, 1.1, 32.5))
	for k in 60 * 4: await physics_frame
	root.get_texture().get_image().save_png(saida.path_join("j1_arrancando.png"))
	for k in 60 * 6: await physics_frame
	root.get_texture().get_image().save_png(saida.path_join("j2_entrando.png"))
	_olhar(main, Vector3(17.0, 0.05, 30.5), Vector3(30.0, 0.8, 22.0))
	for k in 60 * 2: await physics_frame
	root.get_texture().get_image().save_png(saida.path_join("j3_salao.png"))
	quit()


func _olhar(main: Node, pe: Vector3, alvo: Vector3) -> void:
	var j: Node3D = main.jogador
	j.global_position = pe
	j.look_at(Vector3(alvo.x, pe.y, alvo.z), Vector3.UP)
	var cam: Camera3D = main.jogador.camera
	var olho := cam.global_position
	cam.rotation.x = atan2(alvo.y - olho.y, Vector2(alvo.x - olho.x, alvo.z - olho.z).length())
