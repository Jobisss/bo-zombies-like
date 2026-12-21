extends SceneTree
## Simula ondas no térreo expandido (todas as áreas abertas) com o jogador parado no começo (não é teste):
## godot --headless --path . -s tests/_simular_terreo_expandido.gd -- [segundos]
func _initialize() -> void:
	var a_pos := []
	if OS.get_cmdline_user_args().size() > 1:
		var v := OS.get_cmdline_user_args()[1].split(",")
		a_pos.append(Vector3(float(v[0]), 0.1, float(v[1])))
	var seg := float(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 90.0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	var pr: Progressao = main.progressao
	var b: Barricadas = main.barricadas
	h._t_pausa = 0.5
	for area in pr.areas():
		pr.liberar(area)
	for porta in pr.portas:  # portões da história (missão) também
		pr.abrir_pela_missao(porta)
	if a_pos.size() > 0:
		main.jogador.global_position = a_pos[0]
	var nasc := 0
	var dentro := {}
	var ultimo := {}
	var parado := {}
	var t := 0.0
	var vistos := {}
	while t < seg:
		await physics_frame
		t += 1.0 / 60.0
		h.vida_jogador = 100.0
		for z in h.vivos:
			if not is_instance_valid(z): continue
			var id := z.get_instance_id()
			if not vistos.has(id):
				vistos[id] = true
				nasc += 1
			var zn := pr.zona_em(z.global_position)
			if zn != "" and zn != "Pátio" and zn != "Arena":
				if not dentro.has(id): dentro[id] = t
				elif t - float(dentro[id]) > 3.0 and not z.morto: z.levar_dano(1e6)
			var p: Vector3 = z.global_position
			if ultimo.has(id) and (ultimo[id] as Vector3).distance_to(p) < 0.02 and z.na_janela == Vector3.INF and p.distance_to(main.jogador.global_position) > 2.0:
				parado[id] = parado.get(id, 0.0) + 1.0 / 60.0
			else:
				parado[id] = 0.0
			ultimo[id] = p
		if int(t * 60) % 600 == 0:
			var tab := 0
			for j in b.janelas: tab += int(j["tabuas"])
			var travados := 0
			for k in parado: if parado[k] > 4.0: travados += 1
			print("t=%3d onda=%d vivos=%d nasceram=%d entraram=%d tabuas=%d travados=%d" % [t, h.onda, h.vivos.size(), nasc, dentro.size(), tab, travados])
	for z in h.vivos:
		if is_instance_valid(z): print("  zumbi ", z.global_position, " zona=", pr.zona_em(z.global_position), " janela=", z.na_janela, " vel=", z._vel_atual)
	print("jogador ", main.jogador.global_position)
	quit()
