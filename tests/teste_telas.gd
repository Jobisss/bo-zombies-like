extends SceneTree
## A luz das telas anda com o monitor e some quando a tela apaga (telas.gd).
## godot --headless --path . -s tests/teste_telas.gd
var falhas := 0


func ok(c: bool, txt: String) -> void:
	print(("  ok  " if c else "  FALHOU  ") + txt)
	if not c:
		falhas += 1


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main.aplicar_tipo_luz("noite", 0.42)
	await process_frame
	main._entrar_no_teste()
	# O cenário de conversa não cria uma horda. Evita o prólogo ao posicionar a câmera.
	main.cenas.set_process(false)
	var it: Interativos = main.interativos
	var c: Construtor = main.construtor
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(-18.0, 8.88, -25.6)
	for k in 20: await process_frame
	var telas: Telas = main.telas
	var antes := telas.telas_acesas()
	ok(antes.size() > 0, "telas acesas perto do jogador (%d)" % antes.size())
	# a luz assada não leva mais as telas
	await create_timer(1.0).timeout
	var t0 := Time.get_ticks_msec()
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var sobra := 0
	for l in main.luz_assada._luzes_amostra:
		if l["tipo"] == "tela":
			sobra += 1
	ok(sobra == 0, "nenhuma tela gravada na luz assada")
	# o monitor mais perto: derruba sem apagar (empurra), depois apaga com tiro
	var mon: Dictionary = {}
	var melhor := INF
	for o in it._objetos:
		if String(c.pecas[o["i"]]["id"]).begins_with("monitor"):
			var d := (o["no"] as Node3D).global_position.distance_to(antes[0]["pos"])
			if d < melhor:
				melhor = d
				mon = o
	var corpo: RigidBody3D = mon["corpo"]
	var no: Node3D = mon["no"]
	it._acordar(mon)
	corpo.linear_velocity = Vector3(0, 2.0, 3.0)
	await create_timer(1.5).timeout
	var acha := func() -> Dictionary:
		for l in telas.telas_acesas():
			for f in no.get_children():
				if f is Node3D and String(f.get_meta("tipo", "")) == "tela" and (l["pos"] as Vector3).distance_to((f as Node3D).global_position) < 0.01:
					return l
		return {}
	var l: Dictionary = acha.call()
	ok(not l.is_empty() and (l["pos"] as Vector3).distance_to(antes[0]["pos"]) > 0.3,
		"a luz foi junto com o monitor (andou %.2f m)" % ((l["pos"] as Vector3).distance_to(antes[0]["pos"]) if not l.is_empty() else 0.0))
	it.levar_tiro(corpo, corpo.global_position, Vector3.FORWARD, 40.0)
	await create_timer(0.3).timeout
	ok((acha.call() as Dictionary).is_empty(), "tela apagada não ilumina mais")
	var h: MeshInstance3D = telas._halos
	ok(h.mesh != null, "halos das telas (clima noite) feitos ao vivo")
	print("TESTE TELAS: ", "PASSOU" if falhas == 0 else "FALHOU (%d)" % falhas)
	quit(1 if falhas > 0 else 0)
