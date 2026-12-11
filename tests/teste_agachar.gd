extends SceneTree
## Agachar (Ctrl ou C): câmera desce, anda devagar, não pula, não levanta embaixo de teto baixo
## e o anti-trava não confunde agachado embaixo de algo com "preso".
var falhas := 0
func ok(c: bool, m: String) -> void:
	print(("  ok  " if c else "  FALHOU  ") + m)
	if not c: falhas += 1

func tecla(k: Key, sim: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = sim
	Input.parse_input_event(e)
	Input.flush_buffered_events()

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
	ok(j.is_on_floor() and not j.agachado, "começa de pé no chão")
	ok(absf(j.camera.position.y - Jogador.OLHO_EM_PE) < 0.01, "olho na altura de pé")

	tecla(KEY_C, true)
	for k in 40: await physics_frame
	var cap := (j._forma.shape as CapsuleShape3D)
	ok(j.agachado, "C agacha")
	ok(j.camera.position.y < Jogador.OLHO_AGACHADO + 0.05, "câmera desceu (%.2f)" % j.camera.position.y)
	ok(absf(cap.height - Jogador.ALT_AGACHADO) < 0.01, "cápsula ficou baixa")
	ok(j.global_position.distance_to(firme) < 0.15, "agachar não mexe o jogador do lugar")

	# pular agachado não funciona
	tecla(KEY_SPACE, true)
	for k in 6: await physics_frame
	ok(j.global_position.y < firme.y + 0.1, "agachado não pula")
	tecla(KEY_SPACE, false)

	# anda mais devagar
	tecla(KEY_W, true)
	tecla(KEY_SHIFT, true)
	for k in 4: await physics_frame
	var hv := Vector2(j.velocity.x, j.velocity.z).length()
	ok(hv > 0.5 and hv <= Jogador.VEL_AGACHADO + 0.01, "anda devagar agachado, mesmo com Shift (%.2f)" % hv)
	tecla(KEY_W, false)
	tecla(KEY_SHIFT, false)
	for k in 10: await physics_frame
	var aqui := j.global_position

	# teto baixo em cima: solta o C e continua agachado; anti-trava não dispara
	var teto := StaticBody3D.new()
	teto.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(3, 0.2, 3)
	cs.shape = bx
	teto.add_child(cs)
	main.add_child(teto)
	teto.global_position = aqui + Vector3(0, 1.25, 0)
	await physics_frame
	tecla(KEY_C, false)
	for k in 90: await physics_frame
	ok(j.agachado, "embaixo de teto baixo continua agachado")
	ok(j.global_position.distance_to(aqui) < 0.15, "anti-trava não teleporta agachado embaixo de algo (%s)" % j.global_position)
	teto.queue_free()
	for k in 40: await physics_frame
	ok(not j.agachado, "sem o teto, levanta sozinho")
	ok(j.camera.position.y > Jogador.OLHO_EM_PE - 0.05, "câmera voltou (%.2f)" % j.camera.position.y)
	ok(absf(cap.height - Jogador.ALT_EM_PE) < 0.01, "cápsula de pé de novo")

	# Ctrl também agacha
	tecla(KEY_CTRL, true)
	for k in 10: await physics_frame
	ok(j.agachado, "Ctrl agacha")
	tecla(KEY_CTRL, false)
	for k in 10: await physics_frame
	ok(not j.agachado, "soltou Ctrl, levantou")
	print("TESTE AGACHAR: ", "PASSOU" if falhas == 0 else "FALHOU (%d)" % falhas)
	quit()
