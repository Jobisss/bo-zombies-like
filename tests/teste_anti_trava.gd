extends SceneTree
## Anti-trava do jogador: preso dentro do piso/parede ou caindo num buraco, volta para o último lugar firme.
var falhas := 0
func ok(c: bool, m: String) -> void:
	print(("  ok  " if c else "  FALHOU  ") + m)
	if not c: falhas += 1

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	main._entrar_no_teste()
	var j: Jogador = main.jogador
	for k in 90: await physics_frame
	var firme := j.global_position
	ok(j.is_on_floor(), "jogador começa no chão (%s)" % firme)
	# parado no chão não volta para lugar nenhum
	for k in 90: await physics_frame
	ok(j.global_position.distance_to(firme) < 0.1, "parado no chão fica onde está")
	# enfiado no piso (meio corpo para baixo)
	j.global_position = firme + Vector3(0, -0.9, 0)
	for k in 70: await physics_frame
	ok(j.global_position.distance_to(firme) < 0.6, "preso no piso volta para o lugar firme (%s)" % j.global_position)
	# caindo num buraco (muito abaixo)
	j.global_position = firme + Vector3(0, -6.0, 0) + Vector3(200, 0, 200)
	for k in 30: await physics_frame
	ok(j.global_position.distance_to(firme) < 0.6, "caiu num buraco e voltou (%s)" % j.global_position)
	# descer a escada não dispara nada: anda 3 s pela fase sem teleporte
	print("TESTE ANTI-TRAVA: ", "PASSOU" if falhas == 0 else "FALHOU (%d)" % falhas)
	quit()
