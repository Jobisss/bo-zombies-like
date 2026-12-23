extends SceneTree
## Pong (rebote, PONG! que cura, elevador) e músicas do térreo.
## godot --headless --path . -s tests/teste_pong_musica.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _esperar(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await process_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 5:
		await process_frame
	var m: Missao = main.missao
	var h: Horda = main.horda
	# --- músicas
	_checar(m.musica != null, "missão liga o tocador de música")
	for f in ["entre_ondas_1", "entre_ondas_2", "estase", "no_fantasma", "fuga"]:
		var s := MusicaTerreo.faixa(f)
		_checar(s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).loop, "faixa %s carrega e toca em laço" % f)
	await _esperar(0.7)
	_checar(m.musica.atual == "entre_ondas_1", "antes da 1ª onda: entre ondas (%s)" % m.musica.atual)
	h.ligada = true
	h.esperando_inicio = false
	h.onda = 1
	h.faltam = 3
	await _esperar(0.7)
	_checar(m.musica.atual == "estase", "com a onda: estase (%s)" % m.musica.atual)
	h.faltam = 0
	for z in h.vivos.duplicate():
		z.queue_free()
	h.vivos.clear()
	await _esperar(0.7)
	_checar(m.musica.atual == "entre_ondas_2", "acabou a onda: a outra versão do entre ondas (%s)" % m.musica.atual)
	m.fase = "fuga"
	m.contagem = 99.0
	await _esperar(0.7)
	_checar(m.musica.atual == "fuga", "esperando o elevador: fuga (%s)" % m.musica.atual)
	if not MusicaTerreo.LIGADA:
		var tocando := false
		for p in m.musica._tocadores:
			tocando = tocando or p.playing
		_checar(not tocando, "músicas desligadas: nenhum tocador de música tocando")
	m.fase = ""
	m.contagem = -1.0
	h.ligada = false
	# --- Pong
	h.onda = 5
	main.jogador.global_position = Vector3(76, 0.1, 33)
	m.soltar_ping()
	await process_frame
	var p: PongNpc = m.pong
	_checar(is_instance_valid(p) and p._esq != null, "a Pong sai junto com o Ping (modelo carregado)")
	_checar(p.arquivo == "pong" and p.estado == "acenar", "a Pong acena no pedestal")
	p.estado = "seguir"
	p.global_position = Vector3(76, 0.1, 30.5)
	var zs: Array[Zumbi] = []
	for k in 3:
		var z := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3(74.5 + k * 1.6, 0.1, 23.0))
		z._nascendo = 0.0
		z.ritmo = 0.0
		zs.append(z)
	await _esperar(2.2)
	_checar(p.rebotes_dados > 0, "a Pong joga a bolinha (%d)" % p.rebotes_dados)
	_checar(p.acertos_rebote >= 3, "a bolinha quica em outros zumbis (%d acertos)" % p.acertos_rebote)
	var feridos := 0
	for z in zs:
		if z.morto or z.vida < z.vida_max:
			feridos += 1
	_checar(feridos >= 2, "quique acerta %d zumbis diferentes" % feridos)
	for z in zs:
		if is_instance_valid(z) and not z.morto:
			z.levar_dano(1e9)
	# PONG!: cura quando a vida está baixa
	h.vida_jogador = 30.0
	p._t_cura = 0.0
	await _esperar(0.3)
	_checar(p.curas_dadas == 1 and h.vida_jogador >= 30.0 + PongNpc.CURA_VIDA - 0.1, "PONG! cura o jogador (%.0f)" % h.vida_jogador)
	h.vida_jogador = 30.0
	await _esperar(0.8)
	_checar(p.curas_dadas == 1, "a cura espera %d s" % PongNpc.CURA_ESPERA)
	# elevador: os dois entram
	m._ping_entra_no_elevador()
	_checar(m.ping.estado == "entrar" and p.estado == "entrar" and m.ping.ponto.distance_to(p.ponto) > 0.6, "Ping e Pong entram no elevador lado a lado")
	print("\n%d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas else 0)
