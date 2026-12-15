extends SceneTree
## Passeio de fotos pelo mapa (não é teste). xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_tour.gd -- <mapa> <saida> [luz]
const VISTAS := [
	["n01_corredor_norte", Vector3(-16.0, 5.4, 2.1), Vector3(-6, 5.0, 2.1)],
	["n02_porta_sala_oeste", Vector3(-14.4, 5.4, 1.6), Vector3(-14.4, 5.0, 6)],
	["n03_sala_oeste", Vector3(-8.0, 5.6, 4.0), Vector3(-15, 4.6, 12)],
	["n04_sala_leste", Vector3(-6.5, 5.6, 3.6), Vector3(2, 4.6, 13)],
	["n05_videowall", Vector3(-2.0, 5.6, 6.0), Vector3(-2.0, 5.3, 14.6)],
	["n06_marcenaria_a", Vector3(-18.0, 5.6, 1.5), Vector3(-36, 5.0, 8)],
	["n07_marcenaria_b", Vector3(-37.0, 5.8, -9.0), Vector3(-20, 4.6, 10)],
	["n08_marcenaria_teto", Vector3(-28.0, 5.4, 2.0), Vector3(-28.0, 9.5, 6.0)],
	["n09_fora_norte", Vector3(-12.0, 9.0, 24.0), Vector3(-14, 5.0, 5)],
	["n10_porta_marcenaria", Vector3(-15.0, 5.4, -3.0), Vector3(-17, 5.0, 2)],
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
