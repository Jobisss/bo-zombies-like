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
	var sobra := INF
	var cruza := 0
	var solta := 0
	for a in b.janelas.size():
		var jan: Dictionary = b.janelas[a]
		var inv := (jan["xf"] as Transform3D).affine_inverse()
		var faixas: Array = []
		for k in n:
			var t := inv * b._xf_tabua(jan, k, -1.0)
			var meio := t.basis.x.length() * 0.5
			sobra = minf(sobra, meio - absf(t.origin.x) - float(jan["w"]) * 0.5)
			if t.origin.z - Barricadas.GROSSURA_TABUA * 0.5 < float(jan["z"]) - 0.001: solta += 1
			faixas.append(t)
		# de baixo para cima, em 21 colunas: quanto do vão fica livre e se alguma tábua cruza a outra
		var livre := 0
		var total := 0
		for c in 21:
			var x := (c / 20.0 - 0.5) * float(jan["w"]) * 0.95
			var topo := -INF
			for t: Transform3D in faixas:
				var y := t.origin.y + (x - t.origin.x) * t.basis.x.y / t.basis.x.x
				var alt := Barricadas.ALTURA_TABUA * 0.5 * t.basis.y.length()
				if y - alt < topo: cruza += 1
				topo = y + alt
			for q in 60:
				var yq := lerpf(Barricadas.PEITORIL + 0.05, float(jan["h"]) - 0.08, q / 59.0)
				total += 1
				var tapado := false
				for t: Transform3D in faixas:
					var y := t.origin.y + (x - t.origin.x) * t.basis.x.y / t.basis.x.x
					if absf(yq - y) < Barricadas.ALTURA_TABUA * 0.5 * t.basis.y.length(): tapado = true
				if not tapado: livre += 1
		aberto = minf(aberto, float(livre) / total)
	checar(aberto > 0.55, "dá para ver pelo vão em toda janela (a mais fechada tem %d%% livre)" % int(aberto * 100))
	checar(cruza == 0, "nenhuma tábua por cima da outra")
	checar(sobra > 0.05, "as pontas passam do vão e pregam na parede (menor sobra %.2f m)" % sobra)
	checar(solta == 0, "tábuas por cima da moldura, do lado de dentro")
	checar(b._mm.multimesh.mesh.surface_get_array_len(0) / 3 <= 40, "tábua leve (%d triângulos)" % (b._mm.multimesh.mesh.surface_get_array_len(0) / 3))

	var jan: Dictionary = b.janelas[0]
	# (sem janela o MultiMesh não devolve o que recebeu: confere a conta que vai para ele)
	var antes := b._xf_tabua(jan, n - 1, -1.0)
	b.arrancar(jan)
	b._animar_quedas(0.2)
	var q: Array[float] = jan["queda"]
	var caindo := b._xf_tabua(jan, n - 1, q[n - 1])
	checar(caindo.origin.y < antes.origin.y and b.local_de(jan, caindo.origin).z > b.local_de(jan, antes.origin).z, "arrancada cai para dentro")
	b._animar_quedas(1.0)
	checar(b._xf_tabua(jan, n - 1, q[n - 1]).origin.y < -2.0, "e some")
	b.pregar(jan)
	checar(q[n - 1] < 0.0 and int(jan["tabuas"]) == n, "pregada volta para o lugar")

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
