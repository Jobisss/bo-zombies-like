extends SceneTree
## Luta do Nó Fantasma em 3 fases: relés que alternam, escudo que volta, pulso e cabos que se pulam,
## raio, pacotes que se derrubam, a Pong que trava, final com QTE e cair volta na fase.
## godot --headless --fixed-fps 60 --path . -s tests/teste_luta_no_fantasma.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _esperar(s: float) -> void:
	for k in ceili(s * 60.0):
		await physics_frame


func _espaco(aperta: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_SPACE
	e.keycode = KEY_SPACE
	e.pressed = aperta
	Input.parse_input_event(e)


## Fica no lugar e, se pular = true, salta quando o golpe chega. Devolve a vida perdida.
func _passar(h: Horda, ce: Chefes, pular: bool, tempo: float, perto: Callable) -> float:
	h.vida_jogador = 100.0
	h._t_dano = 99.0
	var menor := 100.0
	for k in ceili(tempo * 60.0):
		_espaco(pular and perto.call())
		await physics_frame
		ce._espera = 99.0
		menor = minf(menor, h.vida_jogador)
	_espaco(false)
	return 100.0 - menor


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	await _esperar(0.2)
	var m: Missao = main.missao
	var h: Horda = main.horda
	var j: Jogador = main.jogador
	h.ligada = true
	h.esperando_inicio = false
	h.onda = 13
	j.global_position = Vector3(50, 0.1, 45)
	m._chamar_chefe("no_fantasma")
	await _esperar(0.1)
	m._chefe._nascendo = 0.0
	j.global_position = Vector3(76, 0.1, 18)
	await _esperar(0.2)
	Engine.time_scale = 1.0
	var z := m._chefe
	var ce: Chefes = z.get_node("Chefe")
	var l := ce.luta
	_checar(m.em_luta and ce.acordado and z.escudo and ce.fase_luta == 1, "entrar na Arena começa a fase 1, com escudo")
	_checar(m.marcas_chefe().size() == 2, "a barra de vida mostra as 2 trocas de fase")
	ce._espera = 99.0

	# relés alternados
	_checar(m.ligar_rele(m._reles[0]) and not z.escudo, "R1 derruba o escudo")
	var v0 := z.vida
	z.levar_dano(100.0)
	_checar(z.vida < v0, "sem escudo leva dano")
	await _esperar(LutaNoFantasma.JANELA + 0.3)
	_checar(z.escudo, "o escudo volta depois de %d s" % LutaNoFantasma.JANELA)
	_checar(l.ajudantes.size() == 2, "quando o escudo volta chegam 2 ajudantes")
	_checar(not m.ligar_rele(m._reles[0]), "o R1 está descansando")
	_checar(m.ligar_rele(m._reles[1]) and not z.escudo and not m._reles[0]["ligado"], "o R2 funciona e o R1 volta a ficar pronto")
	l.janela = 9999.0
	for a in l.ajudantes:
		ce._tirar_ajudante(a)

	# pulso: parado leva, pulando não
	var perto_anel := func() -> bool:
		for a in l._aneis:
			if not is_inf(a["t"]) and a["t"] > 0.0 and absf(lerpf(1.7, LutaNoFantasma.PULSO_RAIO, a["t"] / LutaNoFantasma.PULSO_TEMPO) - l._dist(j)) < 1.0:
				return true
		return false
	l.soltar_golpe("pulso")
	var p1: float = await _passar(h, ce, false, 2.4, perto_anel)
	_checar(is_equal_approx(p1, LutaNoFantasma.PULSO_DANO), "parado, o pulso acerta (%.0f)" % p1)
	l.soltar_golpe("pulso")
	var p2: float = await _passar(h, ce, true, 2.4, perto_anel)
	_checar(p2 == 0.0, "pulando na hora, o pulso passa por baixo (%.0f)" % p2)

	# raio
	l.soltar_golpe("raio")
	await _esperar(0.3)
	_checar(l._raios.size() == LutaNoFantasma.RAIOS[0] and l._raios[0]["disco"].visible, "o raio avisa com um círculo no chão")
	var p3: float = await _passar(h, ce, false, 1.5, func() -> bool: return false)
	_checar(p3 >= LutaNoFantasma.RAIO_DANO, "quem fica no círculo leva o raio (%.0f)" % p3)
	l.soltar_golpe("raio")
	await _esperar(0.3)
	h.vida_jogador = 100.0
	h._t_dano = 99.0
	for k in 100:  # andando sempre, com viradas (cada raio mira de novo)
		var alvo_x := 76.0 + (4.0 if k < 50 else 8.0)
		j.global_position.x = move_toward(j.global_position.x, alvo_x, 4.5 / 60.0)
		j.global_position.z += (4.5 / 60.0) if k > 40 else 0.0
		ce._espera = 99.0
		await physics_frame
	var p4 := 100.0 - h.vida_jogador
	_checar(p4 == 0.0 and l._raios.is_empty(), "saiu do círculo: não leva nada")

	# apoio: chama ajudantes, põe escudo que quebra com tiro, e cura
	l.soltar_golpe("apoio")
	await _esperar(1.6)
	_checar(l.ajudantes.size() == 2 and l.ajudantes.all(func(a: Zumbi) -> bool: return a.escudo_no != null and a.escudo_no.ligado()), "sem ajudantes, o apoio chama 2 e põe escudo neles")
	var aj: Zumbi = l.ajudantes[0]
	var va := aj.vida
	var cheia := aj.escudo_no.carga
	aj.levar_dano_regioes({"tronco": cheia * 0.4})
	_checar(is_equal_approx(aj.vida, va) and aj.escudo_no.ligado() and aj.escudo_no.carga < cheia, "o escudo segura e gasta")
	aj.levar_dano(cheia)
	_checar(is_equal_approx(aj.vida, va) and not aj.escudo_no.ligado(), "o escudo quebra com tiro")
	aj.levar_dano(aj.vida_max * 0.6)
	_checar(aj.vida < va and not aj.morto, "sem escudo ele volta a levar dano")
	var ferida := aj.vida
	l.soltar_golpe("apoio")
	await _esperar(0.1)
	_checar(aj.vida > ferida and aj.vida <= aj.vida_max and aj.escudo_no.ligado(), "o apoio seguinte cura o ferido e protege de novo")
	for k in ceili((EscudoNo.TEMPO + 0.5) * 60.0):
		h.vida_jogador = 100.0  # os ajudantes batem: cair aqui acabaria a luta
		await physics_frame
	_checar(not aj.escudo_no.ligado(), "o escudo acaba com o tempo")
	for a in l.ajudantes:
		ce._tirar_ajudante(a)

	# pedestal não é lugar seguro
	j.global_position = Vector3(76, 0.6, 25.7)
	var p5: float = await _passar(h, ce, false, 2.0, func() -> bool: return false)
	_checar(p5 >= LutaNoFantasma.CHOQUE_DANO and l._dist(j) > 1.9, "ficar no pedestal dá choque e empurra")
	j.global_position = Vector3(76, 0.1, 18)

	# fase 2
	z.levar_dano(1e9)
	await _esperar(0.1)
	_checar(ce.fase_luta == 2 and is_equal_approx(z.vida / z.vida_max, 0.66), "um tiro gigante só leva até a fase 2")
	_checar(ce.golpe == "rugido", "a troca de fase tem uma pausa")
	z.levar_dano(1e9)
	_checar(is_equal_approx(z.vida / z.vida_max, 0.66), "na pausa ele não leva dano")
	await _esperar(LutaNoFantasma.RUGIDO + 0.2)
	_checar(not z.escudo and m._reles[0]["ligado"] and m._reles[1]["ligado"], "fase 2: sem escudo, relés ligados")
	for a in l.ajudantes:
		ce._tirar_ajudante(a)
	ce._espera = 99.0

	# cabos
	var perto_cabo := func() -> bool:
		if l._cabos_t < 0.0:
			return false
		var loc := Basis(Vector3.UP, -l._cabos_ang) * ((j.global_position - z.global_position) * Vector3(1, 0, 1))
		for k in 4:
			var q := Basis(Vector3.UP, -TAU * k / 4.0) * loc
			if q.x > 0.0 and absf(q.z) < 0.95:
				return true
		return false
	j.global_position = Vector3(76, 0.1, 18.0)
	l.soltar_golpe("cabos")
	var p6: float = await _passar(h, ce, false, LutaNoFantasma.CABO_AVISO, perto_cabo)
	_checar(p6 == 0.0, "os cabos avisam antes de dar choque")
	var p7: float = await _passar(h, ce, false, 9.2, perto_cabo)
	_checar(p7 > 0.0, "parado, o cabo pega (%.0f)" % p7)
	_checar(not l._cabos.visible, "os cabos recolhem depois de %d s" % LutaNoFantasma.CABO_TEMPO)
	l.soltar_golpe("cabos")
	var p8: float = await _passar(h, ce, true, 10.5, perto_cabo)
	_checar(p8 == 0.0, "pulando, o cabo passa (%.0f)" % p8)

	# cópias: 3 iguais, a errada solta pacote, ferir o verdadeiro acaba com o truque
	var casa: Vector3 = Missao.CHEFES["no_fantasma"]["pos"]
	l.soltar_golpe("copias")
	await _esperar(0.5)
	_checar(l.copias.size() == 2 and ce.golpe == "copias" and z.global_position.distance_to(casa) > 5.0, "ele sai do pedestal e aparecem 2 cópias")
	_checar(absf(l.copias[0].global_position.y - z.global_position.y) < 0.1 and z.global_position.y < 0.3 and l.copias[0].has_node("Placa"), "os 3 ficam no chão, com a mesma placa")
	l.copias[0].levar_dano(1e6)
	await _esperar(0.1)
	_checar(l.copias.size() == 1 and l.pacotes.size() == 1, "derrubar a cópia solta um pacote")
	z.levar_dano(z.vida_max * (LutaNoFantasma.COPIAS_DANO + 0.01))
	await _esperar(0.1)
	_checar(l.copias.is_empty() and ce.golpe == "" and z.global_position.distance_to(casa) < 0.6, "ferir o verdadeiro acaba com o truque e ele volta")
	l.soltar_golpe("copias")
	await _esperar(0.2)
	l._deve_copias = false
	for k in ceili(LutaNoFantasma.COPIAS_TEMPO * 60.0):
		h.vida_jogador = 100.0
		await physics_frame
	_checar(l.copias.is_empty() and z.global_position.distance_to(casa) < 0.6, "sozinho, o truque acaba em %d s" % LutaNoFantasma.COPIAS_TEMPO)
	l.limpar_golpes()
	ce._espera = 99.0
	j.global_position = Vector3(76, 0.1, 18.0)

	# pacotes
	l.soltar_golpe("pacotes")
	_checar(l.pacotes.size() == LutaNoFantasma.PACOTES[1], "fase 2 solta %d pacotes" % LutaNoFantasma.PACOTES[1])
	h.vida_jogador = 50.0
	h._t_dano = 0.0
	var pc: PacoteNo = l.pacotes[0]
	main.atirador._aplicar_alvos({pc: {"dano": 9999.0, "cabeca": false, "ponto": pc.centro(), "forca": 1.0, "regioes": {"tronco": 9999.0}, "dir": Vector3.FORWARD}}, j.global_position)
	_checar(l.pacotes.size() == LutaNoFantasma.PACOTES[1] - 1 and h.vida_jogador >= 59.9, "derrubar o pacote devolve vida")
	var d0: float = l.pacotes[0].global_position.distance_to(j.global_position)
	await _esperar(0.6)
	_checar(not l.pacotes.is_empty() and l.pacotes[0].global_position.distance_to(j.global_position) < d0 - 1.0, "o outro persegue o jogador")
	var p9: float = await _passar(h, ce, false, 6.0, func() -> bool: return false)
	_checar(l.pacotes.is_empty(), "o pacote acaba (bateu ou sumiu; dano %.0f)" % p9)

	# cair na fase 2 volta na fase 2
	h._t_dano = 99.0
	h.ferir_jogador(9999.0, z)
	await _esperar(0.3)
	_checar(not m.em_luta, "cair acaba a luta")
	j.global_position = Vector3(50, 0.1, 45)
	await _esperar(Horda.TEMPO_CAIDO + 1.0)
	z = m._chefe
	ce = z.get_node("Chefe")
	l = ce.luta
	_checar(ce.fase_luta == 2 and is_equal_approx(z.vida / z.vida_max, 0.66) and not z.escudo, "o Nó volta no começo da fase 2")
	z._nascendo = 0.0
	j.global_position = Vector3(76, 0.1, 18)
	await _esperar(0.3)
	Engine.time_scale = 1.0
	_checar(m.em_luta, "entrar de novo recomeça a luta")

	# ele usa os golpes sozinho
	for k in 60 * 40:
		h.vida_jogador = 100.0
		await physics_frame
	_checar(l.feitos.has("cabos") and l.feitos.has("pacotes") and l.feitos.has("pulso") and l.feitos.has("raio") and l.feitos.has("apoio") and l.feitos.has("copias"), "a fase 2 usa os 6 golpes (%s)" % str(l.feitos))

	# fase 3
	z.levar_dano(1e9)
	await _esperar(LutaNoFantasma.RUGIDO + 0.2)
	_checar(ce.fase_luta == 3 and l.feitos.size() == 6, "fase 3")
	var travou := false
	for k in 60 * 45:
		h.vida_jogador = 100.0
		await physics_frame
		if ce.golpe == "trava":
			travou = true
			break
	_checar(travou and z.mult_dano == 2.0 and ce._rosto == "pong", "a Pong trava o Nó: dano x2")
	await _esperar(LutaNoFantasma.TRAVA + 0.2)
	_checar(z.mult_dano == 1.0, "a trava acaba")

	# final
	z.levar_dano(1e9)
	await _esperar(0.1)
	_checar(not z.morto and ce.golpe == "final", "com 1% da vida a Pong segura ele")
	_checar(not ce.usar(), "de longe não puxa a Pong")
	await _esperar(LutaNoFantasma.FINAL_TEMPO + 0.2)
	_checar(absf(z.vida / z.vida_max - LutaNoFantasma.FINAL_VOLTA) < 0.01, "demorou: ele se solta com %d%%" % int(LutaNoFantasma.FINAL_VOLTA * 100))
	await _esperar(1.5)
	z.levar_dano(1e9)
	await _esperar(0.1)
	j.global_position = Vector3(76, 0.1, 24.2)
	await _esperar(0.05)
	_checar(ce.usar() and j.travado, "perto do pedestal, E começa a puxar")
	var t_qte := Time.get_ticks_msec()
	while m._qte.carencia > 0.0 and Time.get_ticks_msec() - t_qte < 5000:
		await process_frame  # no começo do QTE as teclas ainda não contam
	for k in LutaNoFantasma.FINAL_VEZES:
		m._qte.apertar(KEY_E)
	await _esperar(0.2)
	_checar(z.morto and not j.travado and not m.em_luta, "puxou: vence a luta")
	var sobras := 0
	for n in h.get_children():
		if n is PacoteNo or String(n.name).begins_with("RaioNo") or String(n.name).begins_with("FeixeNo"):
			sobras += 1
	_checar(sobras == 0, "não sobra golpe na Arena")
	Engine.time_scale = 1.0
	await _esperar(Missao.ESPERA_PING + 6.0)
	_checar(is_instance_valid(m.ping) and is_instance_valid(m.pong), "Ping e Pong saem")
	m.desligar()
	main._sair_do_teste()
	await process_frame
	print("teste_luta_no_fantasma: %d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas > 0 else 0)
