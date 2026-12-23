extends SceneTree
## Teste da sobrevivência: só pistola no começo, compra de arma na parede, posto de munição,
## posto de cura, barra de vida, vida das ondas e preços das portas.
## godot --headless --path . -s tests/teste_loja.gd
var falhas := 0


func ok(c: bool, txt: String) -> void:
	print(("  ok  " if c else "  FALHOU  ") + txt)
	if not c:
		falhas += 1


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main.construtor.modo_cena = false  # só em memória: usa os postos de combate do mapa da história
	await process_frame
	main._entrar_no_teste()
	main.cenas.set_process(false)  # o prólogo automático bloquearia o dano do teste de cura
	main.horda.alternar()  # sem ondas
	for k in 10: await process_frame
	var at: Atirador = main.atirador
	var loja: Loja = main.loja
	var prog: Progressao = main.progressao
	var h: Horda = main.horda

	# começo: só a pistola, munição infinita
	ok(at.donas().size() == 1 and at.arma()["id"] == "pistola", "começa só com a pistola")
	ok(at.infinita(), "pistola com munição infinita")
	ok(not at.precisa_municao(), "pistola nunca precisa de munição")
	at.trocar_para(at.indice_de("smg"))
	ok(at.arma()["id"] == "pistola", "não troca para arma que não tem")

	# armas na parede e itens
	ok(loja.postos.size() == 6, "6 pontos de compra na parede (%d)" % loja.postos.size())
	var caixas := loja.itens.filter(func(i: Dictionary) -> bool: return i["tipo"] == "caixa_municao")
	var kits := loja.itens.filter(func(i: Dictionary) -> bool: return i["tipo"] == "kit_medico")
	ok(caixas.size() >= 4 and kits.size() >= 3, "postos de munição (%d) e de cura (%d)" % [caixas.size(), kits.size()])
	ok(Loja.arma_do_rotulo(at.armas, "escopeta") == at.indice_de("escopta"), "rótulo 'escopeta' acha a EscoPTa")

	# comprar a LutoGun
	var posto: Dictionary = {}
	for p in loja.postos:
		if at.armas[p["arma"]]["id"] == "lutogun":
			posto = p
	ok(not posto.is_empty(), "LutoGun na parede do Início")
	ok(not loja.usar(posto), "sem pontos não compra (%d pts, preço %d)" % [prog.pontos, posto["preco"]])
	prog.dar_pontos(posto["preco"] - prog.pontos + 50)
	ok(loja.usar(posto), "com pontos compra")
	ok(at.arma()["id"] == "lutogun" and at.possui[at.indice_de("lutogun")], "LutoGun na mão")
	ok(prog.pontos == 50, "descontou o preço (%d)" % prog.pontos)
	ok(not at.infinita(), "LutoGun tem munição contada")

	# gasta munição e pega na caixa
	var k := at.indice
	at.municao[k]["reserva"] = 10
	at.municao[k]["pente"] = 3
	ok(at.precisa_municao(), "precisa de munição")
	var caixa: Dictionary = caixas[0]
	ok(loja.usar(caixa), "pegou munição no posto")
	ok(at.municao[k]["reserva"] == int(at.armas[k]["reserva"]), "reserva cheia de novo")
	ok(not caixa["pronto"] and is_equal_approx(caixa["t"], 45.0), "posto fechou e volta em 45 s")
	ok(caixa["visor"].text == "45 s" and not caixa["recheio"].visible, "visor conta os segundos e o armário fica vazio")
	await create_timer(0.6).timeout
	ok(is_equal_approx(caixa["movel"].scale.y, 1.0), "porta de enrolar desceu")
	at.municao[k]["reserva"] = 0
	ok(not loja.usar(caixa), "posto fechado não dá munição")
	caixa["t"] = 0.01
	for f in 5: await process_frame
	ok(caixa["pronto"] and caixa["visor"].text == "PRONTO" and caixa["recheio"].visible, "posto voltou cheio")
	ok(loja.usar(caixa), "e dá munição de novo")

	# munição na parede: metade do preço
	at.municao[k]["reserva"] = 0
	prog.dar_pontos(1000)
	var antes := prog.pontos
	ok(loja.usar(posto) and prog.pontos == antes - 500, "munição da parede pela metade (500)")

	# vida: barra, regeneração só até 60 e kit médico
	ok(h.get_node_or_null("../Hud/Vida") != null or main.get_node("Hud").find_child("Vida", false, false) != null, "barra de vida no HUD")
	h.ferir_jogador(70.0, null)
	ok(is_equal_approx(h.vida_jogador, 30.0), "levou 70 de dano")
	await create_timer(Horda.REGEN_ESPERA + 3.5).timeout
	ok(h.vida_jogador > 30.0 and h.vida_jogador <= Horda.REGEN_ATE + 0.01, "vida volta sozinha até no máximo 60 (%.1f)" % h.vida_jogador)
	var kit: Dictionary = kits[0]
	var v0 := h.vida_jogador
	ok(loja.usar(kit), "usou o posto de cura")
	ok(h.vida_jogador > v0 + 30.0, "posto curou (%.0f -> %.0f)" % [v0, h.vida_jogador])
	ok(not loja.usar(kit), "posto usado não cura de novo")
	await create_timer(0.6).timeout  # primeiro esvazia
	kit["t"] = Loja.VOLTA_MEDICO * 0.5
	for f in 3: await process_frame
	ok(absf(kit["movel"].scale.y - 0.5) < 0.03, "tubos enchem aos poucos (%.2f)" % kit["movel"].scale.y)
	h.vida_jogador = 100.0
	kit["t"] = 0.01
	for f in 5: await process_frame
	ok(kit["pronto"] and not loja.usar(kit), "posto voltou e com vida cheia não é gasto")

	# ondas e preços
	ok(is_equal_approx(Horda.vida_onda(1), 100.0) and is_equal_approx(Horda.vida_onda(8), 240.0), "vida da onda 1 = 100, onda 8 = 240")
	ok(Horda.vida_onda(15) < 400.0, "onda 15 ainda abaixo de 400 (%.0f)" % Horda.vida_onda(15))
	var precos := {}
	for p in prog.portas:
		precos[p["area"]] = p["preco"]
	ok(precos.get("Recepção", 0) < precos.get("1º andar", 0) and precos.get("1º andar", 0) < precos.get("Térreo", 0),
		"portas cada vez mais caras %s" % [precos])
	ok(precos.get("Térreo", 0) >= 4000, "última porta cara (%d)" % precos.get("Térreo", 0))

	# sair e voltar não quebra (rascunhos voltam no Montador)
	main._sair_do_teste()
	await process_frame
	# (só as do andar que o Montador mostra; as de cima ficam cortadas de propósito)
	var visiveis := 0
	var esperadas := 0
	for i in main.construtor.pecas.size():
		var d: Dictionary = main.construtor.pecas[i]
		if d["id"] in Loja.IDS_ITENS and main.construtor._visivel_no_editor(d):
			esperadas += 1
			if main.construtor._nos[i].visible:
				visiveis += 1
	ok(esperadas > 0 and visiveis == esperadas, "os postos voltam a aparecer no Montador (%d de %d)" % [visiveis, esperadas])
	print("TESTE LOJA: ", "PASSOU" if falhas == 0 else "FALHOU (%d)" % falhas)
	quit(1 if falhas > 0 else 0)
