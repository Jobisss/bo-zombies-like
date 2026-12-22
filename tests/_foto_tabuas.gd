extends SceneTree
## Fotos das tábuas das janelas do Salão, com criaturas do lado de fora (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_tabuas.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	h.ligada = false
	main.jogador.travado = true
	main.atirador.visible = false
	main.jogador.set_physics_process(false)
	for hh in main.get_node("Hud").get_children():
		if hh is CanvasItem: hh.visible = false
	main.luz_assada.pressa = true
	while is_instance_valid(main._tela_carregando) or main.luz_assada.assando() or not main.luz_assada._faltam().is_empty():
		await process_frame
	var b: Barricadas = main.barricadas
	b.set_physics_process(false)  # ninguém arranca tábua durante a foto
	var zs: Array = []
	for x in [26.75, 27.5]:
		var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(x, 0, 32.8 + (x - 26.75) * 1.6))
		z._nascendo = 0.02
		z.alvo = main.jogador
		zs.append(z)
	main.jogador.global_position = Vector3(27, 0.05, 28)
	for k in 25: await physics_frame
	for z in zs:
		print("CRIATURA ", z.global_position, " visível ", z.visible)
		z.set_physics_process(false)
	if b.has_method("_iluminar"):
		for a in b.janelas.size(): b._iluminar(a)
	await _foto(main, Vector3(26.1, 1.55, 30.0), Vector3(27.0, 1.45, 32.0), saida, "t1_dentro")
	await _foto(main, Vector3(27.5, 1.5, 31.0), Vector3(26.6, 1.5, 32.0), saida, "t2_perto")
	await _foto(main, Vector3(28.5, 1.6, 26.5), Vector3(27.0, 1.3, 32.0), saida, "t3_longe")
	await _foto(main, Vector3(29.4, 1.6, 34.6), Vector3(27.0, 1.35, 32.0), saida, "t4_fora")
	RenderingServer.global_shader_parameter_set("luz_brilho", 0.35)
	await _foto(main, Vector3(26.1, 1.55, 30.0), Vector3(27.0, 1.45, 32.0), saida, "t5_sem_energia")
	RenderingServer.global_shader_parameter_set("luz_brilho", 1.0)
	for r in Barricadas.ARRANJOS.size():  # os quatro jeitos, na mesma janela
		for jan in b.janelas:
			jan["modelo"] = Barricadas._modelo(float(jan["w"]), float(jan["h"]), float(jan["z"]), r)
			b._mostrar_de_pe(jan)
		await _foto(main, Vector3(27.0, 1.6, 30.3), Vector3(27.0, 1.5, 32.0), saida, "a%d" % r)
	for jan in b.janelas:
		if (jan["xf"] as Transform3D).origin.distance_to(Vector3(27, 0, 32)) < 0.5:
			b.arrancar(jan)
			b.arrancar(jan)
			b._animar_quedas(0.22)
	b.set_process(false)
	await _foto(main, Vector3(26.1, 1.55, 30.0), Vector3(27.0, 1.45, 32.0), saida, "t6_caindo")
	var rs := RenderingServer
	print("CUSTO draws=%d tris=%d" % [rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()


func _foto(main: Node, olho: Vector3, alvo: Vector3, saida: String, nome: String) -> void:
	main.jogador.global_position = olho - Vector3(0, 1.6, 0)
	main.jogador.look_at(Vector3(alvo.x, main.jogador.global_position.y, alvo.z), Vector3.UP)
	main.jogador.camera.look_at(alvo, Vector3.UP)
	main._atualizar_zonas(false)
	if main.salas_longe: main.salas_longe.terminar()
	for k in 5: await process_frame
	root.get_texture().get_image().save_jpg(saida.path_join(nome + ".jpg"), 0.92)
