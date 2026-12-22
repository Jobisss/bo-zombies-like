extends SceneTree
## Mouse Bumerangue acerta vários zumbis (fila e lado a lado) e matar com ele não quebra o jogo.
## godot --headless --path . --fixed-fps 60 -s tests/teste_mouse_varios.gd
var _erros := 0


func _confere(ok: bool, passo: String) -> void:
	print("  ok  " if ok else "  FALHOU  ", passo)
	if not ok:
		_erros += 1


func _peca(id: String, x: float, z: float) -> Dictionary:
	return {"id": id, "x": x, "y": 0.0, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}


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
	pecas.append(_peca("ponto_nascimento", 3.0, 3.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	for k in 4: await physics_frame
	var h: Horda = main.horda
	h.ligada = false
	h.vida_jogador = 1e9
	var a: Atirador = main.atirador
	var id := a.indice_de(Atirador.ID_MOUSE)
	a.possui[id] = true
	a.trocar_para(id)
	var j := a.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0.0, 0.05, 0.0)
	var zs: Array = []
	for p in [Vector3(0, 0, -3), Vector3(0, 0, -5), Vector3(0.6, 0, -4), Vector3(-0.55, 0, -6)]:
		var z: Zumbi = h.nascer(0, false, p)
		z.set_physics_process(false)
		z.vida = 20.0  # morre no primeiro acerto
		zs.append(z)
	j.olhar_para(Vector3(0, 1.0, -6))
	for k in 30: await physics_frame
	a._disparar()
	for k in 240:
		await physics_frame
		if a.mouse_na_mao():
			break
	var mortos := zs.filter(func(z) -> bool: return not is_instance_valid(z) or z.morto).size()
	_confere(mortos == 4, "um arremesso pega os 4 (fila e do lado): %d mortos" % mortos)
	for k in 30: await physics_frame
	_confere(a.mouse_na_mao(), "o mouse voltou e o jogo segue depois das mortes")
	print("\n%s (%d falhas)" % ["TUDO OK" if _erros == 0 else "FALHOU", _erros])
	quit(1 if _erros else 0)
