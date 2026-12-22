extends SceneTree
## Microbenchmark da separação, sem renderização, navegação ou tempos de espera.
## godot --headless --path . -s tests/medir_separacao.gd

func _initialize() -> void:
	await process_frame
	var h := Horda.new()
	root.add_child(h)
	h.jogador = Jogador.new()
	h.add_child(h.jogador)
	for i in Horda.MAX_VIVOS:
		var z := Zumbi.new(i % 4)
		z.so_visual = true
		h.add_child(z)
		h.vivos.append(z)
	for passo: float in [2.0, 0.54]:
		for i in h.vivos.size():
			h.vivos[i].position = Vector3(i % 6, 0, floori(i / 6.0)) * passo
			h.vivos[i].empurrao = Vector3.ZERO
		h._physics_process(0.016)
		var assinatura := Vector3.ZERO
		for i in h.vivos.size():
			assinatura += h.vivos[i].empurrao * (i + 1)
		var tempos: Array[float] = []
		for lote in 10:
			var inicio := Time.get_ticks_usec()
			for k in 500:
				h._physics_process(0.016)
			if lote > 0:
				tempos.append((Time.get_ticks_usec() - inicio) / 500.0)
		tempos.sort()
		print("24 criaturas | passo %.2f m | mediana %.2f us | soma ponderada %s" % [passo, tempos[4], assinatura])
	h.free()
	quit()
