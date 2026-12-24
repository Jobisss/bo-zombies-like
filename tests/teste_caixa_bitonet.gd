extends SceneTree
## Teste da Caixa da Bitonet e do estande com monstros:
##   godot --headless --path . -s tests/teste_caixa_bitonet.gd
## Estande: todas as armas, muitos pontos, pontos de nascimento ativos no fundo, um baú.
## Caixa: paga, gira, para numa arma sorteada pela raridade, E pega (ou enche a munição).

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHOU  ", msg)
		_erros += 1


func _quadros(n: int) -> void:
	for k in n:
		await physics_frame
	await process_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.abrir_estande()
	await _quadros(3)
	var h: Horda = main.horda
	h.ligada = false
	h.vida_jogador = 1e9
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var a: Atirador = main.atirador
	var prog: Progressao = main.progressao
	var loja: Loja = main.loja

	# ---- estande
	_confere(not a.possui.has(false), "estande começa com todas as armas")
	_confere(prog.pontos == main.PONTOS_ESTANDE, "estande começa com %d pontos" % main.PONTOS_ESTANDE)
	_confere(prog.nascimentos.size() == 2 and prog.pontos_ativos().size() == 2,
		"2 pontos de nascimento ativos no fundo do corredor")
	j.global_position = Vector3(-4.5, 0.05, -15.0)  # dentro da faixa "15 m": continua valendo
	await _quadros(2)
	_confere(prog.pontos_ativos().size() == 2, "as faixas 5 m..30 m não desligam os pontos")
	_confere(not h._escolher_ponto(3.0).is_empty(), "a Horda acha onde nascer")

	# ---- caixa
	var cx := loja.caixa
	_confere(cx != null and cx.baus.size() == 1, "Caixa da Bitonet montada no baú do estande")
	_confere(cx.sorteio.size() >= 7 and not cx.sorteio.has(a.indice_de("pistola"))
		and cx.sorteio.has(a.indice_de(Atirador.ID_CAFE)), "sorteio inclui a Cafeteira e deixa a Pistola RD de fora")
	var tri := ModeloItens.contar_triangulos(ModeloCaixaBitonet.malha_corpo()) + ModeloItens.contar_triangulos(ModeloCaixaBitonet.malha_tampa())
	_confere(tri < 1500, "baú leve: %d triângulos" % tri)
	var no_bau: Node3D = cx.baus[0]["no"]
	var frente := no_bau.global_basis.z
	_confere(frente.x < -0.9, "baú virado para o meio do corredor")
	# jogador na frente do baú, olhando para ele
	j.global_position = no_bau.global_position + frente * 1.1 + Vector3(0, 0.05, 0)
	j.rotation.y = atan2(frente.x, frente.z)
	j.camera.rotation.x = -0.5
	await _quadros(2)
	_confere(loja._perto.has("bau"), "E perto do baú aponta para a caixa")
	var info := loja.texto_do_aviso(loja._perto)
	_confere(info[1] and String(info[0]).contains("950"), "aviso: %s" % info[0])

	# conta: raridades
	var conta := {}
	for k in 4000:
		var r := CaixaBitonet.raridade(a.armas[cx.sortear()])
		conta[r] = conta.get(r, 0) + 1
	print("    sorteio x4000: ", conta)
	_confere(conta.get("lendaria", 0) > 100 and conta.get("lendaria", 0) < 330, "lendária perto de 5%")
	_confere(conta.get("comum", 0) > 1600, "comum perto de 45%")

	var nova := a.indice_de("lanca_chamas")
	a.possui[nova] = false
	var antes := prog.pontos
	_confere(loja.usar(loja._perto), "E abre a caixa")
	_confere(prog.pontos == antes - 950 and cx.estado == "girando", "pagou 950 e começou a girar")
	_confere(not loja.usar(loja._perto), "girando: E não faz nada")
	for k in 40:
		cx._process(0.1)
	_confere(cx.estado == "esperando" and cx.sorteada in cx.sorteio, "parou em %s" % a.armas[cx.sorteada]["nome"])
	_confere(cx._etiqueta.visible, "etiqueta com nome e raridade")
	cx.sorteada = nova  # testa pegar uma arma que ainda não tem
	_confere(String(loja.texto_do_aviso(loja._perto)[0]).contains("pegar Lança-Chamas"), "aviso: pegar a arma")
	_confere(loja.usar(loja._perto), "E pega a arma")
	_confere(a.possui[nova] and a.indice == nova, "Lança-Chamas na mão")
	for k in 10:
		cx._process(0.1)
	_confere(cx.estado == "pronta", "a caixa fecha e fica pronta de novo")

	# já tem: enche a munição
	_confere(loja.usar(loja._perto), "abre de novo")
	for k in 40:
		cx._process(0.1)
	var ie := a.indice_de("escopta")
	cx.sorteada = ie
	a.trocar_para(a.indice_de("pistola"))
	a.municao[ie]["reserva"] = 0
	_confere(loja.usar(loja._perto) and a.indice == ie and int(a.municao[ie]["reserva"]) > 0, "arma repetida: enche a munição e troca para ela")
	for k in 10:
		cx._process(0.1)

	# não pegou a tempo: fecha sozinha
	loja.usar(loja._perto)
	for k in 40 + int(CaixaBitonet.TEMPO_PEGAR * 10) + 10:
		cx._process(0.1)
	_confere(cx.estado == "pronta", "sem pegar, fecha sozinha depois de %d s" % int(CaixaBitonet.TEMPO_PEGAR))

	prog.dar_pontos(-prog.pontos)
	_confere(not loja.texto_do_aviso(loja._perto)[1] and not loja.usar(loja._perto), "sem pontos: não abre")

	# sai do teste: baú volta a aparecer no Montador
	var i_bau: int = cx.baus[0]["i"]
	main._sair_do_teste()
	await _quadros(2)
	_confere(main.construtor._nos[i_bau].visible, "Montador: baú volta a aparecer")

	print("\n%s (%d falhas)" % ["TUDO OK" if _erros == 0 else "FALHOU", _erros])
	quit(1 if _erros else 0)
