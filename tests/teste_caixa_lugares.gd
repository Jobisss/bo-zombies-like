extends SceneTree
## Caixa da Bitonet no térreo: vários lugares, só a ativa aparece (marcador nos outros), armas
## que já saíram têm menos chance, preço sobe a cada abertura.
## godot --headless --path . -s tests/teste_caixa_lugares.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _esperar(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await process_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 5:
		await process_frame
	var cx: CaixaBitonet = main.loja.caixa
	_checar(cx != null and cx.baus.size() >= 9, "caixa em %d lugares" % cx.baus.size())
	var visiveis := 0
	var marcas := 0
	for k in cx.baus.size():
		var b: Dictionary = cx.baus[k]
		if (b["no"] as Node3D).visible:
			visiveis += 1
		if (b["marca"] as Node3D).visible:
			marcas += 1
	_checar(visiveis == 1 and marcas == cx.baus.size() - 1, "só a ativa aparece; %d marcadores no chão" % marcas)
	await process_frame
	var forma_ok := true
	for k in cx.baus.size():
		for f in cx.baus[k]["formas"]:
			if (f as CollisionShape3D).disabled != (k != cx.ativo):
				forma_ok = false
	_checar(forma_ok, "só a caixa ativa tem colisão")
	# só em área liberada
	var prog: Progressao = main.progressao
	_checar(cx.baus[cx.ativo]["area"] == Progressao.INICIO, "começa num baú do Início")
	var so_inicio := true
	for k in 200:
		so_inicio = so_inicio and cx.baus[cx._sortear_bau()]["area"] == Progressao.INICIO
	_checar(so_inicio, "200 sorteios no começo: sempre no Início")
	var unico := cx.ativo
	cx._mudar_de_lugar()
	_checar(cx.ativo == unico, "com um lugar só liberado, a caixa fica onde está")
	prog.liberar("Recepção")
	cx._mudar_de_lugar()
	_checar(cx.baus[cx.ativo]["area"] == "Recepção", "abriu a Recepção: muda para lá")
	for area in ["Copa", "Galpão"]:
		prog.liberar(area)
	var vistas := {}
	var fora := false
	for k in 300:
		cx._mudar_de_lugar()
		vistas[cx.baus[cx.ativo]["area"]] = true
		fora = fora or not prog.liberadas.has(cx.baus[cx.ativo]["area"])
	_checar(not fora and vistas.size() == 4, "300 mudanças: só nas 4 áreas liberadas %s" % [vistas.keys()])
	# sem baú em área liberada: some e aparece quando abrir uma área com baú
	prog.liberadas = {}
	cx.ativo = cx._sortear_bau()
	cx._colocar_feixe()
	cx._atualizar_ativos()
	await process_frame
	_checar(cx.ativo == -1 and not cx.texto({"bau": 0}, 9999)[1], "sem área com baú: nenhuma caixa, sem erro")
	prog.liberar("Copa")
	_checar(cx.ativo >= 0 and cx.baus[cx.ativo]["area"] == "Copa" and cx._feixe.visible, "aparece ao abrir a Copa")
	prog.liberar(Progressao.INICIO)
	# preço sobe
	var p0 := cx.preco_atual()
	cx.aberturas_total = 3
	_checar(cx.preco_atual() == p0 + 3 * CaixaBitonet.AUMENTO, "preço sobe %d por abertura (%d)" % [CaixaBitonet.AUMENTO, cx.preco_atual()])
	cx.aberturas_total = 100
	_checar(cx.preco_atual() == CaixaBitonet.PRECO_MAX, "preço para em %d" % CaixaBitonet.PRECO_MAX)
	cx.aberturas_total = 0
	# chances: a que já saiu cai
	var comuns: Array = []
	for i in cx.sorteio:
		if CaixaBitonet.raridade(main.atirador.armas[i]) == "comum":
			comuns.append(i)
	_checar(comuns.size() >= 2, "tem %d comuns para comparar" % comuns.size())
	var a: int = comuns[0]
	var b2: int = comuns[1]
	var p_antes: float = cx.pesos()[a]
	cx.saidas[a] = 2
	var pw := cx.pesos()
	_checar(pw[a] < pw[b2] * 0.2, "arma que já saiu 2 vezes: peso %.2f contra %.2f" % [pw[a], pw[b2]])
	_checar(is_equal_approx(pw[b2], p_antes), "as que não saíram ficam com a chance cheia")
	var conta := {a: 0, b2: 0}
	main.atirador.indice = -1
	for k in 3000:
		var s := cx.sortear()
		if conta.has(s):
			conta[s] += 1
	_checar(conta[b2] > conta[a] * 4, "no sorteio a nova vem bem mais (%d x %d)" % [conta[b2], conta[a]])
	# abrir conta saída e preço
	cx.saidas.clear()
	cx._abrir()
	_checar(cx.aberturas_total == 1 and int(cx.saidas.get(cx.sorteada, 0)) == 1, "abrir conta a arma que saiu")
	_checar(cx.preco_atual() == p0 + CaixaBitonet.AUMENTO, "e o preço sobe")
	# mudar de lugar
	var antes := cx.ativo
	cx._mudar_de_lugar()
	_checar(cx.ativo != antes and (cx.baus[cx.ativo]["no"] as Node3D).visible and not (cx.baus[antes]["no"] as Node3D).visible \
		and (cx.baus[antes]["marca"] as Node3D).visible, "mudou de lugar: a antiga some e vira marcador")
	# o mapa que a história abre também tem baú no Início
	main._sair_do_teste()
	await process_frame
	main.carregar(main.MAPA_JOGO)
	await process_frame
	main._entrar_no_teste()
	for k in 5:
		await process_frame
	cx = main.loja.caixa
	_checar(cx.ativo >= 0 and cx.baus[cx.ativo]["area"] == Progressao.INICIO, "%s: caixa no Início" % main.MAPA_JOGO)
	print("\n%d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas else 0)
