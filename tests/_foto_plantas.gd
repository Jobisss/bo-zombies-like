extends SceneTree
## As plantas de vaso lado a lado, com a luz do jogo e o contorno HQ (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_plantas.gd -- <pasta_saida>

const IDS := ["samambaia_refinada", "costela_adao", "espada_sao_jorge", "lirio_paz"]
const CORES := ["EDABC2", "FFE7A8", "B8E3F2", "9ED9BF"]


func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	var c: Construtor = main.construtor
	c.limpar()
	var lista: Array = []
	for ix in 5:
		for iz in 4:
			lista.append({"id": "chao", "x": -4.0 + ix * 2.0, "y": 0.0, "z": -2.0 + iz * 2.0})
		lista.append({"id": "parede", "x": -4.0 + ix * 2.0, "y": 0.0, "z": -1.2})
	for i in IDS.size():
		lista.append({"id": IDS[i], "x": -1.65 + i * 1.1, "y": 0.0, "z": 0.0, "cor": CORES[i]})
	c.adicionar_varias(lista)
	c.set_ativo(false)
	c.agrupar_malhas(true)
	main.painel.visible = false
	for h in main.get_node("Hud").get_children():
		if h is CanvasItem:
			h.visible = false
	main.aplicar_estilo_hq(true, true)
	for i in IDS.size():
		var tris := 0
		for mi in c._nos[lista.size() - IDS.size() + i].find_children("*", "MeshInstance3D", true, false):
			tris += (mi as MeshInstance3D).mesh.get_faces().size() / 3
		print(IDS[i], " triângulos=", tris)
	var cam := Camera3D.new()
	cam.fov = 50.0
	root.add_child(cam)
	cam.make_current()
	for k in 40:
		await process_frame
	while main.luz_assada.assando():
		await process_frame
	var vistas := [["todas", Vector3(0, 1.5, 3.3), Vector3(0, 0.6, 0)]]
	for i in IDS.size():
		var x := -1.65 + i * 1.1
		vistas.append([IDS[i], Vector3(x + 0.3, 1.45, 1.5), Vector3(x, 0.62, 0)])
	for v in vistas:
		cam.global_position = v[1]
		cam.look_at(v[2])
		for k in 6:
			await process_frame
		root.get_texture().get_image().save_png(saida.path_join(v[0] + ".png"))
	quit()
