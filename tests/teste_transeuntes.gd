extends SceneTree
## Funcionários andando no mapa da história (transeuntes.gd) e pessoas com os pés no chão:
## godot --headless --path . --fixed-fps 60 -s tests/teste_transeuntes.gd

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	print("  ok  " if cond else "  FALHOU  ", msg)
	if not cond:
		_erros += 1


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	var t0 := Time.get_ticks_msec()
	main._entrar_no_teste()
	print("entrar no mapa: %d ms" % (Time.get_ticks_msec() - t0))
	var ce: Cenas = main.cenas
	var j: Jogador = main.jogador
	var tr: Transeuntes = ce.get_node("Transeuntes")
	while not tr.pronto and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	print("malha pronta: %d ms, %d lugares" % [Time.get_ticks_msec() - t0, tr.lugares.size()])
	for k in 40:
		ce.dialogo.avancar()
	var espaco := j.get_world_3d().direct_space_state
	# ---- ninguém voando: os pés de cada personagem no piso
	for a in ce.alvos + ce.figurantes:
		if String(a["tipo"]) not in ["npc", "npc_cabelo_longo", "npc_sentado", "npc_gato"]:
			continue
		var no: Node3D = a["no"]
		var fora: Array[RID] = [j.get_rid()]
		for f in no.find_children("*", "StaticBody3D", true, false):
			fora.append((f as StaticBody3D).get_rid())
		var bate := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(no.global_position + Vector3.UP * 0.3, no.global_position + Vector3.DOWN * 2.0, 1, fora))
		var vao := 9.0 if bate.is_empty() else no.global_position.y - (bate["position"] as Vector3).y
		_confere(absf(vao) < 0.08, "%s com os pés no chão (%.2f m)" % [a["id"], vao])
	# ---- os funcionários
	_confere(tr.pessoas.size() == Transeuntes.GENTE.size(), "%d funcionários no mapa" % tr.pessoas.size())
	_confere(ce.figurantes.size() == 4 and ce.lugares.sentados.size() == 10, "4 pessoas trabalhando na recepção")
	for p in tr.pessoas:
		print("     %-6s em %s perto de %s" % [p.nome, p.global_position.snapped(Vector3.ONE * 0.1), tr.lugares[p.lugar]["id"]])
	var altos := tr.lugares.filter(func(l: Dictionary) -> bool: 
		var y: float = (l["pos"] as Vector3).y
		return y > float(l["y"]) + 0.4 or (y > 0.75 and y < 2.7))
	_confere(altos.is_empty(), "ninguém para em cima de bancada (%s)" % str(altos))
	var por_andar := {"térreo": 0, "1º andar": 0}
	for p in tr.pessoas:
		por_andar["térreo" if p.global_position.y < 2.0 else "1º andar"] += 1
	_confere(por_andar.values().min() >= 2, "tem gente no térreo e no 1º andar (%s)" % str(por_andar))
	var corpos := 0
	for p in tr.pessoas:
		corpos += p.find_children("*", "CollisionObject3D", true, false).size()
	_confere(corpos == 0, "nenhum tem colisão: o jogador passa por eles")
	var andou := {}
	var antes := {}
	var parede := {}
	var fora_piso := {}
	var seguidos := {}
	var subiu := {}
	for q in 60 * 60:  # 1 minuto de jogo, o jogador indo de um em um
		if q % 300 == 0:
			j.global_position = tr.pessoas[(q / 300) % tr.pessoas.size()].global_position + Vector3(0.6, 0.1, 0)
			j._seguro = Vector3.INF
		await process_frame
		if q % 6:
			continue
		for p in tr.pessoas:
			var pos := p.global_position + Vector3.UP * 1.0
			if p.global_position.y > 5.0:
				subiu[p.nome] = pos
			if antes.has(p):
				var de: Vector3 = antes[p]
				andou[p] = float(andou.get(p, 0.0)) + de.distance_to(pos)
				if de.distance_to(pos) > 0.02:
					var bate := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de, pos, 1, [j.get_rid()]))
					if not bate.is_empty():
						parede[p.nome] = pos
			antes[p] = pos
			if p.perto:
				var chao := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(pos, pos + Vector3.DOWN * 2.0, 1, [j.get_rid()]))
				if chao.is_empty() or absf((chao["position"] as Vector3).y - p.global_position.y) > 0.12:
					seguidos[p] = int(seguidos.get(p, 0)) + 1
				else:
					seguidos[p] = 0
				if int(seguidos[p]) >= 5:  # subir um degrau leva menos que isso (0,5 s)
					fora_piso[p.nome] = pos if chao.is_empty() else (chao["position"] as Vector3).y - p.global_position.y
	var parados := []
	for p in tr.pessoas:
		if float(andou.get(p, 0.0)) < 5.0:
			parados.append("%s %.1f" % [p.nome, float(andou.get(p, 0.0))])
	_confere(parados.is_empty(), "todos andaram em 1 minuto (%s)" % str(parados))
	_confere(subiu.is_empty(), "ninguém no andar da Referência (%s)" % str(subiu))
	_confere(parede.is_empty(), "ninguém atravessou parede (%s)" % str(parede))
	_confere(fora_piso.is_empty(), "ninguém voando nem afundado (%s)" % str(fora_piso))
	var t := Time.get_ticks_usec()
	for k in 200:
		tr._process(1.0 / 60.0)
	print("custo do script: %.2f ms por quadro" % ((Time.get_ticks_usec() - t) / 200000.0))
	main._sair_do_teste()
	await process_frame
	_confere(not is_instance_valid(tr), "ao sair do teste todos somem")
	print("ERROS: %d" % _erros)
	quit(_erros)
