extends SceneTree
## Confere se uma criatura acha o caminho entre andares no mapa da Referência Digital (não é teste).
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
	for a in ["Recepção", "1º andar", "Térreo"]: main.progressao.liberar(a)
	var t0 := Time.get_ticks_msec()
	await create_timer(1.0).timeout
	while not h.nav_pronta or h._assando: await process_frame
	print("nav ", Time.get_ticks_msec() - t0, " ms")
	h.vida_jogador = 1e9
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var casos := [[Vector3(-9.6, 0.3, -10.6), Vector3(-6.0, 0.3, -33.0)], [Vector3(-2.8, 0.3, -12.4), Vector3(-12.8, 0.3, -24.6)], [Vector3(-12.0, 0.3, -34.0), Vector3(-4.0, 0.3, -21.2)], [Vector3(-8.7, 0.3, -21.4), Vector3(-11.0, 0.3, -12.0)]]
	for c in casos:
		j.global_position = c[1]
		var z := h.nascer(0, true, c[0])
		var ok := false
		for k in 60 * 45:
			await physics_frame
			if z.global_position.distance_to(j.global_position) < 1.6:
				ok = true
				print("chegou em %.1f s" % (k / 60.0))
				break
		if not ok: print("NAO chegou; parou em ", z.global_position)
		z.queue_free()
		h.vivos.clear()
	quit()
