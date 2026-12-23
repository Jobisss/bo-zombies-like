extends SceneTree
## Sargento Rebote no térreo, visto pelo jogador, quadro a quadro (não é teste):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 -s tests/_foto_rebote_mapa.gd -- <pasta> <guarda|bumerangue|salto|furia|morte>

func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	var cena := a[1]
	DirAccess.make_dir_recursive_absolute(a[0])
	var rede := Rede.pegar(self)
	rede.porta_teste = 24700 + absi(cena.hash()) % 200
	rede.criar("Rafa", true)
	for k in 5:
		await process_frame
	rede.pedir("bia", true)
	rede.comecar()
	while rede.partida == null or not rede.partida.valendo:
		await process_frame
	var h: HordaRede = rede.partida.main.horda
	var j: Jogador = rede.partida.main.jogador
	h.esperando_inicio = true
	h.onda = 25
	var praca := Vector3(18, 0.02, 35)
	var longe := 11.5 if cena == "salto" else 5.5
	var pe := praca + Vector3(0, 0, -1)
	j.global_position = pe + Vector3(0, 0, longe)
	j.rotation.y = 0.0
	var s := h.nascer_chefe("rebote", pe)
	s._nascendo = 0.02
	s.na_janela = Vector3.INF
	s.global_position = pe
	s.alvo = j
	s.rotation.y = PI
	var c := s.get_node("Chefe") as ChefeSolto
	c._espera = 999.0
	for k in 12:
		await process_frame
	s.fixo = cena == "morte"
	match cena:
		"guarda":
			c._mandar("guarda", j.global_position)
		"bumerangue":
			c._mandar("mira", j.global_position)
		"salto":
			c._espera = 0.0
		"furia":
			s.vida = s.vida_max * .29
	for q in {"guarda": 105, "bumerangue": 95, "salto": 100, "furia": 45, "morte": 60}[cena]:
		h.vida_jogador = 100.0
		if c.golpe == "":
			c._espera = 999.0
			if cena == "salto" and q < 5:
				c._espera = 0.0
		await process_frame
		var foco := s.rebote.placa.global_position if s.rebote.voo != "" and cena == "bumerangue" else s.global_position + Vector3.UP * 1.1
		if s.rebote.voo != "":
			foco = foco.lerp(s.global_position + Vector3.UP, .7)
		var d := foco - j.camera.global_position
		j.rotation.y = lerp_angle(j.rotation.y, atan2(-d.x, -d.z), 0.25)
		j.definir_inclinacao(clampf(atan2(d.y, Vector2(d.x, d.z).length()), -.6, .4))
		if cena == "guarda" and q in [30, 38, 46, 54]:
			rede.partida.main.atirador._disparar()
		if cena == "bumerangue":  # anda de lado e depois agacha
			j.agachado = q > 26 and q < 75
		if cena == "salto" and q > 12 and q < 40:
			j.global_position.x += 3.8 / 30.0
		if cena == "morte" and q == 6:
			s.levar_dano(1e9)
		root.get_texture().get_image().save_jpg("%s/q%04d.jpg" % [a[0], q], 0.9)
	print(cena, " desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
