extends SceneTree
## Filme do rato (Mouse Bumerangue do 2º turbo) no estande: arremesso, criaturas marcadas e o G (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 -s tests/_foto_selecao_mouse.gd -- <pasta>

var _dir := ""
var _at: Atirador


func _initialize() -> void:
	_dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.abrir_estande()
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	main.horda.vida_jogador = 1e9
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 2)
	j.olhar_para(Vector3(0, 1.2, -6))
	_at = main.atirador
	_at.tem_drone = false
	if _at.drone:
		_at.drone.queue_free()
	var i := _at.indice_de(Atirador.ID_MOUSE)
	_at.possui[i] = true
	for n in 2:
		Turbo.subir(_at.armas[i])
	_at.trocar_para(i)
	_at.vestir_turbo()
	for k in 60:
		await process_frame
	var lugares := [Vector3(-1.5, 0.05, -2.5), Vector3(0.1, 0.05, -3.2), Vector3(1.3, 0.05, -3.4), Vector3(-0.5, 0.05, -4.8), Vector3(2.7, 0.05, -4.2)]
	for n in lugares.size():
		var z: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, lugares[n], PI)
		z.global_position = lugares[n]
		z._nascendo = 0.0
		z._visual.position.y = 0.0
		z.vida = 900.0 if n < 3 else 9500.0
		z.set_physics_process(false)
	for k in 20:
		await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_at._disparar()
	await _filmar("a", 80, [4, 12, 20, 28, 50, 79])
	_at.especiais.usar()
	await _filmar("g", 110, [6, 14, 24, 32, 38, 43, 48, 56, 66, 80, 109])
	quit()


func _filmar(nome: String, quadros: int, fotos: Array) -> void:
	for k in quadros:
		await process_frame
		if k in fotos:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s%03d.png" % [_dir, nome, k])
