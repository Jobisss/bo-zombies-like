extends SceneTree
## Fotos das armas na parede, caixas de munição e kits médicos, vistos pelo jogador (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_loja.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	main._entrar_no_teste()
	main.horda.alternar()
	for a in ["Recepção", "1º andar", "Térreo"]:
		main.progressao.liberar(a)
	await create_timer(3.0).timeout
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var loja: Loja = main.loja
	var n := 0
	var alvos: Array = []
	for p in loja.postos:
		alvos.append(["arma_%s" % loja.atirador.armas[p["arma"]]["id"], p["no"], 1.3, 2.0])
	for it in loja.itens:
		alvos.append([it["tipo"], it["no"], 0.15, 1.5])
	main.horda.vida_jogador = 72.0
	for a in alvos:
		var no: Node3D = a[1]
		var frente := no.global_basis.z.normalized()
		var alvo: Vector3 = no.global_position + Vector3(0, a[2], 0)
		var olho: Vector3 = no.global_position + frente * a[3] + Vector3(0, 1.62, 0) + no.global_basis.x * 0.35
		j.global_position = olho - Vector3(0, 1.62, 0)
		var d: Vector3 = alvo - olho
		j.rotation.y = atan2(-d.x, -d.z)
		j._inclinacao = atan2(d.y, Vector2(d.x, d.z).length())
		loja.atirador.visible = false
		for k in 20: await process_frame
		root.get_texture().get_image().save_png(saida.path_join("%02d_%s.png" % [n, a[0]]))
		print("foto ", n, " ", a[0], " ", loja.texto_do_aviso(loja._perto)[0])
		n += 1
	# uso: compra a arma da parede e pega munição / kit
	print("pontos ", main.progressao.pontos)
	quit()
