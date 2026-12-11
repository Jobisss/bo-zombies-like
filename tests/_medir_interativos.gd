extends SceneTree
## Mede o custo do mapa interativo no mapa do Jobiss: godot --headless --path . -s tests/_medir_interativos.gd
func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	var c: Construtor = main.construtor
	var t0 := Time.get_ticks_usec()
	main._entrar_no_teste()
	print("entrar no teste: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var it: Interativos = main.interativos
	print("objetos: %d, portas: %d, lotes: %d" % [it._objetos.size(), it._portas.size(), c.qtd_lotes()])
	for k in 60:
		await physics_frame
	var maior := 0.0
	var n := 0
	for o in it._objetos:
		var t1 := Time.get_ticks_usec()
		var corpo: RigidBody3D = o["corpo"]
		it.levar_tiro(corpo, corpo.global_position + Vector3.UP * 0.3, Vector3(1, 0, 0.3), 40.0)
		c._refazer_lotes_sujos()
		maior = maxf(maior, (Time.get_ticks_usec() - t1) / 1000.0)
		n += 1
	var t3 := Time.get_ticks_usec()
	main.sombras.reconstruir()
	print("sombras: refazer tudo %.2f ms" % ((Time.get_ticks_usec() - t3) / 1000.0))
	t3 = Time.get_ticks_usec()
	main.sombras._reconstruir_moveis()
	print("sombras: só as de %d objetos soltos %.2f ms" % [main.sombras._moveis.size(), (Time.get_ticks_usec() - t3) / 1000.0])
	print("tiro em %d objetos: pior caso %.2f ms (soltar + refazer o lote)" % [n, maior])
	var pior_fisica := 0.0
	for k in 120:
		var t2 := Time.get_ticks_usec()
		await physics_frame
		pior_fisica = maxf(pior_fisica, (Time.get_ticks_usec() - t2) / 1000.0)
	print("acordados: %d (máx %d), pior quadro: %.1f ms" % [it.qtd_acordados(), Interativos.MAX_ACORDADOS, pior_fisica])
	for k in 60 * 10:
		await physics_frame
	print("depois de 10 s: %d acordados, %d malhas dos parados" % [it.qtd_acordados(), it._lotes_parados.size()])
	main._sair_do_teste()
	await process_frame
	print("saiu ok, peças: %d" % c.pecas.size())
	quit()
