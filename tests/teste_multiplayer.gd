extends SceneTree
## Partida de verdade com 3 cópias do jogo nesta máquina: esta é o dono e abre 2 convidados.
##   godot --headless --path . -s tests/teste_multiplayer.gd                 rede local (ENet)
##   ONDA_SERVIDOR=ws://127.0.0.1:8080 godot --headless --path . -s tests/teste_multiplayer.gd -- net
## (o segundo precisa do servidor de salas ligado: cd servidor && npm start)
## O dono pergunta coisas aos convidados pela Espia (RPC que avalia uma expressão no main de lá).

class Espia:
	extends Node
	signal respondeu
	var resposta: Variant

	@rpc("any_peer", "call_remote", "reliable")
	func perguntar(texto: String) -> void:
		var e := Expression.new()
		var r: Variant = "erro: " + texto
		if e.parse(texto, ["m", "rede", "z", "V"]) == OK:
			var m := get_tree().current_scene
			var h: Variant = m.get("horda") if m else null
			r = e.execute([m, get_node("/root/Rede"), h.zumbis if h else {}, Vector3.ZERO], m)
			if e.has_execute_failed():
				r = "erro: %s (%s)" % [texto, e.get_error_text()]
		_responder.rpc_id(multiplayer.get_remote_sender_id(), r)

	@rpc("any_peer", "call_remote", "reliable")
	func _responder(r: Variant) -> void:
		resposta = r
		respondeu.emit()

var ok := 0
var falhas := 0
var rede: Rede
var espia: Espia
var filhos: Array[int] = []


func _initialize() -> void:
	_rodar.call_deferred()


func conferir(nome: String, certo: bool, extra: Variant = "") -> void:
	if certo:
		ok += 1
		print("  ok  ", nome)
	else:
		falhas += 1
		print("  FALHOU  ", nome, "  ", extra)


func esperar(cond: Callable, limite := 20.0) -> bool:
	var fim := Time.get_ticks_msec() + int(limite * 1000)
	while Time.get_ticks_msec() < fim:
		if cond.call():
			return true
		await process_frame
	return false


func segundos(t: float) -> void:
	await create_timer(t, true, false, true).timeout


func la(id: int, texto: String) -> Variant:
	espia.resposta = "sem resposta: " + texto
	var chegou := [false]
	espia.respondeu.connect(func() -> void: chegou[0] = true, CONNECT_ONE_SHOT)
	espia.perguntar.rpc_id(id, texto)
	await esperar(func() -> bool: return chegou[0], 8.0)
	return espia.resposta


func _rodar() -> void:
	rede = Rede.pegar(self)
	rede.porta_teste = 24688
	espia = Espia.new()
	espia.name = "Espia"
	root.add_child(espia)
	rede.erro.connect(func(t: String) -> void: print("[erro da rede] ", t))
	rede.fechou.connect(func(t: String) -> void: print("[sala fechou] ", t))
	var args := OS.get_cmdline_user_args()
	var pela_net := "net" in args
	if "convidado" in args:
		await process_frame
		rede.entrar("Conv" + args[-1], args[-2])
		while true:
			await segundos(1.0)
			if not rede.na_sala() and Time.get_ticks_msec() > 15000:
				quit()
				return
	await _dono(pela_net)
	for p in filhos:
		OS.kill(p)
	print("teste_multiplayer: %d ok, %d falhas" % [ok, falhas])
	quit(1 if falhas else 0)


func _dono(pela_net: bool) -> void:
	var antes := [false]
	rede.entrei.connect(func() -> void: antes[0] = true)
	rede.criar("Dono", not pela_net)
	if not await esperar(func() -> bool: return antes[0], 90.0 if pela_net else 10.0):
		conferir("criou a sala", false)
		return
	print("sala ", rede.codigo)
	for k in 2:
		var a := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "tests/teste_multiplayer.gd", "--",
			"net" if pela_net else "local", "convidado", rede.codigo if pela_net else "127.0.0.1", str(k)]
		if OS.has_environment("ONDA_LOG"):
			a = ["--log-file", OS.get_environment("ONDA_LOG") + str(k) + ".log"] + a
		filhos.append(OS.create_process(OS.get_executable_path(), a))
	conferir("os 2 convidados entraram", await esperar(func() -> bool: return rede.jogadores.size() == 3, 40.0), rede.jogadores)
	if rede.jogadores.size() < 3:
		return
	var a: int = rede.jogadores.keys()[1]
	var b: int = rede.jogadores.keys()[2]
	conferir("cada um com um personagem", rede.jogadores[a]["pers"] != rede.jogadores[b]["pers"] and rede.jogadores[a]["pers"] != "bia")
	conferir("não começa antes de todos prontos", not rede.pode_comecar())
	await la(a, "rede.pedir('fabiano', true)")
	await la(b, "rede.pedir('fabiano', true)")
	await esperar(func() -> bool: return rede.pode_comecar(), 5.0)
	conferir("personagem repetido é recusado", rede.jogadores[a]["pers"] == "fabiano" and rede.jogadores[b]["pers"] != "fabiano")
	conferir("todos prontos: pode começar", rede.pode_comecar())
	conferir("os convidados veem a mesma sala", await la(b, "rede.jogadores.size()") == 3)

	rede.comecar()
	await esperar(func() -> bool: return rede.partida and rede.partida.main != null, 60.0)
	var p := rede.partida
	conferir("a partida valeu quando todos carregaram", await esperar(func() -> bool: return p.valendo, 90.0))
	var m: Node3D = p.main
	var h: HordaRede = m.horda
	conferir("mapa do endless, sem missão nem cenas", m.painel.nome_mapa() == "terreo_expandido" and m.missao == null and m.cenas == null)
	h._t_dano = -9999.0  # ninguém cai antes da hora
	for id in [a, b]:
		await la(id, "m.horda.set('_t_dano', -9999.0)")
	await esperar(func() -> bool: return p.remotos[a].chegou and p.remotos[b].chegou, 10.0)
	conferir("vejo os dois amigos", p.remotos[a].visible and p.remotos[b].visible)

	# --- andar
	var alvo: Vector3 = m.jogador.global_position + Vector3(2.0, 0, 2.0)
	await la(a, "m.jogador.set('global_position', Vector3(%f, %f, %f))" % [alvo.x, alvo.y, alvo.z])
	await segundos(0.8)
	# o convidado só manda a posição depois de acender as luzes do mapa (PC lento ou 3 cópias juntas: alguns segundos)
	await esperar(func() -> bool: return p.remotos[a].global_position.distance_to(alvo) < 0.8, 8.0)
	await segundos(0.3)
	alvo = await la(a, "m.jogador.global_position")  # a mobília pode empurrar um pouco
	conferir("o amigo aparece onde ele está", p.remotos[a].global_position.distance_to(alvo) < 0.4, p.remotos[a].global_position - alvo)
	var visto: Vector3 = await la(b, "m.jogador.get_parent().get_node('Jogador_%d').global_position" % a)
	conferir("os convidados se veem entre si", visto is Vector3 and visto.distance_to(alvo) < 0.4, visto)

	# --- onda
	conferir("onda 1 começa", await esperar(func() -> bool: return h.onda == 1 and h.vivos.size() >= 3, 25.0))
	conferir("a onda cresce com 3 jogadores", h.faltam + h.vivos.size() == 17, h.faltam + h.vivos.size())
	var pesado := h.nascer(ModeloZumbi.Tipo.PESADO, false, h.vivos[0].global_position)
	conferir("a vida sobe um pouco com 3 jogadores, e cada tipo guarda a sua", is_equal_approx(h.vivos[0].vida_max, 120.0)
		and is_equal_approx(pesado.vida_max, 120.0 * float(Zumbi.DADOS[ModeloZumbi.Tipo.PESADO]["vida"])), [h.vivos[0].vida_max, pesado.vida_max])
	pesado.levar_dano(pesado.vida + 1.0)
	conferir("a quantidade sobe mais que a vida", HordaRede.tamanho_com(10, 4) == 133 and is_equal_approx(HordaRede.fator_vida(4), 1.3)
		and HordaRede.tamanho_com(10, 1) == Horda.tamanho_onda(10) and HordaRede.fator_vida(1) == 1.0)
	await segundos(0.5)
	conferir("mesmas criaturas nos convidados", await la(a, "z.size()") == h.zumbis.size() and await la(b, "m.horda.onda") == 1)
	h.faltam = 0
	var id: int = h.zumbis.keys()[0]
	var z: Zumbi = h.zumbis[id]
	await segundos(1.2)
	var pos: Vector3 = await la(a, "z[%d].global_position" % id)
	conferir("criatura no mesmo lugar", pos.distance_to(z.global_position) < 0.6, pos - z.global_position)

	# --- tiro de convidado
	var vida := z.vida
	await la(a, "z[%d].levar_dano_regioes({'tronco': 30.0}, Vector3(0,0,1), 1.0)" % id)
	await segundos(0.4)
	conferir("tiro do convidado tira vida da criatura do dono", is_equal_approx(z.vida, vida - 30.0), [vida, z.vida])
	conferir("e o outro convidado também vê a vida nova", absf(float(await la(b, "z[%d].vida" % id)) - z.vida) < 1.5)
	await la(a, "z[%d].levar_dano_regioes({'braco_e': 45.0}, Vector3(0,0,1), 1.0)" % id)
	await segundos(0.4)
	conferir("membro solto pelo convidado solta em todos", z.soltos.has("braco_e") and await la(b, "z[%d].soltos.has('braco_e')" % id) == true)
	await la(a, "z[%d].levar_dano(9999.0)" % id)
	await segundos(0.4)
	conferir("morte dada pelo convidado vale para todos", not h.zumbis.has(id) and await la(b, "z.has(%d)" % id) == false)
	var id2: int = h.zumbis.keys()[0]
	(h.zumbis[id2] as Zumbi).levar_dano_regioes({"cabeca": 9999.0}, Vector3.FORWARD)
	await segundos(0.4)
	conferir("morte dada pelo dono vale para todos", await la(a, "z.has(%d)" % id2) == false and await la(b, "m.horda.vivos.size()") == h.vivos.size())
	conferir("tiro de um aparece para os outros", await _tiro(p, a))
	await _armas(p, a, b)

	# --- porta, janela, caixa
	await la(a, "m.progressao.dar_pontos(5000)")
	var pontos: int = m.progressao.pontos
	conferir("convidado compra a porta", await la(a, "m.progressao.comprar(m.progressao.portas[0])") == true)
	await segundos(0.4)
	conferir("a porta abre para todos e só ele paga", m.progressao.portas[0]["aberta"] and m.progressao.pontos == pontos
		and await la(b, "m.progressao.portas[0]['aberta']") == true)
	var j: Dictionary = m.barricadas.janelas[3]
	m.barricadas.arrancar(j)
	m.barricadas.arrancar(j)
	await segundos(0.3)
	conferir("tábua arrancada some para todos", await la(b, "m.barricadas.janelas[3]['tabuas']") == int(j["tabuas"]))
	await la(b, "m.barricadas.pregar(m.barricadas.janelas[3])")
	await segundos(0.3)
	conferir("tábua pregada pelo convidado volta para todos", int(j["tabuas"]) == 5 and await la(a, "m.barricadas.janelas[3]['tabuas']") == 5, j["tabuas"])
	await segundos(1.2)
	conferir("Caixa da Bitonet no mesmo lugar", await la(a, "m.loja.caixa.ativo") == m.loja.caixa.ativo)

	# --- cair, levantar, morrer, voltar, fim
	for zz: Zumbi in h.vivos.duplicate():
		zz.levar_dano(99999.0)
	h.esperando_inicio = true
	await la(b, "m.perks.ganhar('Fibra Blindada')")
	await la(b, "m.perks.ganhar('Banda Larga')")
	await la(b, "m.horda.set('_t_dano', 99.0)")
	p.ferir(b, 500.0, 0)
	await segundos(0.4)
	conferir("convidado cai e todos veem", p.remotos[b].caido() and await la(b, "m.horda.estado") == HordaRede.Estado.CAIDO)
	conferir("criaturas não perseguem quem caiu", not p.remotos[b] in h.jogadores_vivos())
	conferir("quem cai continua com as vantagens", await la(b, "m.perks.tem.size()") == 2)
	p._levantou.rpc_id(b)
	await segundos(0.4)
	conferir("levantado, elas ainda valem", await la(b, "m.perks.tem.size()") == 2
		and is_equal_approx(float(await la(b, "m.horda.vida_max")), Perks.VIDA_FIBRA) and is_equal_approx(float(await la(b, "m.jogador.bonus_vel")), 1.15))
	conferir("levantado com pouca vida", p.remotos[b].vivo() and absf(float(await la(b, "m.horda.vida_jogador")) - 50.0) < 11.0)
	await la(b, "m.horda.set('_t_dano', 99.0)")
	p.ferir(b, 500.0, 0)
	await segundos(0.2)
	await la(b, "m.horda.set('sangrando', 0.05)")
	await segundos(0.5)
	conferir("quem assiste vira fantasma do lado do amigo", p.remotos[b].avatar.pose == AvatarPessoa.Pose.FANTASMA
		and await la(b, "m.horda.fantasma != null") == true
		and minf(p.remotos[b].global_position.distance_to(m.jogador.global_position),
			p.remotos[b].global_position.distance_to(p.remotos[a].global_position)) < 3.0)
	conferir("quem morre perde as vantagens", await la(b, "m.perks.tem.size()") == 0
		and is_equal_approx(float(await la(b, "m.horda.vida_max")), Horda.VIDA_JOGADOR) and is_equal_approx(float(await la(b, "m.jogador.bonus_vel")), 1.0))
	conferir("sem ajuda: fica assistindo", p.remotos[b].estado == HordaRede.Estado.MORTO and await la(b, "m.horda.assistido() != null") == true)
	h.esperando_inicio = false
	h._t_pausa = 0.1
	conferir("volta na onda seguinte", await esperar(func() -> bool: return h.onda == 2 and p.remotos[b].vivo(), 6.0))
	conferir("de volta, o fantasma some", p.remotos[b].avatar.pose == AvatarPessoa.Pose.ARMADO and await la(b, "m.horda.fantasma == null") == true)
	conferir("a partida não acabou com gente de pé", not p.acabou)
	# Avança a fila normal do Endless até a primeira vaga da onda 3.
	h.faltam = 0
	for zz: Zumbi in h.vivos.duplicate():
		zz._morrer()
	h._t_pausa = 0.0
	var abriu := await esperar(func() -> bool: return h.onda == 3 and not h.vivos.is_empty(), 6.0)
	conferir("Ramal abre a onda 3 do Endless", abriu and h.vivos[0].tipo == ModeloZumbi.Tipo.RAMAL)
	if abriu:
		var ramal_id: int = h.vivos[0].get_meta("id_rede")
		await segundos(0.5)
		for conv in [a, b]:
			conferir("convidado recebe o Ramal com telefone", await la(conv, "z.has(%d) and z[%d].fone_ativo()" % [ramal_id, ramal_id]) == true)
		await _telefone(p, h, h.vivos[0], ramal_id, a, b)
	await _curto(p, h, a, b)
	await _gosma(p, h, a, b)
	await _chicote(p, h, a, b)
	for id_c in [a, b]:
		await la(id_c, "m.horda.set('_t_dano', 99.0)")
		p.ferir(id_c, 500.0, 0)
	h._t_dano = 99.0
	h.levar(500.0, null)
	conferir("todos no chão: fim de jogo", await esperar(func() -> bool: return p.acabou, 5.0))
	conferir("placar com os 3, nos convidados também", p.placar.size() == 3 and await la(a, "rede.partida.placar.size()") == 3)
	rede.voltar_para_sala()
	await esperar(func() -> bool: return current_scene is Menu, 20.0)
	await segundos(1.5)
	conferir("todos voltam para a sala", rede.jogadores.size() == 3 and not rede.em_partida and await la(a, "rede.em_partida") == false)

	# --- 2ª partida e gente saindo no meio
	await la(a, "rede.pedir('gabi', true)")
	await la(b, "rede.pedir('joao', true)")
	await esperar(func() -> bool: return rede.pode_comecar(), 5.0)
	rede.comecar()
	conferir("dá para jogar de novo", await esperar(func() -> bool: return rede.partida and rede.partida.valendo, 90.0))
	await la(b, "rede.sair.call_deferred()")
	conferir("convidado sai no meio e a partida segue", await esperar(func() -> bool: return rede.jogadores.size() == 2, 8.0)
		and not rede.partida.remotos.has(b) and rede.em_partida)
	await segundos(0.5)
	conferir("o outro convidado também sabe", await la(a, "rede.partida.remotos.size()") == 1)
	rede.sair()
	await segundos(1.0)
	conferir("dono sai: volta ao menu", current_scene is Menu and not rede.na_sala())


## O convidado atira de verdade (pelo Atirador) e aqui o avatar dele dá o tranco.
## O Ramal do dono lança em um convidado: cada PC confere o próprio jogador e todos veem o mesmo.
func _telefone(p: Partida, h: HordaRede, z: Zumbi, id: int, a: int, b: int) -> void:
	var f := z.fone
	h.esperando_inicio = true  # o alvo não troca no meio
	z._nascendo = 0.0
	z.set_physics_process(false)
	f._espera_lance = 99.0
	f._espera_varre = 99.0
	var pe: Vector3 = p.remotos[a].global_position
	for k in 16:
		z.global_position = pe + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 16.0) * 4.5
		await segundos(0.1)
		if f.linha_livre(pe) and z.na_janela == Vector3.INF:  # numa janela com tábuas ele não lança
			break
	z.alvo = p.remotos[a]
	await segundos(0.8)
	await la(a, "m.horda.set('_t_dano', 99.0)")
	await la(a, "m.horda.set('vida_jogador', 100.0)")
	await la(b, "m.horda.set('_t_dano', 99.0)")
	f._mandar("lanca", pe)
	conferir("fone do Ramal pega o convidado (e o dono sabe)", await esperar(func() -> bool: return f.fase == FoneRamal.Fase.PUXA, 4.0))
	conferir("quem foi pego é o convidado certo", f._presa == p.remotos[a] and not f.minha_presa, f._presa)
	conferir("o puxão traz ele para perto", await esperar(func() -> bool: return f.fase != FoneRamal.Fase.PUXA, 4.0)
		and p.remotos[a].global_position.distance_to(pe) > 1.0, p.remotos[a].global_position.distance_to(pe))
	conferir("tira a vida só dele", float(await la(a, "m.horda.vida_jogador")) < 95.0)
	await segundos(0.6)
	f._mandar("giro", Vector3.ZERO)
	await segundos(0.3)
	await la(b, "z[%d].levar_dano_regioes({'tronco': 60.0})" % id)
	conferir("amigo corta a ligação com um tiro no peito", await esperar(func() -> bool: return f.fase == FoneRamal.Fase.TONTO, 2.0), f.fase)
	await la(a, "z[%d].soltar('braco_e', V)" % id)
	conferir("braço que o convidado arranca solta para todos", await esperar(func() -> bool: return z.soltos.has("braco_e"), 2.0)
		and not f.ocupado() and await esperar_la(b, "z[%d].soltos.has('braco_e')" % id, 2.0))
	h.esperando_inicio = false


## O convidado pluga criaturas do dono: elas trabalham para ele, dentro do limite dele, e todos veem.
func _chicote(p: Partida, h: HordaRede, a: int, b: int) -> void:
	h.esperando_inicio = true
	for zz: Zumbi in h.vivos.duplicate():
		zz._morrer()
	h.faltam = 5
	var pe: Vector3 = p.remotos[a].global_position
	var lista: Array[Zumbi] = []
	for k in 3:
		var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, pe + Vector3(1.2 * k - 1.2, 0, 2.0))
		z._nascendo = 0.0
		lista.append(z)
	await segundos(1.3)
	var id: int = lista[0].get_meta("id_rede")
	var pontos := int(await la(a, "m.progressao.pontos"))
	await la(a, "z[%d].partida.golpe(%d, {'servico': [1, 0]})" % [id, id])
	conferir("convidado pluga a criatura do dono", await esperar(func() -> bool: return lista[0].na_equipe() and lista[0].servico.quem == a, 2.0))
	conferir("e todos veem ela trabalhando para ele", await esperar_la(a, "z[%d].na_equipe() and m.atirador.equipe_chicote().size() == 1" % id, 2.0)
		and await esperar_la(b, "z[%d].na_equipe() and m.atirador.equipe_chicote().size() == 0" % id, 2.0))
	var id2: int = lista[1].get_meta("id_rede")
	await la(a, "z[%d].partida.golpe(%d, {'servico': [1, 0]})" % [id2, id2])
	await segundos(0.5)
	conferir("o limite de 1 vale na rede", not lista[1].na_equipe())
	conferir("a morte que ela dá rende pontos para ele", await esperar(func() -> bool: return lista[1].morto or lista[2].morto, 14.0)
		and await esperar_la(a, "m.progressao.pontos >= %d" % (pontos + Progressao.PONTOS_ABATE), 2.0))
	if not lista[0].morto:
		lista[0].servico.resta = 0.1
	conferir("no fim do turno ela morre para todos", await esperar(func() -> bool: return lista[0].morto, 3.0) and await esperar_la(b, "not z.has(%d)" % id, 2.0))
	for zz: Zumbi in h.vivos.duplicate():
		zz._morrer()
	h.faltam = 0
	h.esperando_inicio = false


## O Gotejador do dono joga uma bola em um convidado: só ele leva, e a bola aparece para o outro.
func _gosma(p: Partida, h: HordaRede, a: int, b: int) -> void:
	h.esperando_inicio = true
	var pe: Vector3 = p.remotos[a].global_position
	var z := h.nascer(ModeloZumbi.Tipo.GOTEJADOR, false, pe + Vector3(0, 0, 3))
	var id: int = z.get_meta("id_rede")
	z._nascendo = 0.0
	z.set_physics_process(false)
	z.gosma._espera = 99.0
	for k in 16:
		z.global_position = pe + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 16.0) * 4.5
		await segundos(0.1)
		# a bola desce até o pé: um móvel baixo no caminho também a segura
		if z.gosma.linha_livre(pe) and z.gosma._raio(z.gosma.mao(), pe + Vector3.UP * 0.3).is_empty() and z.na_janela == Vector3.INF:
			break
	z.alvo = p.remotos[a]
	await segundos(0.8)
	for quem in [a, b]:
		await la(quem, "m.horda.set('_t_dano', 99.0)")
		await la(quem, "m.horda.set('vida_jogador', 100.0)")
	await la(a, "m.jogador.set('lento', 0.0)")
	await la(a, "m.horda.set('_t_gosma', 0.0)")
	z.gosma._mandar("bola", pe)
	conferir("bola do Gotejador aparece para o amigo", await esperar_la(b, "z[%d].gosma.bolas.size() > 0" % id, 2.0))
	conferir("e acerta o convidado certo", await esperar_la(a, "m.horda.vida_jogador < 99.0 and m.horda._t_gosma > 0.0", 3.0))
	h.esperando_inicio = false


func _curto(p: Partida, h: HordaRede, a: int, b: int) -> void:
	h.faltam = 0
	for zz: Zumbi in h.vivos.duplicate():
		zz._morrer()
	h.onda = 5
	h._t_pausa = 0.0
	var abriu := await esperar(func() -> bool: return h.onda == 6 and not h.vivos.is_empty(), 6.0)
	conferir("Curto abre a onda 6 do Endless", abriu and h.vivos[0].tipo == ModeloZumbi.Tipo.CURTO)
	if not abriu or not h.vivos[0].conexao:
		return
	h.esperando_inicio = true
	var c := h.vivos[0]
	var pesado := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3(18, .02, 35))
	for um: Zumbi in [c, pesado]:
		um.set_physics_process(false)
		um.na_janela = Vector3.INF
		um.global_position = Vector3(18 if um == c else 20, .05, 35)
	var ci := int(c.get_meta("id_rede"))
	var pi := int(pesado.get_meta("id_rede"))
	conferir("Curto protege o Pesado no dono", await esperar(func() -> bool: return pesado.protetor == c.conexao, 4.0))
	for convidado in [a, b]:
		conferir("Curto e escudo visíveis no convidado", await esperar_la(convidado, "z.has(%d) and z[%d].protetor != null" % [pi, pi], 3.0))
	await la(a, "z[%d].levar_dano(5000.0)" % pi)
	await create_timer(0.3).timeout
	conferir("tiro do convidado não passa pelo escudo", pesado.vida == pesado.vida_max and pesado.protetor == c.conexao)
	await la(b, "z[%d].levar_dano(5000.0)" % ci)
	conferir("convidado mata o Curto e o escudo cai para todos", await esperar(func() -> bool: return pesado.protetor == null, 2.0)
		and await esperar_la(a, "z[%d].protetor == null" % pi, 2.0))
	c = h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3(18, .02, 35))
	c.set_physics_process(false)
	c.conexao._ligar(pesado)  # só no dono: o convidado ainda não soube do escudo
	h.golpe_de(a, pi, {"morto": true})
	conferir("quem morreu no convidado antes do escudo chegar morre no dono", pesado.morto and not c.conexao.aliado)
	c._morrer()
	# bote num convidado: quem confere o golpe é o PC dele
	await la(a, "m.horda.set('_t_dano', 99.0)")
	await la(a, "m.horda.set('vida_jogador', 100.0)")
	var bravo := h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3(18, .02, 35))
	bravo.na_janela = Vector3.INF
	bravo._nascendo = 0.0
	bravo.fixo = true
	bravo.global_position = p.remotos[a].global_position + Vector3(0, .05, 2.6)
	await esperar_la(a, "z.has(%d)" % int(bravo.get_meta("id_rede")), 3.0)
	await la(a, "z[%d].conexao.cara.set('chance', 1.0)" % int(bravo.get_meta("id_rede")))
	await create_timer(0.6).timeout
	bravo.alvo = p.remotos[a]
	bravo.conexao._espera_bote = 0.0
	bravo.fixo = false
	conferir("o bote do Curto pega o convidado", await esperar_la(a, "m.horda.vida_jogador < 100.0", 5.0))
	# e fica agarrado na cara dele: todos veem, ele se solta com E
	var bi := int(bravo.get_meta("id_rede"))
	var na_cara := bravo.conexao.cara
	conferir("agarrou na cara do convidado, e o dono sabe", await esperar(func() -> bool: return na_cara.rosto == p.remotos[a], 3.0))
	conferir("o outro convidado vê o Curto na cara dele", await esperar_la(b, "z[%d].conexao.cara.rosto == m.get_node('Jogador_%d')" % [bi, a], 2.0))
	conferir("na altura do rosto", bravo.global_position.distance_to(p.remotos[a].global_position + Vector3(0, 1.2, 0)) < 0.8)
	for k in CurtoNaCara.VEZES:
		await la(a, "z[%d].conexao.cara.apertar()" % bi)
	conferir("o convidado aperta E e se solta", await esperar(func() -> bool: return na_cara.rosto == null and bravo._atordoado > 0.0, 2.0))
	conferir("para todos", await la(b, "z[%d].conexao.cara.grudado()" % bi) == false and await la(a, "m.atirador.maos_ocupadas") == false)
	await segundos(0.8)
	var la_no_a: Vector3 = await la(a, "z[%d].global_position" % bi)
	conferir("e ele cai no mesmo lugar nos dois PCs", la_no_a.distance_to(bravo.global_position) < 0.6, [la_no_a, bravo.global_position])
	# agarrado no dono: os convidados veem
	h._t_dano = 99.0
	h.vida_jogador = 100.0
	na_cara._descanso = 0.0
	na_cara.fase = CurtoNaCara.Fase.NADA
	na_cara.chance = 1.0
	h.levar(1.0, bravo)
	conferir("agarrado no dono, o convidado vê", na_cara.grudado() and await esperar_la(b, "z[%d].conexao.cara.rosto == m.get_node('Jogador_1')" % bi, 2.0))
	await la(a, "z[%d].levar_dano(9999.0)" % bi)
	conferir("o amigo mata ele e o dono fica livre", await esperar(func() -> bool: return CurtoNaCara.meu == null and not p.main.atirador.maos_ocupadas, 2.0))
	h.esperando_inicio = false


func _tiro(p: Partida, a: int) -> bool:
	p.remotos[a].avatar._coice = 0.0
	await la(a, "m.atirador._disparar()")
	return await esperar(func() -> bool: return p.remotos[a].avatar._coice > 0.0, 3.0)


## Cada arma: o convidado usa de verdade, e aqui aparece o que ela mostra (Atirador._avisar).
const MOSTRA := {"pistola": ["clarao", "som"], "smg": ["clarao", "som"], "lutogun": ["clarao", "som"],
	"biatrix": ["clarao", "traco", "estilhacos", "som"], "escopta": ["clarao", "traco", "som"], "pingpong": ["clarao", "som"],
	"katana": ["golpe", "som"], "lanca_chamas": ["fogo", "som"], "mouse_bumerangue": ["mouse", "mouse_volta", "som"],
	"cafeteira": ["cafe", "som"], "chicote_rede": ["chicote", "chicote_solta", "som"], "latencia_zero": ["clarao", "traco", "som"],
	"fibra_laser": ["laser"], "teclado_mecanico": ["golpe", "som"], "carimbo_demitido": ["golpe", "som"]}


func _armas(p: Partida, a: int, b: int) -> void:
	var fx: EfeitosAmigo = p.remotos[a].efeitos
	await la(a, "m.horda.set('ligada', false)")
	for arma: Dictionary in p.main.atirador.armas:
		var id := String(arma["id"])
		if not MOSTRA.has(id):
			continue
		var i: int = p.main.atirador.indice_de(id)
		await la(a, "m.atirador.dar_arma(%d)" % i)
		await esperar(func() -> bool: return p.remotos[a].arma == i, 3.0)
		fx.vistos.clear()
		if id == "katana":
			await la(a, "m.atirador.golpe_katana(false)")
		elif id == "fibra_laser":
			for k in 3:
				await la(a, "m.atirador._apontar_fibra(0.1)")
		else:
			await la(a, "m.atirador._disparar()")
		var falta := func() -> Array: return MOSTRA[id].filter(func(n: String) -> bool: return not fx.vistos.has(n))
		conferir("%s: o amigo vê e ouve" % id, await esperar(func() -> bool: return falta.call().is_empty(), 4.0), falta.call())
	conferir("o outro convidado também", int((await la(b, "m.get_node('Jogador_%d').efeitos.vistos" % a)).size()) > 8)
	conferir("e o efeito não volta para quem atirou", (await la(a, "m.get_node('Jogador_1').efeitos.vistos")).is_empty())
	var h: HordaRede = p.horda
	var j: Vector3 = await la(a, "m.jogador.global_position")
	# --- café do convidado: quem escorrega lá cai aqui e no PC do outro
	var liso := h.nascer(0, false, j + Vector3(2.5, 0.1, 1.5))
	var li := int(liso.get_meta("id_rede"))
	await segundos(1.6)
	await la(a, "m.atirador.poca_da_onda(z[%d].global_position)" % li)
	conferir("café do convidado derruba a criatura do dono", await esperar(func() -> bool: return liso.caido(), 3.0))
	conferir("e o outro convidado também vê ela no chão", await esperar_la(b, "z[%d].caido()" % li, 1.6))
	liso.levar_dano(99999.0)
	# --- drone do convidado: acha caminho, atira e tira vida da criatura do dono
	var z := h.nascer(0, false, j + Vector3(1.5, 0.1, 1.5))
	await segundos(1.6)
	var vida := z.vida
	await la(a, "m.atirador.dar_drone()")  # decola sozinho
	conferir("drone do amigo aparece voando", await esperar(func() -> bool:
		return p.remotos[a].drone != null and p.remotos[a].drone.modelo.visible, 4.0))
	conferir("as bolinhas dele aparecem", await esperar(func() -> bool: return not p.remotos[a].drone._bolas.is_empty(), 8.0))
	conferir("e tiram vida da criatura do dono", await esperar(func() -> bool: return not is_instance_valid(z) or z.vida < vida, 6.0))
	conferir("no mesmo lugar", p.remotos[a].drone.global_position.distance_to(await la(a, "m.atirador.drone.global_position")) < 1.2)
	conferir("o convidado tem o mapa de caminhos", await esperar_la(a, "m.horda.nav_pronta", 25.0))
	await la(a, "m.atirador.set('tem_drone', false)")
	await la(a, "m.atirador.drone.reiniciar()")
	conferir("pousou: some para todos", await esperar(func() -> bool: return not p.remotos[a].drone.modelo.visible, 3.0))
	if is_instance_valid(z) and not z.morto:
		z.levar_dano(99999.0)
	# --- ataques especiais do convidado (2º turbo)
	# o lança-chamas por último: o fogo que ele deixa no chão mataria a criatura do teste seguinte
	for id: String in ["smg", "latencia_zero", "fibra_laser", "lanca_chamas"]:
		z = h.nascer(0, false, j + Vector3(1.5, 0.1, 1.5))
		var i: int = p.main.atirador.indice_de(id)
		await la(a, "m.atirador.armas[%d].merge({'turbo': 2}, true)" % i)
		await la(a, "m.atirador.dar_arma(%d)" % i)
		await segundos(1.6)
		conferir("%s: o amigo vê a arma turbinada" % id, p.remotos[a].turbo == 2 and p.remotos[a].find_child("RoupaTurbo", true, false) != null, [p.remotos[a].turbo])
		fx.vistos.clear()
		vida = z.vida
		conferir("%s: especial do convidado sai" % id, await la(a, "m.atirador.especiais.usar()") == true)
		conferir("%s: o amigo vê o especial" % id, await esperar(func() -> bool: return fx.vistos.has("_fx_especial"), 3.0))
		if id == "latencia_zero":
			conferir("e o Sinal Total fica ligado para ele", await la(a, "m.atirador.especiais.ativo('latencia_zero')") == true)
			await la(a, "m.atirador._aplicar_alvos({z[%d]: {'dano': 30.0, 'cabeca': false, 'ponto': Vector3(0, 0, 0), 'forca': 1.0, 'regioes': {'tronco': 30.0}, 'dir': Vector3(0, 0, -1)}}, Vector3(0, 0, 0))" % int(h.zumbis.find_key(z)))
			conferir("e o tiro dele fere a criatura do dono", await esperar(func() -> bool: return not is_instance_valid(z) or z.vida < vida, 3.0))
		elif id == "lanca_chamas":
			await la(a, "m.atirador.lanca.acender(z[%d], 20.0, 0)" % int(h.zumbis.find_key(z)))
			conferir("e queima a criatura do dono", await esperar(func() -> bool: return z.vida < vida, 3.0), z.vida)
			conferir("e o dono vê a chama nela", await esperar(func() -> bool: return fx.vistos.has("_fx_fogo"), 3.0))
		elif id == "fibra_laser":
			# desliga o feixe sozinho dele e corta uma criatura nova na hora
			await la(a, "m.atirador.especiais.set('modo_t', 0.0)")
			z = h.nascer(0, false, j + Vector3(-1.5, 0.1, 1.5))
			await segundos(1.2)
			z.vida = 40.0
			await la(a, "m.atirador.corte_real._cortar_agora(z[%d])" % int(h.zumbis.find_key(z)))
			conferir("e o Corte Real parte a criatura do dono", await esperar(func() -> bool: return is_instance_valid(z) and z.morto and z.get_node_or_null("Partido") != null, 3.0), fx.vistos)
		if is_instance_valid(z) and not z.morto:
			z.levar_dano(99999.0)


func esperar_la(id: int, texto: String, limite: float) -> bool:
	var fim := Time.get_ticks_msec() + int(limite * 1000)
	while Time.get_ticks_msec() < fim:
		if await la(id, texto) == true:
			return true
		await segundos(0.5)
	return false
