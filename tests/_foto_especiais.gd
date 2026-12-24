extends SceneTree
## Fotos dos ataques especiais (2º turbo) no estande (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_especiais.gd -- <pasta> [ids]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.abrir_estande()
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	h.ligada = false
	h.vida_jogador = 1e9
	await create_timer(2.0).timeout
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var at: Atirador = main.atirador
	if args.has("drone"):
		j.global_position = Vector3(0, 0.05, 2)
		j.olhar_para(Vector3(0, 1.1, -6))
		h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(0.4, 0.05, -4), PI).vida = 4000.0
		for k in 16:
			await create_timer(0.16).timeout
			root.get_texture().get_image().save_png(args[0].path_join("drone_%d.png" % k))
	at.tem_drone = args.has("com_drone")
	at.cancelar_drone()
	var ids: Array = Array(args.slice(1)) if args.size() > 1 else at.armas.map(func(x: Dictionary) -> String: return x["id"])
	ids.erase("drone")
	if ids.has("maquina"):
		j.global_position = Vector3(4.2, 0.05, -7.3)
		j.olhar_para(Vector3(5.6, 1.2, -7.5))
		at.trocar_para(at.indice_de("lanca_chamas"))
		await create_timer(0.8).timeout
		root.get_texture().get_image().save_png(args[0].path_join("maquina_1.png"))
		Turbo.subir(at.armas[at.indice])
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(args[0].path_join("maquina_2.png"))
		ids.erase("maquina")
	for id in ids:
		var i := at.indice_de(id)
		while Turbo.subir(at.armas[i]):
			pass
		at.municao[i] = {"pente": int(at.armas[i]["pente"]), "reserva": int(at.armas[i]["reserva"])}
		at.possui[i] = true
		for z in h.vivos.duplicate():
			z.queue_free()
		h.vivos.clear()
		j.global_position = Vector3(0, 0.05, 2)
		j.olhar_para(Vector3(0, 1.1, -6))
		for p in [Vector3(-1.6, 0.05, -2.5), Vector3(0.2, 0.05, -3.8), Vector3(1.8, 0.05, -2.8), Vector3(-0.8, 0.05, -5.5), Vector3(1.0, 0.05, -6.5)]:
			var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, p, PI)
			z._nascendo = 0.0
			z._visual.position.y = 0.0
			z.vida = 4000.0
			z.set_physics_process(false)
		at.trocar_para(i)
		await create_timer(0.8).timeout
		if id == ids[0]:
			root.get_texture().get_image().save_png(args[0].path_join("parado_%s.png" % id))
		at.especiais.usar()
		if id in ["lutogun", "pistola", "mouse_bumerangue", "teclado_mecanico"]:  # mostra a mecânica do 2º turbo
			if id == "lutogun":
				h.vivos[1].vida = 1.0
				j.olhar_para(h.vivos[1].centro())
			at._cooldown = 0.0
			at._disparar()
		for k in 2:
			await create_timer(0.18 if k == 0 else 0.35).timeout
			root.get_texture().get_image().save_png(args[0].path_join("%s_%d.png" % [id, k]))
	quit()
