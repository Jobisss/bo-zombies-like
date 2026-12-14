extends SceneTree
## Fotos do sistema de diálogos (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_historia.gd -- <saida>

var saida := ""
var main: Node


func _foto(nome: String) -> void:
	for k in 4: await process_frame
	root.get_texture().get_image().save_png(saida.path_join(nome + ".png"))
	print("FOTO ", nome)


## Avança a cena até a fala que contém "trecho" (ou a escolha), esperando o texto aparecer todo.
func _ate(trecho: String, escolha := false) -> void:
	var h: Historia = main.historia
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:
		await process_frame
		if h.caixa._escolhendo:
			if escolha:
				break
			h.caixa._escolhendo = false
			h.caixa.escolheu.emit(0)
		elif h.caixa._mostrando and not h.caixa.digitando():
			if h.caixa._texto.get_parsed_text().contains(trecho):
				break
			h.caixa._mostrando = false
			h.caixa.avancou.emit()
	await create_timer(0.3).timeout


func _initialize() -> void:
	saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	# Montador: as peças da aba História
	var c: Construtor = main.construtor
	c.ir_para_andar(3)
	await process_frame
	var cam_m := c.camera
	for k in 10: await process_frame
	main._entrar_no_teste()
	var t0 := Time.get_ticks_msec()
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	var h: Historia = main.historia
	await _ate("Um gato")
	await _foto("1_inicio_bit")
	await _ate("Destinatário")
	await _foto("2_narracao")
	await _ate("xxxxxxxx_fim")
	await create_timer(1.0).timeout
	# andar até a recepcionista
	var rec: Node3D = h.npcs["recepcionista"]["no"]
	main.jogador.global_position = rec.global_position + Vector3(-1.8, 0, 0.1)
	main.jogador.olhar_para(rec.global_position + Vector3(0, 1.0, 0))
	await create_timer(0.6).timeout
	await _foto("3_prompt_recepcionista")
	h.tocar("recepcionista", h.npcs["recepcionista"])
	await _ate("Como você sabe")
	await _foto("4_dialogo_dois_retratos")
	await _ate("", true)
	await _foto("5_escolhas")
	h.caixa._escolhendo = false
	h.caixa.escolheu.emit(1)
	await create_timer(1.0).timeout
	# Fabiano: câmera de cinema
	var fab: Node3D = h.npcs["fabiano"]["no"]
	main.jogador.global_position = fab.global_position + Vector3(0, 0, 1.7)
	main.jogador.olhar_para(fab.global_position + Vector3(0, 1.0, 0))
	await create_timer(0.4).timeout
	h.tocar("fabiano", h.npcs["fabiano"])
	await _ate("Até que enfim")
	await _foto("6_fabiano")
	await _ate("roteadorzinho")
	await _foto("7_camera_cinema")
	await _ate("", true)
	await _foto("8_escolha_fabiano")
	quit()
