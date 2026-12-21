extends SceneTree
## Foto das armas novas (não é teste): xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tests/_foto_armas_novas.gd -- <saida.png> [giro_graus]
## Ping (menta), Pong (lilás) e a Katana Fibra, de lado, no fundo creme.
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var giro := float(a[1]) if a.size() > 1 else 90.0
	await process_frame
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#FBEFE4")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.72, 0.8)
	env.environment = e
	root.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.5, 0)
	sol.light_energy = 0.8
	root.add_child(sol)
	var ping := ModeloPingPong.criar(ModeloPingPong.PING)
	ping.position = Vector3(-0.22, 0.22, 0)
	ping.rotation.y = deg_to_rad(giro)
	root.add_child(ping)
	var pong := ModeloPingPong.criar(ModeloPingPong.PONG)
	pong.position = Vector3(0.22, 0.22, 0)
	pong.rotation.y = deg_to_rad(giro)
	root.add_child(pong)
	var k := ModeloKatana.criar()
	k.position = Vector3(0.0, -0.17, 0)
	k.rotation.y = deg_to_rad(giro)
	k.scale = Vector3.ONE * 0.62
	root.add_child(k)
	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	cam.global_position = Vector3(0, 0.02, 1.75)
	cam.look_at(Vector3(0, 0.02, 0))
	cam.make_current()
	for f in 6: await process_frame
	print("TRIS ping ", ModeloPingPong.contar_triangulos(ModeloPingPong.malha(ModeloPingPong.PING)),
		" katana ", ModeloPingPong.contar_triangulos(ModeloKatana.malha()))
	root.get_texture().get_image().save_png(a[0])
	quit()
