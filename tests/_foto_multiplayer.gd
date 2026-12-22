extends "res://tests/teste_multiplayer.gd"
## Fotos de uma partida de verdade (dono com tela, 2 convidados sem). Uso:
##   xvfb-run godot --path . -s tests/_foto_multiplayer.gd -- <pasta>


func _foto(nome: String) -> void:
	for q in 6:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(nome + ".png"))


func _dono(_net: bool) -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	rede.criar("Rafa", true)
	for k in 2:
		filhos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"-s", "tests/teste_multiplayer.gd", "--", "local", "convidado", "127.0.0.1", str(k)]))
	await esperar(func() -> bool: return rede.jogadores.size() == 3, 40.0)
	var a: int = rede.jogadores.keys()[1]
	var b: int = rede.jogadores.keys()[2]
	await la(a, "rede.pedir('coronel', true)")
	await la(b, "rede.pedir('gabi', true)")
	await esperar(rede.pode_comecar, 5.0)
	rede.comecar()
	await esperar(func() -> bool: return rede.partida and rede.partida.main != null, 60.0)
	var p := rede.partida
	await esperar(func() -> bool: return p.valendo, 120.0)
	var m: Node3D = p.main
	var h: HordaRede = m.horda
	h._t_dano = -9999.0
	for id in [a, b]:
		await la(id, "m.horda.set('_t_dano', -9999.0)")
	await esperar(func() -> bool: return p.remotos[a].chegou and p.remotos[b].chegou, 10.0)
	var j: Jogador = m.jogador
	var frente := -j.global_basis.z
	var lado := j.global_basis.x
	for par: Array in [[a, frente * 3.0 - lado * 1.0], [b, frente * 3.6 + lado * 1.2]]:
		var v: Vector3 = j.global_position + par[1]
		await la(par[0], "m.jogador.set('global_position', Vector3(%f, %f, %f))" % [v.x, v.y, v.z])
		await la(par[0], "m.jogador.set('rotation', Vector3(0, %f, 0))" % (j.rotation.y + 0.5))
	await la(a, "m.atirador.dar_arma(1)")
	await la(b, "m.atirador.dar_arma(4)")
	h._t_pausa = 99.0
	for k in 5:
		h.nascer(k % 4, false, j.global_position + frente * (7.0 + k) + lado * (k - 2.0))
	await segundos(2.6)
	await la(a, "m.atirador._disparar()")
	await _foto("mp_jogo")
	await la(b, "m.horda.set('_t_dano', 99.0)")
	p.ferir(b, 500.0, 0)
	await segundos(1.0)
	var r: JogadorRemoto = p.remotos[b]
	j.global_position = r.global_position - frente * 1.9
	j.olhar_para(r.global_position + Vector3(0, 0.7, 0))
	await segundos(0.4)
	await _foto("mp_amigo_caido")
	h._t_dano = 99.0
	h.levar(500.0, null)
	await segundos(0.8)
	await _foto("mp_cai")
	h.sangrando = 0.01
	await segundos(1.0)
	await _foto("mp_assistindo")
	for k in 3:  # um golpe de criatura no meio dá um instante sem dano: tenta de novo
		await la(a, "m.horda.set('_t_dano', 99.0)")
		p.ferir(a, 500.0, 0)
		await segundos(0.6)
	await segundos(1.0)
	await _foto("mp_fim")
	rede.sair()
	await segundos(0.5)
