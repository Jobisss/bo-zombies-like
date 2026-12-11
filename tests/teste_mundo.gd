extends SceneTree
## Mundo embaralhado: cômodos, portas que levam longe, portas novas, monstros no cômodo atual, boss provisório.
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
	var m: MundoEmbaralhado = main.mundo
	var mask0 := j.collision_mask
	ok(m != null, "mapa tem cômodos: mundo ligado")
	if m == null:
		quit(); return
	main.horda.ligada = false
	for k in 60: await physics_frame
	ok(m.nome_do_comodo(m.comodo_em(j.global_position)) == "Escritório do início", "começo fica no Escritório do início (%s)" % m.nome_do_comodo(m.comodo_em(j.global_position)))
	ok(not m.ativo, "antes do boss o mundo é o normal")
	# mesma semente, mesmo mundo
	m.embaralhar(123)
	var a := str(m.destino)
	m.embaralhar(123)
	ok(a == str(m.destino), "mesma semente gera o mesmo mundo")
	m.embaralhar(999)
	ok(a != str(m.destino), "outra semente gera outro mundo")
	# dá para chegar em todo cômodo a partir do começo
	for s in range(1, 31):
		m.embaralhar(s)
		var viz := {}
		for i in m.lados.size():
			if m.destino.has(i):
				var r1: int = m.lados[i]["room"]
				var r2: int = m.lados[m.destino[i]]["room"]
				if not viz.has(r1): viz[r1] = []
				viz[r1].append(r2)
		var grupos_emb := {}
		for l in m.lados: grupos_emb[l["grupo"]] = true
		for p in m.portas:  # porta que ficou normal liga os dois lados de sempre
			if grupos_emb.has(int(p["grupo"])) or p["lados"].size() < 2: continue
			var r1 := int(p["lados"][0]["room"]); var r2 := int(p["lados"][1]["room"])
			if not viz.has(r1): viz[r1] = []
			if not viz.has(r2): viz[r2] = []
			viz[r1].append(r2); viz[r2].append(r1)
		var ini := m.comodo_em(main.construtor.posicao_inicio())
		var vistos := {ini: true}; var fila := [ini]
		while not fila.is_empty():
			var x: int = fila.pop_back()
			for y in viz.get(x, []):
				if not vistos.has(y): vistos[y] = true; fila.append(y)
		ok(vistos.size() == m.comodos.size(), "semente %d: chega em todos os %d cômodos (%d)" % [s, m.comodos.size(), vistos.size()])
	m.embaralhar(5)
	# atravessar uma porta do mapa embaralhada
	var feito := false
	for i in m.lados.size():
		var l: Dictionary = m.lados[i]
		if l["nova"] or not m.destino.has(i) or m.lados[m.destino[i]]["room"] == l["room"]: continue
		var pt: Dictionary = m.portas[m._membro_mais_perto(int(l["grupo"]), l["pos"])]
		if pt["tipo"] != "vao_porta": continue
		var vizinhos_de_verdade: Array = pt["lados"].map(func(x: Dictionary) -> int: return int(x["room"]))
		if vizinhos_de_verdade.has(m.lados[m.destino[i]]["room"]): continue
		var c := Vector3(pt["c"][0], pt["c"][1] + 0.05, pt["c"][2])
		j.collision_mask = 0  # a folha da porta fechada empurraria o jogador de volta
		var n: Vector3 = l["dir"]
		j.global_position = c + n * 0.9
		j.esquecer_seguro()
		j.velocity = Vector3.ZERO
		for k in 5: await physics_frame
		var alvo: Dictionary = m.lados[m.destino[i]]
		print("   porta c=", c, " n=", n, " larg=", pt["larg"], " esp=", pt["esp"], " u=", pt["u"], " jog=", j.global_position)
		for k in 30:
			j.global_position = j.global_position - n * 0.07
			await physics_frame
			if j.global_position.distance_to(alvo["pos"]) < 1.0: break
		for k in 3: await physics_frame
		ok(j.global_position.distance_to(alvo["pos"]) < 1.5 and m.comodo_atual == alvo["room"], "passar pela porta de %s leva para %s (%s)" % [m.nome_do_comodo(l["room"]), m.nome_do_comodo(alvo["room"]), j.global_position])
		feito = true
		break
	j.collision_mask = mask0
	ok(feito, "achou porta do mapa para testar")
	# porta nova
	for k in 40: await physics_frame
	feito = false
	for i in m.lados.size():
		var l: Dictionary = m.lados[i]
		if not l["nova"] or not m.destino.has(i): continue
		var alvo: Dictionary = m.lados[m.destino[i]]
		j.global_position = (l["porta"] as Vector3) + (l["dir"] as Vector3) * 1.3 + Vector3(0, 0.05, 0)
		j.esquecer_seguro()
		j.look_at(Vector3(l["porta"].x, j.global_position.y, l["porta"].z), Vector3.UP)
		j.camera.rotation.x = 0.0
		for k in 4: await physics_frame
		ok(m._porta_perto == i and m._aviso.visible, "perto da porta nova aparece \"E: abrir a porta\"")
		var ev := InputEventKey.new(); ev.keycode = KEY_E; ev.pressed = true
		m._unhandled_input(ev)
		ok(j.global_position.distance_to(alvo["pos"]) > 1.5, "não teleporta na hora: a porta abre primeiro")
		for k in 60: await physics_frame
		ok(j.global_position.distance_to(alvo["pos"]) < 1.5, "porta nova em %s leva para %s (%s, alvo %s)" % [m.nome_do_comodo(l["room"]), m.nome_do_comodo(alvo["room"]), j.global_position, alvo["pos"]])
		feito = true
		break
	ok(feito, "tem porta nova")
	# porta nova fica em parede de verdade: atrás dela tem parede, na frente tem chão livre
	var esp := j.get_world_3d().direct_space_state
	var ruins := 0
	var novas := 0
	for l in m.lados:
		if not l["nova"]: continue
		novas += 1
		var f: Vector3 = l["porta"]; var dn: Vector3 = l["dir"]
		var r := esp.intersect_ray(PhysicsRayQueryParameters3D.create(f + dn * 0.3 + Vector3(0, 1, 0), f - dn * 0.3 + Vector3(0, 1, 0), 1))
		if r.is_empty(): ruins += 1
	ok(novas >= 5 and ruins == 0, "portas novas encostadas em parede (%d portas, %d soltas)" % [novas, ruins])
	# monstros nascem no cômodo atual
	var pts: Array = main.progressao.pontos_ativos()
	ok(not pts.is_empty() and pts.all(func(p: Dictionary) -> bool: return m.comodo_em(p["pos"]) == m.comodo_atual or p["area"] == "porta"), "monstros nascem no cômodo em que o jogador está (%d pontos)" % pts.size())
	# boss provisório: mundo volta ao normal e o jogador entra no galpão
	m.ativo = false
	for l in m.lados:
		if l.has("no"): l["no"].queue_free()
	m.lados.clear(); m.destino.clear()
	var galpao := -1
	for id in m.comodos:
		if m.comodos[id]["nome"] == MundoEmbaralhado.SALA_BOSS: galpao = id
	ok(galpao >= 0, "galpão da marcenaria existe")
	var cel: Dictionary = m.comodos[galpao]["cel"]
	var kk: Vector2i = cel.keys()[cel.size() / 2]
	j.global_position = Vector3(kk.x * 0.5, float(cel[kk]) + 0.1, kk.y * 0.5)
	j.esquecer_seguro()
	for k in 20: await physics_frame
	ok(m.boss != null and is_instance_valid(m.boss) and m.boss.vida >= 3000.0, "entrar no galpão acorda o boss")
	j.collision_mask = mask0
	if m.boss:
		for k in 90: await physics_frame  # nascendo: ainda não leva dano
		m.boss.levar_dano(1e6)
		for k in 5: await physics_frame
		print("   boss valido=", is_instance_valid(m.boss), " feito=", m.boss_feito, " comodo=", m.comodo_atual)
		for k in 1500:
			await physics_frame
			if m.ativo and not j.travado: break
		Engine.time_scale = 1.0
		for k in 10: await physics_frame
		print("   preto=", m._preto.color.a, " fala=", m._fala.text, " vis=", m._fala.visible, " travado=", j.travado)
		ok(m.ativo, "boss caiu: mundo embaralhado")
		ok(m.boss_feito, "boss caiu")
		ok(j.global_position.distance_to(main.construtor.posicao_inicio()) < 2.0, "boss caiu: jogador voltou para o começo")
		ok(not j.travado, "jogador anda de novo depois da fala")
		ok(main.progressao.liberadas.size() >= 4, "todas as áreas abertas (%d)" % main.progressao.liberadas.size())
	main._sair_do_teste()
	await process_frame
	ok(main.mundo == null, "sair do teste apaga o mundo")
	print("TESTE MUNDO: ", "PASSOU" if falhas == 0 else "FALHOU (%d)" % falhas)
	quit()
