extends SceneTree
## Modelos e shader da partida em três momentos, sem exigir uma sala de rede.
func _initialize() -> void:
	await process_frame
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#22223D")
	root.add_child(env)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 28.0
	cam.look_at_from_position(Vector3(.33, 1.85, 9.7), Vector3(.33, 1.04, 0))
	var chefes: Array[ChefeSolto] = []
	for i in 3:
		var c := ChefeSolto.new()
		chefes.append(c)
		var z := Zumbi.new(ModeloZumbi.Tipo.REBOTE)
		z.so_visual = true
		root.add_child(z)
		z.position = Vector3((i - 1) * 2.55, 0, 0)
		z.rotation.y = PI + [.32, .04, -.12][i]
		c.z = z
		c.qual = "rebote"
		z.rebote = SargentoRebote.new(c)
		z.add_child(z.rebote)
		z._fase = 0
		z.set_process(false)
		z._vel_atual = 0
		if i == 1:
			c.golpe = "guarda"
			c.t_golpe = 1
		if i == 2:
			c.golpe = "bumerangue"
			c.t_golpe = .72
			z.vida = z.vida_max * .2
		z.rebote.atualizar(.01)
		z._animar(0)
		var sombra := MeshInstance3D.new()
		sombra.mesh = SphereMesh.new()
		sombra.scale = Vector3(1.6, .018, 1.0)
		sombra.material_override = LutaNoFantasma._material(Color("#14132A"))
		z.add_child(sombra)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	for c in chefes:
		c.free()
	quit()
