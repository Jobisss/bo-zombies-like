extends SceneTree
## Ramal no térreo, visto pelo jogador, quadro a quadro (não é teste):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 -s tests/_foto_ramal_mapa.gd -- <pasta> [filme]
## Sem "filme" salva só alguns momentos; com "filme", todos os quadros (depois: ffmpeg -framerate 30).

func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var filme := "filme" in a
	var rede := Rede.pegar(self)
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
	h.onda = 3
	var praca := Vector3(18, 0.02, 35)
	j.global_position = praca + Vector3(0, 0, 6.0)
	j.rotation.y = 0.0
	j.definir_inclinacao(-0.12)
	var z := h.nascer(ModeloZumbi.Tipo.RAMAL, false, praca + Vector3(0, 0, -1.0))
	z._nascendo = 0.02
	z.alvo = j
	z.fone._espera_lance = 0.8
	h.nascer(ModeloZumbi.Tipo.ERRANTE, false, praca + Vector3(2.4, 0, -1.8)).fixo = true
	h.nascer(ModeloZumbi.Tipo.ERRANTE, false, praca + Vector3(-2.6, 0, -1.4)).fixo = true
	h._t_dano = 99.0
	var antes := -1
	var na_fase := 0
	for q in 260:
		h.vida_jogador = maxf(h.vida_jogador, 60.0)
		await process_frame
		var d := z.centro() - j.global_position
		j.rotation.y = lerp_angle(j.rotation.y, atan2(-d.x, -d.z), 0.2)
		var fase: int = z.fone.fase
		na_fase = na_fase + 1 if fase == antes else 0
		antes = fase
		if filme:
			root.get_texture().get_image().save_jpg("%s/q%04d.jpg" % [a[0], q], 0.9)
		elif na_fase == 8 or (q == 30):
			root.get_texture().get_image().save_jpg("%s/%03d_%s.jpg" % [a[0], q, FoneRamal.Fase.keys()[fase]], 0.9)
	print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
