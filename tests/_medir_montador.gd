extends SceneTree
## Mede travadas no Montador enquanto o mapa muda sem parar (como arrastar a alça de tamanho).
## Não é teste automático. godot --headless --path . -s tests/_medir_montador.gd -- <mapa.json> [noite]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.aplicar_tipo_luz(args[1] if args.size() > 1 else "noite", 0.42)
	main.construtor.importar(JSON.parse_string(FileAccess.get_file_as_string(args[0])))
	var la: Node = main.get_node("LuzAssada")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		await process_frame
		if Time.get_ticks_msec() - t0 > 1500 and not la.assando():
			break
	print("PRIMEIRO_CALCULO ms=%d (thread %d ms)" % [Time.get_ticks_msec() - t0, la.ultimo_ms])
	# "arrasta" por 6 s: muda o mapa a cada quadro, com pausas de 0,6 s (mão parada no meio do arrasto)
	var pior := 0.0
	var soma := 0.0
	var n := 0
	var t := Time.get_ticks_usec()
	var ini := Time.get_ticks_msec()
	while Time.get_ticks_msec() - ini < 6000:
		var fase := (Time.get_ticks_msec() - ini) % 1600
		if fase < 1000:
			main.construtor._sujar()
		await process_frame
		var agora := Time.get_ticks_usec()
		var ms := (agora - t) / 1000.0
		t = agora
		pior = maxf(pior, ms)
		soma += ms
		n += 1
	print("ARRASTO quadros=%d media=%.1f ms pior=%.1f ms" % [n, soma / n, pior])
	quit()
