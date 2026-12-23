extends SceneTree
## Teste do telefone do Ramal: godot --headless --path . --fixed-fps 60 -s tests/teste_ramal.gd
## Fio mole (pendurado, balançando), lançamento que puxa, os três desvios (lado, agachar, parede),
## pula-corda (pular salva), interrupção por tiro e o que sobra quando o braço solta.

const F := FoneRamal.Fase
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


## Ramal novo na origem olhando para o jogador, que fica a "dist" metros (de vida cheia).
func _novo(dist: float, fisica := false) -> Zumbi:
	for v in h.vivos:
		if is_instance_valid(v):
			v.queue_free()
	h.vivos.clear()
	await _quadros(2)
	j.set_physics_process(fisica)
	j._agachar(false)
	j.global_position = Vector3(0, 0.05, -dist)
	j.velocity = Vector3.ZERO
	h.vida_jogador = 100.0
	h._t_dano = 99.0
	FoneRamal._livre_em = 0.0
	var z := h.nascer(ModeloZumbi.Tipo.RAMAL, false, Vector3(0, 0.05, 0))
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.fone._espera_lance = 0.0
	z.fone._espera_varre = 0.0
	return z


## Lança em quem anda a "antes" e, "reage" segundos depois do aviso, passa a andar a "depois". Pegou?
func _lance_em(antes: Vector3, depois: Vector3, reage: float) -> bool:
	var z := await _novo(5.0)
	var f := z.fone
	await _ate(func() -> bool: return f.fase == F.GIRO, 1.0)
	# começa atrás para estar na frente dele na hora do lançamento
	j.global_position -= antes * FoneRamal.T_GIRO
	var t := -1.0
	while f.fase in [F.GIRO, F.LANCE]:
		if f.fase == F.LANCE:
			t = maxf(t, 0.0) + 1.0 / 60.0
		j.global_position += (depois if t > reage else antes) / 60.0
		await physics_frame
	return f.fase == F.PUXA


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var lista: Array = []
	for p in [["spawn_jogador", 0.0, -4.0], ["ponto_nascimento", 0.0, 8.0], ["parede", 0.0, 3.0]]:
		lista.append([p[0], p[1], p[2]])
	for gx in range(-5, 6):
		for gz in range(-5, 6):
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

	# ---- fio mole
	var z := await _novo(9.0)
	var f := z.fone
	f._espera_lance = 99.0
	var menor := INF
	var maior := -INF
	var alto := -INF
	for k in 150:
		await physics_frame
		if k < 40:
			continue
		var l := z.global_transform.affine_inverse() * f._p[FoneRamal.NOS - 1]
		menor = minf(menor, l.z)
		maior = maxf(maior, l.z)
		alto = maxf(alto, l.y)
	_confere(alto < 0.8, "andando, o fone fica pendurado, não apontado para a frente (altura máxima %.2f m)" % alto)
	_confere(maior - menor > 0.08, "e balança com o passo (%.0f cm)" % ((maior - menor) * 100.0))
	_confere(f._p[0].distance_to(f._punho().origin) < 0.1, "o fio sai da manga")

	# ---- pegou: machuca pouco, puxa e emenda o pula-corda
	z = await _novo(5.0, true)
	f = z.fone
	_confere(await _ate(func() -> bool: return f.fase == F.GIRO, 1.0), "de longe, gira o fone em cima da cabeça")
	_confere(await _ate(func() -> bool: return f.fase == F.LANCE, 2.0) and h.vida_jogador == 100.0 and f._faixa.visible, "trava a mira e mostra a faixa antes de lançar")
	_confere(await _ate(func() -> bool: return f.fase == F.PUXA, 1.5), "parado na faixa, o fone pega")
	_confere(is_equal_approx(h.vida_jogador, 88.0), "o fone tira 12 (vida %.0f)" % h.vida_jogador)
	await _ate(func() -> bool: return f.fase != F.PUXA, 3.0)
	var perto := j.global_position.distance_to(z.global_position)
	_confere(perto < 2.0, "puxa até perto dele (%.1f m)" % perto)
	_confere(await _ate(func() -> bool: return f.fase == F.VARRE_AVISO, 1.5), "e emenda o pula-corda")
	await _ate(func() -> bool: return f.fase == F.SOLTO, 2.0)
	_confere(is_equal_approx(h.vida_jogador, 64.0), "quem não pula leva mais 24 (vida %.0f)" % h.vida_jogador)

	# ---- sair de lado
	z = await _novo(5.0)
	f = z.fone
	await _ate(func() -> bool: return f.fase == F.LANCE, 3.0)
	j.global_position.x = 2.3
	_confere(await _ate(func() -> bool: return f.fase == F.CRAVADO, 1.5) and h.vida_jogador == 100.0, "sair da faixa evita o fone")
	_confere(z.mult_dano == FoneRamal.MULT_ABERTO, "errou: leva x1,5")
	var onde := z.global_position
	_confere(await _ate(func() -> bool: return f.fase == F.TONTO, 2.5), "o fone volta na cara dele")
	_confere(z.global_position.distance_to(onde) < 0.2, "e ele não anda nesse tempo")
	await _ate(func() -> bool: return f.fase == F.SOLTO, 2.0)
	_confere(z.mult_dano == 1.0, "depois volta ao normal")

	# ---- quem anda reto é pego; quem reage ao aviso escapa
	const ANDA := Jogador.VEL_ANDAR
	const CORRE := Jogador.VEL_CORRER
	for c: Array in [["andando de lado", Vector3(ANDA, 0, 0)], ["correndo de lado", Vector3(CORRE, 0, 0)],
			["andando para trás", Vector3(0, 0, -ANDA)], ["andando na diagonal", Vector3(-3.2, 0, -3.2)]]:
		_confere(await _lance_em(c[1], c[1], 0.0), "%s sem mudar, o fone pega" % c[0])
	_confere(await _lance_em(Vector3(ANDA, 0, 0), Vector3.ZERO, 0.2), "andava e só para 0,2 s depois do aviso: ainda pega")
	_confere(not await _lance_em(Vector3(ANDA, 0, 0), Vector3(-ANDA, 0, 0), 0.25), "andava e volta 0,25 s depois do aviso: escapa")
	_confere(not await _lance_em(Vector3.ZERO, Vector3(CORRE, 0, 0), 0.2), "parado, sai correndo 0,2 s depois do aviso: escapa")
	_confere(await _lance_em(Vector3.ZERO, Vector3(2.0, 0, 0), 0.0), "um passo de lado não salva: cai no raio de acerto")

	# ---- agachar
	z = await _novo(5.0)
	f = z.fone
	await _ate(func() -> bool: return f.fase == F.LANCE, 3.0)
	j._agachar(true)
	await _ate(func() -> bool: return f.fase != F.LANCE, 1.5)
	_confere(f.fase == F.CRAVADO and h.vida_jogador == 100.0, "agachado, o fone passa por cima")

	# ---- parede
	z = await _novo(5.0)
	f = z.fone
	j.global_position = Vector3(0, 0.05, 5.5)
	_confere(not f.linha_livre(j.global_position), "parede no caminho: não lança")
	await _ate(func() -> bool: return f.fase == F.GIRO, 1.0)
	_confere(f.fase == F.SOLTO, "e ele continua andando")
	f.comecar("lanca", Vector3(0, 0, 8))
	_confere(f._fim_lance.z < 3.0, "lançado contra a parede, o fone para nela")

	# ---- pula-corda
	z = await _novo(1.6)
	f = z.fone
	_confere(await _ate(func() -> bool: return f.fase == F.VARRE_AVISO, 1.0) and h.vida_jogador == 100.0, "de perto, avisa com o anel no chão")
	await _ate(func() -> bool: return f.fase == F.VARRE, 1.5)
	j.global_position.y = 0.5
	await _ate(func() -> bool: return f.fase != F.VARRE, 1.5)
	_confere(h.vida_jogador == 100.0, "pular salva do pula-corda")
	z = await _novo(1.6)
	f = z.fone
	await _ate(func() -> bool: return f.fase == F.VOLTA, 3.0)
	_confere(is_equal_approx(h.vida_jogador, 76.0), "ficar no chão leva uma vez só (vida %.0f)" % h.vida_jogador)

	for c: Array in [["andar para trás não salva", Jogador.VEL_ANDAR, true], ["correr salva", Jogador.VEL_CORRER, false]]:
		z = await _novo(1.7)
		f = z.fone
		await _ate(func() -> bool: return f.fase == F.VARRE_AVISO, 1.0)
		while f.fase in [F.VARRE_AVISO, F.VARRE]:
			j.global_position.z -= float(c[1]) / 60.0
			await physics_frame
		_confere((h.vida_jogador < 100.0) == c[2], "no pula-corda, %s (vida %.0f)" % [c[0], h.vida_jogador])

	# ---- tiro corta
	z = await _novo(5.0)
	f = z.fone
	z.vida = 900.0
	z.vida_max = 100.0
	await _ate(func() -> bool: return f.fase == F.GIRO, 1.0)
	z.levar_dano_regioes({"tronco": 5.0})
	_confere(f.fase == F.GIRO, "um arranhão não corta")
	z.levar_dano_regioes({"tronco": 20.0})
	_confere(f.fase == F.TONTO, "tiro no peito corta a ligação")
	z = await _novo(6.5, true)
	f = z.fone
	z.vida = 900.0
	await _ate(func() -> bool: return f.fase == F.PUXA, 3.0)
	await _quadros(6)
	z.levar_dano_regioes({"braco_e": 1.0})
	_confere(f.fase == F.TONTO and not f.minha_presa, "tiro no fio solta quem está preso")
	await _quadros(12)
	var p0 := j.global_position
	await _quadros(12)
	_confere(p0.distance_to(j.global_position) < 0.05, "solto, o jogador para de ser puxado")

	# ---- o braço solta
	z = await _novo(5.0)
	f = z.fone
	await _ate(func() -> bool: return f.fase == F.GIRO, 1.0)
	z.soltar("braco_e", Vector3.RIGHT)
	_confere(not z.fone_ativo() and not f.ocupado(), "sem o braço, acabou o telefone")
	_confere(Zumbi.pecas.ativas() > 0, "e o braço cai no chão")
	z.global_position = Vector3(0, 0.05, -4.0)
	_confere(await _ate(func() -> bool: return h.vida_jogador < 100.0, 3.0), "mas a patada continua")
	z.levar_dano(99999.0)
	await _quadros(10)
	print("RAMAL: %d falha(s)" % _erros)
	quit(_erros)
