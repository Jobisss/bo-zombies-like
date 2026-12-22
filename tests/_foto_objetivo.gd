extends SceneTree
## O adesivo do objetivo com as frases mais compridas da missão, em 3 tamanhos de tela.
##   xvfb-run godot --path . -s tests/_foto_objetivo.gd -- <pasta>

class Falsa:
	extends Node
	var ativa := true
	var passo := 5
	var vitoria := false
	var na_cutscene := false
	var contagem := 74.0
	var objetivo := ""
	func vida_chefe() -> float: return -1.0


func _initialize() -> void:
	for t: Array in [[Vector2i(1280, 720), "Entre no Galpão: o Encarregado está esperando"], [Vector2i(960, 720), "Aguente até o elevador chegar (fique no Retorno)"],
			[Vector2i(1280, 720), "Leia o livro"]]:
		root.size = t[0]
		var fundo := ColorRect.new()
		fundo.color = Color("#6d6090")
		root.add_child(fundo)
		fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var m := Falsa.new()
		m.objetivo = t[1]
		root.add_child(m)
		var h := HudMissao.new()
		h.missao = m
		root.add_child(h)
		for q in 40:
			await process_frame
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join("objetivo_%d.png" % (root.get_child_count())))
	quit()
