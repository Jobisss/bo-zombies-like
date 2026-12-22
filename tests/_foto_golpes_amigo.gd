extends "res://tests/_foto_efeitos_amigo.gd"
## Os efeitos curtos (golpe, chicote, café, laser), quadro a quadro. Rodar com --fixed-fps 30.


func _dono(_net: bool) -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	rede.criar("Rafa", true)
	filhos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"-s", "tests/teste_multiplayer.gd", "--", "local", "convidado", "127.0.0.1", "0"]))
	await esperar(func() -> bool: return rede.jogadores.size() == 2, 40.0)
	var a: int = rede.jogadores.keys()[1]
	await la(a, "rede.pedir('gabi', true)")
	await esperar(rede.pode_comecar, 5.0)
	rede.comecar()
	await esperar(func() -> bool: return rede.partida and rede.partida.main != null, 60.0)
	var p := rede.partida
	await esperar(func() -> bool: return p.valendo, 120.0)
	var m: Node3D = p.main
	m.horda.ligada = false
	m.atirador.visible = false
	var j: Jogador = m.jogador
	var v: Vector3 = j.global_position - j.global_basis.z * 2.2 - j.global_basis.x * 0.9
	await la(a, "m.jogador.set('global_position', Vector3(%f, %f, %f))" % [v.x, v.y, v.z])
	await la(a, "m.jogador.set('rotation', Vector3(0, %f, 0))" % (j.rotation.y - 1.25))
	var r: JogadorRemoto = p.remotos[a]
	for arma: Array in [["katana", "golpe", ["direita_esquerda", 0.34], 6], ["katana", "golpe", ["cima_baixo", 0.5], 8],
			["teclado_mecanico", "golpe", ["direita_esquerda", 0.58], 8], ["fibra_laser", "laser", [], 3], ["cafeteira", "cafe", [], 7],
			["chicote_rede", "chicote", [], 4], ["mouse_bumerangue", "mouse", [], 6]]:
		await la(a, "m.atirador.dar_arma(%d)" % m.atirador.indice_de(arma[0]))
		await esperar(func() -> bool: return r.id_arma() == arma[0], 3.0)
		for q in 20:
			await process_frame
		var frente := -r.global_basis.z
		var alvo := r.global_position + frente * 5.0 + Vector3(0, 1.0, 0)
		var d: Array = arma[2]
		match arma[1]:
			"laser", "cafe": d = [alvo]
			"chicote": d = [r.global_position + Vector3(0, 1.5, 0), frente, 6.0]
			"mouse": d = [frente, 10.0]
		r.efeitos.mostrar(arma[1], d)
		await _foto("golpe_%s_%s" % [arma[0], str(d[0]).left(4) if arma[1] == "golpe" else ""], arma[3])
	rede.sair()
	await segundos(0.3)
