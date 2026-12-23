extends SceneTree
## Fotos da Pistola RD de ouro em estúdio (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_pistola_ouro.gd -- <pasta>


func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	if OS.get_cmdline_user_args().has("mao"):
		_na_mao(saida)
	else:
		_estudio(saida)


## Na mão, dentro do estande: parada, com a Febre do Ouro, no meio do tiro e mirando.
func _na_mao(saida: String) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.abrir_estande()
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	await create_timer(1.2).timeout
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 2)
	j.olhar_para(Vector3(0, 1.1, -6))
	var at: Atirador = main.atirador
	var i := at.indice_de("pistola")
	at.trocar_para(i)
	for n in 2:
		Turbo.subir(at.armas[i])
	at.vestir_turbo()
	await create_timer(0.8).timeout
	await _salvar(saida, "mao")
	at.especiais.modo_id = "pistola"
	at.especiais.modo_t = 5.0
	await create_timer(0.6).timeout
	await _salvar(saida, "mao_febre")
	at.especiais.modo_t = 0.0
	await create_timer(0.5).timeout
	at._ouro.set_process(false)
	at._ouro._ferrolho.position.z = ModeloPistolaOuro.CURSO
	at._ouro._cao.rotation.x = ModeloPistolaOuro.GIRO_CAO
	await _salvar(saida, "mao_recuo")
	at._ouro._ferrolho.position.z = 0.0
	at._ouro._cao.rotation.x = 0.0
	at.set_process(false)
	at.mira_t = 1.0
	for k in 40:
		at._animar_modelo(0.03, 1.0)
	await _salvar(saida, "mao_mira")
	quit()


func _salvar(saida: String, nome: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida.path_join("ouro_%s.png" % nome))


func _estudio(saida: String) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8E7BB5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.45, 0.49)
	we.environment = env
	root.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.6, 0)
	sol.light_energy = 0.45
	root.add_child(sol)
	var arma := ModeloPistolaOuro.new()
	root.add_child(arma)
	var cam := Camera3D.new()
	cam.fov = 17.0
	cam.near = 0.02
	root.add_child(cam)
	cam.current = true
	cam.add_child(Contorno.new())
	await process_frame
	var vistas := [
		["esquerda", Vector3(-1.15, 0.08, -0.125), 0.0], ["direita", Vector3(1.15, 0.08, -0.125), 0.0],
		["frente34", Vector3(-0.75, 0.25, -0.95), 0.0], ["tras34", Vector3(-0.72, 0.38, 0.78), 0.0],
		["febre", Vector3(-1.05, 0.22, 0.25), 1.0], ["recuo", Vector3(-1.05, 0.22, 0.25), 0.0],
	]
	for v in vistas:
		cam.position = v[1]
		cam.look_at(Vector3(0, -0.045, -0.125))
		arma.febre = v[2]
		arma._mat.set_shader_parameter("febre", v[2])
		if v[0] == "recuo":
			arma.set_process(false)
			arma._ferrolho.position.z = ModeloPistolaOuro.CURSO
			arma._cao.rotation.x = ModeloPistolaOuro.GIRO_CAO
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(saida.path_join("ouro_%s.png" % v[0]))
	var tri := 0
	for m in arma.find_children("*", "MeshInstance3D", true, false):
		tri += (m.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	print("triangulos ", tri)
	quit()
