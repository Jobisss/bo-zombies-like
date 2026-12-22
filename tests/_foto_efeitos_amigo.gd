extends "res://tests/teste_multiplayer.gd"
## Fotos do que as armas de um amigo mostram, do fantasma e dos cartões (dono com tela, 3 convidados sem).
##   xvfb-run godot --path . -s tests/_foto_efeitos_amigo.gd -- <pasta>


func _foto(nome: String, quadros := 2) -> void:
	for q in quadros:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(nome + ".png"))


func _dono(_net: bool) -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	rede.criar("Rafa", true)
	for k in 3:
		filhos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"-s", "tests/teste_multiplayer.gd", "--", "local", "convidado", "127.0.0.1", str(k)]))
	await esperar(func() -> bool: return rede.jogadores.size() == 4, 40.0)
	var ids: Array = rede.jogadores.keys().slice(1)
	var a: int = ids[0]
	for k in 3:
		await la(ids[k], "rede.pedir('%s', true)" % ["coronel", "gabi", "salgadinho"][k])
	await esperar(rede.pode_comecar, 5.0)
	rede.comecar()
	await esperar(func() -> bool: return rede.partida and rede.partida.main != null, 60.0)
	var p := rede.partida
	await esperar(func() -> bool: return p.valendo, 120.0)
	var m: Node3D = p.main
	var h: HordaRede = m.horda
	h._t_dano = -9999.0
	h._t_pausa = 999.0
	for id in ids:
		await la(id, "m.horda.set('_t_dano', -9999.0)")
	await esperar(func() -> bool: return ids.all(func(i: int) -> bool: return p.remotos[i].chegou), 10.0)
	var j: Jogador = m.jogador
	var frente := -j.global_basis.z
	var lado := j.global_basis.x
	for par: Array in [[a, frente * 2.6 - lado * 1.3], [ids[1], frente * 9.0 - lado * 2.0], [ids[2], frente * 9.5 - lado * 3.0]]:
		var v: Vector3 = j.global_position + par[1]
		await la(par[0], "m.jogador.set('global_position', Vector3(%f, %f, %f))" % [v.x, v.y, v.z])
		await la(par[0], "m.jogador.set('rotation', Vector3(0, %f, 0))" % (j.rotation.y - 1.25))
	# cartões no pior caso
	p.remotos[a].nome = "Grunow"
	p.remotos[ids[1]].nome = "WWWWWWWWWWWWWW"
	p.remotos[ids[2]].nome = "Salgadão da Net"
	await la(a, "m.progressao.dar_pontos(27910)")
	await la(ids[1], "m.progressao.dar_pontos(1284000)")
	m.progressao.dar_pontos(98765432)
	m.atirador.visible = false
	var atras: Vector3 = j.global_position + frente * 3.4 + lado * 1.6
	for k in 2:
		h.nascer(k, false, atras + lado * k + frente * k * 0.6)
	await segundos(2.6)
	for z in h.vivos:
		z.vida = 99999.0
		z.grampeado = 9999.0
	await _foto("cartoes")
	for arma: Array in [["biatrix", 1], ["grampeador", 1], ["latencia_zero", 1], ["mouse_bumerangue", 6], ["cafeteira", 7],
			["chicote_rede", 8], ["katana", 4], ["carimbo_demitido", 40], ["fibra_laser", 3]]:
		var i: int = m.atirador.indice_de(arma[0])
		await la(a, "m.atirador.dar_arma(%d)" % i)
		await segundos(0.5)
		if arma[0] == "katana":
			await la(a, "m.atirador.golpe_katana(false)")
		elif arma[0] == "fibra_laser":
			for k in 3:
				await la(a, "m.atirador._apontar_fibra(0.1)")
		else:
			await la(a, "m.atirador._disparar()")
		await _foto("arma_" + arma[0], arma[1])
	await la(a, "m.atirador._montar_drone()")
	await la(a, "m.atirador.drone.lancar(m.jogador.global_position + Vector3(0, 1.4, 0), Vector3(0, 0, 1), 7.0, 14.0)")
	await esperar(func() -> bool: return p.remotos[a].drone != null and not p.remotos[a].drone._bolas.is_empty(), 6.0)
	await _foto("drone")
	await la(a, "m.atirador.drone.reiniciar()")
	for z in h.vivos.duplicate():
		z.levar_dano(9999999.0)
	# fantasmas: dois amigos morrem e me acompanham; depois eu
	for id in [ids[1], ids[2]]:
		await la(id, "m.horda.set('_t_dano', 99.0)")
		p.ferir(id, 500.0, 0)
		await segundos(0.3)
		await la(id, "m.horda.set('sangrando', 0.05)")
	await segundos(2.5)
	j.olhar_para(p.remotos[ids[2]].global_position + Vector3(0, 1.1, 0))
	await _foto("fantasma_amigo")
	h._t_dano = 99.0
	h.levar(500.0, null)
	await segundos(0.3)
	h.sangrando = 0.01
	await segundos(3.0)
	await _foto("eu_fantasma")
	rede.sair()
	await segundos(0.5)
