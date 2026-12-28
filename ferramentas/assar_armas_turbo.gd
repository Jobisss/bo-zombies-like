extends SceneTree
## Monta uma vez as malhas e gravuras das armas do 2º turbo (e a louça da Xícara Escaldante) e guarda em dados/armas_turbo.
## Rode de novo sempre que mexer num modelo_*.gd ou na textura dele:
## godot --headless --path . -s ferramentas/assar_armas_turbo.gd


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ModeloTurbo.PASTA))
	# a Xícara Escaldante, o Lança-Chamas, o Mouse Bumerangue, a Latência Zero e a Fibra Laser já nascem neste estilo, sem turbo
	var louca := LoucaCafe.new()
	louca.name = "LoucaCafe"
	var modelos: Array[ModeloTurbo] = [louca, ModeloLancaChamas.criar(), ModeloMouseBumerangue.criar(), ModeloLatencia.criar(), ModeloFibraLaser.criar()]
	for id: String in VisualTurbo.MODELOS:
		modelos.append(VisualTurbo.modelo_novo(id))
	for modelo in modelos:
		var pacote := modelo.assar()
		var caminho := "%s/%s.res" % [ModeloTurbo.PASTA, modelo.name]
		var erro := ResourceSaver.save(pacote, caminho, ResourceSaver.FLAG_COMPRESS)
		var tri := 0
		for m: ArrayMesh in pacote.get_meta("malhas").values():
			tri += m.surface_get_array_index_len(0) / 3
		print("%s: %s, %d triângulos nas malhas, %d KB" % [caminho, error_string(erro), tri,
			FileAccess.get_file_as_bytes(caminho).size() / 1024])
		modelo.free()
	quit()
