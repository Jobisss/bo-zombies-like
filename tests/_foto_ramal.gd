extends SceneTree
## Ramal em cada momento do telefone (não é teste): xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1800x1000 --fixed-fps 60 -s tests/_foto_ramal.gd -- <saida.png> [giro_graus]
const CENAS := [["andando", 0, 0.0], ["laço", 1, 0.6], ["mira", 2, 0.25], ["lança", 2, 0.55], ["errou", 4, 0.7], ["volta", 5, 0.2], ["pula-corda", 7, 0.25], ["tonto", 8, 0.4]]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var giro := float(a[1]) if a.size() > 1 else 145.0
	await process_frame
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#FBF4EC")
	root.add_child(env)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	(chao.mesh as PlaneMesh).size = Vector2(60, 60)
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("#E3D5E0")
	mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chao.material_override = mc
	root.add_child(chao)
	var zs: Array[Zumbi] = []
	for k in CENAS.size():
		var z := Zumbi.new(ModeloZumbi.Tipo.RAMAL)
		z.so_visual = true
		root.add_child(z)
		z.global_position = Vector3((k % 4 - 1.5) * 3.4, 0, -4.5 if k < 4 else 2.0)
		z.rotation.y = deg_to_rad(giro)
		z._vel_atual = 1.5
		zs.append(z)
	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 6.5, 13.5), Vector3(0, 0.6, -0.8))
	cam.make_current()
	# cada um entra no golpe na hora certa para todos chegarem ao instante da foto juntos
	for q in 90:
		for k in CENAS.size():
			var f := zs[k].fone
			var falta := (90 - q) / 60.0
			f._dir = -zs[k].global_basis.z
			if f.fase == 0 and CENAS[k][1] != 0 and falta <= CENAS[k][2] + 0.0001:
				f._entrar(CENAS[k][1])
				f._origem = zs[k].global_position + Vector3.UP * 1.3 + f._dir * 0.5
				f._fim_lance = f._origem + f._dir * 3.2
				f._giro_de = zs[k].rotation.y
				f._na_cara = true
				if CENAS[k][1] == 2:
					f._mostrar_faixa()
			elif f.fase != 0:
				f.t += 1.0 / 60.0
			if f.fase == 7:
				f._ang = FoneRamal.VARRE_VOLTA * f.t / FoneRamal.T_VARRE
				zs[k]._visual.rotation.y = f._ang
		await process_frame
	root.get_texture().get_image().save_png(a[0])
	quit()
