extends SceneTree
## Foto dos 4 tipos de criatura (não é teste): xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x700 -s tests/_foto_zumbis.gd -- <saida.png> [giro_graus] [anim]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var giro := float(a[1]) if a.size() > 1 else 25.0
	var anim := a[2] if a.size() > 2 else ""
	await process_frame
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#FBF4EC")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	env.environment = e
	root.add_child(env)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("#F3E9F0")
	mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chao.material_override = mc
	root.add_child(chao)
	var zs: Array = []
	for t in 4:
		var z := Zumbi.new(t)
		z.so_visual = true
		root.add_child(z)
		z.global_position = Vector3((t - 1.5) * 1.35, 0, 0)
		z.rotation.y = deg_to_rad(giro)
		zs.append(z)
	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	cam.global_position = Vector3(0, 1.2, 6.0)
	cam.look_at(Vector3(0, 0.8, 0))
	cam.make_current()
	for z in zs:
		if anim != "":
			z.pose_teste(anim)
	for k in 8: await process_frame
	var tris := 0
	for t in 4: tris = maxi(tris, ModeloZumbi.contar_triangulos(ModeloZumbi.criar_malha(t)))
	print("TRIS max ", tris)
	root.get_texture().get_image().save_png(a[0])
	quit()
