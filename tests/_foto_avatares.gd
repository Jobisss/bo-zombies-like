extends SceneTree
## Foto dos personagens do multiplayer nas poses do jogo. Uso:
##   xvfb-run godot --path . -s tests/_foto_avatares.gd -- <pasta>

const POSES := ["solto", "acenando", "parado_arma", "andando", "correndo", "lado", "agachado", "recarga", "caido", "mira_alta", "pistola", "morto"]


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var pasta := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
	root.size = Vector2i(1600, 900)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#8E86B8")
	root.add_child(env)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 40
	var loja := Loja.new()
	var k := 0
	for p: String in ["bia", "joao", "coronel", "gustavo", "salgadinho", "gabi", "renatinho", "fabiano", "bia", "joao", "gabi", "coronel"]:
		var a := AvatarPessoa.new(p)
		root.add_child(a)
		a.position = Vector3((k % 6 - 2.5) * 1.35, 0, (k / 6) * 2.4)
		var nome: String = POSES[k]
		a.rotation.y = PI + 0.6
		var id := "smg"
		if nome == "pistola" or nome == "caido":
			id = "pistola"
		if not nome in ["solto", "acenando"]:
			var m: Node3D = loja._modelo_arma(id)
			a.por_arma(m, Loja._caixa_de(m), id == "pistola")
			a.pose = AvatarPessoa.Pose.ARMADO
		match nome:
			"acenando": a.acenando = true
			"andando": a.andar = Vector2(0, 2.4)
			"correndo": a.andar = Vector2(0, 6.5)
			"lado": a.andar = Vector2(3.0, 0)
			"agachado": a.agachado = true
			"recarga": a.recarregando = true
			"caido": a.pose = AvatarPessoa.Pose.CAIDO
			"morto": a.pose = AvatarPessoa.Pose.FANTASMA
			"mira_alta": a.mira = 0.7
		k += 1
	cam.position = Vector3(0, 2.6, 9.6)
	cam.look_at(Vector3(0, 0.75, 0.9))
	for q in 70:
		await process_frame
	root.get_texture().get_image().save_png(pasta.path_join("avatares.png"))
	loja.free()
	quit()
