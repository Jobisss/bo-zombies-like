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


## Passa a cena (avança as falas). "escolhas": índice de cada escolha, em ordem (falta = 0).
func _passar_cena(main: Node, escolhas: Array = [], limite := 20.0) -> void:
	var h: Historia = main.historia
	var t0 := Time.get_ticks_msec()
	while h != null and is_instance_valid(h) and h.tocando and Time.get_ticks_msec() - t0 < limite * 1000.0:
		if h.caixa._escolhendo:
			h.caixa._escolhendo = false
			h.caixa.escolheu.emit(escolhas.pop_front() if not escolhas.is_empty() else 0)
		elif h.caixa._mostrando:
			h.caixa._mostrando = false
			h.caixa.avancou.emit()
		await process_frame
		h = main.historia


func _conversar(main: Node, quem: String, escolhas: Array = []) -> void:
	var h: Historia = main.historia
	var n: Dictionary = h.npcs[quem]
	var p: Vector3 = (n["no"] as Node3D).global_position
	main.jogador.global_position = p + (n["no"] as Node3D).global_transform.basis.z * 1.5
	main.jogador.esquecer_seguro()  # senão o anti-trava acha que caiu e devolve ao último lugar firme
	main.jogador.olhar_para(p + Vector3(0, 1.0, 0))
	await process_frame
	await process_frame
	var alvo := h._achar_alvo()
	if alvo.get("npc", {}) != n:
		print("    DEBUG jogador ", main.jogador.global_position, " cam ", main.jogador.camera.global_position, " npc ", p, " alvo ", alvo.get("texto", ""))
	ok(alvo.get("npc", {}) == n, "E aparece perto de %s (%s)" % [quem, alvo.get("texto", "")])
	h.tocar(n["cena"], n)
	await process_frame
	await _passar_cena(main, escolhas)
	await create_timer(1.2).timeout


func _barreira_fechada(h: Historia) -> bool:
	return (h.barreiras[0]["corpo"] as StaticBody3D).process_mode != Node.PROCESS_MODE_DISABLED


func _teste_jogo() -> void:
	print("Jogo (prólogo na Referência Digital)")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	var c: Construtor = main.construtor
	ok(c.modo_historia, "o mapa é de história (salvo no JSON)")
	ok(c.exportar().get("modo", "") == "historia", "exportar guarda o modo")
	var avisos: Array[String] = []
	main._entrar_no_teste()
	var h: Historia = main.historia
	h.avisou.connect(func(t: String) -> void: avisos.append(t))
	ok(main.atirador == null and main.horda == null and main.loja == null and main.progressao == null, "sem arma, sem criaturas, sem loja")
	ok(h.npcs.size() == 7 and h.objetos.size() == 3 and h.areas.size() == 1 and h.pontos.size() == 4 and h.barreiras.size() == 1,
		"peças da história (npcs %d, objetos %d, áreas %d, pontos %d, barreiras %d)" % [h.npcs.size(), h.objetos.size(), h.areas.size(), h.pontos.size(), h.barreiras.size()])
	ok(h.avisos.is_empty(), "sem avisos ao ligar (%s)" % [h.avisos])
	var escondidas := true
	var portas_livres := true
	for i in c.pecas.size():
		var id := String(c.pecas[i]["id"])
		if id in ["arma_parede", "gatilho_objeto", "ponto_cena", "barreira_cena", "porta_paga"]:
			escondidas = escondidas and not c._nos[i].visible
		if id == "porta_paga":
			for f in c._nos[i].find_children("*", "CollisionShape3D", true, false):
				portas_livres = portas_livres and (f as CollisionShape3D).disabled
	ok(escondidas, "arma na parede, porta paga, gatilhos, pontos e barreira somem no jogo")
	ok(portas_livres, "porta paga deixa passar no mapa de história")

	# 1. acorda na mesa
	for k in 3:
		await process_frame
	ok(h.tocando and h.cena_atual == "inicio", "cena inicio começou sozinha")
	ok(main.jogador.travado, "jogador parado durante a cena")
	await _passar_cena(main)
	await create_timer(1.0).timeout
	ok(not h.tocando and not main.jogador.travado, "acordou e pode andar")
	ok(not main.jogador.camera.top_level and main.jogador.is_processing(), "câmera voltou para o jogador")

	# 2. Analista manda descer; 3. Gabi manda pegar a chave
	await _conversar(main, "analista", [0])
	ok(h.marcas.has("viu:analista") and h.marcas.has("viu:analista_rede"), "Analista falou da Gabi (e da rede)")
	await _conversar(main, "gabi")
	ok(h.marcas.has("viu:gabi"), "Gabi falou da chave")
	ok(_barreira_fechada(h), "sala do Fabiano trancada sem a chave")
	h.tocar("porta_fabiano")
	await process_frame
	ok(h.cena_atual == "porta_fabiano", "porta diz que está trancada")
	await _passar_cena(main)
	await create_timer(0.6).timeout

	# 4. Renatinho dá a chave
	await _conversar(main, "renatinho", [0])
	ok(h.marcas.has("chave") and h.marcas.has("viu:renatinho_como"), "Renatinho deu a chave")
	await process_frame
	ok(not _barreira_fechada(h), "com a chave, a porta do Fabiano abre")
	ok(h.npcs["renatinho"]["cena"] == "renatinho_depois", "@trocar mudou a próxima conversa")

	# 5. Fabiano: escolhe voltar (teleporta para a mesa) e depois aceita (abre o novo mundo)
	await _conversar(main, "fabiano", [0])
	var mesa: Vector3 = h.pontos["sua_mesa"]["pos"]
	ok(main.jogador.global_position.distance_to(mesa) < 0.6, "voltar: @teleportar levou para a mesa")
	ok(h.npcs["fabiano"]["cena"] == "fabiano_de_novo", "o Fabiano continua esperando")
	ok(h.caixa._efeito == "nenhum", "efeito matrix desligou no fim")
	ok(avisos.is_empty(), "nenhum aviso durante as cenas (%s)" % [avisos])
	h.tocar("fabiano_de_novo", h.npcs["fabiano"])
	await process_frame
	await _passar_cena(main, [1])
	for k in 300:
		await process_frame
		if main.painel.nome_mapa() == "referencia_terreo":
			break
	await process_frame
	ok(main.painel.nome_mapa() == "referencia_terreo" and main.em_teste, "aceitar: @mapa abriu o novo mundo e começou o teste")
	ok(main.atirador != null and main.horda != null, "no novo mundo tem arma e criaturas")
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
		if String(c.pecas[i]["id"]) in Historia.IDS or String(c.pecas[i]["id"]) == "porta_paga":
			var no := c._nos[i]
			tudo_visivel = tudo_visivel and (no.visible == c._visivel_no_editor(c.pecas[i]) or String(no.get_meta("fantasma", "")) != "")
	ok(tudo_visivel, "no Montador, personagens, gatilhos, pontos e portas aparecem de novo")
	main.queue_free()
	await process_frame
