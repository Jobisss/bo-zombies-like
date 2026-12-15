extends SceneTree
## Fotos das conversas com retrato (precisa de janela):
## godot --path . --resolution 1280x720 -s tests/_foto_retratos.gd

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main._entrar_no_teste()
	var ce: Cenas = main.cenas
	var j: Jogador = main.jogador
	await create_timer(4.5).timeout
	await _ate(ce.dialogo, "Coronel")
	await create_timer(0.25).timeout
	await _foto("retrato_1_intro_coronel.png")
	await _ate(ce.dialogo, "Você")
	await create_timer(0.25).timeout
	await _foto("retrato_2_intro_voce.png")
	for k in 40:
		ce.dialogo.avancar()
	await create_timer(0.5).timeout
	j.global_position = Vector3(-27.4, 9.0, -26.1)
	j._seguro = Vector3.INF
	j.rotation.y = 0.0
	j.definir_inclinacao(-0.25)
	await create_timer(0.3).timeout
	for a in ce.alvos:
		if a["id"] == "bia":
			ce.usar(a)
	await create_timer(0.4).timeout
	await _foto("retrato_3_bia.png")
	await _ate(ce.dialogo, "Você")
	await create_timer(0.25).timeout
	await _foto("retrato_4_bia_voce.png")
	for k in 40:
		ce.dialogo.avancar()
	await create_timer(0.3).timeout
	# Gabi (andar de baixo)
	_ir(j, Vector3(-6.3, 3.2, -17.6), 180.0)
	await create_timer(0.5).timeout
	ce.usar(_alvo(ce, "gabi"))
	await _ate(ce.dialogo, "Gabi")
	await create_timer(0.25).timeout
	await _foto("retrato_5_gabi.png")
	for k in 40:
		ce.dialogo.avancar()
	await create_timer(0.3).timeout
	# Fabiano (porta aberta com a chave)
	ce.marcas["chave_fabiano"] = true
	ce.marcas["falou_gabi"] = true
	ce.usar(_alvo(ce, "chave_fabiano"))
	await create_timer(1.2).timeout
	_ir(j, Vector3(-9.6, 8.1, -27.4), 50.0)
	ce._t_aviso = 0.0
	await create_timer(0.4).timeout
	ce.usar(_alvo(ce, "fabiano"))
	await _ate(ce.dialogo, "Fabiano")
	for k in 3:
		var antes: int = ce.dialogo._k
		while ce.dialogo._k == antes and ce.dialogo.ativo:
			ce.dialogo.avancar()
		await create_timer(0.05).timeout
	await _ate(ce.dialogo, "Fabiano")
	await create_timer(0.25).timeout
	await _foto("retrato_6_fabiano.png")
	quit()


func _alvo(ce: Cenas, id: String) -> Dictionary:
	for a in ce.alvos:
		if a["id"] == id:
			return a
	return {}


func _ir(j: Jogador, p: Vector3, giro: float) -> void:
	j.global_position = p
	j._seguro = Vector3.INF
	j.rotation.y = deg_to_rad(giro)
	j.definir_inclinacao(-0.1)


## Passa as falas até a de "nome" aparecer (com o texto ainda saindo).
func _ate(d: Dialogo, nome: String) -> void:
	for k in 40:
		if d._k < d._falas.size() and String(d._falas[d._k].get("nome", "")) == nome:
			return
		var antes := d._k
		while d._k == antes and d.ativo:
			d.avancar()
		await create_timer(0.05).timeout


func _foto(nome: String) -> void:
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var caminho := ProjectSettings.globalize_path("res://.godot").path_join(nome)
	root.get_texture().get_image().save_png(caminho)
	print("foto ", caminho)
