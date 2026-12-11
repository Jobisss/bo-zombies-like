extends SceneTree
## Planta de cima de cada andar (não é teste). xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x1200 -s tests/_planta.gd -- <mapa> <saida>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var mapa: String = a[0]
	var saida: String = a[1]
	DirAccess.make_dir_recursive_absolute(saida)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar(mapa)
	var c: Construtor = main.construtor
	main.painel.visible = false
	for h in main.get_node("Hud").get_children():
		if h is CanvasItem: h.visible = false
	c._grade.visible = false
	c._overlay.visible = false
	var mn := Vector3(INF, INF, INF); var mx := -mn
	for d in c.pecas:
		mn = mn.min(Vector3(d["x"], d["y"], d["z"])); mx = mx.max(Vector3(d["x"], d["y"], d["z"]))
	print("LIMITES ", mn, mx)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var centro := (mn + mx) * 0.5
	cam.size = maxf(mx.x - mn.x, (mx.z - mn.z) * 1.33) + 6.0
	root.add_child(cam)
	for n in [0, 1, 2, 3]:
		c.ir_para_andar(n)
		c._grade.visible = false
		c._fantasma.visible = false
		for i in c.pecas.size():
			var d: Dictionary = c.pecas[i]
			# esconde o teto (laje e luminárias do próprio andar ficam fora)
			var y: float = d["y"]
			c._nos[i].visible = y >= n * 3.0 - 0.5 and y < n * 3.0 + 2.6 and not (d["id"] in ["laje", "luz_quadrada", "trilho_spots_refinado", "trilho_spots", "ar_condicionado"])
		cam.global_position = Vector3(centro.x, n * 3.0 + 40.0, centro.z)
		cam.rotation_degrees = Vector3(-90, 0, 0)
		cam.make_current()
		for k in 8: await process_frame
		root.get_texture().get_image().save_png(saida.path_join("andar_%d.png" % n))
		print("ANDAR ", n, " ok")
	quit()
