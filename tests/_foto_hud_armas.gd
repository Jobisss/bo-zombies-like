extends SceneTree
## Fotos do HUD de adesivos de cada arma (canto de baixo à direita), no jogo de verdade (não é teste):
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
	for i in at.possui.size():
		at.trocar_para(i)
		await create_timer(0.8).timeout
		var id: String = at.arma()["id"]
		_foto(a[1], "hud_%s" % id)
		if id == "katana":
			at.sujar_katana(1.0)
			at.set_process(false)
			at.carga = 0.6 * at.KATANA_CARGA
			await process_frame
			await process_frame
			_foto(a[1], "hud_katana_carga")
			at.carga = -1.0
		elif id != "pingpong":
			at.municao[at.indice]["pente"] = 0
			await create_timer(0.3).timeout
			_foto(a[1], "hud_%s_vazio" % id)
	quit()


func _foto(pasta: String, nome: String) -> void:
	var img := root.get_texture().get_image()
	img.get_region(Rect2i(img.get_width() - 330, img.get_height() - 140, 330, 140)).save_png(pasta.path_join(nome + ".png"))
	print("FOTO ", nome)
