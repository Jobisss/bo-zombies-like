extends SceneTree
## Foto do portão que fecha as portas do Galpão na luta do Encarregado (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_barreira_chefe.gd -- <saida>
func _mirar(main: Node, de: Vector3, para: Vector3) -> void:
	main.jogador.global_position = de - Vector3(0, 1.6, 0)
	main.jogador.look_at(Vector3(para.x, main.jogador.global_position.y, para.z), Vector3.UP)
	main.jogador.camera.look_at(para)


func _esperar(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await process_frame


func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 30: await process_frame
	var m: Missao = main.missao
	m.definir_energia(true)
	for pt in main.progressao.portas:
		if not pt["aberta"]:
			main.progressao._abrir(pt)
	m._fechar_arena("Galpão")
	await _esperar(1.5)
	var i := 0
	for b in m._barreiras:
		var p: Vector3 = b.global_position
		var n: Vector3 = b.global_transform.basis.z
		var lado := 1.0 if main.progressao.zona_em(p + n * 1.2) == "Galpão" else -1.0
		_mirar(main, p + n * lado * 5.5 + Vector3(0.8, 1.7, 0), p + Vector3(0, 1.4, 0))
		for k in 8: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join("barreira_%d.jpg" % i), 0.85)
		i += 1
	quit()
