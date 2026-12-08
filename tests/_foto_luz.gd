extends SceneTree
## Fotos e medida de desempenho da luz (não é teste automático; não vai pro jogo).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_luz.gd -- <tipo> <mapa.json> <pasta_saida>

const VISTAS := [
	["01_escritorio", Vector3(-21, 10.6, 9.5), Vector3(-30, 9.8, 5.5)],
	["02_escritorio_volta", Vector3(-33.5, 10.6, 8.8), Vector3(-22, 10.0, 5.0)],
	["03_vidro_couro", Vector3(-12.5, 9.6, 9.6), Vector3(-12.5, 9.0, 4.0)],
	["04_banheiro", Vector3(-31.5, 10.5, 15.2), Vector3(-30.6, 9.6, 11.3)],
	["05_escada", Vector3(-4, 10.6, 13.5), Vector3(-14, 9.0, 9.0)],
	["06_mesas_baixo", Vector3(-27, 10.0, 8.6), Vector3(-27, 9.2, 4.5)],
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var tipo: String = args[0] if args.size() > 0 else "classica"
	var mapa: String = args[1] if args.size() > 1 else ""
	var saida: String = args[2] if args.size() > 2 else "/tmp/fotos"
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.aplicar_tipo_luz(tipo, 0.42)
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(mapa))
	print("ARGS ", args, " PECAS ", main.construtor.importar(dados))
	main.construtor.set_ativo(false)
	if OS.get_environment("SEM_ESCADA") != "":
		for i in main.construtor.pecas.size():
			if main.construtor.pecas[i]["id"] == "escada":
				main.construtor._nos[i].position.y += 100.0
	if OS.get_environment("SEM_LOTES") == "": main.construtor.agrupar_malhas(true)
	main.painel.visible = false
	for h in main.get_node("Hud").get_children():
		if h is CanvasItem:
			h.visible = false
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 300.0
	root.add_child(cam)
	cam.make_current()
	var t0 := Time.get_ticks_msec()
	for k in 40:
		await process_frame
	# espera a luz (qualquer sistema que tenha um "assando()")
	for n in main.get_children():
		if n.has_method("assando"):
			while n.assando() and Time.get_ticks_msec() - t0 < 30000:
				await process_frame
	for k in 10:
		await process_frame
	var br: Variant = main.get("brilhos")
	if br and br.visible:
		br.reconstruir()  # brilhos (noite): monta agora, sem esperar o mapa parar
	print("PREPARO_MS ", Time.get_ticks_msec() - t0)
	if OS.get_environment("SONDA_ESCADA") != "":
		for i in main.construtor.pecas.size():
			if main.construtor.pecas[i]["id"] == "escada":
				for mi in main.construtor._nos[i].find_children("*", "MeshInstance3D", true, false):
					var arr: Array = mi.mesh.surface_get_arrays(0)
					var cs: Variant = arr[Mesh.ARRAY_COLOR]
					print("ESCADA ", mi.mesh, " vis=", mi.is_visible_in_tree(), " mat=", mi.material_override, " cor=", mi.material_override.get_shader_parameter("cor") if mi.material_override is ShaderMaterial else "-", " c0=", cs[0] if cs is PackedColorArray and cs.size() > 0 else "sem", " meta=", mi.has_meta("agrupada"))
	var la: Node = main.get_node_or_null("LuzAssada")
	if la and tipo != "classica":
		print("ASSADA ms=%d luzes=%d vertices=%d" % [la.ultimo_ms, la.ultimo_luzes, la.ultimo_vertices])
	var vistas: Array = VISTAS
	# VISTAS=arquivo.json com [["nome", [x,y,z], [x,y,z]], ...] troca as vistas (para outros mapas)
	if OS.get_environment("VISTAS") != "":
		vistas = []
		for v in JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("VISTAS"))):
			vistas.append([v[0], Vector3(v[1][0], v[1][1], v[1][2]), Vector3(v[2][0], v[2][1], v[2][2])])
	for v in vistas:
		cam.global_position = v[1]
		cam.look_at(v[2])
		cam.make_current()
		for k in 6:
			await process_frame
		if OS.get_environment("PIXEL") != "" and v[0] == "05_escada":
			var px: PackedStringArray = OS.get_environment("PIXEL").split(",")
			var o := cam.project_ray_origin(Vector2(float(px[0]), float(px[1])))
			var dr := cam.project_ray_normal(Vector2(float(px[0]), float(px[1])))
			var melhor := INF
			var achou: MeshInstance3D = null
			for mi in main.construtor.find_children("*", "MeshInstance3D", true, false):
				if not mi.is_visible_in_tree():
					continue
				var bx: AABB = mi.global_transform * mi.get_aabb()
				var hit: Variant = bx.intersects_ray(o, dr)
				if hit != null and o.distance_to(hit) < melhor:
					melhor = o.distance_to(hit)
					achou = mi
			if achou:
				var arr: Array = achou.mesh.surface_get_arrays(0)
				var cs: Variant = arr[Mesh.ARRAY_COLOR]
				var dono: Node = achou
				while dono.get_parent() != main.construtor and dono.get_parent() != null:
					dono = dono.get_parent()
				print("PIXEL acertou ", dono.name, " ", achou.name, " dist=", melhor, " mesh=", achou.mesh, " cor=", achou.material_override.get_shader_parameter("cor") if achou.material_override is ShaderMaterial else achou.material_override, " c=", (cs as PackedColorArray).slice(0, 4) if cs is PackedColorArray else "sem")
		var img := root.get_texture().get_image()
		img.save_png(saida.path_join("%s.png" % v[0]))
		# desempenho nesta vista
		var ms := 0.0
		var t := Time.get_ticks_usec()
		for k in 30:
			await process_frame
		ms = (Time.get_ticks_usec() - t) / 30000.0
		var rs := RenderingServer
		print("VISTA %s ms=%.1f draws=%d prims=%d objs=%d" % [v[0], ms,
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
	print("VRAM_MB %.1f" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0))
	quit()
