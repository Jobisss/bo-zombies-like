extends SceneTree
## godot --headless --path . --fixed-fps 60 -s tests/teste_cafeteira.gd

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


func _parede(pai: Node, centro: Vector3) -> StaticBody3D:
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(4.2, 3.0, 0.16)
	forma.shape = caixa
	parede.add_child(forma)
	pai.add_child(parede)
	parede.global_position = centro
	return parede


func _zumbi(main: Node, pos: Vector3, vida: float) -> Zumbi:
	var z: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, pos)
	z.vida_max = vida
	z.vida = vida
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.set_physics_process(false)
	return z


func _tirar(main: Node, lista: Array) -> void:
	for z in lista:
		main.horda.vivos.erase(z)
		z.queue_free()


## Tiro de pistola certeiro no tronco, sem a dispersão.
func _dano_pistola(a: Atirador, z: Zumbi) -> float:
	var antes := z.vida
	var alvos := {}
	Atirador._somar_alvo(alvos, z, "tronco", 20.0, z.centro(), Vector3.FORWARD)
	a._aplicar_alvos(alvos, z.centro() + Vector3.BACK * 3.0, 0.0, "pistola")
	return antes - z.vida


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas: Array = []
	for x in range(-3, 4):
		for z in range(-7, 3):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	pecas.append(_peca("spawn_jogador", 0.0, 0.0))
	pecas.append(_peca("ponto_nascimento", 3.0, 6.0))
	pecas.append(_peca("bau_gato", 3.5, 1.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(5)
	main.horda.ligada = false
	var a: Atirador = main.atirador
	var j: Jogador = main.jogador
	var caixa: CaixaBitonet = main.loja.caixa
	var id := a.indice_de(Atirador.ID_CAFE)
	_confere(id >= 0 and caixa != null and id in caixa.sorteio, "a Xícara entra no sorteio da Caixa da Bitonet")
	if id < 0 or caixa == null:
		quit(1)
		return
	var antigo := [{"id": "pistola"}]
	Armas._acrescentar_armas_novas(antigo)
	_confere(antigo.any(func(arma: Dictionary) -> bool: return arma["id"] == Atirador.ID_CAFE), "catálogo antigo recebe a arma")
	_confere(CaixaBitonet.raridade(a.armas[id]) == "incomum", "raridade incomum")
	caixa.estado = "esperando"
	caixa.sorteada = id
	_confere(caixa.usar({"bau": caixa.ativo}, func(_valor: int) -> bool: return true) and a.indice == id,
		"retirar da caixa já equipa com a xícara cheia")
	var modelo := a._vista_cafe
	var cafe := a._efeito_cafe
	var tri := 0
	for no: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		if no.mesh:
			tri += no.mesh.get_faces().size() / 3
	_confere(tri < 5000 and modelo.copo.get_node("Liquido").visible and a.pente() == 1,
		"xícara de gato cheia e cafeteira italiana (%d triângulos)" % tri)
	for som in ["cafe_encher", "cafe_quebra", "cafe_escorrega", "cafe_ligou", "cafe_onda"]:
		_confere(ResourceLoader.exists("res://dados/sons/%s.wav" % som), "som %s importado" % som)

	j.set_physics_process(false)
	j.global_position = Vector3(0.0, 0.05, 0.0)
	var alvo := _zumbi(main, Vector3(0.0, 0.05, -4.0), 1000.0)
	var perto := _zumbi(main, Vector3(1.2, 0.05, -4.0), 1000.0)
	var longe := _zumbi(main, Vector3(4.5, 0.05, -4.0), 1000.0)
	j.olhar_para(alvo.centro())
	await _quadros(23)
	var guardadas := a.reserva()
	a._disparar()
	_confere(a.pente() == 0 and not modelo.copo.visible and a.reserva() == guardadas and alvo.vida == 1000.0,
		"lança uma xícara só, sem dano instantâneo nem consumo de reserva")
	a._disparar()
	_confere(cafe._copos.filter(func(c) -> bool: return c.modelo and c.modelo.visible).size() == 1, "sem xícara não arremessa de novo")
	await _quadros(26)
	_confere(alvo.vida < 1000.0 and perto.vida < 1000.0 and longe.vida == 1000.0 and 1000.0 - alvo.vida > 1000.0 - perto.vida,
		"o café escalda quem está perto (%.0f e %.0f), não quem está longe" % [1000.0 - alvo.vida, 1000.0 - perto.vida])
	_confere(alvo.caido() and perto.caido() and not longe.caido(), "quem levou café está no chão")
	_confere(cafe._pocas.any(func(p) -> bool: return p.vida > 0.0), "ficou uma poça no chão")
	var pega: Vector3 = a._maos._direita.position - modelo.copo.position
	_confere(modelo.copo.visible and not a._maos._luva_aberta.visible and pega.is_equal_approx(ModeloCafeteira.PEGA_COPO),
		"a xícara nova volta junto com a mão")
	var parou := alvo.vida
	var de_pe := _dano_pistola(a, longe)
	var no_chao := _dano_pistola(a, perto)
	_confere(is_equal_approx(no_chao, de_pe * MecanicasTurbo.CAIDO_VEZES), "caído leva mais dano de qualquer arma (%.0f e %.0f)" % [de_pe, no_chao])
	await _quadros(75)
	_confere(not a.recarregando and a.pente() == 1 and a.reserva() == guardadas - 1, "enche sozinha e gasta uma dose")
	_confere(is_equal_approx(alvo.vida, parou), "não fica queimando: escaldou uma vez só")
	await _quadros(60)
	_confere(not alvo.caido() and is_zero_approx(alvo._visual.rotation.x) and is_zero_approx(alvo._visual.position.y),
		"levanta sozinho e volta à pose")
	await _quadros(20)
	_confere(not alvo.caido(), "quem levantou em cima da poça tem uma folga antes de escorregar de novo")
	longe.global_position = Vector3(0.5, 0.05, -4.0)
	await _quadros(12)
	_confere(longe.caido() and longe.vida > 900.0, "pisar na poça escorrega sem dar dano")

	# poça não pega chefe nem quem está do outro lado da parede
	_tirar(main, [alvo, perto, longe])
	cafe.limpar()
	var parede := _parede(main, Vector3(0, 1.5, -2.8))
	var protegido := _zumbi(main, Vector3(0, 0.05, -3.22), 200.0)
	j.olhar_para(protegido.centro())
	a.trocar_para(id)
	await _quadros(30)
	a._disparar()
	await _quadros(45)
	_confere(is_equal_approx(protegido.vida, 200.0) and not protegido.caido(), "nem a xícara nem a poça passam pela parede")
	parede.queue_free()
	_tirar(main, [protegido])
	cafe.limpar()
	var pesado: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3(-1.5, 0.05, -4))
	pesado._nascendo = 0.0
	pesado.set_physics_process(false)
	_confere(pesado.escorregar(2.0) and is_equal_approx(pesado._tombo_dura, 1.0), "o Pesado levanta na metade do tempo")
	_tirar(main, [pesado])

	# beber
	await _quadros(75)
	_confere(a.pente() == 1, "xícara cheia de novo")
	var recarga := a.mecanicas.recarga()
	a._processar_cafe(0.0, true)
	_confere(a._gole >= 0.0, "botão direito leva a xícara à boca")
	a._disparar()
	_confere(a.pente() == 1 and not cafe._copos.any(func(c) -> bool: return c.modelo and c.modelo.visible), "bebendo não arremessa")
	await _quadros(50)
	_confere(a.mecanicas.cafeina > 7.0 and a.mecanicas.vel > 1.2 and a.mecanicas.cadencia() > 1.2 and a.mecanicas.recarga() < recarga,
		"a cafeína acelera pés, tiros e recarga (%.1f s)" % a.mecanicas.cafeina)
	a.trocar_para(a.indice_de("pistola"))
	await _quadros(30)
	a._cooldown = 0.0
	a._disparar()
	var espera := a._cooldown
	a.mecanicas.cafeina = 0.0
	a._cooldown = 0.0
	a._disparar()
	_confere(espera < a._cooldown, "vale para as outras armas: %.3f s entre tiros em vez de %.3f" % [espera, a._cooldown])
	await _quadros(3)
	_confere(is_equal_approx(a.mecanicas.vel, 1.0), "passou o efeito, volta ao normal")

	a.trocar_para(id)
	a.municao[id] = {"pente": 1, "reserva": 5}
	var fragil := _zumbi(main, Vector3(0, 0.05, -4.0), 34.0)
	j.olhar_para(fragil.centro())
	await _quadros(30)
	var mortes := a.abates
	a._disparar()
	await _quadros(40)
	_confere(fragil.morto and a.abates == mortes + 1, "xícara letal conta um abate")
	await _quadros(330)
	_confere(cafe._malha_pocas.visible_instance_count == 0 and cafe._vermelhos.is_empty() and not cafe.is_physics_processing(),
		"poça e escaldado somem e o efeito descansa")
	main.queue_free()
	await process_frame
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
