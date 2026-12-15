extends SceneTree
## Várias criaturas passando por uma porta estreita (não é teste): conta quantas chegam no jogador.
## godot --headless --path . -s tests/_fila_zumbis.gd -- [qtd]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var qtd := int(a[0]) if a.size() > 0 else 12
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
	j.set_physics_process(false)
	j.global_position = Vector3(-28.2, 9.05, -21.15)  # dentro do banheiro (porta estreita)
	var zs: Array = []
	for i in qtd:
		zs.append(h.nascer(i % 4, i % 4 == 1, Vector3(-27.0 + (i % 4) * 0.9, 9.05, -27.0 + float(i / 4) * 0.9)))
	var chegaram := {}
	for k in 60 * 30:
		await physics_frame
		for z in zs:
			if is_instance_valid(z) and not chegaram.has(z) and z.global_position.distance_to(j.global_position) < 2.2:
				chegaram[z] = k / 60.0
		if chegaram.size() == zs.size():
			break
	var tempos := chegaram.values()
	tempos.sort()
	print("FILA chegaram %d de %d; tempos %s" % [chegaram.size(), zs.size(), str(tempos.map(func(t: float) -> String: return "%.1f" % t))])
	quit()
