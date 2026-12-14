extends SceneTree
## Foto de cima (ortográfica) de um andar do mapa, só para planejar onde pôr peças (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_planta_andar.gd -- <mapa> <saida.png> <y_corte> <cx> <cz> <tamanho>

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar(a[0])
	await process_frame
	var y := float(a[2])
	# esconde o que está acima do corte (teto, andar de cima)
	var c: Construtor = main.construtor
	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		var no: Node3D = c._nos[i]
		no.visible = float(d["y"]) < y and float(d["y"]) > y - 4.0 and not String(d["id"]) in ["laje", "luz_quadrada", "trilho_spots_refinado", "trilho_spots", "luz_redonda", "luz_galpao", "trelica_galpao", "ar_condicionado"]
	c.set_ativo(false)
	for i in c.pecas.size():
		var d2: Dictionary = c.pecas[i]
		c._nos[i].visible = float(d2["y"]) < y and float(d2["y"]) > y - 4.0 and not String(d2["id"]) in ["laje", "luz_quadrada", "trilho_spots_refinado", "trilho_spots", "luz_redonda", "luz_galpao", "trelica_galpao", "ar_condicionado"]
	main.painel.visible = false
	for h in main.get_node("Hud").get_children():
		if h is CanvasItem: h.visible = false
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(a[5])
	root.add_child(cam)
	cam.global_position = Vector3(float(a[3]), y + 20.0, float(a[4]))
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.make_current()
	# etiquetas com coordenadas a cada 2 m
	for k in range(-12, 13):
		for m in range(-12, 13):
			if (k + m) % 2 != 0: continue
			var l := Label3D.new()
			var px := roundf(float(a[3])) + k * 2
			var pz := roundf(float(a[4])) + m * 2
			l.text = "%d,%d" % [px, pz]
			l.font_size = 32
			l.pixel_size = 0.01
			l.modulate = Color(1, 0, 0, 0.8)
			l.rotation_degrees = Vector3(-90, 0, 0)
			l.position = Vector3(px, y + 1.0, pz)
			root.add_child(l)
	for k in 10: await process_frame
	root.get_texture().get_image().save_png(a[1])
	quit()
