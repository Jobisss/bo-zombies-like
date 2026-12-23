extends SceneTree
## Gotejador atacando no térreo, visto pelo jogador, quadro a quadro (não é teste):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 -s tests/_foto_gosma.gd -- <pasta>
## Depois: ffmpeg -framerate 30 -i <pasta>/q%04d.jpg. Bola que pega, bola desviada e o leque de 3.


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var rede := Rede.pegar(self)
	rede.porta_teste = 24689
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
	h.onda = 10
	seed(7)
	var praca := Vector3(18, 0.02, 35)
	j.global_position = praca + Vector3(0, 0, 6.0)
	j.rotation.y = 0.0
	j.definir_inclinacao(-0.1)
	var z := h.nascer(ModeloZumbi.Tipo.GOTEJADOR, false, praca)
	z._nascendo = 0.02
	z.global_position = praca + Vector3(0, 0, -1.0)
	z.alvo = j
	z.gosma._espera = 0.6
	var g := z.gosma
	var de_lado := 1.0
	var fase_antes := 0
	for q in 330:
		await process_frame
		var d := z.centro() - j.global_position
		j.rotation.y = lerp_angle(j.rotation.y, atan2(-d.x, -d.z), 0.25)
		# do segundo ataque em diante, desvia andando de lado quando o círculo aparece
		if g._ataques == 2 and g.bolas.any(func(b: Dictionary) -> bool: return not b["caiu"]):
			j.global_position += j.global_basis.x * de_lado * Jogador.VEL_ANDAR / 30.0
		if g.fase != fase_antes:
			fase_antes = g.fase
			print(q, " fase ", g.fase, " ataques ", g._ataques, " vida ", h.vida_jogador, " dist ", snappedf(d.length(), 0.1))
		root.get_texture().get_image().save_jpg("%s/q%04d.jpg" % [a[0], q], 0.9)
	quit()
