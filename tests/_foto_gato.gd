extends SceneTree
## Fotos do modelo do Gato (não é teste): poses, gestos e expressões.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x960 -s tests/_foto_gato.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	await process_frame
	var raiz := Node3D.new()
	root.add_child(raiz)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#8F93B8")
	raiz.add_child(amb)
	raiz.add_child(Contorno.new())
	var cam := Camera3D.new()
	cam.fov = 28.0
	raiz.add_child(cam)
	var lista := [
		["sentado", "", "", 0], ["sentado", "", "", 55], ["sentado", "", "", 180], ["em_pe", "", "", 90],
		["em_pe", "anda", "", 60], ["deitado", "", "feliz", 40], ["dormindo", "", "", 40], ["sentado", "lamber", "", 30],
		["sentado", "espreguicar", "", 90], ["em_pe", "susto", "", 70], ["sentado", "bocejar", "", 20], ["sentado", "fala", "bravo", 20],
	]
	var gatos: Array = []
	for k in lista.size():
		var g := ModeloGato.new()
		g.pose = lista[k][0]
		g.expressao = lista[k][2]
		raiz.add_child(g)
		g.position = Vector3((k % 4) * 0.85, -floorf(k / 4.0) * 0.85, 0)
		g.rotation.y = deg_to_rad(lista[k][3])
		gatos.append(g)
	cam.look_at_from_position(Vector3(1.275, -0.35, 5.6), Vector3(1.275, -0.55, 0))
	for f in 60:
		for k in gatos.size():
			var g: ModeloGato = gatos[k]
			match lista[k][1]:
				"anda":
					g.andando = 1.0
				"fala":
					g.falando = true
				"":
					pass
				var nome:
					if g.gesto != nome:
						g.fazer(nome)
					g._gesto_t = {"lamber": 1.5, "espreguicar": 1.2, "susto": 0.2, "bocejar": 0.9}[nome]
			g._process(0.03)
		await process_frame
	root.get_texture().get_image().save_png(saida.path_join("poses.png"))
	# expressões de perto
	for g: ModeloGato in gatos:
		g.free()
	var nomes := ModeloGato.EXPRESSOES.keys()
	for k in nomes.size():
		var g := ModeloGato.new()
		g.expressao = nomes[k]
		raiz.add_child(g)
		g.position = Vector3((k % 4) * 0.5, -floorf(k / 4.0) * 0.72, 0)
		g.rotation.y = 0.25
		g._pisca = 99.0
	cam.look_at_from_position(Vector3(0.75, 0.0, 3.6), Vector3(0.75, -0.02, 0))
	for f in 40: await process_frame
	root.get_texture().get_image().save_png(saida.path_join("rostos.png"))
	quit()
