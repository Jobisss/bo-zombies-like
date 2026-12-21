extends SceneTree
## Melhorias de 21/12: mesa do SOS com colisão em L, janela com peitoril, portas que abrem refazem a
## malha das criaturas e luz assada por zona.
## godot --headless --path . -s tests/teste_melhorias_2112.gd
var falhas := 0
var oks := 0


func checar(cond: bool, nome: String) -> void:
	if cond:
		oks += 1
		print("  ok  ", nome)
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 3: await physics_frame
	var c: Construtor = main.construtor
	var espaco := main.get_viewport().world_3d.direct_space_state

	# 1. mesa em L do SOS: o canto vazio do L não tem colisão
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 1
	q.position = Vector3(21.0, 0.5, 26.4)  # na frente do posto do SOS (antes ficava dentro da caixa)
	checar(espaco.intersect_point(q).is_empty(), "dá para chegar na frente do monitor do SOS")
	q.position = Vector3(21.0, 0.5, 25.45)
	checar(not espaco.intersect_point(q).is_empty(), "o tampo da mesa continua sólido")
	q.position = Vector3(22.35 + 1.1 * 1.57, 0.5, 25.45 + 1.0 * 1.25)
	checar(not espaco.intersect_point(q).is_empty(), "o retorno do L continua sólido")

	# 2. janelas com peitoril (no lote da parede) e caminho das criaturas passando por elas
	var b: Barricadas = main.barricadas
	var com_peitoril := 0
	for no in c._nos:
		if is_instance_valid(no) and no.get_node_or_null("PeitorilJanela"):
			com_peitoril += 1
	checar(com_peitoril >= b.janelas.size(), "toda janela ganhou peitoril (%d peças com peitoril, %d janelas)" % [com_peitoril, b.janelas.size()])
	q.position = Vector3(27.0, 0.45, 32.0)
	q.collision_mask = 1
	checar(espaco.intersect_point(q).is_empty(), "o peitoril não tranca as criaturas (fora da camada 1)")
	var h: Horda = main.horda
	var t0 := Time.get_ticks_msec()
	while not h.nav_pronta and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	while h._assando and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	for k in 10: await process_frame
	var mapa_nav: RID = main.get_world_3d().navigation_map
	var caminho := NavigationServer3D.map_get_path(mapa_nav, Vector3(27.0, 0.0, 35.0), Vector3(27.0, 0.0, 28.0), true)
	checar(caminho.size() > 0 and caminho[caminho.size() - 1].distance_to(Vector3(27.0, 0.0, 28.0)) < 0.6,
		"criatura de fora acha caminho pela janela J2")

	# 4. luz por zona
	var luz: LuzAssada = main.luz_assada
	checar(luz.por_zona and c.zonas_vis.size() >= 5, "luz por zona ligada no térreo (%d zonas)" % c.zonas_vis.size())
	t0 = Time.get_ticks_msec()
	while not luz.zonas_prontas(["Início"]) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	checar(luz.zonas_prontas(["Início"]), "luz da área inicial pronta em %d ms" % (Time.get_ticks_msec() - t0))
	checar(not luz._zonas_feitas.has("Arena"), "a Arena (longe e trancada) não entrou no 1º cálculo")
	var lotes_arena := 0
	for lote in c.get_node("Lotes").get_children():
		if c.zona_do_lote(lote) == "Arena":
			lotes_arena += 1
	checar(lotes_arena > 0, "lotes separados por zona (%d da Arena)" % lotes_arena)
	main._atualizar_zonas(false)
	checar(luz._zonas_pedidas.has("Recepção") and not luz._zonas_pedidas.has("Arena"), "pede as vizinhas da área liberada, não o mapa todo")
	main.jogador.global_position = Vector3(21, 0.1, 30)
	main._atualizar_zonas(false)
	var algum_escondido := false
	for lote in c._lotes_zona:
		if c._lotes_zona[lote] == "Arena" and not (lote as Node3D).visible:
			algum_escondido = true
	checar(algum_escondido, "no Salão a Arena não é desenhada")
	# 3. toda porta que abre avisa (a Horda refaz a malha)
	var p: Progressao = main.progressao
	var avisos := [0]
	p.porta_aberta.connect(func(_x: Dictionary) -> void: avisos[0] += 1)
	var duas: Dictionary = {}
	for porta in p.portas:
		var mesma := p.portas.filter(func(o: Dictionary) -> bool: return o["area"] == porta["area"] and not o.get("missao", false))
		if mesma.size() >= 2 and not porta.get("missao", false):
			duas = porta
			break
	if duas.is_empty():
		# sem área com 2 portas pagas: abre uma da história numa área já liberada
		for porta in p.portas:
			if porta.get("missao", false):
				duas = porta
				break
	p.liberadas[duas["area"]] = true
	p.dar_pontos(100000)
	if duas.get("missao", false):
		p.abrir_pela_missao(duas)
	else:
		p.comprar(duas)
	checar(avisos[0] == 1, "porta de área já liberada também avisa que abriu (%s)" % duas["area"])

	main._sair_do_teste()
	await process_frame
	checar(c.zonas_vis.is_empty() and not luz.por_zona, "ao sair do teste volta a luz do mapa inteiro")
	var sobrou := false
	for no in c._nos:
		if is_instance_valid(no) and no.get_node_or_null("PeitorilJanela") and not no.get_node("PeitorilJanela").is_queued_for_deletion():
			sobrou = true
	checar(not sobrou, "os peitoris somem no Montador")
	print("teste_melhorias_2112: %d ok, %d falhas" % [oks, falhas])
	print("PASSOU" if falhas == 0 else "FALHOU")
	quit(1 if falhas > 0 else 0)
