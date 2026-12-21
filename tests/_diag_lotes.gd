extends SceneTree
## Conta os lotes (desenhos) por material/formato/faixa (diagnóstico; não é teste).
func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	var c: Construtor = main.construtor
	var por_fmt := {}
	var por_mat := {}
	for lote in c._lotes.get_children():
		var mi := lote as MeshInstance3D
		var arr := mi.mesh.surface_get_arrays(0)
		var f := ""
		for k in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
			f += "1" if arr[k] != null and arr[k].size() > 0 else "0"
		por_fmt[f] = por_fmt.get(f, 0) + 1
		var m := mi.material_override.get_instance_id()
		por_mat[m] = por_mat.get(m, 0) + 1
	var tipos := {}
	for lote in c._lotes.get_children():
		var mm: Material = (lote as MeshInstance3D).material_override
		var t := mm.get_class()
		if mm is ShaderMaterial:
			var sh := (mm as ShaderMaterial).shader
			var defs := ""
			for l in sh.code.split("\n"):
				if l.begins_with("#define V_"): defs += l.substr(10) + " "
			t += "[" + defs + "]" + (" tex" if (mm as ShaderMaterial).get_shader_parameter("tex") != null else "")
		tipos[t] = tipos.get(t, 0) + 1
	for t in tipos: print("  ", tipos[t], "  ", t)
	print("lotes=", c._lotes.get_child_count(), " materiais=", por_mat.size(), " formatos=", por_fmt)
	var mult := 0
	for m in por_mat:
		if por_mat[m] > 1: mult += por_mat[m] - 1
	print("lotes extras por material repetido=", mult)
	var fora := {}
	var nfora := 0
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or g.get_parent() == c._lotes:
			continue
		if g is MeshInstance3D and (g as MeshInstance3D).mesh == null:
			continue
		nfora += 1
		var dono := g.get_parent()
		while dono and dono.get_parent() != c and dono != root:
			dono = dono.get_parent()
		var nome := g.get_class() + " em " + (String(dono.name).rstrip("0123456789") if dono else "?")
		if dono and dono.get_parent() == c:
			var i := c._nos.find(dono)
			if i >= 0: nome = g.get_class() + " peça " + String(c.pecas[i]["id"])
		if nome.ends_with("root"): nome = String(g.get_path()).get_slice("/", 3) + "/" + String(g.get_path()).get_slice("/", 4).rstrip("0123456789")
		fora[nome] = fora.get(nome, 0) + 1
	print("fora dos lotes: ", nfora)
	var ks := fora.keys()
	ks.sort_custom(func(a, b): return fora[a] > fora[b])
	for k in ks.slice(0, 25): print("  ", fora[k], "  ", k)
	quit()
