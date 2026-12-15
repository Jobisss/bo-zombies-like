extends SceneTree
## Confere se o anti-trava acusaria "preso" em algum lugar onde dá para andar (células do _alcance.gd). Não é teste.
## -- <celulas.json>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	main._entrar_no_teste()
	for k in 30: await physics_frame
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, -100, 0)
	await physics_frame
	var c := CapsuleShape3D.new(); c.radius = 0.28; c.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = c; q.collision_mask = 1
	var cel: Array = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var ruins := 0
	for p in cel:
		q.transform = Transform3D(Basis(), Vector3(p[0], p[1], p[2]) + Vector3(0, 0.95, 0))
		if not (main as Node3D).get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			ruins += 1
			if ruins < 15: print("acusaria em ", p)
	print("FALSOS (estático) ", ruins, " de ", cel.size())
	# de verdade: põe o jogador em cada ponto acusado e deixa a física rodar 1 s
	j.set_physics_process(true)
	var reais := 0
	for p in cel:
		q.transform = Transform3D(Basis(), Vector3(p[0], p[1], p[2]) + Vector3(0, 0.95, 0))
		if (main as Node3D).get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			continue
		j.global_position = Vector3(p[0], p[1] + 0.05, p[2]); j.velocity = Vector3.ZERO
		j.esquecer_seguro()
		var pulou := false
		for k in 60:
			await physics_frame
			if j._t_preso > 0.3: pulou = true
		if pulou:
			reais += 1
			if reais < 15: print("preso de verdade em ", p, " -> ", j.global_position)
	print("FALSOS REAIS ", reais)
	quit()
