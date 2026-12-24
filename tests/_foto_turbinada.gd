extends SceneTree
## Fotos das armas com modelo próprio no 2º turbo (não é teste). Sem "mao" = estúdio; com = no jogo.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_turbinada.gd -- <pasta> <id> [mao]


var id := ""


func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	id = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(saida)
	if OS.get_cmdline_user_args().has("mao"):
		_na_mao(saida)
	else:
		_estudio(saida)


## Na mão, dentro do estande: parada, com o especial (G), no meio do tiro e mirando.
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
	var i := at.indice_de(id)
	at.trocar_para(i)
	for n in 2:
		Turbo.subir(at.armas[i])
	at.vestir_turbo()
	await create_timer(0.8).timeout
	await _salvar(saida, "mao")
	if EspeciaisArmas.DURACAO.has(id):
		at.especiais.modo_id = id
		at.especiais.modo_t = 5.0
	at._febre_curta = 0.7
	await create_timer(0.6).timeout
	await _salvar(saida, "mao_g")
	at.especiais.modo_t = 0.0
	await create_timer(0.5).timeout
	at._turbinada.set_process(false)
	at._turbinada.posar_tiro(true)
	await _salvar(saida, "mao_recuo")
	at._turbinada.posar_tiro(false)
	at.set_process(false)
	at.mira_t = 1.0
	for k in 40:
		at._animar_modelo(0.03, 1.0)
	await _salvar(saida, "mao_mira")
	quit()


func _salvar(saida: String, nome: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida.path_join("%s_%s.png" % [id, nome]))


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
	var arma: ModeloTurbo = ModeloLancaChamas.criar() if id == "lanca_chamas_base" else VisualTurbo.modelo_novo(id)
	root.add_child(arma)
	var cam := Camera3D.new()
	cam.fov = 17.0
	cam.near = 0.02
	root.add_child(cam)
	cam.current = true
	cam.add_child(Contorno.new())
	await process_frame
	var caixa := AABB(arma.boca(), Vector3.ZERO)
	for m: MeshInstance3D in arma.find_children("*", "MeshInstance3D", true, false):
		if m.name == "ChamaPiloto":
			continue
		caixa = caixa.merge(m.transform * m.get_aabb())
	var meio := caixa.get_center()
	var longe := maxf(caixa.size.z, caixa.size.y * 1.6) / 0.445  # a pistola é a medida das distâncias
	var vistas := [
		["esquerda", Vector3(-1.15, 0.08, -0.125), 0.0], ["direita", Vector3(1.15, 0.08, -0.125), 0.0],
		["frente34", Vector3(-0.75, 0.25, -0.95), 0.0], ["tras34", Vector3(-0.72, 0.38, 0.78), 0.0],
		["g", Vector3(-1.05, 0.22, 0.25), 1.0], ["recuo", Vector3(-1.05, 0.22, 0.25), 0.0],
	]
	for v in vistas:
		cam.position = meio + (v[1] - Vector3(0, -0.045, -0.125)) * longe
		cam.look_at(meio)
		arma.febre = v[2]
		arma.acender(v[2])
		if v[0] == "recuo":
			arma.set_process(false)
			arma.posar_tiro(true)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(saida.path_join("%s_%s.png" % [id, v[0]]))
	var tri := 0
	for m in arma.find_children("*", "MeshInstance3D", true, false):
		tri += (m.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	print("triangulos ", tri)
	quit()
