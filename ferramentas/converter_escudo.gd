extends SceneTree
## godot --headless --path onda-final -s ferramentas/converter_escudo.gd -- caminho/escudo-aberto.glb
func _initialize() -> void:
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	var err := doc.append_from_file(OS.get_cmdline_user_args()[0], estado)
	if err != OK:
		quit(1)
		return
	var cena := doc.generate_scene(estado)
	var obj := cena as MeshInstance3D
	if not obj:
		obj = cena.find_children("*", "MeshInstance3D", true, false)[0]
	var m := obj.mesh
	var arr := m.surface_get_arrays(0)
	var vertices: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var centro := m.get_aabb().get_center()
	var rot := Basis(Vector3.UP, PI / 2)
	for i in vertices.size():
		vertices[i] = (rot * (vertices[i] - centro)) * (1.62 / m.get_aabb().size.y)
		normais[i] = rot * normais[i]
	arr[Mesh.ARRAY_VERTEX] = vertices
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_TANGENT] = null
	var escudo := ArrayMesh.new()
	escudo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var material := m.surface_get_material(0) as StandardMaterial3D
	var img := material.albedo_texture.get_image()
	print("Rebote escudo ", escudo.get_aabb(), " mapas ", img.get_size())
	img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	var ok := img.save_png("res://dados/zumbis/escudo_rebote.png") == OK
	ok = ok and ResourceSaver.save(escudo, "res://dados/zumbis/escudo_rebote.res", ResourceSaver.FLAG_COMPRESS) == OK
	cena.free()
	quit(0 if ok else 1)
