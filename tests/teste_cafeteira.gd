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
	_confere(id >= 0 and caixa != null and id in caixa.sorteio, "a Cafeteira entra no sorteio da Caixa da Bitonet")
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
		"retirar da caixa já equipa com um copo cheio")
	var modelo := a._vista_cafe
	var cafe := a._efeito_cafe
	var tri := 0
	for no: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		if no.mesh:
			tri += no.mesh.get_faces().size() / 3
	_confere(tri < 1500 and modelo.copo.get_node("Liquido").visible and a.pente() == 1,
		"copo aberto e cheio, chaleira leve (%d triângulos)" % tri)
	_confere(ResourceLoader.exists("res://dados/sons/cafe_encher.wav") and
		ResourceLoader.exists("res://dados/sons/cafe_impacto.wav"), "áudios de recarga e impacto importados")

	j.set_physics_process(false)
	j.global_position = Vector3(0.0, 0.05, 0.0)
	var alvo := Boneco.new()
	main.add_child(alvo)
	alvo.global_position = Vector3(0.0, 0.05, -4.0)
	Boneco.ativos = true
	var perto := _zumbi(main, Vector3(2.3, 0.05, -4.0), 200.0)
	j.olhar_para(alvo.centro())
	await _quadros(23)
	var guardadas := a.reserva()
	a._disparar()
	_confere(a.pente() == 0 and not modelo.copo.visible and a.reserva() == guardadas and alvo.vida == Boneco.VIDA_MAX,
		"lança somente um copo, sem dano instantâneo nem consumo de reserva")
	a._disparar()
	_confere(cafe._copos.filter(func(c) -> bool: return c.modelo.visible).size() == 1, "copo vazio não dispara")
	await _quadros(18)
	var pega: Vector3 = a._maos._direita.position - modelo.copo.position
	_confere(a._arremesso_cafe > 0.0 and modelo.copo.visible and not a._maos._luva_aberta.visible and
		pega.is_equal_approx(ModeloCafeteira.PEGA_COPO), "copo reaparece junto à pegada durante a volta da mão")
	await _quadros(6)
	_confere(alvo.vida <= Boneco.VIDA_MAX - 28.0 and cafe._pocas.any(func(p) -> bool: return p.vida > 0.0),
		"impacto acerta e deixa poça no chão (vida %.0f)" % alvo.vida)
	perto.global_position.x = 0.80
	await _quadros(38)
	_confere(perto.vida < 200.0 and cafe._queimando.has(perto.get_instance_id()) and
		is_equal_approx(float(perto._mat.get_shader_parameter("queimando")), 1.0), "entrar na poça queima e tinge a criatura")
	a.trocar_para(a.indice_de("pistola"))
	var vida_antes := perto.vida
	perto.global_position.x = 3.0
	await _quadros(36)
	_confere(perto.vida < vida_antes, "queimadura continua fora da poça mesmo com outra arma equipada")
	await _quadros(270)
	var vida_final := perto.vida
	await _quadros(32)
	_confere(is_equal_approx(perto.vida, vida_final) and cafe._queimando.is_empty() and
		is_zero_approx(float(perto._mat.get_shader_parameter("queimando"))), "queimadura e cor acabam sozinhas")
	_confere(cafe._malha_pocas.visible_instance_count == 0, "poça e vapor expiram")

	a.trocar_para(id)
	await _quadros(22)
	a.recarregar()
	await _quadros(34)
	_confere(a.recarregando and a._vista_cafe._fio.visible and a._vista_cafe.chaleira.rotation.z < -0.3,
		"recarga inclina a chaleira e desenha o fio de café")
	await _quadros(31)
	_confere(not a.recarregando and a.pente() == 1 and a.reserva() == guardadas - 1,
		"em cerca de um segundo, enche só um copo e gasta uma dose")

	var parede := _parede(main, Vector3(0, 1.5, -2.8))
	var protegido := _zumbi(main, Vector3(0, 0.05, -3.22), 200.0)
	j.olhar_para(protegido.centro())
	await _quadros(3)
	a._disparar()
	await _quadros(55)
	_confere(is_equal_approx(protegido.vida, 200.0), "nem o copo nem a poça causam dano através da parede")
	parede.queue_free()
	alvo.queue_free()
	main.horda.vivos.erase(protegido)
	main.horda.vivos.erase(perto)
	protegido.queue_free()
	perto.queue_free()
	cafe.limpar()
	a.recarregar()
	await _quadros(63)
	j.olhar_para(Vector3(0, 0, -4.2))
	await _quadros(3)
	a._disparar()
	await _quadros(33)
	_confere(cafe._pocas.any(func(p) -> bool: return p.vida > 0.0) and cafe._queimando.is_empty(),
		"arremesso no chão cria a poça sem precisar atingir uma criatura")
	cafe.limpar()
	a.recarregar()
	await _quadros(63)
	var fragil := _zumbi(main, Vector3(0, 0.05, -4.0), 34.0)
	j.olhar_para(fragil.centro())
	await _quadros(3)
	var mortes := a.abates
	a._disparar()
	await _quadros(95)
	_confere(fragil.morto and a.abates == mortes + 1 and not cafe._queimando.has(fragil.get_instance_id()),
		"queimadura letal conta um abate e limpa o efeito")
	main.queue_free()
	await process_frame
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
