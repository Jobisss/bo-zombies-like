extends SceneTree
## Fotos do Grampeador Pneumático na mão, no jogo de verdade (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_grampeador_mao.gd -- <mapa> <pasta>
## Parado, atirando (criatura com o pé grampeado) e 3 momentos da recarga.
## GIRO="x,y,z" troca o giro da mão esquerda (para acertar a pose).

const LUGAR := [Vector3(18.0, 0.0, 27.0), Vector3(30, 1.2, 18)]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz(OS.get_environment("LUZ") if OS.get_environment("LUZ") != "" else "assada", 0.42)
	main.carregar(a[0].get_file().get_basename())
	await process_frame
	var t0 := Time.get_ticks_msec()
	main._entrar_no_teste()
	var h: Horda = main.horda
	while h and not h.nav_pronta and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	if h:
		h.alternar()
		h.vida_jogador = 1e9
	await create_timer(2.5).timeout
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = LUGAR[0]
	j.olhar_para(LUGAR[1])
	var at: Atirador = main.atirador
	for i in at.possui.size():
		at.possui[i] = true
	var frente := (LUGAR[1] - LUGAR[0]) * Vector3(1, 0, 1)
	frente = frente.normalized()
	var lado := frente.cross(Vector3.UP)
	var zs: Array = []
	for i in 2:
		var p: Vector3 = LUGAR[0] + frente * (3.5 + i * 0.8) + lado * (i - 0.5) * 1.6 + Vector3(0, 0.05, 0)
		var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, p)
		z._nascendo = 0.01
		z.vida = 1e6
		z.vida_max = 1e6
		z.rotation.y = atan2(frente.x, frente.z)
		if i == 1:
			z.set_physics_process(false)
		zs.append(z)
	await create_timer(0.8).timeout
	at.trocar_para(at.indice_de("grampeador"))
	await create_timer(0.6).timeout
	if OS.get_environment("GIRO") != "":
		var v := OS.get_environment("GIRO").split_floats(",")
		var pf: Dictionary = at._maos._perfil.duplicate()
		pf["giro_apoio_v"] = Vector3(v[0], v[1], v[2])
		if OS.get_environment("APOIO") != "":
			var w := OS.get_environment("APOIO").split_floats(",")
			pf["apoio"] = Vector3(w[0], w[1], w[2])
		at._maos._perfil = pf
		await create_timer(0.3).timeout
	_foto(a[1], "1_parado")
	if OS.get_environment("SO_PARADO") != "":
		quit()
		return
	# atira na criatura da esquerda: grampos voando e o X no chão
	j.olhar_para(zs[0].centro())
	await process_frame
	for i in 4:
		at._cooldown = 0.0
		at._disparar()
		await create_timer(0.03).timeout
	_foto(a[1], "2_tiro")
	await create_timer(0.3).timeout
	j.olhar_para(zs[0].global_position)
	await create_timer(0.2).timeout
	_foto(a[1], "3_preso")
	j.olhar_para(LUGAR[1])
	print("grampeado=", zs[0].grampeado)
	at.recarregar()
	Engine.time_scale = 0.001
	for p in [0.12, 0.45, 0.9]:
		at._tempo_recarga = (1.0 - p) * at._duracao_passo_recarga
		for f in 12:
			await process_frame
		_foto(a[1], "4_recarga_%d" % int(p * 100))
	Engine.time_scale = 1.0
	quit()


func _foto(pasta: String, nome: String) -> void:
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	var rs := RenderingServer
	print("FOTO %s draws=%d" % [nome, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
