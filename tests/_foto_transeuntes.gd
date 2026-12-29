extends SceneTree
## Fotos do Renatinho sentado e dos funcionários andando (precisa de janela):
## godot --path . --resolution 960x540 -s tests/_foto_transeuntes.gd -- <pasta>
## Só desenha os quadros das fotos (o resto do tempo a tela fica desligada: bem mais rápido).

var main: Node
var j: Jogador
var pasta := ""


func _initialize() -> void:
	pasta = OS.get_cmdline_user_args()[0]
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main._entrar_no_teste()
	RenderingServer.render_loop_enabled = false
	var ce: Cenas = main.cenas
	j = main.jogador
	var tr: Transeuntes = ce.get_node("Transeuntes")
	for k in 60:
		await create_timer(0.5).timeout
		if tr.pronto and not is_instance_valid(main._tela_carregando):
			break
	await create_timer(4.0).timeout
	while ce.dialogo.ativo:
		ce.dialogo.avancar()
		await process_frame
	await create_timer(9.0).timeout
	var ren: Node3D
	for a in ce.alvos:
		if a["id"] == "renatinho":
			ren = a["no"]
	await _de(Vector3(1.6, 3.85, 10.9), ren.global_position + Vector3.UP * 0.9, "1_noc")
	await _de(ren.global_position + Vector3(1.5, 0.05, -0.9), ren.global_position + Vector3.UP * 0.8, "2_renatinho")
	await _de(ren.global_position + Vector3(0.2, 0.05, -1.4), ren.global_position + Vector3.UP * 1.1, "")
	ce.lugares.conversar(ren, true)
	await create_timer(1.6).timeout
	await _foto("3_renatinho_conversa")
	ce.lugares.gesto(ce.lugares._pessoa_de(ren), "sentado_entregando")
	await create_timer(0.8).timeout
	await _foto("4_renatinho_chave")
	ce.lugares.conversar(ren, false)
	var n := 5
	for p in tr.pessoas:
		var fr := Vector3(sin(p.rotation.y), 0, cos(p.rotation.y))
		if p.caminho.is_empty():
			tr._sair(p)
			await create_timer(1.0).timeout
			fr = Vector3(sin(p.giro), 0, cos(p.giro))
		var de := p.global_position + fr * 3.4 + Vector3(fr.z, 0, -fr.x) * 0.8
		var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 1.4, de + Vector3.UP * 1.4, 1)
		var bate := j.get_world_3d().direct_space_state.intersect_ray(q)
		if not bate.is_empty():
			de = (bate["position"] as Vector3).lerp(p.global_position, 0.12)
			de.y = p.global_position.y
		await _de(de + Vector3.UP * 0.05, p.global_position + Vector3.UP * 0.95, "%02d_%s" % [n, p.nome], p)
		n += 1
	quit()


func _de(onde: Vector3, alvo: Vector3, nome: String, segue: Node3D = null) -> void:
	j.global_position = onde
	j.velocity = Vector3.ZERO
	j._seguro = Vector3.INF
	await create_timer(0.5).timeout
	if segue:
		alvo = segue.global_position + Vector3.UP * 0.95
	var para := alvo - (j.global_position + Vector3.UP * 1.6)
	j.rotation.y = atan2(-para.x, -para.z)
	j.definir_inclinacao(atan2(para.y, Vector2(para.x, para.z).length()))
	if nome != "":
		await _foto(nome)


func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false
