extends SceneTree
## godot --headless --path . --fixed-fps 60 -s tests/teste_drone_entrega.gd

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
	var pecas := [_peca("spawn_jogador", 0, 0), _peca("ponto_nascimento", 4, 4),
		_peca("bau_gato", 3, 2), _peca("parede", 0, -3.5)]
	for x in range(-4, 5):
		for z in range(-5, 3):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(6)
	var h: Horda = main.horda
	h.ligada = false
	var a: Atirador = main.atirador
	var j: Jogador = main.jogador
	var caixa: CaixaBitonet = main.loja.caixa
	var id := a.indice_de(Atirador.ID_DRONE)
	_confere(id >= 0 and caixa != null and id in caixa.sorteio, "drone incluído na Caixa da Bitonet")
	if id < 0 or caixa == null:
		quit(1)
		return
	var armas_antigas := [{"id": "pistola"}]
	Armas._acrescentar_armas_novas(armas_antigas)
	_confere(armas_antigas.any(func(item: Dictionary) -> bool: return item["id"] == Atirador.ID_DRONE)
		and CaixaBitonet.raridade(a.armas[id]) == "rara", "catálogos anteriores recebem a arma rara")
	var mostra: Node3D = main.loja._modelo_arma(Atirador.ID_DRONE)
	var tris := 0
	for mi: MeshInstance3D in mostra.find_children("*", "MeshInstance3D", true, false):
		tris += mi.mesh.get_faces().size() / 3
	for mm: MultiMeshInstance3D in mostra.find_children("*", "MultiMeshInstance3D", true, false):
		tris += mm.multimesh.mesh.get_faces().size() / 3 * mm.multimesh.instance_count
	_confere(Loja._caixa_de(mostra).size.x > 0.48 and tris <= 800, "vitrine pronta com %d triângulos" % tris)
	mostra.free()
	caixa.estado = "esperando"
	caixa.sorteada = id
	_confere(caixa.usar({"bau": caixa.ativo}, func(_preco: int) -> bool: return true) and a.indice == id
		and a.infinita() and not a.precisa_municao(id), "pegar na caixa equipa sem cobrar munição")
	var d: DroneEntrega = a.drone
	_confere(d._motor.stream is AudioStreamWAV and d._motor.stream.loop_end > 0
		and ResourceLoader.exists("res://dados/sons/drone_entrega.wav"), "sons de hélices e abate disponíveis")

	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 0)
	j.olhar_para(Vector3(0, 1.55, -10))
	var perto := _zumbi(h, Vector3(-0.15, 0.05, -2.3), 45.0)
	var atras := _zumbi(h, Vector3(0, 0.05, -6.0), 28.0)
	for i in 180:
		if h.nav_pronta and NavigationServer3D.map_get_iteration_id(d.get_world_3d().navigation_map) > 0:
			break
		await physics_frame
	await _quadros(26)
	var origem := a._drone_mao.global_position
	var abates := a.abates
	a._disparar()
	_confere(d.fase == DroneEntrega.Fase.CACANDO and d.modelo.visible and d._motor.playing
		and is_equal_approx(d.restante, 40.0) and d.global_position.distance_to(origem) < 0.01
		and a.arma()["id"] == "pistola", "lança da palma para 40 s e equipa a Pistola RD")
	a.trocar_para(id)
	_confere(a.arma()["id"] == "pistola", "drone em voo não pode ser relançado")
	await _quadros(38)
	_confere(d.alvo == perto and atras.vida == 28.0, "escolhe primeiro a criatura mais próxima")
	await _quadros(45)
	_confere(perto.morto and a.abates == abates + 1 and a._streams.has("drone_entrega"), "rajada mata e registra o abate com o plim")
	var contornou := 0.0
	var projetil := false
	for i in 225:
		contornou = maxf(contornou, absf(d.position.x))
		projetil = projetil or d._lote_bolas.visible_instance_count > 0
		if atras.morto:
			break
		await physics_frame
	_confere(h.nav_pronta and contornou > 0.8 and projetil and atras.morto and a.abates == abates + 2,
		"segue a navmesh ao redor da parede antes de acertar o alvo com bolinhas")

	var outra := a.indice_de("smg")
	a.dar_arma(outra)
	_confere(a.indice == outra, "arsenal fica disponível enquanto o drone caça")
	var roda := InputEventMouseButton.new()
	roda.button_index = MOUSE_BUTTON_WHEEL_DOWN
	roda.pressed = true
	a._unhandled_input(roda)
	_confere(a.arma()["id"] == "pistola", "a roda pula o drone em voo e continua alternando o arsenal")
	a.trocar_para(outra)
	d.restante = 0.025
	var viu_pouso := false
	var viu_na_mao := false
	for i in 500:
		viu_pouso = viu_pouso or (d.fase == DroneEntrega.Fase.POUSANDO and a.indice == id)
		viu_na_mao = viu_na_mao or (d.fase == DroneEntrega.Fase.POUSANDO and not d.modelo.visible and a._drone_mao.visible)
		if d.fase == DroneEntrega.Fase.RECARGA:
			break
		await physics_frame
	_confere(viu_pouso and viu_na_mao and d.fase == DroneEntrega.Fase.RECARGA
		and d.restante > 19.96 and a.indice == outra and not d.modelo.visible and not d._motor.playing,
		"acaba a bateria, retorna pela rota, pousa na palma e inicia 20 s de recarga")
	if d.fase == DroneEntrega.Fase.RECARGA:
		a.trocar_para(a.indice_de("pistola"))
		a.trocar_para(outra)
		a.trocar_para(id)
		_confere(a.indice == outra and d.bateria() < 0.01, "arsenal livre durante a recarga, menos o drone")
		d._physics_process(10.0)
		_confere(d.fase == DroneEntrega.Fase.RECARGA and absf(d.bateria() - 0.5) < 0.01, "bateria sobe pela metade em dez segundos")
		d._physics_process(10.0)
		a.trocar_para(id)
		_confere(d.fase == DroneEntrega.Fase.PRONTO and a.indice == id and is_equal_approx(d.bateria(), 1.0),
			"ao fim da recarga pode equipar de novo")
		await _quadros(22)
		a._disparar()
		h.caiu.emit()
		_confere(d.fase == DroneEntrega.Fase.PRONTO and not d.modelo.visible and d._bolas.is_empty(),
			"queda do jogador encerra o voo e limpa o pool")
	for som in a._sons:
		som.stop()
	# O mixador usa tempo real mesmo com --fixed-fps no teste.
	var fim_audio := Time.get_ticks_msec() + 160
	while Time.get_ticks_msec() < fim_audio:
		await process_frame
	main.queue_free()
	await _quadros(3)
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
