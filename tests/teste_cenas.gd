extends SceneTree
## Teste automático das cenas e da história do mapa 1: godot --headless --path . -s tests/teste_cenas.gd
## Formato .txt (falas, opções, marcas, @se, efeitos), cenário sem combate, acordar na mesa,
## Bia -> Gabi -> porta trancada -> Renatinho (chave) -> porta abre -> Fabiano (Matrix),
## recusar (volta para a mesa), falar de novo e aceitar (tela branca e mapa térreo).
## Colegas nos lugares (Bia, João e Coronel do seu lado; Gustavo e Salgadinho do outro, perto do
## ar-condicionado), trabalhando, girando a cadeira para conversar e o Coronel indo sentar.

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


func _espera(s: float) -> void:
	await create_timer(s).timeout


## Passa as falas até aparecer uma pergunta (ou a cena acabar).
func _ate_opcoes(d: Dialogo) -> void:
	for k in 80:
		if not d.ativo:
			return
		d.avancar()
		if d._tem_opcoes() and d._texto_completo():
			return


## Escolhe a opção n (0 = primeira) da pergunta que está na tela.
func _escolher(d: Dialogo, n: int) -> void:
	_ate_opcoes(d)
	d._escolha = n
	d.avancar()


func _alvo(ce: Cenas, rotulo: String) -> Dictionary:
	for a in ce.alvos:
		if a["id"] == rotulo:
			return a
	return {}


## Posição das mãos, da cabeça e o giro da cadeira de um colega sentado (arredondados).
func _pose(s: Dictionary) -> Array:
	if s.is_empty():
		return []
	var ossos: Skeleton3D = (s["no"] as Node3D).find_children("*", "Skeleton3D", true, false)[0]
	return [snappedf((s["no"] as Node3D).rotation.y, 0.001),
		ossos.get_bone_global_pose(ossos.find_bone("LeftHand")).origin.snapped(Vector3.ONE * 0.001),
		ossos.get_bone_global_pose(ossos.find_bone("Head")).basis.get_euler().snapped(Vector3.ONE * 0.001)]


func _apertar(tecla: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = tecla
	ev.physical_keycode = tecla
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	var solta := ev.duplicate()
	solta.pressed = false
	Input.parse_input_event(solta)
	await process_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	_confere(main.MAPA_INICIAL == "sala1_referencia_otimizada", "o jogo abre no mapa 1 (cenário)")
	main.carregar(main.MAPA_INICIAL)
	await _quadros(2)
	var c: Construtor = main.construtor
	_confere(c.modo_cena, "o mapa 1 está marcado como cenário de conversa")
	_confere(c.exportar().get("modo", "") == "cena", "o modo cenário fica salvo no mapa")

	# ---- formato do texto
	var cz := Cenas.new()
	var lida := cz.ler_texto("@uma_vez\n# comentário\n: Choveu.\nFabiano: Oi, tudo bem?\nVocê: Tudo.\n" +
		"Fabiano [bravo] (direita): Vamos?\n- Vamos -> comecar\n- Agora não\n@depois mapa referencia_terreo\n@aviso olhar\n" +
		"@marca chave\n@desmarca velha\n@se chave -> outra\n@se_nao falou -> mais_outra\n@efeito matrix\n@olhar gabi")
	var f: Array = lida["falas"]
	_confere(f.size() == 4, "4 falas lidas (%d)" % f.size())
	_confere(lida["uma_vez"] == true, "@uma_vez")
	_confere(f[0]["nome"] == "" and f[0]["texto"] == "Choveu.", "narração sem nome")
	_confere(f[1]["nome"] == "Fabiano" and f[1]["lado"] == "esquerda", "Fabiano fala da esquerda (personagens.json)")
	_confere(f[2]["nome"] == "Você" and f[2]["lado"] == "direita", "Você fala da direita")
	_confere(f[3]["lado"] == "direita", "(direita) força o lado")
	_confere((f[3]["opcoes"] as Array).size() == 2 and f[3]["opcoes"][0]["vai"] == "comecar" and f[3]["opcoes"][1]["vai"] == "",
		"opções da última fala")
	_confere(lida["depois"] == {"tipo": "mapa", "valor": "referencia_terreo"}, "@depois mapa")
	_confere(lida["aviso"] == "olhar", "@aviso")
	_confere(lida["marcar"] == ["chave"] and lida["desmarcar"] == ["velha"], "@marca / @desmarca")
	_confere(lida["condicoes"] == [{"marca": "chave", "tem": true, "vai": "outra"}, {"marca": "falou", "tem": false, "vai": "mais_outra"}],
		"@se / @se_nao")
	_confere(lida["efeitos"] == ["matrix"] and lida["olhar"] == "gabi", "@efeito / @olhar")
	_confere(Cenas.chave_de("Você") == "voce" and Cenas.chave_de("Dona Maria") == "dona_maria", "nome vira chave do arquivo")
	_confere(cz.nome_de("joao") == "João" and cz.nome_de("fabiano_2") == "Fabiano", "nome no aviso vem do personagens.json")
	var com_gesto: Dictionary = cz.ler_texto("Gabi: Oi.\n@gesto renatinho entregando\n@som chave\n: Ele te dá a chave.")["falas"][1]
	_confere(com_gesto.get("gesto", []) == ["renatinho", "entregando"] and com_gesto.get("som", "") == "chave", "@gesto e @som vão com a próxima fala")
	cz.free()
	var faltando := []
	var dir := DirAccess.open("res://dados/dialogos")
	for arq in dir.get_files():
		if arq.get_extension() != "txt" or arq == "LEIA-ME.txt":
			continue
		var cz2 := Cenas.new()
		var cena := cz2.carregar_cena(arq.get_basename())
		for cond in cena["condicoes"]:
			if not FileAccess.file_exists("res://dados/dialogos/%s.txt" % cond["vai"]):
				faltando.append("%s -> %s" % [arq, cond["vai"]])
		for fala in cena["falas"]:
			for op in fala.get("opcoes", []):
				if op["vai"] != "" and not FileAccess.file_exists("res://dados/dialogos/%s.txt" % op["vai"]):
					faltando.append("%s -> %s" % [arq, op["vai"]])
		cz2.free()
	_confere(faltando.is_empty(), "toda cena citada existe (%s)" % str(faltando))

	# ---- entra no cenário: acorda na mesa
	main._entrar_no_teste()
	await _quadros(4)
	var ce: Cenas = main.cenas
	var j: Jogador = main.jogador
	_confere(main.atirador == null and main.progressao == null and main.horda == null and main.loja == null,
		"cenário: sem armas, pontos, criaturas nem loja")
	var n_pias := ce.alvos.filter(func(a: Dictionary) -> bool: return a["tipo"] == Cenas.ID_PIA).size()
	_confere(ce.alvos.size() - n_pias == 12 and n_pias == 5 and ce.areas.size() == 1,
		"9 personagens + Coronel sentado + monitor + porta + 5 pias, 1 área (%d, %d)" % [ce.alvos.size(), ce.areas.size()])
	# ---- lugares: cada colega na sua estação da mesa comprida
	var lug: LugaresNpc = ce.lugares
	var no_de := {}
	for s in lug.sentados:
		no_de[s["rotulo"]] = s["no"]
	_confere(no_de.size() == 10 and lug.em_pe.size() == 1, "5 colegas, o Renatinho e 4 na recepção sentados e 1 em pé que vai sentar (%s)" % str(no_de.keys()))
	if no_de.size() == 10:
		var p_b: Vector3 = no_de["bia"].global_position
		var p_j: Vector3 = no_de["joao"].global_position
		var p_c: Vector3 = no_de["coronel"].global_position
		var p_g: Vector3 = no_de["gustavo"].global_position
		var p_s: Vector3 = no_de["salgadinho"].global_position
		var meu := c.posicao_inicio()
		_confere(p_b.z > -28.4 and p_j.z > -28.4 and p_c.z > -28.4 and p_b.x < p_j.x and p_j.x < p_c.x,
			"de um lado da mesa: Bia, João e Coronel em ordem")
		_confere(meu.z < -28.4 and absf(meu.x - p_j.x) < 1.0, "você do outro lado, de frente para o João (%s)" % meu)
		var livre := true
		for k in no_de:
			if Vector2(no_de[k].global_position.x, no_de[k].global_position.z).distance_to(Vector2(meu.x, meu.z)) < 1.0:
				livre = false
		for i in c.pecas.size():
			if c.pecas[i]["id"] == "cadeira_refinada" and Vector2(c._nos[i].global_position.x, c._nos[i].global_position.z).distance_to(Vector2(meu.x, meu.z)) < 0.8:
				livre = false
		_confere(livre and absf(wrapf(c.giro_inicio() - PI, -PI, PI)) < 0.1, "ninguém (nem cadeira solta) no seu lugar, virado para os seus monitores")
		_confere(p_g.z < -28.4 and p_s.z < -28.4 and p_g.x > p_s.x and p_g.x > p_c.x,
			"do outro lado, perto do ar-condicionado: Gustavo e do lado dele o Salgadinho")
		_confere(not PessoaNpc.de(no_de["coronel"]).visible and no_de["coronel"].visible and _alvo(ce, "coronel")["no"].visible, "na intro o Coronel está em pé te olhando, com a cadeira dele vazia")
	var sem_modelo := []
	for a in ce.alvos:
		if String(a["tipo"]) in ["npc", "npc_cabelo_longo", "npc_sentado"] and PessoaNpc.de(a["no"]) == null:
			sem_modelo.append(a["id"])
	_confere(sem_modelo.is_empty(), "todas as pessoas com modelo 3D (%s)" % str(sem_modelo))
	var escondidas := true
	for i in c.pecas.size():
		if c.pecas[i]["id"] in ["arma_parede", "ponto_nascimento", "objeto_cena", "gatilho_cena", "porta_paga"] and c._nos[i].visible:
			escondidas = false
	var falta_anim := []
	for p in lug._pessoas:
		for n in ["sentado_digitando", "sentado_falando", "sentado_ouvindo", "sentado_lendo", "sentado_pensando", "sentado_espreguicando", "sentando"] if p["sentado"] \
				else ["parado", "falando", "bracos_cruzados", "entregando", "acenando", "apontando", "negando", "concordando", "susto"]:
			if not (p["ap"] as AnimationPlayer).has_animation(n):
				falta_anim.append("%s: %s" % [p["rotulo"], n])
	_confere(falta_anim.is_empty() and lug._pessoas.size() == 13, "todos têm as animações (%s)" % str(falta_anim))
	var falta_som := []
	for n in SonsCenas.VOLUME:
		if n not in ["voz", "passo", "passo_npc"] and ce.sons._som(n) == null:
			falta_som.append(n)
	_confere(falta_som.is_empty(), "todos os sons das cenas existem (%s)" % str(falta_som))
	_confere(escondidas, "armas, pontos de nascimento, portas pagas e marcadores de cena não aparecem")
	_confere(ce.atual == "intro" and ce.dialogo.ativo, "o jogo começa com a intro (%s)" % ce.atual)
	_confere(j.sentado and ce._tela.color.a > 0.9, "acordando: sentado e de olho fechado")
	await _espera(3.8)
	_confere(ce._tela.color.a < 0.05, "abriu os olhos")
	var para: Vector3 = _alvo(ce, "coronel")["pos"] - j.global_position
	var frente := -j.global_basis.z
	_confere(frente.dot(Vector3(para.x, 0, para.z).normalized()) > 0.9, "virou para o Coronel que estava te olhando")
	_ate_opcoes(ce.dialogo)
	_confere(not ce.dialogo.ativo and not j.travado and not j.sentado, "intro acabou: levanta e anda")

	# ---- falar olhando: E perto da Bia
	var col2 := _alvo(ce, "bia")

	j.global_position = Vector3(-27.4, j.global_position.y, -26.1)
	j.rotation.y = 0.0  # olhando para -Z (para a mesa)
	j.definir_inclinacao(-0.3)
	for k in 30:  # PC lento: vários quadros de física cabem num só de tela
		await _quadros(3)
		if not ce._perto.is_empty():
			break
	_confere(ce._perto.get("id", "") == "bia" and ce._aviso.text == "E: falar com Bia",
		"perto da Bia: %s" % ce._aviso.text)
	await _apertar(KEY_E)
	_confere(ce.atual == "bia", "E abre a conversa (%s)" % ce.atual)
	await _espera(1.0)
	var no_bia: Node3D = col2["no"]
	_confere(absf(wrapf(no_bia.rotation.y - deg_to_rad(180.0), -PI, PI)) > 0.8, "a Bia gira a cadeira para você")
	var pb: Dictionary = lug._pessoa_de(no_bia)
	_confere(pb["base"] in ["sentado_falando", "sentado_ouvindo"], "conversando, a Bia fala e escuta (%s)" % pb["base"])
	var r_esq: Control = ce.dialogo._lados["esquerda"]["caixa"]
	var img_esq: TextureRect = ce.dialogo._lados["esquerda"]["img"]
	_confere(r_esq.visible and img_esq.visible and img_esq.texture != null and not ce.dialogo._lados["esquerda"]["inicial"].visible,
		"retrato da Bia à esquerda (foto dela, não a inicial)")
	_confere(ResourceLoader.exists("res://dados/retratos/bia_feliz.png") and ResourceLoader.exists("res://dados/retratos/voce_falando.png"),
		"fotos com o nome de cada personagem (bia_feliz, voce_falando...)")
	_ate_opcoes(ce.dialogo)
	_confere(ce.marcas.has("procurar_gabi"), "Bia manda procurar a Gabi")
	ce.usar(col2)
	_confere(ce.atual == "bia", "antes de falar com a Gabi a Bia repete")
	_ate_opcoes(ce.dialogo)
	await _espera(4.5)
	_confere(absf(wrapf(no_bia.rotation.y - deg_to_rad(180.0), -PI, PI)) < 0.6, "fim da conversa: a Bia volta para o monitor")
	_confere(pb["base"] == "sentado_digitando" or lug.sentados[0]["estado"] == "pausa", "e volta a trabalhar (%s)" % pb["base"])
	for k in 40:
		if not _alvo(ce, "coronel")["no"].visible:
			break
		await _espera(0.5)
	_confere(not _alvo(ce, "coronel")["no"].visible and PessoaNpc.de(no_de.get("coronel", no_bia)).visible,
		"o Coronel andou até a cadeira dele e sentou")
	var sentou: Dictionary = {}
	for a in ce.alvos:
		if a["id"] == "coronel" and a["tipo"] == "npc_sentado":
			sentou = a
	_confere(not sentou.is_empty() and not sentou.get("oculto", false), "e dá para conversar com ele sentado")
	var joao: Dictionary = {}
	for s in lug.sentados:
		if s["rotulo"] == "joao":
			joao = s
	var antes := _pose(joao)
	var mexeu := false
	for k in 30:
		await _quadros(3)
		if _pose(joao) != antes:
			mexeu = true
			break
	_confere(mexeu, "o João está trabalhando (mãos, cabeça ou cadeira se mexem)")

	# ---- porta trancada antes de tudo
	var porta := _alvo(ce, "chave_fabiano")
	ce.usar(porta)
	_confere(ce.atual == "chave_fabiano_trancada" and not porta["aberta"], "porta do Fabiano trancada")
	_ate_opcoes(ce.dialogo)

	# ---- Gabi
	ce.usar(_alvo(ce, "gabi"))
	_confere(ce.atual == "gabi", "Gabi")
	_ate_opcoes(ce.dialogo)
	_confere(ce.marcas.has("falou_gabi"), "falou com a Gabi")
	ce.usar(col2)
	_confere(ce.atual == "bia_depois", "depois da Gabi a Bia muda a fala (%s)" % ce.atual)
	_ate_opcoes(ce.dialogo)
	ce.usar(porta)
	_confere(ce.atual == "chave_fabiano_trancada_gabi", "a porta lembra que a chave está com o Renatinho")
	_ate_opcoes(ce.dialogo)

	# ---- Renatinho: olha para você e dá a chave
	var ren := _alvo(ce, "renatinho")
	var giro_antes: float = (ren["no"] as Node3D).rotation.y
	j.global_position = (ren["no"] as Node3D).global_position + Vector3(0.4, 0.1, -1.3)  # atrás da cadeira
	j._seguro = Vector3.INF
	await _quadros(2)
	ce.usar(ren)
	_confere(ce.atual == "renatinho", "Renatinho (%s)" % ce.atual)
	await _espera(0.5)
	_confere(absf((ren["no"] as Node3D).rotation.y - giro_antes) > 0.05, "Renatinho vira para você")
	_escolher(ce.dialogo, 0)
	_confere(ce.atual == "renatinho_explica", "opção \"Como assim\" (%s)" % ce.atual)
	_ate_opcoes(ce.dialogo)
	_confere(ce.marcas.has("chave_fabiano"), "pegou a chave do Fabiano")

	# ---- porta abre
	ce.usar(porta)
	await _espera(1.2)
	var no_porta: Node3D = porta["no"]
	var colisao_ligada := false
	for cs in no_porta.find_children("*", "CollisionShape3D", true, false):
		if not (cs as CollisionShape3D).disabled:
			colisao_ligada = true
	_confere(porta["aberta"] and not no_porta.visible and not colisao_ligada, "com a chave a porta abre e dá para passar")

	# ---- Fabiano: Matrix, recusar
	var fab := _alvo(ce, "fabiano")
	ce.usar(fab)
	_confere(ce.atual == "fabiano" and ce._matrix.visible, "Fabiano: cena Matrix (letras verdes)")
	_escolher(ce.dialogo, 1)
	_confere(ce.atual == "fabiano_recusa", "recusar (%s)" % ce.atual)
	j.global_position = Vector3(-10.6, 8.1, -27.0)
	_ate_opcoes(ce.dialogo)
	await _espera(2.4)
	_confere(j.global_position.distance_to(c.posicao_inicio()) < 0.6, "recusou: volta para a mesa (%s)" % j.global_position)
	_confere(ce.marcas.has("recusou") and not j.travado and not ce._matrix.visible, "e pode andar de novo")

	# ---- falar de novo e aceitar: vai para o mundo novo
	ce.usar(fab)
	_confere(ce.atual == "fabiano_de_novo" and ce._matrix.visible, "falar de novo reabre a escolha (%s)" % ce.atual)
	_escolher(ce.dialogo, 0)
	_confere(ce.atual == "fabiano_sos", "aceitar segue o SOS (%s)" % ce.atual)
	_ate_opcoes(ce.dialogo)
	await _espera(0.7)
	_confere(ce._tela.color.a > 0.2 and ce._tela.color.r > 0.3 and main.painel.nome_mapa() != "terreo_expandido",
		"tela clareando antes de trocar de mapa (teletransporte)")
	await _espera(1.4)
	await _quadros(4)
	_confere(main.painel.nome_mapa() == "terreo_expandido", "chegou no térreo novo (%s)" % main.painel.nome_mapa())
	_confere(main.em_teste and main.progressao != null and main.atirador != null, "e o jogo começa lá (com armas e pontos)")
	_confere(not main.construtor.modo_cena, "o mapa 2 não é cenário")
	_confere(main.cenas != null and main.cenas._tela.color.a > 0.5, "chega de tela branca")
	await _espera(2.0)
	_confere(main.cenas._tela.color.a < 0.05, "e a tela abre")

	# ---- volta ao Montador: tudo reaparece no mapa 1
	main._sair_do_teste()
	main.carregar("sala1_referencia_otimizada")
	main._entrar_no_teste()
	await _quadros(2)
	main._sair_do_teste()
	await _quadros(1)
	var voltou := true
	for i in c.pecas.size():
		if c.pecas[i]["id"] in ["ponto_nascimento", "objeto_cena", "gatilho_cena", "arma_parede", "porta_paga", "porta_trancada"] \
				and not c._nos[i].visible and c._visivel_no_editor(c.pecas[i]):
			voltou = false
	_confere(voltou, "ao voltar ao Montador, marcadores, portas e peças de cena aparecem de novo")

	print("TESTE CENAS: ", "PASSOU" if _erros == 0 else "FALHOU (%d)" % _erros)
	quit(1 if _erros else 0)
