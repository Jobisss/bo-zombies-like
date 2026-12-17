extends SceneTree
## Fotos dos chefes da etapa 4 (não é teste): Encarregado no Galpão e Nó Fantasma na Arena.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_chefes.gd -- <saida>
func _foto(main: Node, saida: String, nome: String, de: Vector3, para: Vector3) -> void:
	main.jogador.global_position = de - Vector3(0, 1.6, 0)
	main.jogador.look_at(Vector3(para.x, main.jogador.global_position.y, para.z), Vector3.UP)
	main.jogador.camera.look_at(para)
	for k in 6: await process_frame
	root.get_texture().get_image().save_jpg(saida.path_join(nome + ".jpg"), 0.85)
	var rs := RenderingServer
	print("VISTA %s draws=%d" % [nome, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _esperar(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await process_frame


func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	main.jogador.travado = true
	main.jogador.set_physics_process(false)
	main.atirador.visible = false
	var m = main.missao
	m.definir_energia(true)
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	# Encarregado parado no meio do Galpão
	m._ir_para(5)
	main.jogador.global_position = Vector3(54, 0, 18)
	m._chamar_chefe("encarregado")
	await _esperar(3.0)
	var pz: Vector3 = m._chefe.global_position
	var dz := (pz - Vector3(54, 0, 18)) * Vector3(1, 0, 1)
	var cam_p := pz - dz.normalized() * 3.2 + Vector3(0, 1.5, 0)
	await _foto(main, saida, "c1_encarregado", cam_p, pz + Vector3(0, 1.1, 0))
	m._chefe.levar_dano(1e9)
	await _esperar(0.5)
	# Nó Fantasma na Arena
	m._ir_para(7)
	m._mostrar_encaixe(true)
	main.jogador.global_position = Vector3(76, 0, 33)
	m._chamar_chefe("no_fantasma")
	m._chefe._nascendo = 0.0
	await _esperar(1.5)
	await _foto(main, saida, "c2_no_fantasma", Vector3(76, 1.6, 32.2), Vector3(76, 2.0, 27))
	var c: Chefes = m._chefe.get_node("Chefe")
	c._espera = 0.0
	await _esperar(Chefes.PULSO_AVISO + 0.6)
	await _foto(main, saida, "c3_pulso", Vector3(76, 3.4, 36.5), Vector3(76, 0.5, 27))
	for r in m._reles:
		m.ligar_rele(r)
	m._chefe.levar_dano(1e9)
	await _esperar(1.0)
	await _foto(main, saida, "c4_pong_volta", Vector3(76, 1.8, 31.6), Vector3(76, 2.3, 27))
	quit()
