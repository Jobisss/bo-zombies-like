extends SceneTree
## Teste das armas novas: godot --headless --path . -s tests/teste_armas_novas.gd
## Ping & Pong (tiros alternando entre as mãos, contador de cada pistola, recarga) e
## Katana Fibra (varrida curta que empurra, golpe carregado que corta o membro mirado,
## sem munição), com tiros de verdade em criaturas da Estase.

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
	var lista: Array = []
	for gx in range(-4, 5):
		for gz in range(-4, 5):
			lista.append(_peca("chao", gx * 2.0, 0.0, gz * 2.0))
	lista.append(_peca("spawn_jogador", 0.0, 0.05, 0.0))
	lista.append(_peca("ponto_nascimento", 0.0, 0.05, 7.0))
	c.importar({"pecas": lista})
	main._entrar_no_teste()
	await _quadros(3)
	var h: Horda = main.horda
	h.ligada = false
	var j: Jogador = main.jogador
	j.global_position = Vector3(0, 0.05, 0)
	j.set_physics_process(false)
	var a: Atirador = main.atirador
	var ipp := a.indice_de("pingpong")
	var ik := a.indice_de("katana")
	_confere(ipp >= 0 and ik >= 0, "Ping & Pong e Katana Fibra estão em armas.json")
	for i in a.possui.size():
		a.possui[i] = true

	print("Ping & Pong:")
	a.trocar_para(ipp)
	await _quadros(2)
	_confere(a._pp.size() == 2, "duas pistolas na mão")
	_confere(str(a.balas_pingpong()) == "[12, 12]", "cada pistola começa com 12 (%s)" % [a.balas_pingpong()])
	var tris := ModeloPingPong.contar_triangulos(ModeloPingPong.malha(ModeloPingPong.PING))
	_confere(tris < 1500, "modelo leve (%d triângulos por pistola)" % tris)
	a.armas[ipp]["disp_quadril"] = 0.0
	a.armas[ipp]["bloom"] = 0.0
	var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(0, 0.05, -3.0))
	z.vida_max = 200.0  # limite do braço = 70 (3 tiros de 30)
	z.vida = 200.0
	z.set_physics_process(false)
	z.rotation.y = PI  # de frente para o jogador (braços esticados para ele)
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	await _quadros(4)
	_confere(a.mao_da_vez() == 0, "primeiro tiro sai da Ping (direita)")
	a._disparar()
	_confere(str(a.balas_pingpong()) == "[11, 12]" and a.mao_da_vez() == 1, "depois vai a Pong (%s)" % [a.balas_pingpong()])
	var cano_ping := a._cano.position
	a._cooldown = 0.0
	a._disparar()
	_confere(str(a.balas_pingpong()) == "[11, 11]" and a._cano.position.x < cano_ping.x - 0.3, "Pong atira pela mão esquerda (%s)" % [a.balas_pingpong()])
	# tiro de verdade no braço direito da criatura
	var sk := z._esq.global_transform
	var braco := sk * (z._esq.get_bone_global_pose(ModeloZumbi.Osso.BRACO_D) * Vector3(0, -0.04, -0.3))
	j.olhar_para(braco)
	await _quadros(1)
	var vida0 := z.vida
	a._cooldown = 0.0
	a._disparar()
	_confere(float(z.dano_membro.get("braco_d", 0.0)) > 0.0, "tiro mirado no braço acerta o braço (região pelo osso)")
	_confere(z.vida < vida0, "e tira vida (%.0f -> %.0f)" % [vida0, z.vida])
	a._cooldown = 0.0
	a._disparar()
	a._cooldown = 0.0
	a._disparar()
	_confere(z.soltos.has("braco_d"), "três tiros arrancam o braço")
	a.municao[ipp]["pente"] = 0
	a._trocando = 0.0
	a.recarregar()
	_confere(a.recarregando, "pente vazio recarrega")
	await create_timer(2.0).timeout
	_confere(str(a.balas_pingpong()) == "[12, 12]", "recarga enche as duas (%s)" % [a.balas_pingpong()])

	print("Katana Fibra:")
	a.trocar_para(ik)
	await _quadros(2)
	_confere(a.infinita() and not a.precisa_municao(ik), "katana não usa munição")
	a.recarregar()
	_confere(not a.recarregando, "katana não recarrega")
	var tk := ModeloPingPong.contar_triangulos(ModeloKatana.malha())
	_confere(tk < 1500, "modelo leve (%d triângulos)" % tk)
	var z2 := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(0.6, 0.05, -1.4))
	var z3 := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(-0.7, 0.05, -1.3))
	for q in [z2, z3]:
		q.vida_max = 500.0
		q.vida = 500.0
		q.set_physics_process(false)
		q.rotation.y = PI
		q._nascendo = 0.0
		q._visual.position.y = 0.0
	await _quadros(3)
	j.olhar_para(Vector3(0, 1.0, -3.0))
	await _quadros(1)
	a._cooldown = 0.0
	a.golpe_katana(false, true)
	_confere(z2.vida < 500.0 and z3.vida < 500.0, "varrida pega as duas da frente (%.0f, %.0f)" % [z2.vida, z3.vida])
	_confere(z2.empurrao.length() > 2.0, "e empurra para longe (%.1f)" % z2.empurrao.length())
	# golpe carregado mirando a perna da z2
	var sk2 := z2._esq.global_transform
	var perna := sk2 * (z2._esq.get_bone_global_pose(ModeloZumbi.Osso.PERNA_E) * Vector3(0, -0.2, 0))
	j.olhar_para(perna)
	await _quadros(1)
	a._cooldown = 0.0
	a.golpe_katana(true)
	_confere(a.golpe_nome == "cima_baixo" and not z2.soltos.has("perna_e"), "golpe carregado é o de cima para baixo e só acerta quando a lâmina desce")
	for k in 40:
		a._processar_katana(0.016, false)
	_confere(z2.soltos.has("perna_e") and z2.rastejando, "golpe carregado na perna corta a perna (rasteja)")
	_confere(not z2.soltos.has("braco_e"), "e só ela")
	_confere(a.sujeira_katana > 0.3, "lâmina fica suja de sangue (%.2f)" % a.sujeira_katana)
	var suja := a.sujeira_katana
	await create_timer(1.0).timeout
	_confere(a.sujeira_katana < suja, "e vai se limpando (%.2f)" % a.sujeira_katana)
	print("Katana: combo e dash")
	a.combo_katana = 0
	var fortes := 0
	for k in 10:
		a._cooldown = 0.0
		a.golpe_katana(false)
		if a._golpe_forte:
			fortes += 1
			_confere(k == 4 or k == 9, "o golpe forte é o 5º e o 10º (corte %d)" % (k + 1))
		a._golpe_t = -1.0
	_confere(fortes == 2, "a cada 5 cortes, 1 forte (%d)" % fortes)
	var z4 := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(0.2, 0.05, -2.0))
	z4.vida_max = 2000.0
	z4.vida = 2000.0
	z4.set_physics_process(false)
	z4._nascendo = 0.0
	j.global_position = Vector3(0, 0.05, 0)
	j.olhar_para(Vector3(0, 1.0, -5.0))
	j.set_physics_process(true)
	await _quadros(2)
	a.dash_recarga = 0.0
	var antes := j.global_position
	a.katana_dash()
	_confere(j.em_dash() and j.invulneravel(), "dash: jogador dispara e não leva dano")
	for k in 30:
		await physics_frame
		a._processar_katana(1.0 / 60.0, false)
	var andou := antes.distance_to(j.global_position)
	_confere(andou > 3.5, "dash leva o jogador longe (%.1f m), atravessando a criatura" % andou)
	_confere(z4.vida < 2000.0, "quem estava no caminho levou o corte (%.0f)" % z4.vida)
	_confere(a.dash_recarga > 0.0, "dash tem recarga")
	j.set_physics_process(false)
	var nomes := {}
	var ultimo := "diagonal_sobe"
	for k in 40:
		ultimo = GolpesKatana.proximo(ultimo)
		nomes[ultimo] = true
	_confere(nomes.size() == 4 and GolpesKatana.GOLPES.size() == 5, "5 cortes: 4 rápidos que se alternam + o de cima para baixo")
	var parado := Quaternion.from_euler(a.ROT_KATANA)
	var p0: Array = GolpesKatana.pose("direita_esquerda", 0.2, parado, Atirador.GIRO_KATANA)
	var p1: Array = GolpesKatana.pose("direita_esquerda", 0.62, parado, Atirador.GIRO_KATANA)
	_confere((p0[0] as Vector3).x - (p1[0] as Vector3).x > 0.35, "varrida leva a mão da direita para a esquerda da tela")
	await _quadros(30)

	print("\n%s (%d erros)" % ["PASSOU" if _erros == 0 else "FALHOU", _erros])
	quit(1 if _erros > 0 else 0)
