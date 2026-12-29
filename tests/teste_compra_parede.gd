extends SceneTree
## Nenhuma compra (arma na parede, posto, Caixa, máquina, porta) funciona do outro lado de uma parede,
## e todas continuam funcionando de frente.
## godot --headless --path . -s tests/teste_compra_parede.gd
var falhas := 0


func ok(c: bool, m: String) -> void:
	print(("  ok  " if c else "  FALHOU  ") + m)
	if not c:
		falhas += 1


func _initialize() -> void:
	for mapa in ["terreo_expandido", "referencia_terreo"]:
		await _mapa(mapa)
	print("TESTE COMPRA PELA PAREDE: ", "PASSOU" if falhas == 0 else "FALHOU (%d)" % falhas)
	quit(0 if falhas == 0 else 1)


func _mapa(mapa: String) -> void:
	print(mapa)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar(mapa)
	await process_frame
	main._entrar_no_teste()
	for k in 5:
		await physics_frame
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var loja: Loja = main.loja
	var perks: Perks = main.perks
	var pr: Progressao = main.progressao
	var esp := j.get_world_3d().direct_space_state
	# [nome, ponto, nó, quem acha: () -> o que está perto]
	var alvos: Array = []
	var da_loja: Array = loja.postos + loja.itens
	if loja.caixa:
		da_loja += loja.caixa.alvos()
	for x: Dictionary in da_loja:
		alvos.append([x["centro"], x["i"], func() -> int: return int(loja._mais_perto().get("i", -1))])
	for p: Dictionary in perks.postos:
		alvos.append([p["pos"], p["i"], func() -> int:
			perks._process(0.0)
			return int(perks._perto.get("i", -1))])
	for p: Dictionary in pr.portas:
		var caixa := Catalogo.aabb("porta_paga", main.construtor._esc(main.construtor.pecas[p["i"]]))
		alvos.append([(p["no"] as Node3D).global_transform * caixa.get_center(), p["i"], func() -> int:
			pr._process(0.0)
			return int(pr._porta_perto.get("i", -1))])
	var forma := CapsuleShape3D.new()
	forma.radius = 0.33
	forma.height = 1.4
	var cabe := PhysicsShapeQueryParameters3D.new()
	cabe.shape = forma
	cabe.collision_mask = 1
	for a: Array in alvos:
		var c: Vector3 = a[0]
		var i: int = a[1]
		var no: Node3D = main.construtor._nos[i]
		var de_frente := 0
		var pela_parede := 0
		for k in 24:
			for r: float in [0.6, 0.9, 1.2, 1.5, 1.8]:
				var ang := TAU * k / 24.0
				var p := Vector3(c.x + cos(ang) * r, 0.05, c.z + sin(ang) * r)
				cabe.transform = Transform3D(Basis(), p + Vector3.UP * 0.95)
				if not esp.intersect_shape(cabe, 1).is_empty():
					continue
				j.global_position = p
				j.olhar_para(c)
				j.camera.rotation = Vector3(j.inclinacao(), 0, 0)
				j.camera.position.y = Jogador.OLHO_EM_PE
				if (a[2] as Callable).call() != i:
					continue
				# parede de verdade no meio, da cintura à cabeça?
				var paredes := 0
				for h: float in [1.0, 1.4, 1.8, 2.2]:
					var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * h, Vector3(c.x, p.y + h, c.z), 1)
					var b := esp.intersect_ray(q)
					if not b.is_empty() and not no.is_ancestor_of(b["collider"]):
						paredes += 1
				if paredes == 4:
					pela_parede += 1
				else:
					de_frente += 1
		var d: Dictionary = main.construtor.pecas[i]
		ok(de_frente > 0 and pela_parede == 0, "%s %s (%.1f, %.1f): %d lugares certos, %d pela parede" % [d["id"], d["rotulo"], d["x"], d["z"], de_frente, pela_parede])
	main.queue_free()
	await process_frame
