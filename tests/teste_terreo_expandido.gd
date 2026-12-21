extends SceneTree
## Teste do térreo expandido (blocagem, etapa 1): godot --headless --path . -s tests/teste_terreo_expandido.gd
## Confere: peças existem no catálogo, 9 zonas e 13 portas, janelas com nascimento, nada cruzando a
## divisa de lote x = 64, diálogo de cada passo da missão, e caminho da malha de navegação
## de toda janela até o começo e do começo até cada passo (1 a 8) com tudo aberto.

const MAPA := "terreo_expandido"
var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHOU  ", msg)
		_erros += 1


func _quadros(n: int) -> void:
	for k in n:
		await physics_frame
	await process_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar(MAPA)
	await _quadros(2)
	var c: Construtor = main.construtor
	var cat := Catalogo.pecas()
	var faltam: Array = []
	var cruzam: Array = []
	var passos := {}
	for d in c.pecas:
		if not cat.has(d["id"]) and not faltam.has(d["id"]):
			faltam.append(d["id"])
		if d["id"] == "objeto_cena" and String(d["rotulo"]).begins_with("terreo_"):
			passos[d["rotulo"]] = Vector3(d["x"], d["y"], d["z"])
	for i in c.pecas.size():
		var n: Node = c._nos[i] if i < c._nos.size() else null
		if n is Node3D and c.pecas[i]["id"] != "faixa_ceu":  # o céu fica fora do terreno
			var bb := AABB()
			var primeiro := true
			for m in (n as Node3D).find_children("*", "MeshInstance3D", true, false):
				var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
				bb = b if primeiro else bb.merge(b)
				primeiro = false
			if not primeiro and bb.position.x < 63.9 and bb.end.x > 64.1:
				cruzam.append("%s %s" % [c.pecas[i]["id"], str(bb)])
	_confere(faltam.is_empty(), "todas as peças existem no catálogo (faltam: %s)" % str(faltam))
	_confere(cruzam.is_empty(), "nenhuma peça cruza a divisa de lote x = 64 (%d: %s)" % [cruzam.size(), str(cruzam.slice(0, 5))])
	_confere(passos.size() == 8, "8 passos da missão no mapa (%s)" % str(passos.keys()))
	for k in passos:
		_confere(FileAccess.file_exists("res://dados/dialogos/%s.txt" % k), "diálogo do %s existe" % k)

	main._entrar_no_teste()
	await _quadros(3)
	var pr: Progressao = main.progressao
	var b: Barricadas = main.barricadas
	var h: Horda = main.horda
	h.ligada = false
	_confere(pr.zonas.size() == 9, "9 zonas (%d)" % pr.zonas.size())
	_confere(pr.ligacoes.size() == 13, "13 portas ligando zonas (%d)" % pr.ligacoes.size())
	_confere(b.janelas.size() == 25, "25 janelas com barricada (%d)" % b.janelas.size())
	_confere(pr.nascimentos.size() == 25, "1 ponto de nascimento por janela (%d)" % pr.nascimentos.size())
	_confere(pr.zona_jogador == "Início", "começa no Salão (zona %s)" % pr.zona_jogador)

	for area in pr.areas():
		pr.liberar(area)
	for porta in pr.portas:  # portões da história (missão) também
		pr.abrir_pela_missao(porta)
	var t0 := Time.get_ticks_msec()
	await _quadros(5)
	while (not h.nav_pronta or h._assando) and Time.get_ticks_msec() - t0 < 60000:
		await _quadros(5)
	await create_timer(Progressao.TEMPO_ABRIR + 0.6).timeout
	t0 = Time.get_ticks_msec()
	while h._assando and Time.get_ticks_msec() - t0 < 60000:
		await _quadros(5)
	await _quadros(5)
	var mapa_nav: RID = main.get_world_3d().navigation_map
	var inicio := c.posicao_inicio()
	var sem_caminho: Array = []
	for n in pr.nascimentos:
		var cam := NavigationServer3D.map_get_path(mapa_nav, n["pos"], inicio, true)
		if cam.is_empty() or cam[cam.size() - 1].distance_to(inicio) > 1.0:
			sem_caminho.append(n["area"] + " " + str(n["pos"]))
	_confere(sem_caminho.is_empty(), "toda janela tem caminho até o começo (sem caminho: %s)" % str(sem_caminho))
	var total := 0.0
	var antes := inicio
	var chaves := passos.keys()
	chaves.sort()
	for k in chaves:
		var alvo: Vector3 = passos[k]
		alvo.y = 0.0
		var perto := NavigationServer3D.map_get_closest_point(mapa_nav, alvo)
		var cam := NavigationServer3D.map_get_path(mapa_nav, antes, perto, true)
		var chegou := not cam.is_empty() and cam[cam.size() - 1].distance_to(perto) < 1.0 and Vector2(perto.x, perto.z).distance_to(Vector2(alvo.x, alvo.z)) < 2.0
		var L := 0.0
		for i in range(1, cam.size()):
			L += cam[i].distance_to(cam[i - 1])
		total += L
		_confere(chegou, "%s alcançável a pé (%.0f m desde o passo anterior)" % [k, L])
		antes = perto
	print("  rota 1 a 8: %.0f m a pé" % total)
	# secundárias (etapa 5): dá para chegar perto de cada objeto
	for d in c.pecas:
		if d["id"] != "objeto_cena" or not String(d["rotulo"]).begins_with("segredo_"):
			continue
		var alvo := Vector3(d["x"], 0.0, d["z"])
		var perto := NavigationServer3D.map_get_closest_point(mapa_nav, alvo)
		var cam := NavigationServer3D.map_get_path(mapa_nav, inicio, perto, true)
		var dh := Vector2(perto.x, perto.z).distance_to(Vector2(alvo.x, alvo.z))
		_confere(not cam.is_empty() and dh < 1.6, "%s alcançável a pé (%.1f m da navmesh)" % [d["rotulo"], dh])
	main._sair_do_teste()
	await _quadros(3)
	print("TESTE TERREO EXPANDIDO: ", "PASSOU" if _erros == 0 else "%d FALHAS" % _erros)
	quit(1 if _erros > 0 else 0)
