extends SceneTree
## Fotos do mundo embaralhado (não é teste): porta nova na parede e o boss provisório no galpão.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_mundo.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	var j: Jogador = main.jogador
	var m: MundoEmbaralhado = main.mundo
	j.set_physics_process(false)
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	m.set_physics_process(false)
	m.embaralhar(5)
	var n := 0
	for l in m.lados:
		if not l["nova"] or n >= 3: continue
		var b: Vector3 = l["porta"]
		var d: Vector3 = l["dir"]
		j.global_position = b + d * 3.2
		j.look_at(Vector3(b.x, j.global_position.y, b.z), Vector3.UP)
		j.camera.rotation.x = -0.05
		for k in 8: await process_frame
		root.get_texture().get_image().save_png(saida.path_join("porta_nova_%d.png" % n))
		print("FOTO porta nova em ", m.nome_do_comodo(l["room"]))
		n += 1
	# boss
	m.ativo = false
	var galpao := -1
	for id in m.comodos:
		if m.comodos[id]["nome"] == MundoEmbaralhado.SALA_BOSS: galpao = id
	var cel: Dictionary = m.comodos[galpao]["cel"]
	var kk: Vector2i = cel.keys()[cel.size() / 2]
	j.global_position = Vector3(kk.x * 0.5, float(cel[kk]), kk.y * 0.5)
	m.comodo_atual = galpao
	m._conferir_boss()
	for k in 120: await process_frame
	m.boss.set_physics_process(false)
	var bp := m.boss.global_position
	j.global_position = bp + (j.global_position - bp).normalized() * 6.0
	j.global_position.y = bp.y
	j.look_at(Vector3(bp.x, j.global_position.y, bp.z), Vector3.UP)
	j.camera.rotation.x = 0.12
	for k in 8: await process_frame
	root.get_texture().get_image().save_png(saida.path_join("boss.png"))
	m._falar(MundoEmbaralhado.FALA[0])
	for k in 20: await process_frame
	root.get_texture().get_image().save_png(saida.path_join("fala.png"))
	quit()
