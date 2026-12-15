extends SceneTree
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar(a[0])
	await process_frame
	main._entrar_no_teste()
	for k in 5: await physics_frame
	var c: Construtor = main.construtor
	main.jogador.global_position = Vector3(0, -100, 0)
	await physics_frame
	var espaco: PhysicsDirectSpaceState3D = (main as Node3D).get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new(); cap.radius = 0.3; cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = cap; q.collision_mask = 1
	for i in range(1, a.size()):
		var v := a[i].split(",")
		var p := Vector3(float(v[0]), float(v[1]), float(v[2]))
		var r: Dictionary = espaco.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 1.0, 1))
		var chao := "nada" if r.is_empty() else "%.2f %s" % [r["position"].y, _peca(c, r["collider"])]
		q.transform = Transform3D(Basis(), p + Vector3(0, 1.15, 0))
		var hits := espaco.intersect_shape(q, 8)
		var nomes: Array = []
		for h in hits: nomes.append(_peca(c, h["collider"]))
		print("PONTO ", p, " chao=", chao, " bate=", nomes)
	quit()

func _peca(c: Construtor, o: Object) -> String:
	var n := o as Node
	while n and not c._nos.has(n): n = n.get_parent()
	if n == null: return str(o)
	var i := c._nos.find(n)
	var d: Dictionary = c.pecas[i]
	return "%d:%s(%.1f,%.1f,%.1f)" % [i, d["id"], d["x"], d["y"], d["z"]]
