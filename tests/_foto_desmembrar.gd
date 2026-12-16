extends SceneTree
## Foto do desmembramento (não é teste): xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x700 -s tests/_foto_desmembrar.gd -- <saida.png> [giro_graus] [tipo]
## Da esquerda para a direita: inteiro, sem o braço direito, rastejando (sem a perna esquerda),
## sem os dois braços, e os pedaços soltos no chão.
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var giro := float(a[1]) if a.size() > 1 else 25.0
	var tipo := int(a[2]) if a.size() > 2 else 0
	await process_frame
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#FBF4EC")
	env.environment = e
	root.add_child(env)
	var chao := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(30, 0.2, 30)
	cs.shape = bx
	cs.position.y = -0.1
	chao.add_child(cs)
	var vis := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	vis.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("#F3E9F0")
	mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vis.material_override = mc
	chao.add_child(vis)
	root.add_child(chao)
	var poses := ["", "sem_braco", "rastejar", "sem_bracos"]
	var zs: Array = []
	for i in 4:
		var z := Zumbi.new(tipo)
		z.so_visual = true
		root.add_child(z)
		z.global_position = Vector3((i - 2.0) * 1.45, 0, 0)
		z.rotation.y = deg_to_rad(giro)
		zs.append(z)
	for k in 2: await process_frame
	for i in 4:
		var z: Zumbi = zs[i]
		if poses[i] == "sem_bracos":
			z.soltar("braco_e", Vector3.LEFT)
			z.soltar("braco_d", Vector3.RIGHT)
		elif poses[i] != "":
			z.pose_teste(poses[i])
		else:
			z.pose_teste("anda")
	# pedaços: cabeça, braço e perna parados no chão à direita
	var p := Zumbi.pecas
	var lugares := [Vector3(3.6, 0.2, 0.3), Vector3(4.2, 0.12, -0.3), Vector3(3.5, 0.15, -0.6)]
	var ossos := [ModeloZumbi.Osso.CABECA, ModeloZumbi.Osso.BRACO_D, ModeloZumbi.Osso.PERNA_E]
	for i in 3:
		var no := p.soltar(ModeloZumbi.malha_peca(tipo, ossos[i]), Transform3D(Basis.from_euler(Vector3(0.3, 0.8 * i, 0.4 if i == 1 else 0.0)), lugares[i]), Vector3.ZERO, _mat_pele(tipo))
		p._pecas[(p._i + PecasSoltas.LIMITE - 1) % PecasSoltas.LIMITE]["parada"] = true
		if i == 1:
			no.rotation = Vector3(PI * 0.5, 0.6, 0)
		if i == 2:
			no.rotation = Vector3(PI * 0.5, -0.4, 0)
			no.position.y = 0.14
	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	cam.global_position = Vector3(0.6, 1.5, 7.6)
	cam.look_at(Vector3(0.6, 0.6, 0))
	cam.make_current()
	for k in 8: await process_frame
	root.get_texture().get_image().save_png(a[0])
	quit()


func _mat_pele(tipo: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Zumbi.shader()
	m.set_shader_parameter("pele", ModeloZumbi.textura(tipo))
	m.set_shader_parameter("usa_pele", ModeloZumbi.textura(tipo) != null)
	return m

