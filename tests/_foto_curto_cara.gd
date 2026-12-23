extends SceneTree
## O Curto agarra na cara do jogador, sai com E, e depois a arma recarrega com a espiral (não é teste):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 -s tests/_foto_curto_cara.gd -- <pasta> [filme]
## Sem "filme" salva alguns momentos; com "filme", todos os quadros (depois: ffmpeg -framerate 30).

const RECARGA := 60  # quadros depois de ele cair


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
	var at: Atirador = rede.partida.main.atirador
	h.esperando_inicio = true
	h.onda = 6
	h._t_dano = 999.0
	var praca := Vector3(18, 0.02, 35)
	j.global_position = praca + Vector3(0, 0, 5.0)
	j.rotation.y = 0.0
	j.definir_inclinacao(-0.12)
	var c := h.nascer(ModeloZumbi.Tipo.CURTO, false, praca)
	c._nascendo = 0.02
	c.na_janela = Vector3.INF
	c.global_position = praca + Vector3(-1.0, 0, -1.0)
	c.alvo = j
	c.conexao._espera_bote = 0.4
	var cara := c.conexao.cara
	cara.chance = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var agarrou := -1
	var caiu := -1
	for q in 330:
		await process_frame
		if agarrou < 0 and cara.grudado():
			agarrou = q
			print("agarrou no quadro ", q)
		if cara.grudado() and q > agarrou + 12 and (q - agarrou) % 6 == 0:
			for aperta: bool in [true, false]:  # a tecla de verdade
				var e := InputEventKey.new()
				e.keycode = KEY_E
				e.physical_keycode = KEY_E
				e.pressed = aperta
				Input.parse_input_event(e)
		if agarrou > 0 and caiu < 0 and not cara.grudado():
			caiu = q
			print("caiu no quadro ", q)
		if caiu > 0 and q == caiu + RECARGA:
			at.municao[at.indice]["pente"] = 1
			at.recarregar()
		var foto := (agarrou > 0 and q in [agarrou + 3, agarrou + 11, agarrou + 44]) \
			or (caiu > 0 and q in [caiu + 4, caiu + 14, caiu + 30, caiu + RECARGA + 12, caiu + RECARGA + 30])
		if filme:
			root.get_texture().get_image().save_jpg("%s/q%04d.jpg" % [a[0], q], 0.9)
		elif foto:
			root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [a[0], q], 0.9)
	quit()
