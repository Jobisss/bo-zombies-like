extends SceneTree
## godot --path . --resolution 1280x720 -s tests/_foto_curto.gd -- <saida.png>

func _initialize() -> void:
	await process_frame
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#212741")
	root.add_child(env)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 32.0
	cam.look_at_from_position(Vector3(0, 1.7, 4.65), Vector3(0, .95, 0))
	var p := Zumbi.new(ModeloZumbi.Tipo.PESADO)
	var c := Zumbi.new(ModeloZumbi.Tipo.CURTO)
	for um: Zumbi in [c, p]:
		um.so_visual = true
		root.add_child(um)
		um.global_position = Vector3(-1.15, 0, .48) if um == c else Vector3(.92, 0, -.1)
		um.rotation.y = 3.42 if um == c else 2.85
		um._fase = .2
		var sombra := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.height = .02
		sombra.mesh = esfera
		sombra.scale = Vector3(1.2, 1, .78)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color("#15182f")
		sombra.material_override = material
		um.add_child(sombra)
	c.conexao._ligar(p, 80.0)
	for i in 25:
		await process_frame
		c.conexao._desenhar(0.0)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
