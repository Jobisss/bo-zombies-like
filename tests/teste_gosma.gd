extends SceneTree
## Teste do ataque de longe do Gotejador: godot --headless --path . --fixed-fps 60 -s tests/teste_gosma.gd
## Mantém distância, joga a bola (dano, passo lento, poça), quem reage escapa, leque, parede e chefe da história.

const F := GosmaGotejador.Fase
var _erros := 0
var h: Horda
var j: Jogador


func _confere(cond: bool, msg: String) -> void:
	print("  ok  " if cond else "  FALHOU  ", msg)
	_erros += 0 if cond else 1


func _quadros(n: int) -> void:
	for k in n:
		await physics_frame
	await process_frame


func _ate(cond: Callable, seg: float) -> bool:
	for k in int(seg * 60):
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _novo(dist: float) -> Zumbi:
	for v in h.vivos:
		if is_instance_valid(v):
			v.queue_free()
	h.vivos.clear()
	h.pocas.clear()
	await _quadros(2)
	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, -dist * 0.5)
	j.lento = 0.0
	h.vida_jogador = 100.0
	h._t_dano = 99.0
	h._t_gosma = 0.0
	h.gosma_vezes.clear()
	var z := h.nascer(ModeloZumbi.Tipo.GOTEJADOR, false, Vector3(0, 0.05, dist * 0.5))
	z.global_position = Vector3(0, 0.05, dist * 0.5)
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.gosma._espera = 0.0
	return z


## Ataca quem anda a "antes" e, "reage" segundos depois de o círculo aparecer, anda a "depois". Pegou?
func _bola_em(antes: Vector3, depois: Vector3, reage: float, leque := false) -> bool:
	var z := await _novo(7.0)
	var g := z.gosma
	g._ataques = GosmaGotejador.LEQUE_CADA - 1 if leque else 0
	await _ate(func() -> bool: return g.fase == F.MIRA, 1.0)
	j.global_position -= antes * GosmaGotejador.T_MIRA
	var t := -1.0
	for k in 180:
		if g.fase == F.JOGA and t < 0.0:
			t = 0.0
		if t >= 0.0:
			t += 1.0 / 60.0
			if g.bolas.all(func(b: Dictionary) -> bool: return b["caiu"]):
				break
		j.global_position += (depois if t > reage else antes) / 60.0
		await physics_frame
	return h.vida_jogador < 100.0


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var lista: Array = []
	for p in [["spawn_jogador", 0.0, -4.0], ["ponto_nascimento", 0.0, 8.0], ["parede", 20.0, 0.0]]:
		lista.append([p[0], p[1], p[2]])
	for gx in range(-14, 15):
		for gz in range(-14, 15):
			lista.append(["chao", gx * 2.0, gz * 2.0])
	main.construtor.importar({"pecas": lista.map(func(p: Array) -> Dictionary: return {"id": p[0], "x": p[1], "y": 0.0,
		"z": p[2], "giro": 0.0, "sx": 2.5 if p[0] == "parede" else 1.0, "sy": 1.0, "sz": 1.0, "variante": 0, "cor": "",
		"textura": "", "rotulo": "", "preco": 0, "degraus": 12})})
	main._entrar_no_teste()
	await _quadros(3)
	h = main.horda
	j = main.jogador
	await _ate(func() -> bool: return h.nav_pronta, 15.0)
	h.ligada = false

	# ---- acerta quem fica parado
	var z := await _novo(7.0)
	var g := z.gosma
	_confere(await _ate(func() -> bool: return g.fase == F.MIRA, 1.0), "de longe, levanta a bola")
	_confere(await _ate(func() -> bool: return not g.bolas.is_empty(), 1.0) and h.vida_jogador == 100.0, "joga, e o círculo avisa antes do dano")
	await _quadros(1)
	_confere(g._mm_aneis.visible_instance_count == 1, "um círculo no chão")
	await _ate(func() -> bool: return h.vida_jogador < 100.0, 1.5)
	_confere(is_equal_approx(h.vida_jogador, 100.0 - GosmaGotejador.DANO), "parado leva pouco dano (vida %.0f)" % h.vida_jogador)
	_confere(j.lento > 1.0 and h._hud_gosma.visible, "fica lento e com gosma na tela")
	_confere(not h.pocas.any(func(p: Dictionary) -> bool: return p["pos"].distance_to(j.global_position) < 1.0), "deixa nada embaixo de quem levou")

	# ---- desvio
	const ANDA := Jogador.VEL_ANDAR
	_confere(await _bola_em(Vector3(ANDA, 0, 0), Vector3(ANDA, 0, 0), 0.0), "andar de lado sem mudar: pega")
	_confere(await _bola_em(Vector3(0, 0, -ANDA), Vector3(0, 0, -ANDA), 0.0), "andar para trás: pega")
	_confere(not await _bola_em(Vector3(ANDA, 0, 0), Vector3(-ANDA, 0, 0), 0.25), "voltar 0,25 s depois do aviso: escapa")
	_confere(not await _bola_em(Vector3.ZERO, Vector3(ANDA, 0, 0), 0.25), "parado, sair andando 0,25 s depois: escapa")
	_confere(await _bola_em(Vector3.ZERO, Vector3(ANDA, 0, 0), 0.25, true), "no leque, sair de lado não basta")
	_confere(is_equal_approx(h.vida_jogador, 100.0 - GosmaGotejador.DANO), "e o leque pega uma vez só (vida %.0f)" % h.vida_jogador)
	_confere(not await _bola_em(Vector3.ZERO, Vector3(0, 0, -ANDA), 0.25, true), "ir para trás escapa do leque")

	# ---- distância
	for d: float in [3.0, 13.0]:
		z = await _novo(d)
		z.gosma._espera = 99.0
		var de := z.global_position
		await _quadros(300)
		var fim := z.global_position.distance_to(j.global_position)
		_confere(fim > 4.0 and fim < 9.6, "a %.0f m do jogador ela vai para %.1f m" % [d, fim])
		_confere(z.global_position.distance_to(de) > 2.0, "e não fica parada")
	z = await _novo(1.0)
	_confere(await _ate(func() -> bool: return h.vida_jogador < 100.0, 2.0), "colado nela, leva patada")

	# ---- tonta para; parede protege
	z = await _novo(7.0)
	await _ate(func() -> bool: return z.gosma.fase == F.MIRA, 1.0)
	z.pulso_sonoro(j.global_position)
	await _quadros(3)
	_confere(z.gosma.fase == F.ANDA and z.gosma.bolas.is_empty(), "tonta, ela larga a bola")
	z = await _novo(7.0)
	z.set_physics_process(false)
	z.global_position = Vector3(20, 0.05, 3.0)
	j.global_position = Vector3(20, 0.05, -1.0)
	await _quadros(60)
	_confere(z.gosma.fase == F.ANDA and h.vida_jogador == 100.0, "parede no meio: não joga")
	z.gosma.comecar("bola", j.global_position)
	await _quadros(80)
	_confere(h.vida_jogador == 100.0 and z.gosma.bolas.is_empty(), "jogada contra a parede, estoura nela")

	# ---- em bando: se revezam, e a segunda bola não renova o passo lento
	z = await _novo(7.0)
	var outra := h.nascer(ModeloZumbi.Tipo.GOTEJADOR, false, Vector3(3, 0.05, 3.5))
	outra._nascendo = 0.0
	outra.gosma._espera = 0.0
	await _ate(func() -> bool: return z.gosma.atacando() or outra.gosma.atacando(), 2.0)
	await _quadros(20)
	_confere(z.gosma.atacando() != outra.gosma.atacando(), "duas delas: uma espera a outra jogar")
	(z if z.gosma.atacando() else outra).levar_dano(99999.0)
	await _quadros(120)
	_confere(not z.gosma.atacando() and not outra.gosma.atacando() and z.gosma._ataques + outra.gosma._ataques <= 1,
		"a que jogou morreu: a outra continua esperando a vez")
	z = await _novo(7.0)
	var turma: Array[Zumbi] = [z, h.nascer(ModeloZumbi.Tipo.GOTEJADOR, false, Vector3(3, 0.05, 3.5))]
	for x: float in [-3.0, 6.0]:
		turma.append(h.nascer(ModeloZumbi.Tipo.GOTEJADOR, false, Vector3(x, 0.05, 3.5)))
	var leques := 0
	for k in 1500:
		await physics_frame
		for q in turma:
			leques += 1 if q.gosma.bolas.size() > 1 and q.gosma.bolas.all(func(b: Dictionary) -> bool: return not b["caiu"]) else 0
	_confere(turma.all(func(q: Zumbi) -> bool: return q.gosma._ataques >= 1), "em turma, todas têm a vez (%s)" % [turma.map(func(q: Zumbi) -> int: return q.gosma._ataques)])
	_confere(turma.reduce(func(n: int, q: Zumbi) -> int: return n + q.gosma._ataques, 0) <= 7, "e juntas jogam uma vez a cada %.0f s" % GosmaGotejador.ESPERA_ENTRE)
	_confere(leques == 0, "em turma não tem leque")
	h._t_gosma = 0.0
	j.lento = 0.0
	h.gosma_acertou(1.5, 2.0)
	j.lento = 0.0
	h.gosma_acertou(1.5, 2.0)
	_confere(j.lento == 0.0, "logo depois de um passo lento, a próxima bola só machuca")

	# ---- janela com tábuas: só arranca se não vê o jogador
	var jan: Dictionary = {"tabuas": 4, "xf": Transform3D(Basis(), Vector3(0, 0, 3.6)), "w": 1.4}
	var bar := Barricadas.new()
	bar.horda = h
	bar.janelas.append(jan)
	z = await _novo(7.0)
	z.set_physics_process(false)
	await _quadros(20)
	bar._physics_process(0.01)
	_confere(z.na_janela == Vector3.INF, "perto de uma janela e vendo o jogador, não para nas tábuas")
	z.gosma._ve = false
	bar._physics_process(0.01)
	_confere(z.na_janela != Vector3.INF, "sem ver o jogador, arranca as tábuas")
	bar.free()

	# ---- morreu com a bola no ar; chefe da história
	z = await _novo(7.0)
	await _ate(func() -> bool: return not z.gosma.bolas.is_empty(), 2.0)
	z.levar_dano(99999.0)
	await _quadros(80)
	_confere(h.vida_jogador < 100.0, "a bola que já saiu ainda cai")
	z = await _novo(7.0)
	var chefe := Node.new()
	chefe.name = "Chefe"
	z.add_child(chefe)
	await _quadros(90)
	_confere(z.gosma.fase == F.ANDA and z.velocidade() == GosmaGotejador.VEL_CHEFE, "vestida de chefe da história, não joga bola")
	print("GOSMA: %d falha(s)" % _erros)
	quit(_erros)
