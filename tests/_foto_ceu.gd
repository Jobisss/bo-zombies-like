extends SceneTree
## Fotos do céu e do fundo da cidade (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_ceu.gd -- <saida>
## NOITE=1 fotografa o clima "Noite quente"; MAPA=<nome> troca o mapa; SO=<prefixo> tira só algumas.
const VISTAS := [
	["c1_por_do_sol", Vector3(40.0, 1.6, 34.0), Vector3(26.0, 8.5, 58.0)],
	["c2_paralaxe_a", Vector3(16.0, 1.6, 44.0), Vector3(16.0, 5.5, 70.0)],
	["c3_paralaxe_b", Vector3(30.0, 1.6, 44.0), Vector3(30.0, 5.5, 70.0)],
	["c4_oeste", Vector3(30.0, 1.6, 44.0), Vector3(0.0, 8.0, 46.0)],
	["c5_leste_lua", Vector3(20.0, 1.6, 50.0), Vector3(40.0, 26.0, 18.0)],
	["c6_arena", Vector3(70.0, 1.6, 20.0), Vector3(88.0, 7.0, 30.0)],
	["c7_aves", Vector3(24.0, 1.6, 38.0), Vector3(20.0, 24.0, 64.0)],
	["c8_de_cima", Vector3(30.0, 26.0, 30.0), Vector3(20.0, 14.0, 70.0)],
	["c9_salao", Vector3(27.0, 1.6, 22.0), Vector3(14.0, 1.6, 22.0)],
]
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var mapa := OS.get_environment("MAPA")
	main.carregar(mapa if mapa else "terreo_expandido")
	main.aplicar_tipo_luz("noite" if OS.get_environment("NOITE") else "assada", 0.42)
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	main.jogador.travado = true
	main.jogador.set_physics_process(false)
	main.atirador.visible = false
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.near = 0.03
	cam.far = CeuCidade.ALCANCE_CAMERA
	root.add_child(cam)
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	for v in VISTAS:
		if not String(v[0]).begins_with(OS.get_environment("SO")):
			continue
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		main.jogador.look_at(Vector3(v[2].x, main.jogador.global_position.y, v[2].z), Vector3.UP)
		main.jogador.camera.look_at(v[2])
		# um bando no meio do caminho, na frente da câmera
		var ceu: CeuCidade = main.ceu_cidade
		var frente: Vector3 = (v[2] - v[1]).normalized()
		for i in 3:
			ceu.soltar_bando(i, v[1] + Vector3(frente.x, 0, frente.z) * (16.0 + 16.0 * i))
			var e: Dictionary = ceu._bandos[i]
			e["de"] = (e["de"] as Vector3) + (e["dir"] as Vector3) * CeuCidade.MEIO_CAMINHO * 1.0
		for k in 8: await process_frame
		root.get_texture().get_image().save_jpg(saida.path_join(v[0] + ".jpg"), 0.9)
		var rs := RenderingServer
		print("VISTA %s draws=%d tris=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
