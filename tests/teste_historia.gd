extends SceneTree
## Teste do sistema de diálogos e cenas (roteiro.gd, historia.gd, caixa_dialogo.gd).
## godot --headless --path . -s tests/teste_historia.gd

var falhas := 0


func ok(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		falhas += 1
		print("  FALHOU  ", msg)


func _initialize() -> void:
	_teste_roteiro()
	await _teste_jogo()
	print("\n%s (%d falha(s))" % ["TUDO CERTO" if falhas == 0 else "COM FALHAS", falhas])
	quit(1 if falhas > 0 else 0)


func _teste_roteiro() -> void:
	print("Roteiro")
	var r := Roteiro.new()
	r.ler("""
# comentário
@personagem Fabiano | direita | fabiano | #8FB8F0 | 0.85
@personagem Você | esquerda
=== Início | Começar
Fabiano: Oi!
Fabiano (feliz): Tudo bem?
O telefone toca.
> Aviso: isto é narração.
? Quer café?
- Quero -> café
- Não
Você: Ok.
@se viu café -> fim_cena
@se não pegou -> fim_cena
@marca pegou
@olhar Fabiano
@mover Fabiano porta 2.5
@camera porta Fabiano 1.5
@tela preto 0.5
@esperar 1,5
@animar Fabiano pular
@trocar Fabiano -> café
=== Café
Fabiano: Aqui.
=== fim_cena
@comando_que_nao_existe
@vai cena_fantasma
""")
	ok(r.tem_cena("inicio") and r.tem_cena("CAFE") and r.tem_cena("fim_cena"), "acha cenas sem ligar para acento e maiúscula")
	var c := r.cena("inicio")
	ok(c["titulo"] == "Começar", "título do E")
	var p: Array = c["passos"]
	ok(p[0]["tipo"] == "fala" and p[0]["quem"] == "Fabiano" and p[0]["texto"] == "Oi!", "fala simples")
	ok(p[1]["expr"] == "feliz", "fala com expressão")
	ok(p[2]["quem"] == "" and p[3]["quem"] == "" and p[3]["texto"].begins_with("Aviso:"), "narração (com e sem >)")
	ok(p[4]["tipo"] == "escolha" and p[4]["pergunta"] == "Quer café?" and p[4]["opcoes"].size() == 2 \
		and p[4]["opcoes"][0]["cena"] == "café" and p[4]["opcoes"][1]["cena"] == "", "escolhas com pergunta")
	ok(p[5]["quem"] == "Você", "fala depois das escolhas")
	ok(p[6]["tipo"] == "se" and p[6]["marca"] == "viu:cafe" and not p[6]["nao"], "@se viu")
	ok(p[7]["nao"] and p[7]["marca"] == "pegou", "@se não")
	ok(p[10]["tipo"] == "mover" and p[10]["ponto"] == "porta" and is_equal_approx(p[10]["vel"], 2.5), "@mover com velocidade")
	ok(p[11]["tipo"] == "camera" and p[11]["alvo"] == "Fabiano" and is_equal_approx(p[11]["seg"], 1.5), "@camera")
	ok(p[13]["tipo"] == "esperar" and is_equal_approx(p[13]["seg"], 1.5), "@esperar com vírgula")
	var pf := r.personagem("Fabiano")
	ok(pf["lado"] == "direita" and is_equal_approx(pf["voz"], 0.85) and pf["cor"] == Color("#8FB8F0"), "@personagem completo")
	ok(r.personagem("Você")["lado"] == "esquerda" and r.personagem("Fulano")["lado"] == "direita", "lados padrão")
	var tem_cmd := false
	var tem_fantasma := false
	for e in r.erros:
		tem_cmd = tem_cmd or e.contains("comando_que_nao_existe")
		tem_fantasma = tem_fantasma or e.contains("cena_fantasma")
	ok(tem_cmd and tem_fantasma and r.erros.size() == 2, "erros com número da linha (%s)" % [r.erros])
	# o arquivo do mapa e o guia não podem ter erro
	for arq in ["res://dialogos/sala1_referencia_otimizada.txt", "res://dialogos/_modelo.txt"]:
		var rr := Roteiro.carregar(arq)
		ok(rr.erros.is_empty() and rr.cenas.size() > 3, "%s sem erros (%s)" % [arq.get_file(), rr.erros])


func _passar_cena(main: Node, limite := 20.0) -> void:
	var h: Historia = main.historia
	var t0 := Time.get_ticks_msec()
	while h != null and is_instance_valid(h) and h.tocando and Time.get_ticks_msec() - t0 < limite * 1000.0:
		if h.caixa._escolhendo:
			h.caixa._escolhendo = false
			h.caixa.escolheu.emit(0)
		elif h.caixa._mostrando:
			h.caixa._mostrando = false
			h.caixa.avancou.emit()
		await process_frame
		h = main.historia


func _teste_jogo() -> void:
	print("Jogo (mapa de história)")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	var c: Construtor = main.construtor
	ok(c.modo_historia, "o mapa é de história (salvo no JSON)")
	var exp := c.exportar()
	ok(exp.get("modo", "") == "historia", "exportar guarda o modo")
	var avisos: Array[String] = []
	main._entrar_no_teste()
	var h: Historia = main.historia
	h.avisou.connect(func(t: String) -> void: avisos.append(t))
	ok(main.atirador == null and main.horda == null and main.loja == null and main.progressao == null, "sem arma, sem criaturas, sem loja")
	ok(h != null and h.npcs.size() == 4 and h.objetos.size() == 3 and h.areas.size() == 1 and h.pontos.size() == 2,
		"peças da história (npcs %d, objetos %d, áreas %d, pontos %d)" % [h.npcs.size(), h.objetos.size(), h.areas.size(), h.pontos.size()])
	ok(h.avisos.is_empty(), "sem avisos ao ligar (%s)" % [h.avisos])
	var arma_escondida := true
	for i in c.pecas.size():
		if String(c.pecas[i]["id"]) in ["arma_parede", "gatilho_objeto", "ponto_cena"]:
			arma_escondida = arma_escondida and not c._nos[i].visible
	ok(arma_escondida, "arma na parede, gatilhos e pontos somem no jogo")
	# a cena "inicio" toca sozinha
	for k in 3:
		await process_frame
	ok(h.tocando and h.cena_atual == "inicio", "cena inicio começou sozinha")
	ok(main.jogador.travado, "jogador parado durante a cena")
	await _passar_cena(main)
	await create_timer(0.8).timeout
	ok(not h.tocando and not main.jogador.travado, "cena inicio terminou e o jogador anda")
	ok(h.marcas.has("viu:inicio"), "marca viu:inicio")

	# chegar perto do Fabiano e olhar para ele: aparece o "E"
	var fab: Dictionary = h.npcs["fabiano"]
	var pf: Vector3 = (fab["no"] as Node3D).global_position
	main.jogador.global_position = pf + Vector3(0, 0, 1.6)
	main.jogador.olhar_para(pf + Vector3(0, 1.0, 0))
	main.jogador.velocity = Vector3.ZERO
	await process_frame
	await process_frame
	var alvo := h._achar_alvo()
	ok(alvo.get("cena", "") == "Fabiano" and String(alvo.get("texto", "")) == "Entregar a caixa", "prompt E do Fabiano (%s)" % [alvo.get("texto", "")])
	h.tocar("fabiano", fab)
	await process_frame
	ok(h.tocando, "conversa com o Fabiano começou")
	var antes := (fab["no"] as Node3D).global_position
	await _passar_cena(main)
	await create_timer(1.0).timeout
	ok(h.marcas.has("entregou") and h.marcas.has("viu:fabiano_deuses"), "escolha levou para outra cena e marcou entregou")
	ok((fab["no"] as Node3D).global_position.distance_to(h.pontos["mesa_reuniao"]["pos"]) < 0.05 and antes.distance_to((fab["no"] as Node3D).global_position) > 0.5, "@mover levou o Fabiano até o ponto")
	ok(not main.jogador.camera.top_level and main.jogador.is_processing(), "câmera voltou para o jogador")
	ok(fab["cena"] == "fabiano_depois", "@trocar mudou a próxima conversa")

	# objeto com E (repete) e área (uma vez só)
	h.tocar("cafe")
	await _passar_cena(main)
	await create_timer(0.6).timeout
	h.tocar("cafe")
	await process_frame
	ok(h.cena_atual == "cafe_de_novo", "@se com marca de outra vez")
	await _passar_cena(main)
	await create_timer(0.6).timeout
	var area: Dictionary = h.areas[0]
	var centro: Vector2 = (area["r"] as Rect2).get_center()
	main.jogador.global_position = Vector3(centro.x, area["y0"] + 0.5, centro.y)
	await process_frame
	await process_frame
	ok(area["feito"] and h.cena_atual == "luz_pisca", "gatilho de área tocou a cena")
	await _passar_cena(main)
	await create_timer(1.0).timeout
	ok(not h.tocando, "cena da área terminou")
	ok(avisos.is_empty(), "nenhum aviso durante as cenas (%s)" % [avisos])

	# fim: técnico -> a rede cai -> @mapa abre o mapa de combate
	h.tocar("tecnico", h.npcs["tecnico"])
	await _passar_cena(main)
	for k in 200:
		await process_frame
		if main.painel.nome_mapa() == "referencia_terreo":
			break
	await process_frame
	ok(main.painel.nome_mapa() == "referencia_terreo" and main.em_teste, "@mapa abriu o mapa de combate e começou o teste")
	ok(main.atirador != null and main.horda != null, "no mapa de combate tem arma e criaturas")
	main._sair_do_teste()
	await process_frame

	# volta ao Montador: as peças da história reaparecem
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	main._entrar_no_teste()
	await process_frame
	main._sair_do_teste()
	await process_frame
	var tudo_visivel := true
	for i in c.pecas.size():
		if String(c.pecas[i]["id"]) in Historia.IDS:
			var no := c._nos[i]
			tudo_visivel = tudo_visivel and (no.visible == c._visivel_no_editor(c.pecas[i]) or String(no.get_meta("fantasma", "")) != "")
	ok(tudo_visivel, "no Montador, personagens, gatilhos e pontos aparecem de novo")
	main.queue_free()
	await process_frame
