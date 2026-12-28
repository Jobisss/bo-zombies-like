extends SceneTree
## 2º turbo, ataque especial de cada arma, limite de 5 armas e cone da EscoPTa.
## godot --headless --path . --fixed-fps 60 -s tests/teste_segundo_turbo.gd

var _erros := 0


func _confere(ok: bool, msg: String) -> void:
	print("  ok  " if ok else "  FALHOU  ", msg)
	if not ok:
		_erros += 1


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame


func _peca(id: String, x: float, z: float) -> Dictionary:
	return {"id": id, "x": x, "y": 0.0, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}


var main: Node
var h: Horda
var a: Atirador
var j: Jogador


func _zumbi(pos: Vector3, vida := 100000.0) -> Zumbi:
	var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, pos, PI)
	z.global_position = pos
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.vida = vida
	z.set_physics_process(false)
	return z


func _limpar() -> void:
	for z in h.vivos.duplicate():
		z.queue_free()
	h.vivos.clear()
	a.especiais.limpar()
	a.limpar_carimbos()
	await _quadros(3)


func _tecla_g() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_G
	ev.pressed = true
	root.push_input(ev)


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas := [_peca("spawn_jogador", 0, 0), _peca("ponto_nascimento", 8, 8)]
	for x in range(-7, 8):
		for z in range(-11, 6):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(6)
	h = main.horda
	h.ligada = false
	h.vida_jogador = 1e9
	a = main.atirador
	j = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 0)
	j.olhar_para(Vector3(0, 1.4, -10))
	await _turbos()
	await _loja()
	await _especiais()
	await _mecanicas()
	await _limite()
	await _cone()
	for som in a._sons:
		som.stop()
	var fim := Time.get_ticks_msec() + 160
	while Time.get_ticks_msec() < fim:
		await process_frame
	main.queue_free()
	await _quadros(3)
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)


func _turbos() -> void:
	for arma: Dictionary in a.armas:
		var b := arma.duplicate()
		var id: String = b["id"]
		_confere(Turbo.MELHORIAS.has(id) and EspeciaisArmas.FICHAS.has(id), "%s tem melhoria própria e especial" % id)
		Turbo.subir(b)
		var um := b.duplicate()
		_confere(is_equal_approx(b["dano"], arma["dano"] * Turbo.vezes_dano(id, 0)) and not a.especiais.tem(b), "%s: 1º turbo aumenta o dano, sem especial" % id)
		_confere(Turbo.subir(b) and is_equal_approx(b["dano"], um["dano"] * Turbo.vezes_dano(id, 1)) and a.especiais.tem(b)
			and b["nome"] == arma["nome"] + " Turbo 2" and not Turbo.subir(b), "%s: 2º multiplica por %s e para por aí" % [id, Turbo.vezes_dano(id, 1)])
	_confere(a.indice_de("grampeador") < 0, "o Grampeador saiu do jogo")


func _loja() -> void:
	var pk: Perks = main.find_children("*", "Perks", true, false)[0]
	a.trocar_para(a.indice_de("pistola"))
	_confere(pk._preco_de({"tipo": "pap", "preco": 5000}) == 5000, "1º turbo custa o preço da máquina")
	pk.turbinar()
	_confere(pk._preco_de({"tipo": "pap", "preco": 5000}) == 25000 and pk._preco_de({"tipo": "cafe", "preco": 2500}) == 2500, "2º turbo custa 25000; o resto não muda")
	pk.turbinar()
	_confere(not pk.turbinar(), "não passa do 2º")


func _especiais() -> void:
	for i in a.armas.size():
		a.possui[i] = true
		while Turbo.subir(a.armas[i]):
			pass
		a.municao[i] = {"pente": int(a.armas[i]["pente"]), "reserva": int(a.armas[i]["reserva"])}
	# sem ninguém: os que precisam de alvo não gastam a espera
	a.trocar_para(a.indice_de("pingpong"))
	await _quadros(40)
	_tecla_g()
	_confere(not a.especiais.esperas.has("pingpong"), "sem alvo, a espera não é gasta")
	for i in a.armas.size():
		var id: String = a.armas[i]["id"]
		await _limpar()
		a.trocar_para(i)
		await _quadros(45)
		var lista := [_zumbi(Vector3(-0.6, 0.05, -3.2)), _zumbi(Vector3(0.7, 0.05, -4.2)), _zumbi(Vector3(0, 0.05, -5.6))]
		var chefe := _zumbi(Vector3(1.6, 0.05, -4.6))
		var no := Node.new()
		no.name = "Chefe"
		chefe.add_child(no)
		if id == "biatrix":
			j.olhar_para(lista[1].centro())  # o redemoinho abre onde a mira bate
		await _quadros(3)
		_tecla_g()
		var gastou: bool = a.especiais.esperas.has(id)
		var maior := [0.0, 0.0]
		var pente := a.pente()
		if id == "lutogun":  # ninguém atira: quem fere são os espíritos
			var nomes: Array = a.nomes_lutogun(EspeciaisArmas.ESPIRITOS)
			_confere(nomes.size() == EspeciaisArmas.ESPIRITOS and nomes.all(func(n: String) -> bool: return nomes.count(n) == 1),
				"LutoGun: cada espírito tem um nome (%s)" % ", ".join(nomes))
		elif id in ["smg", "escopta", "pistola", "lanca_chamas"]:
			a._cooldown = 0.0
			j.olhar_para(lista[0].centro())
			a._disparar()
			if id == "lanca_chamas":  # o jato fere a cada dois décimos
				j.olhar_para(lista[2].centro())
				a._cooldown = 0.0
				a._disparar()
			if id == "pistola":
				var com_febre := _bater_fixo(lista[1])
				a.especiais.modo_t = 0.0
				_confere(is_equal_approx(com_febre, _bater_fixo(lista[1]) * 1.5), "Febre do Ouro: dano x1,5 (%.1f)" % com_febre)
			else:
				_confere(a.pente() == pente, "%s: o especial não gasta bala" % id)
			if id == "escopta":
				_confere(lista[0].empurrao.length() > 3.0 and chefe.empurrao.length() < 0.1, "Tambor Sem Fim empurra a criatura, não o chefe")
		for q in 160:
			if id == "fibra_laser":  # a mira varre a horda de um lado para o outro
				var lado := sin(q * 0.05) * 6.0
				j.olhar_para(Vector3(lado, 1.0, j.global_position.z - 5.0))
			for z in [lista[1], chefe]:
				var k := int(z == chefe)
				maior[k] = maxf(maior[k], z._atordoado)
			await physics_frame
		j.olhar_para(Vector3(0, 1.4, -10))
		var feridos := 0
		for z in lista:
			if not is_instance_valid(z) or z.vida < 100000.0:
				feridos += 1
		var dano: float = 100000.0 - (lista[1].vida if is_instance_valid(lista[1]) else 0.0)
		var no_chefe: float = 100000.0 - chefe.vida
		_confere(gastou and feridos >= (0 if id in ["chicote_rede", "latencia_zero"] else 1 if id in ["smg", "escopta", "pistola"] else 3), "%s: %s feriu %d de 3 (dano %.0f, chefe %.0f, preso %.1f s)" % [id, a.especiais.ficha(id)["nome"], feridos, dano, no_chefe, maior[0]])
		if id == "latencia_zero":
			_confere(a.especiais.ativo(id), "Latência Zero: o Sinal Total fica ligado")
		_tecla_g()
		_confere(float(a.especiais.esperas[id]) < float(a.especiais.ficha(id)["espera"]) - 1.0, "%s: não repete antes da espera" % id)
	await _limpar()
	a.trocar_para(a.indice_de("lutogun"))
	await _quadros(45)
	a.especiais.esperas.clear()
	a.especiais.usar()
	h.caiu.emit()
	_confere(not a.especiais.ativo("lutogun"), "cair encerra o especial")


## Atira na criatura com a arma do 2º turbo e devolve o que sobrou de vida de cada uma, em dano.
func _acertar(id: String, posicoes: Array, vidas: Array = []) -> Array:
	await _limpar()
	a.especiais.esperas.clear()
	a.trocar_para(a.indice_de(id))
	await _quadros(45)
	var lista := []
	for k in posicoes.size():
		lista.append(_zumbi(posicoes[k], vidas[k] if k < vidas.size() else 100000.0))
	await _quadros(3)
	j.olhar_para(lista[0].centro() + Vector3.UP * 0.1)
	a._cooldown = 0.0
	a.bloom = 0.0
	a.recarregando = false
	a.municao[a.indice]["pente"] = maxi(a.pente(), 1)
	return lista


func _feriu(z: Variant) -> float:
	return 100000.0 - z.vida if is_instance_valid(z) else 0.0


func _moedas_no_ar() -> int:
	var n := 0
	for m: Moedas in root.find_children("*", "Moedas", true, false):
		for t in m._resta:
			n += int(t > 0.0)
	return n


## Tiro de pistola certeiro no tronco, sem a dispersão (que ora pega a cabeça, ora o braço).
func _bater_fixo(z: Zumbi) -> float:
	var antes := z.vida
	var alvos := {}
	Atirador._somar_alvo(alvos, z, "tronco", a.arma()["dano"], z.centro(), Vector3.FORWARD)
	a._aplicar_alvos(alvos, j.camera.global_position, 0.0, "pistola")
	return antes - z.vida


func _mecanicas() -> void:
	var g: Array = await _acertar("lutogun", [Vector3(0, 0.05, -4), Vector3(3, 0.05, -5)], [1.0])
	# ela espalha bala de propósito: um tiro sozinho pode passar do lado
	var tiros := 0
	while tiros < 8 and is_instance_valid(g[0]) and not g[0].morto:
		a._disparar()
		tiros += 1
		await _quadros(2)
	await _quadros(50)
	_confere(_feriu(g[1]) > 0.0, "LutoGun: a alma acerta outra criatura (%.0f, em %d tiros)" % [_feriu(g[1]), tiros])

	g = await _acertar("biatrix", [Vector3(0, 0.05, -6), Vector3(3.5, 0.05, -6)])
	var canhao := a._turbinada as ModeloBiatrixTurbo
	var tinha := canhao._cheia
	a._disparar()
	await _quadros(2)
	_confere(tinha > 0.9 and canhao._cheia < 0.1 and canhao._coice > 0.5, "BIATRIX: a bola sai da câmara e as garras saltam")
	_confere(root.find_children("*", "BuracoNegro", true, false).size() == 1, "BIATRIX: o tiro abre um buraco negro")
	await _quadros(10)
	var puxou: float = -g[1].empurrao.x
	var roda: float = absf(g[1].empurrao.z)
	var cedo := _feriu(g[1])
	await _quadros(60)
	_confere(puxou > 2.0 and _feriu(g[0]) > 400.0, "BIATRIX: suga (%.1f) e explode depois (%.0f)" % [puxou, _feriu(g[0])])
	_confere(roda > 0.5 and cedo == 0.0, "BIATRIX: quem é sugado entra em caracol (%.1f) e só leva dano no estouro" % roda)
	await _quadros(30)
	_confere(root.find_children("*", "BuracoNegro", true, false).is_empty(), "BIATRIX: o buraco negro some no fim")
	a.especiais.esperas.clear()
	a.especiais.usar()
	await _quadros(25)
	_confere(canhao._febre_agora > 0.5 and canhao._nucleo.visible, "BIATRIX: a câmara dispara no Buraco Verde")
	var antes_g := _feriu(g[0])
	await create_timer(4.6).timeout
	var no_meio := _feriu(g[0]) - antes_g
	_confere(root.find_children("*", "BuracoNegro", true, false).size() == 1 and no_meio < a.arma()["dano"], "BIATRIX: o Buraco Verde segue aberto aos 5 s, ferindo pouco (%.0f)" % no_meio)
	await create_timer(2.4).timeout
	var total_g := _feriu(g[0]) - antes_g
	_confere(root.find_children("*", "BuracoNegro", true, false).is_empty() and total_g > no_meio and total_g < a.arma()["dano"] * 1.6, "BIATRIX: depois estoura e some (%.0f, arma %.0f)" % [total_g, a.arma()["dano"]])

	g = await _acertar("pingpong", [Vector3(0, 0.05, -4), Vector3(3, 0.05, -4)])
	var dupla := a._turbinada as ModeloPingpongTurbo
	_confere(dupla != null and a._pp[0] == dupla.pistolas[0] and a._pp[1] == dupla.pistolas[1], "Ping & Pong: as duas pistolas de raio estão nas mãos")
	var mao := a.mao_da_vez()
	a._disparar()
	_confere(dupla._coice[mao] == 1.0 and dupla._coice[1 - mao] == 0.0, "Ping & Pong: só a pistola da vez dá coice")
	await _quadros(1)
	var descargas: RaioSaltador = a._fx._descargas
	_confere(descargas != null and descargas.visible and dupla._carga[mao] < 0.5, "Ping & Pong: o raio está no ar e o núcleo descarregou")
	await _quadros(24)
	_confere(is_equal_approx(_feriu(g[1]), a.arma()["dano"] * 0.6), "Ping & Pong: o raio salta para outra criatura (%.0f)" % _feriu(g[1]))
	_confere(dupla._carga[mao] == 1.0, "Ping & Pong: o núcleo encheu de novo")
	a.especiais.esperas.clear()
	var antes_p := _feriu(g[0]) + _feriu(g[1])
	a.especiais.usar()
	await create_timer(1.2).timeout
	_confere(dupla._febre_agora > 0.5 and dupla._mats[1].get_shader_parameter("febre") > 0.5, "Partida Relâmpago: as duas pistolas acendem")
	await create_timer(2.2).timeout
	var total_p := _feriu(g[0]) + _feriu(g[1]) - antes_p
	_confere(is_equal_approx(total_p, a.arma()["dano"] * 4.0 * 14.0), "Partida Relâmpago: 14 raios (%.0f)" % total_p)
	await create_timer(1.2).timeout
	_confere(dupla._febre_agora < 0.001, "Partida Relâmpago: as pistolas apagam no fim")
	_confere(not descargas.visible and not descargas.is_processing(), "Ping & Pong: o raio some e para de gastar")

	g = await _acertar("mouse_bumerangue", [Vector3(0, 0.05, -4), Vector3(5, 0.05, 3)])
	a._disparar()
	for k in 90:
		await physics_frame
		if _feriu(g[0]) > 0.0:
			break
	var tela := SelecaoMouse.de(a)
	_confere(tela.visible and tela._presas.has(g[0]) and not tela._presas.has(g[1]), "Mouse: a caixa de seleção fica só em quem foi acertado")
	_confere(a._mouse_vista() is ModeloMouseTurbo and a._voo_mouse._modelo() is ModeloMouseTurbo, "Mouse: é o rato na mão e no ar")
	_confere(not a._mouse_vista()._laco.visible and not a._voo_mouse._modelo()._laco.visible, "Mouse: um rabo só, sem o de enfeite")
	await _quadros(60)
	a.trocar_para(a.indice_de("pistola"))
	await _quadros(45)
	var antes := _feriu(g[0])
	var normal := _bater_fixo(g[1])
	var marcada := _bater_fixo(g[0])
	_confere(antes > 0.0 and normal > 0.0 and is_equal_approx(marcada, normal * 1.4), "Mouse: a selecionada sofre 40%% a mais da pistola (%.1f, normal %.1f)" % [marcada, normal])

	a.trocar_para(a.indice_de("mouse_bumerangue"))
	await _quadros(45)
	var fraca := _zumbi(Vector3(0.8, 0.05, -5), 5.0)
	a.especiais.esperas.clear()
	antes = _feriu(g[0])
	a.especiais.usar()
	await _quadros(30)
	_confere(_feriu(g[0]) == antes and tela._presas.has(fraca), "Selecionar Tudo: a janela pergunta antes de ferir")
	await _quadros(30)
	_confere(_feriu(g[0]) > antes and is_instance_valid(fraca) and fraca.morto and not fraca.visible, "Selecionar Tudo: quem morre some, excluído")
	_confere(not tela._presas.has(fraca), "Selecionar Tudo: a caixa solta quem morreu")
	await _quadros(320)
	_confere(not tela.visible and not tela.is_processing() and tela._livres.size() == SelecaoMouse.CAIXAS, "Mouse: os efeitos param de gastar no fim")
	a.trocar_para(a.indice_de("pistola"))
	await _quadros(45)

	_bater_fixo(g[1])
	_confere(_moedas_no_ar() == 0, "Pistola RD: acertar sem matar não solta moeda")
	for arma: String in VisualTurbo.MODELOS:
		var novo := VisualTurbo.modelo_novo(arma)
		_confere(ResourceLoader.exists("%s/%s.res" % [ModeloTurbo.PASTA, novo.name]), "%s: o modelo do 2º turbo já vem montado" % arma)
		novo.free()
	g[1].vida = 1.0
	_bater_fixo(g[1])
	_confere(g[1].morto and _moedas_no_ar() == Moedas.POR_MORTE, "Pistola RD de ouro: a morte solta %d moedinhas" % _moedas_no_ar())
	await create_timer(Moedas.DURACAO + 0.4).timeout
	_confere(_moedas_no_ar() == 0, "Pistola RD de ouro: as moedinhas somem")

	g = await _acertar("chicote_rede", [Vector3(0, 0.05, -4), Vector3(2, 0.05, -5), Vector3(-2, 0.05, -5)])
	a._disparar()
	await _quadros(60)
	_confere(a.equipe_chicote().size() == 3, "Chicote: o cabo pluga 3 de uma vez (%d)" % a.equipe_chicote().size())

	g = await _acertar("latencia_zero", [Vector3(0, 0.05, -4)])
	a._disparar()
	await _quadros(35)
	_confere(_feriu(g[0]) > 0.0 and a._raio_x.quantos() > 0, "Latência Zero: acerta e mostra a criatura no raio X (%.0f)" % _feriu(g[0]))

	g = await _acertar("fibra_laser", [Vector3(0, 0.05, -4), Vector3(2, 0.05, -5), Vector3(-2, 0.05, -5)])
	for k in 20:  # o botão do mouse não prende sem janela: aponta o feixe direto
		a._apontar_fibra(0.05)
		await _quadros(1)
	a._parar_fibra()
	_confere(_feriu(g[1]) > 0.0 and _feriu(g[2]) > 0.0 and _feriu(g[1]) < _feriu(g[0]), "Fibra Laser: o feixe se divide (%.0f, %.0f, %.0f)" % [_feriu(g[0]), _feriu(g[1]), _feriu(g[2])])

	g = await _acertar("teclado_mecanico", [Vector3(0, 0.05, -1.6), Vector3(1, 0.05, -8)])
	a._disparar()
	await _quadros(70)
	_confere(_feriu(g[1]) > 0.0, "Teclado: a tecla voa até quem está longe (%.0f)" % _feriu(g[1]))

	g = await _acertar("carimbo_demitido", [Vector3(0, 0.05, -1.6), Vector3(2.5, 0.05, -2.2)])
	a._disparar()
	await _quadros(300)
	var alvo_dano := _feriu(g[1])
	_confere(alvo_dano > a.arma()["dano"] * 1.2, "Carimbo: quem sobra da explosão também é demitido (%.0f)" % alvo_dano)

	h.vida_jogador = 50.0
	g = await _acertar("katana", [Vector3(0, 0.05, -1.7), Vector3(0.6, 0.05, -1.8)])
	h.vida_jogador = 50.0
	h._t_dano = 0.0
	var vampira := a._turbinada as ModeloKatanaTurbo
	var vazia := vampira._medidor
	a.golpe_katana(false)
	await _quadros(30)
	_confere(vampira._medidor > vazia, "Katana: o canal da lâmina enche com o combo (%.2f, era %.2f)" % [vampira._medidor, vazia])
	_confere(root.find_children("*", "GotasSangue", true, false).size() == 1, "Katana: o sangue de quem foi cortado voa para a lâmina")
	var golpe := h.vida_jogador - 50.0
	h.vida_jogador = 50.0
	h._t_dano = 0.0
	a._cooldown = 0.0
	a.especiais.usar()
	await _quadros(50)
	_confere(vampira._febre_agora > 0.5, "Katana: as asas abrem na Onda de Fibra")
	var onda := h.vida_jogador - 50.0
	_confere(golpe >= 3.0 and golpe <= 12.0 and onda > golpe, "Katana devolve vida: corte %.0f, onda %.0f" % [golpe, onda])

	# em fila, 1,6 m um do outro: a xícara só alcança o primeiro par, o resto cai no strike
	g = await _acertar("cafeteira", [Vector3(0, 0.05, -4), Vector3(0, 0.05, -5.6), Vector3(0, 0.05, -7.2), Vector3(0, 0.05, -8.8), Vector3(5, 0.05, -4)])
	var strikes := [0]
	a._efeito_cafe.strike.connect(func(n: int, _onde: Vector3) -> void: strikes[0] = n)
	a._disparar()
	await _quadros(75)
	_confere(g.slice(0, 4).all(func(z: Zumbi) -> bool: return z.caido()) and not g[4].caido() and _feriu(g[3]) > 0.0,
		"Xícara: quem cai derruba o vizinho")
	await _quadros(60)
	_confere(strikes[0] == 4, "Xícara: STRIKE x%d" % strikes[0])
	g = await _acertar("cafeteira", [Vector3(0, 0.05, -4), Vector3(1.5, 0.05, -9), Vector3(5, 0.05, -5)])
	a.especiais.usar()
	await _quadros(100)
	_confere(g[0].caido() and g[1].caido() and not g[2].caido() and _feriu(g[1]) > 0.0 and _feriu(g[2]) == 0.0,
		"Onda de Café: leva e derruba quem está no caminho")
	h.vida_jogador = 1e9

	var rd: Dictionary = a.armas[a.indice_de("pistola")]
	g = await _acertar("pistola", [Vector3(0, 0.05, -4)])
	a.municao[a.indice]["pente"] = 9
	var esperas := []
	for k in 6:
		a._disparar()
		esperas.append(a._cooldown)
		if k == 2:
			_confere(a._rajada == 0, "Pistola RD: a rajada fecha em 3 tiros")
	_confere(rd["modo"] == "auto" and is_equal_approx(esperas[0], Atirador.RAJADA_PASSO) and is_equal_approx(esperas[1], esperas[0])
		and esperas[2] > esperas[0] * 2.0 and is_equal_approx(esperas[3], esperas[0]) and is_equal_approx(esperas[5], esperas[2]),
		"Pistola RD: segurando atira de 3 em 3 (%.3f, %.3f, pausa %.3f)" % [esperas[0], esperas[1], esperas[2]])

	g = await _acertar("pistola", [Vector3(0, 0.05, -4)], [1.0])
	var pontos: int = main.progressao.pontos
	a._disparar()
	await _quadros(5)
	_confere(main.progressao.pontos - pontos == 500, "Pistola dourada: 500 pontos por morte (%d)" % (main.progressao.pontos - pontos))

	var esc: Dictionary = a.armas[a.indice_de("escopta")]
	_confere(esc["modo"] == "auto" and esc["rpm"] >= 200 and esc["pente"] == 30 and esc["dano"] < esc["sem_turbo"]["dano"] * 2.0, "EscoPTa: automática, 30 no tambor")
	await _limpar()
	a.trocar_para(a.indice_de("escopta"))
	await _quadros(45)
	a.municao[a.indice] = {"pente": 0, "reserva": 100}
	a.recarregar()
	await _quadros(200)
	_confere(a.pente() == 30, "EscoPTa: troca o tambor inteiro de uma vez (%d)" % a.pente())
	# megafone: o tambor gira um dente por tiro, a corneta estica e o grito some sozinho
	var mega := a._turbinada as ModeloEscoptaTurbo
	_confere(mega != null, "EscoPTa: modelo próprio na mão")
	await _quadros(30)
	var dente := mega._dente
	var em_pe := mega._corneta.scale.x
	a._disparar()
	var abriu := 0.0
	for i in 12:
		await _quadros(1)
		abriu = maxf(abriu, mega._corneta.scale.x)
	_confere(is_equal_approx(mega._dente - dente, 0.2) and abriu > em_pe + 0.05, "EscoPTa: tambor anda um dente (%.2f) e a corneta abre (%.2f)" % [mega._dente - dente, abriu])
	var grito: GritoEstrela = a._fx._grito
	_confere(grito != null and grito.visible, "EscoPTa: o tiro solta o grito em estrela")
	await create_timer(1.3).timeout
	_confere(not grito.visible and not grito.is_processing(), "EscoPTa: o grito some e para de gastar")


func _limite() -> void:
	a.comecar_sobrevivencia()
	var ids := ["smg", "lutogun", "escopta", "katana"]
	for id in ids:
		a.dar_arma(a.indice_de(id))
	_confere(a.donas().size() == 5, "cabem 5 armas com a pistola")
	var sexta := a.indice_de("lanca_chamas")
	_confere(a.arma_que_sai(sexta) == a.indice_de("katana") and "no lugar de" in a.texto_da_troca(sexta), "a 6ª avisa que troca a da mão:" + a.texto_da_troca(sexta))
	a.dar_arma(sexta)
	_confere(a.donas().size() == 5 and not a.possui[a.indice_de("katana")] and a.possui[sexta], "a da mão saiu e entrou a nova")
	a.trocar_para(a.indice_de("pistola"))
	a.dar_arma(a.indice_de("pingpong"))
	_confere(a.donas().size() == 5 and a.possui[a.indice_de("pistola")] and not a.possui[sexta], "com a pistola na mão sai a última usada; a pistola fica")
	a.dar_drone()
	_confere(a.donas().size() == 5 and a.tem_drone, "o drone não ocupa lugar")


func _cone() -> void:
	var esc := a.indice_de("escopta")
	a.armas[esc] = (a.armas[esc]["sem_turbo"] as Dictionary).duplicate() if a.armas[esc].has("sem_turbo") else a.armas[esc]
	a.possui[esc] = true
	a.trocar_para(esc)
	for dist in [2.0, 4.0, 7.0, 12.0]:
		await _limpar()
		var linha: Array = []
		for k in range(-3, 4):
			linha.append(_zumbi(Vector3(k * 0.75, 0.05, -dist)))
		await _quadros(30)
		var no_meio := 0.0
		var pegos := 0
		for t in 20:
			for z in linha:
				z.vida = 100000.0
			a._cooldown = 0.0
			a.bloom = 0.0
			a.recarregando = false
			j.recuo = Vector2.ZERO
			j.olhar_para(Vector3(0, 1.2, -dist))
			await _quadros(1)
			a.municao[esc]["pente"] = 2
			a._disparar()
			no_meio += (100000.0 - linha[3].vida) / 20.0
			for z in linha:
				pegos += int(z.vida < 100000.0)
			await _quadros(2)
		var bom := no_meio > 400.0 if dist < 3.0 else pegos / 20.0 >= 2.0
		_confere(bom, "EscoPTa a %d m: dano no do meio %.0f, criaturas atingidas por tiro %.1f" % [dist, no_meio, pegos / 20.0])
