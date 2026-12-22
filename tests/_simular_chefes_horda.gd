extends SceneTree
## Os chefes soltos chegam no jogador saindo de cada ponto de nascimento, com todas as portas abertas?
##   godot --headless --path . --fixed-fps 60 -s tests/_simular_chefes_horda.gd


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var rede := Rede.pegar(self)
	rede.criar("Sim", true)
	for k in 5:
		await process_frame
	rede.pedir("bia", true)
	rede.comecar()
	while rede.partida == null or not rede.partida.valendo:
		await process_frame
	var m: Node3D = rede.partida.main
	var h: HordaRede = m.horda
	h.esperando_inicio = true
	h._t_dano = -1e9
	m.progressao.dar_pontos(1000000)
	for p: Dictionary in m.progressao.portas:
		m.progressao.comprar(p)
	for k in 120:
		await physics_frame
	var fim := Time.get_ticks_msec() + 15000
	while (h._assando or h._de_novo or not h.nav_pronta) and Time.get_ticks_msec() < fim:
		await process_frame
	h.onda = 20
	var de := {}
	var pontos: Array = m.progressao.nascimentos
	for k in range(0, pontos.size(), maxi(roundi(pontos.size() / 14.0), 1)):
		var nome := "encarregado" if de.size() % 2 == 0 else "no_fantasma"
		de[h.nascer_chefe(nome, pontos[k]["pos"])] = {"nome": nome, "pos": pontos[k]["pos"], "t": -1.0}
	print(de.size(), " chefes, ", pontos.size(), " pontos")
	var golpes := {}
	var t := 0.0
	while t < 150.0:
		await physics_frame
		t += 1.0 / 60.0
		h._t_vigia -= 1.0 / 60.0
		if h._t_vigia <= 0.0:
			h._t_vigia = 1.0
			h._escolher_alvos()
			h._vigiar_travados(1.0)
		for z: Zumbi in de:
			var c: ChefeSolto = z.get_node("Chefe")
			if c.golpe != "" and c.t_golpe == 0.0:
				golpes[c.golpe] = int(golpes.get(c.golpe, 0)) + 1
			if de[z]["t"] < 0.0 and z.global_position.distance_to(m.jogador.global_position) < 4.0:
				de[z]["t"] = t
	for z: Zumbi in de:
		print("%-12s de %s  chegou em %.0f s  agora a %.1f m" % [de[z]["nome"], de[z]["pos"], de[z]["t"], z.global_position.distance_to(m.jogador.global_position)])
	print("trazidos de volta: ", h.reposicionados, "  golpes: ", golpes)
	quit()
