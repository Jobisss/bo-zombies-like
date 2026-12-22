extends SceneTree
## Tábuas das janelas: finas, com vão para ver do outro lado, pregadas na parede e com a luz do lugar.
## godot --headless --path . -s tests/teste_tabuas.gd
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
	main.horda.ligada = false
	for k in 3: await process_frame
	var b: Barricadas = main.barricadas
	var n := Barricadas.TABUAS
	var aberto := 1.0
	var fora := 0
	var na_frente := 0
	var tris := 0
	for r in Barricadas.ARRANJOS.size():
		var jan: Dictionary = b.janelas[0]
		var w: float = jan["w"]
		var h: float = jan["h"]
		var m := Barricadas._modelo(w, h, float(jan["z"]), r)
		var partes: Array = []
		for t: Dictionary in m["tabuas"]:
			var prega := false
			for parte: PackedVector2Array in t["partes"]:
				partes.append(parte)
				if Geometry2D.triangulate_polygon(parte).is_empty(): na_frente += 100
				for p in parte:
					if absf(p.x) > w * 0.5 + 0.08: prega = true
			if not prega: fora += 1
			var caixa: AABB = (t["malha"] as ArrayMesh).get_aabb()
			if caixa.position.z < float(jan["z"]) - 0.001: na_frente += 1
		tris = maxi(tris, (m["de_pe"][n] as ArrayMesh).surface_get_array_len(0) / 3)
		var livre := 0
		var total := 0
		for i in 40:
			for q in 40:
				var p := Vector2((i / 39.0 - 0.5) * (w - 0.16), lerpf(Barricadas.PEITORIL + 0.06, h - 0.09, q / 39.0))
				total += 1
				if not partes.any(func(v: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, v)): livre += 1
		aberto = minf(aberto, float(livre) / total)
		print("  arranjo %d: %d%% livre" % [r, 100 * livre / total])
	checar(aberto > 0.4, "dá para ver pelo vão em todo arranjo (o mais fechado tem %d%% livre)" % int(aberto * 100))
	checar(fora == 0, "toda tábua está pregada na parede de pelo menos um lado")
	checar(na_frente == 0, "tábuas por cima da moldura, do lado de dentro, sem contorno inválido")
	checar(tris < 1500, "janela leve (%d triângulos, só quando está na tela)" % tris)

	var jan: Dictionary = b.janelas[0]
	var no: MeshInstance3D = jan["no"]
	var cheia := no.mesh
	var nos := b.get_child_count()
	b.arrancar(jan)
	checar(no.mesh != cheia and jan["soltas"].size() == 1, "arrancada sai da parede e vira tábua solta")
	var solta: MeshInstance3D = jan["soltas"][n - 1]
	var meio: Vector3 = jan["modelo"]["tabuas"][n - 1]["meio"]
	b._animar_quedas(0.3)
	var agora := b.local_de(jan, solta.global_transform * meio)
	checar(agora.y < meio.y and agora.z > meio.z, "e cai para dentro")
	b._animar_quedas(1.0)
	await process_frame
	checar(jan["soltas"].is_empty() and b.get_child_count() == nos, "depois some")
	b.arrancar(jan)
	b.pregar(jan)  # conserto enquanto ainda cai
	b.pregar(jan)
	await process_frame
	checar(no.mesh == cheia and jan["soltas"].is_empty() and b.get_child_count() == nos, "pregadas voltam para o lugar")
	while int(jan["tabuas"]) > 0: b.arrancar(jan)
	checar(no.mesh == null, "sem tábuas, a janela fica aberta")
	while int(jan["tabuas"]) < n: b.pregar(jan)

	main.luz_assada.pressa = true
	var t0 := Time.get_ticks_msec()
	while (main.luz_assada.assando() or not main.luz_assada._faltam().is_empty()) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var certas := 0
	for a in b.janelas.size():
		var l := b._luz_da_janela(a)
		if l.size() == 2 and l[0].r <= 1.0 and l[0].r >= Barricadas.LUZ_MINIMA and l[1].r <= 1.0 and l[1].r >= Barricadas.LUZ_MINIMA:
			certas += 1
	checar(certas == b.janelas.size(), "a luz das tábuas vem do lugar, dentro e fora (%d janelas)" % certas)
	t0 = Time.get_ticks_usec()
	for a in b.janelas.size(): b._iluminar(a)
	print("  luz de uma janela: %.2f ms" % ((Time.get_ticks_usec() - t0) / 1000.0 / b.janelas.size()))
	print("teste_tabuas: %d ok, %d falhas" % [oks, falhas])
	quit(1 if falhas else 0)
