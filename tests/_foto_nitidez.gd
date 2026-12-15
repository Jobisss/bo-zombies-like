extends SceneTree
## Fotos da mesma vista nas 4 nitidezes do estilo PS1 (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s tests/_foto_nitidez.gd -- <saida>
const VISTAS := [
	["inicio", Vector3(-29.7, 9.0, -26.2), Vector3(-20, 10, -29.5)],
	["anexo", Vector3(-12, 8.0, -26.0), Vector3(-3, 9, -30)],
]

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
	var j: Jogador = main.jogador
	j.travado = true
	j.set_physics_process(false)
	print("PS1 ligado: ", main.construtor.estilo_ps1, " tela: ", main._tela_ps1 != null)
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	for v in VISTAS:
		j.global_position = v[1]
		j.look_at(Vector3(v[2].x, j.global_position.y, v[2].z), Vector3.UP)
		for a in [360, 540, 720, 0]:
			main.TelaPS1.altura = a
			if main._tela_ps1: main._tela_ps1.definir_altura(a)
			for k in 8: await process_frame
			root.get_texture().get_image().save_png(saida.path_join("%s_%d.png" % [v[0], a]))
			print("FOTO %s %d visor=%s" % [v[0], a, main._tela_ps1._visor.size if main._tela_ps1 else "-"])
	quit()
