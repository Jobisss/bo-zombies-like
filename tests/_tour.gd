extends SceneTree
## Passeio de fotos pelo mapa (não é teste). xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_tour.gd -- <mapa> <saida> [luz]
const VISTAS := [
	["01_inicio", Vector3(-29.7, 10.6, -26.2), Vector3(-20, 10, -29.5)],
	["02_escritorio_leste", Vector3(-14.5, 10.6, -26.0), Vector3(-25, 10, -30)],
	["03_fachada", Vector3(-22, 10.6, -30.8), Vector3(-22, 10, -35)],
	["04_banheiro_cima", Vector3(-28.2, 10.6, -24.6), Vector3(-27.5, 9.8, -20)],
	["05_porta_anexo", Vector3(-16, 10.6, -29.4), Vector3(-10, 9.5, -29.4)],
	["06_anexo_oeste", Vector3(-12, 9.6, -26.0), Vector3(-3, 9, -30)],
	["07_anexo_leste", Vector3(2, 9.6, -26.0), Vector3(-8, 9, -29)],
	["08_escada_ferro_cima", Vector3(-0.2, 9.65, -23.2), Vector3(1.5, 6.5, -20)],
	["09_corredor_1", Vector3(-8.7, 4.75, -22.2), Vector3(-8.7, 4.3, -10)],
	["10_estudio", Vector3(-6, 4.6, -14), Vector3(0, 4, -9)],
	["11_copa", Vector3(-6, 4.6, -3), Vector3(-2, 4, 0)],
	["12_salas_oeste", Vector3(-12.2, 4.65, -9.2), Vector3(-14.5, 4.2, -12)],
	["13_banheiros_1", Vector3(1.3, 4.75, -4.2), Vector3(-4, 4.3, -3.5)],
	["14_sala_escada", Vector3(-3, 4.6, -23), Vector3(-6, 4, -19)],
	["15_terreo_a", Vector3(-3, 1.9, -33), Vector3(-12, 1.2, -31)],
	["16_terreo_b", Vector3(-13, 1.6, -35), Vector3(-3, 1, -30)],
	["17_fora", Vector3(-45, 14, -10), Vector3(-15, 6, -25)],
	# progressão: portas pagas, barricada
	["18_porta_recepcao", Vector3(-16.0, 10.6, -25.9), Vector3(-13.5, 10.2, -25.9)],
	["19_porta_1andar", Vector3(1.3, 9.65, -27.6), Vector3(1.5, 9.2, -24.9)],
	["20_porta_terreo", Vector3(-8.7, 4.7, -24.6), Vector3(-8.6, 1.2, -28.9)],
	["21_barricada", Vector3(-12, 1.9, -33.5), Vector3(-13.3, 1.2, -36.8)],
]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var mapa: String = a[0]
	var saida: String = a[1]
	var luz: String = a[2] if a.size() > 2 else "assada"
	var so: String = a[3] if a.size() > 3 else ""
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz(luz, 0.42)
	main.carregar(mapa)
	await process_frame
	main._entrar_no_teste()
	main.jogador.travado = true
	main.jogador.set_physics_process(false)
	main.atirador.visible = false
	for h in main.get_node("Hud").get_children():
		if h is CanvasItem and not h.name in ["Medidor", "Pontos", "AvisoPorta"]: h.visible = false
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.near = 0.03
	root.add_child(cam)
	var t0 := Time.get_ticks_msec()
	for k in 30: await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	print("LUZ pronta em %d ms" % (Time.get_ticks_msec() - t0))
	for v in VISTAS:
		if so != "" and not String(v[0]).begins_with(so): continue
		main.jogador.global_position = v[1] - Vector3(0, 1.6, 0)
		main.jogador.look_at(Vector3(v[2].x, main.jogador.global_position.y, v[2].z), Vector3.UP)
		cam.global_position = v[1]
		cam.look_at(v[2])
		cam.make_current()
		for k in 6: await process_frame
		root.get_texture().get_image().save_png(saida.path_join(v[0] + ".png"))
		var rs := RenderingServer
		print("VISTA %s draws=%d tris=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
