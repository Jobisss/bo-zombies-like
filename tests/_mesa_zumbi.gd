extends SceneTree
## Criatura escalando a mesa para pegar o jogador lá em cima (não é teste).
func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	h.alternar()
	await create_timer(1.0).timeout
	while not h.nav_pronta or h._assando: await process_frame
	h.vida_jogador = 1e9
	var j: Jogador = main.jogador
	j.global_position = Vector3(-21.5, 10.0, -28.2)
	for k in 30: await physics_frame
	print("jogador em cima da mesa: y=%.2f" % j.global_position.y)
	j.set_physics_process(false)
	for c in [Vector3(-21.0, 9.05, -25.6), Vector3(-17.0, 9.05, -30.8)]:
		var z := h.nascer(0, false, c)
		var ok := false
		for k in 60 * 20:
			await physics_frame
			if z.global_position.distance_to(j.global_position) < 1.3 and z.global_position.y > 9.6 and z.get("_escalando") < 0.0:
				ok = true
				print("subiu na mesa e chegou em %.1f s (y=%.2f)" % [k / 60.0, z.global_position.y])
				break
		if not ok: print("NAO chegou; parou em ", z.global_position, " vida jogador ", h.vida_jogador)
		z.queue_free()
		h.vivos.clear()
		await physics_frame
	quit()
