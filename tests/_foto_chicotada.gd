extends SceneTree
## Uma chicotada quadro a quadro, na mão ou vista de lado (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 --fixed-fps 30 \
##   -s tests/_foto_chicotada.gd -- <pasta> <mao|lado> <perto|longe|nada|beirada> [nivel] [quadros]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.abrir_estande()
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	h.onda = 6
	h.ligada = false
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var at: Atirador = main.atirador
	for k in 60:
		await process_frame
	at.tem_drone = false
	if at.drone:
		at.drone.queue_free()
		at.drone = null
	var i := at.indice_de(Atirador.ID_CHICOTE)
	for n in int(args[3]) if args.size() > 3 else 0:
		Turbo.subir(at.armas[i])
	at.possui[i] = true
	j.global_position = Vector3(0, 0.05, 1)
	var alvo := Vector3(0, 1.2, -6)
	if args[2] != "nada":
		for k in 3:
			var pos := Vector3(k * 1.5 - (0.0 if k < 2 else 4.5), 0.05, (-3.6 if args[2] == "longe" else -0.9) - k * 0.5)
			var z := h.nascer(0, false, pos, PI)
			z.global_position = pos
			z._nascendo = 0.0
			z._visual.position.y = 0.0
			z.ritmo = 0.1
			z.alvo = j
			if k == 0:
				alvo = z.centro() + Vector3.UP * 0.1
	j.olhar_para(alvo)
	at.trocar_para(i)
	for k in 30:
		await process_frame
	if args[1] == "lado":
		var c := Camera3D.new()
		main.add_child(c)
		c.global_position = Vector3(4.2, 1.9, -0.4)
		c.look_at(Vector3(0, 1.3, -1.2))
		c.make_current()
	at._disparar()
	for q in int(args[4]) if args.size() > 4 else 42:
		await process_frame
		root.get_texture().get_image().save_jpg(args[0].path_join("q_%04d.jpg" % q), 0.9)
	quit()
