extends SceneTree
## Teste do Grampeador Pneumático: godot --headless --path . -s tests/teste_grampeador.gd
## Arma no armas.json, modelo leve, tiro automático, grampo prende o pé da criatura (ela fica
## parada) e solta depois, não desmembra, e a tampa abre na recarga.

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHOU  ", msg)
		_erros += 1


func _peca(id: String, x: float, y: float, z: float) -> Dictionary:
	return {"id": id, "x": x, "y": y, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}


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
	h.vida_jogador = 1e9
	var j: Jogador = main.jogador
	j.global_position = Vector3(0, 0.05, 0)
	j.set_physics_process(false)
	var a: Atirador = main.atirador
	var ig := a.indice_de("grampeador")
	_confere(ig >= 0, "Grampeador Pneumático está no armas.json")
	for i in a.possui.size():
		a.possui[i] = true
	a.trocar_para(ig)
	await _quadros(3)
	_confere(a.arma()["modo"] == "auto" and int(a.arma()["pente"]) == 40, "automático, pente de 40 grampos")
	_confere(is_instance_valid(a._dobradica), "tampa montada na dobradiça")
	var tri := 0
	for mi in a._modelo.get_node("Grampeador").find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh as ArrayMesh
		for k in m.get_surface_count():
			tri += (m.surface_get_arrays(k)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	_confere(tri > 600 and tri < 1700, "modelo leve (%d triângulos)" % tri)

	a.armas[ig]["disp_quadril"] = 0.0
	a.armas[ig]["bloom"] = 0.0
	var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(0, 0.05, -4.0))
	z.vida_max = 1000.0
	z.vida = 1000.0
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.alvo = j
	await _quadros(4)
	j.olhar_para(z.centro())
	await _quadros(1)
	var antes := a.pente()
	a._cooldown = 0.0
	a._disparar()
	_confere(a.pente() == antes - 1, "gastou 1 grampo")
	_confere(z.grampeado > 1.0, "criatura grampeada (%.2f s)" % z.grampeado)
	_confere(z._x_grampos != null and z._x_grampos.visible, "X de grampos no chão")
	var p0 := z.global_position
	await _quadros(30)
	_confere(z.global_position.distance_to(p0) < 0.05, "fica parada com o pé grampeado (andou %.3f m)" % z.global_position.distance_to(p0))
	await create_timer(1.6).timeout
	await _quadros(2)
	_confere(z.grampeado <= 0.0 and not z._x_grampos.visible, "solta depois de 1,5 s")
	var p1 := z.global_position
	await _quadros(40)
	_confere(z.global_position.distance_to(p1) > 0.2, "volta a andar (%.2f m)" % z.global_position.distance_to(p1))

	# não desmembra: muitos grampos no braço não arrancam
	z.set_physics_process(false)
	z.levar_dano_regioes({"braco_d": 16.0}, Vector3.FORWARD, float(a.arma().get("membro", 1.0)))
	_confere(float(z.dano_membro.get("braco_d", 0.0)) == 0.0, "grampo não conta para soltar membro")

	# Pesado se solta na metade do tempo
	var pz := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3(3, 0.05, -4.0))
	pz._nascendo = 0.0
	pz.grampear(1.5)
	_confere(absf(pz.grampeado - 0.75) < 0.01, "Pesado: só 0,75 s")

	# recarga: a tampa abre no meio e fecha no fim
	a.municao[ig]["pente"] = 10
	a.recarregar()
	_confere(a.recarregando, "recarregando")
	a._tempo_recarga = 0.5 * a._duracao_passo_recarga
	await _quadros(2)
	_confere(a._dobradica.rotation.x > 0.5, "tampa aberta no meio da recarga (%.2f rad)" % a._dobradica.rotation.x)
	a._tempo_recarga = 0.0
	await _quadros(3)
	_confere(not a.recarregando and a.pente() == 40, "pente cheio depois da recarga (%d)" % a.pente())
	_confere(absf(a._dobradica.rotation.x) < 0.05, "tampa fechada")

	print("ERROS: %d" % _erros)
	quit(1 if _erros > 0 else 0)
