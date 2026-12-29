extends SceneTree
## Fotos das telas de Opções e Controles, da pausa, dos avisos e da fileira de armas (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_interface.gd -- <pasta> [jogo]
var _pasta := ""


func _initialize() -> void:
	Opcoes.gravar = false
	Opcoes._valores = Opcoes.PADRAO.duplicate()
	var a := OS.get_cmdline_user_args()
	_pasta = a[0]
	DirAccess.make_dir_recursive_absolute(_pasta)
	if a.size() > 1:
		await _jogo()
	else:
		await _menu()
	quit()


func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for q in 6:
		await process_frame
	root.get_texture().get_image().save_png(_pasta.path_join(nome + ".png"))
	print("FOTO ", nome)


func _menu() -> void:
	var menu: Menu = load(ModoJogo.MENU).instantiate()
	root.add_child(menu)
	await create_timer(1.0).timeout
	await _foto("menu")
	var b := Button.new()
	menu._ui.add_child(b)
	b.position.y = -200
	for t: Array in [["opcoes", TelaOpcoes], ["controles", TelaControles]]:
		menu._abrir_por_cima(t[1], b)
		await create_timer(0.4).timeout
		await _foto(t[0])
		menu._ui.get_child(-1)._fechar()
		await process_frame


func _jogo() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	RenderingServer.render_loop_enabled = true
	main._entrar_no_teste()
	await _foto("carregando")
	RenderingServer.render_loop_enabled = false
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(main._tela_carregando) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var at: Atirador = main.atirador
	var pr: Progressao = main.progressao
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	for id in ["escopta", "katana", "smg"]:
		at.possui[at.indice_de(id)] = true
	main.missao.set_process(false)
	pr.dar_pontos(5000)
	var loja: Loja = main.loja
	var posto: Dictionary = loja.postos[0]
	var frente: Vector3 = (construtor_no(main, posto)).global_basis.z
	for sinal: float in [1.0, -1.0]:
		j.global_position = Vector3(posto["centro"].x, 0.05, posto["centro"].z) + frente * 1.7 * sinal
		j.olhar_para(posto["centro"])
		for q in 4:
			await process_frame
		if not loja._perto.is_empty():
			break
	at.trocar_para(at.indice_de("escopta"))
	await create_timer(0.7).timeout
	print("aviso: ", loja._aviso.text)
	await _foto("compra_e_armas")
	pr.dar_pontos(-pr.pontos + 300)
	await create_timer(2.0).timeout
	await _foto("compra_sem_pontos")
	for p: Dictionary in pr.portas:
		var no: Node3D = p["no"]
		for sinal: float in [1.0, -1.0]:
			j.global_position = no.global_position + no.global_basis.z * 1.8 * sinal + Vector3(0, 0.05, 0)
			j.olhar_para(no.global_position + Vector3.UP * 1.5)
			for q in 4:
				await process_frame
			if not pr._porta_perto.is_empty():
				break
		if not pr._porta_perto.is_empty() and not pr._porta_perto.get("missao", false):
			break
	pr.dar_pontos(5000)
	await create_timer(1.2).timeout
	print("porta: ", pr._aviso.text)
	await _foto("porta")
	main.horda._anunciar("Onda 7")
	await create_timer(0.8).timeout
	await _foto("onda")
	main.horda._anunciar("Fusível no lugar! Falta a energia do NOC")
	await create_timer(0.8).timeout
	await _foto("anuncio_longo")
	ModoJogo.atual = ModoJogo.HISTORIA
	main._abrir_pausa()
	await create_timer(0.6).timeout
	await _foto("pausa")
	main._pausa._confirmar()
	await _foto("pausa_sair")
	ModoJogo.atual = ""


func construtor_no(main: Node, x: Dictionary) -> Node3D:
	return main.construtor._nos[x["i"]]
