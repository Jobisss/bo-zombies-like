extends SceneTree
## Teste automático das criaturas e das ondas: godot --headless --path . -s tests/teste_zumbis.gd
## Modelos de todos os tipos dentro do orçamento, criatura nasce, anda até o jogador pela malha de
## navegação, dá patada (tira vida), leva tiro (cabeça vale mais), morre e some; onda começa,
## Gotejador deixa poça que deixa lento, e sair do teste limpa tudo.

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHOU  ", msg)
		_erros += 1


func _peca(id: String, x: float, y: float, z: float, extra := {}) -> Dictionary:
	var d := {"id": id, "x": x, "y": y, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}
	d.merge(extra, true)
	return d


func _quadros(n: int) -> void:
	for k in n:
		await physics_frame
	await process_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var c: Construtor = main.construtor
	main.aplicar_tipo_luz("classica", 0.42)

	# ---- modelos
	for t in ModeloZumbi.Tipo.size():
		var m := ModeloZumbi.criar_malha(t)
		var tris := ModeloZumbi.contar_triangulos(m)
		var limite := 3000 if ModeloZumbi.tem_modelo(t) else 2000
		_confere(tris > 600 and tris <= limite, "%s: malha com %d triângulos (orçamento até %d)" % [ModeloZumbi.NOMES[t], tris, limite])
		_confere(m.get_surface_count() == 1, "%s: uma superfície só (1 draw call)" % ModeloZumbi.NOMES[t])

	# ---- sala com uma parede no meio (a criatura precisa dar a volta)
	var lista: Array = []
	for gx in range(-5, 6):
		for gz in range(-5, 6):
			lista.append(_peca("chao", gx * 2.0, 0.0, gz * 2.0))
	lista.append(_peca("parede", 0.0, 0.0, 0.0, {"sx": 2.5}))  # 5 m de parede em x
	lista.append(_peca("spawn_jogador", 0.0, 0.05, -4.0))
	lista.append(_peca("ponto_nascimento", 0.0, 0.05, 6.0))
	c.importar({"pecas": lista})
	main._entrar_no_teste()
	await _quadros(3)
	var h: Horda = main.horda
	_confere(h != null and h.ligada, "modo de teste cria a horda (mapa tem ponto de nascimento)")
	var t0 := Time.get_ticks_msec()
	while not h.nav_pronta and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	_confere(h.nav_pronta, "malha de navegação pronta (%d ms)" % (Time.get_ticks_msec() - t0))
	h.ligada = false  # o teste controla quem nasce
	var j: Jogador = main.jogador
	j.global_position = Vector3(0, 0.05, -4.0)
	j.set_physics_process(false)
	var z := h.nascer(ModeloZumbi.Tipo.CORREDOR, true, Vector3(0, 0.05, 6.0))
	_confere(z.is_in_group("bonecos") and z.has_meta("boneco"), "criatura tem a mesma cara do boneco para o tiro")
	var dist0 := Vector2(z.global_position.x - j.global_position.x, z.global_position.z - j.global_position.z).length()
	var vida0 := h.vida_jogador
	var chegou := false
	for k in 600:  # até 10 s
		await physics_frame
		if Vector2(z.global_position.x - j.global_position.x, z.global_position.z - j.global_position.z).length() < 1.3:
			chegou = true
			break
	_confere(chegou, "corredor contorna a parede e chega no jogador (de %.1f m)" % dist0)
	await _quadros(90)
	_confere(h.vida_jogador < vida0, "patada tira vida do jogador (%d)" % int(h.vida_jogador))

	# ---- tiro: cabeça
	var a: Atirador = main.atirador
	var cab: Vector3 = z._cabeca.global_position + Vector3(0, 0.3, 0)
	j.olhar_para(cab)
	var vida_z := z.vida
	var ok_hit: bool = z.levar_dano(10.0)
	_confere(not ok_hit and z.vida < vida_z, "levar_dano tira vida")
	var matou: bool = z.levar_dano(9999.0)
	_confere(matou and z.morto, "dano grande mata")
	_confere(not z.is_in_group("bonecos"), "morta, sai da lista de alvos")
	await _quadros(5)
	_confere(h.vivos.is_empty(), "horda tira a morta dos vivos")
	await create_timer(4.5).timeout
	_confere(not is_instance_valid(z), "corpo afunda no chão e some")

	# ---- gotejador e poças
	var g := h.nascer(ModeloZumbi.Tipo.GOTEJADOR, false, Vector3(3, 0.05, -4.0))
	j.global_position = Vector3(-3, 0.05, -4.0)
	for k in 240:
		await physics_frame
	_confere(h.pocas.size() > 0, "gotejador deixa poças andando (%d)" % h.pocas.size())
	h.soltar_poca(j.global_position, 1.0)
	await _quadros(2)
	_confere(j.lento > 0.0, "pisar na poça deixa o jogador lento")
	g.levar_dano(9999.0)

	# ---- Ramal: a primeira vaga da onda 3, com a mesma malha que o convidado recebe
	h.onda = 2
	_confere(h._sortear_tipo()[0] == ModeloZumbi.Tipo.ERRANTE, "sem Ramal na onda 2")
	h.onda = 3
	var sorteio := h._sortear_tipo()
	_confere(sorteio[0] == ModeloZumbi.Tipo.RAMAL and not sorteio[1], "Ramal abre a onda 3")
	var r := h.nascer(sorteio[0], sorteio[1], Vector3(0, 0.05, -2.1))
	r.fixo = true
	r._nascendo = 0.0
	r._visual.position.y = 0.0
	r.global_position = Vector3(0, 0.05, -2.1)
	j.global_position = Vector3(0, 0.05, -4)
	h.vida_jogador = 100.0
	h._t_dano = 99.0
	_confere(ModeloZumbi.tem_modelo(r.tipo) and ModeloZumbi.textura(r.tipo).get_width() == 512, "Ramal usa o modelo e textura do jogo")
	_confere(not r._linha_fone_livre(Vector3(0, 0, 1)), "parede bloqueia o fone")
	await _quadros(16)
	_confere(r._linha_fone_livre(j.global_position), "a cápsula do jogador não bloqueia o próprio golpe")
	_confere(r._ataque >= 0.19 and h.vida_jogador == 100.0, "Ramal avisa antes do impacto")
	j.global_position = Vector3(1.15, 0.05, -3.5)
	await _quadros(38)
	_confere(h.vida_jogador == 100.0, "esquiva lateral evita o fone")
	j.global_position = Vector3(0, 0.05, -4)
	r._espera_ataque = 0.0
	await _quadros(39)
	_confere(h.vida_jogador == 76.0 and j.global_position.z > -3.5, "Ramal acerta uma vez e puxa um passo (vida %.1f, z %.2f)" % [h.vida_jogador, j.global_position.z])
	await _quadros(15)
	r._espera_ataque = 0.0
	await _quadros(16)
	r.levar_dano_regioes({"tronco": 10.0}, Vector3.ZERO)
	_confere(r._ataque < 0 and r._atordoado > 0, "acerto no peito durante o toque interrompe o ataque")
	r.soltar("braco_e")
	_confere(not r.fone_ativo(), "perder o braço do telefone desativa o puxão")
	r.levar_dano(9999.0)
	await _quadros(3)

	# ---- onda de verdade
	h.ligada = true
	h.vivos.clear()
	h.onda = 0
	h.faltam = 0
	h._t_pausa = 0.0
	await _quadros(5)
	_confere(h.onda == 1 and h.faltam + h.vivos.size() == 6, "onda 1 tem 6 criaturas (%d)" % (h.faltam + h.vivos.size()))
	await create_timer(3.0).timeout
	_confere(h.vivos.size() >= 1, "criaturas da onda nascem no ponto (%d vivas)" % h.vivos.size())
	_confere(Horda.tamanho_onda(4) == 18 and Horda.vida_onda(3) == 140.0, "contas da onda (tamanho e vida)")

	# ---- jogador cai e levanta
	h.ferir_jogador(999.0, null)
	_confere(h._caido > 0.0 and j.travado, "vida zerada: o jogador cai")
	await create_timer(Horda.TEMPO_CAIDO + 0.3).timeout
	_confere(h.vida_jogador == Horda.VIDA_JOGADOR and not j.travado, "levanta com a vida cheia")

	# ---- sair
	main._sair_do_teste()
	await _quadros(3)
	_confere(main.horda == null and get_nodes_in_group("zumbis").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "sair do teste apaga a horda")

	print("TESTE ZUMBIS: ", "PASSOU" if _erros == 0 else "%d FALHAS" % _erros)
	quit(1 if _erros > 0 else 0)

