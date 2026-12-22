extends SceneTree
## godot --headless --path . --fixed-fps 60 -s tests/teste_carimbo_demitido.gd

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


func _zumbi(h: Horda, pos: Vector3, vida: float) -> Zumbi:
	var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, pos, PI)
	z.global_position = pos
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.vida = vida
	z.set_physics_process(false)
	return z


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas := [_peca("spawn_jogador", 0, 0), _peca("ponto_nascimento", 5, 4), _peca("bau_gato", 3, 2)]
	for x in range(-4, 5):
		for z in range(-4, 3):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(6)
	var h: Horda = main.horda
	h.ligada = false
	var a: Atirador = main.atirador
	var j: Jogador = main.jogador
	var caixa: CaixaBitonet = main.loja.caixa
	var id := a.indice_de(Atirador.ID_CARIMBO)
	_confere(id >= 0 and caixa != null and id in caixa.sorteio, "Carimbo DEMITIDO aparece na Caixa da Bitonet")
	if id < 0 or caixa == null:
		quit(1)
		return
	var antigas := [{"id": "pistola"}]
	Armas._acrescentar_armas_novas(antigas)
	_confere(antigas.any(func(item: Dictionary) -> bool: return item["id"] == Atirador.ID_CARIMBO)
		and CaixaBitonet.raridade(a.armas[id]) == "incomum", "catálogo anterior recebe a arma incomum")
	var mostra: Node3D = main.loja._modelo_arma(Atirador.ID_CARIMBO)
	var tris := 0
	for mi: MeshInstance3D in mostra.find_children("*", "MeshInstance3D", true, false):
		tris += mi.mesh.get_faces().size() / 3
	_confere(Loja._caixa_de(mostra).size.x > 0.40 and tris <= 1500 and mostra.has_node("AlmofadaNoPulso"),
		"vitrine com a almofada e o carimbo de %d triângulos" % tris)
	mostra.free()
	caixa.estado = "esperando"
	caixa.sorteada = id
	_confere(caixa.usar({"bau": caixa.ativo}, func(_preco: int) -> bool: return true) and a.indice == id
		and a.corpo_a_corpo() and not a.precisa_municao(id), "pegar na caixa equipa a arma sem munição")
	_confere(ResourceLoader.exists("res://dados/sons/carimbo_tum.wav") and ResourceLoader.exists("res://dados/sons/carimbo_pof.wav"),
		"sons de batida e confete importados")

	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 0)
	var alvo := _zumbi(h, Vector3(0, 0.05, -1.75), 380.0)
	var perto := _zumbi(h, Vector3(1.35, 0.05, -1.75), 100.0)
	var longe := _zumbi(h, Vector3(3.18, 0.05, -1.75), 100.0)
	var protegido := _zumbi(h, Vector3(-1.55, 0.05, -1.75), 100.0)
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var modelo := BoxShape3D.new()
	modelo.size = Vector3(0.16, 3.0, 1.5)
	forma.shape = modelo
	parede.add_child(forma)
	main.add_child(parede)
	parede.global_position = Vector3(-0.8, 1.5, -1.78)
	await _quadros(24)
	var cabeca := alvo._cabeca.get_child(0) as CollisionShape3D
	j.olhar_para(cabeca.global_position)
	await _quadros(4)
	a.set_process(false)
	a._disparar()
	a._process(0.12)
	_confere(a._carimbo.to_global(ModeloCarimbo.MATRIZ).distance_to(
		a._almofada_carimbo.to_global(ModeloCarimbo.TINTA)) < 0.025 and a._demitidos.is_empty(),
		"matriz toca a almofada antes da pancada")
	a._process(0.26)
	_confere(a._demitidos.has(alvo) and alvo.vida == 380.0 and alvo._marca_demitido != null
		and alvo._marca_demitido.visible and alvo._marca_demitido.text == "DEMITIDO",
		"impacto aplica a marca vermelha sem dano instantâneo")
	var inicio := a.abates
	a._atualizar_carimbos(1.0)
	_confere(alvo._mat.get_shader_parameter("pressao_carimbo") > 0 and is_equal_approx(a.tinta_carimbo(), 1.0),
		"criatura começa a inflar e a tinta recarrega em um segundo")
	if a._demitidos.has(alvo):
		a._acertar_carimbo()
		_confere(is_equal_approx(a._demitidos[alvo]["t"], 1.0), "um novo carimbo não reinicia o prazo")
	a.trocar_para(a.indice_de("pistola"))
	a._atualizar_carimbos(0.99)
	_confere(not alvo.morto and perto.vida == 100.0, "a explosão aguarda os dois segundos")
	a._atualizar_carimbos(0.01)
	_confere(alvo.morto and not alvo._visual.visible and a.abates == inicio + 1 and a._confete_i == 1
		and a._streams.has("carimbo_pof"), "explosão mantém o abate após trocar de arma e lança confete")
	_confere(perto.vida > 30.0 and perto.vida < 60.0 and longe.vida == 100.0 and protegido.vida == 100.0,
		"a área machuca o zumbi próximo e respeita paredes e alcance")

	var chefe := _zumbi(h, Vector3(0, 0.05, -1.75), 1200.0)
	var no_chefe := Node.new()
	no_chefe.name = "Chefe"
	chefe.add_child(no_chefe)
	chefe.escudo = true
	await _quadros(3)
	a.trocar_para(id)
	a._acertar_carimbo()
	_confere(a._demitidos.is_empty() and chefe.vida == 1200.0, "escudo do chefe impede o carimbo")
	chefe.escudo = false
	a._acertar_carimbo()
	a._atualizar_carimbos(2.0)
	_confere(not chefe.morto and is_equal_approx(chefe.vida, 1135.0) and chefe._visual.visible,
		"chefe sem escudo recebe dano normal da explosão")
	a._acertar_carimbo()
	_confere(a._demitidos.has(chefe), "chefe pode receber outra marca depois de detonar")
	h.caiu.emit()
	_confere(a._demitidos.is_empty() and chefe._marca_demitido != null and not chefe._marca_demitido.visible,
		"queda do jogador limpa marcas pendentes")
	for som in a._sons:
		som.stop()
	var fim_audio := Time.get_ticks_msec() + 160
	while Time.get_ticks_msec() < fim_audio:
		await process_frame
	main.queue_free()
	await _quadros(3)
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
