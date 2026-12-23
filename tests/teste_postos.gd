extends SceneTree
## Teste dos postos de munição e cura: em cada mapa todos estão presos numa parede, com espaço para
## o jogador na frente, e o aviso de E aparece para quem está em pé diante deles.
## godot --headless --path . -s tests/teste_postos.gd
var falhas := 0


func ok(c: bool, txt: String) -> void:
	print(("  ok  " if c else "  FALHOU  ") + txt)
	if not c:
		falhas += 1


func _initialize() -> void:
	for nome in ["municao_corpo", "municao_recheio", "municao_porta", "cura_corpo", "cura_liquido", "cura_vidro", "lampadas"]:
		var tri := ModeloItens.contar_triangulos(ModeloPostos.malha(nome))
		ok(tri > 0 and tri <= 1100, "%s com %d triângulos" % [nome, tri])
	for id in ["caixa_municao", "kit_medico"]:
		ok(Catalogo.pecas()[id].has("parede"), "%s gruda na parede no Montador" % id)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for par: Array in [["terreo_expandido", 10], ["referencia_terreo", 5], ["sala1_referencia_otimizada", 7]]:
		main.carregar(par[0])
		main.construtor.modo_cena = false  # a sala1 é cenário de história: aqui valem os postos dela
		await process_frame
		main._entrar_no_teste()
		if main.cenas:
			main.cenas.set_process(false)
		main.horda.ligada = false
		for k in 20: await physics_frame
		var loja: Loja = main.loja
		var j: Jogador = main.jogador
		ok(loja.itens.size() == par[1], "%s: %d postos" % [par[0], loja.itens.size()])
		var espaco := (main as Node3D).get_world_3d().direct_space_state
		j.set_physics_process(false)
		j.travado = false
		for it: Dictionary in loja.itens:
			var no: Node3D = it["no"]
			var onde := "%s em %s" % [it["tipo"], no.global_position]
			var frente := no.global_basis.z.normalized()
			var presos := 0
			for x: float in [-0.4, 0.4]:
				for y: float in [0.8, 1.8]:
					var de := no.global_transform * Vector3(x, y, 0.3)
					var q := PhysicsRayQueryParameters3D.create(de, de - frente * 0.4, 7, [j.get_rid()])
					if not espaco.intersect_ray(q).is_empty():
						presos += 1
			ok(presos == 4, "%s: encostado na parede" % onde)
			j.global_position = no.global_position + frente * 1.1
			j.rotation = Vector3(0, atan2(frente.x, frente.z), 0)
			j._inclinacao = 0.0
			j.camera.rotation = Vector3.ZERO
			var cap := CapsuleShape3D.new()
			cap.radius = 0.3
			cap.height = 1.5
			var qc := PhysicsShapeQueryParameters3D.new()
			qc.shape = cap
			qc.transform = Transform3D(Basis(), j.global_position + Vector3(0, 1.1, 0))
			qc.exclude = [j.get_rid()]
			ok(espaco.intersect_shape(qc, 1).is_empty(), "%s: cabe o jogador na frente" % onde)
			j.camera.force_update_transform()
			var perto: Dictionary = loja._mais_perto()
			ok(perto.get("no") == no, "%s: E alcança" % onde)
		main._sair_do_teste()
		await process_frame
	print("TESTE POSTOS: ", "PASSOU" if falhas == 0 else "FALHOU (%d)" % falhas)
	quit(1 if falhas > 0 else 0)
