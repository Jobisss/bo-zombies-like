extends SceneTree
## Fotos e quadros de vídeo das criaturas trabalhando para o jogador (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 \
##   -s tests/_foto_servico_chicote.gd -- <pasta> <nivel 0 a 2> <segundos> [briga] [parado]
## Sem "parado", o jogo grava um JPG por quadro (q_0000.jpg...).

var h: Horda
var j: Jogador
var at: Atirador


func _nasce(tipo: int, pos: Vector3) -> Zumbi:
	var z := h.nascer(tipo, false, pos, PI)
	z.global_position = pos
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	return z


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.abrir_estande()
	await process_frame
	main._entrar_no_teste()
	h = main.horda
	h.onda = 6
	h.ligada = false
	j = main.jogador
	j.set_physics_process(false)
	at = main.atirador
	at.tem_drone = false
	at.cancelar_drone()
	for k in 60:
		await process_frame
	var i := at.indice_de(Atirador.ID_CHICOTE)
	for n in int(args[1]):
		Turbo.subir(at.armas[i])
	at.possui[i] = true
	j.global_position = Vector3(0, 0.05, 1)
	j.olhar_para(Vector3(0, 0.9, -6))
	at.trocar_para(i)
	var tipos := [0, 2, 0, 0, 0, 4, 0, 0, 2, 0, 0, 0]
	for k in tipos.size():
		_nasce(tipos[k], Vector3(k % 4 * 1.7 - 2.6, 0.05, -3.8 - 3.0 * floorf(k / 4.0)))
	for z in h.vivos:
		z.alvo = j
		z.ritmo = 0.6  # dá tempo de ver
	var briga := args.has("briga")
	var parado := args.has("parado")
	var total := int(float(args[2]) * 30.0)
	var proxima := 8
	for q in total:
		await process_frame
		h.vida_jogador = 100.0
		var vagas: int = ServicoChicote.LIMITE[Turbo.nivel(at.arma())] - at.equipe_chicote().size()
		if briga and q == 12:
			at.especiais.usar()
		elif not briga and q >= proxima and vagas > 0:
			var melhor: Zumbi = null
			for z in h.vivos:
				if ServicoChicote.pode(z) and (melhor == null or z.global_position.distance_to(j.global_position) < melhor.global_position.distance_to(j.global_position)):
					melhor = z
			if melhor:
				j.olhar_para(melhor.centro())
				at._disparar()
				proxima = q + 42
		elif not briga and q > proxima - 22:
			j.olhar_para(Vector3(0, 0.9, -6))
		if not parado:
			root.get_texture().get_image().save_jpg(args[0].path_join("q_%04d.jpg" % q), 0.9)
		elif q % 15 == 14:
			root.get_texture().get_image().save_jpg(args[0].path_join("p_%04d.jpg" % q), 0.92)
	quit()
