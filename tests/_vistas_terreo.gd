extends SceneTree
## Passeio de fotos pelo mapa (não é teste). xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_tour.gd -- <mapa> <saida> [luz]
const VISTAS := [
	["t01_terreo_portas", Vector3(-9.0, 1.9, -33.5), Vector3(-9.0, 1.5, -28.0)],
	["t02_almox", Vector3(-11.0, 1.9, -20.8), Vector3(-14.0, 1.2, -27.5)],
	["t03_almox_b", Vector3(-14.2, 1.9, -27.8), Vector3(-11.0, 1.2, -21.0)],
	["t04_copa", Vector3(-4.0, 1.9, -20.6), Vector3(-4.0, 1.2, -28.8)],
	["t05_copa_b", Vector3(-6.5, 1.9, -28.0), Vector3(-1.5, 1.0, -21.0)],
	["t06_corredor", Vector3(-14.3, 1.9, -18.5), Vector3(-1.0, 1.6, -18.5)],
	["t07_corredor_b", Vector3(-1.4, 1.9, -18.5), Vector3(-14.0, 1.6, -18.5)],
	["t08_servidores", Vector3(-8.0, 1.9, -16.2), Vector3(-14.5, 1.2, -10.0)],
	["t09_servidores_b", Vector3(-14.5, 1.9, -15.5), Vector3(-7.5, 1.2, -11.0)],
	["t10_banheiro", Vector3(-3.5, 1.9, -16.2), Vector3(-4.5, 1.0, -9.5)],
	["t11_banheiro_b", Vector3(-6.3, 1.9, -12.5), Vector3(-1.0, 1.2, -15.0)],
	["t12_recanto", Vector3(-8.7, 1.9, -17.6), Vector3(-8.7, 1.6, -24.4)],
	["t13_fora", Vector3(-24.0, 4.0, -18.0), Vector3(-15.0, 1.5, -18.0)],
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
