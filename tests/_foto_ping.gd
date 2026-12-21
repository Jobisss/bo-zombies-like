extends SceneTree
## Foto do Ping (não é teste): parado, andando e acenando.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_ping.gd -- <saida>
func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	var raiz := Node3D.new()
	root.add_child(raiz)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#9D9ACB")
	raiz.add_child(amb)
	var pings: Array = []
	for k in 4:
		var p := PingNpc.new()
		raiz.add_child(p)
		p.position = Vector3(-1.2 + k * 0.8, 0, 0)
		p.rotation.y = [0.0, 0.0, PI * 0.5, PI][k]
		pings.append(p)
	pings[1].estado = "acenar"
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 40.0
	cam.look_at_from_position(Vector3(0, 0.75, 4.4), Vector3(0, 0.55, 0))
	for f in 40:
		pings[2]._andando = 1.0
		pings[2]._passo += 0.12
		await process_frame
	root.get_texture().get_image().save_jpg(saida.path_join("ping.jpg"), 0.9)
	quit()
