extends SceneTree
## Teste automático do mapa interativo: godot --headless --path . -s tests/teste_interativos.gd
## Monitor voa com tiro e apaga a tela, cadeira rola quando o jogador passa, porta abre quando ele
## empurra, explosão espalha tudo, e ao sair do teste tudo volta para o lugar.

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHOU  ", msg)
		_erros += 1


func _peca(id: String, x: float, y: float, z: float, extra := {}) -> Dictionary:
	var d := {"id": id, "x": x, "y": y, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}
	d.merge(extra, true)
	return d


func _quadros(n: int) -> void:
	for k in n:
		await physics_frame
	await process_frame


func _tecla(k: Key, apertada: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = apertada
	Input.parse_input_event(e)


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var c: Construtor = main.construtor
	main.aplicar_tipo_luz("assada", 0.42)

	var lista: Array = []
	for gx in range(-3, 4):
		for gz in range(-3, 4):
			lista.append(_peca("chao", gx * 2.0, 0.0, gz * 2.0))
	lista.append(_peca("mesa_grande", 0.0, 0.05, -4.0))
	lista.append(_peca("monitor", 0.0, 0.80, -4.0))  # 0
	lista.append(_peca("teclado", -2.0, 0.80, -3.6))
	lista.append(_peca("cadeira", 3.0, 0.05, 0.0))
	lista.append(_peca("parede", 0.0, 0.05, 4.0, {"ab_tipo": "porta", "ab_w": 0.9, "ab_h": 2.1, "ab_off": 0.0}))
	lista.append(_peca("porta_vidro", 4.0, 0.05, 4.0))
	lista.append(_peca("spawn_jogador", -4.0, 0.05, 0.0))
	c.importar({"pecas": lista})
	var i_monitor := -1
	var i_teclado := -1
	var i_cadeira := -1
	var i_parede := -1
	for i in c.pecas.size():
		match c.pecas[i]["id"]:
			"monitor": i_monitor = i
			"teclado": i_teclado = i
			"cadeira": i_cadeira = i
			"parede": i_parede = i
	var pos_monitor: Vector3 = c._nos[i_monitor].global_position

	main._entrar_no_teste()
	await _quadros(3)
	var it: Interativos = main.interativos
	_confere(it != null, "modo de teste cria os interativos")
	_confere(it._objetos.size() == 3, "monitor, teclado e cadeira viram objetos (%d)" % it._objetos.size())
	_confere(it._portas.size() == 2, "porta da parede e porta de vidro viram portas (%d)" % it._portas.size())
	_confere(it.qtd_acordados() == 0, "começa tudo parado (congelado)")
	var parados := true
	for o in it._objetos:
		parados = parados and (o["corpo"] as RigidBody3D).freeze
	_confere(parados, "corpos começam congelados (custo quase zero)")
	var agrupada := false
	for mi in c._nos[i_monitor].find_children("*", "MeshInstance3D", true, false):
		agrupada = agrupada or mi.has_meta("agrupada")
	_confere(agrupada and c.qtd_lotes() > 0, "parado, o monitor continua dentro do lote")
	var dob: Node3D = c._nos[i_parede].get_node("Dobradica")
	_confere(is_zero_approx(dob.rotation.y), "porta começa fechada no teste")

	# ---- tiro no monitor
	var j: Jogador = main.jogador
	j.global_position = Vector3(0, 0.05, -1.5)
	await _quadros(2)
	var alvo_m: Vector3 = pos_monitor + Vector3(0.1, 0.38, 0)
	var origem := Vector3(0, 1.6, -1.5)
	main.atirador._raio(origem, (alvo_m - origem).normalized(), 50.0, 40.0, 0, {}, true)
	_confere(it.qtd_acordados() == 1, "tiro acorda o monitor")
	var tela_apagada := false
	var visivel := true
	for mi in c._nos[i_monitor].find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("tela"):
			tela_apagada = (mi as MeshInstance3D).material_override == it._mat_quebrada
		visivel = visivel and (mi as MeshInstance3D).visible and not mi.has_meta("agrupada")
	_confere(tela_apagada, "tela do monitor apaga com o tiro")
	_confere(visivel, "monitor sai do lote e volta a ser desenhado sozinho")
	await _quadros(30)
	var ocultas := 0
	for lote in c._lotes.get_children():
		ocultas += (lote.get_meta("faixas_ocultas", []) as Array).size()
	_confere(ocultas > 0, "o lote esconde o pedaço do monitor (%d faixas)" % ocultas)
	var andou: float = c._nos[i_monitor].global_position.distance_to(pos_monitor)
	_confere(andou > 0.2, "monitor voou com o tiro (%.2f m)" % andou)
	var sombra_lote := 0
	for lote in c._lotes.get_children():
		var v: PackedVector3Array = (lote as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for f in lote.get_meta("faixas_ocultas", []):
			if v.size() > int(f[0]) + 1 and v[int(f[0])] == v[int(f[0]) + int(f[1]) - 1]:
				sombra_lote += 1
	_confere(sombra_lote == ocultas, "vértices do monitor no lote viraram um ponto (somem)")

	# ---- cadeira: jogador anda contra ela
	var pos_cadeira: Vector3 = c._nos[i_cadeira].global_position
	j.global_position = Vector3(3.0, 0.05, 1.6)
	j.rotation.y = 0.0  # olhando para -Z (para a cadeira)
	await _quadros(2)
	_tecla(KEY_W, true)
	await _quadros(25)
	_tecla(KEY_W, false)
	await _quadros(5)
	var rolou: float = c._nos[i_cadeira].global_position.distance_to(pos_cadeira)
	_confere(rolou > 0.3, "cadeira rola quando o jogador passa (%.2f m)" % rolou)
	_confere(absf(c._nos[i_cadeira].global_basis.y.dot(Vector3.UP)) > 0.95, "cadeira continua em pé empurrada")

	# ---- porta: jogador anda contra ela e atravessa
	j.global_position = Vector3(0.0, 0.05, 2.2)
	j.rotation.y = PI  # olhando para +Z (para a porta)
	await _quadros(2)
	_tecla(KEY_W, true)
	var max_ang := 0.0
	for k in 70:
		await physics_frame
		max_ang = maxf(max_ang, absf(dob.rotation_degrees.y))
	_tecla(KEY_W, false)
	_confere(max_ang > 60.0, "porta abre quando o jogador empurra (%.0f°)" % max_ang)
	print("    jogador em ", j.global_position, " porta ", dob.rotation_degrees.y)
	_confere(j.global_position.z > 4.4, "jogador passou pela porta (z = %.2f)" % j.global_position.z)
	# a folha gira para o lado de fora (longe de quem empurrou)
	var folha_z: float = (dob.global_transform * Vector3(0.5, 1.0, 0)).z
	_confere(folha_z > 4.0, "porta abriu para o lado de lá (folha em z = %.2f)" % folha_z)
	# longe: fecha sozinha
	j.global_position = Vector3(-4.0, 0.05, -2.0)
	await _quadros(int((Interativos.PORTA_ESPERA + 1.5) * 60))
	_confere(absf(dob.rotation_degrees.y) < 1.0, "porta fecha sozinha depois (%.0f°)" % dob.rotation_degrees.y)

	# ---- porta de vidro com tiro
	var pv: Dictionary = it._portas.filter(func(p: Dictionary) -> bool: return c.pecas[p["i"]]["id"] == "porta_vidro")[0]
	var piv_v: Node3D = pv["piv"]
	main.atirador._raio(Vector3(4.3, 1.5, 2.0), Vector3(0, 0, 1), 20.0, 40.0, 0, {}, true)
	await _quadros(20)
	_confere(absf(piv_v.rotation_degrees.y) > 45.0, "tiro abre a porta de vidro (%.0f°)" % piv_v.rotation_degrees.y)

	# ---- explosão perto do teclado
	var pos_teclado: Vector3 = c._nos[i_teclado].global_position
	it.explosao(pos_teclado + Vector3(0.3, 0.1, 0.3), 4.0, 240.0)
	await _quadros(20)
	var voou: float = c._nos[i_teclado].global_position.distance_to(pos_teclado)
	_confere(voou > 0.5, "explosão joga o teclado longe (%.2f m)" % voou)
	_confere(it.qtd_acordados() <= Interativos.MAX_ACORDADOS, "limite de objetos se mexendo respeitado")

	# ---- tudo para e congela
	await _quadros(60 * 9)
	_confere(it.qtd_acordados() == 0, "tudo parou e congelou de novo (%d acordados)" % it.qtd_acordados())

	var juntos := 0
	for o in it._objetos:
		juntos += 1 if o.get("no_lote", false) else 0
	_confere(juntos == 3 and it._lotes_parados.size() > 0, "quem parou volta a ser desenhado junto (%d objetos, %d malhas)" % [juntos, it._lotes_parados.size()])
	for o in it._acordados:
		print("    ainda acordado: ", c.pecas[o["i"]]["id"], " v=", (o["corpo"] as RigidBody3D).linear_velocity, " p=", (o["corpo"] as RigidBody3D).global_position)
	# ---- sair do teste: volta tudo
	var mat_quebrada: Material = it._mat_quebrada
	main._sair_do_teste()
	await _quadros(3)
	_confere(main.interativos == null, "sair do teste apaga os interativos")
	var volta: float = c._nos[i_monitor].global_position.distance_to(pos_monitor)
	_confere(volta < 0.001, "monitor volta para o lugar do mapa")
	_confere(c._nos[i_teclado].global_position.distance_to(pos_teclado) < 0.001, "teclado volta para o lugar")
	var dob2: Node3D = c._nos[i_parede].get_node("Dobradica")
	_confere(is_equal_approx(dob2.rotation_degrees.y, 70.0), "no Montador a porta volta entreaberta")
	var tela_ok := false
	for mi in c._nos[i_monitor].find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("tela"):
			tela_ok = (mi as MeshInstance3D).material_override != mat_quebrada
	_confere(tela_ok, "tela do monitor volta acesa")
	_confere(c.pecas.size() == lista.size(), "o mapa não ganhou nem perdeu peças")

	# ---- de novo, para ver se entra e sai sem erro
	main._entrar_no_teste()
	await _quadros(3)
	_confere(main.interativos._objetos.size() == 3, "entra no teste de novo sem problema")
	main._sair_do_teste()
	await _quadros(2)
	c.limpar()

	print("RESULTADO: ", "tudo certo" if _erros == 0 else "%d falha(s)" % _erros)
	quit(_erros)
