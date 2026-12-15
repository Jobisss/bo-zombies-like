extends SceneTree
## Fotos dos modelos 3D das pessoas (precisa de janela): de perto, cada uma no lugar dela, e uma conversa.
## godot --path . --resolution 1280x720 -s tests/_foto_pessoas.gd


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main._entrar_no_teste()
	var ce: Cenas = main.cenas
	var j: Jogador = main.jogador
	await create_timer(4.0).timeout
	for k in 40:
		ce.dialogo.avancar()
	var cam := Camera3D.new()
	cam.fov = 60.0
	root.add_child(cam)
	var ps1: Node = main.get("_tela_ps1")
	await create_timer(20.0).timeout  # luz assada pronta e o Coronel sentado
	for a in ce.alvos:
		var no: Node3D = a["no"]
		if PessoaNpc.de(no) == null or a.get("oculto", false) or not no.visible:
			continue
		j.global_position = no.global_position + Vector3(0, 0.1, 1.6)
		j._seguro = Vector3.INF
		var sentado := String(a["tipo"]) == "npc_sentado"
		var alto := 0.8 if sentado else 0.95
		var frente := no.global_basis.z
		var lado := no.global_basis.x
		cam.global_position = no.global_position + (lado * 1.25 + frente * 0.75 if sentado else frente * 1.5 + lado * 0.3) + Vector3.UP * (alto + 0.35)
		cam.look_at(no.global_position + Vector3.UP * alto)
		cam.current = true
		if ps1:
			ps1.set("_origem", cam)
		await create_timer(2.0).timeout
		await _foto("pessoa_%s.png" % a["id"])
	cam.current = false
	j.camera.current = true
	if ps1:
		ps1.set("_origem", j.camera)
	j.global_position = Vector3(-27.4, 9.0, -25.9)
	j.rotation.y = 0.0
	j.definir_inclinacao(-0.25)
	await create_timer(0.5).timeout
	# cada sentado conversando com você, sem a caixa de diálogo na frente
	for s in ce.lugares.sentados:
		var no: Node3D = s["no"]
		var fr := Vector3(sin(float(s["giro0"])), 0, cos(float(s["giro0"])))
		j.global_position = no.global_position - fr * 1.35 + Vector3.UP * 0.05
		j._seguro = Vector3.INF
		j.rotation.y = atan2(-fr.x, -fr.z)
		j.definir_inclinacao(-0.45)
		ce.lugares.conversar(no, true)
		await create_timer(2.0).timeout
		await _foto("conversa_%s.png" % s["rotulo"])
		ce.lugares.conversar(no, false)
	quit()


func _foto(nome: String) -> void:
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://.godot/" + nome))
	print("foto ", nome)
