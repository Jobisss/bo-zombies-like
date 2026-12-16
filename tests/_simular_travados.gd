extends SceneTree
## Procura criaturas que empacam e não chegam no jogador (não é teste):
## godot --headless --path . -s tests/_simular_travados.gd -- <mapa> [segundos] [abrir_portas]
## O jogador fica parado no começo e "mata" quem chega perto (2,5 m). Quem fica 10 s sem
## chegar mais perto do jogador (e não está arrancando tábua) é listado como travado.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var mapa := args[0]
	var seg := float(args[1]) if args.size() > 1 else 240.0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar(mapa)
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	var j: Jogador = main.jogador
	var t0 := Time.get_ticks_msec()
	while not h.nav_pronta and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	h._t_pausa = 0.5
	var pr: Progressao = main.progressao
	var andar := args.size() > 2
	if andar:
		for area in pr.areas():
			pr.liberar(area)
		await create_timer(3.0).timeout
	var t_mudar := 0.0
	var melhor := {}
	var t_melhor := {}
	var relatados := {}
	var t := 0.0
	var mortos := 0
	while t < seg:
		await physics_frame
		t += 1.0 / 60.0
		h.vida_jogador = 100.0
		if andar and t >= t_mudar:
			t_mudar = t + 20.0
			var zn: Dictionary = pr.zonas.pick_random()
			var r: Rect2 = zn["r"]
			var alvo := Vector3(r.get_center().x + randf_range(-0.3, 0.3) * r.size.x, 0.5, r.get_center().y + randf_range(-0.3, 0.3) * r.size.y)
			var mapa_nav := j.get_world_3d().navigation_map
			alvo = NavigationServer3D.map_get_closest_point(mapa_nav, alvo)
			j.global_position = alvo + Vector3(0, 0.05, 0)
			pr.zona_jogador = pr.zona_em(alvo)
			print("  jogador -> %s %s" % [zn["nome"], alvo])
			melhor.clear()
		for z in h.vivos.duplicate():
			if not is_instance_valid(z) or z.morto:
				continue
			var id: int = z.get_instance_id()
			var d: float = z.global_position.distance_to(j.global_position)
			if d < 2.5:
				z.levar_dano(1e9)
				mortos += 1
				continue
			if not melhor.has(id) or d < float(melhor[id]) - 0.3 or z.na_janela != Vector3.INF:
				melhor[id] = d
				t_melhor[id] = t
			elif t - float(t_melhor[id]) > 10.0 and not relatados.has(id):
				relatados[id] = true
				var ag: NavigationAgent3D = z._agente
				print("TRAVADO t=%d tipo=%d pos=%s dist=%.1f vel=%.2f rast=%s esc=%.1f janela=%s alvo_nav=%s fim=%s" % [t, z.tipo, z.global_position, d, z._vel_atual, z.rastejando, z._escalando, z.na_janela, ag.get_next_path_position() if ag else "-", ag.is_navigation_finished() if ag else "-"])
		if int(t * 60) % 1800 == 0:
			print("t=%3d onda=%d vivos=%d mortos=%d travados=%d trazidos=%d" % [t, h.onda, h.vivos.size(), mortos, relatados.size(), h.reposicionados])
	for tz in h.trazidos:
		print("TRAZIDO ", tz)
	quit()
