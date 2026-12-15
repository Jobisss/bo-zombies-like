extends SceneTree
## Fotos das conversas com as animações e o retrato sem caixa (precisa de janela).
## godot --path . --resolution 1280x720 -s tests/_foto_cenas_vivas.gd

var main: Node
var ce: Cenas
var j: Jogador


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("sala1_referencia_otimizada")
	main._entrar_no_teste()
	ce = main.cenas
	j = main.jogador
	await create_timer(3.9).timeout
	for k in 5:
		ce.dialogo.avancar()
	await create_timer(0.9).timeout
	await _foto("viva_1_coronel")
	for k in 40:
		ce.dialogo.avancar()
	await create_timer(1.2).timeout
	for k in 60:  # acompanha o Coronel até sentar
		var s := _sentado("coronel")
		if float(s["sentando"]) > 0.0:
			break
		_olhar(Vector3(-21.6, 9.0, -25.4), (s["no"] as Node3D).global_position + Vector3.UP * 0.8)
		await create_timer(0.25).timeout
	await create_timer(0.55).timeout
	await _foto("viva_2_sentando")
	await create_timer(8.0).timeout
	marcas(["procurar_gabi"])
	await _conversa("gabi", 2, 0.8, "viva_3_gabi")
	await _conversa("gustavo", 0, 0.8, "viva_4_gustavo")
	marcas(["falou_gabi"])
	await _conversa("renatinho_explica", 3, 0.9, "viva_5_renatinho", "renatinho")
	await _conversa("fabiano", 6, 0.8, "viva_6_fabiano")
	quit()


func marcas(l: Array) -> void:
	for m in l:
		ce.marcas[m] = true


func _sentado(rotulo: String) -> Dictionary:
	for s in ce.lugares.sentados:
		if s["rotulo"] == rotulo:
			return s
	return {}


func _olhar(de: Vector3, para: Vector3) -> void:
	j.global_position = de
	j._seguro = Vector3.INF
	var d := para - (de + Vector3.UP * 1.6)
	j.rotation.y = atan2(-d.x, -d.z)
	j.definir_inclinacao(atan2(d.y, Vector2(d.x, d.z).length()))


func _conversa(cena: String, falas: int, espera: float, nome: String, quem: String = "") -> void:
	if quem == "":
		quem = cena
	for a in ce.alvos:
		if a["id"] == quem and not a.get("oculto", false):
			var no: Node3D = a["no"]
			var sentado := String(a["tipo"]) == "npc_sentado"
			var fr := no.global_basis.z * (-1.0 if sentado else 1.0)
			_olhar(no.global_position + fr * (1.45 if sentado or quem != "renatinho" else 1.15), no.global_position + Vector3.UP * (0.85 if sentado else 1.05))
			ce._quem = a
	ce.tocar(cena, false, true)
	for k in falas:
		ce.dialogo.avancar()
		ce.dialogo.avancar()
		await process_frame
	await create_timer(espera).timeout
	await _foto(nome)
	ce.dialogo.pular()
	await create_timer(0.6).timeout


func _foto(nome: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://.godot/%s.png" % nome))
	print("foto ", nome)
