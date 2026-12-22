extends SceneTree
## Fotos do menu, da tela de multiplayer e da sala. Uso:
##   xvfb-run godot --path . -s tests/_foto_menu.gd -- <pasta>


func _initialize() -> void:
	_rodar.call_deferred()


func _foto(nome: String) -> void:
	for q in 45:
		await process_frame
	var pasta := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


func _rodar() -> void:
	root.size = Vector2i(1280, 720)
	var menu: Menu = load(ModoJogo.MENU).instantiate()
	root.add_child(menu)
	await _foto("menu_inicio")
	menu._nome = "Rafa"
	menu._tela_multiplayer()
	menu.rede.procura.salas = {"192.168.0.12": {"codigo": "K7PXM", "nome": "Bia", "quantos": 2, "visto": 1e9}}
	menu._atualizar_lista()
	await _foto("menu_multiplayer")
	menu.rede.criar("Rafa", true)
	menu.rede.jogadores[2] = {"nome": "Ana", "pers": "gabi", "pronto": true, "carregou": false}
	menu.rede.jogadores[3] = {"nome": "Leo", "pers": "coronel", "pronto": false, "carregou": false}
	menu._atualizar_sala()
	await _foto("menu_sala")
	menu.rede.sair()
	quit()
