extends SceneTree
## Soma de triângulos por tipo de peça (não é teste). godot --headless --path . -s tests/_tris_por_peca.gd -- <mapa>
func _initialize() -> void:
	var mapa: String = OS.get_cmdline_user_args()[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar(mapa)
	await process_frame
	var c = main.construtor
	var soma := {}
	var total := 0
	for i in c.pecas.size():
		var t := 0
		for mi in c._nos[i].find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = (mi as MeshInstance3D).mesh
			if m == null: continue
			for s in m.get_surface_count():
				var arr := m.surface_get_arrays(s)
				var idx = arr[Mesh.ARRAY_INDEX]
				t += (idx.size() if idx != null and idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		var id: String = c.pecas[i]["id"]
		soma[id] = soma.get(id, 0) + t
		total += t
	var ids := soma.keys()
	ids.sort_custom(func(a, b): return soma[a] > soma[b])
	for id in ids.slice(0, 15):
		print("%-24s %d" % [id, soma[id]])
	print("TOTAL ", total)
	quit()
