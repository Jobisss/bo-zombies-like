extends SceneTree
## Etapa 2 do térreo expandido: passos em ordem, portões da história, energia, chefes, perks,
## Pack-a-Punch e fuga pelo elevador.
## godot --headless --path . -s tests/teste_missao.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _usar(main: Node, n: int) -> void:
	var m: Missao = main.missao
	var cn: Cenas = main.cenas
	cn.tocar("terreo_%d" % n, false, true)
	# fecha o diálogo (como se o jogador apertasse até o fim)
	for k in 40:
		await process_frame
		if cn.dialogo.ativo:
			cn.dialogo.acabou.emit("")
			break
	for k in 5:
		await process_frame


func _esperar_real(seg: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(seg * 1000.0):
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
	var m: Missao = main.missao
	var pr: Progressao = main.progressao
	var h: Horda = main.horda
	var pk: Perks = main.perks
	var at: Atirador = main.atirador
	h.ligada = false
	_checar(m != null and m.ativa, "missão ligada no térreo expandido")
	_checar(m.passo == 1, "começa no passo 1")
	_checar(not m.energia and is_equal_approx(m.brilho, Missao.BRILHO_SEM_ENERGIA), "sem energia no começo (luz fraca)")
	_checar(not m._alvos[1].get("oculto", false) and m._alvos[2].get("oculto", false), "só o passo atual aparece")
	_checar(m._alvos[1].get("oculto", false) == false, "passo 1 já no começo")
	h.onda = 1
	m._ir_para(2)
	_checar(m._alvos[2].get("oculto", false) and m.objetivo.begins_with("Sobreviva até a onda"), "passo 2 trancado antes da onda mínima (%s)" % m.objetivo)
	h.onda = 99
	m._ir_para(1)
	_checar(m._portoes.size() == 5, "5 portões da história (%d)" % m._portoes.size())
	var portao_patio := pr.porta_entre("Galpão", "Pátio")
	_checar(portao_patio.get("missao", false), "portão Galpão > Pátio é da história")
	pr.dar_pontos(100000)
	_checar(not pr.comprar(portao_patio), "portão da história não se compra")
	pr.liberar("Galpão")
	_checar(not portao_patio["aberta"], "liberar o Galpão não abre o portão da história")
	var atalho_patio := pr.porta_entre("Recepção", "Pátio")
	_checar(atalho_patio.get("missao", false) and not pr.comprar(atalho_patio), "Recepção > Pátio trancada antes do Encarregado")
	_checar(not pr.liberadas.has("Pátio"), "Pátio continua fechado antes do passo 5")
	var luz_ok := false
	for i in main.construtor.pecas.size():
		var d: Dictionary = main.construtor.pecas[i]
		if d["id"] == "lampada_porta_salao" and absf(float(d["x"]) - 39.88) < 0.1:
			for mi in main.construtor._nos[i].find_children("*", "MeshInstance3D", true, false):
				if mi.has_meta("tela") and mi.visible and mi.material_override == Catalogo.material(Progressao.COR_LUZ_ABERTA, true):
					luz_ok = true
	_checar(luz_ok, "luz da porta do Galpão fica ciano ao abrir")
	# perks sem energia
	_checar(pk.postos.size() == 6, "4 vantagens + Retransmissor + armário do fusível no mapa (%d)" % pk.postos.size())
	var cafe: Dictionary = {}
	var armario: Dictionary = {}
	for p in pk.postos:
		if p["nome"] == "Café Coado": cafe = p
		if p["tipo"] == "fusivel": armario = p
	var fibra: Dictionary = {}
	var pap: Dictionary = {}
	for p in pk.postos:
		if p["nome"] == "Fibra Blindada": fibra = p
		if p["tipo"] == "pap": pap = p
	_checar(not pk.usar(fibra), "sem energia não compra vantagem")
	# passos 1..4
	var portao_estudio := pr.porta_entre("Início", "Estúdio")
	_checar(portao_estudio.get("missao", false) and not portao_estudio["aberta"], "porta do Estúdio é da história e começa fechada")
	_checar(not pr.comprar(portao_estudio), "porta do Estúdio não se compra")
	_checar(pk.estado_retransmissor() == 0, "Retransmissor apagado antes do passo 3")
	_checar(m._luzes_noc.size() >= 10 and m.luzes_noc_acesas() == 0, "luminárias do NOC apagadas sem energia (%d)" % m._luzes_noc.size())
	for n in [1, 2, 3]:
		await _usar(main, n)
		_checar(m.passo == n + 1, "passo %d feito, vai para %d" % [n, n + 1])
		if n == 2:
			_checar(portao_estudio["aberta"], "ler o registro (passo 2) abre a porta do Estúdio")
		if n == 3:
			_checar(pk.estado_retransmissor() == 1, "Retransmissor sintonizado sem energia fica âmbar")
	await _usar(main, 4)
	_checar(m.energia, "gerador liga a energia")
	_checar(pk.estado_retransmissor() == 2, "com energia o Retransmissor fica pronto")
	var t_luz := Time.get_ticks_msec()
	while m.luzes_noc_acesas() < m._luzes_noc.size() and Time.get_ticks_msec() - t_luz < 8000:
		await process_frame
	_checar(m.luzes_noc_acesas() == m._luzes_noc.size(), "luminárias do NOC acendem em sequência")
	_checar(m.fase == "defesa" and m.contagem > 0.0, "defesa do gerador começa")
	_checar(m._alvos[5].get("oculto", false), "passo 5 travado durante a defesa")
	# vantagens com energia; o Café Coado da Copa ainda precisa do fusível
	_checar(not pk.pronto(cafe) and not pk.usar(cafe), "Café Coado sem fusível não liga")
	_checar(pk.usar(armario) and pk.fusivel, "colocar o fusível no armário da Copa")
	_checar(not pk.usar(armario), "o fusível só entra uma vez")
	_checar(pk.pronto(cafe), "com energia e fusível o Café Coado fica pronto")
	var vida_antes := h.vida_max
	_checar(pk.usar(fibra) and h.vida_max == vida_antes, "a vantagem só vale depois de usar o item")
	await _instalar(pk)
	_checar(pk.tem.has("Fibra Blindada") and h.vida_max == Perks.VIDA_FIBRA and vida_antes == Horda.VIDA_JOGADOR, "Fibra Blindada sobe a vida máxima")
	_checar(not pk.usar(fibra), "não compra a mesma vantagem duas vezes")
	for p in pk.postos:
		if p["tipo"] == "perk" and p != fibra:
			pk.usar(p)
			await _instalar(pk)
	_checar(at.mult_recarga == 0.5 and at.mult_cadencia > 1.0 and main.jogador.bonus_vel > 1.0, "Café, Ping Baixo e Banda Larga ligados")
	var dano_antes := float(at.arma()["dano"])
	var nome_antes := String(at.arma()["nome"])
	_checar(pk.usar(pap) and is_equal_approx(float(at.arma()["dano"]), dano_antes * 2.0), "Retransmissor dobra o dano da arma")
	_checar(String(at.arma()["nome"]) == nome_antes + " Turbo", "arma turbinada muda de nome")
	main.progressao.pontos = Turbo.PRECO_2 - 1
	_checar(not pk.usar(pap), "o 2º turbo custa %d" % Turbo.PRECO_2)
	main.progressao.pontos = Turbo.PRECO_2
	_checar(pk.usar(pap) and main.progressao.pontos == 0 and is_equal_approx(float(at.arma()["dano"]), dano_antes * 3.0)
		and at.especiais.tem(at.arma()), "2º turbo dá mais x1,5 e libera o especial")
	main.progressao.pontos = 90000
	_checar(not pk.usar(pap), "não passa do 2º turbo")
	h.ligada = true
	h._cair()
	_checar(pk.tem.is_empty() and h.vida_max == Horda.VIDA_JOGADOR and at.mult_recarga == 1.0, "quem cai perde as vantagens")
	h._caido = 0.0
	h._levantar()
	h.ligada = false
	# fim da defesa: Encarregado
	m.contagem = 0.01
	for k in 3:
		await process_frame
	_checar(m.fase == "encarregado" and is_instance_valid(m._chefe), "Encarregado aparece depois da defesa")
	_checar(m._chefe.vida_max > 500.0, "Encarregado tem vida de chefe (%d)" % m._chefe.vida_max)
	_checar(m._alvos[5].get("oculto", false), "passo 5 travado com o Encarregado vivo")
	m._chefe._nascendo = 0.0
	var ce: Chefes = m._chefe.get_node_or_null("Chefe")
	_checar(ce != null and m._chefe.find_children("Colete", "MeshInstance3D", true, false).size() == 1, "Encarregado com colete laranja (modelo 43)")
	# investida: com o jogador a 8 m, bate o pé e corre
	_checar(not ce.acordado and not m.em_luta, "Encarregado espera no Galpão até o jogador entrar")
	var pos_ant: Vector3 = main.jogador.global_position
	main.jogador.global_position = m._chefe.global_position + Vector3(8, 0, 0)
	for k in 4:
		await process_frame
	_checar(ce.acordado and m.em_luta and h.em_luta, "entrar no Galpão começa a luta (a onda para)")
	_checar(m._barreiras.size() >= 2, "as portas do Galpão fecham na luta (%d)" % m._barreiras.size())
	await _esperar_real(1.3)  # a entrada deixa o tempo lento um instante
	ce._espera = 0.0
	for k in 3:
		await process_frame
	_checar(ce.golpe == "aviso" and m._chefe.ritmo == 0.0, "Encarregado bate o pé antes da investida")
	var t_inv := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_inv < int(Chefes.INVESTIDA_AVISO * 1000.0) + 150:
		await process_frame
	_checar(ce.golpe in ["golpe", "tonto"], "Encarregado faz a investida (%s)" % ce.golpe)
	main.jogador.global_position = pos_ant
	m._chefe.levar_dano(1e9)
	for k in 3:
		await process_frame
	_checar(m.fase == "" and m.onda_cartao == h.onda + 2 and m.rodadas_cartao() == 2, "Encarregado derrotado dá o cartão, que libera 2 ondas depois")
	_checar(m._alvos[5].get("oculto", false) and m.objetivo.contains("2 rodadas"), "o portão ainda não aceita o cartão (%s)" % m.objetivo)
	_checar(not m.em_luta and not h.em_luta and m._barreiras.is_empty(), "vencido: as portas abrem e a onda volta")
	Engine.time_scale = 1.0
	var a5: Dictionary = m._alvos[5]
	_checar(is_instance_valid(m.leitor) and (a5["pos"] as Vector3).distance_to(m.leitor.global_position) < 0.2, "o passo 5 vai para o leitor ao lado do portão")
	var onda_da_luta := h.onda
	h.onda = onda_da_luta + 1
	h.onda_mudou.emit(h.onda)
	_checar(m._alvos[5].get("oculto", false) and m.objetivo.contains("1 rodada") and m.leitor._visor.text == "1", "1 rodada depois: falta 1 no leitor")
	_checar(not portao_patio["aberta"] and atalho_patio.get("missao", false), "enquanto espera, nem o portão nem o atalho do Pátio abrem")
	h.onda = onda_da_luta + 2
	h.onda_mudou.emit(h.onda)
	_checar(not m._alvos[5].get("oculto", false) and m.leitor._visor.text == "OK", "2 rodadas depois o leitor libera")
	await _usar(main, 5)
	_checar(portao_patio["aberta"], "passo 5 abre o portão do Pátio")
	_checar(not atalho_patio.get("missao", false) and not atalho_patio["aberta"], "depois do passo 5 a Recepção > Pátio vira porta paga")
	_checar(pr.comprar(atalho_patio) and atalho_patio["aberta"], "e dá para comprar o atalho")
	var cortina_ok := false
	for i in main.construtor.pecas.size():
		if main.construtor.pecas[i]["id"] == "portao_enrolar_galpao":
			var t_p := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t_p < 2500:
				await process_frame
			for mi in main.construtor._nos[i].find_children("*", "MeshInstance3D", true, false):
				if mi.has_meta("cortina") and mi.scale.y < 0.1 and mi.position.y > 2.8:
					cortina_ok = true
	_checar(cortina_ok, "o portão de enrolar sobe quando o portão abre")
	_checar(not m.modulo_encaixado(), "módulo ainda não encaixado no portão da Arena")
	await _usar(main, 6)
	_checar(m.modulo_encaixado(), "passo 6 encaixa o módulo no portão da Arena (luz verde)")
	_checar(pr.porta_entre("Pátio", "Arena")["aberta"] and pr.porta_entre("Galpão", "Arena")["aberta"], "passo 6 abre a Arena")
	_checar(m._alvos[7].get("oculto", false), "passo 7 travado antes do Nó Fantasma")
	main.jogador.global_position = Vector3(76, 0.1, 22)
	for k in 4:
		await process_frame
	_checar(m.fase == "no_fantasma" and is_instance_valid(m._chefe), "Nó Fantasma acorda quando entra na Arena")
	_checar(m._luzes_antena.size() == 2, "as 2 antenas da Arena acendem depois do módulo")
	m._chefe._nascendo = 0.0
	_checar(m._reles.size() == 2 and m._chefe.escudo, "Nó Fantasma nasce com escudo (2 relés na Arena)")
	var vida_no: float = m._chefe.vida
	m._chefe.levar_dano(100.0)
	_checar(m._chefe.vida == vida_no, "com escudo o Nó Fantasma não leva dano")
	_checar(m.ligar_rele(m._reles[0]) and not m._chefe.escudo, "1 relé ligado: o escudo cai por um tempo")
	_checar(not m.ligar_rele(m._reles[0]), "não liga o mesmo relé duas vezes")
	var cn: Chefes = m._chefe.get_node_or_null("Chefe")
	await _esperar_real(1.3)
	_checar(cn != null and m._chefe.fixo and m._chefe.global_position.distance_to(Vector3(76, 0.45, 27)) < 0.5, "Nó Fantasma (modelo 44) flutua no pedestal")
	cn._espera = 0.0
	var t_pu := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_pu < int((LutaNoFantasma.PREVIA[0] + LutaNoFantasma.PULSO_AVISO + LutaNoFantasma.PULSO_TEMPO) * 1000.0) + 400:
		await process_frame
	_checar(cn.pulsos == 1, "Nó Fantasma solta o pulso em anel no chão")
	var vivos_antes: int = h.vivos.size()
	m._chefe.levar_dano(m._chefe.vida_max * 0.55)
	for k in 3:
		await process_frame
	_checar(cn.fase_luta == 2 and h.vivos.size() > vivos_antes, "fim da fase 1: começa a fase 2 e chama reforços")
	# as outras fases têm teste próprio (teste_luta_no_fantasma): aqui vai direto para o fim
	cn.luta._fim_final(true)
	var t_pg := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_pg < int(Missao.ESPERA_PING * 1000.0) + 300:
		await process_frame
	_checar(is_instance_valid(m.ping) and m.ping.estado == "acenar" and m.ping.global_position.distance_to(Vector3(76, 0.45, 27)) < 0.6, "Nó Fantasma derrotado: o Ping aparece no pedestal acenando")
	m.ping.estado = "seguir"
	var p0: Vector3 = m.ping.global_position
	for k in 20:
		await process_frame
	_checar(m.ping.global_position.distance_to(p0) > 0.05, "o Ping anda atrás do jogador")
	await _usar(main, 7)
	_checar(pr.porta_entre("Arena", "Retorno")["aberta"], "passo 7 abre o Retorno")
	var folhas_ok := false
	for i in main.construtor.pecas.size():
		if main.construtor.pecas[i]["id"] == "casa_maquinas_arena":
			var t_f := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t_f < 1500:
				await process_frame
			for mi in main.construtor._nos[i].find_children("*", "MeshInstance3D", true, false):
				if mi.has_meta("folha_dir") and mi.position.x > 2.5:
					folhas_ok = true
	_checar(folhas_ok, "a porta dupla verde da casa de máquinas abre")
	_checar(m.passo == 8, "vai para o passo 8")
	await _usar(main, 8)
	_checar(m.fase == "fuga" and m.contagem > 80.0, "elevador: contagem de 90 s")
	await process_frame
	_checar(m.estado_elevador == 1 and is_instance_valid(m._visor) and m._visor.text.is_valid_int(), "painel do elevador fica âmbar e conta os segundos (%s)" % (m._visor.text if is_instance_valid(m._visor) else "sem visor"))
	# sair do Retorno na hora: o elevador vai embora
	main.jogador.global_position = Vector3(76, 0.1, 22)
	m.contagem = 0.01
	for k in 3:
		await process_frame
	_checar(not m.vitoria and m.passo == 8 and not m._alvos[8].get("oculto", false), "fora do Retorno o elevador vai embora (chama de novo)")
	_checar(m.estado_elevador == 0, "elevador foi embora: painel volta ao vermelho")
	await _usar(main, 8)
	main.jogador.global_position = Vector3(78, 0.1, 50)
	for k in 3:
		await process_frame
	m.contagem = 0.01
	for k in 3:
		await process_frame
	_checar(m.vitoria and not h.ligada, "no Retorno quando o elevador chega: vitória")
	var t_e := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_e < 2200:
		await process_frame
	_checar(m.estado_elevador == 2 and m.portas_elevador_abertas(), "o elevador chega: luz verde e as portas abrem")
	_checar(is_instance_valid(m.ping) and m.ping.estado == "entrar", "o Ping vai para dentro do elevador")
	m.desligar()
	_checar(is_equal_approx(m.brilho, 1.0), "sair do teste volta a luz")
	main._sair_do_teste()
	await process_frame
	print("teste_missao: %d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas > 0 else 0)


## Espera a compra da vantagem terminar (o item sai da máquina e o jogador o usa).
func _instalar(pk: Perks) -> void:
	while pk.instalando:
		await process_frame
