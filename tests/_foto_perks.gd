extends SceneTree
## Fotos da compra de vantagens (não é teste): letreiro apagado/aceso, cartão, item, mão, revelação, HUD.
## xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 --resolution 1280x720 -s tests/_foto_perks.gd -- <saida> [vantagem] [arma]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0]
	var nome: String = args[1] if args.size() > 1 else "Fibra Blindada"
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var pk: Perks = main.perks
	var posto: Dictionary = {}
	for p in pk.postos:
		if p["nome"] == nome: posto = p
	var no: Node3D = main.construtor._nos[posto["i"]]
	j.global_position = no.global_position + no.global_basis.z.normalized() * 1.75
	j.global_position.y = 0.0
	j.olhar_para(no.global_position + Vector3.UP * 1.45)
	if args.size() > 2:
		main.atirador.dar_arma(main.atirador.indice_de(args[2]))
	var t0 := Time.get_ticks_msec()
	for k in 20: await process_frame
	while (paused or main.luz_assada.assando()) and Time.get_ticks_msec() - t0 < 45000:
		await process_frame
	for k in 20: await process_frame
	main.missao.definir_energia(false)
	for k in 10: await process_frame
	var base := saida.path_join(LetreiroNome.arquivo(nome))
	await _foto(base + "_0_sem_energia")
	main.missao.definir_energia(true)
	pk.fusivel = true
	for k in 40: await process_frame
	await _foto(base + "_1_sem_pontos")
	main.progressao.dar_pontos(20000)
	for k in 3: await process_frame
	await _foto(base + "_2_cartao")
	print("COMPROU ", pk.usar(posto))
	var quadro := 0
	for alvo in [9, 16, 33, 40, 46, 52, 62, 95, 110]:
		while quadro < alvo:
			await process_frame
			quadro += 1
		await _foto(base + "_t%03d" % quadro)
	for n in Perks.LISTA:
		if n != nome:
			pk.ganhar(n)
			pk._hud._pousar()
	for k in 12: await process_frame
	await _foto(base + "_z_todas")
	quit()

func _foto(caminho: String) -> void:
	root.get_texture().get_image().save_png(caminho + ".png")

class LetreiroNome:
	static func arquivo(n: String) -> String:
		return String(Perks.LISTA[n]["icone"])
