extends SceneTree
## Objetos que reagem (scripts/reacoes.gd): godot --headless --path . -s tests/teste_reacoes.gd
## Lâmpada quebra e a luz dela some do chão, volta na onda seguinte; vidro trinca, quebra e deixa o tiro
## passar por cima; geladeira abre e fecha; alarme do carro liga e desliga; tudo volta ao sair do teste.

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	print("  ok  " if cond else "  FALHOU  ", msg)
	if not cond:
		_erros += 1


func _peca(id: String, x: float, z: float, extra := {}) -> Dictionary:
	var d := {"id": id, "x": x, "y": 0.05, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}
	d.merge(extra, true)
	return d


## Luz mais forte guardada nos vértices do piso perto de um ponto (as faces de baixo do piso não contam).
func _luz_no_chao(main: Node, p: Vector3) -> float:
	var maior := 0.0
	for lote in main.construtor.get_node("Lotes").get_children():
		var arr: Array = (lote as MeshInstance3D).mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if arr[Mesh.ARRAY_COLOR] == null:
			continue
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		for k in c.size():
			if absf(v[k].y - 0.1) < 0.12 and Vector2(v[k].x - p.x, v[k].z - p.z).length() < 1.1 and c[k].a < 0.5:
				maior = maxf(maior, c[k].get_luminance())
	return maior


func _esperar_luz(luz: LuzAssada) -> void:
	for k in 3:
		await process_frame
	while luz.assando() or not luz._entregar.is_empty() or not luz._mudaram.is_empty():
		await process_frame


func _segundos(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await process_frame


func _raio(main: Node, de: Vector3, ate: Vector3) -> Dictionary:
	return main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, Atirador.MASCARA_TIRO))


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("noite", 0.42)
	var c: Construtor = main.construtor
	var lista: Array = []
	for gx in range(-5, 6):
		for gz in range(-4, 5):
			lista.append(_peca("chao", gx * 2.0, gz * 2.0, {"y": 0.0}))
	lista.append(_peca("luz_quadrada", 0.0, 0.0))
	lista.append(_peca("luz_galpao", 8.0, 5.0, {"alt": 1.0}))
	lista.append(_peca("painel_vidro", -5.0, 0.0))
	lista.append(_peca("geladeira_copa", 5.0, -4.0))
	lista.append(_peca("carro_hatch", -6.0, 5.0))
	lista.append(_peca("impressora_salao", 2.5, -5.0))
	lista.append(_peca("costela_adao", 3.0, 3.0))
	lista.append(_peca("spawn_jogador", 0.0, 6.0))
	c.importar({"pecas": lista})
	await process_frame
	main._entrar_no_teste()
	main.jogador.travado = true
	await _esperar_luz(main.luz_assada)
	var re: Reacoes = main.interativos.reacoes
	var por := {}
	for r in re._todas:
		por[r["id"]] = r
	_confere(por.size() == 6, "as 6 peças fixas viraram peças que reagem (%d)" % por.size())

	print("Lâmpada")
	var antes := _luz_no_chao(main, Vector3.ZERO)
	var b := _raio(main, Vector3(0, 1.0, 0), Vector3(0, 3.5, 0))
	_confere(not b.is_empty() and b["collider"].has_meta("interativo"), "o tiro acerta a luminária do teto")
	var t0 := Time.get_ticks_msec()
	b["collider"].get_meta("interativo").levar_tiro(b["collider"], b["position"], Vector3.UP, 20.0)
	await _esperar_luz(main.luz_assada)
	print("    luz refeita em %d ms (%d vértices)" % [Time.get_ticks_msec() - t0, main.luz_assada.ultimo_vertices])
	var apagada := _luz_no_chao(main, Vector3.ZERO)
	_confere(apagada < antes * 0.6, "a luz dela some do chão (%.2f -> %.2f)" % [antes, apagada])
	await _segundos(1.0)
	_confere(not (por["luz_quadrada"]["no"] as Node3D).transform.is_equal_approx(por["luz_quadrada"]["base"]), "fica pendurada")
	re.consertar()
	await _esperar_luz(main.luz_assada)
	var volta := _luz_no_chao(main, Vector3.ZERO)
	_confere(absf(volta - antes) < 0.01, "na onda seguinte a luz volta igual (%.2f)" % volta)
	_confere((por["luz_quadrada"]["no"] as Node3D).transform.is_equal_approx(por["luz_quadrada"]["base"]), "e ela volta para o lugar")
	re._empurrar_pendulo(por["luz_galpao"], Vector3.RIGHT, 2.0)
	await _segundos(0.3)
	_confere((por["luz_galpao"]["ang"] as Vector2).length() > 0.05, "a pendente balança")

	print("Vidro")
	var de := Vector3(-5, 1.6, 2)
	var ate := Vector3(-5, 1.6, -2)
	b = _raio(main, de, ate)
	b["collider"].get_meta("interativo").levar_tiro(b["collider"], b["position"], Vector3.FORWARD, 30.0)
	_confere(re._trincas.size() == 1 and not por["painel_vidro"].get("quebrado", false), "1º tiro trinca")
	b["collider"].get_meta("interativo").levar_tiro(b["collider"], b["position"], Vector3.FORWARD, 60.0)
	for k in 4:
		await physics_frame
	_confere(por["painel_vidro"].get("quebrado", false) and re._trincas.is_empty(), "com mais dano estoura")
	_confere(_raio(main, de, ate).is_empty(), "o tiro passa pelo buraco")
	_confere(not _raio(main, Vector3(-5, 0.4, 2), Vector3(-5, 0.4, -2)).is_empty(), "embaixo ainda segura quem anda")

	print("Geladeira, carro e impressora")
	re.usar(por["geladeira_copa"]["no"])
	await _segundos(0.7)
	_confere((por["geladeira_copa"]["portas"] as Array).size() == 2 and absf(por["geladeira_copa"]["portas"][0].rotation.y) > 1.5, "a geladeira abre com o E")
	_confere(main.telas.telas_acesas().any(func(l: Dictionary) -> bool: return l["cor"] == Color("#C9F1FF")), "e ilumina em volta")
	re.reagir(por["carro_hatch"], Vector3.ZERO, Vector3.RIGHT)
	re.reagir(por["impressora_salao"], Vector3.ZERO, Vector3.RIGHT)
	_confere(re._alarmes.size() == 1, "o carro dispara o alarme")
	await _segundos(6.5)
	_confere(re._alarmes.is_empty() and main.telas.vivas.is_empty(), "alarme e geladeira se apagam sozinhos")
	_confere(absf(por["geladeira_copa"]["portas"][0].rotation.y) < 0.01, "a geladeira fecha")
	_confere(re._mexendo.is_empty() and (por["impressora_salao"]["no"] as Node3D).transform.is_equal_approx(por["impressora_salao"]["base"]), "a impressora para no lugar")

	print("Vaso de planta")
	var vaso: Dictionary = {}
	for o in main.interativos._objetos:
		if o["def"].get("vaso", false):
			vaso = o
	var no_vaso: Node3D = vaso["no"]
	var onde: Vector3 = vaso["corpo"].global_position + Vector3.UP * 0.25
	main.interativos.levar_tiro(vaso["corpo"], onde, Vector3.RIGHT, 15.0)
	_confere(not vaso["quebrou"], "o 1º tiro de pistola só empurra")
	var filhos := re.get_child_count()
	main.interativos.levar_tiro(vaso["corpo"], onde, Vector3.RIGHT, 15.0)
	_confere(vaso["quebrou"] and re.get_child_count() >= filhos + 8, "o 2º despedaça em cacos (%d peças)" % (re.get_child_count() - filhos))
	await _segundos(1.0)
	_confere(re.get_child_count() == filhos + 2, "os cacos parados viram uma malha só, mais a terra")
	_confere(not is_instance_valid(vaso["corpo"]) and no_vaso.global_basis.y.angle_to(Vector3.UP) > 0.6, "a planta tomba e não segura mais tiro")

	print("Explosão")
	re.explosao(Vector3(0, 2.0, 0), 4.0)
	_confere(por["luz_quadrada"]["quebrada"], "explosão perto estoura a luminária")
	main._sair_do_teste()
	await process_frame
	var limpo := true
	for no in c._nos:
		limpo = limpo and not no.has_meta("luz_apagada")
	_confere(limpo and main.luz_assada._apagadas.is_empty(), "ao sair do teste nada fica apagado")
	print("RESULTADO: %d erro(s)" % _erros)
	quit(1 if _erros > 0 else 0)
