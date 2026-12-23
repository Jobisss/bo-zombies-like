extends SceneTree
## Foto de cada arma na mão sem turbo, com o 1º e com o 2º (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_visual.gd -- <pasta> [ids]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.abrir_estande()
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	await create_timer(1.5).timeout
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 2)
	j.olhar_para(Vector3(0, 1.1, -6))
	var at: Atirador = main.atirador
	var ids: Array = Array(args.slice(1)) if args.size() > 1 else at.armas.map(func(x: Dictionary) -> String: return x["id"])
	for id in ids:
		var i := at.indice_de(id)
		at.possui[i] = true
		at.trocar_para(i)
		for n in 3:
			if n > 0:
				Turbo.subir(at.armas[i])
				at.vestir_turbo()
			await create_timer(0.55).timeout
			root.get_texture().get_image().save_png(args[0].path_join("v_%s_%d.png" % [id, n]))
	quit()
