extends SceneTree
## Pisos e paredes PS1 + janelas na parede (2026-12-11), no jogo com luz assada.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_pisos_janelas.gd -- <pasta_saida>

const PISOS := ["ps1_cimento_batido", "ps1_cimento_queimado", "ps1_taco_madeira", "ps1_ladrilho_hidraulico",
	"ps1_caquinho_vermelho", "ps1_azulejo_branco", "ps1_terra_batida"]
const PAREDES := ["ps1_madeira_tabuas", "ps1_madeira_lambri", "ps1_madeira_velha", "ps1_reboco",
	"ps1_madeira_tabuas", "ps1_madeira_velha", "ps1_madeira_tabuas"]
const JANELAS := ["janela", "janela_aluminio", "janela_grade", "porta", "janela", "", "janela_grade"]


func _foto(saida: String, nome: String) -> void:
	root.get_texture().get_image().save_png(saida.path_join(nome + ".png"))
	print("FOTO ", nome, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if args.size() > 0 else "/tmp/fotos_pisos"
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	var c: Construtor = main.construtor
	c.limpar()
	var lista: Array = []
	for ix in 7:
		for iz in 4:
			lista.append({"id": "chao", "x": -6.0 + ix * 2.0, "y": 0.0, "z": -7.0 + iz * 2.0, "textura": PISOS[ix]})
	for ix in 7:
		var d := {"id": "parede", "x": -6.0 + ix * 2.0, "y": 0.0, "z": -8.1, "textura": PAREDES[ix]}
		var t: String = JANELAS[ix]
		if t != "":
			d["ab_tipo"] = t
			d["ab_w"] = 0.9 if t == "porta" else 1.2
			d["ab_h"] = 2.1 if t == "porta" else 1.1
			if t != "porta":
				d["ab_y"] = 1.0
		lista.append(d)
	lista.append({"id": "spawn_jogador", "x": 0.0, "y": 0.0, "z": -1.5})
	c.adicionar_varias(lista)
	await process_frame
	main._entrar_no_teste()
	main._hud_tiro.visible = false
	main.atirador.visible = false
	var t0 := Time.get_ticks_msec()
	for k in 40:
		await process_frame
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var j: Jogador = main.jogador
	j.global_position = Vector3(0, 0.1, -0.5)
	j.olhar_para(Vector3(0, 0.6, -8))
	for k in 20:
		await process_frame
	_foto(saida, "1_geral")
	j.global_position = Vector3(-4.0, 0.1, -5.2)
	j.olhar_para(Vector3(-4.0, 1.4, -8))
	for k in 20:
		await process_frame
	_foto(saida, "2_janelas")
	j.global_position = Vector3(5.0, 0.1, -5.2)
	j.olhar_para(Vector3(5.5, 1.4, -8))
	for k in 20:
		await process_frame
	_foto(saida, "3_grade")
	# lado de fora
	j.global_position = Vector3(-3.0, 0.1, -10.5)
	j.olhar_para(Vector3(-3.0, 1.3, -8))
	for k in 20:
		await process_frame
	_foto(saida, "4_fora")
	quit()
