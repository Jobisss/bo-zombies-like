extends SceneTree
## godot --headless --path . --fixed-fps 60 -s tests/teste_fibra_laser.gd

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


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas := [_peca("spawn_jogador", 0, 0), _peca("ponto_nascimento", 4, 4), _peca("bau_gato", 3, 2)]
	for x in range(-2, 3):
		for z in range(-6, 3):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(5)
	main.horda.ligada = false

	var a: Atirador = main.atirador
	var j: Jogador = main.jogador
	var caixa: CaixaBitonet = main.loja.caixa
	var id := a.indice_de(Atirador.ID_LASER)
	_confere(id >= 0 and caixa != null and id in caixa.sorteio, "Fibra Laser participa da Caixa da Bitonet")
	if id < 0 or caixa == null:
		quit(1)
		return
	var antigas := [{"id": "pistola"}]
	Armas._acrescentar_armas_novas(antigas)
	_confere(antigas.any(func(d: Dictionary) -> bool: return d["id"] == Atirador.ID_LASER),
		"catálogos antigos recebem a Fibra Laser")
	_confere(CaixaBitonet.raridade(a.armas[id]) == "rara", "raridade correta")
	var mostra: Node3D = main.loja._modelo_arma(Atirador.ID_LASER)
	var tri := 0
	for mi: MeshInstance3D in mostra.find_children("*", "MeshInstance3D", true, false):
		tri += mi.mesh.get_faces().size() / 3
	_confere(Loja._caixa_de(mostra).size.z > 0.34 and tri > 500 and tri <= 6000,
		"modelo completo com %d triângulos, disponível para enquadrar no baú" % tri)
	mostra.free()
	caixa.estado = "esperando"
	caixa.sorteada = id
	_confere(caixa.usar({"bau": caixa.ativo}, func(_preco: int) -> bool: return true) and a.indice == id,
		"pegar na caixa equipa a arma")
	_confere(a.infinita() and not a.precisa_municao(id), "arma térmica dispensa munição")
	_confere(a._som_fibra.stream is AudioStreamWAV and a._som_fibra.stream.loop_end == 11025,
		"zumbido em loop cobre o PCM inteiro")

	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 0)
	j.camera.position.y = 0.79
	j.olhar_para(Vector3(0, 0.84, -10))
	var alvo := Boneco.new()
	main.add_child(alvo)
	alvo.global_position = Vector3(0, 0.05, -5)
	var tras := Boneco.new()
	main.add_child(tras)
	tras.global_position = Vector3(0, 0.05, -8)
	Boneco.ativos = true
	await _quadros(24)
	a.set_process(false)
	var modelo := a._fibra
	var pente := a.pente()
	for i in 30:
		a._processar_fibra(1.0 / 60.0, true)
	_confere(is_equal_approx(alvo.vida, Boneco.VIDA_MAX - float(a.arma()["dano"]) * 0.5) and tras.vida == Boneco.VIDA_MAX,
		"meio segundo aplica metade do dano por segundo só ao primeiro alvo da linha")
	_confere(a._feixe_ligado() and a._som_fibra.playing and a.pente() == pente,
		"feixe permanece ligado com zumbido e sem gastar cargas")
	a._processar_fibra(0.1, false)
	_confere(not a._feixe_ligado() and not a._som_fibra.playing and a.calor_fibra < 0.16,
		"soltar o botão apaga o feixe e inicia o resfriamento")

	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa_parede := BoxShape3D.new()
	caixa_parede.size = Vector3(2, 3, 0.14)
	forma.shape = caixa_parede
	parede.add_child(forma)
	main.add_child(parede)
	parede.global_position = Vector3(0, 1.5, -2.5)
	await _quadros(3)
	var vida := alvo.vida
	a._processar_fibra(0.5, true)
	_confere(alvo.vida == vida and (a._feixe_fibra._mat.get_shader_parameter("ate") as Vector3).z > -2.5,
		"parede entre a ponteira e o alvo corta o feixe e bloqueia o dano")
	_confere(CorteLaser.de(a)._pontas.has(a), "o feixe risca a parede em brasa")
	parede.queue_free()
	alvo.queue_free()
	tras.queue_free()

	var z: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(0, 0.05, -5), PI * 0.5)
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.alvo = null
	z.set_physics_process(false)
	await _quadros(4)
	var braco := z._acertos["braco_e"].get_child(0) as CollisionShape3D
	j.olhar_para(braco.global_position)
	a._animar_modelo(0.2, 0)
	await _quadros(3)
	for i in 8:
		if z.soltos.has("braco_e"):
			break
		a._processar_fibra(0.1, true)
	_confere(CorteLaser.de(a)._queimadas.has(z), "o feixe deixa a queimadura na pele")
	var corte := z.find_child("Toco_braco_e", true, false) as MeshInstance3D
	var peca_cortada := z.pecas.find_child("Peca0", true, false) if is_instance_valid(z.pecas) else null
	var borda := peca_cortada.get_node("Corte") as MeshInstance3D if peca_cortada else null
	_confere(z.soltos.has("braco_e") and not z.morto and corte != null and borda != null and borda.visible and
		corte.material_override == Catalogo.material(ModeloFibraLaser.CORTE, true),
		"feixe separa um braço com a borda rosa acesa")
	var perna := z._acertos["perna_e"].get_child(0) as CollisionShape3D
	j.olhar_para(perna.global_position)
	await _quadros(2)
	for i in 8:
		if z.rastejando:
			break
		a._processar_fibra(0.10, true)
	_confere(z.soltos.has("perna_e") and z.rastejando, "pegar na perna separa o membro e faz o zumbi rastejar")
	z.queue_free()

	a._processar_fibra(2.0, false)
	a._processar_fibra(2.9, true)
	var giro := modelo.rotor.rotation.z
	_confere(is_zero_approx(a.resfriamento_fibra) and a._feixe_ligado(), "2,9 s ainda mantêm o feixe ligado")
	a._processar_fibra(0.1, true)
	_confere(is_equal_approx(a.resfriamento_fibra, 2.0) and not a._feixe_ligado()
		and modelo.get_node("Bracelete/Fumaca").emitting and modelo.rotor.rotation.z != giro,
		"três segundos provocam a trava, apagam a ponteira e ativam fumaça e rotação")
	a.trocar_para(a.indice_de("pistola"))
	a._processar_fibra(1.25, false)
	a.trocar_para(id)
	a._processar_fibra(0.74, true)
	modelo = a._fibra
	_confere(a.resfriamento_fibra > 0.0 and not a._feixe_ligado(),
		"trocar e voltar preserva a trava pelo tempo restante")
	a._processar_fibra(0.01, true)
	a._processar_fibra(1.0 / 60.0, true)
	_confere(is_zero_approx(a.resfriamento_fibra) and a._feixe_ligado(),
		"o feixe volta após os dois segundos com o botão ainda pressionado")

	main.queue_free()
	await process_frame
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
