extends SceneTree
## Folha de animações de uma pessoa (precisa de janela): 4 momentos de cada uma.
## godot --path . --resolution 1600x900 -s tests/_foto_animacoes.gd -- coronel


func _initialize() -> void:
	var quem := "coronel"
	if OS.get_cmdline_user_args().size() > 0:
		quem = OS.get_cmdline_user_args()[0]
	var mundo := Node3D.new()
	root.add_child(mundo)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#8890a0")
	mundo.add_child(amb)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 8.4
	mundo.add_child(cam)
	cam.position = Vector3(6.6, 3.9, 20)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = load("res://dados/npcs/%s.jpg" % quem)
	var cena: PackedScene = load("res://dados/npcs/%s.glb" % quem)
	var modelo := cena.instantiate()
	var nomes := (modelo.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_list()
	modelo.free()
	var parte := 0
	for ini in range(0, nomes.size(), 10):
		var grupo := Node3D.new()
		mundo.add_child(grupo)
		for k in mini(10, nomes.size() - ini):
			var nome := nomes[ini + k]
			for m in 4:
				var p: Node3D = cena.instantiate()
				grupo.add_child(p)
				p.position = Vector3(k * 1.45, (3 - m) * 2.05, 0)
				p.rotation.y = deg_to_rad(40)
				for mi in p.find_children("*", "MeshInstance3D", true, false):
					mi.material_override = mat
				var ap: AnimationPlayer = p.find_children("*", "AnimationPlayer", true, false)[0]
				ap.play(nome)
				ap.seek(ap.get_animation(nome).length * [0.0, 0.3, 0.55, 0.8][m], true)
				ap.pause()
				if nome.begins_with("senta"):
					var c := MeshInstance3D.new()
					c.mesh = BoxMesh.new()
					c.mesh.size = Vector3(0.48, 0.07, 0.46)
					c.position = Vector3(0, 0.42, -0.02)
					p.add_child(c)
			var l := Label3D.new()
			l.text = nome
			l.pixel_size = 0.0035
			l.font_size = 48
			l.position = Vector3(k * 1.45, -0.15, 1)
			grupo.add_child(l)
		for q in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://.godot/anim_%s_%d.png" % [quem, parte]))
		print("foto ", quem, " ", parte, " ", grupo.get_child_count())
		parte += 1
		grupo.queue_free()
	quit()
