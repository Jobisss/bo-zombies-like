extends SceneTree
func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar(OS.get_cmdline_user_args()[0])
	await process_frame
	main._entrar_no_teste()
	for k in 5: await process_frame
	var c: Construtor = main.construtor
	var soltas := {}
	var total := 0
	for no in c._nos:
		for mi in no.find_children("*", "GeometryInstance3D", true, false):
			if mi.is_visible_in_tree() and not mi.has_meta("agrupada"):
				var chave: String = c.pecas[c._nos.find(no)]["id"] + " " + mi.get_class() + (" semmat" if mi is MeshInstance3D and mi.material_override == null else "")
				soltas[chave] = soltas.get(chave, 0) + 1
				total += 1
	print("LOTES ", c.qtd_lotes(), " soltas ", total)
	var lista := soltas.keys()
	lista.sort_custom(func(a, b): return soltas[a] > soltas[b])
	for k in lista.slice(0, 40): print("  ", soltas[k], " ", k)
	var mats := {}
	for l in c._lotes.get_children():
		mats[l.material_override] = mats.get(l.material_override, 0) + 1
	print("materiais distintos nos lotes: ", mats.size())
	var outros := 0
	for n in main.find_children("*", "GeometryInstance3D", true, false):
		if n.is_visible_in_tree() and not c.is_ancestor_of(n): outros += 1
	print("fora do construtor visiveis: ", outros)
	for n in main.find_children("*", "GeometryInstance3D", true, false):
		if n.is_visible_in_tree() and not c.is_ancestor_of(n): print("   ", n.get_path())
	quit()
