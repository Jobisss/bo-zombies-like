extends SceneTree
## O Gato: modelo e conversas na história, e o gato que fala de vez em quando no Endless (~30 s).
##   godot --headless --path . -s tests/teste_gato.gd
## Com "-- <pasta>" e uma tela (xvfb-run, --rendering-driver opengl3) também tira fotos; "-- <pasta> historia" ou
## "-- <pasta> endless" faz só uma das partes.

var falhas := 0
var ok := 0
var pasta := ""


func conferir(cond: bool, nome: String, extra: Variant = "") -> void:
	if cond:
		ok += 1
		print("  ok  ", nome)
	else:
		falhas += 1
		print("  FALHOU  ", nome, "  ", extra)


func segundos(t: float) -> void:
	await create_timer(t, true, false, true).timeout


func esperar(cond: Callable, limite := 20.0) -> bool:
	var fim := Time.get_ticks_msec() + int(limite * 1000)
	while Time.get_ticks_msec() < fim:
		if cond.call():
			return true
		await process_frame
	return false


func foto(nome: String) -> void:
	if pasta == "":
		return
	RenderingServer.render_loop_enabled = true  # só desenha na hora da foto (sem placa de vídeo é lento)
	for k in 5: await process_frame
	RenderingServer.render_loop_enabled = false
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


func _initialize() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		pasta = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(pasta)
	_rodar.call_deferred()


func _rodar() -> void:
	RenderingServer.render_loop_enabled = pasta == ""
	var so := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	if so != "endless":
		_textos()
		await _historia()
	if so != "historia":
		await _endless()
	print("teste_gato: %d ok, %d falhas" % [ok, falhas])
	quit(1 if falhas else 0)


## Toda ligação existe, toda expressão tem retrato e nenhuma fala passa do tamanho.
func _textos() -> void:
	var ce := Cenas.new()
	ce._carregar_personagens()
	var ruins: Array = []
	for arq in DirAccess.get_files_at(Cenas.PASTA):
		if not arq.begins_with("gato") or arq == "gato_endless.txt":
			continue
		var cena := ce.carregar_cena(arq.get_basename())
		var vai: Array = cena["condicoes"].map(func(c: Dictionary) -> String: return c["vai"])
		for f: Dictionary in cena["falas"]:
			for o: Dictionary in f.get("opcoes", []):
				if o["vai"] != "":
					vai.append(o["vai"])
			if f["texto"].length() > 150 or (f["nome"] != "" and f["retrato"] == null):
				ruins.append([arq, f["texto"]])
			if f["nome"] == "Gato" and not ModeloGato.EXPRESSOES.has(f["expressao"]):
				ruins.append([arq, f["expressao"]])
			if f.has("gesto") and not ModeloGato.GESTOS.has(f["gesto"][1]):
				ruins.append([arq, f["gesto"]])
		for v: String in vai:
			if ce.carregar_cena(v).is_empty():
				ruins.append([arq, v])
	conferir(ruins.is_empty(), "conversas da história: ligações, retratos e gestos", ruins)
	ce.free()
	var falas := GatoEndless.ler(FileAccess.get_file_as_string(GatoEndless.FALAS))
	ruins = []
	for m in ["inicio", "perto", "pouca_vida", "onda", "chefe", "marco", "respiro", "porta", "caiu", "amigo_caido"]:
		if (falas.get(m, []) as Array).size() < 2:
			ruins.append(m)
	for m in falas:
		for f in falas[m]:
			if not ModeloGato.EXPRESSOES.has(f[0]) or f[1].length() > 90:
				ruins.append(f)
	conferir(ruins.is_empty(), "falas do Endless", ruins)


func _historia() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main._entrar_no_teste()
	var ce: Cenas = main.cenas
	var j: Jogador = main.jogador
	await segundos(1.0)
	ce.dialogo.pular()
	await segundos(0.3)
	var a: Dictionary = ce.alvos.filter(func(x: Dictionary) -> bool: return x["tipo"] == "npc_gato")[0]
	var g := GatoNpc.de(a["no"])
	conferir(g != null and g.malha != null, "a peça Gato usa o modelo novo")
	conferir((a["no"] as Node3D).get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D).is_empty(), "sem as caixinhas antigas")
	conferir(g.global_position.distance_to(j.global_position) < 60.0, "gato no mapa", g.global_position)
	if pasta != "":
		await esperar(func() -> bool: return not main.luz_assada.assando(), 90.0)
	var frente: Vector3 = (a["no"] as Node3D).global_basis.z
	j.global_position = g.global_position + frente * 1.7 + Vector3.UP * 0.05
	j._seguro = Vector3.INF
	j.olhar_para(g.global_position + Vector3.UP * 0.45)
	await segundos(1.0)
	conferir(g.olhar != Vector3.INF, "olha para o jogador de perto")
	await foto("historia_1_gato")
	conferir(ce._alvo_na_frente().get("id", "") == "gato", "dá para falar com ele", ce._alvo_na_frente())
	conferir(ce.usar(a) and ce.atual == "gato", "E abre a conversa")
	await process_frame  # "Miau." acaba rápido
	conferir(g.falando and g.conversando, "mexe a boca enquanto fala")
	for k in 4:
		ce.dialogo.avancar()
	await segundos(0.3)
	conferir(g.expressao == "surpreso", "a cara acompanha a fala", g.expressao)
	await segundos(0.6)
	await foto("historia_2_conversa")
	ce.dialogo.pular()
	await segundos(0.2)
	conferir(not g.falando and g.expressao == "", "volta ao normal no fim")
	ce.usar(a)
	conferir(ce.atual == "gato_de_novo", "a segunda conversa é outra", ce.atual)
	for k in 20:
		if ce.dialogo._tem_opcoes() and ce.dialogo._texto_completo():
			break
		ce.dialogo.avancar()
	await process_frame
	await foto("historia_3_opcoes")
	ce.dialogo._escolha = 3
	ce.dialogo.avancar()
	conferir(ce.atual == "gato_carinho", "carinho", ce.atual)
	for k in 4:
		ce.dialogo.avancar()
	await segundos(0.6)
	conferir(g.gesto == "piscar_lento", "pisca devagar no carinho", g.gesto)
	await foto("historia_4_carinho")
	ce.dialogo.pular()
	ce.marcas["voltou_estase"] = true
	ce.usar(a)
	conferir(ce.atual == "gato_volta", "conversa da volta", ce.atual)
	ce.dialogo.pular()
	main._sair_do_teste()
	conferir(GatoNpc.de(main.construtor._nos[a["i"]]) != null, "no Montador continua o modelo novo")
	main.queue_free()
	await process_frame


func _endless() -> void:
	var rede := Rede.pegar(self)
	rede.porta_teste = 24699
	rede.criar("Rafa", true)
	await esperar(func() -> bool: return rede.jogadores.size() == 1, 10.0)
	await esperar(rede.pode_comecar, 5.0)
	rede.comecar()
	await esperar(func() -> bool: return rede.partida and is_instance_valid(rede.partida.main) and rede.partida.valendo, 100.0)
	var p := rede.partida
	var h := p.horda
	var j := p.jogador
	var ge := p.gato
	h._t_pausa = 999.0
	h._t_dano = -9999.0
	conferir(await esperar(func() -> bool: return ge.atual >= 0, 5.0), "gato no Endless")
	conferir(ge.lugares.size() == 14, "todos os lugares têm um móvel embaixo", ge.lugares.size())
	conferir(ge.lugares[ge.atual]["area"] == "Início", "começa numa área aberta")
	print("  lugares: ", ge.lugares.map(func(l: Dictionary) -> String: return "%s y=%.2f" % [l["area"], l["pos"].y]))
	# anda por todos os lugares abertos, sem repetir o anterior, igual em qualquer PC
	var antes := -1
	var repetiu := false
	var usados := {}
	for area in GatoEndless.LUGARES:
		p.main.progressao.liberadas[area] = true
	for n in 30:
		var i := ge.escolher(n)
		repetiu = repetiu or i == antes
		usados[i] = true
		antes = i
	conferir(not repetiu and usados.size() == ge.lugares.size(), "passa por todos os lugares sem repetir", usados.size())
	# falas: só de vez em quando
	ge._t_silencio = 0.0
	ge._fila = ""
	h.onda = 1
	h.onda_mudou.emit(1)
	conferir(await esperar(func() -> bool: return ge.hud.visible, 6.0) and ge.ultimo == "inicio", "fala no começo", ge.ultimo)
	conferir(not ge.falar("perto"), "não fala por cima de outra fala")
	conferir(not j.travado, "não trava o jogador")
	await segundos(0.8)
	conferir(ge.gato.falando, "mexe a boca no Endless")
	conferir(await esperar(func() -> bool: return not ge.hud.visible, 10.0), "a fala some sozinha")
	conferir(not ge.falar("perto"), "fica quieto um tempo depois de falar")
	ge._t_silencio = 0.0
	ge.dizer("chefe", 0.0)
	await segundos(0.2)
	conferir(ge.ultimo == "chefe" and ge.gato.expressao != "", "avisa do chefe com cara de susto", ge.ultimo)
	ge.hud.esconder()
	# muda de lugar com o jogador olhando: some numa nuvem e aparece no outro
	var fila: Array = range(ge.lugares.size()) if pasta != "" else [0, 1]
	var olhar := func(i: int, longe: float) -> void:
		var l: Dictionary = ge.lugares[i]
		var f := Vector3(sin(l["giro"]), 0, cos(l["giro"]))
		j.global_position = l["pos"] * Vector3(1, 0, 1) + f * longe + Vector3.UP * 0.1
		j.velocity = Vector3.ZERO
		j.olhar_para(l["pos"] + Vector3.UP * 0.35)
	ge._por(0)
	olhar.call(0, 2.6)
	await segundos(0.4)
	conferir(ge.visto(ge.gato.global_position), "o jogador vê o gato")
	ge._proximo = 1
	ge._t_mudar = 0.1
	await segundos(0.45)
	await foto("endless_salto")
	await segundos(0.6)
	conferir(ge.atual == 1 and ge.gato.scale.is_equal_approx(Vector3.ONE), "pulou para o outro lugar", ge.atual)
	# sem apoio embaixo, cai
	ge.gato.global_position.y += 1.0
	await segundos(2.0)
	conferir(absf(ge.gato.global_position.y - ge.lugares[1]["pos"].y) < 0.05, "sem móvel embaixo, cai em pé", ge.gato.global_position.y)
	if pasta != "":
		p.main.atirador.visible = true
		for i in fila:
			ge._por(i)
			olhar.call(i, 2.4)
			await segundos(0.8)
			await foto("lugar_%02d_%s" % [i, ge.lugares[i]["area"]])
		ge._por(0)
		olhar.call(0, 3.2)
		for m in ["perto", "chefe", "marco"]:
			ge._t_silencio = 0.0
			ge.hud.esconder()
			h.onda = 10
			ge.falar(m)
			await segundos(3.2)
			await foto("endless_fala_" + m)
	rede.sair()
	await segundos(0.3)
