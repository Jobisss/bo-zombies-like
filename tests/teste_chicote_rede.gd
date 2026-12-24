extends SceneTree
## godot --headless --path . --fixed-fps 60 -s tests/teste_chicote_rede.gd

var _erros := 0


func _confere(ok: bool, texto: String) -> void:
	print("  ok  " if ok else "  FALHOU  ", texto)
	if not ok:
		_erros += 1


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame


func _peca(id: String, x: float, z: float) -> Dictionary:
	return {"id": id, "x": x, "y": 0.0, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}


func _bloco(pai: Node, pos: Vector3, tamanho: Vector3) -> StaticBody3D:
	var bloco := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tamanho
	col.shape = caixa
	bloco.add_child(col)
	pai.add_child(bloco)
	bloco.global_position = pos
	return bloco


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas: Array = []
	for x in range(-3, 4):
		for z in range(-6, 3):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	pecas.append(_peca("spawn_jogador", 0.0, 0.0))
	pecas.append(_peca("ponto_nascimento", 3.0, 4.0))
	pecas.append(_peca("bau_gato", 3.5, 1.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(5)
	main.horda.ligada = false
	var a: Atirador = main.atirador
	var j: Jogador = main.jogador
	var caixa: CaixaBitonet = main.loja.caixa
	var id := a.indice_de(Atirador.ID_CHICOTE)
	_confere(id >= 0 and caixa != null and id in caixa.sorteio, "chicote entra no sorteio da Caixa da Bitonet")
	if id < 0 or caixa == null:
		quit(1)
		return
	var antigo := [{"id": "pistola"}]
	Armas._acrescentar_armas_novas(antigo)
	_confere(antigo.any(func(arma: Dictionary) -> bool: return arma["id"] == Atirador.ID_CHICOTE), "catálogo antigo recebe a arma")
	_confere(CaixaBitonet.raridade(a.armas[id]) == "incomum", "raridade incomum")
	caixa.estado = "esperando"
	caixa.sorteada = id
	_confere(caixa.usar({"bau": caixa.ativo}, func(_valor: int) -> bool: return true) and a.indice == id,
		"pegar no baú equipa a arma")
	_confere(a.corpo_a_corpo() and a.infinita() and not a.precisa_municao(id), "arma sem munição nem recarga manual")
	var tri := 0
	for mi: MeshInstance3D in a._vista_chicote.find_children("*", "MeshInstance3D", true, false):
		tri += mi.mesh.get_faces().size() / 3
	_confere(tri < 1500 and tri > 300, "alicate, cabo e RJ45 dentro do orçamento de malha (%d triângulos)" % tri)
	_confere(ResourceLoader.exists("res://dados/sons/chicote_estalo.wav") and
		ResourceLoader.exists("res://dados/sons/chicote_plugue.wav"), "sons de estalo e encaixe importados")
	for i in a.possui.size():
		a.possui[i] = true
	a.trocar_para(a.indice_de("pistola"))
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_0
	tecla.pressed = true
	a._unhandled_input(tecla)
	_confere(a.indice == a.donas()[9], "tecla 0 seleciona a décima arma quando o arsenal está completo")
	var roda := InputEventMouseButton.new()
	roda.button_index = MOUSE_BUTTON_WHEEL_DOWN
	roda.pressed = true
	a._unhandled_input(roda)
	_confere(a.indice == id, "a roda alcança o chicote mesmo com onze armas no arsenal")
	j.global_position = Vector3(0, 0.05, 0)
	j.velocity = Vector3.ZERO
	j.set_physics_process(false)
	var z: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(0, 0.05, -5.30))
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.vida_max = 200.0
	z.vida = 200.0
	z.alvo = null
	j.olhar_para(z.centro())
	await _quadros(24)
	var chicote := a._chicote
	var inicio := z.global_position
	a._disparar()
	_confere(chicote.fase == ChicoteRede.Fase.ESTALO and z.vida == 200.0, "cabo estala antes de acertar")
	await _quadros(12)
	var atras := 0.0
	for ponto in chicote._pontos:
		atras = maxf(atras, ponto.y - j.camera.global_position.y)
	_confere(atras > 0.3 and z.vida == 200.0 and not z.na_equipe(), "a volta do cabo passa por cima antes de chegar (%.2f m)" % atras)
	await _quadros(9)
	_confere(chicote.fase == ChicoteRede.Fase.ZUMBI and chicote._luz.visible and z.na_equipe(), "plugue verde engata e a criatura passa a trabalhar")
	_confere(is_equal_approx(z.vida, 200.0), "contratar não machuca")
	await _quadros(9)
	var lados := [0, 0]
	for ponto in chicote._pontos:
		if Vector2(ponto.x - z.global_position.x, ponto.z - z.global_position.z).length() < 0.8:
			lados[0 if ponto.z > z.global_position.z else 1] += 1
	_confere(lados[0] > 3 and lados[1] > 3, "o cabo dá a volta no corpo (%s)" % [lados])
	a._disparar()
	await _quadros(42)
	_confere(not chicote.ativo() and z.global_position.distance_to(inicio) < 3.2, "o cabo solta e não arrasta a criatura")
	_confere(a.carga_chicote() < 1.0, "clique antes da recarga não faz nada")
	main.horda.vivos.erase(z)
	z.queue_free()
	z = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(0, 0.05, -5.30))
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.vida = 175.0
	await _quadros(75)
	_confere(is_equal_approx(a.carga_chicote(), 1.0), "barras voltam a encher depois da recarga")

	z.global_position = Vector3(0, 0.05, -7.3)
	z.alvo = null
	j.olhar_para(z.centro())
	await _quadros(4)
	a._disparar()
	await _quadros(26)
	_confere(z.vida == 175.0 and not z.na_equipe(), "criatura além de seis metros fica fora do alcance")
	await _quadros(102)
	z.global_position = Vector3(0, 0.05, -5.0)
	z.alvo = null
	var parede := _bloco(main, Vector3(0, 2.3, -2.8), Vector3(4.0, 4.6, 0.20))
	j.olhar_para(z.centro())
	await _quadros(4)
	a._disparar()
	await _quadros(26)
	_confere(z.vida == 175.0 and not z.na_equipe() and not j.em_puxao_chicote(), "parede bloqueia o golpe e não vira ponto de escalada")
	parede.queue_free()
	await _quadros(102)
	a._disparar()
	await _quadros(21)
	a.trocar_para(a.indice_de("pistola"))
	_confere(not chicote.ativo() and a.carga_chicote() < 1.0,
		"trocar de arma recolhe o cabo e preserva a recarga")
	main.horda.vivos.erase(z)
	z.queue_free()
	await _quadros(110)

	a.trocar_para(id)
	j.global_position = Vector3(0, 0.05, 0)
	j.esquecer_seguro()
	var beirada := _bloco(main, Vector3(0, 1.14, -4.35), Vector3(3.0, 2.28, 2.5))
	j.olhar_para(Vector3(0, 2.17, -3.10))
	await _quadros(23)
	var teto := _bloco(main, Vector3(0, 3.38, -4.35), Vector3(3.0, 0.18, 2.5))
	await _quadros(3)
	a._disparar()
	await _quadros(25)
	_confere(not j.em_puxao_chicote() and j.global_position.y < 0.2, "sem folga para a cápsula, a beirada não engata")
	teto.queue_free()
	await _quadros(103)
	j.set_physics_process(true)
	a._disparar()
	await _quadros(21)
	_confere(chicote.fase == ChicoteRede.Fase.BEIRADA and j.em_puxao_chicote() and not j.invulneravel(),
		"uma beirada livre engata e inicia a subida com colisão normal")
	await _quadros(52)
	_confere(j.global_position.y >= 2.25 and j.global_position.z < -3.5 and j.is_on_floor(),
		"puxão termina com o jogador de pé sobre a plataforma (posição %s)" % j.global_position)
	_confere(not j.em_puxao_chicote() and not chicote.ativo(), "chegar à beirada recolhe o cabo")
	beirada.queue_free()
	main.queue_free()
	await process_frame
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
