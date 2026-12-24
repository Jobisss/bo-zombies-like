extends SceneTree
## Folha de poses: linhas = criaturas, colunas = parado, anda x2, corre x2, ataque, de frente. args: saida
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1800, 1890)
	await process_frame
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#8a86a8")
	env.environment = e
	root.add_child(env)
	for v in ["frente", "tras"]:
		var nos: Array = []
		for t in 7:
			for c in 8:
				var z := Zumbi.new(t)
				z.so_visual = true
				root.add_child(z)
				z.global_position = Vector3((c - 3.5) * 1.75, (3 - t) * 2.15, 0)
				z.rotation.y = deg_to_rad((205.0 if c % 2 == 0 else 150.0) + (180.0 if v == "tras" else 0.0))
				z.set_process(false)
				z.set_physics_process(false)
				z._fase = [0.0, 1.5, 4.7, 1.2, 4.4, 0.0, 0.0, 1.0][c]
				if c in [3, 4]: z.correndo = true
				if c == 5: z._ataque = 0.28
				if c == 6: z._ataque = 0.48
				if c == 7: z._escalando = 0.3
				z._vel_atual = z.velocidade() if c > 0 else 0.0
				z._animar(0.001)
				z._esq.force_update_all_bone_transforms()
				nos.append(z)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 15.2
		root.add_child(cam)
		cam.global_position = Vector3(0, 1.0, 12)
		cam.make_current()
		for k in 5: await process_frame
		root.get_texture().get_image().save_png("%s_%s.png" % [a[0], v])
		for z in nos: z.queue_free()
		await process_frame
	quit()
