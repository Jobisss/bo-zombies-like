extends SceneTree
## Procura buracos no piso de um andar: raio para baixo numa grade. (não é teste)
## -- x0 x1 z0 z1 y_piso
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar("sala1_referencia_otimizada")
	await process_frame
	main._entrar_no_teste()
	for k in 30: await physics_frame
	main.jogador.global_position = Vector3(0, -100, 0)
	await physics_frame
	var espaco: PhysicsDirectSpaceState3D = (main as Node3D).get_world_3d().direct_space_state
	var x0 := float(a[0]); var x1 := float(a[1]); var z0 := float(a[2]); var z1 := float(a[3]); var yp := float(a[4])
	var linhas := []
	var z := z0
	while z <= z1:
		var s := "%6.2f " % z
		var x := x0
		while x <= x1:
			var r := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, yp + 0.6, z), Vector3(x, yp - 4.0, z), 1))
			if r.is_empty(): s += " "
			else:
				var y: float = r["position"].y
				s += "#" if y > yp - 0.2 else ("v" if y > yp - 1.5 else "o")
			x += 0.25
		print(s)
		z += 0.25
	quit()
