extends SceneTree
## Passeio de fotos pelo mapa (não é teste). xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_vistas_terreo_expandido.gd -- <mapa> <saida> [luz]
const VISTAS := [
	["e01_salao", Vector3(21.0, 1.6, 30.0), Vector3(27.0, 1.2, 18.0)],
	["e02_recepcao", Vector3(12.0, 1.6, 30.0), Vector3(3.0, 1.2, 14.0)],
	["e03_copa", Vector3(12.0, 1.6, 10.0), Vector3(3.0, 1.0, 1.0)],
	["e04_estudio", Vector3(30.0, 1.6, 10.0), Vector3(17.0, 1.2, 3.0)],
	["e05_noc", Vector3(34.0, 1.6, 6.0), Vector3(62.0, 1.2, 8.0)],
	["e06_galpao", Vector3(42.0, 1.6, 14.0), Vector3(60.0, 1.0, 30.0)],
	["e07_saida_galpao", Vector3(54.0, 1.6, 30.5), Vector3(66.0, 1.0, 40.0)],
	["e08_patio_ilha", Vector3(4.0, 1.6, 36.0), Vector3(40.0, 1.0, 48.0)],
	["e09_patio_leste", Vector3(56.0, 1.6, 50.0), Vector3(70.0, 1.0, 26.0)],
	["e10_arena", Vector3(66.0, 1.6, 38.0), Vector3(80.0, 1.2, 18.0)],
	["e11_arena_galpao", Vector3(86.0, 1.6, 26.0), Vector3(40.0, 1.0, 22.0)],
	["e12_retorno", Vector3(66.0, 1.6, 42.0), Vector3(80.0, 1.2, 55.0)],
	["e13_cima", Vector3(44.0, 95.0, 28.5), Vector3(44.0, 0.0, 28.0)],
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
	var usar_zonas := so.begins_with("Z")
	so = so.substr(1) if usar_zonas else so
	var zs: Array = []
	if usar_zonas:
		var c: Construtor = main.construtor
		for i in c.pecas.size():
			var d: Dictionary = c.pecas[i]
			if String(d["id"]) == "marcador_zona":
				zs.append({"nome": String(d["rotulo"]), "r": c._pegada(d, Catalogo.aabb("marcador_zona", c._esc(d)))})
		c.zonas_vis = zs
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
		if usar_zonas:
			var vis := {}
			var aqui := ""
			for z in zs:
				if (z["r"] as Rect2).has_point(Vector2(v[1].x, v[1].z)): aqui = z["nome"]
			for z in zs:
				if aqui == "" or z["nome"] == aqui or (z["r"] as Rect2).grow(0.05).intersects((zs.filter(func(q): return q["nome"] == aqui)[0]["r"] as Rect2).grow(0.05)):
					vis[z["nome"]] = true
			main.construtor.mostrar_zonas(vis)
			print("  zona ", aqui, " mostra ", vis.keys())
		for k in 6: await process_frame
		root.get_texture().get_image().save_png(saida.path_join(v[0] + ".png"))
		var rs := RenderingServer
		print("VISTA %s draws=%d tris=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
