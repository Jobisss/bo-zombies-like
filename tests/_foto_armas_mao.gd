extends SceneTree
## Fotos das armas novas na mão, no jogo de verdade (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_armas_mao.gd -- <mapa> <pasta>
## Ping & Pong (parada e atirando), Katana Fibra (parada, carregando e no meio da varrida)
## com criaturas na frente: uma sem braço, uma rastejando.

const LUGAR := [Vector3(18.0, 0.0, 27.0), Vector3(30, 1.2, 18)]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz(OS.get_environment("LUZ") if OS.get_environment("LUZ") != "" else "assada", 0.42)
	main.carregar(a[0].get_file().get_basename())
	await process_frame
	var t0 := Time.get_ticks_msec()
	main._entrar_no_teste()
	var h: Horda = main.horda
	while h and not h.nav_pronta and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	if h:
		h.alternar()
		h.vida_jogador = 1e9
	await create_timer(2.5).timeout
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = LUGAR[0]
	j.olhar_para(LUGAR[1])
	var at: Atirador = main.atirador
	for i in at.possui.size():
		at.possui[i] = true
	# criaturas na frente: inteira, sem braço, rastejando
	var frente := (LUGAR[1] - LUGAR[0]) * Vector3(1, 0, 1)
	frente = frente.normalized()
	var lado := frente.cross(Vector3.UP)
	var zs: Array = []
	for i in 3:
		var p: Vector3 = LUGAR[0] + frente * (3.2 + i * 0.6) + lado * (i - 1) * 1.3 + Vector3(0, 0.05, 0)
		var z := h.nascer(ModeloZumbi.Tipo.ERRANTE if i != 1 else ModeloZumbi.Tipo.CORREDOR, false, p)
		z._nascendo = 0.01
		z.set_physics_process(false)
		z.rotation.y = atan2(frente.x, frente.z)
		zs.append(z)
	await create_timer(0.8).timeout
	zs[0].soltar("braco_d", lado)
	zs[2].soltar("perna_e", -lado)
	await create_timer(1.0).timeout

	if OS.get_environment("KAT_POS") != "":
		var v := OS.get_environment("KAT_POS").split_floats(",")
		at.set("ROT_KATANA", Vector3(v[0], v[1], v[2]))
	if OS.get_environment("SO") != "katana":
		at.trocar_para(at.indice_de("pingpong"))
		await create_timer(0.6).timeout
		_foto(a[1], "1_pingpong")
		at.municao[at.indice]["pente"] -= 5
		at._pp_kick[1] = 1.0
		at._flash_t = 0.04
		await process_frame
		_foto(a[1], "2_pingpong_tiro")

	at.trocar_para(at.indice_de("katana"))
	await create_timer(0.6).timeout
	_foto(a[1], "3_katana")
	at.carga = -1.0
	at.sujar_katana(1.0)
	# os 5 cortes, cada um em 3 momentos (começo, meio, fim); tempo quase parado (o golpe não anda
	# enquanto o llvmpipe desenha, mas a mão ainda alcança a pose)
	Engine.time_scale = 0.001
	for nome in GolpesKatana.GOLPES:
		for g in [0.2, 0.42, 0.62]:
			at.golpe_nome = nome
			at._golpe_carregado = true
			at._golpe_acertou = true
			at.rastro_vida = 60.0
			at._rastro_pts.clear()
			for f in 10:
				# anda até g aos poucos para o rastro ter por onde passar
				at._golpe_t = maxf(g - 0.2 + 0.02 * mini(f, 10), 0.0) * float(GolpesKatana.DURACAO[nome])
				await process_frame
			_foto(a[1], "5_%s_%d" % [nome, int(g * 100)])
	at._golpe_t = -1.0
	quit()


func _foto(pasta: String, nome: String) -> void:
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	var rs := RenderingServer
	print("FOTO %s draws=%d" % [nome, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
