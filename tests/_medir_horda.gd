extends SceneTree
## Mede o custo de 24 criaturas no mapa (não é teste): godot --headless --path . -s tests/_medir_horda.gd -- [semluz]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	var t0 := Time.get_ticks_msec()
	while (not h.nav_pronta or main.luz_assada.assando()) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	h.ligada = false
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(-15.5, 9.0, -26.5)
	for i in 24:
		var z := h.nascer(i % 4, false, Vector3(-30.5 + (i % 6) * 0.9, 9.05, -27.5 + float(i / 6 % 2) * 2.2))
		z._nascendo = 0.0
	if a.size() > 0 and "semluz" in a[0]:
		Zumbi.luz = null
	for k in 60: await process_frame
	var tq := Time.get_ticks_usec()
	var soma_p := 0.0
	var soma_f := 0.0
	for k in 120:
		await process_frame
		soma_p += Performance.get_monitor(Performance.TIME_PROCESS)
		soma_f += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("COM 24 CRIATURAS: %.1f ms por quadro" % ((Time.get_ticks_usec() - tq) / 120000.0))
	print("MEDIA processo=%.2f ms fisica=%.2f ms" % [soma_p / 120 * 1000, soma_f / 120 * 1000])
	# sem horda
	for z in h.vivos: z.queue_free()
	h.vivos.clear()
	for k in 30: await process_frame
	soma_p = 0.0
	tq = Time.get_ticks_usec()
	for k in 120:
		await process_frame
		soma_p += Performance.get_monitor(Performance.TIME_PROCESS)
	print("SEM HORDA processo=%.2f ms, %.1f ms por quadro" % [soma_p / 120 * 1000, (Time.get_ticks_usec() - tq) / 120000.0])
	quit()
