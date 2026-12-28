extends SceneTree
## Latência Zero no mapa de verdade: normal, mirando, e o raio X do 2º turbo com criaturas espalhadas (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 \
##   -s tests/_foto_raio_x.gd -- <mapa> <pasta>

var _pasta := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_pasta = a[1]
	DirAccess.make_dir_recursive_absolute(_pasta)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar(a[0])
	await process_frame
	var t0 := Time.get_ticks_msec()
	# sem desenhar enquanto carrega: bem mais rápido
	RenderingServer.render_loop_enabled = false
	main._entrar_no_teste()
	var h: Horda = main.horda
	while (not h.nav_pronta or main.luz_assada.assando()) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	h.ligada = false
	h.vida_jogador = 1e9
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(18.0, 0.0, 27.0)
	var centro := Vector3(44, 0, 12)
	j.olhar_para(centro + Vector3.UP * 1.2)
	var at: Atirador = main.atirador
	var arma := at.indice_de(Atirador.ID_LATENCIA)
	at.possui[arma] = true
	at.trocar_para(arma)
	for q in 110:
		await process_frame
	for z in h.vivos.duplicate():
		h.vivos.erase(z)
		z.queue_free()
	j.global_position = Vector3(18.0, 0.0, 27.0)
	j.olhar_para(centro + Vector3.UP * 1.2)
	for i in 24:  # de 6 a 60 m, em leque
		var frente := (centro - j.global_position).normalized().rotated(Vector3.UP, sin(i * 2.4) * 0.55)
		var z := h.nascer(i % 5, i == 9, j.global_position + frente * (6.0 + i * 2.3) + Vector3.UP * 0.05)
		z._nascendo = 0.01
		z.set_physics_process(false)
		z.rotation.y = i * 1.3
		z._visual.position.y = 0.0
		z.process_mode = Node.PROCESS_MODE_DISABLED
	for q in 60:
		await process_frame
	RenderingServer.render_loop_enabled = true
	await _foto("0_normal")
	at._disparar()
	await process_frame
	await process_frame
	await _foto("1_normal_tiro")
	for n in 2:
		Turbo.subir(at.armas[arma])
	at.vestir_turbo()
	for q in 60:
		await process_frame
	await _foto("2_turbo")
	at._disparar()
	await process_frame
	await process_frame
	await _foto("3_turbo_tiro")
	for q in 60:
		await process_frame
	at.set_process(false)
	at.mira_t = 1.0
	j.camera.fov = Atirador.FOV_SATELITE
	for k in 40:
		at._animar_modelo(0.03, 1.0)
	at._latencia.posar_tiro(false)
	await _foto("4_turbo_mira")
	# de cara para uma parede, com as criaturas do outro lado
	for z in h.vivos.duplicate():
		h.vivos.erase(z)
		z.queue_free()
	at.mira_t = 0.0
	at.set_process(true)
	var olho := j.camera.global_position
	for g in 36:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * g / 36.0)
		var r := j.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(olho, olho + d * 40.0, 1))
		if r.is_empty() or absf((r["normal"] as Vector3).dot(d)) < 0.98:
			continue
		var parede: Vector3 = r["position"]
		j.global_position = Vector3(parede.x, 0.0, parede.z) - d * 4.0
		j.olhar_para(parede)
		for k in 9:
			var z := h.nascer(k % 5, k == 4, j.global_position + d * (6.0 + (k % 3) * 3.0) + d.cross(Vector3.UP) * (k - 4) * 1.3)
			z._nascendo = 0.01
			z.set_physics_process(false)
			z.rotation.y = k * 0.7
			z._visual.position.y = 0.0
			z.process_mode = Node.PROCESS_MODE_DISABLED
		break
	for q in 60:
		await process_frame
	await _foto("5_parede")
	at.set_process(false)
	at.mira_t = 1.0
	j.camera.fov = Atirador.FOV_SATELITE
	for k in 40:
		at._animar_modelo(0.03, 1.0)
	await process_frame
	await _foto("6_parede_mira")
	print("raio x em %d criaturas" % at._raio_x.quantos())
	quit()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_pasta.path_join(nome + ".png"))
	var rs := RenderingServer
	print("FOTO %s draws=%d" % [nome, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
