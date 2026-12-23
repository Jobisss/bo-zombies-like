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
	# (os golpes do telefone ficam em tests/teste_ramal.gd)
	h.onda = 6
	_confere(h._sortear_tipo()[0] == ModeloZumbi.Tipo.CURTO, "Curto abre a onda 6")
	await _testar_curto(h)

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


func _testar_curto(h: Horda) -> void:
	var c := h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3.ZERO)
	var p := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3.ZERO)
	var e := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3.ZERO)
	c.global_position = Vector3(-2, .05, 3)
	p.global_position = Vector3(2, .05, 3)
	e.global_position = Vector3(-2, .05, 4.5)
	for um: Zumbi in [c, p, e]:
		um._nascendo = 0.0
		um._visual.position.y = 0.0
		um.fixo = true
	await _quadros(18)
	var l := c.conexao
	_confere(l.aliado == p and p.protetor == l and not e.protetor, "Curto prioriza só o Pesado")
	var outro := h.nascer(ModeloZumbi.Tipo.CURTO, false, c.global_position)
	outro._visual.position.y = 0.0
	var chefe := Node.new()
	chefe.name = "Chefe"
	e.add_child(chefe)
	_confere(outro.conexao._escolher() == null, "sem chefes ou escudos acumulados")
	chefe.free()
	outro._morrer()
	var carga := l.carga
	p.levar_dano_regioes({"perna_d": 40.0})
	_confere(p.vida == p.vida_max and p.dano_membro.is_empty() and l.carga == carga - 40.0, "escudo absorve o tiro antes do membro")
	var meio := l._origem().lerp(p.centro(), .5)
	var q := PhysicsRayQueryParameters3D.create(meio + Vector3.BACK, meio + Vector3.FORWARD, Zumbi.CAMADA_ACERTO)
	var r := c.get_world_3d().direct_space_state.intersect_ray(q)
	var parte := Atirador.regiao_de(c, r.collider, r.position) if not r.is_empty() else ""
	_confere(parte == "cabo", "a mira encontra o cabo")
	c.levar_dano_regioes({parte: 1.0})
	_confere(not p.protetor and c._atordoado > 0 and p._atordoado > 0 and c.vida == c.vida_max, "um tiro desconecta e atordoa os dois")
	p.levar_dano(12.0)
	_confere(p.vida == p.vida_max - 12.0, "após o corte o dano volta ao normal")
	c._atordoado = 0.0
	l._rever = 0.0
	await _quadros(3)
	_confere(p.protetor == l, "reativa escudo depois do intervalo")
	p.global_position.z = -1
	await _quadros(18)
	_confere(not p.protetor and not l.aliado, "parede interrompe a conexão")
	p.global_position.z = 3
	c._atordoado = 0.0
	l._rever = 0.0
	await _quadros(3)
	_confere(p.protetor == l, "reativou antes de fechar a porta")
	var porta := StaticBody3D.new()
	porta.collision_layer = Interativos.CAMADA_PORTA
	var folha := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(.1, 2, 1.5)
	folha.shape = caixa
	porta.add_child(folha)
	h.add_child(porta)
	porta.global_position = Vector3(0, 1, 3)
	await _quadros(18)
	_confere(not p.protetor and not l.aliado, "porta fechada entre os dois corta o cabo")
	porta.free()
	c._atordoado = 0.0
	l._rever = 0.0
	await _quadros(3)
	p.levar_dano(500.0)
	_confere(not p.protetor and not p.morto and l.carga == 0.0, "carga esgotada derruba o escudo")
	c._atordoado = 0.0
	l._rever = 0.0
	await _quadros(3)
	c.levar_dano(9999.0)
	_confere(not p.protetor and l.cabo.collision_layer == 0, "morte do Curto libera o parceiro e o cabo")
	_confere(l._bolha.visible, "o escudo estoura quando o Curto morre")
	await _quadros(30)
	_confere(not l.visible, "e some depois de estourar")
	p.levar_dano(9999.0)
	e.levar_dano(9999.0)
	await _testar_bote(h)



## Um Curto novo dá um bote com o jogador se mexendo a "vel" m/s. mudar: troca de direção no pulo.
func _um_bote(h: Horda, de: Vector3, vel: Vector3, mudar := false) -> Dictionary:
	var j: Jogador = h.jogador
	j.global_position = Vector3(0, .02, 3)
	var c := h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3.ZERO)
	c.global_position = de
	c._nascendo = 0.0
	c._visual.position.y = 0.0
	c.alvo = j
	c.conexao._espera_bote = 0.0
	h.vida_jogador = 100.0
	h._t_dano = 99.0
	var r := {"aviso": false, "alto": 0.0, "acertou": false, "andou": 0.0}
	for k in 110:
		var v := vel
		if mudar and c.conexao.bote >= LigacaoCurto.Bote.VOO:
			v = vel * -1.0 if vel != Vector3.ZERO else Vector3(4.5, 0, 0)
		j.global_position += v / 60.0
		if c.conexao.bote == LigacaoCurto.Bote.AVISO:
			r["aviso"] = true
		if c.conexao.bote == LigacaoCurto.Bote.VOO:
			r["alto"] = maxf(r["alto"], c.global_position.y - de.y)
		if h.vida_jogador < 100.0:
			r["acertou"] = true
			break
		if c.conexao.bote == LigacaoCurto.Bote.POUSO:
			break
		await physics_frame
	r["andou"] = Vector2(c.global_position.x - de.x, c.global_position.z - de.z).length()
	c._morrer()
	return r


func _testar_bote(h: Horda) -> void:
	var de := Vector3(-3, .05, 3)
	var r: Dictionary = await _um_bote(h, de, Vector3.ZERO)
	_confere(r["aviso"] and r["alto"] > 0.4 and r["acertou"], "bote: avisa, sai do chão e pega quem fica parado %s" % r)
	r = await _um_bote(h, de, Vector3(0, 0, -2.2))
	_confere(r["acertou"], "bote pega quem segue andando reto %s" % r)
	r = await _um_bote(h, de, Vector3.ZERO, true)
	_confere(not r["acertou"] and r["andou"] > 1.0, "sair do lugar depois do aviso salva %s" % r)
	r = await _um_bote(h, Vector3(-5.2, .05, 3), Vector3.ZERO)
	_confere(not r["aviso"] or r["andou"] > 1.0, "de longe ele chega perto antes de pular %s" % r)
	# perdeu o escudo: tomba e pula na hora, de mais longe
	h.jogador.global_position = Vector3(2, .02, 3)
	var c := h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3.ZERO)
	var p := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3.ZERO)
	for um: Zumbi in [c, p]:
		um._nascendo = 0.0
		um._visual.position.y = 0.0
		um.alvo = h.jogador
		um.global_position = Vector3(-3, .05, 3 if um == c else 1)
	p.fixo = true
	c.conexao._espera_bote = 99.0
	await _quadros(18)
	c.levar_dano_regioes({"cabo": 1.0})
	_confere(c.conexao._tombo > 1.0 and c.conexao._bolha.visible and not c.conexao.no_bote(), "sem escudo: o Curto tomba e a bolha estoura")
	await _quadros(66)
	_confere(not c.conexao.no_bote(), "tombado ele não ataca")
	await _quadros(12)
	_confere(c.conexao.no_bote(), "levantou, dá o bote na hora")
	c._morrer()
	p._morrer()
