extends SceneTree
## Quanto o jogador aguenta com N Gotejadores em volta, sem atirar nem se curar (não é teste):
##   godot --headless --path . --fixed-fps 60 -s tests/_simular_gosma.gd -- [quantos]
var h: Horda
var j: Jogador


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var quantos := int(a[0]) if a.size() > 0 else 6
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var lista: Array = [["spawn_jogador", 0.0, 0.0], ["ponto_nascimento", 0.0, 8.0]]
	for gx in range(-14, 15):
		for gz in range(-14, 15):
			lista.append(["chao", gx * 2.0, gz * 2.0])
	main.construtor.importar({"pecas": lista.map(func(p: Array) -> Dictionary: return {"id": p[0], "x": p[1], "y": 0.0,
		"z": p[2], "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0, "variante": 0, "cor": "", "textura": "",
		"rotulo": "", "preco": 0, "degraus": 12})})
	main._entrar_no_teste()
	for k in 3:
		await physics_frame
	h = main.horda
	j = main.jogador
	while not h.nav_pronta:
		await physics_frame
	h.ligada = false
	j.set_physics_process(false)
	seed(5)
	for modo: String in ["parado", "andando em círculo", "andando e mudando de lado"]:
		for v in h.vivos:
			v.queue_free()
		h.vivos.clear()
		h.pocas.clear()
		j.global_position = Vector3(0, 0.05, 0)
		h.vida_jogador = 100.0
		h._t_dano = 99.0
		j.lento = 0.0
		for k in quantos:
			var z := h.nascer(ModeloZumbi.Tipo.GOTEJADOR, false, Vector3(0, 0.05, 8).rotated(Vector3.UP, TAU * k / quantos))
			z._nascendo = 0.0
		var t := 0.0
		var lento := 0.0
		var lado := 1.0
		while t < 90.0 and h.vida_jogador > 0.0:
			await physics_frame
			t += 1.0 / 60.0
			lento += 1.0 / 60.0 if j.lento > 0.0 else 0.0
			j.lento = maxf(j.lento - 1.0 / 60.0, 0.0)
			var vel := Jogador.VEL_ANDAR * (0.5 if j.lento > 0.0 else 1.0)
			if modo == "andando em círculo":
				j.global_position += Vector3(cos(t * 0.6), 0, sin(t * 0.6)) * vel / 60.0
			elif modo != "parado":
				if randf() < 1.0 / 50.0:
					lado = -lado
				j.global_position += Vector3(cos(t * 0.2), 0, sin(t * 0.2)) * lado * vel / 60.0
		print("%d delas, %s: %s em %.0f s, vida %.0f, lento %.0f%% do tempo" % [quantos, modo, "caiu" if h.vida_jogador <= 0.0 else "vivo", t, h.vida_jogador, lento / t * 100.0])
	quit()
