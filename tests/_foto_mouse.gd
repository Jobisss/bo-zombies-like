extends SceneTree
## Fotos do Mouse Bumerangue no jogo (não é teste): parado, arremesso quadro a quadro, espera e pegada.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 \
##   -s tests/_foto_mouse.gd -- <pasta> [arma]
## Com [arma], tira só uma foto dela parada (para conferir as mãos das outras armas); "turbo" = o do 2º turbo.

var _pasta := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = args[0]
	DirAccess.make_dir_recursive_absolute(_pasta)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas: Array = []
	for x in range(-4, 5):
		for z in range(-7, 3):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	pecas.append(_peca("spawn_jogador", 0.0, 0.0))
	pecas.append(_peca("ponto_nascimento", 3.0, 3.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(4)
	main.horda.ligada = false
	var a: Atirador = main.atirador
	for i in a.possui.size():
		a.possui[i] = true
	var j := a.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0.0, 0.05, 0.0)
	j.olhar_para(Vector3(0.0, 1.35, -6.0))
	if args.has("turbo"):
		var i := a.indice_de(Atirador.ID_MOUSE)
		for n in 2:
			Turbo.subir(a.armas[i])
	elif args.size() > 1:
		for id in args[1].split(","):
			a.trocar_para(a.indice_de(id))
			await _quadros(45)
			_foto("arma_" + id)
		quit()
		return
	a.trocar_para(a.indice_de(Atirador.ID_MOUSE))
	await _quadros(45)
	_foto("0_parado")
	a._disparar()
	for q in 120:
		await process_frame
		if q in [1, 3, 5, 8, 12, 18, 26, 34, 42, 50, 58]:
			_foto("1_arremesso_%02d" % q)
		if not a._voo_mouse.em_voo:
			break
		elif a._voo_mouse.voltando and a._voo_mouse._retorno_t > 0.45 and not has_meta("volta"):
			set_meta("volta", true)
			_foto("2_volta")
	for q in 8:
		if q in [1, 4, 7]:
			_foto("3_pegada_%d" % q)
		await process_frame
	quit()


func _quadros(n: int) -> void:
	for i in n:
		await process_frame


func _peca(id: String, x: float, z: float) -> Dictionary:
	return {"id": id, "x": x, "y": 0.0, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}


func _foto(nome: String) -> void:
	root.get_texture().get_image().save_png(_pasta.path_join(nome + ".png"))
