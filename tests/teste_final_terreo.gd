extends SceneTree
## (Com um caminho depois de --, também salva fotos: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/teste_final_terreo.gd -- <saida>)
## Final do térreo: elevador com o Ping e a Pong (terreo_fim), a Pong sai e acena, as portas fecham,
## terreo_subir volta para o mundo real e a sala do Fabiano abre direto em fabiano_volta.
## godot --headless --path . -s tests/teste_final_terreo.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _esperar(seg: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(seg * 1000.0):
		await process_frame


var _saida := ""


func _foto(nome: String) -> void:
	if _saida == "":
		return
	for k in 4:
		await process_frame
	root.get_texture().get_image().save_jpg(_saida.path_join(nome + ".jpg"), 0.85)


func _fechar_dialogo(cn: Cenas, avancar := 0) -> void:
	for k in avancar:
		await process_frame
	for k in 60:
		await process_frame
		if cn.dialogo.ativo:
			cn.dialogo.acabou.emit("")
			return


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_saida = args[0]
		DirAccess.make_dir_recursive_absolute(_saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 5:
		await process_frame
	var m: Missao = main.missao
	var cn: Cenas = main.cenas
	var h: Horda = main.horda
	h.ligada = false
	main.jogador.global_position = Vector3(80, 0.1, 52)  # Retorno
	m.soltar_ping()
	await process_frame
	m._estado_elevador(2)
	cn.marcas["marca_do_comeco"] = true  # algo que a história marcou antes de descer
	m._vencer()
	_checar(m.despedida == "cabine", "vencer começa a despedida")
	await _esperar(4.5)
	_checar(cn.atual == Missao.CENA_FIM, "cena do elevador toca (%s)" % cn.atual)
	var el: Node3D = m._no_elevador()
	var local: Vector3 = el.global_transform.affine_inverse() * main.jogador.global_position
	_checar(absf(local.x) < 0.5 and local.z > 0.1 and local.z < 1.0, "jogador dentro da cabine (%s)" % local)
	var lp: Vector3 = el.global_transform.affine_inverse() * m.pong.global_position
	_checar(lp.z < 1.6, "a Pong está na cabine")
	await _foto("1_cabine")
	await _fechar_dialogo(cn)
	await _esperar(1.0)
	_checar(m.despedida == "pong_sai", "depois da conversa a Pong sai")
	_checar(main.jogador.travado, "jogador fica parado vendo a Pong sair")
	await _esperar(1.6)
	await _foto("2_pong_sai")
	await _esperar(2.6)
	await _foto("3_portas_fecham")
	lp = el.global_transform.affine_inverse() * m.pong.global_position
	_checar(lp.z > 2.0, "a Pong ficou do lado de fora (%.2f)" % lp.z)
	_checar(not m.portas_elevador_abertas(), "as portas do elevador fecharam")
	await _esperar(0.6)
	_checar(cn.atual == Missao.CENA_SUBIR, "elevador sobe (%s)" % cn.atual)
	var cena := cn.carregar_cena(Missao.CENA_SUBIR)
	_checar(cena["depois"].get("valor", "") == "sala1_referencia_otimizada" and cena["depois"].get("cena", "") == "fabiano_volta", "terreo_subir leva para a sala do Fabiano")
	await _fechar_dialogo(cn)
	await _esperar(3.0)
	_checar(main.construtor.nome_mapa == "sala1_referencia_otimizada" if "nome_mapa" in main.construtor else true, "abriu o mundo real")
	cn = main.cenas
	await _esperar(1.0)
	_checar(cn != null and cn.atual == "fabiano_volta", "chegou direto na conversa com o Fabiano (%s)" % (cn.atual if cn else "sem cenas"))
	var fab: Vector3 = Vector3.INF
	for a in cn.alvos:
		if a["id"] == "fabiano":
			fab = a["pos"]
	await _esperar(1.5)
	await _foto("4_fabiano")
	var d: float = Vector2(fab.x - main.jogador.global_position.x, fab.z - main.jogador.global_position.z).length()
	_checar(d < 2.5, "jogador na frente do Fabiano (%.2f m)" % d)
	_checar(cn.vistas.has("intro"), "a intro da mesa não toca de novo")
	await _fechar_dialogo(cn)
	await _esperar(0.3)
	_checar(cn.marcas.has("voltou_estase") and cn.marcas.has("chave_fabiano"), "marcas da volta")
	_checar(cn.marcas.has("marca_do_comeco"), "as marcas de antes da descida continuam valendo")
	# colegas com falas novas
	for quem in ["coronel", "bia", "joao", "gustavo", "salgadinho", "gabi", "renatinho"]:
		var alvo: Dictionary = {}
		for a in cn.alvos:
			if a["id"] == quem:
				alvo = a
		if alvo.is_empty():
			_checar(false, "%s está no mapa" % quem)
			continue
		cn.usar(alvo)
		_checar(cn.atual == quem + "_volta", "%s tem fala nova (%s)" % [quem, cn.atual])
		if quem == "gustavo":
			main.jogador.global_position = (alvo["pos"] as Vector3) + Vector3(0, -1.4, 0) + alvo["no"].global_transform.basis.z * 1.5
			main.jogador.look_at(Vector3(alvo["pos"].x, main.jogador.global_position.y, alvo["pos"].z))
			await _esperar(1.0)
			await _foto("6_gustavo")
		await _fechar_dialogo(cn)
		await _esperar(0.3)
	# pia do banheiro
	var pias: Array = cn.alvos.filter(func(x: Dictionary) -> bool: return x["tipo"] == Cenas.ID_PIA)
	_checar(not pias.is_empty(), "as pias do banheiro dão para usar (%d)" % pias.size())
	if not pias.is_empty():
		var pia: Dictionary = pias[0]
		var pn: Node3D = pia["no"]
		var fr: Vector3 = pn.global_transform.basis.z
		fr.y = 0.0
		fr = fr.normalized()
		var p0: Vector3 = pia["pos"]
		if not cn._da_para_ver(p0 + fr * 0.85 + Vector3(0, 0.7, 0), p0, 1.1):
			fr = -fr  # o lado aberto da bancada
		main.jogador.global_position = (pia["pos"] as Vector3) + fr * 0.85 + Vector3(0, -0.9, 0)
		main.jogador.velocity = Vector3.ZERO
		main.jogador.set_physics_process(false)  # só a vista; a física do teste sem tela é lenta
		main.jogador.look_at(Vector3(pia["pos"].x, main.jogador.global_position.y, pia["pos"].z))
		main.jogador._inclinacao = -0.6
		main.jogador.camera.rotation.x = -0.6
		await _esperar(0.5)
		_checar(String(cn._alvo_na_frente().get("tipo", "")) == Cenas.ID_PIA, "olhando a pia aparece o aviso (%s)" % cn._aviso.text)
		cn.usar(pia)
		_checar(cn.atual == "pia_volta", "lavar as mãos depois da volta (%s)" % cn.atual)
		_checar(is_instance_valid(cn._agua), "a torneira solta água")
		await _esperar(0.6)
		await _foto("5_pia")
		await _fechar_dialogo(cn)
		await _esperar(0.3)
		_checar(not is_instance_valid(cn._agua), "a água para no fim")
		main.jogador.set_physics_process(true)
	var f := cn.carregar_cena("fabiano")
	_checar(not FileAccess.get_file_as_string("res://dados/dialogos/fabiano.txt").contains("referencia_terreo"), "Fabiano não leva mais ao mapa antigo")
	_checar(FileAccess.get_file_as_string("res://dados/dialogos/fabiano_sos.txt").contains("terreo_expandido"), "SOS leva ao térreo novo")
	_checar(f != null, "fabiano.txt carrega")
	print("\n%s (%d ok, %d falhas)" % ["PASSOU" if _falhas == 0 else "FALHOU", _ok, _falhas])
	quit(1 if _falhas > 0 else 0)
