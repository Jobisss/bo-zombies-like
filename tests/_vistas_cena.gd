extends SceneTree
## Ajuda (não é teste): fotos em 1ª pessoa de pontos do mapa no cenário e se o lugar está livre.
## godot --path . --resolution 960x540 -s tests/_vistas_cena.gd -- <mapa> <pasta> x,y,z,giro_graus[,nome] ...

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar(a[0])
	main._entrar_no_teste()
	for k in 5:
		await process_frame
	if main.cenas:
		main.cenas.set_process(false)
		main.cenas.dialogo.visible = false
		main.cenas.dialogo.ativo = false
		main.cenas._tela.visible = false
	var j: Jogador = main.jogador
	j.travado = true
	j.sentado = false
	var espaco: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.6, 1.5, 0.6)
	q.shape = caixa
	q.collision_mask = 1
	for k in range(2, a.size()):
		var v := a[k].split(",")
		var p := Vector3(float(v[0]), float(v[1]), float(v[2]))
		var nome := v[4] if v.size() > 4 else "vista_%d" % k
		var r: Dictionary = espaco.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 2.0))
		var chao := float(r["position"].y) if not r.is_empty() else -99.0
		q.transform = Transform3D(Basis(), Vector3(p.x, chao + 0.9, p.z))
		var bate := espaco.intersect_shape(q, 4)
		var nomes := []
		for b in bate:
			var col: Object = b["collider"]
			nomes.append(str(col.get_parent().name if col.get_parent() else col.name))
		print("%s: chão %.2f  livre=%s %s" % [nome, chao, bate.is_empty(), str(nomes)])
		j.global_position = Vector3(p.x, chao + 0.05, p.z)
		j._seguro = Vector3.INF
		j.rotation.y = deg_to_rad(float(v[3]))
		j.definir_inclinacao(-0.15)
		for f in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[1].path_join(nome + ".png"))
	quit()
