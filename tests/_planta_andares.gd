extends SceneTree
## Fotos de cima de cada andar de um mapa, com a grade de coordenadas (não é teste).
## godot --path . --resolution 1600x1000 -s tests/_planta_andares.gd -- <mapa> <pasta>

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar(a[0])
	var c: Construtor = main.construtor
	main.painel.visible = false
	if c.vista_3d:
		c.alternar_vista()
	for n in [0, 1, 2, 3, 4]:
		c.ir_para_andar(n)
		c.alvo = Vector3(-14, n * 3.0, -14)
		c.camera.size = 46.0
		c._posicionar_camera()
		for k in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[1].path_join("andar_%d.png" % n))
		print("foto andar ", n, " cam ", c.camera.global_position, " size ", c.camera.size)
	quit()
