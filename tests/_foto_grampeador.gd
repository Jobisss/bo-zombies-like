extends SceneTree
## Fotos do Grampeador Pneumático sozinho (não é teste automático).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_grampeador.gd -- <pasta_saida> [tampa]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if args.size() > 0 else "/tmp/fotos"
	DirAccess.make_dir_recursive_absolute(saida)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#F6EEE2")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	we.environment = env
	root.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.6, 0)
	root.add_child(sol)
	var arma := ModeloGrampeador.criar()
	root.add_child(arma)
	if args.size() > 1:
		(arma.get_node("Dobradica") as Node3D).rotation.x = float(args[1])
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	cam.current = true
	var vistas := [
		["lado_esquerdo", Vector3(-1.6, 0.0, -0.05)],
		["lado_direito", Vector3(1.6, 0.0, -0.05)],
		["tres_quartos", Vector3(-1.0, 0.5, -0.9)],
		["primeira_pessoa", Vector3(0.3, 0.35, 0.9)],
		["tras", Vector3(0.0, 0.1, 1.6)],
	]
	for i in 10:
		await process_frame
	for v in vistas:
		cam.position = v[1]
		cam.look_at(Vector3(0, -0.03, -0.05))
		for i in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(saida.path_join("grampeador_%s.png" % v[0]))
	var tri := 0
	var sup := 0
	for mi in arma.find_children("*", "MeshInstance3D", true, false):
		var m: ArrayMesh = (mi as MeshInstance3D).mesh
		sup += m.get_surface_count()
		for s in m.get_surface_count():
			tri += (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	print("triangulos ", tri, " superficies ", sup)
	quit()
