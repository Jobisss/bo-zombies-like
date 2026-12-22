extends SceneTree
## Tiros do Ping/Pong cujo alvo some (começo da luta de chefe) e menu de armas sem prender a câmera lenta.
## godot --headless --path . --fixed-fps 60 -s tests/teste_camera_lenta.gd

var _erros := 0


func _confere(ok: bool, msg: String) -> void:
	print("  ok  " if ok else "  FALHOU  ", msg)
	if not ok:
		_erros += 1


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame


## Tempo de verdade: o hitstop e a câmera lenta não seguem o --fixed-fps.
func _espera_ms(ms: int) -> void:
	var fim := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < fim:
		await process_frame


func _peca(id: String, x: float, z: float) -> Dictionary:
	return {"id": id, "x": x, "y": 0.0, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}


func _zumbi(h: Horda, pos: Vector3) -> Zumbi:
	var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, pos, PI)
	z.global_position = pos
	z._nascendo = 0.0
	z.vida = 9999.0
	z.set_physics_process(false)
	return z


func _tecla_q(aperta: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_Q
	ev.pressed = aperta
	root.push_input(ev)


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas := [_peca("spawn_jogador", 0, 0), _peca("ponto_nascimento", 4, 4)]
	for x in range(-4, 5):
		for z in range(-5, 3):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(6)
	var h: Horda = main.horda
	h.ligada = false
	var a: Atirador = main.atirador
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 0)
	j.olhar_para(Vector3(0, 1.55, -10))
	var smg := a.indice_de("smg")
	var luto := a.indice_de("lutogun")
	a.comecar_sobrevivencia()
	a.dar_arma(smg)
	a.dar_arma(luto)
	await _quadros(26)

	# --- os tiros do Ping e da Pong também perdem o alvo assim
	for classe in [PingNpc, PongNpc]:
		var npc: Node3D = classe.new()
		npc.horda = h
		npc.jogador = j
		main.add_child(npc)
		npc.set_process(false)
		npc.set_physics_process(false)
		var z := _zumbi(h, Vector3(0, 0.05, -4))
		var ping: bool = classe == PingNpc
		npc.call("_atirar" if ping else "_jogar_bola", z)
		npc._tontos[z] = 1.0
		h.vivos.erase(z)
		z.queue_free()
		await _quadros(2)
		h.vivos.clear()  # sem outra criatura para a bola quicar
		npc._lutar(0.01)
		npc.call("_mover_tiros" if ping else "_mover_bolas", 0.01)
		_confere((npc._tiros if ping else npc._bolas).is_empty(), "%s: tiro some junto com o alvo" % ("Ping" if ping else "Pong"))
		npc.queue_free()

	# --- o menu de armas não pode deixar o jogo lento para sempre
	var radial: RadialArmas = main.find_children("*", "RadialArmas", true, false)[0]
	a._hitstop(0.05)
	_tecla_q(true)
	_confere(radial.aberto, "menu de armas abre no meio do impacto do tiro")
	await _espera_ms(200)
	_confere(Engine.time_scale <= RadialArmas.TEMPO_LENTO + 0.001, "o tempo continua lento com o menu aberto")
	_tecla_q(false)
	await _espera_ms(50)
	_confere(not radial.aberto and is_equal_approx(Engine.time_scale, 1.0), "fechar o menu devolve o tempo normal (%.2f)" % Engine.time_scale)
	Engine.time_scale = 0.35  # entrada do chefe
	_tecla_q(true)
	_tecla_q(false)
	_confere(is_equal_approx(Engine.time_scale, 1.0), "menu aberto na entrada do chefe não prende a câmera lenta (%.2f)" % Engine.time_scale)

	Engine.time_scale = 1.0
	for som in a._sons:
		som.stop()
	await _espera_ms(160)
	main.queue_free()
	await _quadros(3)
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
