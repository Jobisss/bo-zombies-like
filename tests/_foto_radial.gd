extends SceneTree
## Foto do menu radial de armas (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_radial.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	var at: Atirador = main.atirador
	for i in at.armas.size():
		if at.armas[i]["id"] in ["katana", "smg", "escopta", "pingpong", "biatrix"]:
			at.possui[i] = true
	for k in 60: await process_frame
	var r: RadialArmas = main.radial
	r.abrir()
	r._mouse = Vector2(120, 60)
	r._atualizar_escolha()
	for k in 30: await process_frame
	root.get_texture().get_image().save_jpg(saida.path_join("radial.jpg"), 0.85)
	# todas as armas (pode dar 2 páginas)
	r.fechar(false)
	for i in at.armas.size():
		at.possui[i] = true
	# armas falsas para mostrar a 2ª página (como no teste)
	var base: int = at.armas.size()
	var n := 0
	while at.armas.size() < 11:
		var c: Dictionary = at.armas[n % base].duplicate(true)
		c["id"] = "teste_%d" % n
		at.armas.append(c)
		at.municao.append({"pente": 1, "reserva": 1})
		at.possui.append(true)
		n += 1
	r.abrir()
	r._mouse = Vector2(-150, -40)
	r._atualizar_escolha()
	for k in 30: await process_frame
	root.get_texture().get_image().save_jpg(saida.path_join("radial_todas.jpg"), 0.85)
	if r.paginas() > 1:
		r.trocar_pagina(1)
		r._mouse = Vector2(0, 200)
		r._atualizar_escolha()
		for k in 30: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join("radial_p2.jpg"), 0.85)
	quit()
