extends SceneTree
## Salas distantes: em vez de sumir, escurecem aos poucos e viram silhueta escura.
## godot --headless --path . --fixed-fps 60 -s tests/teste_salas_longe.gd
var falhas := 0
var oks := 0


func checar(cond: bool, nome: String) -> void:
	if cond:
		oks += 1
		print("  ok  ", nome)
	else:
		falhas += 1
		print("  FALHOU  ", nome)


## Zonas com algum lote de verdade à vista.
func lotes(c: Construtor) -> Dictionary:
	var r := {}
	for l in c._lotes_zona:
		if is_instance_valid(l) and (l as Node3D).visible and c._lotes_zona[l] != "":
			r[c._lotes_zona[l]] = true
	return r


func silhuetas(s: SalasLonge) -> Dictionary:
	var r := {}
	for n in s._silhuetas:
		if (s._silhuetas[n] as Node3D).visible:
			r[n] = true
	return r


func ir(main: Node, p: Vector3) -> void:
	main.jogador.global_position = p
	main._atualizar_zonas(false)


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	main.jogador.travado = true
	main.jogador.set_physics_process(false)
	for p in main.progressao.portas:
		if not p["aberta"]: main.progressao._abrir(p)
	await process_frame
	var c: Construtor = main.construtor
	var s: SalasLonge = main.salas_longe
	var nomes: Array = c.zonas_vis.map(func(z: Dictionary) -> String: return z["nome"])
	checar(s._silhuetas.size() == nomes.size(), "toda zona tem silhueta (%d de %d)" % [s._silhuetas.size(), nomes.size()])
	var tris := 0
	for n in s._silhuetas:
		tris += (s._silhuetas[n] as MeshInstance3D).mesh.surface_get_array_len(0) / 3
	checar(tris < 40000, "silhuetas leves (%d triângulos no mapa todo)" % tris)

	# nenhum ponto do mapa fica vazio: ou lote, ou silhueta
	var copa := Vector3(6, 0, 6)
	var arena := Vector3(76, 0, 20)
	ir(main, copa)
	s.terminar()
	var vis := lotes(c)
	var sil := silhuetas(s)
	checar(sil.size() > 0 and vis.size() + sil.size() == nomes.size(), "cada zona aparece de um jeito só (%d claras, %d escuras)" % [vis.size(), sil.size()])
	checar(SalasLonge.escuro_em(copa) == 0.0, "a sala do jogador fica clara")
	checar(SalasLonge.escuro_em(arena) > 0.7, "a sala do outro lado do mapa fica escura (%.2f)" % SalasLonge.escuro_em(arena))
	var perto := 1.0
	var longe := 0.0
	for n in sil:
		var r: Rect2 = c.zonas_vis[nomes.find(n)]["r"]
		for x in range(int(r.position.x) + 1, int(r.end.x)):
			for z in range(int(r.position.y) + 1, int(r.end.y)):
				var e := SalasLonge.escuro_em(Vector3(x, 0, z))
				perto = minf(perto, e)
				longe = maxf(longe, e)
	checar(perto < 0.55 and longe > 0.85, "escurece da porta para o fundo (%.2f a %.2f)" % [perto, longe])
	var apagadas := 0
	var acesas := 0
	for x in s._soltas:
		var alcance: float = (x[0] as GeometryInstance3D).visibility_range_end
		var some := alcance > 0.0 and alcance < 0.02
		if some == vis.has(x[1]): acesas += 1
		if some: apagadas += 1
	checar(apagadas > 0 and acesas == 0, "letreiros e armas de parede só nas salas claras (%d apagados)" % apagadas)

	# troca aos poucos: durante ela, tudo o que era e o que vai ser continua de verdade
	s.set_process(false)
	main.set_process(false)
	ir(main, arena)
	var juntas := lotes(c)
	checar(vis.keys().all(func(n: String) -> bool: return juntas.has(n)), "a sala que vai sumir continua lá enquanto escurece")
	s._passo(SalasLonge.TROCA * 0.5)
	checar(lotes(c) == juntas, "no meio da troca nada some")
	# mudou de ideia no meio (parado em cima da linha da porta): entra na fila, sem pulo
	ir(main, copa)
	checar(lotes(c) == juntas and s._fila != null, "volta rápida espera a troca acabar")
	s._passo(SalasLonge.TROCA)
	checar(s._t >= 0.0 and s._fila == null, "a volta começa logo depois")
	s.terminar()
	checar(lotes(c) == vis and silhuetas(s) == sil, "voltou ao mesmo estado")
	ir(main, arena)
	ir(main, copa)
	ir(main, arena)
	s.terminar()
	checar(s._fila == null and silhuetas(s).has("Copa") or not nomes.has("Copa"), "ida e volta rápidas acabam no lugar certo")
	checar(SalasLonge.escuro_em(copa) > 0.7 and SalasLonge.escuro_em(arena) == 0.0, "o escuro trocou de lado")

	# sem script no caminho: o tempo de verdade
	s.set_process(true)
	ir(main, copa)
	var q := 0
	while s._t >= 0.0 and q < 200:
		await process_frame
		q += 1
	checar(q > 30 and q < 60, "a troca leva cerca de %.1f s (%d quadros)" % [SalasLonge.TROCA, q])

	main._sair_do_teste()
	await process_frame
	await process_frame
	checar(SalasLonge.escuro_em(arena) == 0.0 and not is_instance_valid(main.salas_longe), "no Montador não sobra nada escuro")
	print("RESULTADO: %d ok, %d falhas" % [oks, falhas])
	quit(1 if falhas else 0)
