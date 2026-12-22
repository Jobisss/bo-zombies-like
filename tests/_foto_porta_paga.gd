extends SceneTree
## Fotos das portas pagas fechadas (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_porta_paga.gd -- <saida>
func _mirar(main: Node, de: Vector3, para: Vector3) -> void:
	main.jogador.global_position = de - Vector3(0, 1.6, 0)
	main.jogador.look_at(Vector3(para.x, main.jogador.global_position.y, para.z), Vector3.UP)
	main.jogador.camera.look_at(para)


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
	main.horda.ligada = false
	main.missao.definir_energia(true)
	var i := 0
	for pt in main.progressao.portas:
		var no: Node3D = pt["no"]
		var esc: Vector3 = main.construtor._esc(main.construtor.pecas[pt["i"]])
		if esc.x < 1.5 and i > 0:
			continue
		var p: Vector3 = no.global_position
		var n: Vector3 = no.global_transform.basis.z.normalized()
		_mirar(main, p + n * 4.0 + no.global_transform.basis.x.normalized() * 1.2 + Vector3(0, 1.7, 0), p + Vector3(0, 1.4, 0))
		for k in 10: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join("porta_%d.jpg" % i), 0.85)
		i += 1
		if i >= 3:
			break
	quit()
