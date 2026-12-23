extends SceneTree
## Fotos da luta do Nó Fantasma em 3 fases (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_luta_no.gd -- <saida>
var main: Node
var saida: String


func _mirar(de: Vector3, para: Vector3) -> void:
	main.jogador.global_position = de - Vector3(0, 1.6, 0)
	main.jogador.velocity = Vector3.ZERO
	main.jogador.look_at(Vector3(para.x, main.jogador.global_position.y, para.z), Vector3.UP)
	main.jogador.camera.look_at(para)


func _foto(nome: String, de: Vector3, para: Vector3) -> void:
	for k in 2:
		_mirar(de, para)
		await process_frame
	root.get_texture().get_image().save_jpg(saida.path_join(nome + ".jpg"), 0.88)
	var rs := RenderingServer
	print("VISTA %s draws=%d" % [nome, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _passar(l: LutaNoFantasma, s: float) -> void:
	for k in ceili(s * 30.0):
		l.ch._espera = 99.0
		l._t += 1.0 / 30.0
		l._mover_aneis(1.0 / 30.0)
		l._mover_raios(1.0 / 30.0)
		l._mover_cabos(1.0 / 30.0)


func _initialize() -> void:
	saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 30: await process_frame
	var m: Missao = main.missao
	var h: Horda = main.horda
	h.ligada = true
	h.esperando_inicio = false
	h.onda = 13
	m.definir_energia(true)
	main.jogador.global_position = Vector3(76, 0.1, 18)
	m._chamar_chefe("no_fantasma")
	for k in 4: await process_frame
	m._chefe._nascendo = 0.0
	var ce: Chefes = m._chefe.get_node("Chefe")
	var l := ce.luta
	Engine.time_scale = 0.02  # o render em software é lento: o jogo quase para e _passar avança os golpes
	var olho := Vector3(76.0, 1.7, 17.2)
	var meio := Vector3(76.0, 1.3, 27.0)
	for g in ["pulso", "raio", "cabos", "pacotes", "apoio", "copias", "trava"]:
		ce.mostrar_rosto("golpe_" + g)
		await _foto("rosto_" + g, Vector3(76, 2.4, 23.2), Vector3(76, 2.2, 27))
	ce.mostrar_rosto("bravo")
	l.soltar_golpe("raio")
	_passar(l, 0.4)
	await _foto("1_fase1_escudo_raio", olho + Vector3(2.5, 0, -2), meio)
	l.limpar_golpes()
	z_fase(l, ce, 2)
	l.soltar_golpe("cabos")
	_passar(l, 2.0)
	l.soltar_golpe("pacotes")
	for k in 6: await process_frame
	for p in l.pacotes: p.global_position += p.dir * 3.0
	await _foto("2_fase2_cabos_pacotes", olho, meio)
	l.limpar_golpes()
	l.soltar_golpe("copias")
	Engine.time_scale = 1.0
	for k in 25: await process_frame
	Engine.time_scale = 0.02
	await _foto("2b_copias", olho + Vector3(0, 0, -3), meio)
	z_fase(l, ce, 3)
	l.soltar_golpe("cabos")
	_passar(l, 1.9)
	l.soltar_golpe("pulso")
	_passar(l, 1.15)
	l.soltar_golpe("raio")
	_passar(l, 1.03)
	await _foto("3_fase3", olho + Vector3(1.5, 0, -2.5), meio)
	l._travar()
	ce.t_golpe = 99.0
	await _foto("4_trava", olho + Vector3(-1, 0, 3), meio + Vector3.UP * 0.6)
	l._soltar_trava()
	l._comecar_final()
	await _foto("5_final", Vector3(75.0, 1.7, 23.8), Vector3(76, 2.4, 27))
	Engine.time_scale = 1.0
	quit()


func z_fase(l: LutaNoFantasma, ce: Chefes, f: int) -> void:
	l._mudar_fase(f)
	l.z.vida = l.z.vida_max * (0.6 if f == 2 else 0.25)
	ce.golpe = ""
	ce._visual.position.x = 0.0
	ce._espera = 99.0
	ce.mostrar_rosto("bravo")
