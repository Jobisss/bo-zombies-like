extends SceneTree
## As poses do ataque do Gotejador (não é teste): xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x700 --fixed-fps 60 -s tests/_foto_gosma_pose.gd -- <saida.png>
const CENAS := [[0, 0.0], [1, 0.25], [1, 0.52], [2, 0.08], [2, 0.16]]


func _initialize() -> void:
	await process_frame
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#E3D5E0")
	root.add_child(env)
	var zs: Array[Zumbi] = []
	for k in CENAS.size():
		var z := Zumbi.new(ModeloZumbi.Tipo.GOTEJADOR)
		z.so_visual = true
		root.add_child(z)
		z.global_position = Vector3((k - 2) * 1.6, 0, 0)
		z.rotation.y = deg_to_rad(145.0)
		zs.append(z)
	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.8, 8.0), Vector3(0, 1.0, 0))
	cam.make_current()
	await process_frame
	for k in CENAS.size():
		if CENAS[k][0] == 2:
			var p := zs[k].global_position - zs[k].global_basis.z * 2.0
			zs[k].gosma._lancar(p, 0.0)
	for q in 6:
		for k in CENAS.size():
			zs[k].gosma.fase = CENAS[k][0]
			zs[k].gosma.t = CENAS[k][1]
		await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
