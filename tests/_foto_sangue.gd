extends SceneTree
## Fotos do sangue (não é teste automático; não vai pro jogo).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_sangue.gd -- <pasta_saida>
## Abre o estande, atira em bonecos com várias armas e tira fotos no meio do voo e depois.

var _saida := "/tmp/fotos_sangue"
var _main: Node


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(_saida.path_join(nome + ".png"))
	print("foto ", nome)


func _esperar(n: int) -> void:
	for i in n:
		await process_frame


func _mirar(jg: Jogador, alvo: Vector3) -> void:
	jg.recuo = Vector2.ZERO
	jg.olhar_para(alvo)
	await _esperar(2)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _esperar(2)
	_main.abrir_estande()
	await _esperar(30)
	var at: Atirador = _main.atirador
	var jg: Jogador = _main.jogador
	at.municao_infinita = true
	_main._hud_tiro.visible = false
	for a in at.armas:
		a["disp_quadril"] = 0.0
		a["bloom"] = 0.0
	var bonecos: Array = []
	for b in get_nodes_in_group("bonecos"):
		if not b.movel:
			bonecos.append(b)
	bonecos.sort_custom(func(a, b): return a.global_position.distance_to(jg.global_position) < b.global_position.distance_to(jg.global_position))
	var alvo: Boneco = bonecos[0]
	print("alvo em ", alvo.global_position, " jogador ", jg.global_position)

	# chega mais perto e de lado, para ver o sangue indo para longe do jogador
	jg.global_position = alvo.global_position + Vector3(-1.8, 0.0, 2.6)
	await _esperar(5)

	# 1) tiro de pistola no corpo, foto no meio do voo
	at.trocar_para(0)
	at._trocando = 0.0
	await _mirar(jg, alvo.global_position + Vector3(0, 0.8, 0))
	at._cooldown = 0.0
	at._disparar()
	await _esperar(5)
	await _foto("01_pistola_voando")
	await _esperar(60)
	await _foto("02_pistola_depois")

	# 2) cabeça
	alvo.vida = Boneco.VIDA_MAX
	await _mirar(jg, alvo.global_position + Vector3(0, 1.38, 0))
	at._cooldown = 0.0
	at._disparar()
	await _esperar(4)
	await _foto("03_cabeca_voando")

	# 3) escopeta até matar
	at.trocar_para(2)
	at._trocando = 0.0
	alvo.vida = Boneco.VIDA_MAX
	alvo.morto = false
	await _mirar(jg, alvo.global_position + Vector3(0, 0.9, 0))
	for i in 3:
		at._cooldown = 0.0
		at._disparar()
		await _esperar(3)
	await _foto("04_escopeta_morte_voando")
	await _esperar(80)
	await _foto("05_escopeta_depois")

	# 4) visão geral de cima
	jg.global_position = alvo.global_position + Vector3(-2.5, 0.0, 3.5)
	await _esperar(3)
	await _mirar(jg, alvo.global_position + Vector3(0.5, 0.0, -1.0))
	await _foto("06_chao_geral")
	print("gotas no ar ", at.sangue.gotas_no_ar(), " manchas ", at.sangue.manchas_no_mapa())
	# vista de cima: o jogador é a seta azul; o sangue tem que ir para longe dele
	var cima := Camera3D.new()
	root.add_child(cima)
	cima.global_position = alvo.global_position + Vector3(0, 7.0, 0.3)
	cima.look_at(alvo.global_position, Vector3.FORWARD)
	cima.make_current()
	var seta := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 0.3, 0.3)
	seta.mesh = bm
	root.add_child(seta)
	seta.global_position = jg.global_position
	await _foto("06b_de_cima")
	seta.queue_free()
	jg.camera.make_current()

	# 5) confete
	Sangue.confete = true
	var outro: Boneco = bonecos[1] if bonecos.size() > 1 else alvo
	outro.vida = Boneco.VIDA_MAX
	jg.global_position = outro.global_position + Vector3(-1.8, 0.0, 2.6)
	await _esperar(3)
	at.trocar_para(2)
	at._trocando = 0.0
	await _mirar(jg, outro.global_position + Vector3(0, 0.9, 0))
	at._cooldown = 0.0
	at._disparar()
	await _esperar(5)
	await _foto("07_confete_voando")
	await _esperar(60)
	await _foto("08_confete_depois")
	Sangue.confete = false

	# sequência para animação (gif): pistola no corpo, cabeça e escopeta até cair
	var g: Boneco = bonecos[2] if bonecos.size() > 2 else alvo
	g.vida = Boneco.VIDA_MAX
	jg.global_position = g.global_position + Vector3(-1.2, 0.0, 2.4)
	await _esperar(3)
	var quadro := 0
	for etapa in [[0, 0.8], [0, 1.38], [2, 0.9], [2, 0.9]]:
		at.trocar_para(etapa[0])
		at._trocando = 0.0
		await _mirar(jg, g.global_position + Vector3(0, etapa[1], 0))
		at._cooldown = 0.0
		at._disparar()
		for i in 14:
			await _esperar(1)
			await _foto("seq_%03d" % quadro)
			quadro += 1
	for i in 16:
		await _esperar(1)
		await _foto("seq_%03d" % quadro)
		quadro += 1

	# medida: quanto o sangue custa por quadro com muitas gotas no ar
	var t0 := Time.get_ticks_usec()
	for i in 6:
		at.sangue.acerto(jg.global_position, outro.global_position + Vector3(0, 0.9, 0), 4.0, true, true)
	print("6 mortes de uma vez: %d us para soltar, %d gotas no ar" % [Time.get_ticks_usec() - t0, at.sangue.gotas_no_ar()])
	var soma := 0
	for i in 20:
		t0 = Time.get_ticks_usec()
		at.sangue._mover_gotas(1.0 / 60.0)
		soma += Time.get_ticks_usec() - t0
	print("mover gotas: %d us por quadro em média" % (soma / 20))
	quit()
