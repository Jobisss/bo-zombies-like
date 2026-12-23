extends SceneTree
## Curto protegendo o Pesado no térreo, visto pelo jogador, quadro a quadro (não é teste):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 -s tests/_foto_curto_mapa.gd -- <pasta> [filme]
## Sem "filme" salva alguns momentos; com "filme", todos os quadros (depois: ffmpeg -framerate 30).

const TIROS := [40, 48, 56]  # no Pesado: o escudo segura
const CORTE := 85  # no cabo: a bolha estoura, o Curto tomba e depois dá o bote


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var filme := "filme" in a
	var rede := Rede.pegar(self)
	rede.porta_teste = 24688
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
	h.onda = 6
	h._t_dano = 999.0
	var praca := Vector3(18, 0.02, 35)
	j.global_position = praca + Vector3(0, 0, 7.0)
	j.rotation.y = 0.0
	j.definir_inclinacao(-0.12)
	var p := h.nascer(ModeloZumbi.Tipo.PESADO, false, praca + Vector3(0.8, 0, -0.6))
	var c := h.nascer(ModeloZumbi.Tipo.CURTO, false, praca + Vector3(-1.6, 0, -1.0))
	for um: Zumbi in [p, c]:
		um._nascendo = 0.02
		um.na_janela = Vector3.INF
		um.global_position = praca + (Vector3(0.8, 0, -0.6) if um == p else Vector3(-1.6, 0, -1.0))
		um.alvo = j
	c.conexao._espera_bote = 99.0
	for q in 210:
		h.vida_jogador = 100.0
		if q == CORTE:
			p.fixo = true
		await process_frame
		var foco := c.conexao._origem() if q > 64 else p.centro()
		var d := foco - j.global_position
		j.rotation.y = lerp_angle(j.rotation.y, atan2(-d.x, -d.z), 0.2)
		if q in TIROS:
			rede.partida.main.atirador._disparar()
		if q == CORTE:
			c.levar_dano_regioes({"cabo": 1.0})
		if filme:
			root.get_texture().get_image().save_jpg("%s/q%04d.jpg" % [a[0], q], 0.9)
		elif q in [14, 50, 87, 100, 125, 140, 150]:
			root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [a[0], q], 0.9)
			print(q, " aliado ", c.conexao.aliado != null, " carga ", c.conexao.carga, " dist ", snappedf(c.global_position.distance_to(p.global_position), .1), " vida pesado ", p.vida, "/", p.vida_max)
	print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
