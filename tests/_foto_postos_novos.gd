extends SceneTree
## Foto das armas novas na parede do térreo (não é teste):
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_postos_novos.gd -- <pasta>
const VISTAS := [
	["posto_pingpong", Vector3(2.5, 0.0, 9.6), Vector3(2.5, 1.3, 12.0)],
	["posto_katana", Vector3(48.0, 0.0, 2.4), Vector3(48.0, 1.3, 0.0)],
]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar("referencia_terreo")
	await process_frame
	var t0 := Time.get_ticks_msec()
	main._entrar_no_teste()
	while main.luz_assada.assando() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	if main.horda:
		main.horda.alternar()
	await create_timer(2.5).timeout
	var loja: Loja = main.loja
	for p in loja.postos:
		print("POSTO ", main.atirador.armas[p["arma"]]["id"], " ", p["preco"])
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	for v in VISTAS:
		j.global_position = v[1]
		j.olhar_para(v[2])
		await create_timer(0.6).timeout
		root.get_texture().get_image().save_png(a[0].path_join(v[0] + ".png"))
		print("FOTO ", v[0], " aviso: ", loja._aviso.text if is_instance_valid(loja._aviso) else "")
	quit()
