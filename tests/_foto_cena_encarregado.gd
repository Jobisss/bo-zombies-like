extends SceneTree
## Fotos do Encarregado (não é teste): uma de cada pose, o agarrão, a cena final passo a passo e o
## leitor do portão. Com "cena" depois da pasta, só a parte jogada.
## xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --resolution 1280x720 -s tests/_foto_cena_encarregado.gd -- <saida>
var saida := ""
var n := 0
var qte: Qte


func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true  # fora das fotos não desenha (exige --fixed-fps)
	for k in 3:
		if qte.em_andamento(): qte.resta = qte.tempo * 0.8  # desenhar demora: o tempo dele é de verdade
		await process_frame
	root.get_texture().get_image().save_png(saida.path_join("%02d_%s.png" % [n, nome]))
	n += 1
	RenderingServer.render_loop_enabled = false


func _quadros(q: int) -> void:
	for k in q: await process_frame


func _ate(m: Missao, ce: Chefes, passo: String) -> void:
	for k in 600:
		if is_instance_valid(ce.cena) and ce.cena.passo == passo and (passo == "pegar" or m._qte.em_andamento()): return
		await process_frame


func _apertar(m: Missao, k: int) -> void:
	m._qte.carencia = 0.0
	m._qte.apertar(k)


func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	await _quadros(30)
	var m: Missao = main.missao
	var h: Horda = main.horda
	qte = m._qte
	var j: Jogador = main.jogador
	main.missao.definir_energia(true)
	m._ir_para(5)
	h.ligada = true
	h.vida_jogador = 100.0
	h.esperando_inicio = false
	h.onda = 9
	j.global_position = Vector3(30, 0.1, 22)
	m._chamar_chefe("encarregado")
	await _quadros(3)
	m._chefe._nascendo = 0.02
	await _quadros(5)
	var ce: Chefes = m._chefe.get_node("Chefe")
	var z := m._chefe
	j.global_position = Vector3(52, 0.1, 17)
	RenderingServer.render_loop_enabled = true
	while is_instance_valid(main._tela_carregando) and main._tela_carregando.visible: await process_frame
	RenderingServer.render_loop_enabled = false
	await _quadros(200)  # o cartaz do nome sai
	Engine.time_scale = 1.0
	if not OS.get_cmdline_user_args().has("cena"):
		ce.set_process(false)
		z.fixo = true
		z.set_physics_process(false)
		z.global_position = Vector3(52, 0.05, 23)
		z.rotation.y = -0.7
		j.global_position = Vector3(52, 0.1, 20.2)
		j.olhar_para(Vector3(52, 1.1, 23))
		main.atirador.maos_ocupadas = true
		for p in ["aviso", "golpe", "preso", "tonto", "cansado", "apito", "rugido", "pisao_aviso", "pisao"]:
			z.poses.usar(p)
			await _quadros(28)
			await _foto("pose_" + p)
		z.poses.usar("")
		main.atirador.maos_ocupadas = false
		z.set_physics_process(true)
		z.fixo = false
		ce.set_process(true)
	ce.golpe = "rugido"
	ce.t_golpe = 99.0
	ce._comecar_agarrao(j)
	await _quadros(25)
	await _foto("agarrao")
	for k in 6: _apertar(m, KEY_E)
	await _quadros(12)
	await _foto("agarrao_quase")
	for k in 6: _apertar(m, KEY_E)
	await _quadros(20)
	ce.fase_luta = 3
	ce._entrar_fase3()
	z.vida = z.vida_max * 0.2
	ce.golpe = ""
	z.levar_dano(1e9)
	await _ate(m, ce, "sacar")
	await _quadros(10)
	await _foto("cena_sacar")
	_apertar(m, KEY_E)
	await _ate(m, ce, "desviar")
	await _quadros(12)
	await _foto("cena_desviar")
	_apertar(m, m._qte.teclas[0])
	await _quadros(9)
	await _foto("cena_soco")
	await _ate(m, ce, "bater")
	await _quadros(6)
	await _foto("cena_bater")
	_apertar(m, KEY_F)
	await _quadros(11)
	await _foto("cena_coronhada")
	await _ate(m, ce, "atirar")
	await _quadros(12)
	await _foto("cena_atirar")
	_apertar(m, Qte.TIRO)
	await _foto("cena_tiro")
	await _ate(m, ce, "pegar")
	await _quadros(60)
	await _foto("cena_modulo")
	await _quadros(75)
	await _foto("cena_cartao")
	await _quadros(90)
	j.global_position = Vector3(51.9, 0.1, 29.9)
	j.olhar_para(m.leitor.global_position)
	await _quadros(20)
	await _foto("leitor_2_rodadas")
	h.onda = m.onda_cartao
	h.onda_mudou.emit(h.onda)
	await _quadros(20)
	await _foto("leitor_ok")
	main.cenas.tocar("terreo_5")
	await _quadros(28)
	await _foto("passando_cartao")
	quit()
